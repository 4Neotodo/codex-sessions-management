# Codex Sessions Management Tools

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell Script](https://img.shields.io/badge/shell-script-blue)](/codex-tools.sh)
[![Python](https://img.shields.io/badge/python-3-blue.svg)](/codex-tools.sh)

A collection of pragmatic shell tools to enhance the [Codex CLI](https://github.com/google/codex-cli) (v0.39+) experience. It fixes session workflows, introduces isolated profiles, and adds a powerful notes system.

Designed for `bash` and `zsh`, yet has not being tested on Linux, WSL, and macOS.

---

## Features

- ✅ **Compatible Resume**: Reliably resume any session by parsing `rollout-*.jsonl` history, without using unstable internal CLI features.
- ✅ **Dual HOME Profiles**: Maintain a clean, isolated `fresh` workspace (`~/.codex_fresh_home`) alongside your default one. Ideal for starting new projects or testing.
- ✅ **Interactive Menu**: A single `codex-menu` command gives you access to all key functions: resume, new session, list sessions, and create notes.
- ✅ **Powerful Notes System**:
    - Snapshot conversations into markdown files (`notes-snap`).
    - Automatically generate summaries of your sessions using Codex itself.
    - Easily create, list, switch, and archive notes.

---

## Install

1.  **Download the script:**
    ```bash
    curl -o ~/codex-tools.sh https://raw.githubusercontent.com/4Neotodo/codex-sessions-management/main/codex-tools.sh
    ```

2.  **Load it in your shell:**
    ```bash
    # Add this line to your ~/.bashrc or ~/.zshrc
    echo 'source ~/codex-tools.sh' >> ~/.bashrc

    # Reload your shell to apply changes
    source ~/.bashrc
    ```
    *If you use zsh, replace `.bashrc` with `.zshrc`.*

---

## Quick Start

- **Resume latest session (default HOME):**
  ```bash
  codex-resume
  ```

- **Start a new, clean session (fresh HOME):**
  ```bash
  codex-new
  ```
  *(The first time, it may ask you to log in to Codex. This login is then reused within the fresh HOME.)*

- **The one-key menu to rule them all:**
  ```bash
  codex-menu
  ```
  ![Menu Screenshot](https://raw.githubusercontent.com/4Neotodo/codex-sessions-management/main/assets/menu-screenshot.png)
  Use keys `1-7` to manage sessions and `8-9` to snapshot conversations to your notes.

---

## Commands

### Session Management
- `codex-new`: Starts a new session in the isolated "fresh" HOME.
- `codex-resume`: Resumes the most recent session from the default HOME.
- `codex-fresh-resume`: Resumes the most recent session from the "fresh" HOME.
- `codex-sessions [n]`: Lists the last `n` (default 10) sessions in the default HOME.
- `codex-fresh-sessions [n]`: Lists the last `n` sessions in the "fresh" HOME.
- `codex-pick-resume [default|fresh]`: Shows an interactive menu to pick a session to resume.

### Notes System
- `notes-new [scope] [name]`: Creates a new note file and sets it as the current one.
- `notes-list [scope]`: Lists all notes.
- `notes-switch [scope] <pattern>`: Switches the current note to one matching the pattern.
- `notes-archive [scope]`: Archives the current note and starts a new one.
- `notes-open [scope]`: Opens the current note in `$EDITOR`.
- `notes-snap [scope] [turns] [auto|raw]`: Snapshots the last session's context into the current note. With `auto`, it also generates a summary.

---

## Concepts

### Dual HOME Profiles
The script manages two separate Codex environments:
- **Default HOME**: Uses your standard `~/.codex` directory. History is stored in `~/.codex/sessions/**/rollout-*.jsonl`.
- **Fresh HOME**: Uses an isolated `~/.codex_fresh_home` directory. This keeps its own history, logins, and notes, preventing cross-contamination.

You can switch between them by running `codex` (default) or `codex-new` (fresh).

### Compatible Resume
Since `experimental_resume` was changed in Codex v0.39+, this script implements a more robust resume method. It reads the session history directly from the `rollout-*.jsonl` file, extracts the last N turns of conversation, and injects them as context into the very first prompt of a new session. This ensures your session's state is restored correctly.

---

## Configuration

You can customize the script's behavior by setting these environment variables (e.g., `export CODEX_DEFAULT_TURNS=8` in your `.bashrc`):

- `CODEX_FRESH_HOME`: Path to the isolated "fresh" HOME directory.
  - **Default**: `$HOME/.codex_fresh_home`
- `CODEX_CTX_MAX_CHARS`: The maximum number of characters to inject as context when resuming.
  - **Default**: `12000`
- `CODEX_DEFAULT_TURNS`: The default number of recent conversation turns to use for context.
  - **Default**: `12`

---

## Troubleshooting

- **"Resume still empty / no context"**:
  1. Run `codex-sessions` (or `codex-fresh-sessions`) to verify that sessions are being detected.
  2. Run the internal helper to see the extracted context: `_cdx_ctx_from_jsonl "/path/to/your/rollout-....jsonl" 12`. You should see `[user]` and `[assistant]` lines. If not, please open an issue.

- **"Fresh HOME asks to login again"**:
  This is expected. The fresh HOME is a completely separate profile. After you log in once, the credentials will be remembered within `~/.codex_fresh_home`.

---

## Contributing

Pull Requests are welcome! Some ideas for improvement:
- Support for selecting and merging multiple sessions.
- "Post-exit hooks" to automatically snapshot a session when Codex exits.
- Key bindings for iTerm, WezTerm, or other terminal emulators.

---

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

&copy; 2025 Neo & Contributors

***

<br>

# Codex 会话管理工具

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell Script](https://img.shields.io/badge/shell-script-blue)](/codex-tools.sh)
[![Python](https://img.shields.io/badge/python-3-blue.svg)](/codex-tools.sh)

一套用于增强 [Codex CLI](https://github.com/google/codex-cli) (v0.39+) 体验的 Shell 工具。它修复了会话工作流，引入了隔离的配置文件，并增加了一套强大的笔记系统。

专为 `bash` 和 `zsh` 设计，但尚未在 Linux、WSL 和 macOS 上测试通过。

---

## 功能特性

- ✅ **兼容性会话恢复 (Compatible Resume)**：通过解析 `rollout-*.jsonl` 历史记录，可靠地恢复任何会话，无需依赖不稳定的内部 CLI 功能。
- ✅ **双 HOME 配置**：在默认工作区之外，维护一个干净、隔离的 `fresh` 工作区 (`~/.codex_fresh_home`)。非常适合用于开启新项目或进行测试。
- ✅ **交互式菜单**：只需一个 `codex-menu` 命令，即可访问所有关键功能：恢复会话、新建会话、列出历史和创建笔记。
- ✅ **强大的笔记系统**：
    - 将对话快照保存到 Markdown 文件 (`notes-snap`)。
    - 利用 Codex 自身能力自动生成会话摘要。
    - 轻松创建、列出、切换和归档笔记。

---

## 安装

1.  **下载脚本:**
    ```bash
    curl -o ~/codex-tools.sh https://raw.githubusercontent.com/4Neotodo/codex-sessions-management/main/codex-tools.sh
    ```

2.  **在 Shell 中加载:**
    ```bash
    # 将此行添加到 ~/.bashrc 或 ~/.zshrc
    echo 'source ~/codex-tools.sh' >> ~/.bashrc

    # 重新加载 shell 以应用更改
    source ~/.bashrc
    ```
    *如果你使用 zsh，请将 `.bashrc` 替换为 `.zshrc`。*

---

## 快速上手

- **恢复最近的会话 (默认 HOME):**
  ```bash
  codex-resume
  ```

- **开启一个全新的会话 (fresh HOME):**
  ```bash
  codex-new
  ```
  *(首次运行时，它可能会要求你登录 Codex。该登录信息将在 fresh HOME 中被复用。)*

- **一键直达的快捷菜单:**
  ```bash
  codex-menu
  ```
  ![菜单截图](https://raw.githubusercontent.com/4Neotodo/codex-sessions-management/main/assets/menu-screenshot.png)
  使用数字键 `1-7` 管理会话，`8-9` 将对话快照存入笔记。

---

## 命令详解

### 会话管理
- `codex-new`: 在隔离的 "fresh" HOME 中启动一个新会话。
- `codex-resume`: 恢复默认 HOME 中最近的会话。
- `codex-fresh-resume`: 恢复 "fresh" HOME 中最近的会话。
- `codex-sessions [n]`: 列出默认 HOME 中最近的 `n` (默认 10) 个会话。
- `codex-fresh-sessions [n]`: 列出 "fresh" HOME 中最近的 `n` 个会话。
- `codex-pick-resume [default|fresh]`: 显示一个交互式菜单，用于选择要恢复的会话。

### 笔记系统
- `notes-new [scope] [name]`: 创建一个新的笔记文件，并将其设为当前笔记。
- `notes-list [scope]`: 列出所有笔记。
- `notes-switch [scope] <pattern>`: 根据关键词切换当前笔记。
- `notes-archive [scope]`: 归档当前笔记并创建一个新笔记。
- `notes-open [scope]`: 在 `$EDITOR` 中打开当前笔记。
- `notes-snap [scope] [turns] [auto|raw]`: 将最近会话的上下文快照追加到当前笔记中。使用 `auto` 模式会自动生成摘要。

---

## 核心概念

### 双 HOME 配置
脚本管理两个独立的 Codex 环境：
- **默认 HOME**: 使用标准的 `~/.codex` 目录。历史记录存储在 `~/.codex/sessions/**/rollout-*.jsonl`。
- **Fresh HOME**: 使用隔离的 `~/.codex_fresh_home` 目录。它拥有自己的历史记录、登录信息和笔记，防止项目间交叉污染。

你可以通过运行 `codex` (默认) 或 `codex-new` (fresh) 来在它们之间切换。

### 兼容性会话恢复
由于 `experimental_resume` 在 Codex v0.39+ 中发生了变化，此脚本实现了一种更稳健的恢复方法。它直接从 `rollout-*.jsonl` 文件中读取会话历史，提取最后 N 轮对话，并将其作为上下文注入到一个新会话的第一个提示中。这确保了你的会话状态能够被正确恢复。

---

## 配置

你可以通过设置以下环境变量来定制脚本的行为 (例如，在 `.bashrc` 中添加 `export CODEX_DEFAULT_TURNS=8`):

- `CODEX_FRESH_HOME`: 隔离的 "fresh" HOME 目录的路径。
  - **默认值**: `$HOME/.codex_fresh_home`
- `CODEX_CTX_MAX_CHARS`: 恢复会话时注入的最大字符数。
  - **默认值**: `12000`
- `CODEX_DEFAULT_TURNS`: 用于上下文恢复的最近对话轮数。
  - **默认值**: `12`

---

## 问题排查

- **"恢复后会话仍然是空的 / 没有上下文"**:
  1. 运行 `codex-sessions` (或 `codex-fresh-sessions`) 确认脚本能检测到会话。
  2. 运行内部辅助函数查看提取的上下文: `_cdx_ctx_from_jsonl "/path/to/your/rollout-....jsonl" 12`。你应该能看到 `[user]` 和 `[assistant]` 的对话行。如果没有，请提一个 Issue。

- **"Fresh HOME 再次要求登录"**:
  这是正常现象。Fresh HOME 是一个完全独立的配置文件。在你登录一次之后，凭据将被保存在 `~/.codex_fresh_home` 中。

---

## 贡献

欢迎提交 Pull Requests！一些改进建议：
- 支持选择并合并多个会话的上下文。
- 添加 "post-exit hooks"，在 Codex 退出时自动为会话生成快照。
- 为 iTerm、WezTerm 或其他终端模拟器添加快捷键绑定。

---

## 许可证

本项目采用 MIT 许可证。详情请见 [LICENSE](LICENSE) 文件。

&copy; 2025 Neo & 贡献者们
