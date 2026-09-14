#!/bin/bash
# PreToolUse: Bash — a context-spend guard.
#
# 13 % of the calls carry 32 % of all the output — file dumps with no limiter.
# Whatever does land in the context is re-read by every following request, so it is
# paid for not once but as many times as there are requests left in the session.
# Measurement — `PITFALLS.md`.
#
# ⚠️ REVISION 2, 2026-09-14. The first one was switched off on 59 % of commands and
# said nothing about it. The cause was the gate "there is a `>` or a `<<` somewhere
# in the line → skip everything": it was meant as "this writes a file, it does not
# read one", but it fired on unrelated parts of the command. Measured over 2413
# calls: `2>` or `2>&1` at the tail — 43 % of commands, a heredoc somewhere in the
# command — 15 %, a write at the end — 1 %. That is, the guard stayed silent on
# exactly the way commands are normally written. Found by a cross-check, reproduced
# here verbatim.
#
# Hence the shape of the parser: **an unrelated part of a command does not switch
# the check off for the whole command.**
#   • stderr tails (`2>&1`, `2>file`) are cut before parsing — they are not data writes;
#   • heredoc bodies are cut before parsing, otherwise a document that contains the
#     text `cat file` reads as a read command;
#   • the command is split into statements (`;`, `&&`, `||`), and a write only
#     switches the check off for ITS OWN statement;
#   • inside a statement — the pipeline links; a limiter in any link narrows the
#     whole pipeline.
#
# The block is exit 2 with stderr: that works regardless of the hooks' JSON schema version.
#
# ⚠️ WHAT THE REFUSAL DOES NOT CLAIM. It does not say that reading a 291 KB file puts
# 73k tokens into the context — that would be false. Claude Code cuts Bash output at
# roughly 18 000 characters and substitutes an "Output too large" placeholder.
# Measured over 2422 outputs: maximum 18 129 characters, none above 20 000, p99 10 114,
# p90 2 348, median 434. So an oversized dump does not flood the context; the cost is
# different and still real — the call is spent, only a fragment arrives, and the file
# has to be read again anyway, selectively this time. That is the argument the refusal
# makes.
#
# ⚠️ There is no REPEAT-read check here, and that is a decision from measurement, not
# an omission. Among 1731 outputs only 10 were byte-identical repeats, 0.2 % of the
# volume, and every one of them was below the threshold — the guard could not have
# caught a single one and would only ever have fired falsely.
# Confirmed independently on a second set: 0.23 %.

set -uo pipefail

INPUT=$(cat)

# python3 is needed both to parse the command and as the fallback input parser.
# Without it the guard does not work, and it is obliged to say so out loud: a guard
# that silently lets everything through is worse than no guard at all.
if ! command -v python3 >/dev/null 2>&1; then
    printf '⚠️ bash-output-guard: no python3 — THE SPEND GUARD IS NOT WORKING.\n' >&2
    exit 0
fi

CMD=$(printf '%s' "$INPUT" | python3 -c \
'import json,sys
try: print(json.load(sys.stdin).get("tool_input",{}).get("command",""), end="")
except Exception: pass' 2>/dev/null)

[ -n "${CMD:-}" ] || exit 0

THRESHOLD_BYTES=20000

VERDICT=$(CMD="$CMD" THRESHOLD="$THRESHOLD_BYTES" python3 <<'PY' 2>/dev/null
import os, re, shlex

cmd = os.environ.get("CMD", "")
threshold = int(os.environ.get("THRESHOLD", "20000"))

READS = {"cat", "sed", "head", "tail", "less", "more", "nl", "tac"}
NARROWS = {"head", "tail", "wc", "grep", "egrep", "fgrep", "rg", "jq", "sort", "uniq"}
PREFIXES = {"cd", "sudo", "time", "env", "nohup", "exec"}

# 1. Heredoc bodies are data, not a command. Cut them before any parsing.
def strip_heredocs(s: str) -> str:
    out, i = [], 0
    for m in re.finditer(r"<<-?\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1", s):
        out.append(s[i:m.start()])
        end = re.search(r"^\s*%s\s*$" % re.escape(m.group(2)), s[m.end():], re.M)
        i = m.end() + (end.end() if end else len(s) - m.end())
    out.append(s[i:])
    return " ".join(out)

# 2. stderr tails are not data writes. `2>/dev/null` is on 43 % of commands.
def strip_stderr(s: str) -> str:
    return re.sub(r"\d?>&\d|\b2>>?\s*\S+", " ", s)

# 3. Splitting into statements and links — outside quotes.
def split_on(s: str, seps: tuple) -> list:
    parts, cur, quote, i = [], [], None, 0
    while i < len(s):
        c = s[i]
        if quote:
            if c == quote: quote = None
            cur.append(c); i += 1; continue
        if c in "'\"":
            quote = c; cur.append(c); i += 1; continue
        for sep in seps:
            if s.startswith(sep, i):
                parts.append("".join(cur)); cur = []; i += len(sep); break
        else:
            cur.append(c); i += 1
    parts.append("".join(cur))
    return [p for p in parts if p.strip()]

def words(link: str) -> list:
    try: return shlex.split(link)
    except ValueError: return link.split()

def verb(link: str) -> str:
    w = words(link); i = 0
    while i < len(w) and (w[i] in PREFIXES or "=" in w[i].split("/")[0]):
        i += 2 if w[i] == "cd" else 1
    return os.path.basename(w[i]) if i < len(w) else ""

text = strip_stderr(strip_heredocs(cmd))

for stmt in split_on(text, (";", "&&", "||", "\n")):
    # A write only switches the check off for ITS OWN statement.
    if re.search(r"(?<![0-9])>>?", stmt):
        continue
    links = split_on(stmt, ("|",))
    if not links:
        continue
    # A limiter in any link narrows the whole pipeline.
    limited = any(verb(l) in NARROWS for l in links)
    for a, b in re.findall(r"sed\s+-n\s+['\"]?(\d+),(\d+)p", stmt):
        if int(b) - int(a) <= 500: limited = True
    if limited:
        continue
    for l in links:
        if verb(l) not in READS:
            continue
        for s in words(l)[1:]:
            if s.startswith("-"):
                continue
            # The command arrives BEFORE shell variable substitution. It cannot be
            # expanded — that would be executing it. So the size is unknown, and
            # instead of "which file is this" we demand "limit the output".
            if "$" in s or "`" in s:
                print("VAR"); raise SystemExit
            if os.path.isfile(s) and os.path.getsize(s) > threshold:
                print("BIG\t%s\t%d" % (s, os.path.getsize(s))); raise SystemExit
print("OK")
PY
)

refuse() {
    printf '⛔ CONTEXT SPEND GUARD\n\n%s\n\n%s\n' "$1" \
"Measured 2026-09-14: Bash output is 58 % of everything the tools put into the
context, and every following request in the session re-reads it. The analysis is
in PITFALLS.md" >&2
    exit 2
}

case "${VERDICT:-OK}" in
VAR)
    refuse "The file is named by a variable — the guard cannot see what is being read or how big it is.
It cannot expand the variable: that would mean executing the command.

Add a limiter and the output ceiling becomes known regardless of the file:
| head -n 50, or a range sed -n '1,50p', or a grep for the thing you need.
If you genuinely need the whole file — say so explicitly: | head -n 100000."
    ;;
BIG*)
    F=$(printf '%s' "$VERDICT" | cut -f2)
    SZ=$(printf '%s' "$VERDICT" | cut -f3)
    refuse "The file $F is $SZ bytes and is being read whole with no limiter.

You will not get the content this way in any case: Claude Code cuts Bash output at
roughly 18 000 characters and substitutes an \"Output too large\" placeholder. The call
will be spent, only a fragment reaches the context, and you will have to read it
again — selectively this time.

Take what you need straight away: | head -n 50, or a range sed -n '1,50p', or a grep
for the thing you need.
If you need the size rather than the content — wc -l.
If you genuinely need the whole file — say so explicitly: | head -n 100000."
    ;;
esac

exit 0
