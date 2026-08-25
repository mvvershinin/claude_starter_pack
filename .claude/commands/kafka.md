# Kafka интеграция

Реализуй Kafka producer/consumer по задаче пользователя.

## Перед началом

Прочитай @CLAUDE.md и @.docs/BACKEND.md (если есть).

## Реализация

Запусти Agent(subagent_type: "kafka-expert") с задачей пользователя.

Передай контекст: топики, формат сообщений, consumer groups, нужна ли Schema Registry.

## После реализации

Запусти параллельно:

Agent(subagent_type: "architecture-validator"):
- Проверить код

Agent(subagent_type: "code-critic"):
- Code review (security, error handling, DLQ)

Если есть BLOCK/FAIL — исправь и повтори проверку.

Покажи итог пользователю.
