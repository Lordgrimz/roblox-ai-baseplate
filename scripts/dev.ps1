# Windows VS Code entry point. Use the same startup and owner tracking as Git Bash.
# Use Git for Windows' Bash explicitly because bash.exe on PATH may be WSL.
$gitCore = git --exec-path
if ($LASTEXITCODE -ne 0 -or -not $gitCore) {
    Write-Error "Git for Windows is required to start the dev loop."
    exit 1
}
$bash = Join-Path $gitCore "../../../bin/bash.exe"
if (-not (Test-Path -LiteralPath $bash -PathType Leaf)) {
    Write-Error "Could not find Git Bash beside Git for Windows."
    exit 1
}
Push-Location (Join-Path $PSScriptRoot "..")
try {
    & $bash scripts/dev.sh @args
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
