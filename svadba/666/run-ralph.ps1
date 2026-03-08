# run-ralph.ps1 - Ralph autonomous task runner
# Copy this folder (666) to any project. Run from the 666 folder: .\run-ralph.ps1

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if ($PSVersionTable.PSVersion.Major -ge 6) {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
} else {
    chcp 65001 | Out-Null
}

Write-Host "=== Ralph: autonomous task execution ===" -ForegroundColor Cyan
Write-Host "Working directory: $(Get-Location)" -ForegroundColor Gray
Write-Host ""

if (-not (Test-Path "tasks.json")) {
    Write-Error "tasks.json not found. Run from the folder that contains tasks.json (e.g. the 666 folder)."
    exit 1
}

$pending = (Select-String -Path "tasks.json" -Pattern '"status":\s*"pending"' -AllMatches).Matches.Count
Write-Host "Tasks in queue: $pending" -ForegroundColor Yellow
if ($pending -eq 0) {
    Write-Host "Add tasks with status ""pending"" in tasks.json for Ralph to execute them." -ForegroundColor Gray
}
Write-Host ""

$agent = $null
if (Get-Command codex -ErrorAction SilentlyContinue) {
    $env:RALPH_AGENT = "codex"
    $agent = "codex"
} elseif (Get-Command agent -ErrorAction SilentlyContinue) {
    $env:RALPH_AGENT = "agent"
    $agent = "agent"
} elseif (Get-Command claude -ErrorAction SilentlyContinue) {
    $env:RALPH_AGENT = "claude"
    $agent = "claude"
}

if ($agent) {
    Write-Host "Agent: $agent" -ForegroundColor Green
    Write-Host "Starting ralf.ps1..." -ForegroundColor Gray
    Write-Host ""
    & "$PSScriptRoot\ralf.ps1"
} else {
    Write-Host "No agent (codex, agent, claude) found in PATH." -ForegroundColor Red
    Write-Host ""
    Write-Host "Options:" -ForegroundColor Yellow
    Write-Host "1. Install Cursor CLI (Windows PowerShell, not Cursor terminal):"
    Write-Host "   irm 'https://cursor.com/install?win32=true' | iex"
    Write-Host "   See CURSOR-CLI-INSTALL.md in this folder."
    Write-Host "2. Use Cursor Composer: open Composer (Ctrl+I), paste the prompt below."
    Write-Host ""
    Write-Host "--- Composer prompt (copy) ---" -ForegroundColor Gray
    Write-Host "Working folder: $(Get-Location). Project root: $(Split-Path (Get-Location) -Parent)."
    Write-Host "Execute tasks from tasks.json one by one: find task with status pending and highest priority, do it, set status to done, append progress to progress.txt. Work on ONE task at a time. When done output <promise>COMPLETE</promise>."
    Write-Host "--- End prompt ---" -ForegroundColor Gray
    Write-Host ""
    exit 1
}
