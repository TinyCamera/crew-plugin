# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Claude Code **plugin** ("crew") consisting of two skills (`skills/recruit`, `skills/dream`) and one slash command (`commands/crew.md`), all as plain markdown. There is no build step, no tests, no package manager — editing a skill or command is editing its markdown file. The plugin is declared by `.claude-plugin/plugin.json`; that, the `skills/*/SKILL.md` files, and `commands/*.md` are the entire surface.

To exercise changes locally, launch Claude Code with `--plugin-dir /Users/nconroy/work/crew-plugin` (the README documents a `CLAUDE_LOCAL_PLUGINS` zsh helper). Skill edits take effect on next session start.

## The two-skill lifecycle (the architecture)

The skills are independent files but only make sense together as a single workflow over per-crew-member state:

```
/recruit ──→ persona file + state dirs + shell alias
                            │
                Sessions accumulate log/<DATE>.md entries
                            │
/dream <name> ──→ subagent reads logs → cited findings →
                  conversation with user → memory/persona
                  changes applied inline → single
                  "## Dream reflection" block appended to
                  today's log (Applied / Passed on + reasons)
                            │
                  Next dream's subagent reads those blocks
                  to avoid re-surfacing the same patterns
```

When editing either skill, check the other — they share file paths, log conventions, and lifecycle assumptions. Particularly:

- The persona template emitted by `recruit` (Step 5) tells the crew member to read `memory/` and write to `log/`. If you change those paths, both skills must change.
- The `## Dream reflection (HH:MM)` log-block format is written by `dream` Step 4 and parsed by `dream` Step 2 (the subagent prompt) on the next run. Schema changes need both sides.
- The cited-evidence rule is load-bearing for noise reduction. Don't quietly remove it.

## State lives outside this repo

The plugin ships only the skills. All runtime state — personas, memory, logs, shell aliases — is created under `~/.claude/` on the user's machine:

```
~/.claude/agents/<name>.md                 # subagent definition + persona body
~/.claude/agents/<name>-settings.json      # Stop-hook log reminder, scoped to top-level alias
~/.claude/agent-state/<name>/
  memory/   log/
~/.claude/crew-aliases.sh                  # appended-to, never overwritten
```

When debugging skill behavior, the user's `~/.claude/agent-state/<name>/` is the ground truth, not anything in this repo. Do not commit example crew members or sample state into the plugin — the README's "What this plugin does NOT include" section is explicit that personas are personal.

## Conventions worth preserving

- **Cited-evidence rule** (`dream`): every finding surfaced to the user MUST cite at least one log entry with a quoted excerpt. Findings without citations are invalid and must be dropped before reaching the conversation. This is the main guardrail against persona drift via plausible-sounding fabrication — don't relax it.
- **Custom names are first-class** (`recruit` Step 3): Interstellar-style is the default suggestion set, but if the user proposes any name, accept without stylistic pushback. Validate only for technical conflicts (filename collisions, built-in subagent names).
- **Slug vs display name** (`recruit`): the lowercase slug is the filename and shell alias; the original (often uppercase) form goes inside the persona body as the display name. Both are tracked.
- **Persona edits are the highest-risk change** (`dream`): always confirm twice and re-show the diff before applying a persona refinement. Memory changes are reversible; persona drift is not.
- **The dream-reflection log block is the only persistence** for what was accepted or passed on. There is no `pending/`, no `archive/`. The "Passed on:" lines (with reasons) are read by future dreams to avoid re-surfacing the same ideas — treat them as load-bearing, not noise.
- **First-time vs subsequent alias setup** (`recruit` Step 7): if `~/.claude/crew-aliases.sh` doesn't exist, create it and print the one-line `~/.zshrc` instruction. If it exists, append-only and stay quiet — never re-print the rc-file instruction.
- **`dream` launches a subagent for log analysis** rather than reading logs into the main session. This keeps reflection scalable as logs grow; preserve that pattern when editing. The subagent returns findings as prose — the main session then walks them conversationally with the user.

## What is intentionally not here

- No tests, no linter, no CI — skills are markdown.
- No example personas committed to the repo (they would be a personal artifact, not shareable).
- No `pending/` queue, no separate review step, no proposal files — reflection is fully conversational now (was previously a two-step flow; the second skill `review-dreams` was removed in v0.2.0).
- No scheduled `/dream` (planned via the `schedule` skill once cadence is proven).
