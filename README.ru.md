# Claude Code Starter Pack v2

[English](README.md) · **Русский**

> ⚠️ **Перед заведением проекта прочитай [`PITFALLS.md`](PITFALLS.md)** — двадцать
> граблей, на которых уже наступали, с ценой каждой. Половина списка — про то,
> как получить уверенное неверное число.

Стартер-пак для агентской разработки с Claude Code. Включает мульти-агентную систему, архитектурные паттерны, quality gates и шаблоны для быстрого старта.

> **Новичок?** Начни с [QUICKSTART.ru.md](QUICKSTART.ru.md) — там объяснено с нуля, для тех кто не слышал про агентскую разработку.
>
> **Про хуки:** [HOOKS.md](HOOKS.md) — что такое хуки, зачем нужны, как написать свой (по-английски).
>
> **Про агентов и скиллы:** [AGENTS.md](AGENTS.md) — что такое агенты, что такое скиллы, чем отличаются, как создать, когда что использовать (по-английски).

### Документация

| Документ | English | Русский |
|----------|---------|---------|
| Обзор (этот файл) | [README.md](README.md) | [README.ru.md](README.ru.md) |
| Старт с нуля | [QUICKSTART.md](QUICKSTART.md) | [QUICKSTART.ru.md](QUICKSTART.ru.md) |
| Хуки | [HOOKS.md](HOOKS.md) | — |
| Агенты и скиллы | [AGENTS.md](AGENTS.md) | — |
| Грабли | [PITFALLS.md](PITFALLS.md) | — |

Переведены только два вводных документа. Всё остальное — справочники, шаблоны
и конфигурация в `.claude/` — только на английском: это то, что Claude грузит
в свой контекст (`CLAUDE.md` ссылается на `PITFALLS.md`, хуки — на `HOOKS.md`),
а вторая копия того, что читает модель, неизбежно расходится с первой.

---

## Что это даёт: замеры

Цифры ниже сняты с этого репозитория и с трёх рабочих проектов. Метод: считаются символы (не байты — для кириллицы это разница в 1.65 раза), кириллица ≈ 2.5 символа на токен, латиница и код ≈ 4. Это оценка порядка величины, а не токенайзер Claude.

Замерено на этом репозитории 14.09.2026, после перевода пака на английский. Латиница
токенизируется плотнее кириллицы, поэтому абсолютные числа здесь ниже, чем были у
русских исходников; переносится соотношение.

### Постоянный контекст не растёт вместе с числом ролей

12 ролей и 10 команд — это 18 815 токенов инструкций. В каждом запросе из них висит ноль: тело агента читается только когда агент вызван.

| В каждом запросе | Токенов |
|---|---|
| Глобальный `~/.claude/CLAUDE.md` | 128 |
| `CLAUDE.md` проекта | 2 932 |
| Описания агентов в системном промпте | 275 |
| Инжекция хука `on-every-message` | 103 |
| **Итого постоянно** | **3 438** |
| Если бы то же самое лежало в CLAUDE.md | 21 875 |
| **Экономия** | **18 437 (84%)** |

На рабочих проектах соотношение то же: 92% при 11 ролях и 11 скиллах, 86% при 12 ролях, 89% при 13 ролях. Эти три замерены на русскоязычных конфигах.

### Инструкции задачи не оседают в диалоге

Типовая задача — координатор плюс два профильных агента плюс команда — это 5 537 токенов инструкций. Они исполняются **в отдельном контекстном окне субагента**: в основной диалог не попадает ни строки, наружу возвращается только результат. Там, где правила подгружаются markdown-файлами в общий контекст, эти токены оплачиваются до конца сессии.

### Критик не может починить то, что ревьюит

```yaml
# .claude/agents/07-code-critic.md
tools: Read, Grep, Glob     # ни Write, ни Edit
```

`code-critic` и `architecture-validator` объявлены read-only. Это не просьба в промпте, а список прав, который выдаёт харнесс. Критик физически не способен по-тихому поправить найденное и отчитаться об успехе — ревью и правка разведены на уровне доступа к инструментам.

### Правила исполняются, а не рекомендуются

`deny` в `settings.local.json` — не абзац в документации, а запрет на уровне харнесса:

```json
"deny": ["Bash(rm -rf *)", "Bash(docker compose down -v*)"]
```

Такая команда отклоняется до запуска, независимо от того, что агент о ней думает. То же с хуками: `UserPromptSubmit` инжектит правила в каждое сообщение (103 токена), `Stop` возвращает `{"decision":"block"}` и не даёт закончить сессию, если код изменён после последнего прогона критика. Их выполняет харнесс, а не модель — забыть или пропустить нельзя.

### Модель под роль

Генерация и координация — Opus (7 ролей), анализ и валидация — Sonnet (5 ролей). Задано в `model:` каждого агента: платить Opus за прогон чеклиста не нужно.

### Чего пак не делает

- Синхронизации между проектами нет — скопированные агенты со временем расходятся, сводить приходится руками.
- Работает только в Claude Code: формат `.claude/`, в Cursor или Copilot не переносится.
- Гранулярность — целый агент, в среднем 1 315 токенов. Точечной подгрузки отдельных правил нет.
- Stop-хук видит правки только через `Edit`, `Write` и `NotebookEdit`. Файл, записанный шеллом через `sed` или heredoc, проверку критика обходит — детали и способ закрыть в [HOOKS.md](HOOKS.md).

---

## Что внутри

```
claude_starter_pack/
├── README.md                           # Эта документация (английская)
├── README.ru.md                        # Она же по-русски
├── QUICKSTART.md / QUICKSTART.ru.md    # Инструкция для новичков
├── HOOKS.md                            # Что такое хуки и как написать свой
├── AGENTS.md                           # Агенты, скиллы, команды
├── PITFALLS.md                         # Двадцать граблей, на которых наступали
├── CLAUDE.md                           # Шаблон контекста проекта
├── HANDOFF.md                          # Шаблон «где остановились»
├── MEMORY.md                           # Шаблон правил агента (→ ~/.claude/)
└── .claude/
    ├── settings.local.json             # Permissions + Hooks
    ├── settings.local.json.example     # Пример для копирования
    ├── settings.md                     # Правила поведения агента
    ├── hooks/
    │   ├── on-every-message.sh         # Напоминание правил при каждом сообщении
    │   ├── check-critic.sh             # Блокировка git commit без ревью
    │   ├── bash-output-guard.sh        # Ограничение объёма выдачи Bash
    │   ├── context-budget-guard.sh     # Предупреждение о росте контекста
    │   └── generate-wiki.sh            # Напоминание обновить документацию
    ├── agents/
    │   ├── README.md                   # Документация системы агентов
    │   ├── 00-coordinator.md           # Координатор задач (планирование)
    │   ├── 01-backend-expert.md        # PHP/Laravel backend
    │   ├── 02-frontend-expert.md       # Vue.js/React frontend
    │   ├── 03-db-expert.md             # MySQL/PostgreSQL
    │   ├── 04-devops-expert.md         # Docker, деплой, CI/CD
    │   ├── 05-test-expert.md           # PHPUnit, Jest
    │   ├── 06-architecture-validator.md # Проверка паттернов
    │   ├── 07-code-critic.md           # Adversarial review
    │   ├── 08-api-architect.md         # REST API дизайн
    │   ├── 09-integrations-expert.md   # Внешние сервисы, webhooks
    │   ├── 10-kafka-expert.md          # Apache Kafka
    │   ├── 11-s3-expert.md             # S3/Object Storage
    │   └── TEMPLATE-domain-expert.md   # Шаблон предметного эксперта
    └── commands/
        ├── orchestrate.md              # /orchestrate — планирование
        ├── develop.md                  # /develop — backend
        ├── frontend.md                 # /frontend — frontend
        ├── api-design.md               # /api-design — REST API дизайн
        ├── integrate.md                # /integrate — внешние сервисы
        ├── kafka.md                    # /kafka — Kafka
        ├── storage.md                  # /storage — S3/файлы
        ├── review.md                   # /review — code review
        ├── test.md                     # /test — тесты
        └── validate.md                 # /validate — архитектура
```

---

## Быстрый старт

### 1. Скопировать в проект

```bash
# Клонировать стартер-пак
git clone https://github.com/mvvershinin/claude_starter_pack.git

# Скопировать в свой проект
cp -r claude_starter_pack/.claude /path/to/your/project/
cp claude_starter_pack/CLAUDE.md /path/to/your/project/

# Скопировать и настроить permissions + hooks
cp /path/to/your/project/.claude/settings.local.json.example /path/to/your/project/.claude/settings.local.json

# Настроить память агента
PROJECT_PATH="/path/to/your/project"
MEMORY_PATH=$(echo $PROJECT_PATH | sed 's|/|-|g')
mkdir -p ~/.claude/projects/$MEMORY_PATH/memory/
cp claude_starter_pack/MEMORY.md ~/.claude/projects/$MEMORY_PATH/memory/
```

### 2. Настроить CLAUDE.md

Открой `CLAUDE.md` в корне проекта и заполни шаблон. Это **самый важный файл** — Claude читает его при каждом запуске.

Минимум:
- Описание проекта
- Стек технологий
- Структура проекта
- Архитектурные правила

Чем подробнее — тем точнее работает Claude.

### 3. Создать предметного эксперта

Скопируй `.claude/agents/TEMPLATE-domain-expert.md`, переименуй под свой домен и заполни:

```bash
cp .claude/agents/TEMPLATE-domain-expert.md .claude/agents/02-ecommerce-expert.md
```

**Зачем:** Предметный эксперт — агент который знает бизнес-логику проекта. Без него Claude пишет "технически правильный" код, но может не учесть бизнес-правила (гонки при бронировании, ограничения по ролям, специфику домена).

**Как заполнить:**
1. Опиши ключевые сущности (Заказ, Товар, Клиент...)
2. Опиши бизнес-правила ("заказ нельзя отменить после отправки")
3. Опиши критические потоки ("оплата → резерв товара → подтверждение")
4. Укажи что НЕ должно ломаться

### 4. Хуки (enforcement правил)

В стартер-паке пять хуков — они заставляют Claude следовать правилам:

**on-every-message.sh** (UserPromptSubmit) — при каждом сообщении напоминает:
- Запустить code-critic после кода
- Следовать архитектурному паттерну
- Не оптимизировать, только факты

**check-critic.sh** (PreToolUse: Bash, только на `git commit`) — перед коммитом:
- Проверяет: если код менялся, был ли запущен code-critic?
- Если нет — блокирует коммит с напоминанием
- Намеренно НЕ срабатывает после каждой правки: этот цикл стоил недели без запускаемой
  версии, разбор в [`PITFALLS.md`](PITFALLS.md) §10

**bash-output-guard.sh** (PreToolUse: Bash) — перед запуском команды в шелле:
- Блокирует чтение крупного файла целиком без ограничителя
- Выдача Bash — 58 % всего, что инструменты кладут в контекст, и каждый следующий
  запрос сессии перечитывает её заново

**context-budget-guard.sh** (Stop) — когда контекст сессии перерос 300k токенов:
- Печатает одну строку владельцу счёта, ничего не блокирует
- Приём, который предлагает: допиши HANDOFF.md → `/clear` → новая сессия продолжает

**generate-wiki.sh** (PostToolUse: Edit|Write) — при изменении файлов:
- Отслеживает изменения в архитектурных файлах (CLAUDE.md, docker-compose, миграции, модели)
- Напоминает обновить документацию в .docs/

Хуки уже настроены в `settings.local.json`. Если мешают — можно отключить:
```json
"disableAllHooks": true
```

**Зачем:** Claude в длинных сессиях "забывает" правила. Хуки — это guard rails, не опция. Без них Claude через 10 сообщений начнёт пропускать review и говорить "Готово!".

### 5. Настроить permissions

Скопируй пример и настрой под себя:
```bash
cp .claude/settings.local.json.example .claude/settings.local.json
```

В `.claude/settings.local.json` — какие команды Claude может выполнять без спроса:

```json
{
  "permissions": {
    "allow": [
      "Bash(npm install *)",
      "Bash(composer *)",
      "Bash(php artisan *)",
      "Bash(docker compose exec*)",
      "Bash(git add *)",
      "Bash(git commit *)",
      "WebSearch",
      "Skill(update-config)",
      "mcp__sequential-thinking__sequentialthinking"
    ]
  }
}
```

Добавь домены для WebFetch если нужно:
```json
"WebFetch(domain:github.com)",
"WebFetch(domain:localhost)",
"WebFetch(domain:your-api.com)"
```

---

## Агенты

| # | Агент | Модель | Назначение |
|---|-------|--------|------------|
| 0 | **coordinator** | Opus | Планирование, декомпозиция, делегирование |
| 1 | **backend-expert** | Opus | PHP/Laravel: Controllers, Services, Repositories |
| 2 | **frontend-expert** | Opus | Vue.js/React, Tailwind CSS, Pinia |
| 3 | **db-expert** | Sonnet | Схема БД, миграции, оптимизация запросов |
| 4 | **devops-expert** | Sonnet | Docker, деплой, серверы, CI/CD |
| 5 | **test-expert** | Sonnet | PHPUnit, Jest, покрытие |
| 6 | **architecture-validator** | Sonnet | Соблюдение архитектурных паттернов |
| 7 | **code-critic** | Sonnet | Adversarial review: баги, безопасность, performance |
| 8 | **api-architect** | Opus | REST API дизайн, endpoints, контракты |
| 9 | **integrations-expert** | Opus | Внешние сервисы, API, webhooks, mock/real |
| 10 | **kafka-expert** | Opus | Apache Kafka: producers, consumers, schema registry |
| 11 | **s3-expert** | Opus | S3/Object Storage: upload, signed URLs |
| — | **domain-expert** | По задаче | Предметная область (создаётся из шаблона) |

### Выбор модели
- **Opus** — для генерации кода, координации, сложных решений (дороже, точнее)
- **Sonnet** — для анализа, валидации, тестирования (дешевле, быстрее)

---

## Slash-команды

| Команда | Что делает | Когда использовать |
|---------|------------|-------------------|
| `/orchestrate` | Планирует задачу, выбирает агентов, строит план | Сложная фича (> 3 файлов) |
| `/develop` | Пишет backend код по паттерну проекта | Простая задача, баг |
| `/frontend` | Пишет frontend код | UI компоненты, страницы |
| `/api-design` | Проектирует REST API endpoints и контракты | Новые API, рефакторинг endpoints |
| `/integrate` | Интеграция с внешним сервисом (Interface+Mock+Real) | CRM, платежи, доставка, уведомления |
| `/kafka` | Kafka producers/consumers | Очереди сообщений, event-driven |
| `/storage` | Файловое хранилище (S3/MinIO) | Upload, download, signed URLs |
| `/review` | Adversarial code review | После любого изменения |
| `/validate` | Проверяет архитектуру по чеклисту | После написания кода |
| `/test` | Пишет тесты | После фичи или фикса |

---

## Workflow

### Новая фича (сложная)
```
/orchestrate → план → одобрение → агенты → /validate → /review → commit
```

### Простой баг
```
/develop → fix → /review → commit
```

### Проверка качества
```
/validate + /review
```

### Полный цикл
```
/orchestrate → backend + frontend → /test → /validate → /review → commit
```

---

## Архитектура (Laravel)

### Обязательный паттерн
```
HTTP Request → Controller → FormRequest → DTO → Service → Repository → Model → DB
```

### Правила

**ЗАПРЕЩЕНО:**
- Business logic в Controllers (Controller = тонкий, только HTTP)
- Прямые DB queries в Services (только через Repository)
- Mass assignment (`$fillable` / `$guarded`) — вручную присваивать поля
- try-catch в Controllers (обработка ошибок глобально)
- Laravel Facades в Services/Repositories (только DI через конструктор)
- Business logic в Jobs (Job = тонкая обёртка над Service)
- Хардкод enum-значений (использовать PHP Enums)
- Inline class paths (`new \App\...`) — только `use` в начале файла

**ОБЯЗАТЕЛЬНО:**
- DTO создаётся в `FormRequest->toDTO()`
- Repository для ЛЮБОГО доступа к БД
- Service для ЛЮБОЙ бизнес-логики
- DI через конструктор (не Facades)
- Interface для каждого Service и Repository
- Resource с nested Resources (не циклы в контроллере)
- `declare(strict_types=1)` в DTO
- Explicit field assignment в FormRequest (`$validated = $this->validated()`)

---

## Actor-Critic Pattern

Встроенный паттерн обязательного review:

```
Actor (backend-expert / frontend-expert) пишет код
    ↓
Critic (code-critic) ревьюит по чеклисту:
  - Безопасность (OWASP Top 10)
  - Баги (null checks, type coercion, race conditions)
  - Производительность (N+1, memory leaks)
  - Соответствие архитектуре
  - Frontend ↔ Backend контракт
    ↓
BLOCK / REQUEST_CHANGES → Actor исправляет
    ↓
APPROVE → Код готов
```

**Code Critic выдаёт оценку 0-100:**
- < 50: BLOCK — серьёзные проблемы
- 50-70: REQUEST_CHANGES — нужны правки
- \> 70: APPROVE — код прошёл

**Критик запускается автоматически после КАЖДОЙ задачи.** Не "если попросят" — всегда. Если критик нашёл проблемы — агент исправляет и отдаёт на повторную проверку. Цикл повторяется до APPROVE. Пользователь получает только готовый, проверенный результат.

---

## Критические правила

### 1. Нет оптимизму
Никаких "Готово!", "Отлично работает!". Только факты и проблемы. Claude склонен приукрашивать — это правило это предотвращает.

### 2. Критик перед отчётом
Перед тем как сказать "сделано", Claude проверяет:
- Реально ли работает? (не просто "файл создан")
- Какие проблемы остались?
- Что может сломаться?

### 3. Git синхронизация
Все изменения через git: commit → push. На сервере — только `git pull`. Никакого прямого редактирования файлов на проде.

### 4. Без многострочных команд
Для сложных команд — создавать bash-скрипт. Копирование многострочных команд ломает переносы строк.

### 5. При ошибке — искать, не угадывать
Первая ошибка = поиск решения (WebSearch, документация). Не повторять команду 5 раз "а вдруг сработает".

### 6. NEVER docker compose down -v
Удаляет все volumes = потеря базы данных. Если нужно пересоздать контейнер — `docker compose down` (без `-v`) + `docker compose up -d`.

### 7. Без упоминаний AI
В коде и коммитах запрещено: `Generated by Claude`, `Co-Authored-By: Claude`, любые AI-подписи. Код должен выглядеть написанным человеком.

---

## MOCK-режим (для проектов с внешними сервисами)

Если проект интегрирован с внешними API (оплата, CRM, доставка, нотификации):

В CLAUDE.md добавить секцию:
```markdown
## MOCK Mode

ПЕРЕД ЛЮБОЙ ЗАДАЧЕЙ проверить config:
- MOCK_EXTERNAL_SERVICES = true
- MOCK_PAYMENTS = true
- MOCK_DELIVERY = true

Если MOCK = false → ОСТАНОВИТЬ РАБОТУ, спросить пользователя.
```

Это предотвращает случайные запросы к реальным API при разработке.

---

## Docker шаблоны

### Типовые контейнеры (Laravel)
```
workspace   — CLI: composer, npm, artisan
php-fpm     — PHP для HTTP запросов
nginx       — Reverse proxy
mysql/pgsql — База данных
redis       — Кэш, очереди, сессии
```

### Rootless Docker (если без root)
Добавить в CLAUDE.md:
```markdown
## Docker (Rootless)
- HOST_UID и HOST_GID прокидываются в контейнеры
- Volumes: bind-mount (./data/mysql) а не named volumes
- APT: нужен `APT::Sandbox::User "root"` в Dockerfile
```

### Команды
```bash
# Выполнить в контейнере
docker compose exec workspace bash -c "php artisan migrate"

# Логи
docker compose logs -f php-fpm

# Пересобрать
docker compose build --no-cache workspace
```

---

## Предметный эксперт: зачем и как

### Проблема
Claude знает PHP, Laravel, Vue — но не знает **твой бизнес**. Без предметного эксперта он может:
- Создать бронирование без проверки на двойное бронирование
- Не учесть что заказ нельзя отменить после оплаты
- Пропустить валидацию специфичную для домена

### Решение
Создай агента-эксперта который описывает:
1. **Сущности** — что есть в системе, как связано
2. **Бизнес-правила** — что можно, что нельзя
3. **Критические потоки** — что не должно ломаться
4. **Race conditions** — где возможны гонки и как защищаться
5. **Терминология** — чтобы Claude говорил на языке домена

### Пример
Для системы бронирования:
```markdown
## Критический поток: бронирование
1. Проверка доступности слота → lockForUpdate()
2. Создание записи → статус: pending
3. Подтверждение → статус: confirmed
4. RACE CONDITION: два пользователя одновременно → pessimistic locking обязательно

## Бизнес-правила
- Слот можно отменить до 24ч
- Бронирование автоматически отменяется через 15 мин без подтверждения
- Waitlist: если слот полный → добавить в очередь, уведомить при освобождении
```

Шаблон: `.claude/agents/TEMPLATE-domain-expert.md`

---

## Как проект растёт

### Неделя 1: Минимум
- CLAUDE.md (описание + стек + структура)
- settings.local.json (permissions)
- Используешь `/develop` и `/review`

### Неделя 2-3: Правила
- Добавляешь правила в CLAUDE.md по мере того как Claude косячит
- Создаёшь предметного эксперта
- Начинаешь `/orchestrate` для сложных фич

### Месяц+: Зрелая система
- CLAUDE.md = полное описание архитектуры и бизнес-логики
- 1-2 предметных эксперта
- settings.md с правилами поведения
- MEMORY.md с накопленным опытом
- Проект "знает себя" и Claude работает предсказуемо

---

## Адаптация под другой стек

### Python/Django
- Замени Laravel-паттерн на: `View → Serializer → Service → Repository → Model`
- Агенты: переименуй backend-expert, замени правила
- Тесты: pytest вместо PHPUnit

### Node.js/Express
- Паттерн: `Router → Middleware → Controller → Service → Repository → Model`
- Агенты: аналогично

### Любой стек
Что остаётся неизменным:
- Координатор + Actor-Critic = работают везде
- Architecture Validator = адаптируй чеклист
- Code Critic = универсален
- Предметный эксперт = про домен, не про стек
- Правила поведения (settings.md) = универсальны

---

## Лицензия

MIT. Бери, копируй, адаптируй.
