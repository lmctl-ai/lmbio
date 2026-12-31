# AGENTS.md

lmbio is a static lmscript `_lmcode_` host for systems biology: reaction networks, stiff ODEs (CVODE), steady states (KINSOL), Gillespie SSA and SBML import/export (C++, CMake).

## Relationships

```repo-map
repo: lmctl-ai/lmbio
depends_on: lmctl-ai/lmcode-cpp, lmctl-ai/lmplot
dependents: lmctl-ai/lmgallery
```

Start at [durable-memory/index.md](durable-memory/index.md). It has the 60-second takeover, build/test chapters, CI notes and open items.

## Quick commands

- `scripts/sync-deps.sh`, then `cmake -S . -B build && cmake --build build --parallel 4` builds `build/lmbio`.
- `./test.sh` runs the full gate (pins, native suites, DSL programs, schema parity, gallery).

## Rules for agents

- Do not add a dependency or change `deps.lock` / `sdk.lock` without recording it in `durable-memory/`.
- Keep schema (`schema/`), registry and docs in step; run `./test.sh` before pushing.
- Update the matching `durable-memory/` chapter when behavior or status changes; keep `index.md` current.
- Do not commit secrets, build output or transcripts. Do not edit `.github/workflows` for docs work.
