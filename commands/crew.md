---
description: List crew members with their state, or show details for a specific one
argument-hint: "[name]"
allowed-tools: Bash(bash:*)
---

!`bash -c 'for p in "${CLAUDE_PLUGIN_ROOT:-}" "$HOME/work/crew-plugin" "$HOME/.claude/plugins/crew" "$HOME/.claude/plugins/cache"/*/crew/*; do [ -n "$p" ] && [ -f "$p/.claude-plugin/plugin.json" ] && [ -x "$p/scripts/crew.sh" ] && exec bash "$p/scripts/crew.sh" "$1"; done; echo "crew plugin not found (CLAUDE_PLUGIN_ROOT unset and no fallback location matched)" >&2; exit 1' _ "$ARGUMENTS"`

Print the script output above verbatim inside a single fenced code block. Do not summarize, interpret, or add commentary.
