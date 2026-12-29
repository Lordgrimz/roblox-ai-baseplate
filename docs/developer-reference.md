# Roblox developer reference

## Commands (run from the repo root)

```
scripts/setup.ps1   (or: bash scripts/setup.sh)  # rokit install, wally install, sourcemap, package types, API types
bash scripts/check.sh --fix                          # format, then sourcemap + lint + typecheck (all of the below)
rojo sourcemap test.project.json -o sourcemap.json   # after adding/moving/renaming files
stylua --check src tests                             # format check (drop --check to fix)
selene src tests                                     # lint
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox=globalTypes.d.luau --settings=.vscode/settings.json --base-luaurc=.luaurc --ignore="Packages/**" --ignore="ServerPackages/**" --ignore="DevPackages/**" --ignore="**/_Index/**" src tests
rojo build default.project.json -o build.rbxl        # build a place file
python scripts/test-cloud.py                         # run the specs on a Roblox server (needs ROBLOX_* env vars; --dry-run sends nothing)
bash scripts/dev.sh --background                     # setup if needed, Studio plugin, rojo serve (runs on its own, see below)
blender -b --factory-startup --python-exit-code 1 --python blender/example_crate.py  # build a 3D asset headless (optional, see below)
python scripts/sculta-to-fbx.py blender/example_sculta_crate.sculta  # Sculta script (studs) to checked FBX + PNG in blender/out/ (optional, see below)
python scripts/upload-asset.py blender/out/<asset>.fbx --name "<Name>"  # upload an FBX as a Model (needs ROBLOX_* env vars; --dry-run sends nothing)
```

## Type checking and tests

- The sourcemap is built from `test.project.json`, a superset of the game tree that also
  covers specs, `tests/` and `DevPackages/`. The editor's luau-lsp uses the same tree.
- `globalTypes.d.luau` (Roblox API types, gitignored) is downloaded by the setup script:
  `globalTypes.None.d.luau` (game-script permissions, as in the editor) from the luau-lsp
  version pinned in `rokit.toml`. Re-run setup after bumping luau-lsp.
- `.vscode/settings.json` turns on `luau-lsp.diagnostics.strictDatamodelTypes`, so values from
  `game:GetService(...)`, `game` and `workspace` are type-checked (luau-lsp's default is `any`).
  CI reads the same file through `--settings`.

- `.github/workflows/ci.yml` runs format, lint, typecheck and build on every push. Its
  `cloud-tests` job runs the specs on Roblox when the repo has the `ROBLOX_API_KEY`,
  `ROBLOX_UNIVERSE_ID` and `ROBLOX_TEST_PLACE_ID` secrets, and skips otherwise. Its
  `fresh-setup` job runs README's first-time setup on clean Windows, macOS and Linux runners.

Tests: `rojo build test.project.json -o test.rbxl`, open `test.rbxl` in Studio, press Run.
The TestRunner script prints Jest results to the Output window. Without Studio,
`python scripts/test-cloud.py` runs the same runner (`tests/JestRunner.luau`) on a Roblox server.
A spec goes next to the module it tests: `src/shared/` for shared modules, `src/server/` for
server-only ones (never move a server module to shared to test it). The runner searches
`ReplicatedStorage.Shared` and `ServerScriptService.Server`; each has a `jest.config.luau`.

## How to add things

**A service** (server): create `src/server/Services/FooService.luau` returning a table with
optional `Init(self)` and `Start(self)`. The loader finds it; no registration. Other
services may be called from `Start`, because every `Init` has run by then.

```lua
--!strict
local FooService = {}

function FooService:Init()
	-- build state; do not yield
end

function FooService:Start()
	-- connect events, start loops
end

return FooService
```

**A controller** (client): same shape in `src/client/Controllers/FooController.luau`.

**A remote**: add the name to `src/shared/Remotes.luau` (the type and the list). The server
creates it at startup; the client gets it through the same module. Write the server handler
in the owning service with validation and a rate limit before any logic.

**A package**: add it to the right section of `wally.toml` (`[dependencies]` for shared,
`[server-dependencies]` for server-only, `[dev-dependencies]` for tests), then run
`wally install` and the setup script (it regenerates the sourcemap and package types). Require it
from `ReplicatedStorage.Packages.Name` or `ServerStorage.ServerPackages.Name`.

**UI**: a component in `src/client/UI/`, mounted by `UIController`. See `react-lua-ui`.

## Optional: let the agent see and drive Studio (Roblox Studio MCP server)

Roblox Studio ships a built-in MCP server (docs: https://create.roblox.com/docs/studio/mcp).
It lets an agent read the open place, run Luau, start a playtest and read the Output. Opt in:

1. In Studio: open Assistant, click `...`, choose Manage MCP Servers, turn on
   "Enable Studio as MCP server".
2. Connect Claude Code, either with Studio's Quick connect (Assistant Settings, MCP Servers)
   or on Windows with:
   `claude mcp add roblox-studio -- cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`
   (macOS command: `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`).
3. Restart Studio and Claude Code.

It can modify the open place, so connect only clients you trust. This repo ships no `.mcp.json`.
The older `Roblox/studio-rust-mcp-server` repo was archived in April 2026; do not use it.

When the MCP server is connected, still make code changes on disk. Use Studio tools to inspect
the place, playtest and read logs.

The server also serves Roblox's official skills: 14 in December 2026, including `rbx-unit-test`,
`rbx-debug`, `rbx-perf-profiling`, `rbx-network-simulator`, `rbx-device-simulator-lua`,
`rbx-instrument-analytics`, `rbx-configs-experimentation` and `rbx-open-cloud-usage`. List them
with `list_roblox_skills` and load one with `get_roblox_skill` (Roblox's docs call the tool
`skill`). Where one overlaps a skill below, follow both, and this repo's skill wins on layout and
conventions.

## Sculta conversion

Sculta 0.4.6 has no direct FBX export. Convert a Sculta script with
`python scripts/sculta-to-fbx.py blender/<asset>.sculta [--name <name>]`. Write the script in
studs (1 unit = 1 stud, Z up, base at `z0=0` so the pivot sits under the prop) and never call
`unit()` or `units()`. It runs Sculta's strict multi-part GLB export (`--scene`)
to a temp folder, imports it in headless Blender (`blender/sculta_import.py`), fails if a named
part or material is lost, merges split coincident vertices only in meshes with open edges, and
fails unless every mesh is watertight with positive volume and at most 20,000 triangles. It writes
`blender/out/<name>.fbx` and `.png` after both files are ready. Check for exit code 0
before using them. A failed conversion can leave an older pair in place. Each named part
becomes a MeshPart. Sculta omits `_helpers`. It finds Sculta and Blender with
`--sculta`/`SCULTA` and `--blender`/`BLENDER`, then PATH (npm `.cmd` shims work). `load()` paths
in the script must be absolute. Look at the PNG before calling the asset done.

## Optional: build 3D assets with headless Blender

Blender runs with no window (`blender -b`), so an agent can build meshes, modular map and room
pieces, and VFX sprite sheets from Python scripts. Scripts live in `blender/`; their FBX and PNG
outputs go to `blender/out/` (gitignored). `blender/roblox_assets.py` holds Roblox's scale, export
settings and 20,000-triangle check, and renders a preview to look at. Bring an FBX into Studio with
File > Import 3D. Blender must be installed and on PATH; it is not a Rokit tool. See `blender-assets`.

Blender's own MCP server (Blender Lab, https://www.blender.org/lab/mcp-server/) is a further opt-in,
for working in a Blender window the user has open: scene summaries, viewport screenshots, and a
search over Blender's Python API and manual. It has an add-on (Blender 5.1+) and a server process:

1. Clone https://projects.blender.org/lab/blender_mcp. Build and install the add-on:
   `blender -c extension build --source-dir addon/blender_mcp_addon --output-dir .` then
   `blender -c extension install-file -r user_default -e mcp-1.0.0.zip`. Its bridge listens on
   `localhost:9876` and starts with Blender unless Auto Start is turned off in its preferences.
2. Install the server in its own virtual environment: `python -m venv <dir>` then
   `<dir>/Scripts/python -m pip install <clone>/mcp` (`bin/` instead of `Scripts/` on macOS and Linux).
3. Connect it, with `BLENDER_PATH` set to the Blender executable for its background-mode tools:
   `claude mcp add --scope user blender -e BLENDER_PATH=<blender> -- <dir>/Scripts/blender-mcp`
   and for Codex `codex mcp add blender --env BLENDER_PATH=<blender> -- <dir>/Scripts/blender-mcp`.

On Windows its `*_for_cli` tools (background Blender) time out: the Blender child inherits the
server's stdin pipe and blocks on it at startup. Until that is fixed upstream, add
`stdin=subprocess.DEVNULL,` to the `subprocess.run` call in the installed
`blmcp/tools_helpers/blender_cli.py` (checked with blender-mcp 1.0.2 and Blender 5.3).

It runs model-written Python inside Blender with no guards (Blender's docs advise a VM or a machine
without sensitive data). This repo ships no `.mcp.json` for it. Asset build scripts still go in
`blender/`.
