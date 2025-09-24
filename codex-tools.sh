#!/usr/bin/env bash
# codex-tools.sh
# Utilities for Codex CLI 0.39+:
# - Dual HOME profiles (default & fresh)
# - Resume via “compatible injection” from JSONL (no hidden configs)
# - Session menu
# - Notes system (latest-session.md) with snapshots & multi-note management
# Author: Neo & ChatGPT
# License: MIT

set -euo pipefail

# ----------------- Config -----------------
# New HOME for clean sessions (persistent, isolated from default HOME)
export CODEX_FRESH_HOME="${CODEX_FRESH_HOME:-$HOME/.codex_fresh_home}"

# Max characters injected into the first prompt (safety for long contexts)
export CODEX_CTX_MAX_CHARS="${CODEX_CTX_MAX_CHARS:-12000}"

# Default number of messages to pull from session when resuming or snapshotting
export CODEX_DEFAULT_TURNS="${CODEX_DEFAULT_TURNS:-12}"

# ----------------- Helpers -----------------

# List last N session JSONL files in a dir
_cdx_list_dir() {
  local dir="$1" n="${2:-10}"
  [ -d "$dir" ] || return 1
  find "$dir" -type f -name 'rollout-*.jsonl' \
    -printf '%TY-%Tm-%Td %TT  %p\n' 2>/dev/null | sort -r | head -n "$n"
}

# Get latest session file path in a dir
_cdx_last_file() {
  local dir="$1"
  find "$dir" -type f -name 'rollout-*.jsonl' \
    -printf '%T@|%p\n' 2>/dev/null | sort -t'|' -nr | head -n1 | cut -d'|' -f2-
}

# Universal parser: read a JSONL session, extract last N messages into plain text
# Usage: _cdx_ctx_from_jsonl /path/to/rollout.jsonl [turns=16]
_cdx_ctx_from_jsonl() {
  local file="$1" turns="${2:-16}" max="${CODEX_CTX_MAX_CHARS}"
  python3 - "$file" "$turns" "$max" <<'PY'
import json, sys
path = sys.argv[1]
turns = int(sys.argv[2]) if len(sys.argv)>2 else 16
MAX = int(sys.argv[3]) if len(sys.argv)>3 else 12000

def norm_role(r):
    if not r: return 'system'
    r = r.lower()
    if r in ('assistant','model','bot','ai'): return 'assistant'
    if r in ('user','human'): return 'user'
    if r in ('system','sys'): return 'system'
    return r

def extract_from_obj(obj, sink):
    # A) messages: [ {role, content|text|body|parts} ]
    msgs = obj.get('messages')
    if isinstance(msgs, list):
        for m in msgs:
            if not isinstance(m, dict): continue
            role = norm_role(m.get('role') or m.get('speaker') or m.get('type'))
            content = m.get('content') or m.get('text') or m.get('body') or ''
            if isinstance(content, dict):
                content = content.get('text') or content.get('body') or ''
            if not content and isinstance(m.get('parts'), list):
                content = ' '.join([p.get('text','') if isinstance(p,dict) else str(p) for p in m['parts']])
            if content: sink.append((role, str(content)))
    # B) single-record: message/delta/data/payload
    for key in ('message','delta','data','payload'):
        m = obj.get(key)
        if isinstance(m, dict):
            role = norm_role(m.get('role') or obj.get('role') or m.get('speaker') or m.get('type'))
            content = m.get('content') or m.get('text') or m.get('body') or ''
            if isinstance(content, dict):
                content = content.get('text') or content.get('body') or ''
            if content: sink.append((role, str(content)))
    # C) flat: {role, content|text|body}
    role = norm_role(obj.get('role'))
    content = obj.get('content') or obj.get('text') or obj.get('body')
    if content: sink.append((role, str(content)))

try:
    lines = open(path,'r',encoding='utf-8',errors='ignore').read().splitlines()
except Exception:
    print("[system] (no prior messages)"); sys.exit(0)

sink = []
for ln in lines:
    ln = ln.strip()
    if not ln: continue
    try:
        obj = json.loads(ln)
    except Exception:
        continue
    if isinstance(obj, dict):
        extract_from_obj(obj, sink)

clean = []
for role, content in sink:
    content = (content or '').strip()
    if not content: continue
    if role == 'system' and content.lower() in ('', '(no prior messages)'): continue
    clean.append((role, content))

if not clean:
    print("[system] (no prior messages)"); sys.exit(0)

out = clean[-turns:]
buf, total = [], 0
for role, content in out:
    line = f"[{role}] {content}"
    if total + len(line) > MAX:
        break
    buf.append(line)
    total += len(line)
print("\n".join(buf))
PY
}

# Inject parsed context as the first prompt (compatible resume)
# Usage: _cdx_compat_resume_file file [home] [turns=16]
_cdx_compat_resume_file() {
  local file="$1" home="${2:-}" turns="${3:-$CODEX_DEFAULT_TURNS}"
  [ -f "$file" ] || { echo "[compat] file not found: $file"; return 1; }
  local ctx; ctx="$(_cdx_ctx_from_jsonl "$file" "$turns")"
  local prompt
  prompt=$'请你在同一会话中延续以下历史（只作背景，不要逐字复述）：\n--- 最近片段 ---\n'"$ctx"$'\n---\n从上次语境继续：先用3-5点回顾，再推进。'
  if [ -n "$home" ]; then HOME="$home" codex "$prompt"; else codex "$prompt"; fi
}

# (Optional) native resume attempt; may be ignored in 0.39+
_cdx_native_resume_file() {
  local file="$1" home="${2:-}"
  local json_value; json_value=$(printf '%s' "$file" | sed 's/"/\\"/g')
  if [ -n "$home" ]; then HOME="$home" codex -c "experimental_resume=\"$json_value\""
  else codex -c "experimental_resume=\"$json_value\""; fi
}

# ----------------- Sessions (default & fresh HOME) -----------------

# Starts a new session in the isolated "fresh" HOME directory.
# 在隔离的 "fresh" HOME 目录中启动一个新会话。
codex-new() {
  mkdir -p "$CODEX_FRESH_HOME"
  echo "[codex-new] profile: $CODEX_FRESH_HOME"
  HOME="$CODEX_FRESH_HOME" codex "$@"
}

# Lists the last N sessions in the default HOME.
# 列出默认 HOME 中最近的 N 个会话。
codex-sessions()       { _cdx_list_dir "$HOME/.codex/sessions" "${1:-10}"             || echo "[codex-sessions] no sessions"; }
# Lists the last N sessions in the "fresh" HOME.
# 列出 "fresh" HOME 中最近的 N 个会话。
codex-fresh-sessions() { _cdx_list_dir "$CODEX_FRESH_HOME/.codex/sessions" "${1:-10}" || echo "[codex-fresh-sessions] no sessions"; }

# Resumes the most recent session from the default HOME.
# 恢复默认 HOME 中最近的会话。
codex-resume() {
  local last; last=$(_cdx_last_file "$HOME/.codex/sessions")
  [ -n "$last" ] || { echo "[codex-resume] no sessions"; return 1; }
  echo "[codex-resume] Compat resume: $last"
  _cdx_compat_resume_file "$last"
}

# Resumes the most recent session from the "fresh" HOME.
# 恢复 "fresh" HOME 中最近的会话。
codex-fresh-resume() {
  local last; last=$(_cdx_last_file "$CODEX_FRESH_HOME/.codex/sessions")
  [ -n "$last" ] || { echo "[codex-fresh-resume] no sessions"; return 1; }
  echo "[codex-fresh-resume] Compat resume: $last"
  _cdx_compat_resume_file "$last" "$CODEX_FRESH_HOME"
}

# Shows an interactive menu to pick a session to resume.
# 显示一个交互式菜单，用于选择要恢复的会话。
codex-pick-resume() {
  local which="${1:-default}" dir file
  if [ "$which" = "fresh" ]; then dir="$CODEX_FRESH_HOME/.codex/sessions"; else dir="$HOME/.codex/sessions"; fi
  [ -d "$dir" ] || { echo "[pick] no dir: $dir"; return 1; }
  mapfile -t rows < <(find "$dir" -type f -name 'rollout-*.jsonl' \
    -printf '%T@|%TY-%Tm-%Td %TT|%p\n' 2>/dev/null | sort -t'|' -nr | head -n 40)
  [ "${#rows[@]}" -gt 0 ] || { echo "[pick] no sessions"; return 1; }
  echo "选择会话："
  for i in "${!rows[@]}"; do IFS='|' read -r _ts dt path <<<"${rows[$i]}"; echo "$((i+1))). $dt  ${path#$dir/}"; done
  read -rp "输入序号: " n
  [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le "${#rows[@]}" ] || { echo "无效选择"; return 1; }
  IFS='|' read -r _ts _dt file <<<"${rows[$((n-1))]}"
  echo "[pick] Compat resume: $file"
  if [ "$which" = "fresh" ]; then _cdx_compat_resume_file "$file" "$CODEX_FRESH_HOME"; else _cdx_compat_resume_file "$file"; fi
}

# ----------------- Notes (latest-session.md) -----------------

_cdx_notes_dir() { # param: default|fresh
  local scope="$1"
  if [ -z "$scope" ] || [ "$scope" = "default" ]; then echo "$HOME/.codex/notes"
  else echo "$CODEX_FRESH_HOME/.codex/notes"; fi
}

# Creates a new note file and sets it as the current one.
# 创建一个新的笔记文件，并将其设为当前笔记。
notes-new() { # notes-new [default|fresh] [name]
  local scope="${1:-default}" name="${2:-notes}"
  local ndir file; ndir="$(_cdx_notes_dir "$scope")"
  mkdir -p "$ndir"
  file="$ndir/$(date +%Y%m%d-%H%M%S)-${name}.md"
  : > "$file"
  ln -sfn "$file" "$ndir/latest-session.md"
  echo "[notes-new] current note: $file"
}

# Lists all notes.
# 列出所有笔记。
notes-list() { # notes-list [default|fresh]
  local scope="${1:-default}" ndir; ndir="$(_cdx_notes_dir "$scope")"
  [ -d "$ndir" ] || { echo "[notes-list] no notes"; return 0; }
  ls -lt "$ndir"/*.md 2>/dev/null | awk '{print $6,$7,$8,$9}'
  [ -L "$ndir/latest-session.md" ] && echo "→ current: $(readlink -f "$ndir/latest-session.md")"
}

# Switches the current note to one matching the pattern.
# 根据关键词切换当前笔记。
notes-switch() { # notes-switch [default|fresh] <pattern>
  local scope="${1:-default}" pat="${2:-}" ndir dst
  [ -n "$pat" ] || { echo "usage: notes-switch [default|fresh] <pattern>"; return 1; }
  ndir="$(_cdx_notes_dir "$scope")"; mkdir -p "$ndir"
  dst=$(ls -1 "$ndir"/*.md 2>/dev/null | grep -i "$pat" | head -n1)
  [ -n "$dst" ] || { echo "[notes-switch] not found: $pat"; return 1; }
  ln -sfn "$dst" "$ndir/latest-session.md"
  echo "[notes-switch] current note: $dst"
}

# Archives the current note and starts a new one.
# 归档当前笔记并创建一个新笔记。
notes-archive() { # notes-archive [default|fresh]
  local scope="${1:-default}" ndir cur newf; ndir="$(_cdx_notes_dir "$scope")"
  [ -L "$ndir/latest-session.md" ] || { echo "[notes-archive] no current note; use notes-new"; return 1; }
  cur="$(readlink -f "$ndir/latest-session.md")"
  mv "$cur" "${cur%.md}.archived.$(date +%Y%m%d-%H%M%S).md"
  newf="$ndir/$(date +%Y%m%d-%H%M%S)-notes.md"
  : > "$newf"
  ln -sfn "$newf" "$ndir/latest-session.md"
  echo "[notes-archive] archived and created: $newf"
}

# Opens the current note in $EDITOR.
# 在 $EDITOR 中打开当前笔记。
notes-open() { # notes-open [default|fresh]
  local scope="${1:-default}" ndir md; ndir="$(_cdx_notes_dir "$scope")"
  [ -L "$ndir/latest-session.md" ] || { echo "[notes-open] no current note; use notes-new or notes-snap"; return 1; }
  md="$(readlink -f "$ndir/latest-session.md")"
  if [ -n "${EDITOR:-}" ]; then "$EDITOR" "$md"; else echo "$md"; fi
  echo "[notes-open] $md"
}

# Snapshots the last session's context into the current note.
# 将最近会话的上下文快照追加到当前笔记中。
notes-snap() { # notes-snap [default|fresh] [turns=12] [auto|raw]
  local scope="${1:-default}" turns="${2:-$CODEX_DEFAULT_TURNS}" mode="${3:-auto}"
  local ndir sdir last md ctx
  if [ "$scope" = "fresh" ]; then
    ndir="$CODEX_FRESH_HOME/.codex/notes"; sdir="$CODEX_FRESH_HOME/.codex/sessions"
  else
    ndir="$HOME/.codex/notes"; sdir="$HOME/.codex/sessions"
  fi
  last=$(find "$sdir" -type f -name 'rollout-*.jsonl' -printf '%T@|%p\n' 2>/dev/null | sort -t'|' -nr | head -n1 | cut -d'|' -f2-)
  [ -n "$last" ] || { echo "[notes-snap] no recent session"; return 1; }
  mkdir -p "$ndir"
  if [ -L "$ndir/latest-session.md" ]; then md="$(readlink -f "$ndir/latest-session.md")"
  else md="$ndir/$(date +%Y%m%d-%H%M%S)-notes.md"; : > "$md"; ln -sfn "$md" "$ndir/latest-session.md"; fi
  ctx="$(_cdx_ctx_from_jsonl "$last" "$turns")"
  {
    echo -e "\n## Snapshot @ $(date '+%F %T')"
    echo "Source: $last"
    echo; echo '```text'; echo "$ctx"; echo '```'
  } >> "$md"
  if [ "$mode" = "auto" ]; then
    if [ "${#ctx}" -lt 8000 ]; then
      local prompt="请将以下对话片段提炼为 5-8 条要点（中文，含TODO清单）：\n---\n$ctx\n---"
      if [ "$scope" = "fresh" ]; then HOME="$CODEX_FRESH_HOME" codex exec "$prompt" >> "$md"
      else codex exec "$prompt" >> "$md"; fi
      echo "[notes-snap] snapshot + summary → $md"
    else
      echo "[notes-snap] context too long; only raw snapshot (try fewer turns)" | tee -a "$md"
    fi
  else
    echo "[notes-snap] raw snapshot → $md"
  fi
}

# ----------------- Menu -----------------

# Displays an interactive menu to access the most common functions.
# 显示一个交互式菜单，用于访问最常用的功能。
codex-menu() {
  while true; do
    echo
    echo "===== Codex 0.39 Menu ====="
    echo "1) Resume (compat) latest — default HOME  (恢复默认会话)"
    echo "2) New session — fresh HOME             (新建纯净会话)"
    echo "3) List recent — default HOME           (列出默认会话)"
    echo "4) List recent — fresh HOME             (列出纯净会话)"
    echo "5) Pick & resume (compat) — default HOME (选择默认会话)"
    echo "6) Resume (compat) latest — fresh HOME   (恢复纯净会话)"
    echo "7) Pick & resume (compat) — fresh HOME  (选择纯净会话)"
    echo "8) Snapshot + summary to notes — default (快照+摘要至默认笔记)"
    echo "9) Snapshot + summary to notes — fresh   (快照+摘要至纯净笔记)"
    echo "0) Exit                                 (退出)"
    read -rp "Select [0-9]: " ans
    case "$ans" in
      1) codex-resume ;;
      2) codex-new ;;
      3) codex-sessions 20 ;;
      4) codex-fresh-sessions 20 ;;
      5) codex-pick-resume default ;;
      6) codex-fresh-resume ;;
      7) codex-pick-resume fresh ;;
      8) notes-snap default "$CODEX_DEFAULT_TURNS" auto ;;
      9) notes-snap fresh   "$CODEX_DEFAULT_TURNS" auto ;;
      0) break ;;
      *) echo "Invalid" ;;
    esac
  done
}
