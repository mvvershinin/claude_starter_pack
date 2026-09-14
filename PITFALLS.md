# Rakes — what has already been stepped on, so as not to step on it again

This list is not invented. Every item is a case from real work, and most of them have
a price in human hours or in money. Read it when starting a new project, and when working
out "why has another week gone somewhere unclear".

The order is by how often something recurs, not by severity.

---

## The general rule that half the list follows from

> **A number produced by a method that has never been checked against a known
> quantity is not a number but a guess with digits in it.**

The cheap check that catches most of them: **the parts must add up to what was actually
paid.** If the breakdown gives 4987 against an actual 3041 — the breakdown is wrong, and
that is visible before any investigation of causes.

⚠️ **This check has a degenerate case, and it is easy to fall into.** Only quantities of
the same nature can be compared. Cumulative cache reading is volume multiplied by the
number of re-readings: 3100M tokens. The one-off volume of tool output is 2.92M. The ratio
is 0.09 %: for such a check to fire you would have to be wrong **by a factor of a thousand**.
It will miss any error that is merely several-fold.

- **Both sides cumulative** → the check works. That is how the difference-based count was
  caught: 5808M against 3100M, a discrepancy of 1.9×, visible immediately.
- **A one-off numerator** → the denominator must be one-off too: **the sum of the context
  peaks across sessions**. On the same tree that is 6.17M, and the output makes up 47 % of
  it — a quantity in which a several-fold error is noticeable.

Stricter, per individual session, is not possible: after a context compaction the cumulative
output legitimately exceeds the peak.

The second check, which catches the rest: **run the method on a case where you already know
the answer.** It has two directions, and both are needed:

- If a search returns **zero** — first prove it is capable of finding one.
- If a tool returns a **big number** — first prove it returns zero when there is nothing to
  find. Run it at zero effect, as a control. A tool that has never been run that way shows
  you its own breakage and you read it as a finding (§5).

### The third check: watch the units on BOTH sides

The degenerate case above is not a one-off. It is a whole class, it recurred three times in
a single day, and **the error always goes in the reassuring direction** — the number that
comes out is the one you were hoping for.

| What was measured | Against what | Size of the error |
|---|---|---|
| An image, by the length of its base64 | Billing, which goes by area (`w × h / 750`) | **130×** |
| Tool traffic, in characters | A budget, in tokens | **4×** |
| A one-off volume of output | Accumulated cache reading | the check degenerates — you would have to be wrong by a thousand |

**The rule: before comparing two numbers, say out loud what unit each one is in.** Characters
on the left and tokens on the right means the check is lying, and lying reassuringly. The same
goes for one-off against cumulative, bytes against characters, and a share of the window
against a price per request.

The cheapest way to hold yourself to it: write the unit next to every number in the working
notes, not just in the final report. A number without a unit is the ancestor of every entry
in §4.

---

## 1. Context spend: where the money actually is

**Symptom:** the project is suddenly the most expensive of the lot, and it is not clear why.

**Where everybody looks:** at the size of `CLAUDE.md` and at the agents' models.
**Where the money actually is:** in the length of the session.

Measured on two independent projects:

| Item | Project A | Project B |
|---|---|---|
| Cache reading as a share of the total weight | 70 % | ~72 % |
| Actual context per request | 443k | 367k |
| `CLAUDE.md` as a share of the total spend | **1.7 %** | **0.9 %** |
| The agents' prompts | 0.03 % | noise |
| The three longest sessions | **64 % of cache reading** | **58 %** |

A session starts at 35–58k tokens and grows to 0.8–1.0M. The median request in a long
session pays for 380–540 thousand. **A 300k threshold cuts 61 % of the context and 44 % of
the total spend**, at a cost of about 1.8 restarts a day.

**What to do:**
- finished a piece → the state into `HANDOFF.md` → `/clear` → the new session reads the file;
- install `context-budget-guard.sh` (it is in the pack), it speaks up at 300k;
- show **absolute tokens** in the status line, not only the percentage of the window: at
  300k the window is 30 % full, and that reads as "still three quarters free", even though
  three hundred thousand is what gets paid for every following request. Window occupancy
  and the price of a request are different quantities.

**What not to do:** do not cut `CLAUDE.md` to save money. Cutting it is worth doing for
readability — that is a different task with a different justification.

---

## 2. Command output — 58 % of everything the tools put into the context

13 % of `Bash` calls carry 32 % of all the output: file dumps with no limiter.
Whatever does land in the context is re-read by every following request, so it is paid
for not once but as many times as there are requests left in the session.

⚠️ **An oversized dump does not, however, flood the context**, and a guard that claims it
does is making the §3 mistake. Claude Code cuts Bash output at roughly 18 000 characters
and substitutes an "Output too large" placeholder — measured over 2422 outputs: maximum
18 129 characters, none above 20 000, p99 10 114, p90 2 348, median 434. The real cost of
such a call is different and still worth avoiding: the call is spent, only a fragment
arrives, and the file has to be read again anyway, selectively.

**What to do:** `bash-output-guard.sh` from the pack. It blocks a `cat` of a large file
with no limiter and explains in words what to use instead.

### ⚠️ This section is worth about twenty times less than §1, and we learned that the expensive way

Being second in this list does not make it second in importance. The guard was run over the
actual history of 2423 calls: it refuses 96 of them, those calls carried 310 776 characters,
and with re-reading to the end of their sessions that comes to **1.96 % of accumulated cache
reading**.

| Measure | Share of the spend it removes |
|---|---|
| The 300k session threshold (§1) | **44 %** |
| The Bash output guard (this section) | **1.96 %** |

Session length matters roughly **twenty times more** than blocking dumps. We spent the bulk
of our effort on the cheap guard. Here is the ratio — do not repeat it.

Keep the guard: it is almost free and it trains you to read selectively. But install the
session threshold **first**, and if you only have attention for one of the two, spend it
on §1.

Where to put the threshold is a trade against how often you restart. Across eight real
curves:

| Threshold | Saved | Restarts a day |
|---|---|---|
| 150k | 83 % | 51 |
| 200k | 79 % | 34 |
| 300k | 70 % | 18 |
| 400k | 62 % | 13 |
| 500k | 54 % | 9 |

⚠️ **Read this table only down its own columns.** It is a separate simulation with its own
model of what a restart costs, which is why its 300k row says 70 % where §1 says 61 % of
context and 44 % of spend. Use it to choose *between thresholds*; do not carry a number out
of it and set it beside a number from §1 — that is the units trap in the opening rule.
300k is the row this pack ships.

---

## 3. A guard that measures the quantity next door instead of the one it guards

**The case:** we counted "222 repeat openings of one file = 19 % of the output" and built
a guard on top of that.

**What it turned out to be:** what was counted was "how many times a file was opened", and
it was passed off as "how much content was duplicated". Those are different quantities.
Byte-identical repeats are **0.2 %**, and every duplicate was below the threshold the guard
was set at.

**That is, the guard was not "catching few" — it could not have caught a single case and
would only ever have fired falsely.** Worse, it blocked reading the second chunk of a file,
that is, it forbade exactly what it advised in the text of its own refusal.

**How to catch this:** before building a check on a metric — compare the metric against a
direct measurement of the thing you are actually guarding.

---

## 4. Four ways to measure spend wrongly

All four were committed in a single sitting, and each produced a confident wrong number.

1. **The tool's name in the transcript is `Agent`, not `Task`.** A `grep` for `"Task"`
   returned **zero against 229 actual launches**.
2. **A human's slash command cannot be looked for among `Skill` calls.** `Skill` is when
   the model takes a skill; a command typed by a human arrives inside that person's own
   message as `<command-name>orchestrate</command-name>`. Counting by `Skill` gave "never
   called once" against **60 calls**.
3. **An image cannot be measured by the length of its base64.** In the transcript it sits
   as a string of hundreds of thousands of characters, but it is billed by area
   (`w × h / 750`). Counting by characters put screenshots in first place at 65 % instead
   of 3 %. A 1440×900 screenshot is about 1.7 thousand tokens, not 124 thousand.
   **Consequence: there is no point economising on screenshots, they are cheap.**
4. **Spend cannot be broken down by the difference in context between neighbouring
   requests.** When a session is restored the context drops to zero and comes back whole,
   and the difference reads the absolute size as growth. That is how "one 'carry on' message
   costs 944 thousand tokens" was born.

**And a fifth, from someone else's report:** dividing the **weighted** token count by the
number of requests and calling the result "context per request". An error of 6–8×, and it
is exactly what led all the conclusions astray.

---

## 5. A test that corrupts its own input

A command containing quotes was fed to the hook through `printf` into JSON, the quotes were
not escaped, the JSON broke, the hook received an empty command and returned "passed". It
looked like a hole in the hook.

**The same class of error as the whole of §4: corrupted measurement conditions are passed
off as the system's behaviour.** Build the input with `json.dumps`, not with `printf`.

### The control run at zero effect, which costs twenty-one seconds

A second case of the same class, and the sharpest one. A tool was built to find out how much
of the suite depends on the calendar: substitute `datetime` and `date` in the project's
modules with subclasses whose `now()` is shifted. It produced **488 failures** — a picture of
catastrophe.

The control run of the same tool, with the shift set to **zero days**, produced **485
failures**. So 485 of the 488 came from the class substitution, not from the shift in time:
a `datetime` subclass breaks type comparisons, `dataclass`, and everything that looks at
`type(...)`. The real signal was **three checks out of 488**. A report saying "half the suite
rests on the calendar" would have been wrong by roughly the ratio by which the noise exceeded
the signal.

**The rule: a tool that has not been run at zero effect is showing you its own breakage and
calling it a finding.** The control here cost a single run — twenty-one seconds. Run it
before you believe the number, not after someone disputes it.

---

## 6. A guard that silently does not see half the cases

Two different breakages of the same class, both in one guard, both found by someone else's
check rather than by its own tests.

**6a. A greedy regex.** The parsing went through `(cat|sed -n[^|]*)\s+(file)`. The greedy
part ate the file name, and `sed -n '1,9999p' file` passed silently.

**6b. An unrelated part of the command switched the check off for the whole command.** The
gate "there is a `>` or a `<<` somewhere in the line → this is a write, skip everything" was
conceived sensibly, but it fired on tails:

| Form | Share of commands | Why it passed |
|---|---|---|
| `cat file 2>/dev/null`, `... 2>&1` | **43 %** | `2>` contains `>` |
| `cat file && python3 - <<PY` | **15 %** | a heredoc somewhere in the command |
| `cat file; echo x > /tmp/y` | 1 % | a write at the end |

**In total the guard was silent on 59 % of commands** — on exactly the way commands are
normally written. Measured over 2413 calls.

**The design that fixes this:** an unrelated part of a command does not switch the check off
for the whole command.
- stderr tails (`2>&1`, `2>file`) are cut before parsing — they are not data writes;
- heredoc bodies are cut before parsing, otherwise a document that contains the text
  `cat file` reads as a read command;
- the command is split into statements (`;`, `&&`, `||`), and a write switches the check off
  only for **its own** statement;
- inside a statement — the pipeline links; a limiter in any link narrows the whole pipeline.

**How to catch this:** the test set must contain the forms **as they are actually written**,
not only the minimal ones. `cat file` was in the tests; `cat file 2>/dev/null` was not, even
though in real work it occurs four times as often.

---

## 7. A guard that forbids what it itself advises

The hook advised, in the text of its refusal, "take a piece selectively: `sed -n` by lines" —
and blocked `sed -n '10,20p'` as a dump, because a narrow range was not recognised as a
limiter.

**The rule:** every action named in a refusal's text must be in the test set as "must pass".

---

## 8. Reading through a variable goes past the guard

The hook receives the command text **before shell variable substitution**. `cat $F` arrives
exactly like that; there is no file named `$F` on disk, and the link is silently discarded.
The variable cannot be expanded — that would mean executing the command.

**The fix is to substitute a solvable problem:** the guard does not have to know *what* is
being read; it is enough to know the *output ceiling*. If I cannot see the file and there is
no limiter — demand a limiter.

---

## 9. A measurement with one byte of headroom

A 20 000 byte threshold was tested on a file of 20 001 bytes. A bad measurement in itself,
even when the cause of the discrepancy turns out to be something else: there are too many
ways to get a false result.

**Test on something that is definitely large.**

---

## 10. An agent launches an agent — a week without a runnable version

**The mechanics:** a code edit triggered a mandatory critic run; the critic always finds
something (that is its function — returning "all clean" would, for it, mean failing); the
finding produced an edit; the edit called for a new critic. The loop never ends. On top of
that the agents were launching their own agents, and the depth kept growing.

From the outside it looks like work. In fact it is a wheel.

**The rule:** the depth is exactly one level. Human → coordinator → agent → report.
An agent that needs another agent writes so as a line in its report and stops.

**The sign that you are on the wheel:** nothing has appeared in the last hour that can be
run and shown to a human.

**Separately:** the critic is **not** run after every edit. Only before committing a working
piece, or on a human's direct request.

---

## ✅ HOW THIS PACK USED TO CREATE RAKE №10, AND WHAT WAS DONE ABOUT IT

`check-critic.sh` was registered on `Stop` and **blocked the end of a turn** until the critic
had run after the last code edit. That is exactly the loop above — only wired into the
harness, that is, **stronger than any rule in `CLAUDE.md`**. A rule can go unfollowed; a hook
cannot. Code edit → block → critic → finding → edit → block → critic, for ever. While it was
registered that way, rule 3 in the `CLAUDE.md` template could not take effect at all.

Three options were on the table:

| Option | What it does | The price |
|---|---|---|
| Move it to `PreToolUse` on `git commit` | the critic runs exactly once per commit | the hook needs editing |
| Take it off `Stop` | the critic runs on request only | you need your own disciplined pass before committing |
| Leave it as it was | every code edit goes through the critic | the loop from §10, a week without a runnable version |

**The first was taken.** The hook now sits on `PreToolUse` with matcher `Bash`, fires only
when the command is a `git commit`, and blocks with `exit 2`. So the critic runs once over a
working piece on its way into a commit, and not once on the agent's own initiative after an
edit — which is how this rake ended up being resolved in a production project.

A guard on the commit and not on the edit is also the honest place for it: a commit is where
a human decides a piece is finished, and §10's loop only exists when something other than a
human decides that.

---

## 11. Delivered without pressing the main button

**The price: a night of the client's time.**

The build was handed over with the words "ready for manual testing", without the main button
ever having been pressed: the checking was done from the console, where that path is not
involved. The button did not work at all — a circular dependency in the initialization that
not one of the 3400 tests could see.

**The rule:** a run from the console, a screenshot from a virtual display and a green test
are **three different things, and none of them replaces the finished file launched the way
it will be launched.** The pass "empty folder → launch → button → result" is mandatory.

---

## 12. Silence is a defect in its own right

In a single day the client **three times** took correct behaviour for a breakage: a closed
exchange showed "reconnecting", a port refused silently after a stuck task, a "single copy"
lock hung without a line of output and did not respond to `Ctrl+C`.

Not one case was an error in the calculations. All three were the program knowing the answer
and not saying it.

**A refusal that never reached the human is equal to a breakage**, and costs more: a breakage
gets fixed, silence gets hunted for.

⚠️ A guard against this is only caught by mutating the **silence**, not the refusal. A check
for "the command was rejected" goes green on a silent failure too.

---

## 13. A test that is green only in the company of its neighbours

A token-protection test relied on a shared registry that the neighbouring tests in the same
file filled in. **It failed alone and passed as part of the file.** The defect was invisible
for two days: a sequential run always let the neighbours get there first.

A parallel run (`pytest -n auto`) exposed it on the very first go — **that is an argument for
parallelism beyond speed**.

**An admission, so it does not happen again:** over three days we found seventeen vacuum
guards, every time by mutation, and **not once did we try the cheapest thing — running the
test on its own.** Mutation catches "the guard does not fail on a breakage", a solitary run
catches "the guard goes green because of its neighbours". These are different defects, and
the second is cheaper to look for.

---

## 14. A marker declared but never applied

`-m "not slow"` had been in the documentation as "the fast run" from the very beginning.
There was **not a single** marker in the tree, and the filter cut nothing off. The fiction
lived for months and made it into every instruction.

**The fix:** the marker was applied from a measurement of the time distribution, and a guard
was put in place that fails if the markup is removed.

**The rule:** a marker that is declared but not applied is worse than one that is absent —
it creates a false sense that a fast run exists.

---

## 15. A package sits in `.venv` but is not declared in the project

`pytest-xdist` had been installed by hand into the developer's environment and was absent
from `pyproject.toml` and the `lock` file. In a fresh clone `-n auto` did not work, and every
timing measurement in the documentation rested on a package the project does not declare.
On top of that the `lock` did not contain `patchelf`, although it is declared in the build group.

**CI found this on the very first run** — exactly what it is set up for.

---

## 16. A green CI tick that does not mean what is expected of it

The reference archive used for comparison is deliberately kept out of git. It is not on the
runner, so **all the comparison tests are silently skipped**. A green CI means "the rest of
the tree is intact", not "the result matched the reference".

**The rule:** if part of the suite is skipped on the runner — that is written next to the
tick, not discovered a month later.

---

## 17. `sed` inside a sentence of prose

A mass file rename was done by textual replacement of a word. `sed` replaced the word
**inside sentences of prose as well** — eleven messages were corrupted.

**The correct technique:** replace the **whole file name** (`0004-file-name.md`), not words
taken from it. A full name is unique, carries the number and the extension, and will not turn
up inside a sentence.

**A related rule:** anything that is a NAME goes in Latin script. Names of variables,
functions, classes, keys, fields **and file names too**. Non-Latin script stays only in text
meant for a human. The grounds are [PEP 672](https://peps.python.org/pep-0672/), and for
files additionally the fact that a non-Latin name breaks paths in the console, in `git`, in
build paths on Windows, and in any output where it is shown as escape sequences.

---

## 18. The rules file grows and stops being read

`CLAUDE.md` grew to 504 lines. A third of it was taken by one section, half of which was a
history of measurements across seven dates — and that same history already lived in a separate
document. Three cases were told twice inside a single file. Another hundred and twenty-five
lines were justifications that had grown into the rules.

**The fix — separate them on the principle "the rule here, the measurement there":** the rule
itself is one or two lines, and "what it was bought with" goes into a separate document with a
link. The result was 261 lines instead of 504, with no rule lost (verified fragment by fragment,
forty-five anchor pieces).

⚠️ **This saves almost nothing** (see §1) — it is done for readability.

---

## 19. A guard that fires on the text of documentation

A hook guarding against calls to the production API blocked **writing a document** in which
that API's address was merely mentioned. A false positive in the safe direction, but worth
knowing about: it is worked around by writing through the `Write` tool, not by suppressing
the hook.

**The rule:** a guard that inspects command text cannot tell a call from a mention. Either
narrow the signal, or know about the workaround and do not waste a call on it.

---

## 20. What NOT to do — also measured

- **Do not trim the briefs given to agents.** The median brief is 4058 characters; we tested
  the hypothesis "the brief retells the files" — pasted blocks of code in the briefs are
  **3 %**. It is an instruction, not a retelling. A thin brief to an agent costs more than the
  tokens it saves.
- **Do not economise on screenshots** — 3 % of the traffic (§4).
- **Do not change an agent's model to save money.** A subagent's internal spend is not recorded
  in the parent project's transcripts at all — on this data the question is unanswerable. It is
  a decision about quality, not about spend.
- **Do not suppress existing linter violations wholesale.** A suppression must name the code
  and the reason: a bare `# noqa` should be forbidden by a rule (`PGH004` in ruff), and the
  same goes for `type: ignore`.

---

## What to install in a new project right now

In this order — the first three are where the money is (§2 has the ratio):

| What | From where | Catches |
|---|---|---|
| `.claude/hooks/context-budget-guard.sh` | this pack | §1 |
| `HANDOFF.md` | the template in the pack | §1 |
| Absolute tokens in the status line | §1 | §1 |
| `.claude/hooks/bash-output-guard.sh` | this pack | §2, §3, §6, §7, §8 |
| The "one level of agents" rule in `CLAUDE.md` | the template in the pack | §10 |
| The "empty folder → button" pass in the delivery checklist | — | §11 |
| `pytest -n auto` from the very beginning | — | §13 |
| CI from day one | — | §15, §16 |

Registering the hooks — `.claude/settings.local.json.example`, the `hooks` section.
How they work and their parameters — [`HOOKS.md`](HOOKS.md).
