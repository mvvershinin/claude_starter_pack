#!/bin/bash
# Stop hook — checks that code-critic was actually run
# Hook: Stop
# Purpose: blocks the session from ending if code changed after the last review
#
# LIMITATION: only edits made through Edit/Write/NotebookEdit are visible. A file
# written through Bash (sed -i, a heredoc, a framework generator) shows up in the
# transcript as a Bash call and is not counted here. There is no way to enumerate
# every way a shell can write a file, so the reliable variant is to compare
# git status between SessionStart and Stop. Not done yet, see HOOKS.md.

set -uo pipefail

INPUT=$(cat)
TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // empty' 2>/dev/null)

[ -n "$TRANSCRIPT" ] && [ -r "$TRANSCRIPT" ] || exit 0

# The transcript is parsed as JSON rather than grepped as raw bytes:
# grep inverts over a WHOLE line, and a single assistant turn can contain
# several tool_use blocks at once. An edit to a .php file sitting next to an edit
# to README in the same turn was discarded along with it, and a real code change
# became invisible. This also removes the dependence on JSON formatting
# (whitespace after the colons).
#
# The slash-command marker is only counted in user records and only inside text
# blocks: otherwise it would be enough for the assistant to mention the command
# in prose for a code edit to count as reviewed — that is, for the guard to
# switch itself off silently.
#
# jq emits events in document order, so there is no need to track positions:
# it is enough to look at what comes last in the stream. That matters because
# Stop fires at the end of every turn while the transcript is cumulative — a
# critic that ran at the start of the session must not cover later edits.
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
    echo '{"decision": "block", "reason": "⚡ STOP. The code changed after the last critic run. Run /review before finishing. The rule: every code change goes through the critic."}'
fi

exit 0
