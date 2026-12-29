---
name: verify
description: Drive the sample coin shop in an isolated Roblox Studio playtest to check purchases, refusals and the displayed balance after UI or server changes.
---

# Verify the sample shop

Read the [feature map](features/README.md) first. Use a local solo desktop place.
The template selects ProfileStore.Mock in Studio, so each fresh Play starts with a new profile.
This covers in-session behavior. Use the [testing skill](../../../.claude/skills/testing/SKILL.md)
for Jest and multi-client tests.

## Launch

Use PowerShell 7 on Windows with signed-in Studio, Studio MCP enabled and the pinned tools.
On a fresh checkout run `./scripts/setup.ps1` and follow README trust instructions.
Record `list_roblox_studios` before launching. Leave existing windows and Rojo servers alone.
Run from the repository root and keep the paths for cleanup.

```powershell
$run = New-Item -ItemType Directory -Path ("local-docs/verify/shop-" + [guid]::NewGuid().ToString("N"))
Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Select-Object Id,StartTime,MainWindowTitle | ConvertTo-Json | Set-Content "$run/before.json"
git rev-parse HEAD
git status --short
$place = Join-Path $run.FullName ($run.Name + '.rbxl')
rojo build default.project.json -o $place
if ($LASTEXITCODE) { throw "Build failed" }
$exe = Get-ChildItem "$env:LOCALAPPDATA/Roblox/Versions/*/RobloxStudioBeta.exe" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$p = Start-Process -FilePath $exe.FullName -ArgumentList ('"' + $place + '"') -WindowStyle Hidden -PassThru
$p | Select-Object Id,StartTime,Path | ConvertTo-Json | Set-Content "$run/process.json"
$p.Id
$place
```

Allow up to 180 seconds for a **new** local Edit entry in `list_roblox_studios`
matching the unique filename with `persistedToCloud=false`. Reject ambiguous matches.
Record its ID and supply it as `studio_id` on every targeted call. Check the process
command line against the full path. Load the relevant Studio guides, check
`get_studio_state`, then `start_stop_play` with `{"is_start":true}`.
Wait for Client and Server. Never share control of a playtest. On failure go to Cleanup.

## Doctor

Check the ID, filename, process start time and Play mode before input and after surprises.
Run these read-only `execute_luau` probes. On Client use

```luau
local p = game.Players.LocalPlayer
local app = p.PlayerGui:FindFirstChild("App")
local frame = app and app:FindFirstChild("Frame")
local shop = frame and frame:FindFirstChild("Shop")
if not (shop and app.Enabled and frame.Visible and shop.Visible) then return "LOADING" end
local rows = { balance = frame.Coins.Text, message = shop.Message.Text }
for _, button in shop:GetChildren() do
    if button:IsA("TextButton") and button.Visible and button.AutoButtonColor then
        rows[button.Name] = button.Text
    end
end
return rows
```

On Server use

```luau
local players = game.Players:GetPlayers()
assert(#players == 1, "Expected a solo playtest")
return players[1]:GetAttribute("Coins")
```

Poll for up to 60 seconds at startup. Require server 100, client `Coins: 100`,
empty message and the three enabled buttons in the map. After a purchase require
the expected new balance instead. On timeout inspect `get_console_output` and stop.
Relaunch a fresh Play for a new baseline rather than changing a profile.

## Drive

Use Client `user_mouse_input` with this payload and the recorded Studio ID.
Replace only the final button name as specified in each recipe.

```json
{"datamodel_type":"Client","actions":[{"action":"mouseButtonClick","mouse_button":"left","instance_path":"LocalPlayer.PlayerGui.App.Frame.Shop.party_hat"}]}
```

Poll Doctor for up to ten seconds per click. Wait for the expected message, active
buttons and matching server and client balances before the next click. Never invoke
remotes or setters to simulate player input.

## Evidence

Write `$run/proof.json` with revision, dirty paths, place, ID, ordered inputs, before
and after probes, server balance and console output. Save screenshots there for visual
claims. Record failures. Game errors fail the run. Confirm ownership by retrying the
purchase. The server exposes coins but no inventory attribute. This cannot prove live
saves or Robux processing. Mock only external boundaries already isolated by the game.
For dry runs check actual file, network or revision changes before claiming isolation.

## Cleanup

On success or failure stop only the Play you started with `start_stop_play`
and `{"is_start":false}`. Confirm Edit. If Play never started skip the stop.
For the unedited temporary window, recover `$run` and `$place` from Launch if needed.

```powershell
$record = Get-Content "$run/process.json" -Raw | ConvertFrom-Json
$p = Get-Process -Id $record.Id -ErrorAction SilentlyContinue
if ($p) {
    $cmd = (Get-CimInstance Win32_Process -Filter "ProcessId=$($p.Id)").CommandLine
    if ($p.StartTime -ne [datetime]$record.StartTime -or !$cmd.Contains($place)) { throw "Owner mismatch" }
    if (!$p.CloseMainWindow() -or !$p.WaitForExit(15000)) { throw "Inspect before closing" }
}
```

For a stalled close follow the testing skill's ownership checks. Recheck the full path,
PID, start time and window title. Inspect Edit for unsaved changes, including
`return game:GetService("ChangeHistoryService"):GetCanUndo()`. If the window is
still the untouched disposable build, use `Stop-Process -InputObject $p` and wait
for exit. Recheck the PID even if the wait times out. Preserve uncertain windows
and unsaved edits. Confirm the PID exited and the ID vanished from
`list_roblox_studios`. Remove only the recorded disposable place and any leftover
lock with `Remove-Item -LiteralPath`. Reopen proof.json and verify the actions and results.

## Helpers

The PowerShell blocks and listed Studio MCP calls are the entire harness.
