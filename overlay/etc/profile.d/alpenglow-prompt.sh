#!/bin/sh
# Alpenglow prompt — BusyBox ash compatible

[ -n "$PS1" ] || return 0 2>/dev/null || exit 0

export LANG=C.UTF-8
export LC_ALL=C.UTF-8
set -o pipefail 2>/dev/null || true

export HISTFILE="$HOME/.ash_history"
export HISTSIZE=5000

__AG_HOST=${HOSTNAME:-$(hostname 2>/dev/null || echo alpenglow)}
__AG_P=$(printf '\[\033[38;2;127;169;222m\]')
__AG_P2=$(printf '\[\033[38;2;130;199;154m\]')
__AG_P3=$(printf '\[\033[38;2;179;159;224m\]')
__AG_G=$(printf '\[\033[38;2;212;212;220m\]')
__AG_OK=$(printf '\[\033[38;2;130;199;154m\]')
__AG_ERR=$(printf '\[\033[38;2;229;116;138m\]')
__AG_R=$(printf '\[\033[0m\]')

if [ "$(id -u)" -eq 0 ]; then
  __AG_SYM=$(printf '\[\033[1;38;2;229;116;138m\]#\[\033[0m\]')
else
  __AG_SYM=$(printf '\[\033[1;38;2;212;212;220m\]$\[\033[0m\]')
fi

__ag_fold_limit() {
  local cols
  cols=$(tput cols 2>/dev/null) || cols=""
  case "$cols" in
  '' | *[!0-9]*) cols="${COLUMNS:-80}" ;;
  esac
  case "$cols" in
  '' | *[!0-9]*) cols=80 ;;
  esac
  printf '%s' "$((cols / 2))"
}

__ag_visible_len() {
  printf '%s' "$1" | sed 's/\\\[[^]]*\\\]//g' | wc -c
}

__ag_fold_path() {
  local p="$PWD"
  case "$p" in
  "$HOME"*) p="~${p#$HOME}" ;;
  esac
  [ -z "$p" ] && {
    printf '/'
    return
  }

  local out="" rest="$p" seg n=0 i=0 tmp
  tmp="${rest#/}"
  while [ -n "$tmp" ]; do
    case "$tmp" in
    */*)
      n=$((n + 1))
      tmp="${tmp#*/}"
      ;;
    *)
      n=$((n + 1))
      tmp=""
      ;;
    esac
  done
  [ "$n" -eq 0 ] && {
    printf '/'
    return
  }

  rest="${rest#/}"
  while [ -n "$rest" ]; do
    case "$rest" in
    */*)
      seg="${rest%%/*}"
      rest="${rest#*/}"
      ;;
    *)
      seg="$rest"
      rest=""
      ;;
    esac
    i=$((i + 1))
    if [ "$seg" = "~" ] && [ $i -eq 1 ]; then
      out="~"
    else
      out="$out/$seg"
    fi
  done
  [ -z "$out" ] && out="/"
  printf '%s' "$out"
}

__ag_git() {
  command -v git >/dev/null 2>&1 || return
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return

  local branch status
  branch=$(git symbolic-ref --short HEAD 2>/dev/null) ||
    branch=$(git rev-parse --short HEAD 2>/dev/null) || return
  status=$(git status --porcelain=v1 --branch 2>/dev/null) || return

  local ahead=0 behind=0 added=0 staged_mod=0 unstaged_mod=0 deleted=0 untracked=0 line
  set -f
  local old_ifs="$IFS"
  IFS='
'
  set -- $status
  IFS="$old_ifs"
  set +f

  for line in "$@"; do
    case "$line" in
    '## '*)
      case "$line" in
      *'[ahead '*)
        ahead="${line#*\[ahead }"
        ahead="${ahead%%]*}"
        ;;
      esac
      case "$line" in
      *'behind '*)
        behind="${line#*behind }"
        behind="${behind%%]*}"
        ;;
      esac
      ;;
    '?? '*) untracked=$((untracked + 1)) ;;
    'A  '*) added=$((added + 1)) ;;
    'AM '*)
      added=$((added + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    'AD '*)
      added=$((added + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    'M  '*) staged_mod=$((staged_mod + 1)) ;;
    'MM '*)
      staged_mod=$((staged_mod + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    'MD '*)
      staged_mod=$((staged_mod + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    ' M '*) unstaged_mod=$((unstaged_mod + 1)) ;;
    ' D '*) unstaged_mod=$((unstaged_mod + 1)) ;;
    'D  '*) deleted=$((deleted + 1)) ;;
    'DM '*)
      deleted=$((deleted + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    'R  '*) staged_mod=$((staged_mod + 1)) ;;
    'RM '*)
      staged_mod=$((staged_mod + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    'T  '*) staged_mod=$((staged_mod + 1)) ;;
    'UU '*) staged_mod=$((staged_mod + 1)) ;;
    'AA '*) added=$((added + 1)) ;;
    'DD '*) deleted=$((deleted + 1)) ;; 'DD '*)
      deleted=$((deleted + 1))
      unstaged_mod=$((unstaged_mod + 1))
      ;;
    esac
  done

  local out=""
  [ -n "$ahead" ] && [ "$ahead" != "0" ] && out="$out ${__AG_G}[ahead]${__AG_R}${ahead}"
  [ -n "$behind" ] && [ "$behind" != "0" ] && out="$out ${__AG_ERR}[behind]${__AG_R}${behind}"
  [ $added -gt 0 ] && out="$out ${__AG_OK}+${added}${__AG_R}"
  [ $staged_mod -gt 0 ] && out="$out ${__AG_P2}!${staged_mod}${__AG_R}"
  [ $deleted -gt 0 ] && out="$out ${__AG_ERR}-${deleted}${__AG_R}"
  [ $unstaged_mod -gt 0 ] && out="$out ${__AG_P2}~${unstaged_mod}${__AG_R}"
  [ $untracked -gt 0 ] && out="$out ${__AG_P3}?${untracked}${__AG_R}"

  printf '(%s%s%s)' "$__AG_G" "$branch" "$__AG_R"
  printf '%s' "$out"
}

__ag_path_short() {
  # $1 = path; shorten middle segments to at most 2 chars
  case "$1" in
  */*/*) ;;
  *)
    printf '%s' "$1"
    return
    ;;
  esac
  local IFS=/
  set -- $1
  n=$#
  if [ $n -le 2 ]; then
    printf '%s' "$1"
    return
  fi
  out=""
  i=1
  while [ $i -lt $n ]; do
    seg="$1"
    shift
    if [ ${#seg} -gt 2 ]; then
      seg="${seg%"${seg#??}"}"
    fi
    out="$out$seg/"
    i=$((i + 1))
  done
  seg="$1"
  out="$out$seg"
  printf '%s' "$out"
}

__ag_prompt() {
  local status=$?
  local path git user host out full limit
  user=${USER:-$(id -un 2>/dev/null || echo root)}
  host=$(hostname 2>/dev/null || echo "${__AG_HOST:-alpenglow}")
  path=$(__ag_fold_path)
  git=$(__ag_git)
  out=$(printf '%s%s%s@%s%s%s:%s%s%s%s ' \
    "$__AG_P" "$user" "$__AG_R" \
    "$__AG_P2" "$host" "$__AG_R" \
    "$__AG_P3" "$path" "$__AG_R" \
    "$git")
  case "$status" in
  0 | '') ;;
  *) out="$out${__AG_ERR}[$status]${__AG_R}" ;;
  esac
  full=$(printf '%s%s ' "$out" "$__AG_SYM")
  limit=$(__ag_fold_limit)
  if [ "$(__ag_visible_len "$full")" -gt "$limit" ]; then
    path=$(__ag_path_short "$path")
    out=$(printf '%s%s%s@%s%s%s:%s%s%s%s ' \
      "$__AG_P" "$user" "$__AG_R" \
      "$__AG_P2" "$host" "$__AG_R" \
      "$__AG_P3" "$path" "$__AG_R" \
      "$git")
    case "$status" in
    0 | '') ;;
    *) out="$out${__AG_ERR}[$status]${__AG_R}" ;;
    esac
    full=$(printf '%s%s ' "$out" "$__AG_SYM")
  fi
  printf '%s' "$full"
}

PS1='$(__ag_prompt)'

# aliases
alias cls='clear'
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias ls='ls --color=auto'
alias l='ls -lAh'
alias ll='ls -l'
alias la='ls -A'
alias grep='grep --color=auto'
alias g='git'
alias gt='git tag'
alias gst='git status'
alias gp='git pull'
alias gpu='git push'
alias gc='git commit'
alias gd='git diff'
alias gl='git log --oneline --graph'

# >>> tools >>>
case ":$PATH:" in
*":/usr/local/bin:"*) ;;
*) PATH="/usr/local/bin:$PATH" ;;
esac
export PATH
if [ -f "/usr/local/lib/tools/nav.sh" ]; then . "/usr/local/lib/tools/nav.sh"; fi
# <<< tools <<<
