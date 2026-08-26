#!/bin/bash
# Stop hook — проверка что code-critic был запущен
# Хук: Stop
# Назначение: блокирует завершение если код был написан но не прошёл review

INPUT=$(cat)
TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // empty')

[ -n "$TRANSCRIPT" ] && [ -f "$TRANSCRIPT" ] || exit 0

# grep -c при нуле совпадений печатает "0" И возвращает 1 — без этой обёртки
# в переменную попадали две строки и сравнение падало с integer expression expected
count() {
    local n
    n=$(grep -cE "$1" "$TRANSCRIPT" 2>/dev/null) || n=0
    printf '%s' "${n:-0}"
}

# Вызов инструмента записан как {"type":"tool_use","name":"Edit"},
# поля "tool_name" в транскрипте нет
CODE_CHANGES=$(count '"name":"(Edit|Write|NotebookEdit)"')
[ "$CODE_CHANGES" -gt 0 ] || exit 0

# Только реальный запуск агента или слэш-команды.
# Искать подстроку "code-critic" нельзя: её вставляют системный список агентов
# и сам on-every-message.sh, поэтому она есть в любом транскрипте
CRITIC_RUNS=$(count '"subagent_type":"(code-critic|architecture-validator)"|<command-name>/(review|validate)</command-name>')

if [ "$CRITIC_RUNS" -eq 0 ]; then
    echo '{"decision": "block", "reason": "⚡ СТОП. Код был изменён но code-critic НЕ запущен. Запусти /review перед завершением. Правило: каждое изменение кода проходит критика."}'
fi

exit 0
