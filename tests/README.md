# Tests

Headless checks, no add-ons needed. Godot **4.8**.

```bash
GODOT=/path/to/Godot_v4.8-stable_win64_console.exe tests/run.sh   # Git Bash on Windows
GODOT=/path/to/Godot_v4.8-stable_linux.x86_64 tests/run.sh
```

| Step | What it proves |
|---|---|
| `run_tests.gd` | `plugin.cfg` is valid, the folder layout matches [ARCHITECTURE.md](../docs/ARCHITECTURE.md), nothing in `core/` or `runtime/` references `editor/` or an editor API, the main screen scene loads. |
| Export `Runtime only (test)` | The preset in `export_presets.cfg` packs only `core/`, `runtime/` and `tests/export/` (no export templates needed for a `.pck`). |
| `tests/export/runtime_smoke.tscn` | Runs from that pack in an empty folder: the runtime loads and no editor file leaked in. |

Every line prints `ok` or `FAIL`; the script stops with a non-zero exit code on the first failing step.
