#!/bin/bash
# Stop — a session-length guard.
#
# Measured 2026-09-14 (`PITFALLS.md` §1): the three longest sessions account for
# 64 % of all cache reads. A session starts at 35–58k tokens and grows to 0.8–1.0M;
# the median request in such a session pays for 380–540k. Simulated on the actual
# traffic: a 300k threshold cuts 61 % of the context and 44 % of the total spend,
# at a cost of about 1.8 restarts a day.
#
# Human memory cannot be relied on here: the status line shows a percentage of a
# 1M window, and 300k looks like "only 30 % used". Window occupancy and the price
# of a request are different quantities. The hook says the second one out loud
# (rule 13).
#
# The hook does NOT block and does NOT get in the way: it only shows a line to the
# person paying the bill. The decision — save the state and /clear — is theirs.

set -uo pipefail

INPUT=$(cat)

parse() {
    if command -v jq >/dev/null 2>&1; then
        printf '%s' "$INPUT" | jq -r "$1 // empty" 2>/dev/null
    elif command -v python3 >/dev/null 2>&1; then
        printf '%s' "$INPUT" | python3 -c \
"import json,sys;d=json.load(sys.stdin);print(d.get('${1#.}',''))" 2>/dev/null
    fi
}

TRANSCRIPT=$(parse '.transcript_path')
SID=$(parse '.session_id')
[ -n "${TRANSCRIPT:-}" ] && [ -f "$TRANSCRIPT" ] || exit 0

command -v python3 >/dev/null 2>&1 || {
    printf '⚠️ context-budget-guard: no python3 — the session-length guard IS NOT WORKING.\n' >&2
    exit 0
}

THRESHOLD=300000

CTX=$(python3 - "$TRANSCRIPT" <<'PY' 2>/dev/null
import json,sys
ctx=0
with open(sys.argv[1], errors='ignore') as f:
    for line in f:
        try: u=(json.loads(line).get('message') or {}).get('usage')
        except Exception: continue
        if u:
            v=(u.get('input_tokens',0) + u.get('cache_read_input_tokens',0)
               + u.get('cache_creation_input_tokens',0))
            if v: ctx=v
print(ctx)
PY
)
[ -n "${CTX:-}" ] && [ "$CTX" -gt 0 ] 2>/dev/null || exit 0
[ "$CTX" -ge "$THRESHOLD" ] || exit 0

# Do not nag with the same line: the next one only when it has grown another 100k.
MARK_DIR="${CLAUDE_PROJECT_DIR:-$PWD}/.claude/.state/${SID:-nosession}"
MARK="${MARK_DIR}/context-warned"
mkdir -p "$MARK_DIR" 2>/dev/null || true
PREVIOUS=0
[ -f "$MARK" ] && PREVIOUS=$(cat "$MARK" 2>/dev/null || echo 0)
[ "$CTX" -ge "$((PREVIOUS + 100000))" ] || exit 0
printf '%s' "$CTX" > "$MARK" 2>/dev/null || true

K=$((CTX / 1000))
TEXT="⚠️ Session context is ${K}k tokens, the 300k threshold has been crossed.
Every following request pays for all ${K}k again: cache reads are 70 % of this project's spend.
The move: append to HANDOFF.md (what is done, where you stopped) → /clear → the new session reads it and carries on.
Measurement and cost: PITFALLS.md"

if command -v jq >/dev/null 2>&1; then
    jq -nc --arg t "$TEXT" '{systemMessage:$t}'
else
    python3 -c 'import json,sys;print(json.dumps({"systemMessage":sys.argv[1]}))' "$TEXT"
fi
exit 0
