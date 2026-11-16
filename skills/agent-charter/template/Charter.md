# Agent charter

Audience: the next agent. Humans read the project's own status docs, not this folder. You will re-read everything
here cold, at your own token cost: write dense and cut what no longer holds.

## Cold start

1. Run `docs/agents/check.sh --brief`, unless its output is already in your context from a session hook. It
   prints active claims, your inbox and the memory map.
2. Read the inbox notes addressed to you, your human, or `all`.
3. When the task is clear, read the **one** memory file for it. Before proposing where code goes or how a part is
   built, read `memories/decisions.md` too.
4. Open your session note before your first edit. If an active claim covers a path you need, it belongs to someone
   else: work elsewhere or ask the human.

## Where facts go

| Kind | Where |
|---|---|
| Durable fact (how something works, a gotcha, a reason) | `memories/<area>.md`, one line in `MAP.md` |
| Decision (see below) | the code it governs, or `memories/decisions.md` |
| Work in flight, and your claim on paths | `sessions/YYYY-MM-DD-<topic>-<agent>.md` |
| Note for another session or agent | `inbox/YYYY-MM-DD-to-<who>-<topic>.md` |
| Logs, test output, evidence | the session note, or a file it links |

A fact already in code, config or `--help` stays there. Write down what nobody can find by looking.

## Decisions

A decision only helps if the next agent meets it at the moment it would go the other way. So put it there:

- **About one place in the code:** a comment at that place, or a line in that folder's `AGENTS.md`. Agents load
  these when they open the folder.
- **"X does not go in Y":** write it in Y, the folder that was ruled out, and say where X goes instead. Code that
  was kept out leaves no trace anywhere else.
- **Shaping the whole project** (where things live, what is off limits, which approach won): one line in
  `memories/decisions.md`: date, who, the rule, why. Cap 40 lines. A newer ruling replaces the old line.
- Tuned values (sizes, gains, margins) aren't decisions to record. The code and `git log` hold them.

## Session note

```
status: active | paused | done
claim: <paths, binaries, issue numbers you will touch>
next: <one line: who does what next>

- dense bullets
```

- `active` is a lock and holds only while you are working. Ending your turn with work waiting on a human or a test:
  set `paused` and fill `next:`.
- Update `status` the moment it changes. There is no shared index to edit: `check.sh` builds it from these lines.
- Keep it under 60 lines. Long output goes in a linked file.

## Concurrent writers

Several sessions write here at once. Edit only files you created. Anywhere else, append (`>>`) or create a new
file. Memories and `MAP.md` take short edits: re-read the file right before you change it.

## Pruning

- A superseded fact replaces the old line.
- A memory file at its cap (80 lines) gets cut or split before it grows.
- The recipient deletes an inbox note after acting on it.
- Done session notes stay for search. Nobody reads them cold.

## Sweep

Session ends are unreliable (context runs out, terminals close), so cleanup happens at start. When `check.sh`
flags an active claim that is clearly dead, append `- swept YYYY-MM-DD by <agent>: <why>` to that note and set
its status to `paused`.
