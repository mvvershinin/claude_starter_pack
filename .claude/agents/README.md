# Claude Code Agents System

Мульти-агентная система для Laravel проектов с обязательным Actor-Critic циклом.

---

## КРИТИЧЕСКИЕ ПРАВИЛА

### 1. ВСЕ СЛОЖНЫЕ ЗАДАЧИ ЧЕРЕЗ КООРДИНАТОРА

Для задач > 3 файлов, новых фич, рефакторинга:
```bash
/orchestrate
```

### 2. CRITIC ПОСЛЕ КАЖДОЙ ЗАДАЧИ — БЕЗ ИСКЛЮЧЕНИЙ

После написания/изменения кода **ВСЕГДА** автоматически запускается:
```bash
/validate   # проверка архитектуры
/review     # code review, баги, security
```

**Если критик нашёл проблемы — агент ОБЯЗАН исправить и повторить проверку.**
**Цикл повторяется до APPROVE. Пользователь получает только проверенный код.**

### 3. ПРЕДМЕТНЫЙ ЭКСПЕРТ

Если в проекте есть domain-expert — обращаться к нему при работе с бизнес-логикой. Не принимать решения о бизнес-правилах самостоятельно.

---

## Slash-команды

| Команда | Агент | Когда использовать |
|---------|-------|-------------------|
| `/orchestrate` | coordinator | Сложные задачи, планирование |
| `/develop` | backend-expert | Backend код (Laravel) |
| `/frontend` | frontend-expert | Vue.js/React компоненты |
| `/api-design` | api-architect | Проектирование REST API |
| `/integrate` | integrations-expert | Внешние сервисы, API, webhooks |
| `/kafka` | kafka-expert | Kafka producers/consumers |
| `/storage` | s3-expert | Файлы, S3, upload/download |
| `/validate` | architecture-validator | Проверка паттернов |
| `/review` | code-critic | Code review, баги |
| `/test` | test-expert | Написание тестов |

---

## Быстрый старт

### Новая фича (сложная)
```bash
/orchestrate
# → координатор планирует → запускает агентов → validate → review → APPROVE
```

### Простой баг (1-2 файла)
```bash
/develop
# → fix → автоматически review → если проблемы → fix → review → APPROVE
```

### Проверка качества
```bash
/validate
/review
```

---

## Доступные агенты

| # | Имя | Модель | Роль | Когда использовать |
|---|-----|--------|------|-------------------|
| 0 | **coordinator** | **Opus** | Планировщик | Сложные задачи, декомпозиция |
| 1 | **backend-expert** | **Opus** | Backend | Laravel: Services, Repositories, Controllers |
| 2 | **frontend-expert** | **Opus** | Frontend | Vue.js/React, Tailwind CSS, Pinia |
| 3 | **db-expert** | Sonnet | БД | MySQL/PostgreSQL, миграции, оптимизация |
| 4 | **devops-expert** | Sonnet | DevOps | Docker, деплой, CI/CD, серверы |
| 5 | **test-expert** | Sonnet | Тесты | PHPUnit, Jest, coverage |
| 6 | **architecture-validator** | Sonnet | Валидация | Проверка соблюдения паттернов |
| 7 | **code-critic** | Sonnet | Code review | Adversarial review, баги, security |
| 8 | **api-architect** | **Opus** | API дизайн | REST API endpoints, контракты |
| 9 | **integrations-expert** | **Opus** | Интеграции | Внешние сервисы, API, webhooks |
| 10 | **kafka-expert** | **Opus** | Kafka | Producers, consumers, schema registry |
| 11 | **s3-expert** | **Opus** | Файлы | S3, signed URLs, upload/download |
| — | **domain-expert** | По задаче | Предметная область | Бизнес-логика проекта (создаётся из шаблона) |

### Выбор модели
- **Opus** — генерация кода, координация, сложные решения (дороже, точнее)
- **Sonnet** — анализ, валидация, тесты (дешевле, быстрее)

---

## Actor-Critic Pattern

**ОБЯЗАТЕЛЬНО после КАЖДОЙ задачи. Автоматически.**

```
Actor (backend-expert / frontend-expert) создаёт код
    ↓
Critic (code-critic) ревьюит (score 0-100)
    ↓
< 70 (BLOCK / REQUEST_CHANGES)
    → Actor ОБЯЗАН исправить
    → Снова отдаёт критику
    → Повторять до APPROVE
    ↓
≥ 70 (APPROVE)
    → Код готов к коммиту
    → Показать пользователю
```

**Никогда:**
- Не показывать код пользователю без прохождения критика
- Не спрашивать "исправить?" — исправлять самому
- Не пропускать цикл для "мелких" задач (мелких не бывает)

---

## Предметный эксперт (Domain Expert)

### Зачем
Claude знает код, но не знает твой бизнес. Предметный эксперт:
- Знает сущности и их связи
- Знает бизнес-правила и ограничения
- Знает критические потоки и race conditions
- Говорит на языке домена

### Как создать
1. Скопируй `TEMPLATE-domain-expert.md`
2. Переименуй: `02-[domain]-expert.md`
3. Заполни секции: сущности, правила, потоки
4. Coordinator и другие агенты будут обращаться к нему автоматически

### Примеры
- `02-booking-expert.md` — система бронирования
- `02-ecommerce-expert.md` — интернет-магазин
- `02-medical-expert.md` — медицинская система

---

## Архитектура Laravel (ОБЯЗАТЕЛЬНЫЙ паттерн)

```
HTTP Request → Controller → FormRequest → DTO → Service → Repository → Model → DB
```

### ЗАПРЕЩЕНО
- ❌ Business logic в Controllers
- ❌ DB queries в Services (только Repository)
- ❌ Mass assignment ($fillable/$guarded)
- ❌ try-catch в Controllers
- ❌ Facades в Services/Repositories
- ❌ Business logic в Jobs
- ❌ Хардкод enum-значений
- ❌ Inline class paths (`new \App\...`)
- ❌ Generic exceptions

### ОБЯЗАТЕЛЬНО
- ✅ DTO в FormRequest->toDTO()
- ✅ Repository для DB access
- ✅ Service для business logic
- ✅ Interface для Service/Repository
- ✅ DI через конструктор
- ✅ Eager loading (N+1 prevention)
- ✅ Nested Resources
- ✅ Кастомные exceptions

---

## Workflow паттерны

### Новая фича (Full Stack)
```
Phase 1 (parallel): db-expert (schema) + coordinator (plan)
Phase 2: backend-expert (API + services)
Phase 3: frontend-expert (UI)
Phase 4: test-expert (tests)
Phase 5 (parallel): architecture-validator + code-critic
Phase 6: Исправления по результатам критика → повторная проверка → APPROVE
```

### Исправление бага
```
Phase 1: backend-expert / frontend-expert (investigate + fix)
Phase 2: test-expert (regression test)
Phase 3: code-critic (review) → fix если нужно → re-review → APPROVE
```

### Рефакторинг
```
Phase 1: architecture-validator (текущее состояние)
Phase 2: backend-expert (рефакторинг)
Phase 3: test-expert (обновить тесты)
Phase 4: code-critic (review) → fix → re-review → APPROVE
```

---

## Quality Gates

1. **После implementation** → `architecture-validator` (score ≥ 70)
2. **Перед commit** → `code-critic` (score ≥ 70)
3. **Если score < 70** → исправить → повторить проверку
4. **Перед deployment** → `test-expert` (coverage check)

---

## Структура файлов

```
.claude/
├── settings.local.json             # Permissions, hooks
├── settings.md                     # Правила поведения
├── agents/
│   ├── README.md                   # Этот файл
│   ├── 00-coordinator.md           # Координатор
│   ├── 01-backend-expert.md        # Laravel backend
│   ├── 02-frontend-expert.md       # Vue.js/React frontend
│   ├── 03-db-expert.md             # MySQL/PostgreSQL
│   ├── 04-devops-expert.md         # Docker, деплой
│   ├── 05-test-expert.md           # PHPUnit, Jest
│   ├── 06-architecture-validator.md # Проверка паттернов
│   ├── 07-code-critic.md           # Code review
│   ├── 08-api-architect.md         # REST API дизайн
│   ├── 09-integrations-expert.md   # Внешние сервисы
│   ├── 10-kafka-expert.md          # Apache Kafka
│   ├── 11-s3-expert.md             # S3/Object Storage
│   └── TEMPLATE-domain-expert.md   # Шаблон предметного эксперта
├── commands/
│   ├── orchestrate.md
│   ├── develop.md
│   ├── frontend.md
│   ├── api-design.md
│   ├── integrate.md
│   ├── kafka.md
│   ├── storage.md
│   ├── review.md
│   ├── test.md
│   └── validate.md
└── hooks/
    ├── on-every-message.sh         # Напоминание правил
    ├── check-critic.sh             # Блокировка без review
    └── generate-wiki.sh            # Напоминание обновить документацию
```
