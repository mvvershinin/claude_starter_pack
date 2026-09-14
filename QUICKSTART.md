# Claude Code: a quick start for people entirely new to it

**English** · [Русский](QUICKSTART.ru.md)

> This guide is for people who use AI in an IDE as a "smart autocomplete" (Copilot, Windsurf, Cursor) and have never heard of agentic development. If you already know what CLAUDE.md and a multi-agent system are — go to [README.md](README.md).

---

## What Claude Code is

**Claude Code** is a CLI tool from Anthropic (the makers of Claude). It runs in the terminal, not in an IDE. It is **not an autocomplete and not a chat window** — it is an agent that:

- Reads the project's files, understands the structure and the context
- Runs commands itself (git, docker, npm, composer, etc.)
- Edits files with an understanding of the architecture
- Launches other agents (subagents) for complex tasks
- Remembers the project's rules and follows them

**An analogy:** Copilot/Windsurf is an intern who suggests the next line. Claude Code is a senior developer who reads the spec, designs the solution, writes the code, runs the tests and does the code review.

---

## What it looks like

```
$ claude
╭──────────────────────────────────╮
│ Claude Code                      │
│ /help for commands               │
╰──────────────────────────────────╯

> Add an endpoint that returns a list of orders with pagination and a status filter

Claude reads routes/api.php, looks at the existing controllers, and creates:
- Controller (thin, HTTP only)
- FormRequest (validation + DTO)
- DTO (a typed data model)
- Service (business logic)
- Repository (database queries)
- Resource (the API response shape)
- A migration (if one is needed)
- A test

All following the project's pattern, without being reminded.
```

---

## The key differences from Copilot/Windsurf/Cursor

| | Copilot/Windsurf | Claude Code |
|---|---|---|
| **Where it runs** | In the IDE | In the terminal |
| **What it sees** | The current file + neighbours | The whole project + the rules + the history |
| **What it can do** | Complete code, answer questions | Carry out tasks from beginning to end |
| **Context** | ~one file | The whole project + CLAUDE.md (the rules) |
| **Agents** | No | Yes — specialised subagents |
| **Commands** | No | Slash commands (/develop, /review, /test) |
| **Architecture** | Does not watch it | Validates against the project's rules |
| **Code review** | No | A built-in adversarial review |

---

## What agentic development is

The usual approach: you write the code, the AI suggests.

The agentic approach: you describe **what is needed**, the AI **does it**. Along the way:

1. **CLAUDE.md** — the project's "constitution". It describes the architecture, the rules, the prohibitions. Claude reads this file on every launch and follows it.

2. **Agents** — specialised roles. Instead of a single "AI assistant" — a team of experts:
   - **Coordinator** — breaks a complex task into subtasks
   - **Backend expert** — writes the server-side code
   - **Frontend expert** — writes the client-side code
   - **DB expert** — designs the database and the queries
   - **Architecture validator** — checks that the code follows the patterns
   - **Code Critic** — hunts for bugs, vulnerabilities, performance problems
   - **Domain expert** — understands the domain (accounting, medicine, logistics…)

3. **Actor-Critic** — every piece of code written goes **automatically** through a "critic" that looks for problems. If the critic found bugs, the agent fixes them itself and hands the work back for another check. The loop continues until APPROVE. You only ever receive reviewed code. This is not optional — it is part of the process.

4. **Slash commands** — a quick way to launch the agent you need:
   ```
   /orchestrate  — plan a complex task
   /develop      — write backend code
   /frontend     — write frontend code
   /review       — code review
   /validate     — check the architecture
   /test         — write tests
   ```

---

## How to get going (step by step)

### Step 1: Install Claude Code

```bash
# Node.js 18+ is required
npm install -g @anthropic-ai/claude-code

# Authorization (a Claude Pro/Max subscription or an API key is required)
claude auth
```

### Step 2: Copy the starter pack into your project

```bash
# Clone the starter pack
git clone https://github.com/mvvershinin/claude_starter_pack.git

# Copy the config into your own project
cp -r claude_starter_pack/.claude /path/to/your/project/
cp claude_starter_pack/CLAUDE.md /path/to/your/project/

# Activate the settings (permissions + hooks)
cd /path/to/your/project
cp .claude/settings.local.json.example .claude/settings.local.json
```

### Step 3: Fill in CLAUDE.md

Open `CLAUDE.md` in your project. It is a template — fill in:

1. **A description of the project** — what it does, who for
2. **Technologies** — Laravel 11, Vue 3, PostgreSQL, etc.
3. **The layout** — which folder is responsible for what
4. **Docker** — if it is used, which containers
5. **The server** — how to deploy (fill this in carefully, it is a plain text file)

**The more detailed CLAUDE.md is, the smarter Claude works.** This is not a README for people — it is an instruction for the AI.

### Step 4: Hooks (automatic enforcement)

The starter pack ships hooks — scripts that keep Claude in line automatically:

- **On every message** — reminds it about the mandatory code review
- **When the session ends** — checks that the critic was run, if code changed
- **Before a shell command** — blocks reading a large file whole with no limiter
- **When the context crosses 300k tokens** — prints one line suggesting you save state and `/clear`
- **After an edit to an architectural file** — reminds you to update the documentation

This matters: in long sessions Claude starts to "forget" the rules, skip the review, say "Done!" without checking. The hooks are the insurance.

The hooks are already configured, there is nothing to do. If they get in the way they can be switched off in `.claude/settings.local.json`:
```json
"disableAllHooks": true
```

Details, and how to write your own: [HOOKS.md](HOOKS.md).

### Step 5: Create a domain expert (optional, but strongly recommended)

If the project is in a specific field — create a file from `.claude/agents/TEMPLATE-domain-expert.md` (rename it for your domain). Describe:

- Which entities exist in the system and how they relate
- The business rules (what is allowed, what is not)
- The critical flows (what must not break)
- The terminology

Example: for an online shop that would be `02-ecommerce-expert.md`, with the rules about orders, payment, delivery and returns.

### Step 6: Launch Claude Code

```bash
cd /path/to/your/project
claude
```

Claude will read CLAUDE.md, see the agents, and work by the project's rules.

---

## Typical scenarios

### "I want to add a new feature"

```
> /orchestrate
> I need an endpoint that exports orders to Excel, filtered by date and status

The coordinator:
1. Analyses the task
2. Proposes a plan (which files, which agents)
3. Once approved — launches backend-expert, then test-expert
4. At the end — architecture-validator + code-critic
```

### "I found a bug"

```
> /develop
> When an order is placed and the product is out of stock — a 500 error instead of a proper message

The backend-expert:
1. Finds the problem spot
2. Fixes it
3. Adds error handling
4. Code-critic checks that the fix did not break anything else
```

### "Review my code"

```
> /review

The code-critic:
1. Reads the changes (git diff)
2. Goes through the checklist: security, performance, patterns
3. Gives a verdict: APPROVE / REQUEST_CHANGES / BLOCK
4. If there are problems — states specifically what to fix
```

---

## Frequently asked questions

### "Is it expensive?"

Claude Code works through a Claude Max subscription ($100/month) or through the API (paid per token). Max is unlimited and simpler to start with.

### "Can I not use it in an IDE?"

Claude Code integrates with VS Code and JetBrains (PhpStorm, WebStorm) through an extension. But its main strength is in the terminal, where it can run commands.

### "My project is on a different stack (not Laravel)"

The starter pack is built around Laravel + Vue, but the principles are universal. Rewrite the agents for your stack:
- Python/Django — replace the Laravel rules with Django rules
- Node/Express — the same way
- Any stack — the architectural pattern, actor-critic and the coordinator work anywhere

### "Will it break my code?"

Claude works within the rules from CLAUDE.md. On top of that:
- Actor-Critic — every change goes through review
- Architecture Validator — checks the patterns
- Git — everything goes through commits, it can be rolled back
- Permissions in settings.local.json — limit which commands it may run

### "How is this better than ChatGPT/Windsurf?"

ChatGPT: you copy code back and forth, you lose the context, the AI does not see the project.
Windsurf/Cursor: the AI sees the file and makes suggestions, but does not carry a task from beginning to end.
Claude Code: the AI sees the whole project, knows the rules, runs the full cycle (analysis → code → tests → review), runs commands, drives agents.

---

## Next steps

1. **Install Claude Code** and try it on a test project
2. **Fill in CLAUDE.md** — start with the minimum (description + stack + layout)
3. **Try `/develop`** — give it a simple task and watch how it works
4. **Keep adding rules** — when Claude does something wrong, add a rule to CLAUDE.md
5. **Create a domain expert** — describe the project's business logic

Over time CLAUDE.md becomes the most valuable file in the project — a full description of the architecture, the rules and the business logic, which is what makes AI development predictable and good.
