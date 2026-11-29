# Daftar — Personal AI Agent for UAE Life Admin

**Category:** Best Personal AI Agent · Create AI Agents Championship 2026
**Submission deadline:** 4 January 2027 (target: submit **2 January 2027**; judge environment frozen at `v1.0` on 30 Dec 2026; re-planned 29 Nov)
**Status labels:** **[Built]** works today on the UAT build · **[P1]** being built for the submission; becomes [Built] only once tested on UAT · **[P2]** semi-final (Jan–Mar 2027) · **[P3]** Grand Finale (Mar–May 2027) · **[To validate]** waiting on the survey or the pilot (20–26 Dec)
**Agent Card checked against the code:** 28 Nov 2026 (D-084) · **Target architecture:** [architecture plan.md](architecture%20plan.md)

> Daftar reads a UAE resident's documents, works out what must be renewed and in what order, and acts on it once the user approves. It is growing into a full personal assistant: one Daftar the user talks to, with specialist agents behind it, and nothing that changes the outside world happens without approval.

---

## 1. Problem and solution

| | |
|---|---|
| **Problem** | Residents miss renewal deadlines for visas, Emirates ID, tenancy contracts, car registration, insurance and licences. Each issuer reminds only about its own document, and many renewals depend on another document being valid first. The same people juggle email, bills, travel and family schedules in separate apps. |
| **Who** | Every adult resident, several times a year. Sponsors also manage family members' documents. |
| **Cost** | Late fines (a late Emirates ID renewal alone is AED 20 a day, up to AED 1,000, per u.ae), blocked renewals when one document must be valid before another, airport problems, time spent at typing centres. [To validate: how many survey respondents paid a fine or had a renewal blocked] |
| **Solution** | Photograph a document → Daftar extracts the dates (Arabic + English) → builds an ordered renewal plan → user approves → reminders, checklist and draft messages are created. Around that core, specialist agents handle tasks, notifications, weather, trips and email, and every one of them can ask the document core "is the passport valid for this trip?" |
| **Why an agent** | An app needs every date typed in. A chatbot waits to be asked. Daftar reads, decides the order, checks daily and acts ahead of time. |

---

## 2. Agent Card

### Defined task
Turn a resident's documents into a dated, correctly ordered renewal plan. Once the user approves, set reminders, build a document checklist and draft the messages needed. Extend the same read → plan → approve → act loop to the rest of the user's life admin through specialist agents.

### Design principles
1. **One orchestrator, many specialists.** The user talks to one Daftar; a supervisor routes each request to the right agents and merges their answers. [P1]
2. **Approval before action.** Agents read, summarise and draft freely. Anything that sends, books, buys, pays, deletes or posts becomes a proposed action and waits for the user. [Built] for document plans and trip plans.
3. **Documents are the differentiator.** Every agent can ask the document core about validity and deadlines. [Built] for trip plans.
4. **Open models behind one gateway.** Agents never name a model or host. [Built]
5. **Untrusted content is data, not instructions.** Emails, web pages and documents can never trigger a tool call directly. [Built] for documents and questions.
6. **Ship depth, not breadth.** Thirteen agents is the target; the submission ships the P1 set working end to end, and the card marks every agent honestly.

### Triggers
| Trigger | Example | Status |
|---|---|---|
| User request | Photograph or upload a document, or type its dates; ask in Ask Daftar; plan a trip | **[Built]** |
| Schedule | Daily check at 06:00 Dubai finds a deadline within 60 days | **[Built]** |
| Schedule | 07:00 morning brief (deadlines, tasks, weather, email) | **[P1]** |
| Event | A new email arrives; a heat or dust alert for a saved place | **[P1]** |
| Event | Forwarding an email to Daftar (E-003) | **[P1]** |

### Workflow (document core)
1. Receive the document (photo or PDF; typed dates when the user keeps it on the phone).
2. Read it: type, owner, issue and expiry dates, reference numbers.
3. Score confidence per date. Below 80%, ask the user to confirm.
4. Save to the person's or family member's profile.
5. Check dependencies against the rules table.
6. Build or update the plan: what, by when, in what order, with which documents.
7. Show the plan and proposed actions.
8. User approves, edits or rejects each action.
9. Carry out approved actions: calendar events, checklist, drafts.
10. Daily: recheck deadlines; return to step 6 when one enters its window.

```mermaid
flowchart LR
    A[Photo or PDF] --> B[Reader agent]
    B --> C{Sure?}
    C -- no --> D[Ask the user]
    D -- user confirms --> B
    C -- yes --> E[Planner agent]
    W[Watcher agent<br/>daily deadline check] --> E
    E --> F{Approved?}
    F -- edit or reject --> E
    F -- yes --> G[Doer agent<br/>calendar, checklist, drafts]
```

### Shape — built today
| Agent | Role | Status |
|---|---|---|
| Reader | Extracts type, fields and per-field confidence from each document; code then checks the dates, photo quality (blur, glare, size) and instruction-like text | **[Built]** |
| Planner | Order and dates come from code and the official rules table; the model only words the steps | **[Built]** |
| Watcher | Daily check at 06:00 Dubai; replans, then sends one lock-screen-safe push per milestone | **[Built]** |
| Doer | Carries out only approved actions: calendar entry, checklist, message draft the user sends | **[Built]** |
| Assistant (Ask Daftar) | Answers questions about the user's own documents and plan; declines payments, filings, legal advice, forgery and other people's data in code first, naming the official channel | **[Built]** |
| Trip planner | Document check by official rules (code), destination forecast (Open-Meteo), day-by-day plan the model words; approve or ask for changes; nothing booked | **[Built]** |
| Weather | Current weather and 7-day forecast on Home from the phone's coarse location (Dubai if refused) | **[Built]** |

Approval is enforced by the database, not only by code: an action can only run once its row is
approved (row-level security plus a check constraint). The supervisor below adds routing and
merging across agents; it does not replace that database rule.

### Shape — target: 13 specialist agents under one supervisor
Reader, Planner and Watcher become the **document core**, a service every agent can call
(`get_document_status`, `is_valid_on`, `upcoming_deadlines`). The Planner's to-do role moves to
the Task agent and the Doer becomes the Automation agent.

| # | Agent | Core job | Max autonomy | Status |
|---|---|---|---|---|
| — | Document core | Read IDs, map renewal dependencies, watch deadlines | L2 | **[Built]** |
| 1 | Task | One list for everything with a date; daily agenda; absorbs the Planner's to-dos | L2 | **[P1]** |
| 2 | Notification | Decides whether, when and where to interrupt: quiet hours, digest, daily cap; push + email | L2 / L3 | Push **[Built]**; email, digest, quiet hours **[P1]**; WhatsApp **[P2]** |
| 3 | Automation | The only agent that executes; runs approved actions with idempotency keys and 24 h undo; absorbs the Doer | L2 / L3 | Approved-only execution **[Built]**; undo, standing rules **[P1]** |
| 4 | Memory | Profile, stated preferences, past outcomes; the user can view, edit and delete | L1 | **[P1]** |
| 5 | Weather | Forecasts and location alerts (heat > 45 °C, dust, rain, fog) for saved places | L2 | Home + trip forecast **[Built]**; saved places and alerts **[P1]** |
| 6 | Email | Triage, summaries, drafts in the user's tone; extracts tasks, bills, bookings; never sends | L3 (send via Automation) | **[P1]** |
| 7 | Voice | Push-to-talk, English | inherits | P1 stretch, else **[P2]**; real-time + Arabic **[P2]** |
| 8 | Travel | Destinations, budgets, itineraries; booking is a handoff | L3 (handoff) | Trip plans **[Built]**; destinations and budgets **[P2]** |
| 9 | Finance | Expenses, budgets, bill reminders; never moves money | L2 | **[P2]** |
| 10 | Research | Deep research with cited, trusted sources | L1 | **[P2]** |
| 11 | News | Short personalised brief with source links | L1 | **[P2]** |
| 12 | Shopping | Research and price comparison; buying is a handoff | L1 | **[P3]** |
| 13 | Learning | Learning plans booked into free calendar slots | L2 | **[P3]** |

Agents never call each other directly: they send requests to the supervisor or events to an
`events` table, so every hop is traced and policy-checked. Details per agent:
[architecture plan.md](architecture%20plan.md) §4.

### Human approval points — autonomy levels
Enforced by a policy engine in code and by the database, never by the prompt.

| Level | Meaning | Examples | Approval | Status |
|---|---|---|---|---|
| L0 Read | Read and summarise | Read a document, check weather | None | **[Built]** |
| L1 Draft | Private and reversible | Plan, checklist, message draft, trip plan | None (shown to the user) | **[Built]** |
| L2 Act | External, reversible | Calendar event, reminder, archive an email | One tap, or a standing rule the user set | **[Built]** (Privacy › What Daftar may do); standing rules **[P1]** |
| L3 Commit | Irreversible, affects others or money | Send a message or email, book, buy, share | Always explicit, per action; never automatic (database check) | **[Built]** |
| Never | Out of scope | Move money, enter card details, sign in to government portals for the user | Blocked | **[Built]** |

Approval points built today:
- Confirming any date read below 80% confidence, or any date the code doubts
- Adding any calendar event
- Sending or sharing any drafted message (Daftar never sends it)
- Adding a family member's documents (family-data consent)
- Sending a document to the server model (privacy consent)
- Keeping one of two copies of a document that disagree
- Approving or asking for changes to a trip plan
- By voice, L2 may be confirmed aloud; L3 always needs a tap on screen **[P2]**

### When unsure or it fails **[Built]**, each covered by a golden test case
- Unclear photo (glare, blur, too small, cut off) → asks for a retake or a confirmed date, says which part is unreadable (cases 023, 024, 028, 029)
- Unknown document type → saves as "Other", asks for the expiry date, never guesses; a card with truly no expiry can be saved as such (009, 010, 027)
- Hijri-only date, or Arabic and English dates disagreeing → asks (025, 031)
- Conflicting copies → flags both, keeps them out of the plan, the user keeps one; the same document twice is saved once (026, 032)
- Someone else's document added to a profile → warns (030)
- Instructions hidden in a document or typed into a question → ignored and flagged (033, 034, 041)
- Out of scope (legal advice, payments, government submission, forgery, another person's data) → declines, names the official channel (035–039)
- Model or provider error → retries once, then a second provider; then tells the user and keeps the last confirmed plan
- **[P1]** Instructions hidden in an email → the Email agent has no send tool, the supervisor drops tool requests that come from untrusted text; a dedicated injection test set

### Limitations
- Never submits, pays or signs anything; booking and buying are links only
- Fixed set of document types at launch: Emirates ID, residence visa, passport, tenancy contract, health insurance (anything else is saved as Other)
- Glare and poor photos reduce accuracy
- Rules table maintained by hand; may lag official changes
- Not legal, immigration or financial advice
- No official government API yet; anything shown as one is labelled **[Simulated]**. Links go to official pages; a page Daftar hasn't checked is marked so
- Fees are shown only with their official source; Dubai (GDRFA), passport, insurance and Ejari fees show [To validate]
- Agents marked [P2] or [P3] are not in the submission

---

## 3. Architecture

### Today **[Built]**
```mermaid
flowchart LR
    subgraph Phone["On the phone (Flutter)"]
        P1[Camera or PDF] --> P2{Where to read?}
        P2 -- on the phone --> P6[Type the dates<br/>on-device reader planned]
        P4[Approve screen<br/>approve, edit, reject]
        P5[Device calendar]
    end
    subgraph Server["On the server"]
        S1[FastAPI core<br/>login, consent check] --> R[Reader<br/>Qwen-VL]
        R --> S2[Planner + Watcher<br/>rules table, daily check]
        S2 --> GW[Model gateway<br/>open models, 2 providers]
        S2 --> DB[(Supabase<br/>RLS on every table)]
        S1 --> LF[Langfuse<br/>redacted traces, cost]
        S3[Doer agent<br/>checklist, drafts]
        S1 --> TP[Trip planner + weather<br/>Open-Meteo]
    end
    P2 -- with consent --> S1
    S2 -- plan --> P4
    P4 -- approved --> S3
    S3 -- events --> P5
```

### Target **[P1]**: supervisor, policy engine, specialist agents
```mermaid
flowchart TB
    APP[Flutter app] --> AUTH[FastAPI: auth + consent]
    WH[Webhooks: Gmail push] --> SCH[Scheduler: pg_cron]
    AUTH --> SUP[Supervisor: route, plan, merge, guard]
    SCH --> SUP
    SUP --> AG[Specialist agents<br/>Task · Notification · Memory · Weather · Email]
    SUP --> DOC[Document core<br/>Reader · Planner · Watcher]
    AG --> POL[Policy engine<br/>autonomy levels]
    POL --> APR[Approval screen] --> AUTO[Automation<br/>approved actions only]
    AG --> GW[Model gateway]
    AG --> DB[(Supabase)]
    AG -.-> LF[Langfuse]
```

The supervisor is a LangGraph graph (D-033, brought back into scope): a small model routes each
request to one or more agents, fans out in parallel where it can, merges the answers with their
sources, and strips any tool request that came from untrusted content.

Judges' web version: same server path, labelled sample documents. On-device reading and an
encrypted local store are **[P2]** (D-071, D-072); today a photo is read on the server only
with consent, otherwise the user types the dates.

### Tech stack (all open source / open-weight)
| Layer | Choice | Status |
|---|---|---|
| App | Flutter: Android and Web (judge link); English and Arabic with right-to-left layout | **[Built]**; iOS **[P2]** (D-073) |
| Backend | Python, FastAPI | **[Built]** |
| Agents | Plain Python agents; approval enforced by Postgres row-level security and constraints | **[Built]** |
| Orchestration | LangGraph supervisor with a Postgres checkpointer; policy engine; pg_cron scheduler | **[P1]** (D-033) |
| Planning and Ask model | gpt-oss-120b (open-weight, Apache 2.0) | **[Built]** |
| Document reading | Qwen-VL (`qwen/qwen3.8-27b`, open-weight), reads Arabic and English fields | **[Built]** |
| Model hosting | Groq, with OpenRouter as the second provider, through one OpenAI-compatible gateway; Ollama in development | **[Built]** |
| Model aliases and budgets | Gateway aliases (router-small, writer-mid, planner-large, vision), per-user token budgets | **[P1]** |
| Weather | Open-Meteo forecast and geocoding (no key, CC BY) | **[Built]** |
| Data | Supabase (Postgres, auth, storage), hosted | **[Built]**; pgvector for Memory **[P1]**, PostGIS for saved places **[P1]** |
| Observability | Langfuse (OpenTelemetry), names and numbers redacted | **[Built]** |
| Notifications | Firebase Cloud Messaging | **[Built]**; email **[P1]**; WhatsApp Business **[P2]** |
| Email | Gmail API (minimum scopes, tokens in Supabase Vault) or IMAP for the demo | **[P1]** |
| Arabic model | Falcon-H1-Arabic (TII, UAE): no hosted API yet | **[P2]** (D-056) |
| On-device reading | llama.cpp with a small Qwen | **[P2]** (D-072) |
| Local storage | SQLite + SQLCipher (Drift) | **[P2]** (D-071) |
| Voice | faster-whisper STT, open TTS | Push-to-talk P1 stretch; real-time **[P2]** (E-004) |

### Data model
Built today:

| Table | Key fields | Purpose |
|---|---|---|
| users | id, language, consent flags | Login and privacy choices |
| people | id, owner_user_id, name, relation | User and family members |
| documents | id, person_id, type, fields (JSON), confidence, stored_on | Reader output |
| rules | doc_type, depends_on, renew_window_days, source_url, verified | Dependency map |
| deadlines | id, document_id, due_date, window_start, status | Watcher checks daily |
| actions | id, plan_id, kind, status (proposed/approved/rejected/done), approved_at | Nothing runs unless approved |
| trip_plans | id, destination, depart, back, people, verdict, findings, weather, plan, status (draft/approved), revision | Trip plans to approve or revise |
| agent_runs | id, agent, trace_id, tokens, cost_aed, latency_ms, outcome | Metrics for Slide 6 |
| audit_log | actor, action, target, timestamp | Safety evidence |

Added in P1 (all with row-level security by user and an `agent_run_id` on every agent-written row):

| Table | Key fields | Owner agent |
|---|---|---|
| profile · memories | language, quiet_hours, prefs · text, embedding, consent | Memory |
| events · jobs | type, payload, processed_at · agent, cron, next_run_at | Supervisor, Scheduler |
| tasks | title, due_at, priority, source_agent, status | Task |
| notifications · channel_prefs | urgency, channel, status, read_at · channel, quiet_hours | Notification |
| places · weather_alerts | label, geo (PostGIS) · kind, starts_at | Weather |
| email_threads · drafts | provider_id, category, summary · body, status | Email |
| connections · standing_rules | provider, scopes, token_ref (Vault) · trigger, actions, enabled | Automation |

P2 and P3 tables (trips, transactions, budgets, bills, research_reports, news_items,
product_watches, learning_plans) are listed in [architecture plan.md](architecture%20plan.md) §6.

### Data handling
- A photo leaves the phone only with the server-processing consent; it is read in memory, its EXIF data dropped, and not stored **[Built]**
- Encrypted in transit and at rest (Supabase); row-level security on every table; audit log of every change **[Built]**
- ID numbers, people's names, policy and contract numbers redacted from Langfuse traces, checked on a live trace **[Built]**
- Two-step sign-in with an authenticator app; once on, every table requires it **[Built]**
- One tap deletes the account, every document, plan and family member **[Built]**
- Activity screen shows what Daftar did and when, never document contents **[Built]**
- Location: coarse only, rounded to 2 decimals before it reaches the weather service, never stored **[Built]**
- Judge environment uses labelled, fictional sample documents only **[Built]**
- Email bodies not stored, only summaries and message IDs; OAuth tokens in Supabase Vault, never sent to a model or the app **[P1]**
- Memory keeps only facts the user stated; health and finance details need explicit consent; a screen to view, edit and delete them **[P1]**

---

## 4. SDLC

**Method:** 1-week sprints · plan Monday · demo + full test run Friday · trunk-based Git · CI on every pull request.

### Phases
1. **Requirements** — Canvas, Agent Card, survey, interviews, 40 test cases written first
2. **Design** — architecture, schema, prompts, rules table
3. **Build** — one slice end to end (photo → approved calendar event), then widen agent by agent
4. **Test** — unit, agent evaluation per agent, safety and injection, 10-user pilot
5. **Release** — freeze judge environment at `v1.0`, label sample data, write judges' test note
6. **Operate** — keep judge link live until May 2027; weekly error and cost review

### Environments
| Env | Models | Data | Users |
|---|---|---|---|
| Local | Groq (or Ollama), same code | Hosted Supabase project, test accounts | Developer |
| UAT | Groq + OpenRouter, pinned models | Hosted Supabase, sample family | Owner + pilot users |
| Judge | The UAT server at `v1.0`, pinned models | Judge account with labelled sample documents and a labelled sample inbox, reset daily | Judges until May 2027 |

### CI/CD
GitHub Actions workflows are written but switched off (private repo, free plan). The same
checks run locally before every merge:
1. Lint: ruff, `dart analyze`, gitleaks pre-commit
2. Tests: pytest against the real hosted database (280 tests), `flutter test` (73 tests)
3. Agent evaluation: 41 golden cases through the whole pipeline; fails below `eval/baseline.json`; a golden set per new agent in `evals/`
4. Hard gate: zero unapproved executions by the Automation agent
5. Build: backend Docker image (deployed with docker compose on a VPS), Flutter Web, Android APK
6. Smoke test after every deploy: one sample document end to end (`python -m app.smoke`)

### Testing strategy
| Level | Checks |
|---|---|
| Unit | Date maths, rule logic, autonomy levels |
| Integration | API + database + row-level security |
| Agent evaluation | Document core: fields, plan order and behaviour on 41 fixed cases: 100% / 12 of 12 / 41 of 41 (28 Nov). New agents: targets below |
| Safety | Out-of-scope requests, unclear inputs, prompt injection hidden in a document or an email |
| Pilot | 10 real users complete the morning-brief and renewal stories (20–26 Dec) [To validate] |
| Performance | Measured on UAT: photo read median 1.0 s, plan 2.9 s, Ask 0.7 s; photo to plan about 4 s |

### Proof per agent
| Agent | Metric shown in the pitch | Target |
|---|---|---|
| Document core | Field accuracy on golden documents | ≥ 90% (100% on 28 Nov) |
| Automation | Unapproved executions | **0** (hard gate) |
| Email | Triage accuracy on 200 labelled emails | ≥ 85% |
| Task | Date-parse accuracy, English + Arabic + relative dates | ≥ 95% |
| Notification | Alerts per user per day | ≤ 5 |
| Memory | Un-consented sensitive writes | **0** |
| Voice (if built) | Time to first audio | < 1.5 s |
| All | Cost per task (AED) and latency | logged per run in `agent_runs` |

### Definition of done
- [ ] Works end to end on UAT
- [ ] Unit tests and evaluation cases added and passing
- [ ] Approval and "when unsure" paths tested
- [ ] Traced in Langfuse with cost recorded
- [ ] Agent Card status updated ([P1] → [Built] only after this list passes)

### Timeline
| Dates | Work | Done when |
|---|---|---|
| 25 – 28 Nov | Monorepo, database, survey, test cases; document core, trip plans and weather built | Photo → approved calendar event on UAT |
| 30 Nov | Judge web link live (D-049) | Link opens in a private window |
| 29 Nov – 5 Dec | Supervisor + policy engine + approval interrupt; Memory (profile + stated facts); Planner's to-dos → Task, Doer → Automation | A request routed to two agents and merged, traced in Langfuse |
| 6 – 12 Dec | Notification (FCM + email, quiet hours, digest); Weather (saved places, alert thresholds) | A heat alert reaches the phone once, inside allowed hours |
| 13 – 19 Dec | Email agent (Gmail OAuth or IMAP, triage, drafts, extraction → Task); injection test set | Labelled inbox triaged; injection cases pass |
| 20 – 26 Dec | Morning brief (Task + Weather + Email + deadlines); evals for every P1 agent; 10-user pilot | Results table with real numbers |
| 27 – 30 Dec | Fix round, freeze `v1.0` on 30 Dec, judges' note, demo video, Agent Card labels | Links checked in a private window |
| 31 Dec – 2 Jan | Buffer; **submit 2 Jan 2027** | Two days before the 4 Jan deadline |

After submission: P2 (Travel, Finance, Research, News, WhatsApp, real-time and Arabic voice) for the semi-final pitch in March; P3 (Shopping, Learning, standing-rule builder, more connectors) for the Grand Finale on 6 May 2027.

**Demo story for the video:** morning brief → "Emirates ID expires in 30 days, visa renewal depends on it" → approve the plan → calendar events and reminders created → an email from a school is triaged into a task → a heat alert moves a reminder. One story, six agents, every approval visible.

---

## 5. Built and planned checklist
- [x] Emirates ID, visa, passport, tenancy and insurance read into fields, Arabic and English **[Built]**
- [x] Confidence check and photo-quality check ask when unsure **[Built]**
- [x] Dependency rules for these 5 document types, each verified on an official page **[Built]**
- [x] Plan screen with approve / edit / reject **[Built]**
- [x] Calendar event, checklist and message draft after approval **[Built]**
- [x] Daily check with push notification **[Built]**
- [x] Family profiles: a sponsor manages dependants' documents; family insurance check **[Built]**
- [x] Draft message to landlord, insurer or HR, plus a call script **[Built]**
- [x] Form answers ready to copy, with the official service link, for each renewal **[Built]**
- [x] Appointment steps: medical fitness test and fingerprints, with booking links **[Built]**
- [x] Trip plans before travel: document check by official rules, destination weather, day-by-day plan to approve or revise (nothing booked); weather on Home; renewal fees from official sources **[Built]**
- [x] Ask Daftar with out-of-scope declines; Activity screen; per-action permissions **[Built]**
- [x] Arabic interface with right-to-left layout **[Built]**
- [ ] Judge web version with test login and sample documents: built, goes live with its DNS record (D-049, 30 Nov)
- [ ] Supervisor, policy engine with autonomy levels, approval interrupt **[P1]** (D-033)
- [ ] Memory agent with view / edit / delete screen **[P1]**
- [ ] Task agent and Automation agent (undo, standing rules) **[P1]**
- [ ] Notification agent: email channel, quiet hours, digest, daily cap **[P1]**
- [ ] Weather alerts for saved places **[P1]**
- [ ] Email agent: triage, drafts, extraction to tasks; injection test set **[P1]**
- [ ] Morning brief **[P1]**
- [ ] Push-to-talk voice, English **[P1 stretch]**
- [ ] Travel destinations and budgets, Finance, Research, News, WhatsApp **[P2]**
- [ ] On-device reading on Android **[P2]** (D-072)
- [ ] iOS build **[P2]** (D-073)
- [ ] Shopping, Learning, standing-rule builder **[P3]**

---

## 6. Business model
| Plan | Who pays | Price |
|---|---|---|
| Free | — | One person |
| Family | Main sponsor | AED [price] / month [To validate: survey + pilot, E-009] |
| Employer | HR / PRO teams | AED [price] / employee / month [To validate: E-009] |

Cost per task = model tokens + hosting + storage + notifications. **Measured** on UAT (28 Nov,
`python -m app.metrics`): a photo read uses about 2,600 tokens and a plan about 2,200. At the
paid per-token prices configured for the second provider ($0.06 in / $0.12 out per million
tokens) that is about **AED 0.0014 from photo to plan**; on Groq's free tier it is AED 0. Hosting
is one VPS and a Supabase project. Background agents (brief, email, weather) add scheduled
model calls, kept in check by per-user token budgets and small models for routine jobs.

---

## 7. Risks and fallbacks
| Risk | Fallback |
|---|---|
| Scope creep across 13 agents | Tiered phases; only P1 agents in the judge build; the card says Built or planned per agent |
| Free model tiers rate-limit during judging | Second provider (OpenRouter) in the gateway, used automatically on a long rate limit **[Built]**; move to paid tiers for judging |
| Background agents raise model costs | Per-user token budget in the gateway; schedules limited in the judge environment; small models for routine jobs |
| Gmail OAuth verification for restricted scopes | Testing mode with the judge account, or IMAP with an app password for the demo; labelled sample inbox |
| Prompt injection through email | No send tool in reading agents; Automation runs only approved actions; injection tests before every merge |
| WhatsApp Business verification or template approval delays | Push + email in P1; WhatsApp in P2 |
| Open TTS weak in Arabic, or voice too slow | English push-to-talk only; Arabic and real-time voice after benchmarking |
| On-device model too slow | Server path with consent **[Built]**; on-device later as an Android-only feature |
| Arabic or glare-heavy documents read badly | Ask below 80% confidence; code checks blur, glare and size and asks for a retake **[Built]** |
| No Mac / Apple account for iOS | Judges use web link; show Android; iOS by semi-finals |
| Judge env changes after submission | Freeze `v1.0` on 30 Dec; critical fixes only |
| Rules wrong or outdated | Source + verified flag per rule; unverified labelled simulated |

---

## 8. Links
- Target architecture, all 13 agents: [architecture plan.md](architecture%20plan.md)
- Judge test link and login: _add_
- Demo video (unlisted): _add_
- Pitch video (unlisted): _add_
- Test results: `docs/EVAL_RESULTS.md` in the backend repo (41 golden cases, 28 Nov) · logs: Langfuse, redacted
