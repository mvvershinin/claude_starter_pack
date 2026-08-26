#!/bin/bash
# Stop hook — проверка что code-critic был запущен
# Хук: Stop
# Назначение: блокирует завершение если код изменён после последнего ревью
#
# ОГРАНИЧЕНИЕ: видны только правки через Edit/Write/NotebookEdit. Запись файла
# через Bash (sed -i, heredoc, генераторы фреймворка) выглядит в транскрипте
# как вызов Bash и здесь не засчитывается. Перечислить все способы записать
# файл шеллом нельзя, поэтому надёжный вариант — сравнивать git status между
# SessionStart и Stop. Не сделано, см. HOOKS.md.

set -uo pipefail

INPUT=$(cat)
TRANSCRIPT=$(echo "$INPUT" | jq -r '.transcript_path // empty' 2>/dev/null)

[ -n "$TRANSCRIPT" ] && [ -r "$TRANSCRIPT" ] || exit 0

# Транскрипт разбирается как JSON, а не грепается по сырым байтам:
# grep инвертирует по ЦЕЛОЙ строке, а один ход ассистента может содержать
# несколько tool_use сразу. Правка .php рядом с правкой README в одном ходу
# отбрасывалась вместе с ней, и реальное изменение кода становилось невидимым.
# Заодно снимается зависимость от форматирования JSON (пробелы после двоеточий).
#
# Маркер слэш-команды засчитывается только в записях user и только в блоках
# text: иначе достаточно ассистенту упомянуть команду в прозе, чтобы правка
# кода считалась отревьюенной — то есть чтобы защита молча выключилась.
#
# jq выдаёт события в порядке документа, поэтому позиции считать не нужно:
# достаточно посмотреть, что в потоке последнее. Это важно, потому что Stop
# срабатывает в конце каждого хода, а транскрипт накопительный — критик,
# отработавший в начале сессии, не должен покрывать поздние правки.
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

# Нет правок кода — проверять нечего
printf '%s\n' "$SCAN" | grep -qx CODE || exit 0

# Последнее событие CODE означает, что код меняли после последнего критика
if [ "$(printf '%s\n' "$SCAN" | grep -x -e CODE -e CRIT | tail -1)" = CODE ]; then
    echo '{"decision": "block", "reason": "⚡ СТОП. Код изменён после последнего запуска критика. Запусти /review перед завершением. Правило: каждое изменение кода проходит критика."}'
fi

exit 0
