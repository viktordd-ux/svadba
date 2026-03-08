# Ralph — autonomous task runner (666)

Portable kit for any project. Copy the **666** folder into a new project and run tasks via Ralph (voice or script) in autonomous mode.

## Quick start

1. **Copy** the entire `666` folder into your project root (e.g. `my-project/666/`).
2. **Add tasks** in `666/tasks.json`: each task has `id`, `title`, `description`, `priority`, `status`. Use `"status": "pending"` for tasks to run.
3. **Run Ralph** from the `666` folder:
   - **Windows:** `.\run-ralph.ps1`
   - **macOS/Linux/WSL:** `chmod +x ralf.sh` then `./ralf.sh` (or `RALPH_AGENT=agent ./ralf.sh`).

Ralph will pick the highest-priority pending task, run the agent (Cursor CLI `agent`, or `codex`/`claude`), implement it, update `tasks.json` and `progress.txt`, then continue until all tasks are done.

## Requirements

- **Full autonomy:** Cursor CLI (`agent`) in PATH. Install from **Windows PowerShell** (not Cursor terminal):  
  `irm 'https://cursor.com/install?win32=true' | iex`  
  See `CURSOR-CLI-INSTALL.md` in this folder.
- **Semi-autonomy:** If no CLI is installed, `run-ralph.ps1` prints a Composer prompt — copy it into Cursor Composer (Ctrl+I) and run there.

## Files in 666

| File | Purpose |
|------|--------|
| `run-ralph.ps1` | Entry point (Windows). Detects agent, runs `ralf.ps1`. |
| `ralf.ps1` | Task loop: reads `tasks.json`, calls agent, updates status and `progress.txt`. |
| `ralf.sh` | Same for macOS/Linux/WSL. |
| `tasks.json` | Task list. Add items with `"status": "pending"`. |
| `progress.txt` | Log of completed tasks (one line per task). |
| `README.md` | This file. |
| `ИНСТРУКЦИЯ.md` | **Пошаговая инструкция на русском** — как работать в новом проекте после добавления 666. |
| `CURSOR-CLI-INSTALL.md` | How to install Cursor CLI (`agent`). |
| `AUTONOMOUS-SETUP.md` | Full vs semi-autonomous setup. |

## Dictating tasks by voice

Add tasks to `tasks.json` in the same format (or dictate to the AI to append them). Example:

```json
{
  "id": 2,
  "title": "Add contact form",
  "description": "Add a contact form on the Contact page with name, email, message.",
  "priority": 1,
  "status": "pending"
}
```

Then run `.\run-ralph.ps1` from the `666` folder. Ralph works in the **parent** of `666` (your project root).

## Tips

- Keep script messages in Latin/English to avoid encoding issues in PowerShell.
- For full hands-off: install Cursor CLI and run `.\run-ralph.ps1`; no further input needed.
- To run from project root: `.\666\run-ralph.ps1` (Windows) or `./666/ralf.sh` (bash).
