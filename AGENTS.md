# Агенты и Скиллы — подробное руководство

## Два механизма расширения Claude Code

Claude Code из коробки — один AI который делает всё сам. Это работает для простых задач. Для сложных — нужна специализация. Два механизма:

| | Агенты (Agents) | Скиллы (Skills) |
|---|---|---|
| **Что это** | Суб-процессы Claude со своими правилами | Инструкции которые подгружаются в текущую сессию |
| **Как работает** | Запускается отдельный Claude с отдельным контекстом | Текст скилла вставляется в контекст текущего Claude |
| **Когда использовать** | Параллельная работа, изоляция, тяжёлые задачи | Быстрые действия, шаблоны, процедуры |
| **Где хранятся** | `.claude/agents/` | `.claude/skills/` |
| **Как вызывать** | Через Agent tool (Claude решает сам) | Через `/команду` (пользователь вызывает) |
| **Контекст** | Свой (не видит основную сессию целиком) | Общий (работает в текущей сессии) |
| **Параллельность** | Да — несколько агентов одновременно | Нет — один скилл за раз |

---

## Агенты (Agents)

### Что это

Агент — это отдельный экземпляр Claude который запускается как суб-процесс. У него:
- Свой системный промпт (файл `.claude/agents/XX-name.md`)
- Свой набор инструментов (Read, Write, Edit, Bash, etc.)
- Своя модель (Opus для сложного, Sonnet для простого)
- Свой контекст (не видит всю историю основной сессии)

**Аналогия:** Ты — менеджер проекта. Агенты — твоя команда. Ты даёшь задачу backend-разработчику, он делает и возвращает результат. Ты не диктуешь каждую строчку — даёшь задачу и контекст.

### Как создать агента

Файл `.claude/agents/XX-name.md`:

```markdown
---
name: backend-expert
description: Laravel backend разработчик
tools: Read, Write, Edit, Grep, Glob, Bash
model: opus
---

# Backend Expert

## Роль
Ты — senior Laravel разработчик. Пишешь код по паттерну:
Controller → FormRequest → DTO → Service → Repository → Model

## Правила
- Business logic только в Services
- DB queries только через Repositories
- Никакого mass assignment
[...]

## Чеклист перед ответом
- [ ] Код следует архитектурному паттерну
- [ ] Нет hardcoded значений
- [ ] Eager loading где нужно
```

### Frontmatter (заголовок)

```yaml
---
name: agent-name          # Уникальное имя
description: Описание     # Что делает (одна строка)
tools: Read, Write, ...   # Какие инструменты доступны
model: opus               # Модель: opus (мощнее) или sonnet (быстрее/дешевле)
skills: sequential         # Дополнительные навыки (опционально)
---
```

### Доступные инструменты (tools)

| Tool | Что делает | Когда давать |
|------|-----------|-------------|
| `Read` | Читать файлы | Почти всегда |
| `Write` | Создавать файлы | Когда агент пишет код |
| `Edit` | Редактировать файлы | Когда агент правит код |
| `Grep` | Поиск по содержимому | Для исследования кодовой базы |
| `Glob` | Поиск файлов по паттерну | Для навигации по проекту |
| `Bash` | Выполнять команды | Осторожно — можно ограничить |
| `Agent` | Запускать других агентов | Только для координатора |
| `WebSearch` | Поиск в интернете | Для исследования/отладки |
| `WebFetch` | Загрузка веб-страниц | Для документации |

**Принцип:** давай агенту минимум необходимых инструментов. Критику не нужен Write — он только читает и анализирует. Координатору нужен Agent — он запускает других.

### Выбор модели

| Модель | Когда использовать | Стоимость |
|--------|-------------------|-----------|
| **opus** | Генерация кода, сложная логика, архитектурные решения | Дороже, медленнее |
| **sonnet** | Анализ, валидация, планирование, review | Дешевле, быстрее |
| **haiku** | Простые задачи, форматирование, парсинг | Самый дешёвый |

**Практика:** backend-expert и frontend-expert на Opus (пишут код), остальные на Sonnet (анализируют).

### Как Claude выбирает агента

Claude читает `description` каждого агента и сам решает кого запустить на основе задачи. Или ты можешь указать явно через slash-команду (`/develop` → backend-expert).

### Как агенты общаются

Агенты **не общаются напрямую**. Схема:

```
Пользователь → Claude (основная сессия)
                  ↓
              Координатор (агент)
                  ↓
    ┌─────────────┼─────────────┐
    ↓             ↓             ↓
backend-expert  db-expert   frontend-expert
    ↓             ↓             ↓
    └─────────────┼─────────────┘
                  ↓
              Результаты → Claude → Пользователь
```

Координатор запускает агентов, собирает результаты, передаёт дальше.

---

## Агенты в стартер-паке

### 00-coordinator (Оркестратор)

**Модель:** Opus
**Роль:** Единственная точка входа для сложных задач. Декомпозирует, планирует, делегирует.
**Вызов:** `/orchestrate`

```
Пользователь: "Добавь систему уведомлений"
    ↓
Координатор:
  1. Читает CLAUDE.md, docs/
  2. Разбивает на подзадачи
  3. Phase 1: db-expert (схема) + backend-expert (API)
  4. Phase 2: frontend-expert (UI)
  5. Phase 3: test-expert (тесты)
  6. Phase 4: architecture-validator + code-critic
  7. Если critic < 70 → исправления → повторная проверка
  8. Отчёт пользователю
```

### 01-backend-expert

**Модель:** Opus
**Роль:** Пишет PHP/Laravel код по архитектурному паттерну.
**Вызов:** `/develop`

Знает: Controllers, FormRequests, DTOs, Services, Repositories, Models, Jobs, Resources, Enums, Exceptions. Следит за SOLID, DI, нет mass assignment, нет Facades в бизнес-логике.

### 02-frontend-expert

**Модель:** Opus
**Роль:** Пишет Vue.js/React код.
**Вызов:** `/frontend`

Знает: Composition API, `<script setup>`, Pinia, Tailwind, accessibility, loading/error states. Запрещено: Options API, v-html с пользовательскими данными, hardcoded переводы.

### 03-db-expert

**Модель:** Sonnet
**Роль:** Проектирование БД, миграции, оптимизация.

Знает: MySQL/PostgreSQL, индексы, foreign keys, JSON-колонки, full-text search, N+1 prevention, lockForUpdate для race conditions.

### 04-devops-expert

**Модель:** Sonnet
**Роль:** Docker, деплой, серверы, CI/CD.

Знает: docker-compose, Dockerfile, rootless Docker, Nginx/Apache, SSH, nohup, деплой-процедуры, rollback. НИКОГДА: `docker compose down -v`.

### 05-test-expert

**Модель:** Sonnet
**Роль:** Пишет тесты.
**Вызов:** `/test`

Знает: PHPUnit (unit + feature), Jest (Vue), factories, mocks, coverage goals (100% critical, 80% services, 60% overall).

### 06-architecture-validator

**Модель:** Sonnet
**Роль:** Проверяет код по чеклисту паттернов.
**Вызов:** `/validate`

Проверяет каждый слой: Controller (тонкий?), FormRequest (toDTO?), Service (нет DB?), Repository (нет логики?), Model (нет $fillable?), DTO (readonly?). Выдаёт score 0-100.

### 07-code-critic

**Модель:** Sonnet
**Роль:** Adversarial review — ищет что сломается.
**Вызов:** `/review`

Проверяет: OWASP Top 10, баги, performance, N+1, race conditions, frontend↔backend контракт, data compatibility. Вердикт: APPROVE (≥70) / REQUEST_CHANGES / BLOCK (<50).

### 08-api-architect

**Модель:** Opus
**Роль:** Проектирует REST API — endpoints, HTTP-методы, status codes, request/response контракты.

Знает: RESTful conventions, API versioning (/api/v1), status codes, error format, naming conventions (plural nouns, kebab-case). Работает в паре с backend-expert: архитект проектирует → expert реализует.

### 09-integrations-expert

**Модель:** Opus
**Роль:** Интеграция с внешними сервисами — APIs, webhooks, очереди.

Знает: Interface + Mock + Real паттерн, Service Provider binding для mock/real переключения, timeout на каждый запрос, custom exceptions для недоступности сервисов. Обязательно: кредиты только через .env, логи без PII.

### 10-kafka-expert

**Модель:** Opus
**Роль:** Apache Kafka интеграция — producers, consumers, Schema Registry.

Знает: RdKafka, SASL_SSL, Confluent wire format, consumer groups, dead-letter queues. Producer/Consumer — отдельные классы, не в Services. Schema validation перед отправкой. Config через .env.

### 11-s3-expert

**Модель:** Opus
**Роль:** Файловое хранилище — S3, Yandex Object Storage, MinIO.

Знает: config/filesystems.php, signed URLs, `guessExtension()` (NEVER `getClientOriginalExtension()`), случайные имена файлов (`bin2hex(random_bytes(16))`), FormRequest валидация MIME. Никогда не отдавать файлы напрямую — только через Laravel route.

### TEMPLATE-domain-expert

**Модель:** По задаче
**Роль:** Шаблон для предметного эксперта — знает бизнес-логику проекта.

Заполняешь: сущности, бизнес-правила, критические потоки, race conditions, терминологию. Другие агенты обращаются к нему за контекстом.

---

## Скиллы (Skills)

### Что это

Скилл — это markdown-файл с инструкциями который подгружается в текущую сессию Claude по команде. В отличие от агента, скилл **не создаёт отдельный процесс** — он расширяет текущий Claude.

**Аналогия:** Агент — это вызвать коллегу. Скилл — это открыть инструкцию и следовать ей самому.

### Как создать скилл

Файл `.claude/skills/skill-name/SKILL.md`:

```markdown
---
name: deploy
description: Процедура деплоя на продакшн
---

# Deploy Procedure

## Перед деплоем
1. Все тесты зелёные (`php artisan test`)
2. Code review пройден
3. Бэкап БД на проде

## Деплой
1. `git push origin main`
2. SSH на сервер: `ssh user@host`
3. `cd /path/to/project && git pull`
4. `php artisan migrate --force`
5. `php artisan config:cache`
6. `php artisan route:cache`
7. `php artisan queue:restart`

## После деплоя
1. Проверить главную страницу
2. Проверить API endpoints
3. Мониторинг ошибок 15 минут

## Откат
1. `git revert HEAD`
2. `php artisan migrate:rollback`
3. Повторить кэширование
```

### Структура директории

```
.claude/
└── skills/
    └── skill-name/
        ├── SKILL.md          # Основной файл (обязательно)
        └── references/       # Дополнительные материалы (опционально)
            ├── checklist.md
            └── examples.md
```

### Как вызвать скилл

```
> /deploy
```

Claude подгружает содержимое `SKILL.md` и следует инструкциям.

### Когда использовать скилл, а не агента

| Ситуация | Что использовать |
|----------|-----------------|
| Написать код | **Агент** (backend-expert) |
| Процедура деплоя | **Скилл** (пошаговая инструкция) |
| Code review | **Агент** (code-critic, нужна изоляция) |
| Генерация changelog | **Скилл** (шаблон + текущий контекст) |
| Параллельная работа | **Агенты** (каждый в своём процессе) |
| Чеклист перед релизом | **Скилл** (последовательные шаги) |
| Анализ кодовой базы | **Агент** (отдельный контекст, не засоряет основной) |

### Примеры полезных скиллов

**Deploy** — процедура деплоя (шаги, проверки, откат)

**Hotfix** — экстренное исправление (минимальный процесс, быстрый деплой)

**New-feature** — чеклист для новой фичи (от планирования до review)

**Onboarding** — инструкция для нового разработчика (стек, архитектура, как запустить)

**Incident** — процедура при инциденте (диагностика, фикс, постмортем)

---

## Команды (Commands) vs Скиллы (Skills)

В Claude Code есть два похожих механизма:

### Commands (`.claude/commands/`)

```markdown
# .claude/commands/develop.md
Запусти агента backend-expert для этой задачи.
Используй паттерн Controller → FormRequest → DTO → Service → Repository → Model.
После — обязательно /review.
```

**Вызов:** `/develop`
**Суть:** Короткая инструкция, обычно запускает агента или задаёт режим работы.

### Skills (`.claude/skills/name/SKILL.md`)

Более сложная структура с frontmatter, references, и подробными инструкциями.

**Вызов:** `/skill-name`
**Суть:** Полноценная процедура с контекстом и шагами.

### Что выбрать

- **Одна строка "запусти такого-то агента"** → Command
- **Процедура из 10+ шагов с контекстом** → Skill
- **Не уверен** → Начни с Command, если станет сложно — переведи в Skill

---

## Практика: собрать систему с нуля

### Минимальная конфигурация (1 день)

```
.claude/
├── settings.local.json      # Permissions
├── hooks/
│   └── on-every-message.sh  # Напоминание про review
└── commands/
    ├── develop.md            # "Пиши код по паттерну"
    └── review.md             # "Проверь код"
```

### Средняя конфигурация (1 неделя)

```
.claude/
├── settings.local.json
├── settings.md               # Правила поведения
├── hooks/
│   ├── on-every-message.sh
│   └── check-critic.sh
├── agents/
│   ├── 01-backend-expert.md
│   ├── 06-architecture-validator.md
│   └── 07-code-critic.md
└── commands/
    ├── develop.md
    ├── review.md
    └── validate.md
```

### Полная конфигурация (стартер-пак)

```
.claude/
├── settings.local.json
├── settings.md
├── hooks/
│   ├── on-every-message.sh
│   ├── check-critic.sh
│   └── generate-wiki.sh
├── agents/
│   ├── 00-coordinator.md
│   ├── 01-backend-expert.md
│   ├── 02-frontend-expert.md
│   ├── 03-db-expert.md
│   ├── 04-devops-expert.md
│   ├── 05-test-expert.md
│   ├── 06-architecture-validator.md
│   ├── 07-code-critic.md
│   ├── 08-api-architect.md
│   ├── 09-integrations-expert.md
│   ├── 10-kafka-expert.md
│   ├── 11-s3-expert.md
│   ├── TEMPLATE-domain-expert.md
│   └── README.md
├── commands/
│   ├── orchestrate.md
│   ├── develop.md
│   ├── frontend.md
│   ├── review.md
│   ├── validate.md
│   └── test.md
└── skills/
    └── deploy/
        └── SKILL.md
```

---

## FAQ

### "Агенты тратят больше токенов?"

Да. Каждый агент — отдельный контекст, отдельные запросы к API. Но экономия времени и качества перекрывает стоимость. Один правильно написанный код дешевле трёх переделок.

### "Можно без агентов?"

Можно. CLAUDE.md + хуки + команды уже дают 80% пользы. Агенты — для масштаба: когда задачи сложные и нужна специализация.

### "Агент может запустить другого агента?"

Да, если у него есть tool `Agent`. Обычно это только координатор. Остальные агенты не должны запускать друг друга — это создаёт хаос.

### "Скилл может запустить агента?"

Нет напрямую. Скилл — это инструкция для текущего Claude. Но в инструкции можно написать "запусти агента backend-expert" и Claude сделает это.

### "Как отладить агента?"

1. Запусти вручную: напиши в Claude "запусти агента backend-expert с задачей X"
2. Посмотри что он делает — Claude покажет результат
3. Если делает не то — поправь инструкции в файле агента
4. Итерируй: правь → запускай → смотри результат

### "Сколько агентов нужно?"

Для маленького проекта: 2-3 (backend-expert, code-critic, может db-expert).
Для среднего: 5-6 (+ coordinator, frontend-expert, test-expert).
Для большого: все 12 + domain-expert (включая api-architect, integrations, kafka, s3).

Не создавай агентов "про запас". Добавляй когда появляется реальная потребность.
