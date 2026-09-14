#!/bin/bash
# Injects reminders on every user message
# Hook: UserPromptSubmit
# Purpose: Claude "forgets" the rules in long sessions — this hook reminds it

cat <<'REMINDER'
⚡ REMINDER (on-every-message hook):
1. CRITIC — after writing code you MUST run code-critic. If score < 70 — fix it and re-check. Loop until APPROVE.
2. ARCHITECTURE — the Controller → FormRequest → DTO → Service → Repository → Model pattern. A violation is a bug.
3. NO OPTIMISM — no "Done!", no "Excellent!". Facts and problems only.
4. CHECK YOURSELF — before reporting: does what I am claiming actually work?
REMINDER

exit 0
