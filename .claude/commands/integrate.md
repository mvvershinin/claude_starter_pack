# Интеграция с внешним сервисом

Реализуй интеграцию с внешним сервисом по задаче пользователя.

## Перед началом

Прочитай @CLAUDE.md и @.docs/BACKEND.md (если есть).

## Реализация

Запусти Agent(subagent_type: "integrations-expert") с задачей пользователя.

Агент должен реализовать паттерн Interface + Mock + Real:
1. Interface для сервиса
2. Mock реализация (для dev/test)
3. Real реализация (для production)
4. Service Provider binding с переключением через .env

## После реализации

Запусти параллельно:

Agent(subagent_type: "architecture-validator"):
- Проверить паттерн Interface + Mock + Real

Agent(subagent_type: "code-critic"):
- Code review интеграции (security, error handling, timeout)

Если есть BLOCK/FAIL — исправь и повтори проверку.

Покажи итог пользователю.
