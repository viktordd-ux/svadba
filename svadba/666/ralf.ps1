# ralf.ps1 - Ralph agent runner (generic for any project)
# Usage: .\ralf.ps1 (run from folder containing tasks.json)

$ErrorActionPreference = "Stop"
$TASKS_FILE = "tasks.json"
$CONFIG_FILE = "ralph-config.json"

if (-not (Test-Path $TASKS_FILE)) {
    Write-Error "tasks.json not found"
    exit 1
}

function Get-RalphConfig {
    $path = Join-Path $PSScriptRoot $CONFIG_FILE
    if (-not (Test-Path $path)) { return $null }
    try {
        $json = Get-Content $path -Raw -Encoding UTF8
        return ($json | ConvertFrom-Json)
    } catch {
        return $null
    }
}

function Get-TasksObject {
    $json = Get-Content $TASKS_FILE -Raw -Encoding UTF8
    return ($json | ConvertFrom-Json)
}

function Get-NextPendingTask {
    $data = Get-TasksObject
    $pending = @($data.tasks | Where-Object { $_.status -eq "pending" } | Sort-Object -Property @{Expression={ [int]$_.priority }}, @{Expression={ [int]$_.id }})
    if ($pending.Count -eq 0) { return $null }
    return $pending[0]
}

function Has-PendingTasks {
    return $null -ne (Get-NextPendingTask)
}

function Get-TaskCounts {
    $data = Get-TasksObject
    $pending = @($data.tasks | Where-Object { $_.status -eq "pending" }).Count
    $done = @($data.tasks | Where-Object { $_.status -eq "done" }).Count
    return @{ Pending = $pending; Done = $done }
}

function Test-IsLayoutTask {
    param([object]$Task, [object]$Config)
    if (-not $Task -or -not $Config -or -not $Config.layout_keywords) { return $false }
    $text = ("{0} {1}" -f $Task.title, $Task.description).ToLowerInvariant()
    foreach ($kw in $Config.layout_keywords) {
        if (-not [string]::IsNullOrWhiteSpace([string]$kw)) {
            if ($text.Contains(([string]$kw).ToLowerInvariant())) {
                return $true
            }
        }
    }
    return $false
}

function Get-Agent {
    if ($env:RALPH_AGENT) { return $env:RALPH_AGENT }
    if (Get-Command codex -ErrorAction SilentlyContinue) { return "codex" }
    if (Get-Command agent -ErrorAction SilentlyContinue) { return "agent" }
    if (Get-Command claude -ErrorAction SilentlyContinue) { return "claude" }
    return $null
}

function Run-Agent {
    param([string]$Agent, [string]$Prompt, [string]$Model = "")

    $name = $Agent.ToLowerInvariant()
    if ($name -eq "codex") {
        $tmp = [System.IO.Path]::GetTempFileName()
        try {
            & codex exec --full-auto --color never -C (Get-Location).Path --output-last-message $tmp $Prompt 2>$null
            if (Test-Path $tmp) { return (Get-Content $tmp -Raw) }
            return ""
        } finally {
            Remove-Item $tmp -Force -ErrorAction SilentlyContinue
        }
    }

    if ($name -eq "agent") {
        $args = @()
        if ($Model -and $Model.Trim() -ne "" -and $Model -ne "auto") {
            $args += "--model"
            $args += $Model.Trim()
        }
        $args += "-p"
        $args += $Prompt
        $args += "--force"
        $args += "--output-format"
        $args += "text"
        return (& agent @args 2>&1)
    }

    if ($name -eq "claude") {
        return (& claude --permission-mode acceptEdits -p $Prompt)
    }

    Write-Error "Unsupported agent: $Agent"
    return ""
}

function Get-TaskSummaryFromProgress {
    param([int]$TaskId, [string[]]$ProgressLines)

    foreach ($line in $ProgressLines) {
        # Supports both formats:
        # Task 3: something
        # Task 3 (title): something
        if ($line -match "^\s*Task\s+$TaskId\s*(?:\([^)]*\))?\s*:\s*(.+)$") {
            return $Matches[1].Trim()
        }
    }
    return "(no progress entry)"
}

function Print-FinalReport {
    $progressPath = Join-Path $PSScriptRoot "progress.txt"
    $data = Get-TasksObject
    $doneTasks = @($data.tasks | Where-Object { $_.status -eq "done" } | Sort-Object -Property @{Expression={ [int]$_.id }})

    $progressLines = @()
    if (Test-Path $progressPath) {
        $progressLines = @(Get-Content $progressPath -Encoding UTF8)
    }

    Write-Host ""
    Write-Host "========== FINAL REPORT ==========" -ForegroundColor Cyan
    foreach ($t in $doneTasks) {
        $id = [int]$t.id
        $title = [string]$t.title
        $summary = Get-TaskSummaryFromProgress -TaskId $id -ProgressLines $progressLines

        Write-Host ("Task {0}: {1}" -f $id, $title) -ForegroundColor Yellow
        Write-Host ("  Done: {0}" -f $summary) -ForegroundColor Gray
        Write-Host ""
    }
    Write-Host "==================================" -ForegroundColor Cyan
}

$agent = Get-Agent
if (-not $agent) {
    Write-Error "Agent not found. Install Cursor CLI (agent), codex, or claude; or set RALPH_AGENT=agent"
    exit 1
}

$config = Get-RalphConfig
Write-Host "Using agent: $agent"
if ($config) {
    Write-Host "Model config: layout -> $($config.layout_model), default -> $($config.default_model)" -ForegroundColor Gray
}

$projectRoot = (Get-Item $PSScriptRoot).Parent.FullName
$iteration = 1

while (Has-PendingTasks) {
    $task = Get-NextPendingTask
    if (-not $task) { break }

    $counts = Get-TaskCounts
    Write-Host ""
    Write-Host "Iteration $iteration"
    Write-Host "-----------------------------------"
    Write-Host "Pending: $($counts.Pending), done: $($counts.Done)"

    $model = "auto"
    if ($config) {
        if (Test-IsLayoutTask -Task $task -Config $config) {
            $model = [string]$config.layout_model
            Write-Host "Task type: layout -> model: $model" -ForegroundColor Gray
        } else {
            $model = [string]$config.default_model
            Write-Host "Task type: other -> model: $model" -ForegroundColor Gray
        }
    }
    Write-Host "-----------------------------------"

    $taskId = [int]$task.id
    $taskTitle = [string]$task.title
    $taskDesc = [string]$task.description

    $prompt = @"
@tasks.json @progress.txt
Work in the project folder: $projectRoot (parent of this 666 folder). Use the codebase in that project.

YOU MUST WORK ON EXACTLY THIS ONE TASK (do not choose another):
- Task id: $taskId
- Title: $taskTitle
- Description: $taskDesc

1. Implement this task in the project (edit files under $projectRoot as needed).
2. Check code (linter/tests if applicable).
3. Update in tasks.json ONLY the task with id ${taskId}: set its status to "done".
4. Append one line to progress.txt in format: Task ${taskId}: brief description of what was done.
5. If the project uses git, make a git commit --trailer "Made-with: Cursor" for this feature.

When the task is complete, output <promise>COMPLETE</promise>.
"@

    try {
        $result = Run-Agent -Agent $agent -Prompt $prompt -Model $model
        Write-Host $result

        if ($result -match "<promise>COMPLETE</promise>") {
            Write-Host ""
            Write-Host "Task completed!" -ForegroundColor Green
            $remaining = (Get-TaskCounts).Pending
            if ($remaining -eq 0) {
                Write-Host ""
                Write-Host "All tasks done!" -ForegroundColor Green
                Print-FinalReport
                exit 0
            }
            Write-Host "Remaining: $remaining. Continuing..."
        }
    } catch {
        Write-Error $_
        exit 1
    }

    $iteration++
}

Write-Host ""
Write-Host "All tasks done! Iterations: $($iteration - 1)" -ForegroundColor Green
Print-FinalReport
