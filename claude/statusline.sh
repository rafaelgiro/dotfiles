#!/usr/bin/env bash
# Claude Code status line, styled after kcchien/claude-code-statusline.
#   ◆ model │ ctx % │ 5h bar % ↻time │ 7d bar ↻day time │ branch* │ +added/-removed │ dir │ agent/worktree
#
# Env: CLAUDE_STATUSLINE_ASCII=1, CLAUDE_STATUSLINE_NERDFONT=1, CLAUDE_STATUSLINE_POWERLINE=1,
#      CLAUDE_STATUSLINE_CTX_LIMIT=300000 (keep in sync with autoCompactWindow)

set -euo pipefail

USE_ASCII="${CLAUDE_STATUSLINE_ASCII:-0}"
USE_NERDFONT="${CLAUDE_STATUSLINE_NERDFONT:-0}"
USE_POWERLINE="${CLAUDE_STATUSLINE_POWERLINE:-$USE_NERDFONT}"
CTX_LIMIT="${CLAUDE_STATUSLINE_CTX_LIMIT:-300000}"
USE_TRUECOLOR=0
if [[ "${COLORTERM:-}" == "truecolor" || "${COLORTERM:-}" == "24bit" ]]; then
  USE_TRUECOLOR=1
fi

RST='\033[0m'
CYAN='\033[36m'
BLUE='\033[34m'
GRAY='\033[90m'
YELLOW='\033[33m'
GREEN='\033[32m'
RED='\033[31m'

if (( USE_TRUECOLOR )); then
  GREEN='\033[38;2;41;211;152m'
  YELLOW='\033[38;2;250;183;149m'
  RED='\033[38;2;233;86;120m'
  PURPLE='\033[38;2;114;102;234m'
  ORCHID='\033[38;2;37;176;188m'
else
  PURPLE='\033[35m'
  ORCHID='\033[95m'
fi

if [[ "$USE_ASCII" == "1" ]]; then
  S_BRAND="<>"; S_BRANCH=">"; S_WARN="!"; S_RESET="@"; SEP=" | "
elif [[ "$USE_NERDFONT" == "1" ]]; then
  S_BRAND="◆"; S_BRANCH=" "; S_WARN=" 󰀦"; S_RESET="↻"
else
  S_BRAND="◆"; S_BRANCH="⎇"; S_WARN=" ⚠"; S_RESET="↻"
fi
if [[ "$USE_ASCII" != "1" ]]; then
  if [[ "$USE_POWERLINE" == "1" ]]; then SEP="  "; else SEP=" │ "; fi
fi

fallback() {
  printf '%b' "${GRAY}${1:-─}${RST}"
  exit 0
}

command -v jq &>/dev/null || fallback "─ │ jq not found"

input=$(cat)

# The "END" sentinel stops $() from stripping a trailing empty field.
parsed=$(echo "$input" | jq -r '
  def epoch: if type == "number" then floor | tostring
    elif type == "string" then (try (sub("\\.[0-9]+"; "") | fromdateiso8601 | tostring) catch "")
    else "" end;
  (.model.display_name // ""),
  ((.context_window.used_percentage // 0) * (.context_window.context_window_size // 0) / 100 | floor | tostring),
  (.workspace.current_dir // "." | split("/") | last),
  (.worktree.branch // ""),
  (.rate_limits.five_hour.used_percentage // -1 | tostring),
  (.rate_limits.seven_day.used_percentage // -1 | tostring),
  (.agent.name // ""),
  (.workspace.current_dir // "."),
  (.cost.total_lines_added // 0 | tostring),
  (.cost.total_lines_removed // 0 | tostring),
  (.context_window.context_window_size // 0 | tostring),
  (.worktree.name // ""),
  (.rate_limits.five_hour.resets_at | epoch),
  (.rate_limits.seven_day.resets_at | epoch),
  "END"
' 2>/dev/null) || fallback "─ │ parse error"

# One read per line: bash 3.2 collapses empty fields with IFS-delimited reads.
{
  IFS= read -r model_name
  IFS= read -r ctx_used
  IFS= read -r dir
  IFS= read -r branch
  IFS= read -r rate5h
  IFS= read -r rate7d
  IFS= read -r agent_name
  IFS= read -r cwd_full
  IFS= read -r lines_add
  IFS= read -r lines_rm
  IFS= read -r ctx_size
  IFS= read -r wt_name
  IFS= read -r reset5h
  IFS= read -r reset7d
  IFS= read -r _sentinel
} <<< "$parsed"

model="${model_name:-─}"

to_pct() {
  local n=${1%.*}
  n=${n:-0}
  if (( n < 0 )); then n=-1; fi
  if (( n > 100 )); then n=100; fi
  echo "$n"
}

level_color() {
  if (( $1 >= 90 )); then echo "$RED"
  elif (( $1 >= 70 )); then echo "$YELLOW"
  else echo "$GREEN"; fi
}

# Horizon terminal colors: green #29D398 → yellow #FAB795 → red #E95678.
GRAD_R=(41 87 134 180 227 248 244 241 237 233)
GRAD_G=(211 205 199 192 186 172 151 129 108 86)
GRAD_B=(152 151 151 150 149 146 139 133 126 120)

render_bar() {
  local pct=$1 filled=$(( $1 / 10 )) out="" i
  if [[ "$USE_ASCII" == "1" ]]; then
    for (( i=0; i<10; i++ )); do
      if (( i < filled )); then out+="#"; else out+="-"; fi
    done
  elif (( USE_TRUECOLOR )); then
    for (( i=0; i<10; i++ )); do
      if (( i < filled )); then
        out+="\\033[38;2;${GRAD_R[$i]};${GRAD_G[$i]};${GRAD_B[$i]}m█"
      else
        out+="\\033[38;2;46;48;62m░"
      fi
    done
    out+="${RST}"
  else
    for (( i=0; i<10; i++ )); do
      if (( i < filled )); then out+="█"; else out+="░"; fi
    done
    out="$(level_color "$pct")${out}${RST}"
  fi
  echo "$out"
}

# used_percentage is against the model's full window; measure against the auto-compact window instead.
ctx_window=${ctx_size:-0}
if (( ctx_window <= 0 || ctx_window > CTX_LIMIT )); then ctx_window=$CTX_LIMIT; fi
ctx_int=$(to_pct "$(( ${ctx_used:-0} * 100 / ctx_window ))")
if (( ctx_int < 0 )); then ctx_int=0; fi
ctx_warn=""
if (( ctx_int >= 90 )); then ctx_warn="${RED}${S_WARN}${RST}"; fi

ctx_section="${GRAY}ctx${RST} $(level_color "$ctx_int")${ctx_int}%${RST}${ctx_warn}"


format_reset() {
  [[ -n "$1" ]] || return 0
  local fmt="%H:%M"
  if (( $1 - $(date +%s) >= 86400 )); then fmt="%a %H:%M"; fi
  printf ' %s' "${ORCHID}${S_RESET}$(date -r "$1" +"$fmt")${RST}"
}

rate_section=""
rate5h_int=$(to_pct "$rate5h")
rate7d_int=$(to_pct "$rate7d")
if (( rate5h_int >= 0 )); then
  if (( rate5h_int >= 80 )); then r5_color="$RED"; else r5_color="$GRAY"; fi
  rate_section+="${SEP}${GRAY}5h${RST} $(render_bar "$rate5h_int") ${r5_color}${rate5h_int}%${RST}$(format_reset "$reset5h")"
fi
if (( rate7d_int >= 0 )); then
  rate_section+="${SEP}${GRAY}7d${RST} $(render_bar "$rate7d_int")$(format_reset "$reset7d")"
fi

# Cache is keyed by directory so parallel sessions in different repos don't share it.
GIT_CACHE="/tmp/claude-statusline-git-$(printf '%s' "$cwd_full" | cksum | cut -d' ' -f1)"
GIT_CACHE_MAX_AGE=5

git_branch="${branch:-}"
dirty=""

git_cache_is_stale() {
  [[ ! -f "$GIT_CACHE" ]] && return 0
  local age=$(( $(date +%s) - $(stat -f %m "$GIT_CACHE" 2>/dev/null || echo 0) ))
  (( age > GIT_CACHE_MAX_AGE ))
}

if [[ -n "${cwd_full:-}" && -d "${cwd_full:-}" ]]; then
  if git_cache_is_stale; then
    if git -C "$cwd_full" rev-parse --git-dir &>/dev/null; then
      cached_branch="$git_branch"
      if [[ -z "$cached_branch" ]]; then
        cached_branch=$(git -C "$cwd_full" branch --show-current 2>/dev/null) || true
        if [[ -z "$cached_branch" ]]; then
          cached_branch=$(git -C "$cwd_full" rev-parse --short HEAD 2>/dev/null) || true
        fi
      fi
      cached_dirty=""
      if ! git -C "$cwd_full" diff --quiet 2>/dev/null || \
         ! git -C "$cwd_full" diff --cached --quiet 2>/dev/null; then
        cached_dirty="*"
      fi
      echo "${cached_branch}|${cached_dirty}" > "$GIT_CACHE"
    else
      echo "|" > "$GIT_CACHE"
    fi
  fi

  if [[ -f "$GIT_CACHE" ]]; then
    IFS='|' read -r cached_br cached_dt < "$GIT_CACHE"
    if [[ -z "$git_branch" ]]; then git_branch="$cached_br"; fi
    dirty="$cached_dt"
  fi
fi

lines_add=${lines_add:-0}
lines_rm=${lines_rm:-0}

line="${PURPLE}${S_BRAND}${RST} ${CYAN}${model}${RST}"
line+="${SEP}${ctx_section}"
line+="${rate_section}"

parts=()
if [[ -n "$git_branch" ]]; then
  parts+=("${GRAY}${S_BRANCH}${git_branch}${dirty}${RST}")
fi
if (( lines_add > 0 || lines_rm > 0 )); then
  parts+=("${GREEN}+${lines_add}${RST}/${RED}-${lines_rm}${RST}")
fi
parts+=("${BLUE}${dir}${RST}")
if [[ -n "${wt_name:-}" ]]; then
  parts+=("${YELLOW}⚙ worktree:${wt_name}${RST}")
elif [[ -n "${agent_name:-}" ]]; then
  parts+=("${YELLOW}⚙ ${agent_name}${RST}")
fi

for part in "${parts[@]}"; do
  line+="${SEP}${part}"
done

printf '%b' "$line"
