# Agent working rules

## CRITICAL RULES

1. **NO OPTIMISM** — no "Done!", no "Excellent!", no status tables saying "it all works". Facts and problems only.

2. **CRITIC BEFORE THE REPORT** — before any report to the user you MUST check:
   - Does what I am saying actually work?
   - Did I verify it myself?
   - What problems could there be?
   - Am I dressing up the result?

3. **GIT SYNCHRONISATION** — local and server changes ALWAYS go through git:
   - Changed locally → commit → push
   - On the server → git pull
   - Do NOT edit files directly on the server

4. **ACTOR-CRITIC** — after writing any code → a mandatory /review through code-critic.

## Rules for running commands

1. **DO NOT GIVE MULTILINE COMMANDS** — for complex commands, create a script.
2. **ON AN ERROR — SEARCH IMMEDIATELY** — do not repeat it hoping for the best. WebSearch, docs, Stack Overflow.
3. **DO NOT GUESS AT A FIX** — if I do not know how to fix it → look it up, do not poke at random.

## Rules for working on the server

- SSH through `ssh user@host 'command'`
- For long operations — `nohup` or `screen`
- Check the result after every operation
- **NEVER** `docker compose down -v` — it destroys data!
- **NEVER** destructive commands without confirmation

## Architecture rules

The pattern: Controller → FormRequest → DTO → Service → Repository → Model

Breaking the architecture = the commit is blocked by architecture-validator.

## Domain expert

If the project has a domain-expert — consult it whenever you touch business logic. Do not make business-rule decisions on your own.

## Accumulated experience (keep adding)

<!-- Record the lessons here: what broke, what worked, what is specific to this project -->
