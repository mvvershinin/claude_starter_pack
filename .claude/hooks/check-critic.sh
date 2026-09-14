#!/bin/bash
# PreToolUse: Bash — the critic must have run before a commit.
# Hook: PreToolUse, matcher Bash. Blocks with exit 2.
#
# ⚠️ REVISION 2. Previously this was registered on `Stop` and blocked the end of a turn
# after every code edit. That is exactly the loop `PITFALLS.md` §10 measured at a week
# of work without a single runnable version: an edit calls the critic, the critic always
# finds something (returning "all clean" would, for it, mean failing), the finding calls
# for an edit, and the edit calls the critic again. Wired into the harness it was stronger
# than any rule in CLAUDE.md, so rule 3 there could not take effect.
#
# Now it fires on one event only — `git commit` — so the critic runs exactly once per
# commit of a working piece, and never on the agent's own initiative after an edit.
# That is the third option from the table in `PITFALLS.md` §10.
#
# LIMITATION (unchanged): only edits made through Edit/Write/NotebookEdit are visible.
# A file written from the shell (sed -i, a heredoc, a framework generator) appears in the
# transcript as a Bash call and is not counted. There is no way to enumerate every way a
# shell can write a file, so the reliable variant is to compare git status between
# SessionStart and this point. Not done yet, see HOOKS.md.

set -uo pipefail

INPUT=$(cat)

command -v jq >/dev/null 2>&1 || exit 0

CMD=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // empty' 2>/dev/null)
TRANSCRIPT=$(printf '%s' "$INPUT" | jq -r '.transcript_path // empty' 2>/dev/null)

[ -n "${CMD:-}" ] || exit 0
[ -n "${TRANSCRIPT:-}" ] && [ -r "$TRANSCRIPT" ] || exit 0

# Is this actually a `git commit`? The command is split into statements, and inside each
# one the verb is found by skipping prefixes; `commit` must be git's first non-flag
# argument. That way `git log --grep=commit` and `echo "git commit"` do not trigger it.
command -v python3 >/dev/null 2>&1 || exit 0
IS_COMMIT=$(CMD="$CMD" python3 <<'PY' 2>/dev/null
import os, re, shlex
cmd = os.environ.get("CMD", "")
PREFIXES = {"sudo", "time", "env", "nohup", "exec"}

def split_statements(s):
    parts, cur, quote, i = [], [], None, 0
    while i < len(s):
        c = s[i]
        if quote:
            if c == quote: quote = None
            cur.append(c); i += 1; continue
        if c in "'\"":
            quote = c; cur.append(c); i += 1; continue
        if c in ";\n" or s.startswith("&&", i) or s.startswith("||", i) or c == "|":
            parts.append("".join(cur)); cur = []
            i += 2 if s[i:i+2] in ("&&", "||") else 1
            continue
        cur.append(c); i += 1
    parts.append("".join(cur))
    return [p for p in parts if p.strip()]

for stmt in split_statements(cmd):
    try: w = shlex.split(stmt)
    except ValueError: w = stmt.split()
    i = 0
    while i < len(w) and (w[i] in PREFIXES or "=" in w[i].split("/")[0]):
        i += 1
    if i >= len(w) or os.path.basename(w[i]) != "git":
        continue
    # skip git's own options (-C path, -c k=v, --git-dir=...)
    j = i + 1
    while j < len(w) and w[j].startswith("-"):
        j += 2 if w[j] in ("-C", "-c", "--git-dir", "--work-tree") else 1
    if j < len(w) and w[j] == "commit":
        print("YES"); break
PY
)
[ "${IS_COMMIT:-}" = "YES" ] || exit 0

# Events in document order; the last one decides. Same parsing as revision 1: the
# transcript is read as JSON rather than grepped, because one assistant turn can hold
# several tool_use blocks on a single JSONL line.
SCAN=$(jq -Rr '
    (fromjson? // empty) as $d
    | ($d.message.content?) as $c
    | if ($c | type) == "string" then
        if ($d.type? == "user")
           and ($c | test("<command-name>/(review|validate)</command-name>"))
        then "CRIT" else empty end
      elif ($c | type) == "array" then
        $c[]
        | select(type == "object")
        | if (.type? == "tool_use") then
            if ((.name? // "") | test("^(Edit|Write|NotebookEdit)$"))
               and (((((.input.file_path? // .input.notebook_path? // "")) | test("\\.(md|txt|ya?ml|json|lock)$"; "i"))) | not)
            then "CODE"
            elif ((.input.subagent_type? // "") | test("^(code-critic|architecture-validator)$"))
            then "CRIT"
            else empty end
          elif ($d.type? == "user") and (.type? == "text")
               and ((.text? // "") | test("<command-name>/(review|validate)</command-name>"))
          then "CRIT"
          else empty end
      else empty end
' 2>/dev/null < "$TRANSCRIPT")

# No code edits — nothing to check
printf '%s\n' "$SCAN" | grep -qx CODE || exit 0

# A trailing CODE event means the code was changed after the last critic run
if [ "$(printf '%s\n' "$SCAN" | grep -x -e CODE -e CRIT | tail -1)" = CODE ]; then
    printf '⛔ COMMIT WITHOUT A REVIEW\n\n%s\n' \
"The code changed after the last critic run. Run /review before committing.

This fires on a commit only — not after every edit. One pass over a working piece,
then the commit. The rule and the measurement behind it: PITFALLS.md §10." >&2
    exit 2
fi

exit 0
