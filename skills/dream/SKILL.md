---
name: dream
description: Use when the user wants a crew member to reflect on their accumulated activity log and propose updates to memory or persona, grounded in cited evidence. Writes proposals to that crew member's pending/ directory for later review with /review-dreams.
---

# Dream — Reflect and Propose

A "dream" is a reflection cycle for a crew member. The crew member's accumulated activity log is the raw material; the output is a set of proposed changes (memory updates, persona refinements) grounded in cited evidence from that log.

This skill is invoked manually as `/dream <crew-name>` or `/dream` (which will ask which crew member). It can be scheduled later via the `schedule` skill once the workflow is proven.

## What dreams produce

Dreams produce **proposals**, written as markdown files to `~/.claude/agent-state/<name>/pending/`. Proposals are not auto-applied — they're reviewed with `/review-dreams <name>`.

Proposal types:

- **new-memory** — create a new memory file the crew member should read at session start.
- **update-memory** — edit an existing memory file.
- **remove-memory** — delete a memory that's been superseded or is no longer cited.
- **update-persona** — refine the persona file (HIGH RISK — only propose with strong, repeated evidence).

## The cited-evidence rule

**Every proposal MUST cite specific log entries as evidence.** A proposal with no citations is invalid and must not be written. This is the only thing standing between useful reflection and confidently plausible noise. Patterns cited twice or more are stronger than one-off observations.

## Workflow

### Step 1 — Identify the crew member

- If the skill was invoked as `/dream <name>`, use that name.
- Otherwise list crew members in `~/.claude/agents/` and ask the user which one to dream for.
- Confirm `~/.claude/agents/<name>.md` exists. If not, error out — the user can't dream for a crew member that hasn't been recruited.
- Confirm `~/.claude/agent-state/<name>/log/` has at least one log file. If empty, print "No log entries yet — nothing to reflect on" and stop.

### Step 2 — Launch a reflection subagent

Don't read all the log and memory files into the main session — it wastes context. Launch a `general-purpose` subagent to do the analysis and return structured proposals.

Use this subagent prompt (substitute the crew member's name):

```
You are reflecting on the accumulated work of a Claude Code crew member named <NAME>. Your job is to find well-evidenced patterns in their activity log and propose changes to their memory or persona.

Read:
1. The crew member's persona at ~/.claude/agents/<name>.md
2. All log files in ~/.claude/agent-state/<name>/log/ (raw material — what the crew member did, what worked, what got corrected)
3. All existing memory files in ~/.claude/agent-state/<name>/memory/
4. Existing rejected proposals in ~/.claude/agent-state/<name>/archive/rejected/ (so you don't re-propose what's been declined)

Look for:
- Recurring user corrections (3+ similar corrections = strong signal for a new memory or persona refinement)
- Approaches that worked repeatedly and aren't yet captured in memory
- Existing memories that newer log entries contradict
- Existing memories that haven't been referenced in recent sessions (candidates for removal)
- Patterns where the persona's stated approach diverges from actual behavior in logs

For each proposal, return:
- type: new-memory | update-memory | remove-memory | update-persona
- target: relative path under ~/.claude/agent-state/<name>/ (e.g., "memory/go-modules.md") or for persona changes "agents/<name>.md"
- rationale: why this matters (1-3 sentences)
- evidence: list of log file references with quoted excerpts (REQUIRED — minimum 1 citation, ideally 2 or more for stronger signals)
- proposed_change: full content for new files; unified diff for edits; just the path for removals

If a proposal would re-propose something already in archive/rejected/, only include it if there's substantially new evidence — and explicitly cite the new evidence and acknowledge the prior rejection in the rationale.

If you cannot find any well-evidenced patterns, return an empty list. Do not invent proposals to fill space — fewer high-quality proposals beat many speculative ones.

Report under 1500 words. Format proposals as a numbered list, with all fields clearly labelled.
```

### Step 3 — Write proposals to pending/

For each proposal returned by the subagent, write a file to:

```
~/.claude/agent-state/<name>/pending/<YYYY-MM-DD>-<HHMM>-<slug>.md
```

Where `<slug>` is a kebab-case summary of the proposal target (e.g., `update-memory-go-modules`).

Use this format:

`````markdown
---
type: <type>
target: <path>
proposed_at: <YYYY-MM-DD>
---

## Rationale
<rationale from subagent>

## Evidence
- `<log file path>`: "<quoted excerpt>"
- `<log file path>`: "<quoted excerpt>"

## Proposed change
<full file body, OR unified diff, OR path-to-remove>
`````

**If a proposal has no evidence citations, do not write it.** Skip silently and note the skip in the summary.

### Step 4 — Summary

Print:

- How many log files were analyzed.
- How many proposals were written, broken down by type.
- A one-line preview of each proposal.
- Reminder: review with `/review-dreams <name>`.

If the subagent returned no proposals, print: "No well-evidenced patterns found. Sweet dreams."

## Notes

- Dreams are **read-only** on memory and persona files. They only write to `pending/`. Approval and application happen in `/review-dreams`.
- Dreams should be cheap to skip. If there's not enough log material, say so and stop — don't pad.
- Cross-agent dreaming: another crew member can also write proposals into a target's `pending/` directory (e.g., CASE proposing improvements for TARS). The format is the same; the proposal file should include `proposed_by: <other-crew-name>` in its frontmatter so the reviewer knows where it came from.
