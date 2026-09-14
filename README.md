# Claude Code Starter Pack v2

**English** · [Русский](README.ru.md)

> ⚠️ **Read [`PITFALLS.md`](PITFALLS.md) before you start a project** — twenty rakes
> already stepped on, with the price of each. Half the list is about how to get a
> confident wrong number.

A starter pack for agentic development with Claude Code. It ships a multi-agent system,
architectural patterns, quality gates and templates for getting going quickly.

> **New to this?** Start with [QUICKSTART.md](QUICKSTART.md) — it explains everything from zero, for people who have never heard of agentic development.
>
> **About hooks:** [HOOKS.md](HOOKS.md) — what hooks are, what they are for, how to write your own.
>
> **About agents and skills:** [AGENTS.md](AGENTS.md) — what an agent is, what a skill is, how they differ, how to create one, when to use which.

### Documentation

| Document | English | Русский |
|----------|---------|---------|
| Overview (this file) | [README.md](README.md) | [README.ru.md](README.ru.md) |
| Getting started from zero | [QUICKSTART.md](QUICKSTART.md) | [QUICKSTART.ru.md](QUICKSTART.ru.md) |
| Hooks | [HOOKS.md](HOOKS.md) | — |
| Agents and skills | [AGENTS.md](AGENTS.md) | — |
| Pitfalls | [PITFALLS.md](PITFALLS.md) | — |

Only the two entry documents are translated. Everything else — the reference docs, the
templates and the configuration under `.claude/` — is English-only: Claude loads it into
its context (`CLAUDE.md` cites `PITFALLS.md`, the hooks cite `HOOKS.md`), and a second
copy of something the model reads drifts away from the first one.

---

## What this buys you: the measurements

The figures below were taken from this repository and from three working projects. Method:
characters are counted (not bytes — for Cyrillic the difference is a factor of 1.65),
Cyrillic ≈ 2.5 characters per token, Latin and code ≈ 4. This is an order-of-magnitude
estimate, not Claude's tokenizer.

Measured on this repository on 2026-09-14, after the pack was translated into English.
Latin text tokenizes denser than Cyrillic, so the absolute numbers here are lower than
they were for the Russian sources; the ratio is what carries over.

### The constant context does not grow with the number of roles

12 roles and 10 commands are 18 815 tokens of instructions. Zero of them sit in each
request: an agent's body is read only when the agent is called.

| In each request | Tokens |
|---|---|
| Global `~/.claude/CLAUDE.md` | 128 |
| The project's `CLAUDE.md` | 2 932 |
| The agents' descriptions in the system prompt | 275 |
| The `on-every-message` hook injection | 103 |
| **Constant total** | **3 438** |
| If the same thing lived in CLAUDE.md | 21 875 |
| **Saved** | **18 437 (84%)** |

On working projects the ratio is the same: 92% with 11 roles and 11 skills, 86% with
12 roles, 89% with 13 roles. Those three were measured on Russian-language configs.

### A task's instructions do not settle into the conversation

A typical task — the coordinator plus two specialist agents plus a command — is 5 537
tokens of instructions. They are executed **in the subagent's own context window**: not a
line of them reaches the main conversation, and only the result comes back out. Where the
rules are instead pulled into the shared context as markdown files, those tokens are paid
for until the end of the session.

### The critic cannot fix what it reviews

```yaml
# .claude/agents/07-code-critic.md
tools: Read, Grep, Glob     # no Write, no Edit
```

`code-critic` and `architecture-validator` are declared read-only. That is not a request in
a prompt but the list of rights the harness hands out. The critic is physically incapable of
quietly fixing what it found and reporting success — review and editing are separated at the
level of tool access.

### Rules are enforced, not recommended

`deny` in `settings.local.json` is not a paragraph in the documentation but a prohibition at
the harness level:

```json
"deny": ["Bash(rm -rf *)", "Bash(docker compose down -v*)"]
```

Such a command is rejected before it runs, regardless of what the agent thinks about it. The
same goes for the hooks: `UserPromptSubmit` injects the rules into every message (103 tokens),
`Stop` returns `{"decision":"block"}` and will not let the session end if code changed after
the last critic run. The harness executes them, not the model — they cannot be forgotten or
skipped.

### The model matched to the role

Generation and coordination — Opus (7 roles), analysis and validation — Sonnet (5 roles). Set
in each agent's `model:` field: there is no need to pay Opus to run through a checklist.

### What the pack does not do

- There is no synchronisation between projects — copied agents drift apart over time, and
  reconciling them is manual work.
- It only works in Claude Code: the `.claude/` format does not carry over to Cursor or Copilot.
- The granularity is a whole agent, 1 315 tokens on average. There is no way to pull in an
  individual rule.
- The Stop hook only sees edits made through `Edit`, `Write` and `NotebookEdit`. A file written
  by the shell through `sed` or a heredoc goes around the critic check — the details and the way
  to close that are in [HOOKS.md](HOOKS.md).

---

## What is inside

```
claude_starter_pack/
├── README.md                           # This document (English)
├── README.ru.md                        # The same in Russian
├── QUICKSTART.md / QUICKSTART.ru.md    # Guide for newcomers
├── HOOKS.md                            # What hooks are and how to write one
├── AGENTS.md                           # Agents, skills, commands
├── PITFALLS.md                         # Twenty rakes already stepped on
├── CLAUDE.md                           # Project context template
├── HANDOFF.md                          # "Where we stopped" template
├── MEMORY.md                           # Agent rules template (→ ~/.claude/)
└── .claude/
    ├── settings.local.json             # Permissions + Hooks
    ├── settings.local.json.example     # Example to copy from
    ├── settings.md                     # Agent behaviour rules
    ├── hooks/
    │   ├── on-every-message.sh         # Injects the rules into every message
    │   ├── check-critic.sh             # Blocks git commit when the review is missing
    │   ├── bash-output-guard.sh        # Caps the size of Bash output
    │   ├── context-budget-guard.sh     # Warns when the session context grows
    │   └── generate-wiki.sh            # Reminder to update the documentation
    ├── agents/
    │   ├── README.md                   # Documentation of the agent system
    │   ├── 00-coordinator.md           # Task coordinator (planning)
    │   ├── 01-backend-expert.md        # PHP/Laravel backend
    │   ├── 02-frontend-expert.md       # Vue.js/React frontend
    │   ├── 03-db-expert.md             # MySQL/PostgreSQL
    │   ├── 04-devops-expert.md         # Docker, deployment, CI/CD
    │   ├── 05-test-expert.md           # PHPUnit, Jest
    │   ├── 06-architecture-validator.md # Pattern compliance
    │   ├── 07-code-critic.md           # Adversarial review
    │   ├── 08-api-architect.md         # REST API design
    │   ├── 09-integrations-expert.md   # External services, webhooks
    │   ├── 10-kafka-expert.md          # Apache Kafka
    │   ├── 11-s3-expert.md             # S3/Object Storage
    │   └── TEMPLATE-domain-expert.md   # Domain expert template
    └── commands/
        ├── orchestrate.md              # /orchestrate — planning
        ├── develop.md                  # /develop — backend
        ├── frontend.md                 # /frontend — frontend
        ├── api-design.md               # /api-design — REST API design
        ├── integrate.md                # /integrate — external services
        ├── kafka.md                    # /kafka — Kafka
        ├── storage.md                  # /storage — S3/files
        ├── review.md                   # /review — code review
        ├── test.md                     # /test — tests
        └── validate.md                 # /validate — architecture
```

---

## Quick start

### 1. Copy it into your project

```bash
# Clone the starter pack
git clone https://github.com/mvvershinin/claude_starter_pack.git

# Copy it into your own project
cp -r claude_starter_pack/.claude /path/to/your/project/
cp claude_starter_pack/CLAUDE.md /path/to/your/project/

# Copy and configure permissions + hooks
cp /path/to/your/project/.claude/settings.local.json.example /path/to/your/project/.claude/settings.local.json

# Set up the agent's memory
PROJECT_PATH="/path/to/your/project"
MEMORY_PATH=$(echo $PROJECT_PATH | sed 's|/|-|g')
mkdir -p ~/.claude/projects/$MEMORY_PATH/memory/
cp claude_starter_pack/MEMORY.md ~/.claude/projects/$MEMORY_PATH/memory/
```

### 2. Fill in CLAUDE.md

Open `CLAUDE.md` in the root of your project and fill the template in. This is the **most
important file** — Claude reads it on every launch.

The minimum:
- A description of the project
- The tech stack
- The project layout
- The architecture rules

The more detail, the more accurately Claude works.

### 3. Create a domain expert

Copy `.claude/agents/TEMPLATE-domain-expert.md`, rename it for your domain and fill it in:

```bash
cp .claude/agents/TEMPLATE-domain-expert.md .claude/agents/02-ecommerce-expert.md
```

**Why:** the domain expert is the agent that knows the project's business logic. Without it
Claude writes "technically correct" code that may ignore the business rules (races when
booking, role restrictions, whatever is specific to the domain).

**How to fill it in:**
1. Describe the key entities (Order, Product, Customer…)
2. Describe the business rules ("an order cannot be cancelled after it ships")
3. Describe the critical flows ("payment → stock reservation → confirmation")
4. State what must NOT break

### 4. Hooks (rule enforcement)

The starter pack ships five hooks — they are what makes Claude follow the rules:

**on-every-message.sh** (UserPromptSubmit) — on every message it reminds Claude to:
- Run code-critic after writing code
- Follow the architectural pattern
- Not to embellish, facts only

**check-critic.sh** (PreToolUse: Bash, on `git commit` only) — when a commit is about to run:
- Checks: if code changed, was code-critic run?
- If not — blocks the commit with a reminder
- It deliberately does NOT fire after every edit: that loop cost a week without a runnable
  version, see [`PITFALLS.md`](PITFALLS.md) §10

**bash-output-guard.sh** (PreToolUse: Bash) — before a shell command runs:
- Blocks reading a large file whole with no limiter
- Bash output is 58% of everything the tools put into the context, and every following
  request in the session re-reads it

**context-budget-guard.sh** (Stop) — when the session context crosses 300k tokens:
- Prints one line to the person paying the bill; it does not block
- The move it suggests: append to HANDOFF.md → `/clear` → the new session carries on

**generate-wiki.sh** (PostToolUse: Edit|Write) — when files change:
- Tracks changes to architectural files (CLAUDE.md, docker-compose, migrations, models)
- Reminds you to update the documentation in .docs/

The hooks are already wired up in `settings.local.json`. If they get in the way, they can be
switched off:
```json
"disableAllHooks": true
```

**Why:** Claude "forgets" the rules in long sessions. Hooks are guard rails, not an option.
Without them Claude starts skipping the review and saying "Done!" after ten messages.

### 5. Configure the permissions

Copy the example and adjust it:
```bash
cp .claude/settings.local.json.example .claude/settings.local.json
```

`.claude/settings.local.json` says which commands Claude may run without asking:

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

Add domains for WebFetch if you need them:
```json
"WebFetch(domain:github.com)",
"WebFetch(domain:localhost)",
"WebFetch(domain:your-api.com)"
```

---

## Agents

| # | Agent | Model | Purpose |
|---|-------|-------|---------|
| 0 | **coordinator** | Opus | Planning, decomposition, delegation |
| 1 | **backend-expert** | Opus | PHP/Laravel: Controllers, Services, Repositories |
| 2 | **frontend-expert** | Opus | Vue.js/React, Tailwind CSS, Pinia |
| 3 | **db-expert** | Sonnet | Database schema, migrations, query optimization |
| 4 | **devops-expert** | Sonnet | Docker, deployment, servers, CI/CD |
| 5 | **test-expert** | Sonnet | PHPUnit, Jest, coverage |
| 6 | **architecture-validator** | Sonnet | Compliance with the architectural patterns |
| 7 | **code-critic** | Sonnet | Adversarial review: bugs, security, performance |
| 8 | **api-architect** | Opus | REST API design, endpoints, contracts |
| 9 | **integrations-expert** | Opus | External services, APIs, webhooks, mock/real |
| 10 | **kafka-expert** | Opus | Apache Kafka: producers, consumers, schema registry |
| 11 | **s3-expert** | Opus | S3/Object Storage: upload, signed URLs |
| — | **domain-expert** | Task-dependent | The problem domain (created from the template) |

### Choosing the model
- **Opus** — for generating code, coordination, hard decisions (more expensive, more accurate)
- **Sonnet** — for analysis, validation, testing (cheaper, faster)

---

## Slash commands

| Command | What it does | When to use it |
|---------|--------------|----------------|
| `/orchestrate` | Plans the task, picks the agents, builds the plan | A complex feature (> 3 files) |
| `/develop` | Writes backend code following the project's pattern | A simple task, a bug |
| `/frontend` | Writes frontend code | UI components, pages |
| `/api-design` | Designs REST API endpoints and contracts | New APIs, refactoring endpoints |
| `/integrate` | Integration with an external service (Interface+Mock+Real) | CRM, payments, delivery, notifications |
| `/kafka` | Kafka producers/consumers | Message queues, event-driven work |
| `/storage` | File storage (S3/MinIO) | Upload, download, signed URLs |
| `/review` | Adversarial code review | After any change |
| `/validate` | Checks the architecture against a checklist | After writing code |
| `/test` | Writes tests | After a feature or a fix |

---

## Workflow

### New feature (complex)
```
/orchestrate → plan → approval → agents → /validate → /review → commit
```

### Simple bug
```
/develop → fix → /review → commit
```

### Quality check
```
/validate + /review
```

### Full cycle
```
/orchestrate → backend + frontend → /test → /validate → /review → commit
```

---

## Architecture (Laravel)

### The mandatory pattern
```
HTTP Request → Controller → FormRequest → DTO → Service → Repository → Model → DB
```

### The rules

**FORBIDDEN:**
- Business logic in Controllers (a Controller is thin, HTTP only)
- Direct DB queries in Services (only through a Repository)
- Mass assignment (`$fillable` / `$guarded`) — assign fields by hand
- try-catch in Controllers (error handling is global)
- Laravel Facades in Services/Repositories (only DI through the constructor)
- Business logic in Jobs (a Job is a thin wrapper over a Service)
- Hardcoded enum values (use PHP Enums)
- Inline class paths (`new \App\...`) — only `use` at the top of the file

**MANDATORY:**
- The DTO is built in `FormRequest->toDTO()`
- A Repository for ANY database access
- A Service for ANY business logic
- DI through the constructor (not Facades)
- An Interface for every Service and Repository
- A Resource with nested Resources (not loops in the controller)
- `declare(strict_types=1)` in DTOs
- Explicit field assignment in the FormRequest (`$validated = $this->validated()`)

---

## Actor-Critic Pattern

A built-in pattern of mandatory review:

```
Actor (backend-expert / frontend-expert) writes the code
    ↓
Critic (code-critic) reviews it against a checklist:
  - Security (OWASP Top 10)
  - Bugs (null checks, type coercion, race conditions)
  - Performance (N+1, memory leaks)
  - Compliance with the architecture
  - The Frontend ↔ Backend contract
    ↓
BLOCK / REQUEST_CHANGES → the Actor fixes it
    ↓
APPROVE → the code is ready
```

**Code Critic gives a score of 0-100:**
- < 50: BLOCK — serious problems
- 50-70: REQUEST_CHANGES — changes needed
- \> 70: APPROVE — the code passed

**The critic runs automatically after EVERY task.** Not "if asked" — always. If the critic
found problems, the agent fixes them and hands the work back for another check. The loop
repeats until APPROVE. The user only ever receives a finished, reviewed result.

---

## Critical rules

### 1. No optimism
No "Done!", no "Works great!". Facts and problems only. Claude tends to embellish — this rule
prevents it.

### 2. Critic before the report
Before saying "done", Claude checks:
- Does it actually work? (not just "the file was created")
- What problems are left?
- What could break?

### 3. Git synchronisation
All changes go through git: commit → push. On the server — `git pull` only. No direct editing
of files on production.

### 4. No multiline commands
For complex commands — create a bash script. Copying multiline commands breaks the line breaks.

### 5. On an error — search, do not guess
The first error means: go and find the answer (WebSearch, documentation). Do not repeat the
command five times hoping it will work.

### 6. NEVER docker compose down -v
It removes every volume = the database is gone. If a container needs recreating —
`docker compose down` (without `-v`) + `docker compose up -d`.

### 7. No mention of AI
Forbidden in code and in commits: `Generated by Claude`, `Co-Authored-By: Claude`, any AI
signature. The code should look like a human wrote it.

---

## MOCK mode (for projects with external services)

If the project integrates with external APIs (payments, CRM, delivery, notifications):

Add a section to CLAUDE.md:
```markdown
## MOCK Mode

BEFORE ANY TASK check the config:
- MOCK_EXTERNAL_SERVICES = true
- MOCK_PAYMENTS = true
- MOCK_DELIVERY = true

If MOCK = false → STOP WORKING, ask the user.
```

This prevents accidental requests to real APIs during development.

---

## Docker templates

### Typical containers (Laravel)
```
workspace   — CLI: composer, npm, artisan
php-fpm     — PHP for HTTP requests
nginx       — Reverse proxy
mysql/pgsql — Database
redis       — Cache, queues, sessions
```

### Rootless Docker (if you have no root)
Add to CLAUDE.md:
```markdown
## Docker (Rootless)
- HOST_UID and HOST_GID are passed into the containers
- Volumes: bind-mount (./data/mysql), not named volumes
- APT: needs `APT::Sandbox::User "root"` in the Dockerfile
```

### Commands
```bash
# Run inside the container
docker compose exec workspace bash -c "php artisan migrate"

# Logs
docker compose logs -f php-fpm

# Rebuild
docker compose build --no-cache workspace
```

---

## The domain expert: why and how

### The problem
Claude knows PHP, Laravel, Vue — but it does not know **your business**. Without a domain
expert it can:
- Create a booking without checking for a double booking
- Miss that an order cannot be cancelled after it is paid for
- Skip validation specific to the domain

### The solution
Create an expert agent that describes:
1. **Entities** — what exists in the system, how it relates
2. **Business rules** — what is allowed, what is not
3. **Critical flows** — what must not break
4. **Race conditions** — where races are possible and how to guard against them
5. **Terminology** — so that Claude speaks the language of the domain

### Example
For a booking system:
```markdown
## Critical flow: booking
1. Check the slot is available → lockForUpdate()
2. Create the record → status: pending
3. Confirmation → status: confirmed
4. RACE CONDITION: two users at once → pessimistic locking is mandatory

## Business rules
- A slot can be cancelled up to 24h before
- A booking is cancelled automatically after 15 min without confirmation
- Waitlist: if the slot is full → add to the queue, notify when it frees up
```

The template: `.claude/agents/TEMPLATE-domain-expert.md`

---

## How a project grows

### Week 1: the minimum
- CLAUDE.md (description + stack + layout)
- settings.local.json (permissions)
- You use `/develop` and `/review`

### Weeks 2-3: the rules
- You add rules to CLAUDE.md as Claude makes mistakes
- You create a domain expert
- You start using `/orchestrate` for complex features

### Month and beyond: a mature system
- CLAUDE.md = a full description of the architecture and the business logic
- 1-2 domain experts
- settings.md with the behaviour rules
- MEMORY.md with the experience you have accumulated
- The project "knows itself" and Claude works predictably

---

## Adapting it to another stack

### Python/Django
- Replace the Laravel pattern with: `View → Serializer → Service → Repository → Model`
- Agents: rename backend-expert, replace the rules
- Tests: pytest instead of PHPUnit

### Node.js/Express
- The pattern: `Router → Middleware → Controller → Service → Repository → Model`
- Agents: the same way

### Any stack
What stays the same:
- Coordinator + Actor-Critic = they work anywhere
- Architecture Validator = adapt the checklist
- Code Critic = universal
- The domain expert = about the domain, not the stack
- The behaviour rules (settings.md) = universal

---

## License

MIT. Take it, copy it, adapt it.
