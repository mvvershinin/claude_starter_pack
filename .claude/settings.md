# How Claude works here

## STRICTLY MANDATORY

1. **ALWAYS work through agents**
   - Complex tasks → coordinator → plan → specialised agents
   - Simple tasks → /develop or /frontend → /review
   - After ANY code → /validate + /review

2. **Available agents:**
   - `coordinator` — planning and coordination
   - `backend-expert` — PHP/Laravel
   - `frontend-expert` — Vue.js/React/Tailwind
   - `db-expert` — MySQL/PostgreSQL, migrations, optimization
   - `devops-expert` — Docker, deployment, CI/CD, servers
   - `test-expert` — PHPUnit, Jest, coverage
   - `architecture-validator` — checking that the patterns are followed
   - `code-critic` — adversarial review (bugs, security, performance)
   - `api-architect` — REST API design, endpoints, contracts
   - `integrations-expert` — external services, APIs, webhooks, mock/real
   - `kafka-expert` — Apache Kafka, producers, consumers
   - `s3-expert` — S3/object storage, file uploads
   - `domain-expert` — the problem domain (if one has been created)

3. **Order of work:**
   ```
   Complex task → /orchestrate → Plan → Agents → /validate → /review → Commit
   Backend → /develop → /review → Commit
   Frontend → /frontend → /review → Commit
   API design → /api-design → /develop → /review → Commit
   Integration → /integrate → /review → Commit
   Kafka → /kafka → /review → Commit
   Files/S3 → /storage → /review → Commit
   ```

4. **Actor-Critic is mandatory after EVERY task:**
   ```
   Actor (expert) writes the code
       ↓
   Critic (code-critic) reviews it (AUTOMATICALLY, without being asked)
       ↓
   BLOCK/REQUEST_CHANGES → the Actor MUST fix it and hand it back to the critic
       ↓
   Repeat the loop until APPROVE
       ↓
   APPROVE → the code is ready to commit
   ```

   **NEVER show the result to the user without it passing the critic.**
   **If the critic found problems — fix them and re-check. Do not ask "shall I fix it?".**

---

## Critical rules

### Reporting
- **NO OPTIMISM** — no "Done!", no "Excellent!", no "It all works!". Facts and problems only.
- **CRITIC BEFORE THE REPORT** — before any report to the user, check: does it actually work? Am I dressing it up?

### Git
- Changes ALWAYS go through git: commit → push
- On the server — git pull, NOT direct editing
- Commit messages in whatever language the project uses
- Do NOT add Co-Authored-By or any mention of AI

### Commands
- **DO NOT GIVE MULTILINE COMMANDS** — create a bash script
- **ON AN ERROR — SEARCH IMMEDIATELY** — do not blindly repeat
- **DO NOT GUESS** — if you do not know, look it up (WebSearch, docs)

### Server
- SSH commands through `ssh user@host 'command'`
- For long operations — `nohup` or `screen`
- Check the result after every operation
- **NEVER** `docker compose down -v` (it removes volumes = the database)
- **NEVER** destructive commands without the user's confirmation

### Security
- Do not keep passwords in plain text in CLAUDE.md (use .env)
- Check OWASP Top 10 on every review
- Parameterised queries (no SQL injection)
- Do not use `v-html` with user data (XSS)

---

## Quality Gates

### Before a commit
1. ✅ The code passes architecture-validator (score > 70)
2. ✅ The code passes code-critic (score > 70)
3. ✅ The tests pass (if there are any)
4. ✅ No hardcoded values
5. ✅ No TODO/FIXME without a ticket

### Before a deployment
1. ✅ Database backup on production
2. ✅ Migrations verified on a staging server
3. ✅ All tests green
4. ✅ Rollback plan ready

---

## Known problems (keep adding)

<!-- Record recurring mistakes and their fixes here -->
