---
name: agent-charter
description: Set up or audit a charter folder (docs/agents/) that gives many agent sessions on one repo shared memory, decisions and claims on paths. Use when starting agent coordination in a project, moving scattered agent notes or decision logs into one, or checking an existing charter for stale claims, bloat or missed decisions.
---

The charter is a folder of plain Markdown plus `check.sh`. Agents follow it by reading `Charter.md` from an
`AGENTS.md` / `CLAUDE.md` pointer, or by getting `check.sh --brief` from a session hook, so Claude, Codex, Cursor
and others follow the same rules without this skill loaded. This skill installs and audits it.

## Set up

1. Copy `template/` (next to this file) to `docs/agents/` in the project. Create empty `sessions/` and `inbox/`
   folders. Make `check.sh` executable.
2. Add this pointer near the top of the project's `AGENTS.md` (create it if missing; if only `CLAUDE.md` exists,
   put it there):

   > **Agents:** before your first edit, read `docs/agents/Charter.md` and follow its cold start.

3. If the project already has agent notes (handover files, TODO logs, an old memory folder), move each durable
   fact into `memories/<area>.md` and each live piece of work into a session note.
4. If it has a decision log, sort each ruling (Charter.md, "Decisions"): one place in the code → a comment or
   that folder's `AGENTS.md`; project-wide → `memories/decisions.md`; a tuned value → drop it. Leave the old log
   as an archive and report what you could not place.
5. Run `check.sh`. Done when it exits 0 and the pointer is in place.

Several humans on one repo: add `memories/people.md` mapping `git config user.name` / `user.email` to a person,
and have agents put the human's name in session note names.

## Audit

1. Run `check.sh`. Every flag goes in the report, prefill size included.
2. For the biggest instruction files, find rules that govern one folder and could move into that folder's
   `AGENTS.md`, and sections a pointer could replace.
3. Look for **duplication**: the same fact in a memory file, `AGENTS.md`, the agent's own memory store, or the
   project's docs. Each fact gets one home.
4. Look for **buried decisions**: rulings that sit only in a long log, a session note or a git-ignored file,
   and "not here" rulings missing from the folder they rule out.
5. Look for **sediment**: lines that are stale, superseded, or narrate history.
6. Report findings ranked by cost, each with the file and the cut. Change nothing unless asked.
