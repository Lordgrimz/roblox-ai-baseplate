# Roblox AI Baseplate

Before designing or tuning a game, read the relevant sections of [GAME.md](GAME.md)
and the matching [design principles](principles/README.md).
Record new research and playtest lessons there with their evidence.

## Setup and checks

Run `scripts/setup.ps1` or `bash scripts/setup.sh` from the root. Rerun setup after
changing luau-lsp so the Roblox API definitions match the pinned version.

- On a new machine, setup stops with `has not been marked as trusted`: your shell cannot answer
  Rokit's trust prompt. Ask the user to approve the `rokit trust` command in README's
  "Trust the tools", then run it. Never use `--no-trust-check`, and do not follow the
  `rokit add` hint. To set up from scratch, follow "With an AI agent" in README's
  First-time setup.

- luau-lsp is pinned at 1.70.1 on the old type solver. The next release defaults `analyze` to
  the new solver, which this code does not pass yet. Do not bump it as a drive-by change.

Run `bash scripts/check.sh --fix` before finishing. Claude Code's Stop hook adds
`--hook` for changes to `src/` or `tests/`. Exercise behavior in Studio or run a
spec for pure logic following the `testing` skill. Record existing Studio windows
before launching a test and verify that only your temporary windows close afterward.
Keep server-only specs next to the server code so testing doesn't expose it to clients.

See the [developer reference](docs/developer-reference.md) for commands, type checking,
Jest discovery, service and remote examples, packages and asset export.

## Studio versus git

VS Code runs `scripts/dev.*` on open and Claude Code runs `bash scripts/dev.sh --background`
at SessionStart. They rerun setup for missing packages or a changed `wally.lock` and reinstall
the Studio plugin when Rojo changes. Do not start another server.
Check the launcher output and Studio's Rojo connection. `curl -s 127.0.0.1:34872/api/rojo`
shows a listener, but only a matching session and path identify the checkout.
Use `bash scripts/dev.sh --background --require-checkout` to confirm it.
Coordinate any switch first. See [Rojo across checkouts](README.md#rojo-across-checkouts).

Git holds code and anything Rojo maps (`src/`, project files, configs). Studio (the published
place on Roblox) holds the world: terrain, parts, meshes, lighting, sounds, imported assets.
Save the place in Studio and publish from Studio. Rojo only touches the paths named in
`default.project.json`; a Studio-only child inside a Rojo-mapped folder (such as
`ReplicatedStorage.Shared`) is deleted on sync. Put Studio-made content outside those folders.
To keep a model in git, save it from Studio as `.rbxm` into `assets/` (the only place `.rbxm`
is not gitignored) and map it with `$path` if the game needs it synced.

Edit scripts on disk, never in Studio. Studio edits to synced scripts are overwritten.

## Optional: let the agent see and drive Studio (Roblox Studio MCP server)

Follow [Studio setup](docs/developer-reference.md#optional-let-the-agent-see-and-drive-studio-roblox-studio-mcp-server).
Connect only trusted clients because they can change the place. Load matching Roblox
guides alongside the project skills. Use this repo's layout and conventions.

## Hard rules

Leave Claude settings, hooks and `scripts/check.sh` protected so a session cannot disable its own checks.

1. Clients send intent. The server decides outcomes, prices, damage, cooldowns and rewards.
2. Validate every remote argument on the server with `t`, cap its size and rate-limit per player.
   Do not call `RemoteFunction:InvokeClient` because a client can leave the server waiting forever.
   See `remote-security`.
3. Start every Luau file with `--!strict`. Reserve `:: any` for genuinely dynamic values and explain why.
4. Use `task.wait`, `task.spawn`, `task.defer` and `task.delay`. Do not use legacy `wait`, `spawn` or `delay`.
5. Put scoped connections, instances and threads in a Trove and clean it when the owner goes away.
6. Keep `Init` synchronous. Put yielding calls such as `WaitForChild`, DataStore operations and `task.wait` in `Start`.
7. Require instances only, without string paths.
8. Keep generated `Packages/`, `ServerPackages/`, `DevPackages/`, `sourcemap.json` and built `.rbxl` files out of commits.
9. After adding, moving or renaming any file, run `rojo sourcemap test.project.json -o sourcemap.json`
   so luau-lsp resolves new requires.
10. Keep secrets out of `src/shared/` and `Packages/` because clients download both.

## Optional: prototype solid props with Sculta

Use [sculta](.claude/skills/sculta/SKILL.md) for parametric hard-surface parts, repeated
cutouts and quick shape previews. Use `blender-assets` for the final Roblox mesh. The
skill is bundled here. The Sculta executable is optional.

When combining Sculta and Blender or revising a finished asset, read the
[shared workflow](.claude/skills/blender-assets/references/sculta-workflow.md).
Keep parametric geometry and Blender finishing in separate source files.

Check that Sculta conversion exits successfully before using the output. Old files can
survive failure. Inspect the preview before delivery. For Blender setup and the Windows
workaround see the [asset reference](docs/developer-reference.md#optional-build-3d-assets-with-headless-blender).
Use a trusted environment because Blender MCP runs Python without safeguards.

## Skills (`.claude/skills/`)

| Skill | Use when |
|---|---|
| `game-identity` | defining a game's theme, writing its brief or adapting an existing game to a new theme |
| `game-planning` | planning a game, mode or major feature, choosing a first playable test or resuming a staged build |
| `game-sounds` | designing, mixing or debugging game audio, including late, missing or repetitive effects |
| `verify` | checking the sample shop buttons, purchase messages and coin balance in Studio |
| `shop-purchases` | checking price deductions, ownership, refusals and retries offline |
| `luau-style` | writing or reviewing any `.luau` file; type errors; JS habits that break in Luau |
| `remote-security` | adding or changing a RemoteEvent/RemoteFunction, a purchase, a reward, anything a client can trigger |
| `player-data` | touching `DataService`, ProfileStore, the data template, saving, migrations |
| `react-lua-ui` | anything a player sees on screen: adding or changing a component, label, message, button, panel, HUD or menu; any file in `src/client/UI` or `src/client/Hooks`; showing coins or inventory |
| `rojo-workflow` | adding files, folders, packages; sync problems; project.json, .meta.json, .model.json |
| `roblox-performance` | lag, FPS drops, stutter; visual effects and particles; spinning or animated parts; any per-frame loop (Heartbeat, RenderStepped); many parts; frequent remote traffic |
| `monetization` | anything bought with Robux: developer products, game passes, `ProcessReceipt`, Robux price labels |
| `testing` | writing or running specs; proving a change works with a Studio playtest before calling it done |
| `roblox-map` | designing or reviewing a level, lobby or obstacle course, including spawns, routes, visibility and places where players can get stuck |
| `blender-assets` | building a model, modular piece or VFX texture, fixing an imported mesh, reskinning a model or generating a tileable material in Studio |
| `sculta` | prototyping parametric solid props, patterned cutouts and mechanical shapes with Sculta before Blender export |

`docs/web-dev-mental-model.md` maps web concepts to Roblox for readers coming from web work.
