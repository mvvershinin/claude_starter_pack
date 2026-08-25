#!/bin/bash
# Stop hook — проверка что code-critic был запущен
# Хук: Stop
# Назначение: блокирует завершение если код был написан но не прошёл review

INPUT=$(cat)
TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // empty')

if [ -z "$TRANSCRIPT" ]; then
    exit 0
fi

if [ -f "$TRANSCRIPT" ]; then
    # Проверяем: был ли написан код (Edit/Write tools)?
    CODE_CHANGES=$(grep -cE '"tool_name":"(Edit|Write)"' "$TRANSCRIPT" 2>/dev/null || echo "0")

    # Если код менялся — был ли запущен code-critic?
    if [ "$CODE_CHANGES" -gt 0 ]; then
        CRITIC_RUNS=$(grep -c 'code-critic\|/review\|architecture-validator\|/validate' "$TRANSCRIPT" 2>/dev/null || echo "0")

        if [ "$CRITIC_RUNS" -eq 0 ]; then
            echo '{"decision": "block", "reason": "⚡ СТОП. Код был изменён но code-critic НЕ запущен. Запусти /review перед завершением. Правило: каждое изменение кода проходит критика."}'
            exit 0
        fi
    fi
fi

exit 0
