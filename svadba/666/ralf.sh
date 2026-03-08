#!/bin/bash
# ralf.sh - Ralph agent runner for macOS/Linux/WSL (generic for any project)
# Usage: RALPH_AGENT=agent ./ralf.sh  (run from folder containing tasks.json)

set -e
TASKS_FILE="tasks.json"

resolve_agent() {
    if [[ -n "${RALPH_AGENT:-}" ]]; then echo "$RALPH_AGENT"; return 0; fi
    if command -v agent >/dev/null 2>&1; then echo "agent"; return 0; fi
    if command -v codex >/dev/null 2>&1; then echo "codex"; return 0; fi
    if command -v claude >/dev/null 2>&1; then echo "claude"; return 0; fi
    return 1
}

run_agent() {
    local agent="$1" prompt="$2"
    case "$agent" in
        agent)
            agent -p "$prompt" --force --output-format text
            ;;
        codex)
            local out=$(mktemp -t ralf_codex.XXXXXX)
            codex exec --full-auto --color never -C "$PWD" --output-last-message "$out" "$prompt" 2>/dev/null
            cat "$out"; rm -f "$out"
            ;;
        claude)
            claude --permission-mode acceptEdits -p "$prompt"
            ;;
        *)
            echo "Unsupported agent: $agent" >&2; return 1
            ;;
    esac
}

has_pending_tasks() {
    [[ $(grep -c '"status":\s*"pending"' "$TASKS_FILE" 2>/dev/null || echo 0) -gt 0 ]]
}

[[ -f "$TASKS_FILE" ]] || { echo "tasks.json not found"; exit 1; }
agent=$(resolve_agent) || { echo "Install agent/codex/claude or set RALPH_AGENT"; exit 1; }

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
iteration=1

while has_pending_tasks; do
    echo "Iteration $iteration"
    echo "-----------------------------------"
    pending=$(grep -c '"status": "pending"' "$TASKS_FILE" 2>/dev/null || echo 0)
    done_count=$(grep -c '"status": "done"' "$TASKS_FILE" 2>/dev/null || echo 0)
    echo "Pending: $pending, done: $done_count"
    echo "-----------------------------------"

    prompt="@tasks.json @progress.txt
Work in project: $PROJECT_ROOT. Use the codebase there.
1. Find task with highest priority and status \"pending\". Work ONLY on that one.
2. Implement in the project. 3. Update task status to \"done\". 4. Append progress to progress.txt.
5. Git commit if applicable. Output <promise>COMPLETE</promise> when done."

    result=$(run_agent "$agent" "$prompt")
    echo "$result"

    if [[ "$result" == *"<promise>COMPLETE</promise>"* ]]; then
        echo "Task completed!"
        remaining=$(grep -c '"status": "pending"' "$TASKS_FILE" 2>/dev/null || echo 0)
        [[ $remaining -eq 0 ]] && { echo "All tasks done!"; exit 0; }
        echo "Remaining: $remaining. Continuing..."
    fi
    ((iteration++))
done

echo "All tasks done! Iterations: $((iteration-1))"
