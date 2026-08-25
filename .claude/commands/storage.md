# Файловое хранилище (S3)

Реализуй работу с файлами по задаче пользователя.

## Перед началом

Прочитай @CLAUDE.md и @.docs/BACKEND.md (если есть).

## Реализация

Запусти Agent(subagent_type: "s3-expert") с задачей пользователя.

Передай контекст: какие файлы, размеры, форматы, нужны ли signed URLs.

## После реализации

Запусти параллельно:

Agent(subagent_type: "architecture-validator"):
- Проверить код

Agent(subagent_type: "code-critic"):
- Code review (security: MIME validation, random filenames, no direct public access)

Если есть BLOCK/FAIL — исправь и повтори проверку.

Покажи итог пользователю.
