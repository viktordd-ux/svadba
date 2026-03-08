# Install Cursor CLI (for Ralph autonomous mode)

Official: [Cursor CLI — Installation](https://cursor.com/docs/cli/installation).

## Windows

1. Open **Windows PowerShell** (Start → PowerShell), **not** the Cursor terminal.
2. Run:
   ```powershell
   irm 'https://cursor.com/install?win32=true' | iex
   ```
3. If `agent` is not in PATH: add the install folder (e.g. `%USERPROFILE%\.local\bin`) to **Environment Variables → User → Path**.
4. Verify: `agent --version`.

If you get "powershell not recognized", the install script was run inside Cursor's terminal — run the same command in **system** Windows PowerShell instead.

## macOS / Linux / WSL

```bash
curl https://cursor.com/install -fsS | bash
# If needed: export PATH="$HOME/.local/bin:$PATH"
agent --version
```

## Run Ralph after install

From the **666** folder:

- Windows: `.\run-ralph.ps1`
- Bash: `./ralf.sh` or `RALPH_AGENT=agent ./ralf.sh`

Ralph will use `agent` automatically when it is in PATH.
