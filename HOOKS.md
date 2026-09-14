# Hooks — automatic enforcement on Claude

## What they are

Hooks are bash scripts that run automatically at particular moments in Claude Code's work. They inject text into Claude's context or block actions.

**Why:** in long sessions Claude starts to "forget" the rules. After 10-15 messages it can:
- Skip the code review
- Say "Done!" without checking
- Break the architectural pattern
- Forget a mandatory step

Hooks are guard rails. They do not replace the rules in CLAUDE.md — they **remind** Claude of them and **block** violations.

---

## How they work

### Trigger points (events)

| Event | When it fires | What you can do |
|-------|---------------|-----------------|
| `UserPromptSubmit` | On every user message | Inject a reminder into the context |
| `Stop` | When the session ends | Block if something was not done |
| `PreToolUse` | Before a tool is called | Block a dangerous action |
| `PostToolUse` | After a tool is called | Check the result |
| `SubagentStop` | When a subagent finishes | Check the agent's result |

### Types of hook

**Text injection** — the hook writes text to stdout, and Claude sees it as a system message:
```bash
#!/bin/bash
echo "⚡ REMINDER: run code-critic after writing code"
exit 0
```

**Blocking** — the hook writes JSON with `"decision": "block"`, and Claude cannot continue:
```bash
#!/bin/bash
echo '{"decision": "block", "reason": "The code has not been reviewed. Run /review."}'
exit 0
```

---

## The hooks in the starter pack

### 1. on-every-message.sh

**Event:** `UserPromptSubmit` (every message)

**What it does:** reminds Claude of the mandatory rules:
- code-critic after every code change
- The architectural pattern
- "No optimism"
- Self-check before reporting

**Why:** without this hook Claude "forgets" after ten messages that it has to run the review. With the hook the reminder arrives every time. Claude sees it as a system instruction and follows it.

### 2. check-critic.sh

**Event:** `PreToolUse`, matcher `Bash`. **Blocks** (exit 2) — but only on a `git commit`.

**What it does:**
1. Checks that the command really is a `git commit` (the command is split into statements, and `commit` must be git's first non-flag argument — so `git log --grep=commit` and `echo "git commit"` do not trigger it)
2. Looks into the session transcript
3. Finds the last code edit (Edit/Write/NotebookEdit, not counting documentation)
4. Finds the last critic run — the code-critic or architecture-validator agent, or the /review or /validate command
5. If the code edit is later than the last critic — **blocks the commit**

**Why on the commit and not on `Stop`.** Revision 1 sat on `Stop` and blocked the end of a turn after every code edit. That is the loop `PITFALLS.md` §10 measured at a week of work without a single runnable version, and being in the harness it overrode rule 3 in `CLAUDE.md` outright. On the commit the guard keeps its value — nothing unreviewed gets in — without the loop: a commit is where a human decides a piece is finished.

**Order is compared, not the mere fact.** `Stop` fires at the end of every turn, while the transcript is cumulative over the whole session. If you check "did the critic run at least once", then after the very first run the hook falls silent for the rest of the session and misses every later edit. So the events are written out in document order and the last one decides: a trailing `CODE` means the code was changed after the critic.

**Limitation: edits made through Bash are invisible.** The detection only catches `Edit`, `Write` and `NotebookEdit`. Writing a file from the shell — `sed -i`, a heredoc, a framework generator — appears in the transcript as a `Bash` call and is not counted. Regexes cannot close this: there are more ways to write a file from a shell than can be enumerated, and there are far too many harmless commands containing `>` (logs, temporary files) — any list produces both misses and false positives at the same time.

From this follows a conflict with rule 7 in `CLAUDE.md` ("for complex commands, create a bash script"): an agent following that rule literally goes around the critic check. For now this is a known limitation. The reliable fix is not to guess from the command text but to compare `git status --porcelain` between `SessionStart` and `Stop`: then it does not matter which tool made the edit. Caveats: it does not catch gitignored files, and it needs to handle the case where the tree was already dirty before the session started.

**The residual vector.** A `/review` run is identified by the command marker in the user's message. If the user themselves pastes text containing that marker — by copying a piece of documentation, say — a code edit will be counted as reviewed. There is nothing to tell pasted text from a typed command: a slash-command record in the transcript has no field at all that is unique compared with an ordinary message (verified). We consider this acceptable: the hook is the agent's self-discipline, not protection against the user, and the user already has a direct way to switch the hooks off through `disableAllHooks`.

**Documentation edits do not count as code.** `.md`, `.txt`, `.yml`, `.json` and `.lock` files are excluded from the detection — running the critic with a PHP/Vue checklist over a README is pointless and teaches people to ignore the hook.

**The transcript is parsed with `jq`, not grepped.** A single assistant turn can contain several tool calls at once, and they all sit on one JSONL line. Grep can only accept or discard such a line whole — an edit to a `.php` file next to an edit to README in the same turn was discarded along with it, and the real code change became invisible. `jq` walks `message.content[]` element by element and emits events in document order — so no position arithmetic is needed, it is enough to take the last event. A side benefit: the detection stopped depending on JSON formatting, whereas a grep over raw bytes broke on a single space after a colon.

---

⚠️ **`check-critic.sh` and rule 3 in `CLAUDE.md` contradict each other.**
The hook blocks the end of a turn until the critic has run after every code edit;
rule 3 forbids exactly that, from measurement (`PITFALLS.md` §10 — a week without a
runnable version on this loop). **The hook is stronger than the rule.** Which one to
keep has to be decided before the project starts, otherwise the choice makes itself —
in favour of the hook.

---

### 3. bash-output-guard.sh

**Event:** `PreToolUse`, matcher `Bash`. **Blocks** (exit 2).

Stops a whole file being dumped into the context. Measured on two projects: `Bash`
output is 58 % of everything the tools put into the context, and 13 % of the calls
carry 32 % of that output.

**What the refusal does NOT claim.** It does not say that reading a 291 KB file puts
73k tokens into the context — that would be false. Claude Code cuts Bash output at
roughly 18 000 characters and substitutes an "Output too large" placeholder (measured
over 2422 outputs: maximum 18 129 characters, none above 20 000, p99 10 114, p90 2 348,
median 434). The true argument is the stronger one: the call is spent, only a fragment
reaches the context, and the file has to be read again anyway — selectively this time.

**Two refusal cases:**
- a file larger than 20 000 bytes is read with no limiter;
- the file is named by a variable (`cat $F`) and there is no limiter. The hook sees the
  command **before shell variable substitution** and cannot expand it — so instead of
  "which file is this" it demands "limit the output".

**It lets through:** a narrow `sed -n` range (width ≤ 500 lines), `head`, `tail`,
`wc`, `grep`, `| jq`, writing files through a heredoc or a redirect.
**The explicit way out**, if you really need the whole file: `| head -n 100000`.

**The 20 000 byte threshold is calibrated for one particular tree.** Look at the size
distribution in yours before taking it as it is.

⚠️ **Install this one second.** Measured over 2423 real calls, this guard removes 1.96 % of
the spend; the 300k session threshold below removes 44 % — about twenty times more. The guard
is worth keeping because it is nearly free and it trains selective reading, but if you only
have attention for one hook, make it `context-budget-guard.sh`. The ratio is in
`PITFALLS.md` §2.

⚠️ **What is deliberately absent from the hook: a repeat-read check.** It existed and was
removed from measurement — byte-identical repeats were 0.2 %, and every duplicate was
below the threshold, meaning the check could not have fired except falsely. Details —
`PITFALLS.md` §3.

### 4. context-budget-guard.sh

**Event:** `Stop`. **Blocks nothing** — it prints a `systemMessage`.

It says out loud when the session context has grown past 300k: "append to `HANDOFF.md` → `/clear`".
Measured: the three longest sessions account for 64 % of all cache reads, and a 300k
threshold cuts 61 % of the context and 44 % of the spend at a cost of ~1.8 restarts a day.

It does not nag: the next line comes only when the context has grown another 100k. The
marker lives in `.claude/.state/<session_id>/context-warned`.

**Complement it with the status line.** A percentage of the window answers the wrong
question: at 300k it shows "30 %", and that is true about the window's headroom, but
three hundred thousand is what gets paid for every following request. Show absolute tokens:

```bash
pct=$((current * 100 / size)); k=$((current / 1000))
if [ "$current" -ge 300000 ]; then c='01;31'; else c='01;36'; fi
printf "\033[%sm[%dk / %d%%]\033[00m" "$c" "$k" "$pct"
```

### 5. generate-wiki.sh

**Event:** `PostToolUse`, matcher `Edit|Write`. **Blocks nothing** — it prints a `systemMessage`.

Watches the paths that an edit to makes the documentation stale (`CLAUDE.md`,
`docker-compose`, `database/migrations/`, `app/Models/`, `.env.example`, `.docs/`) and
reminds you to bring `.docs/` back in line. The watch list is at the top of the script —
tune it for your project.

---

## How to add your own hook

### Step 1: Create the script

```bash
# .claude/hooks/my-hook.sh
#!/bin/bash

# The check's logic
echo "⚡ My reminder"
exit 0
```

### Step 2: Make it executable

```bash
chmod +x .claude/hooks/my-hook.sh
```

### Step 3: Register it in the settings

In `.claude/settings.local.json` (per project) or `~/.claude/settings.json` (global):

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": ".claude/hooks/my-hook.sh",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

### The parameters

- **`matcher`** — a regex for filtering (empty = always fires)
- **`type`** — always `"command"`
- **`command`** — the path to the script (relative to the project root)
- **`timeout`** — the timeout in seconds (a hook must not hang for long)

---

## Examples of useful hooks

### A reminder about tests

```bash
#!/bin/bash
# on-every-message: a reminder about tests
cat <<'EOF'
⚡ Do not forget: after a feature or a fix — write a test (/test).
Coverage: 100% critical paths, 80% services, 60% overall.
EOF
exit 0
```

### Blocking destructive commands

```bash
#!/bin/bash
# PreToolUse: blocking dangerous commands
INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

# Block docker compose down -v
if echo "$COMMAND" | grep -q "docker compose down -v"; then
    echo '{"decision": "block", "reason": "⛔ docker compose down -v removes the volumes (the database). Use docker compose down without -v."}'
    exit 0
fi

# Block rm -rf /
if echo "$COMMAND" | grep -q "rm -rf /"; then
    echo '{"decision": "block", "reason": "⛔ rm -rf / is blocked."}'
    exit 0
fi

exit 0
```

### A git check before a push

```bash
#!/bin/bash
# PreToolUse: a reminder before a push
INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')

if echo "$COMMAND" | grep -q "git push"; then
    echo "⚡ Before the push: did the tests pass? Was the review done? Was the architecture checked?"
fi

exit 0
```

### A reminder about CLAUDE.md at the start

```bash
#!/bin/bash
# UserPromptSubmit: on the first message, remind it to read CLAUDE.md
# (it will fire on every message, but Claude is smart — it will not re-read it every time)
cat <<'EOF'
📋 Read CLAUDE.md if you have not already. It has the architecture, the rules, the prohibitions.
EOF
exit 0
```

---

## Debugging hooks

### The hook does not fire?

1. Check the file is executable: `chmod +x .claude/hooks/my-hook.sh`
2. Check the path in the settings — it is relative to the project root
3. Check that `disableAllHooks` is NOT set to `true`
4. Try running it by hand: `bash .claude/hooks/my-hook.sh`

### The hook breaks the work?

1. Switch it off temporarily: `"disableAllHooks": true` in settings.local.json
2. Check the exit code — the hook should return `exit 0`
3. Check the timeout — if the script is slow, raise the timeout
4. Check the JSON format for blocking — it must be valid JSON

### Logging

Add a log line to the hook:
```bash
echo "$(date): hook triggered" >> /tmp/claude-hooks.log
```

---

## The architecture of hooks

```
The user submits a message
    ↓
[UserPromptSubmit hooks] → inject text into the context
    ↓
Claude processes it (seeing the injected text)
    ↓
Claude calls a tool (Edit, Bash, etc.)
    ↓
[PreToolUse hooks] → can block
    ↓
The tool runs
    ↓
[PostToolUse hooks] → check the result
    ↓
Claude finishes
    ↓
[Stop hooks] → can block the ending
```

---

## Where to keep hooks

- **Per project** (`.claude/hooks/`) — committed to git, they work for everyone who clones the project
- **Global** (`~/.claude/hooks/`) — they work in every project

Registration:
- Per project → `.claude/settings.local.json` (in the project)
- Global → `~/.claude/settings.json` (the home directory)

---

## Tips

1. **Hooks must be fast** — a timeout of 5-10 seconds. Do not make HTTP requests or heavy checks inside a hook.

2. **Do not overcomplicate** — 2-3 hooks are enough. One for a reminder, one for blocking. If there are too many hooks, Claude starts to drown in instructions.

3. **A hook's text is a system instruction** — Claude takes the hook's output as an instruction from the system. Write it short and concrete. Not "please think about the review" but "RUN /review".

4. **Blocking vs reminding** — use blocking (`"decision": "block"`) only for what is critical. For everything else — just text on stdout. Too much blocking = irritation.

5. **Hooks do not replace CLAUDE.md** — they remind Claude of the rules, they do not contain the rules. The rules are in CLAUDE.md and settings.md. Hooks are enforcement.

6. **Test it** — run the hook by hand (`bash .claude/hooks/my-hook.sh`) before registering it. A broken hook can break the whole session.
