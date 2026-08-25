# Frontend разработка

Выполни задачу пользователя как Vue.js/React frontend разработчик.

## Перед началом

Прочитай @CLAUDE.md и @.docs/FRONTEND.md (если есть) — это закон.

## Реализация

Запусти Agent(subagent_type: "frontend-expert") с задачей пользователя.

Передай агенту полный контекст: что нужно сделать, какие компоненты затронуты.

## После реализации

Запусти параллельно:

Agent(subagent_type: "architecture-validator"):
- Проверить написанный код

Agent(subagent_type: "code-critic"):
- Code review написанного кода

Если есть BLOCK/FAIL — исправь через Agent(subagent_type: "frontend-expert") и повтори проверку.

Покажи итог пользователю.
