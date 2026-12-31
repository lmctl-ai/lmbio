#!/usr/bin/env bash
set -euo pipefail
MIN_VERSION="0.2.460"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/lmcode-compiler-XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) WORK="$(cd "$WORK" && pwd -W | tr '\\' '/')" ;;
esac
candidate="${LMSCRIPT_BIN:-}"
if [[ -z "$candidate" ]]; then candidate="$(command -v lmscript || true)"; fi
if [[ -z "$candidate" ]]; then echo "error: no lmscript compiler found; install @lmctl-ai/lmctl >= $MIN_VERSION or set LMSCRIPT_BIN" >&2; exit 2; fi
# Qualify actual emitted bytecode capability and schema-hash binding, not just the version string.
SCHEMA="$WORK/implicit-std.schema.json"
PROBE="$WORK/probe-lmcode.lms"
OUT="$WORK/probe-lmcode.dslb"
CAPTURE="$WORK/capture.py"
cat > "$SCHEMA" <<'JSON'
{"dsl.schema":2,"name":"implicit_std_probe","types":{},"functions":{},"context":{}}
JSON
cat > "$CAPTURE" <<'PY'
import pathlib, shutil, sys
shutil.copyfile(sys.argv[2], sys.argv[1])
sys.stdout.buffer.write(b'LMCODE_RETURN_BEGIN\n{"ok":true,"result":null}\nLMCODE_RETURN_END\n')
sys.stdout.buffer.flush()
PY
python3 - "$SCHEMA" "$PROBE" "$CAPTURE" "$OUT" <<'PY'
import json, pathlib, sys
schema, probe, capture, out = sys.argv[1:]
cmd = [sys.executable, capture, out, "$DSLFILE"]
src = (
    f'p = _lmcode_ schema={json.dumps(schema)};\n'
    'let value = <<~STD_PROBE;\n'
    '  raw ${not_an_outer_field} "quotes"\n'
    '  STD_PROBE\n'
    'let n = str_len(value);\n'
    'end _lmcode_\n'
    f'r = run_lmcode(p, {{command: {json.dumps(cmd)}}});\n'
    'assert(r.ok, json_stringify(r));\n'
)
pathlib.Path(probe).write_text(src, encoding='utf-8')
PY
"$candidate" --check "$PROBE" >"$WORK/compiler.out" 2>"$WORK/compiler.err" || { cat "$WORK/compiler.err" >&2; echo "error: install @lmctl-ai/lmctl >= $MIN_VERSION; compiler cannot check an _lmcode_ block against the host schema" >&2; exit 2; }
"$candidate" "$PROBE" >"$WORK/compiler.out" 2>"$WORK/compiler.err" || { cat "$WORK/compiler.err" >&2; echo "error: compiler failed to compile and execute probe via run_lmcode" >&2; exit 2; }
python3 - "$OUT" "$SCHEMA" <<'PY'
import hashlib, pathlib, sys
bytecode = pathlib.Path(sys.argv[1]).read_bytes()
schema = pathlib.Path(sys.argv[2]).read_bytes()
if bytecode[:6] != b'DSLB\x00\x06':
    raise SystemExit(f'error: compiler did not emit DSL bytecode v6 (got {bytecode[:6]!r})')
if bytecode[6:38] != hashlib.sha256(schema).digest():
    raise SystemExit('error: bytecode schema hash does not match raw host schema bytes')
PY
"$candidate" --lmcode-signatures "$SCHEMA" | grep -Fq 'fn str_len(string) -> int' || { echo "error: compiler inspection surface lacks implicit std fn str_len(string) -> int" >&2; exit 2; }
printf '%s\n' "$candidate"
