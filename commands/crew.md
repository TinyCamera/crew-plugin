---
description: List crew members with their state, or show details for a specific one
argument-hint: "[name]"
---

A crew member is any agent with **both** a persona file at `~/.claude/agents/<name>.md` **and** a state directory at `~/.claude/agent-state/<name>/`. Other files in `~/.claude/agents/` (built-in subagents, plugin-shipped agents) are not crew members and must be excluded.

## If `$ARGUMENTS` is empty — list mode

For each crew member, gather:

- **name** (from filename)
- **role** — first line of the persona's `description:` frontmatter, truncated to ~60 chars
- **last log** — date portion of the newest filename in `~/.claude/agent-state/<name>/log/` (excluding `.gitkeep`), or `—`
- **memory** — count of files in `memory/` excluding `.gitkeep`
- **pending** — count of files in `pending/` excluding `.gitkeep`
- **last dream** — newest mtime across `archive/applied/` and `archive/rejected/`, formatted as `YYYY-MM-DD`, or `—`

Display as a compact aligned table. Append a `STALE` flag on the row for any crew member whose last log is more than 14 days before today, or `—`.

If no crew members are found, print: `No crew members yet. Run /recruit to create one.`

## If `$ARGUMENTS` is non-empty — detail mode

Validate `~/.claude/agents/$ARGUMENTS.md` and `~/.claude/agent-state/$ARGUMENTS/` both exist. If not, print an error and stop.

Show:

1. **Persona** — the `description:` frontmatter line, then the first paragraph of the persona body.
2. **Recent log** — for each of the last 3 dated files in `log/`: filename and the file body.
3. **Memory** — list of filenames in `memory/`.
4. **Pending proposals** — for each file in `pending/`: filename + the first non-empty line under the `## Rationale` section.
5. **Recent decisions** — last 3 files across `archive/applied/` and `archive/rejected/`, with their footer line (which records approve/reject and reason).

Keep output terse — this is a status read, not a report. Use file paths the user can click into. Do not summarize what each section means; the user knows.
