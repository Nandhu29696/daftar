# Daftar: Sprint 0 plan (repo, CI, database)

> **26 Nov 2026:** the backend (`services/api`, `supabase`, `eval`, `deploy`) moved to its own
> private repository, [daftar-api](https://github.com/Nandhu29696/daftar-api), with its history.
> This repository keeps the Flutter app and the docs. Paths below are as originally planned.

Sprint 0 runs 25 Nov – 1 Dec 2026. It is done when CI is green on the first pull request and the
survey has 30 responses. The spec is [Daftar.md](../Daftar.md). Tasks are tracked in the
[project tracker](https://claude.ai/artifact/RjZ5n3uEY8tnAyqYao5DuY), and the IDs below (D-001…) match it.

## 1. Repository

One monorepo, trunk-based: short branches off `main`, squash-merged through a PR once CI passes.

```
.
├── apps/mobile/          Flutter app: Android, iOS, Web (judge link)        D-040
├── services/api/         FastAPI + LangGraph agents (Python 3.12, uv)       D-030
│   ├── app/              main.py, config.py; later agents/, gateway/, db/
│   ├── tests/            pytest
│   └── Dockerfile
├── supabase/
│   ├── migrations/       0001 schema · 0002 row-level security              D-011, D-012
│   ├── seed.sql          dependency rules (all unverified for now)          D-013
│   └── tests/            pgTAP: RLS isolation, approval guard               D-005
├── eval/
│   ├── cases/            40 golden cases (YAML), sample documents only      D-020
│   ├── baseline.json     accuracy floor; CI fails below it
│   └── run_eval.py
├── docs/                 this plan, later ADRs and the judges' test note
└── .github/              CI, eval, staging deploy, PR template, Dependabot
```

**Set up once (D-001, D-003, D-008)**
1. `git init -b main`, create a private GitHub repo, push.
2. Branch protection on `main`: PR required, status checks `Backend · lint + test`,
   `Database · migrations + RLS tests`, `App · analyze + test`, `Backend · Docker build` required.
3. Turn on secret scanning and push protection. Dependabot config is already in `.github/`.
4. `pipx install pre-commit && pre-commit install` (ruff, gitleaks, YAML checks).
5. Add repository secrets (Settings → Secrets and variables → Actions; environments need a paid plan on private repos): `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`,
   `STAGING_DEPLOY_HOOK`, `MODEL_GATEWAY_URL`, `MODEL_API_KEY` and variables
   `SUPABASE_PROJECT_REF`, `STAGING_API_URL`.

**Local development**
```sh
cd services/api && uv sync && uv run pytest          # backend
supabase start && supabase test db                    # database (needs Docker)
ollama pull qwen3:4b                                  # dev model
```

## 2. CI/CD

| Workflow | When | What it does |
|---|---|---|
| `ci.yml` | Every PR and push to `main` | ruff lint + format check, pytest · fresh Postgres with all migrations + seed, `db lint`, pgTAP tests · Flutter format, analyze, test (skips until the app exists) · Docker build |
| `eval.yml` | Nightly 02:00 GST, manual, PRs labelled `eval` | 40 golden cases at temperature 0; fails if field or plan-order accuracy falls below `eval/baseline.json` |
| `deploy-staging.yml` | Merge to `main` | Push image to GHCR → `supabase db push` to staging → container-host deploy hook → `/health` smoke test |

Why eval is not on every PR: it calls paid models. Label a PR `eval` when it touches prompts,
the Reader, the Planner or the rules. Raise `baseline.json` each time a better result is merged,
so accuracy can only go up.

**GitHub Actions is switched off for now.** See [CI_PLAN.md](CI_PLAN.md) for when and how to turn it on, and its costs. Until then run `bash scripts/check.sh` before pushing.

Still to add, each in its own sprint: Flutter Web deploy (D-046), end-to-end smoke test with one
sample document (D-057), Android APK build (D-070), iOS via Codemagic (D-073), and a `release.yml`
that tags `v1.0` and deploys the frozen judge environment (D-080).

## 3. Database schema

Supabase Postgres. Tables follow §3 of the spec, plus `plans`, which `actions.plan_id` needs.

```mermaid
erDiagram
    users ||--o{ people : owns
    people ||--o{ documents : has
    documents ||--o{ deadlines : produces
    users ||--o{ plans : gets
    plans ||--o{ actions : proposes
    deadlines |o--o{ actions : "acted on by"
    users ||--o{ agent_runs : "measured in"
    rules }o..o{ documents : "doc_type → depends_on"
```

| Table | What it holds | Notes |
|---|---|---|
| `users` | language, consent flags, judge flag | 1:1 with `auth.users`; created by a signup trigger together with a "self" person |
| `people` | user + family members | One `self` per user. Adding anyone else needs `consent_family_data` (enforced by RLS) |
| `documents` | Reader output: `fields`, per-field `confidence`, `expiry_date` | `confirmed` needs an expiry date, so unknown types must ask. `stored_on = server` needs `consent_server_processing` (RLS) |
| `rules` | `doc_type`, `depends_on[]`, renewal window, min validity, `source_url`, `verified` | Per emirate. Read-only for clients. Unverified rules show as **[Simulated]** |
| `deadlines` | `due_date`, `window_start`, status | Partial index for the Watcher's daily scan |
| `plans` | one ordered plan per Planner run, LangGraph `thread_id` | Only one active plan per user |
| `actions` | ordered steps: calendar event, checklist, draft, reminder | Check constraints: `approved`/`done` need `approved_at`. Nothing can be marked done without approval, even by the service role |
| `agent_runs` | tokens, `cost_aed`, latency, outcome, Langfuse `trace_id` | Feeds Slide 6 and cost per task |
| `audit_log` | who did what to which row | Append-only (update/delete raise). Records changed column names, never values, so IDs and names stay out |

**Security model**
- RLS is on for every table. Clients see only their own rows; `anon` sees nothing.
- The backend uses the service role for the Watcher (all users) and for `agent_runs`.
- Clients may approve, edit or reject actions; only the backend marks them done.
- `delete_my_data()` removes everything for the signed-in user in one call; the backend then
  purges their storage objects (D-016).
- The backend sets `app.actor` (e.g. `agent:doer`) per request so the audit log names the agent.

**Tested in CI** (`supabase/tests/rls_test.sql`): user A cannot see user B's people, documents,
plans or actions; family members need consent; server storage needs consent; an action cannot be
done without approval.

## 4. Sprint 0 checklist

- [ ] D-001 GitHub repo + branch protection
- [x] D-002 Monorepo scaffold (this commit)
- [ ] D-003 pre-commit installed
- [x] D-004 CI workflow written · [ ] green on first PR
- [x] D-011 / D-012 / D-014 migrations written · [ ] applied to staging
- [ ] D-010 Supabase local + staging project
- [ ] D-013 rules verified against official sources (D-024)
- [ ] D-020 40 golden cases · D-023 sample documents
- [ ] D-021 survey (30) · D-022 interviews (5)
