#!/usr/bin/env bash
# /crew implementation. Outputs are read verbatim by the slash command.
# Usage: crew.sh                   -> list mode (table)
#        crew.sh <name>            -> detail mode

set -euo pipefail

AGENTS_DIR="$HOME/.claude/agents"
STATE_DIR="$HOME/.claude/agent-state"
STALE_DAYS=14
LOG_RE='^[0-9]{4}-[0-9]{2}-[0-9]{2}\.md$'

ARG="${1:-}"

list_crew_names() {
  [[ -d "$AGENTS_DIR" ]] || return 0
  for f in "$AGENTS_DIR"/*.md; do
    [[ -e "$f" ]] || continue
    local name
    name=$(basename "$f" .md)
    [[ -d "$STATE_DIR/$name" ]] && echo "$name"
  done
}

# First non-empty `description:` value from YAML frontmatter.
get_description() {
  awk '
    /^---[[:space:]]*$/ { fm++; next }
    fm==1 && /^description:[[:space:]]*/ {
      sub(/^description:[[:space:]]*/, "")
      print
      exit
    }
  ' "$1"
}

# Newest YYYY-MM-DD.md basename (no extension), or empty.
get_last_log_date() {
  local logdir="$1"
  [[ -d "$logdir" ]] || return 0
  ls -1 "$logdir" 2>/dev/null \
    | grep -E "$LOG_RE" \
    | sort -r \
    | head -n1 \
    | sed 's/\.md$//'
}

memory_count() {
  local memdir="$1"
  [[ -d "$memdir" ]] || { echo 0; return; }
  find "$memdir" -maxdepth 1 -type f ! -name '.gitkeep' 2>/dev/null | wc -l | tr -d ' '
}

# Date of newest log file containing a "## Dream reflection" heading, or empty.
get_last_dream_date() {
  local logdir="$1"
  [[ -d "$logdir" ]] || return 0
  local f
  while IFS= read -r f; do
    if grep -q '^## Dream reflection' "$logdir/$f" 2>/dev/null; then
      echo "${f%.md}"
      return 0
    fi
  done < <(ls -1 "$logdir" 2>/dev/null | grep -E "$LOG_RE" | sort -r)
}

# True if YYYY-MM-DD is more than $STALE_DAYS days before today.
is_stale() {
  local date_str="$1"
  [[ -n "$date_str" ]] || return 1
  local then_epoch now_epoch
  then_epoch=$(date -j -f "%Y-%m-%d" "$date_str" "+%s" 2>/dev/null) || return 1
  now_epoch=$(date "+%s")
  (( (now_epoch - then_epoch) / 86400 > STALE_DAYS ))
}

truncate_field() {
  local s="$1" n="$2"
  if (( ${#s} > n )); then
    echo "${s:0:n-1}…"
  else
    echo "$s"
  fi
}

list_mode() {
  local names=()
  while IFS= read -r n; do names+=("$n"); done < <(list_crew_names)
  if (( ${#names[@]} == 0 )); then
    echo "No crew members yet. Run /recruit to create one."
    return
  fi

  printf "%-12s  %-60s  %-12s  %-4s  %-12s  %s\n" "NAME" "ROLE" "LAST LOG" "MEM" "LAST DREAM" "FLAGS"
  local name role last_log mem last_dream flag
  for name in "${names[@]}"; do
    role=$(get_description "$AGENTS_DIR/$name.md" || true)
    role=$(truncate_field "${role:-—}" 60)
    last_log=$(get_last_log_date "$STATE_DIR/$name/log")
    mem=$(memory_count "$STATE_DIR/$name/memory")
    last_dream=$(get_last_dream_date "$STATE_DIR/$name/log")
    flag=""
    is_stale "$last_log" && flag="STALE"
    printf "%-12s  %-60s  %-12s  %-4s  %-12s  %s\n" \
      "$name" "$role" "${last_log:-—}" "$mem" "${last_dream:-—}" "$flag"
  done
}

detail_mode() {
  local name="$1"
  local persona="$AGENTS_DIR/$name.md"
  local state="$STATE_DIR/$name"
  if [[ ! -f "$persona" || ! -d "$state" ]]; then
    echo "No crew member named '$name'."
    exit 1
  fi

  echo "# $name"
  echo
  echo "## Persona"
  local desc
  desc=$(get_description "$persona" || true)
  echo "${desc:-—}"
  echo
  # First paragraph of the body (after frontmatter).
  awk '
    BEGIN { fm=0; done_fm=0; printing=0 }
    /^---[[:space:]]*$/ {
      if (!done_fm) { fm++; if (fm==2) done_fm=1; next }
    }
    done_fm {
      if (!printing && $0 ~ /^[[:space:]]*$/) next
      if ($0 ~ /^[[:space:]]*$/) exit
      printing=1
      print
    }
  ' "$persona"

  echo
  echo "## Recent log"
  local logdir="$state/log"
  if [[ -d "$logdir" ]]; then
    local files
    files=$(ls -1 "$logdir" 2>/dev/null | grep -E "$LOG_RE" | sort -r | head -n3 || true)
    if [[ -z "$files" ]]; then
      echo "—"
    else
      local f
      while IFS= read -r f; do
        echo "### $f"
        cat "$logdir/$f"
        echo
      done <<< "$files"
    fi
  else
    echo "—"
  fi

  echo "## Memory"
  local memdir="$state/memory"
  if [[ -d "$memdir" ]]; then
    local mems
    mems=$(find "$memdir" -maxdepth 1 -type f ! -name '.gitkeep' 2>/dev/null \
            | xargs -n1 basename 2>/dev/null | sort || true)
    if [[ -z "$mems" ]]; then
      echo "—"
    else
      echo "$mems" | sed 's/^/- /'
    fi
  else
    echo "—"
  fi
  echo

  echo "## Most recent dream"
  if [[ -d "$logdir" ]]; then
    local f found=0
    while IFS= read -r f; do
      if grep -q '^## Dream reflection' "$logdir/$f" 2>/dev/null; then
        echo "From \`$logdir/$f\`:"
        echo
        awk '
          /^## Dream reflection/ { in_block=1; print; next }
          in_block && (/^## / || /^---[[:space:]]*$/) { exit }
          in_block { print }
        ' "$logdir/$f"
        found=1
        break
      fi
    done < <(ls -1 "$logdir" 2>/dev/null | grep -E "$LOG_RE" | sort -r)
    (( found == 0 )) && echo "—"
  else
    echo "—"
  fi
}

if [[ -z "$ARG" ]]; then
  list_mode
else
  detail_mode "$ARG"
fi
