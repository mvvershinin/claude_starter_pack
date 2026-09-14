# Where we stopped

A template. This file exists for one reason: **a session must not grow past 300k tokens.**

Measured on two projects: the three longest sessions account for 58–64 % of all cache
reads, and a 300k threshold cuts 61 % of the context and 44 % of the spend at a cost
of about 1.8 restarts a day. The analysis is in [`PITFALLS.md`](PITFALLS.md) §1.

**The move: append here → `/clear` → the new session reads this file and carries on.**
The `context-budget-guard.sh` hook and the status line will remind you about the threshold.

Write it short and to the point: what is done, what is next, what the person arriving
after you does not know. Analyses and justifications do not belong here but in the
project's documents: a file that is read at the start of every new session has to
stay short.

---

## What to write

| Line | Example |
|---|---|
| **Done** | what is finished and where the result lives, with a link to the file |
| **Not done** | what was started and where it stopped, without retelling the code |
| **Awaiting a decision** | a question for a human, without which you cannot go on |
| **Unchanged** | what is still blocking, so it does not get reopened |
| **Noticed along the way** | a finding that cost time and will save it for the next person |

## What not to write

- a retelling of file contents — link to them, do not copy them;
- justifications and analyses — the project's documents are for those;
- bugs and debt — they have their own file; put a link here only if it blocks you.

---

## DD.MM.YYYY — <name of the piece of work>

**Done.**

**Not done, awaiting a decision.**

**What has not changed.**

**Noticed along the way.**
