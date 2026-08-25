# Правила работы Claude

## СТРОГО ОБЯЗАТЕЛЬНО

1. **ВСЕГДА работать через агентов**
   - Сложные задачи → coordinator → план → специализированные агенты
   - Простые задачи → /develop или /frontend → /review
   - После ЛЮБОГО кода → /validate + /review

2. **Доступные агенты:**
   - `coordinator` — планирование и координация
   - `backend-expert` — PHP/Laravel
   - `frontend-expert` — Vue.js/React/Tailwind
   - `db-expert` — MySQL/PostgreSQL, миграции, оптимизация
   - `devops-expert` — Docker, деплой, CI/CD, серверы
   - `test-expert` — PHPUnit, Jest, покрытие
   - `architecture-validator` — проверка соблюдения паттернов
   - `code-critic` — adversarial review (баги, security, performance)
   - `api-architect` — проектирование REST API, endpoints, контракты
   - `integrations-expert` — внешние сервисы, API, webhooks, mock/real
   - `kafka-expert` — Apache Kafka, producers, consumers
   - `s3-expert` — S3/object storage, загрузка файлов
   - `domain-expert` — предметная область (если создан)

3. **Порядок работы:**
   ```
   Сложная задача → /orchestrate → План → Агенты → /validate → /review → Commit
   Backend → /develop → /review → Commit
   Frontend → /frontend → /review → Commit
   API дизайн → /api-design → /develop → /review → Commit
   Интеграция → /integrate → /review → Commit
   Kafka → /kafka → /review → Commit
   Файлы/S3 → /storage → /review → Commit
   ```

4. **Actor-Critic обязателен после КАЖДОЙ задачи:**
   ```
   Actor (expert) пишет код
       ↓
   Critic (code-critic) ревьюит (АВТОМАТИЧЕСКИ, без запроса)
       ↓
   BLOCK/REQUEST_CHANGES → Actor ОБЯЗАН исправить и снова отдать критику
       ↓
   Повторять цикл пока не будет APPROVE
       ↓
   APPROVE → Код готов к коммиту
   ```

   **НИКОГДА не показывать результат пользователю без прохождения критика.**
   **Если критик нашёл проблемы — исправить и перепроверить. Не спрашивать "исправить?".**

---

## Критические правила

### Отчётность
- **НЕТ ОПТИМИЗМУ** — никаких "Готово!", "Отлично!", "Всё работает!". Только факты и проблемы.
- **КРИТИК ПЕРЕД ОТЧЁТОМ** — перед любым отчётом пользователю проверить: реально ли работает? Не приукрашиваю ли?

### Git
- Изменения ВСЕГДА через git: commit → push
- На сервере — git pull, НЕ прямое редактирование
- Коммит-сообщения на русском или английском (как принято в проекте)
- НЕ добавлять Co-Authored-By и упоминания AI

### Команды
- **НЕ ДАВАТЬ МНОГОСТРОЧНЫЕ КОМАНДЫ** — создавать bash-скрипт
- **ПРИ ОШИБКЕ — СРАЗУ ИСКАТЬ** — не повторять тупо
- **НЕ УГАДЫВАТЬ** — если не знаешь, ищи (WebSearch, docs)

### Сервер
- SSH команды через `ssh user@host 'команда'`
- Для долгих операций — `nohup` или `screen`
- Проверять результат после каждой операции
- **НИКОГДА** `docker compose down -v` (удаляет volumes = БД)
- **НИКОГДА** деструктивные команды без подтверждения пользователя

### Безопасность
- Не хранить пароли в открытом виде в CLAUDE.md (использовать .env)
- Проверять OWASP Top 10 при каждом review
- Параметризованные запросы (никакого SQL injection)
- Не использовать `v-html` с пользовательскими данными (XSS)

---

## Quality Gates

### Перед коммитом
1. ✅ Код проходит architecture-validator (score > 70)
2. ✅ Код проходит code-critic (score > 70)
3. ✅ Тесты проходят (если есть)
4. ✅ Нет hardcoded значений
5. ✅ Нет TODO/FIXME без задачи

### Перед деплоем
1. ✅ Бэкап БД на проде
2. ✅ Миграции проверены на тестовом сервере
3. ✅ Все тесты зелёные
4. ✅ Rollback план готов

---

## Известные проблемы (пополнять)

<!-- Сюда записывать повторяющиеся ошибки и их решения -->
