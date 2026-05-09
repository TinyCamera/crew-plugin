# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Claude Code **plugin** ("crew") consisting of three skills (`skills/recruit`, `skills/dream`, `skills/review-dreams`) and one slash command (`commands/crew.md`), all as plain markdown. There is no build step, no tests, no package manager — editing a skill or command is editing its markdown file. The plugin is declared by `.claude-plugin/plugin.json`; that, the `skills/*/SKILL.md` files, and `commands/*.md` are the entire surface.

To exercise changes locally, launch Claude Code with `--plugin-dir /Users/nconroy/work/crew-plugin` (the README documents a `CLAUDE_LOCAL_PLUGINS` zsh helper). Skill edits take effect on next session start.

## The three-skill lifecycle (the architecture)

The skills are independent files but only make sense together as a single workflow over per-crew-member state:

```
/recruit ──→ persona file + state dirs + shell alias
                            │
                Sessions accumulate log/<DATE>.md entries
                            │
/dream <name> ──→ subagent reads logs → cited proposals → pending/
                            │
/review-dreams <name> ──→ approve/reject/edit/defer
                            │
                  archive/applied/  or  archive/rejected/ (with reason)
                                                │
                                  rejection reasons feed back
                                  into next /dream to prevent re-proposal
```

When editing any one skill, check the others — they share file paths, frontmatter conventions, and lifecycle assumptions. Particularly:

- The persona template emitted by `recruit` (Step 5) tells the crew member to read `memory/`, write to `log/`, and surface `pending/`. If you change those paths, all three skills must change.
- Proposal frontmatter (`type`, `target`, `proposed_at`, optional `proposed_by`) is written by `dream` and parsed by `review-dreams`. Schema changes need both sides.
- The 30-day stale window and the rejected-reasons-feedback loop are load-bearing for noise reduction. Don't quietly remove them.

## State lives outside this repo

The plugin ships only the skills. All runtime state — personas, memory, logs, proposals, archives, shell aliases — is created under `~/.claude/` on the user's machine:

```
~/.claude/agents/<name>.md                 # subagent definition + persona body
~/.claude/agents/<name>-settings.json      # Stop-hook log reminder, scoped to top-level alias
~/.claude/agent-state/<name>/
  memory/   log/   pending/
  archive/{applied,rejected,stale}/
~/.claude/crew-aliases.sh                  # appended-to, never overwritten
```

When debugging skill behavior, the user's `~/.claude/agent-state/<name>/` is the ground truth, not anything in this repo. Do not commit example crew members or sample state into the plugin — the README's "What this plugin does NOT include" section is explicit that personas are personal.

## Conventions worth preserving

- **Cited-evidence rule** (`dream`): every proposal MUST cite at least one log entry with a quoted excerpt. Proposals without citations are invalid and silently skipped. This is the main guardrail against persona drift via plausible-sounding fabrication — don't relax it.
- **Custom names are first-class** (`recruit` Step 3): Interstellar-style is the default suggestion set, but if the user proposes any name, accept without stylistic pushback. Validate only for technical conflicts (filename collisions, built-in subagent names).
- **Slug vs display name** (`recruit`): the lowercase slug is the filename and shell alias; the original (often uppercase) form goes inside the persona body as the display name. Both are tracked.
- **Persona edits are the highest-risk approval** (`review-dreams`): always confirm twice and re-show the diff before applying `update-persona`. Memory changes are reversible; persona drift is not.
- **Rejection reasons are required signal**, not optional noise. They're appended as HTML-comment footers in `archive/rejected/` and read by future dreams.
- **First-time vs subsequent alias setup** (`recruit` Step 7): if `~/.claude/crew-aliases.sh` doesn't exist, create it and print the one-line `~/.zshrc` instruction. If it exists, append-only and stay quiet — never re-print the rc-file instruction.
- **`dream` launches a subagent for log analysis** rather than reading logs into the main session. This keeps reflection scalable as logs grow; preserve that pattern when editing.

## What is intentionally not here

- No tests, no linter, no CI — skills are markdown.
- No example personas committed to the repo (they would be a personal artifact, not shareable).
- No auto-apply tier for proposals (the README's "What's not built yet" tracks this).
- No scheduled `/dream` (planned via the `schedule` skill once cadence is proven).
