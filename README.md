# agent-charter

Shared memory and coordination for many AI agent sessions working on one repo: parallel sessions, sessions days
apart, subagents, and different tools (Claude Code, Codex, Cursor, OpenCode) all at once.

It's a folder of Markdown and one shell script. No server, no database, no MCP. Any agent that can read files
and run `bash` can follow it.

## The problem

Every new agent session starts from nothing. The usual fixes fail in familiar ways:

- **One big handover file** grows until nobody reads it, and two sessions editing it at once lose each other's
  writes.
- **Per-tool memory** (Claude's memory dir, Cursor rules) is invisible to the other tools.
- **Nothing**: two agents edit the same file, or the third session redoes work the first one finished.

## How it works

```
docs/agents/
├── Charter.md      the rules; agents reach it from one line in AGENTS.md
├── MAP.md          one line per memory file
├── check.sh        prints claims and flags what needs cleaning
├── memories/       durable facts, one file per area, 80 lines max
├── sessions/       one note per piece of work; its status line is the claim
└── inbox/          short notes from one session to another; deleted after reading
```

- **Cheap cold start.** A new session runs `check.sh`, reads its inbox, `MAP.md`, then *one* memory file.
- **Claims without a shared file.** Each session note starts with `status: active | paused | done` and
  `claim: <paths>`. `check.sh` greps those lines into the live claim list, so nobody edits a shared index and no
  write gets lost.
- **Locks expire.** `active` means working right now. Work waiting on a human is `paused` with a `next:` line.
  An old `active` claim gets flagged, and the next session sweeps it.
- **Cleanup at start, not end.** Sessions die without warning, so nothing depends on the last step running.
  `check.sh` exits 1 when caps or ages are blown; put it in your test script or a pre-commit hook.
- **Written for the reader who pays.** Agents re-read these files at their own token cost, so the rules favour
  dense lines, one home per fact, and replacing stale lines over appending to them.

## Install

As a Claude Code skill:

```sh
git clone <this repo> ~/src/agent-charter
ln -s ~/src/agent-charter/skills/agent-charter ~/.claude/skills/agent-charter
```

Then in a project: *"set up an agent charter here"*. Later: *"audit the agent charter"*.

To hand every Claude Code session its brief without a single tool call, add a global `SessionStart` hook to
`~/.claude/settings.json`. In a project with no `docs/agents/` it prints nothing, so it costs nothing there:

```json
{
  "hooks": {
    "SessionStart": [
      { "hooks": [{ "type": "command", "command": "bash ~/.claude/skills/agent-charter/template/check.sh --brief" }] }
    ]
  }
}
```

It also fires after `/clear` and compaction, so the brief comes back when context is dropped.

## Decisions

Agents miss decisions when they sit in a long log nobody reads at the moment it matters. The charter files each
one where the next agent will be when it would go the other way:

- about one place in the code → a comment there, or that folder's `AGENTS.md` (loaded when the folder is opened);
- "X does not go in Y" → written in Y, because code that was kept out leaves no other trace;
- project-wide → `memories/decisions.md`, 40 one-line rulings at most;
- tuned values → nowhere; the code and `git log` have them.

Without the skill: copy `skills/agent-charter/template/` to `docs/agents/` in your project, create `memories/`,
`sessions/` and `inbox/`, and add this line to `AGENTS.md`:

> **Agents:** before your first edit, read `docs/agents/Charter.md` and follow its cold start.

## Tuning

`check.sh` reads `MEMORY_CAP`, `DECISIONS_CAP`, `SESSION_CAP`, `STALE_DAYS`, `INBOX_DAYS` and `PREFILL_CAP`
from the environment (defaults 80, 40, 60, 3, 7, 12000 bytes). Prefill is what a new session pays before its
first prompt: the repo's `AGENTS.md` and `CLAUDE.md` plus the brief.

## License

MIT
