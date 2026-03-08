# Autonomous setup: full vs semi-autonomous

## Full autonomy (hands-off)

- Install **Cursor CLI** so that `agent` is in PATH (see `CURSOR-CLI-INSTALL.md`).
- Put tasks in `tasks.json` with `"status": "pending"`.
- Run from the **666** folder: `.\run-ralph.ps1` (Windows) or `./ralf.sh` (bash).
- Ralph runs tasks one by one, updates `tasks.json` and `progress.txt`, and stops when all are done. No input required.

## Semi-autonomy (no CLI)

- Do **not** install Cursor CLI.
- Run `.\run-ralph.ps1` from the **666** folder.
- When the script says no agent found, it prints a **Composer prompt**.
- Copy the prompt (from "--- Composer prompt" to "--- End prompt ---").
- In Cursor, open **Composer** (Ctrl+I), paste the prompt, and run.
- The AI will work through tasks and update files. For the next batch, run `run-ralph.ps1` again and repeat.

## Note on Claude Desktop

The **Claude desktop app** from claude.ai/download does **not** provide a `claude` command in the terminal. For script-based autonomy you need Cursor CLI (`agent`) or a real Claude CLI in PATH.
