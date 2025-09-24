# Project Overview

This project is a shell script (`codex-tools.sh`) providing a suite of tools to enhance the Codex CLI (v0.39+). It is designed for `bash` and `zsh` environments and utilizes `python3` for complex parsing tasks.

The script's core feature is a "compatible resume" function. It works by parsing session history from `rollout-*.jsonl` files using an embedded Python script, extracting the last N turns of conversation, and injecting them as context into a new prompt. This allows for stateful session resumption without relying on internal or deprecated CLI features.

Other key features include:
- **Dual HOME Profiles**: Manage a separate, isolated `fresh` workspace (`~/.codex_fresh_home`) alongside the default one.
- **Session Management**: Functions to list, resume, and interactively pick sessions from either the default or fresh profile.
- **Notes System**: A comprehensive system to create, manage, and switch between markdown notes. It can snapshot session context and even use the `codex` CLI to generate automatic summaries.
- **Interactive Menu**: A top-level menu (`codex-menu`) that provides easy access to all major functions.

# Key Commands and Functions

The script provides several user-facing functions, which are intended to be run from your shell after sourcing the script.

### Session Management
- `codex-new`: Starts a new session in the isolated "fresh" HOME directory.
- `codex-resume`: Resumes the most recent session from the default HOME.
- `codex-fresh-resume`: Resumes the most recent session from the "fresh" HOME.
- `codex-sessions [n]`: Lists the last `n` (default 10) sessions in the default HOME.
- `codex-fresh-sessions [n]`: Lists the last `n` sessions in the "fresh" HOME.
- `codex-pick-resume [default|fresh]`: Shows an interactive menu to pick a session to resume from the specified HOME.

### Notes System
- `notes-new [scope] [name]`: Creates a new note file and sets it as the current one.
- `notes-list [scope]`: Lists all notes.
- `notes-switch [scope] <pattern>`: Switches the current note to one matching the pattern.
- `notes-archive [scope]`: Archives the current note and starts a new one.
- `notes-open [scope]`: Opens the current note in `$EDITOR`.
- `notes-snap [scope] [turns] [auto|raw]`: Snapshots the last session's context into the current note. With `auto`, it also attempts to generate a summary.

### Main Menu
- `codex-menu`: Displays an interactive menu to access the most common session and note-taking functions.

# Configuration

The script can be configured via environment variables:

- `CODEX_FRESH_HOME`: Path to the isolated, "fresh" HOME directory.
  - **Default**: `$HOME/.codex_fresh_home`
- `CODEX_CTX_MAX_CHARS`: The maximum number of characters to inject as context when resuming a session.
  - **Default**: `12000`
- `CODEX_DEFAULT_TURNS`: The default number of recent conversation turns to use for context.
  - **Default**: `12`

# Running the Tools

To use the tools, source the script in your shell:

```bash
source /path/to/codex-tools.sh
```

To make the functions available in every shell session, add the `source` command to your `~/.bashrc` or `~/.zshrc` file.

# Development Conventions

- The script is written to be compatible with `bash` and `zsh`.
- It uses `set -euo pipefail` for robust error handling.
- Internal helper functions are prefixed with `_cdx_`.
- User-facing functions are organized by prefixes: `codex-` for session management and `notes-` for the notes system.
- It embeds a Python script for JSONL parsing to avoid complex parsing in pure shell.