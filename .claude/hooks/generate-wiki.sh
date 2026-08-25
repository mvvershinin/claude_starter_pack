#!/bin/bash
# Hook: проверяет, затронуты ли архитектурные файлы при Edit/Write,
# и напоминает обновить документацию.
#
# Срабатывает как PostToolUse hook для Edit и Write.
# Входные данные: JSON с tool_input через stdin.

set -euo pipefail

# Читаем input из stdin
INPUT=$(cat)

# Извлекаем путь файла из tool_input
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

if [ -z "$FILE_PATH" ]; then
    exit 0
fi

# Архитектурные файлы, изменение которых требует обновления документации
# НАСТРОЙТЕ ПОД СВОЙ ПРОЕКТ
WATCH_PATTERNS=(
    "CLAUDE.md"
    "docker-compose"
    "database/migrations/"
    "app/Models/"
    ".env.demo"
    ".env.example"
    ".docs/"
)

MATCHED=false
for pattern in "${WATCH_PATTERNS[@]}"; do
    if [[ "$FILE_PATH" == *"$pattern"* ]]; then
        MATCHED=true
        break
    fi
done

if [ "$MATCHED" = true ]; then
    # Проверяем, не является ли сам файл документацией (избегаем рекурсии)
    if [[ "$FILE_PATH" == *".docs/wiki/"* ]]; then
        exit 0
    fi

    cat <<'EOF'
{"systemMessage":"📝 DOCS: Изменён архитектурный файл. Проверь актуальность документации в .docs/"}
EOF
fi
