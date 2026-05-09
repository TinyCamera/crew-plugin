---
name: review-dreams
description: Use when the user wants to review pending proposals a crew member has produced via the dream skill. Walks the pending queue, supports approve/reject/edit/defer per proposal, and archives decisions with reasons (rejected reasons feed back into future dreams to prevent re-proposal).
---

# Review Dreams — Walk the Pending Queue

After a crew member dreams (via the `dream` skill), their proposals land in `~/.claude/agent-state/<name>/pending/`. This skill walks the queue with the user, applies their decisions, and archives outcomes.

## What this skill does

For each pending proposal, presents:

- Type and target.
- Rationale.
- Evidence citations (and offers to show the cited log excerpts in full if asked).
- The proposed change.

Then asks the user: **approve / reject / edit / defer / skip**.

- **approve** — apply the change, move proposal to `archive/applied/`.
- **reject** — ask for a one-line reason, move to `archive/rejected/` with the reason. Future dreams read rejections and avoid re-proposing.
- **edit** — refine conversationally with the user, then approve.
- **defer** — leave in `pending/` for next time.
- **skip** — like defer but only for this session (move on to the next proposal).

Stale proposals (in `pending/` for 30+ days untouched) are auto-moved to `archive/stale/` at the start of a review session, so the queue doesn't become a graveyard.

## Workflow

### Step 1 — Identify the crew member

- If invoked as `/review-dreams <name>`, use that name.
- Otherwise list crew members under `~/.claude/agents/` whose `pending/` directory has files in it, and ask which one.
- Confirm `~/.claude/agents/<name>.md` exists.

### Step 2 — Age out stale proposals

List files in `~/.claude/agent-state/<name>/pending/` (excluding `.gitkeep`).

For any file with `proposed_at` older than 30 days from today's date, move it to `~/.claude/agent-state/<name>/archive/stale/`. Append a footer line to the moved file: `<!-- Aged out without review on YYYY-MM-DD -->`.

If after aging there are no remaining proposals, print "No pending proposals." and stop.

### Step 3 — Walk the queue

For each remaining proposal in `pending/`, ordered by `proposed_at` (oldest first):

1. Read the proposal file.
2. Display:
   - Proposal **type** and **target**.
   - **Rationale** section.
   - **Evidence** citations. Offer: "Want me to show the full log excerpts?" — if yes, read and display the cited log entries.
   - **Proposed change** section.
3. Ask: **approve / reject / edit / defer / skip**.

Handle each response:

#### approve

Apply the change based on type:

- **new-memory** — write the proposed content to `~/.claude/agent-state/<name>/<target>` (the target path from the proposal frontmatter).
- **update-memory** — apply the diff to the target file. If the diff doesn't apply cleanly (file changed since proposal), show the user and ask whether to abort or to manually reconcile.
- **remove-memory** — delete the target file. Confirm explicitly first ("Delete `<path>`? y/n").
- **update-persona** — apply the diff to `~/.claude/agents/<name>.md`. **Always confirm explicitly with the user before applying** — persona changes can drift the crew member's character in subtle ways. Show the diff one more time before applying.

After applying, move the proposal file to `~/.claude/agent-state/<name>/archive/applied/<original-filename>` and append a footer: `<!-- Approved on YYYY-MM-DD -->`.

#### reject

Ask: "One-line reason?"

Move the proposal file to `~/.claude/agent-state/<name>/archive/rejected/<original-filename>` and append a footer: `<!-- Rejected on YYYY-MM-DD: <reason> -->`.

The rejection reason is read by future `dream` runs to avoid re-proposing the same thing.

#### edit

Refine the proposed change conversationally with the user. When they're satisfied with the revised version, treat as approve (apply the revised change + archive the proposal as applied, with a footer noting it was edited before approval).

#### defer

Leave the file in `pending/`. Move to the next proposal.

#### skip

Same as defer for this session only. Move on.

### Step 4 — Summary

Print decisions as a tally:

```
Reviewed N proposals for <NAME>:
  applied:  X
  rejected: Y
  edited:   Z (counted within applied)
  deferred: W
  stale:    V (aged out at start)
```

## Notes

- This skill writes to `~/.claude/agent-state/<name>/memory/` (and, for approved persona changes, `~/.claude/agents/<name>.md`). It moves files between `pending/` and `archive/{applied,rejected,stale}/`.
- Persona edits are the highest-risk approval. Always confirm twice and show the final diff before applying.
- Rejection reasons are valuable signal for future dreams. Even a curt reason is better than silent rejection — it prevents the same proposal from cycling back.
- If a proposal's evidence citations are weak or unverifiable when you read the cited log files, flag this to the user before they decide. ("The cited log entry doesn't actually say what the proposal claims" is a real failure mode worth catching.)
