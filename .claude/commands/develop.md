# Backend разработка

Выполни задачу пользователя как Laravel backend разработчик.

## Перед началом

Прочитай @CLAUDE.md и @.docs/BACKEND.md (если есть) — это закон.

## Реализация

Запусти Agent(subagent_type: "backend-expert") с задачей пользователя.

Передай агенту полный контекст: что нужно сделать, какие файлы затронуты.

## После реализации

Запусти параллельно:

Agent(subagent_type: "architecture-validator"):
- Проверить написанный код

Agent(subagent_type: "code-critic"):
- Code review написанного кода

Если есть BLOCK/FAIL — исправь через Agent(subagent_type: "backend-expert") и повтори проверку.

Покажи итог пользователю.
