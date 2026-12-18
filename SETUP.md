# Set up a machine from this repo

If the owner asks to "set up this system from agent-team-process", follow
[docs/optimize.md](docs/optimize.md). Short version:

1. Clone/pull this repo (`~/.agent-team-process` or another path).
2. Install the process kit:
   - Linux / macOS / WSL / Git Bash:
     `scripts/install.sh --global --agent all`
3. Apply every cost/cache optimization (idempotent, backs up every edit):
   - Linux / macOS: `python3 scripts/optimize.py`
   - Windows PowerShell: `py -3 scripts\optimize.py` or `.\scripts\optimize.ps1`
4. Verify with `python3 scripts/optimize.py --dry-run` (should report nothing
   left to change), check the local permafrost health URL printed by the script,
   then restart open Claude Code / Orca chats.

The optimizer configures Claude Code (low default effort, 200k compaction,
bounded tool output, tool-search deferral, managed token discipline), the
effort-policy and orca-foreman skills, Orca bot defaults and SOUL rules (low
default; high for very heavy/risky work or after one low failure; max only
with the owner's explicit approval; DeepSeek 1214 `medium` equals `high`), the
optional permafrost prefix-cache proxy with a cross-platform auto-start hook,
and a Linux systemd user timer that re-applies everything after app updates.
See `docs/optimize.md` and `docs/orca.md` for flags (`--dry-run`, `--no-proxy`,
`--no-orca`, `--no-timer`, `--upstream`, `--proxy-port`) and Windows notes.
