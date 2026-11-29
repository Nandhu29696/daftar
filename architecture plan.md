# Daftar — Multi-Agent Architecture Plan

> **Daftar** (دفتر, "the register") is a personal AI agent for UAE residents. It began as a family document-and-deadline assistant (read an ID → find renewal dependencies → propose a plan → act only after approval). This plan extends it into a full personal assistant made of **13 specialist agents** under one orchestrator, without losing the "nothing acts without approval" spine that the judges score.

| | |
|---|---|
| **Entry** | Create AI Agents Championship — *Best Personal AI Agent* |
| **Submission** | 2 January 2027 (judge environment frozen at `v1.0` on 30 Dec 2026) |
| **Semi-final pitch** | March 2027 · **Grand Finale** 6 May 2027 |
| **Stack** | Flutter (Android, iOS, Web) · Python FastAPI + LangGraph · Supabase · open-weight models only |
| **Companion doc** | *Architecture & SDLC Plan — Daftar and Surplus* (shared platform, SDLC, CI/CD) |

---

## 1. Design principles

1. **One orchestrator, many specialists.** The user talks to one Daftar. A supervisor routes each request to the right specialist agents and merges their answers.
2. **Approval before action.** Agents may read, summarize and draft freely. Anything that changes the outside world (send, book, buy, pay, delete, post) becomes a *proposed action* and waits for the user.
3. **Documents are the differentiator.** Every agent can ask the document core "is the passport valid for this trip?", "when is the visa renewal due?". That is what makes Daftar different from a generic assistant.
4. **Open models behind one gateway.** Agents never name a model or host; the gateway does. Swap hosts without touching agent code.
5. **Untrusted content is data, not instructions.** Emails, web pages, news and PDFs are tagged as untrusted and can never trigger a tool call directly.
6. **Ship depth, not breadth.** 13 agents are the target architecture; the judge build ships a smaller set that works end to end (see §11).

---

## 2. System overview

```mermaid
flowchart TB
    subgraph Clients
        APP[Flutter app<br/>Android · iOS · Web]
        WA[WhatsApp]
        VOICE[Voice session<br/>WebRTC]
    end

    subgraph Edge["Edge — FastAPI core"]
        AUTH[Auth + consent check]
        WS[WebSocket / streaming]
        WH[Webhooks<br/>Gmail push · WhatsApp]
    end

    subgraph Orchestration["Orchestration — LangGraph"]
        SUP[Supervisor / Router]
        POL[Policy engine<br/>autonomy levels]
        APR[Approval interrupt]
        SCH[Scheduler<br/>pg_cron triggers]
    end

    subgraph Agents["Specialist agents"]
        direction LR
        A1[News] --- A2[Email] --- A3[Travel] --- A4[Weather] --- A5[Task]
        A6[Notification] --- A7[Research] --- A8[Finance] --- A9[Shopping]
        A10[Learning] --- A11[Voice] --- A12[Memory] --- A13[Automation]
        DOC[Document core<br/>Reader · Planner · Watcher]
    end

    subgraph Platform
        TOOLS[Tool registry<br/>typed, allow-listed]
        GW[Model gateway<br/>LiteLLM]
        DB[(Supabase<br/>Postgres · pgvector · PostGIS · Storage)]
        LF[Langfuse<br/>traces · cost · evals]
    end

    APP --> AUTH
    WA --> WH
    VOICE --> WS
    AUTH --> SUP
    WS --> SUP
    WH --> SCH
    SCH --> SUP
    SUP --> Agents
    Agents --> POL --> APR --> APP
    Agents --> TOOLS
    Agents --> GW
    Agents --> DB
    Agents -.-> LF
```

### Layer responsibilities

| Layer | Responsibility | Technology |
|---|---|---|
| Clients | Chat, approval cards, voice, dashboards per agent | Flutter, shared `ui_kit` (Arabic RTL) |
| Channels | Push, email, WhatsApp in and out | FCM, SMTP provider, WhatsApp Business Cloud API |
| Edge | Login, consent, rate limits, streaming, webhooks | FastAPI, Supabase Auth (JWT) |
| Orchestration | Intent routing, multi-agent plans, approvals, schedules | LangGraph (supervisor graph + subgraphs), Postgres checkpointer |
| Agents | Domain reasoning and tool use | One LangGraph subgraph per agent |
| Tools | External APIs wrapped as typed functions | Pydantic schemas, per-agent allow-list |
| Models | Text, vision, speech | Qwen3 family, Qwen-VL, Falcon-H1-Arabic, Whisper (via gateway) |
| Data | State, memory, embeddings, files | Supabase Postgres, pgvector, PostGIS, Storage, pgmq |
| Observability | Every run traced with cost and outcome | Langfuse |

---

## 3. Orchestration model

### 3.1 Request flow

```mermaid
sequenceDiagram
    participant U as User
    participant S as Supervisor
    participant M as Memory
    participant X as Specialist(s)
    participant P as Policy engine
    participant A as Approval screen
    participant Z as Automation

    U->>S: "Plan a 4-day trip to Baku in March under 5,000 AED"
    S->>M: load profile + relevant memories
    S->>X: Travel (plan) · Weather (forecast/climate) · Finance (budget) · Document core (passport/visa check)
    X-->>S: itinerary + budget + "passport expires in 5 months — renew first"
    S->>P: proposed actions (calendar holds, reminder, draft email)
    P-->>A: actions above autonomy level need approval
    U->>A: approve 2, reject 1
    A->>Z: execute approved actions
    Z-->>U: done + audit entry
    S->>M: save new preferences (with consent)
```

### 3.2 Supervisor

- **Router:** a small, fast model classifies intent into one or more agents (multi-label). Falls back to a clarifying question below a confidence threshold.
- **Planner:** for multi-agent requests, builds a small DAG (e.g. Weather and Finance in parallel, then Travel). Implemented with LangGraph `Send` for fan-out.
- **Merger:** combines agent outputs into one answer, keeping each agent's sources.
- **Guard:** strips any tool-call request originating from untrusted content.

### 3.3 Triggers — three ways an agent starts

| Trigger | Example | Mechanism |
|---|---|---|
| **User request** | "Summarize my unread email" | Chat / voice → Supervisor |
| **Schedule** | 7:00 daily brief; Watcher deadline scan | `pg_cron` → job row → Supervisor |
| **Event** | New email arrives; severe-weather alert; price drop | Webhook / poller → `events` table → Supervisor |

### 3.4 Autonomy levels (enforced by the policy engine, not the prompt)

| Level | Meaning | Examples | Approval |
|---|---|---|---|
| **L0 Read** | Read and summarize | Read inbox, fetch news, check weather | None |
| **L1 Draft** | Create something private and reversible | Draft a reply, create a checklist, save a research report | None (shown to user) |
| **L2 Act** | Change something external, reversible | Add calendar event, send push to self, archive email, set reminder | One tap, or pre-approved rule |
| **L3 Commit** | Irreversible or affects others / money | Send email, WhatsApp to others, book, buy, pay, delete | Always explicit, per action |
| **Never** | Out of scope | Move money, enter card details, sign in on user's behalf to government portals | Blocked |

Users can promote specific L2 actions to "auto" through **standing rules** (e.g. "always archive newsletters"). L3 can never be auto.

---

## 4. The 13 agents

Each agent is a LangGraph subgraph with: a system prompt (versioned in `prompts/`), an allow-listed tool set, a Pydantic output schema, and an evaluation set in `evals/`.

### Summary

| # | Agent | Core job | Max autonomy | Key tools / data | Primary model |
|---|---|---|---|---|---|
| 1 | News | Collect, categorize, summarize personalized news | L1 | RSS feeds, news API, pgvector dedup | Qwen3 (mid) |
| 2 | Email | Monitor, organize, summarize, draft replies | L3 (send) | Gmail API / IMAP, labels | Qwen3 (mid) |
| 3 | Travel | Destinations, budgets, itineraries | L3 (book = handoff) | OpenStreetMap, place data, FX rates, Document core | Qwen3 (large) |
| 4 | Weather | Forecasts and location alerts | L2 | Open-Meteo, PostGIS | Rules + small model |
| 5 | Task | Schedules, tasks, deadlines, reminders | L2 | Device/Google calendar, `tasks` | Qwen3 (small) |
| 6 | Notification | Smart delivery via push, email, WhatsApp | L2 / L3 | FCM, SMTP, WhatsApp Cloud API | Rules + small model |
| 7 | Research | Deep research with trusted sources | L1 | SearXNG / search API, fetcher, reranker | Qwen3 (large) |
| 8 | Finance | Expenses, budgets, bills, reminders | L2 | Receipt OCR, SMS/email bill parsing, `transactions` | Qwen-VL + Qwen3 |
| 9 | Shopping | Product research, price compare, recommend | L1 (buy = handoff) | Search, store pages, price history | Qwen3 (mid) |
| 10 | Learning | Personalized learning plans, progress | L2 | `learning_plans`, Research agent, Task agent | Qwen3 (mid) |
| 11 | Voice | Real-time voice conversation | inherits | Whisper STT, open TTS, WebRTC | Whisper + small Qwen3 |
| 12 | Memory | Preferences, interests, past interactions | L1 | `memories` (pgvector), `profile` | Embedding model + small Qwen3 |
| 13 | Automation | Execute approved multi-step tasks across apps | L2 / L3 | All tool adapters, `actions`, `rules` | Deterministic executor |
| — | Document core | Read IDs, map renewal dependencies, watch deadlines | L2 | On-device reader, `documents`, `rules`, `deadlines` | llama.cpp small Qwen3, Qwen-VL |

---

### 4.1 News Agent
**Purpose:** a short, personalized daily brief instead of an endless feed.

- **Triggers:** morning schedule; user asks ("what's new in UAE tech?").
- **Pipeline:** `fetch` (RSS + news API, by user topics & region) → `dedupe` (embedding similarity > 0.9 = same story) → `categorize` (topic taxonomy) → `rank` (interest score from Memory + recency + source trust) → `summarize` (3 bullets per story, source link always kept) → `brief`.
- **Personalization:** topics and blocked sources from Memory; 👍/👎 feedback updates topic weights.
- **Safety:** article text treated as untrusted; summaries must cite the source URL; no opinion added.
- **Data:** `news_items(id, url, source, topic, embedding, published_at)`, `news_feedback`.
- **Eval:** dedup precision, summary faithfulness (LLM-judge + spot checks), click-through on brief.

### 4.2 Email Agent
**Purpose:** inbox triage and drafting, never silent sending.

- **Triggers:** Gmail push notification (Pub/Sub) or IMAP poll every 10 min; user asks.
- **Capabilities:** classify (action needed / FYI / newsletter / promo / bill / travel booking), summarize threads, extract tasks & dates → Task agent, extract bills → Finance agent, extract bookings → Travel agent, draft replies in the user's tone (style samples from Memory).
- **Autonomy:** labels/archive = L2 (can be standing rules); **send = L3 always.**
- **Safety:** email bodies are the #1 prompt-injection vector. Body text is passed in an `<untrusted>` wrapper; the Email agent's tool list contains no "send" — only Automation can send, and only from an approved action.
- **Privacy:** OAuth with minimum scopes (read + compose + modify); tokens encrypted in Supabase Vault; bodies not stored, only summaries + message IDs.
- **Data:** `email_threads(id, provider_id, category, summary, needs_action)`, `drafts`.
- **Eval:** classification accuracy on a labelled set of 200 emails; task-extraction recall; injection test cases.

### 4.3 Travel Agent
**Purpose:** plan trips that are actually possible for *this* user.

- **Triggers:** user request; Email agent detects a booking confirmation (auto-builds the trip).
- **Pipeline:** `understand` (dates, budget, party from Memory) → `document check` (passport validity ≥ 6 months, visa need for nationality — via Document core and the rules table) → `destinations` → `weather` (Weather agent: forecast or climate normals) → `budget` (Finance agent: flights/stay/food estimate in AED) → `itinerary` (day-by-day, map points) → `actions` (calendar holds, packing checklist, reminders).
- **Booking:** Daftar does not book or pay. It produces links and a checklist (L3 handoff).
- **Differentiator for the pitch:** "Your son's passport expires 2 months after the trip — the renewal plan is ready for approval."
- **Data:** `trips`, `itinerary_items(trip_id, day, place, geo, time)`.
- **Eval:** document-check correctness on fixed cases; budget within ±20% of reference; itinerary feasibility (no impossible travel times).

### 4.4 Weather Agent
**Purpose:** relevant alerts, not a weather app.

- **Triggers:** hourly poll for saved locations (home, work, child's school, upcoming trip); user asks.
- **Logic:** mostly deterministic thresholds (heat > 45 °C, dust/sand storm, heavy rain, fog for morning commute) with a small model only for the wording.
- **Location:** PostGIS points for saved places; device location only with permission and only when the app is open.
- **Hands off to:** Notification (alert), Task ("leave 20 min early"), Travel (trip forecast).
- **Data:** `places(id, user_id, label, geo)`, `weather_alerts`.
- **Eval:** alert precision (no spam), latency from forecast change to alert.

### 4.5 Task Agent
**Purpose:** one list for everything that has a date — absorbs the old *Planner* role.

- **Inputs:** chat ("remind me to pay DEWA Friday"), Email extractions, Document core deadlines, Learning sessions, Finance bills.
- **Capabilities:** create/update tasks, find free slots in the calendar, break goals into steps, priority by due date × importance, daily agenda.
- **Autonomy:** create task = L1; calendar event = L2.
- **Data:** `tasks(id, user_id, title, due_at, priority, source_agent, status, linked_object)`.
- **Eval:** date-parsing accuracy (English + Arabic + relative dates), duplicate-task rate.

### 4.6 Notification Agent
**Purpose:** the only agent allowed to interrupt the user — decides **whether, when and where**.

- **Inputs:** notification requests from every agent with an urgency (`critical`, `today`, `digest`).
- **Logic:**
  - Quiet hours and prayer-time awareness (user setting).
  - Batching: `digest` items wait for the next brief.
  - Channel choice: push first → WhatsApp if unread and `critical` → email for long content.
  - Rate cap per day; duplicate suppression.
- **WhatsApp:** Business Cloud API requires approved message templates for business-initiated messages and a verified business — start the approval early (see Risks).
- **Data:** `notifications(id, user_id, urgency, channel, status, sent_at, read_at)`, `channel_prefs`.
- **Eval:** messages per user per day, read rate, critical-alert delivery time.

### 4.7 Research Agent
**Purpose:** deep, cited reports.

- **Pipeline (iterative):** `plan questions` → `search` (SearXNG self-hosted or a search API) → `fetch & clean` → `source trust score` (gov, official, established outlets ranked higher; allow-list for UAE government domains) → `extract claims with citations` → `reflect: gaps?` → loop (max N rounds) → `report` (markdown + source list).
- **Rules:** every claim links to a source; conflicting sources are shown, not hidden; report states date of research.
- **Used by:** Travel, Shopping, Learning, and the Document core (verifying renewal rules — these stay labelled *simulated* until a human verifies them).
- **Data:** `research_reports(id, user_id, query, report_md, sources JSON)`.
- **Eval:** citation accuracy (claim supported by cited page), source quality mix, time & cost per report.

### 4.8 Finance Agent
**Purpose:** know where money goes and never miss a bill — **no money movement, ever.**

- **Inputs:** receipt photos (Qwen-VL extraction, on-device where possible), bill emails (from Email agent), bank SMS forwarded by the user (Android only, with permission), manual entries.
- **Capabilities:** categorize expenses, monthly budget per category, bill due dates → Task, recurring-charge detection, "you've spent 80% of dining budget", trip budget estimates for Travel.
- **Out of scope:** bank logins, payments, investment advice.
- **Data:** `transactions(id, user_id, amount_aed, merchant, category, date, source)`, `budgets`, `bills(id, payee, amount, due_date, recurring)`.
- **Privacy:** financial data stored encrypted; excluded from traces (redaction).
- **Eval:** receipt field accuracy, categorization accuracy, bill-date recall.

### 4.9 Shopping Agent
**Purpose:** research before you buy.

- **Pipeline:** `clarify need & budget` → `research` (Research agent: reviews, specs) → `compare` across UAE stores → `recommend one pick + alternatives` → optional `price watch` (daily check → Notification on drop).
- **Purchase:** links only (L3 handoff). No checkout automation.
- **Honesty rules:** show price check time; flag when stock/price couldn't be confirmed.
- **Data:** `product_watches(id, user_id, product, url, target_price)`, `price_history`.
- **Eval:** recommendation matches constraints; price accuracy at time of check.

### 4.10 Learning Agent
**Purpose:** personal learning plans that fit the calendar.

- **Pipeline:** `goal & level` (short quiz) → `curriculum` (Research agent finds free resources) → `schedule` (Task agent books sessions in free slots) → `practice` (generated quizzes / flashcards) → `progress tracking` → `adapt` (slow down or skip based on quiz scores).
- **Example:** "Learn conversational Arabic in 3 months, 20 min a day" → voice practice via Voice agent.
- **Data:** `learning_plans`, `learning_sessions(plan_id, scheduled_at, done, score)`.
- **Eval:** plan completion rate, quiz score trend.

### 4.11 Voice Agent
**Purpose:** talk to Daftar hands-free, in English or Arabic.

- **Pipeline:** WebRTC audio stream → VAD (voice activity detection) → streaming STT (faster-whisper) → Supervisor (same graph as chat) → streaming text → TTS (open-source, Arabic-capable candidate to be benchmarked) → audio back.
- **Latency target:** first audio < 1.5 s after the user stops speaking. Use a small model for voice turns and stream tokens to TTS sentence by sentence.
- **Barge-in:** user speech stops TTS playback.
- **Approvals by voice:** L2 by voice confirmation; **L3 requires a tap on screen** (voice is too easy to mishear).
- **Infra:** LiveKit (open source) or a direct FastAPI WebSocket for the MVP.
- **Eval:** word error rate (EN/AR sample set), end-to-end latency, task success by voice.

### 4.12 Memory Agent
**Purpose:** remember what matters, let the user see and delete it.

- **Memory types:**
  - **Profile** (structured): name, family members, home city, language, quiet hours, dietary/travel preferences.
  - **Semantic** (pgvector): facts and preferences stated by the user ("I prefer aisle seats").
  - **Episodic**: summaries of past conversations and outcomes.
- **Write path:** after each conversation, a small model proposes candidate memories → only *stated* facts kept → sensitive categories (health, finance details) need explicit consent.
- **Read path:** Supervisor retrieves top-k relevant memories + profile per request.
- **User control:** "What do you remember about me?" screen — view, edit, delete; full export; delete account wipes all.
- **Data:** `profile`, `memories(id, user_id, type, text, embedding, source, consent, created_at)`.
- **Eval:** retrieval precision@5, no un-consented sensitive writes, deletion verified.

### 4.13 Automation Agent
**Purpose:** the only agent that executes — absorbs the old *Doer* role.

- **Input:** an approved plan (list of `actions` with status `approved`).
- **Execution:** deterministic executor, not free-form LLM. Each action maps to a typed tool call. Steps run in order with retries; failure stops the chain and reports.
- **Idempotency:** each action has an idempotency key so a retry never double-sends.
- **Undo:** reversible actions (calendar, labels, tasks) store an undo record for 24 h.
- **Standing rules:** user-defined "when X then Y" (e.g. "when a DEWA bill email arrives → add task + remind 2 days before due"). Rules can only contain L0–L2 actions.
- **Connectors (target):** Google Calendar / device calendar, Gmail, WhatsApp, Google Drive (save reports), device reminders. Added one by one behind the tool registry.
- **Data:** `actions(id, plan_id, kind, payload, status, approved_by, approved_at, executed_at, undo)`, `rules(id, user_id, trigger, actions, enabled)`.
- **Eval:** zero unapproved executions (hard test), success rate, undo correctness.

### 4.14 Document core (existing Daftar agents)

Kept as the flagship and exposed to all agents as a service:

| Original agent | Role now |
|---|---|
| **Reader** | On-device ID/PDF extraction (llama.cpp + small Qwen3; Qwen-VL on server with consent) |
| **Planner** | Renewal dependency planning from the `rules` table → hands tasks to Task agent |
| **Watcher** | Daily deadline scan → Notification agent |
| **Doer** | Replaced by Automation agent |

Service API for other agents: `get_document_status(person, doc_type)`, `is_valid_on(person, doc_type, date)`, `upcoming_deadlines(days)`.

---

## 5. Agent interaction map

```mermaid
flowchart LR
    EMAIL[Email] -->|tasks, dates| TASK[Task]
    EMAIL -->|bills| FIN[Finance]
    EMAIL -->|bookings| TRAVEL[Travel]
    DOC[Document core] -->|deadlines| TASK
    DOC -->|validity check| TRAVEL
    WEATHER[Weather] -->|forecast| TRAVEL
    WEATHER -->|alerts| NOTIF[Notification]
    FIN -->|budget| TRAVEL
    FIN -->|bill due| TASK
    RESEARCH[Research] --> TRAVEL
    RESEARCH --> SHOP[Shopping]
    RESEARCH --> LEARN[Learning]
    RESEARCH --> NEWS[News]
    LEARN -->|sessions| TASK
    SHOP -->|price drop| NOTIF
    TASK -->|reminders| NOTIF
    NEWS -->|brief| NOTIF
    MEM[Memory] -.->|context| ALL((all agents))
    VOICE[Voice] -.->|I/O channel| ALL
    TASK & TRAVEL & EMAIL & FIN -->|approved actions| AUTO[Automation]
```

Agents never call each other directly. They emit **requests to the Supervisor** or **events** to the `events` table; this keeps every hop traced and policy-checked.

---

## 6. Data model additions

Shared tables from the companion doc (`users`, `agent_runs`, `audit_log`) and the Daftar document tables (`people`, `documents`, `rules`, `deadlines`, `actions`) stay. New tables:

| Table | Key fields | Owner agent |
|---|---|---|
| `profile` | user_id, language, home_place_id, quiet_hours, prefs JSON | Memory |
| `memories` | id, user_id, type, text, embedding, consent, source | Memory |
| `events` | id, user_id, type, payload, source, processed_at | Supervisor |
| `jobs` | id, user_id, agent, cron, next_run_at, enabled | Scheduler |
| `tasks` | id, user_id, title, due_at, priority, source_agent, status | Task |
| `notifications` | id, user_id, urgency, channel, status, read_at | Notification |
| `channel_prefs` | user_id, channel, enabled, address, quiet_hours | Notification |
| `places` | id, user_id, label, geo (PostGIS) | Weather / Travel |
| `news_items` · `news_feedback` | url, topic, embedding · item_id, vote | News |
| `email_threads` · `drafts` | provider_id, category, summary · thread_id, body, status | Email |
| `trips` · `itinerary_items` | dest, dates, budget · day, place, geo | Travel |
| `transactions` · `budgets` · `bills` | amount_aed, category · limit · due_date, recurring | Finance |
| `product_watches` · `price_history` | url, target_price · price, checked_at | Shopping |
| `learning_plans` · `learning_sessions` | goal, level · scheduled_at, score | Learning |
| `research_reports` | query, report_md, sources JSON | Research |
| `connections` | user_id, provider, scopes, token_ref (Vault) | Automation |
| `rules` (automation) | trigger, actions JSON, enabled | Automation |

All tables: row-level security by `user_id`; sensitive columns (finance, document fields) encrypted; `agent_run_id` foreign key on every agent-written row for traceability.

---

## 7. Model plan

| Use | Model (open-weight) | Where it runs |
|---|---|---|
| Routing, extraction, short replies, voice turns | Small Qwen3 | Gateway (API) · Ollama in dev |
| Summaries, drafts, categorization | Mid Qwen3 | Gateway |
| Research synthesis, travel planning | Large Qwen3 | Gateway |
| Arabic-heavy text | Falcon-H1-Arabic | Gateway |
| Receipts, ID images | Qwen-VL | Server (with consent) |
| On-device ID reading | Small Qwen3 via llama.cpp | Phone |
| Speech-to-text | Whisper (faster-whisper) | Server |
| Text-to-speech | Open-source TTS (benchmark Arabic candidates) | Server |
| Embeddings | Open multilingual embedding model | Server |

The gateway (LiteLLM proxy) holds model aliases (`router-small`, `writer-mid`, `planner-large`, `vision`), fallbacks to a second provider, per-user token budgets and cost logging to `agent_runs`.

---

## 8. Security, privacy and safety

| Threat | Control |
|---|---|
| Prompt injection via email, web, news, PDFs | Untrusted-content wrapper; agents that read untrusted content have no L3 tools; Supervisor guard drops tool requests sourced from untrusted text; dedicated injection eval set |
| Agent acting without consent | Policy engine enforces autonomy levels in code; Automation executes only `approved` actions; hard test in CI |
| Token / credential theft | OAuth with minimal scopes; tokens in Supabase Vault; never sent to models or the app |
| Over-collection | Email bodies not stored; ID images stay on device by default; Memory stores only stated facts |
| Sensitive data in traces | Redact names, ID numbers, amounts, emails before Langfuse |
| Notification spam | Daily cap, quiet hours, digest batching |
| Wrong advice (finance, rules) | No financial advice; renewal rules carry source + verified flag; unverified = "simulated" label |
| Regulation | Privacy policy and consent screens aligned with UAE PDPL; account deletion wipes all user rows and memories |

---

## 9. Repository changes

```
agents-monorepo/
├── apps/daftar/
│   └── lib/features/        # chat, approvals, voice, brief, tasks, finance, travel, learning, memory
├── packages/
│   ├── ui_kit/  api_client/  on_device_ai/
│   └── voice_client/        # WebRTC + barge-in
├── backend/
│   ├── core/
│   │   ├── supervisor/      # router, planner, merger, guard
│   │   ├── policy/          # autonomy levels, standing rules
│   │   ├── scheduler/       # pg_cron jobs, event consumer
│   │   ├── tools/           # typed tool registry + adapters (gmail, calendar, fcm, whatsapp, open_meteo, search…)
│   │   └── gateway/         # LiteLLM config
│   └── daftar_agents/
│       ├── document_core/   # reader, planner, watcher
│       ├── news/  email/  travel/  weather/  task/  notification/
│       ├── research/  finance/  shopping/  learning/  voice/
│       └── memory/  automation/
├── prompts/<agent>/         # versioned prompts
├── evals/daftar/<agent>/    # golden cases per agent
└── supabase/migrations/
```

---

## 10. Evaluation and proof for judges

| Agent group | Key metric shown in pitch | Target |
|---|---|---|
| Document core | Field accuracy on 40 golden docs | ≥ 90% |
| Automation | Unapproved executions | **0** (hard CI gate) |
| Email | Triage accuracy (200 labelled) | ≥ 85% |
| Task | Date-parse accuracy (EN + AR) | ≥ 95% |
| Notification | Alerts per user per day | ≤ 5 |
| Research | Claims supported by cited source | ≥ 90% |
| Voice | Time to first audio | < 1.5 s |
| Memory | Un-consented sensitive writes | **0** |
| All | Cost per task (AED) and latency | logged per run in `agent_runs` |

The judges' test note lists 5 scripted scenarios with labelled sample data, each traceable in Langfuse.

---

## 11. Delivery phases (honest scope)

Thirteen production-quality agents in ~34 days is not realistic for one or two people. Judges score working, tested depth over a long feature list, so the build is tiered. The Agent Card marks each agent **Built** or **Planned**.

| Phase | Dates | Agents | Status at submission |
|---|---|---|---|
| **P1 — Judge build** | 29 Nov → 30 Dec 2026 | Document core, **Task, Notification (push + email), Automation, Memory, Weather, Email (triage + drafts)** | Built |
| P1 stretch | if time allows | Voice (push-to-talk MVP, English) | Built or Planned |
| **P2 — Semi-final** | Jan → Mar 2027 | **Travel, Finance, Research, News**, WhatsApp channel, real-time Voice + Arabic | Planned |
| **P3 — Finale** | Mar → May 2027 | **Shopping, Learning**, standing-rule builder, more connectors | Planned |

### P1 week plan

| Week | Focus |
|---|---|
| 29 Nov – 5 Dec | Supervisor + policy engine + approval interrupt; Memory (profile + semantic); migrate Planner→Task, Doer→Automation |
| 6 – 12 Dec | Notification (FCM + email, quiet hours, digest); Weather (saved places, thresholds) |
| 13 – 19 Dec | Email agent (Gmail OAuth, triage, drafts, extraction → Task); injection test set |
| 20 – 26 Dec | Morning brief (Task + Weather + Email + Document deadlines); evals for every Built agent; pilot with 10 users |
| 27 – 30 Dec | Fix, freeze `v1.0`, judge note, demo video; 31 Dec – 2 Jan buffer and submit |

**Demo scenario for the video:** morning brief → "Emirates ID expires in 30 days, visa renewal depends on it" → approve plan → calendar events + reminders created → an email from a school is triaged into a task → heat alert shifts a reminder. One story touching six agents, all approvals visible.

---

## 12. Risks and fallbacks

| Risk | Effect | Fallback |
|---|---|---|
| Scope creep across 13 agents | Nothing works well | Tiered phases; only P1 agents in judge build |
| WhatsApp Business verification / template approval delays | No WhatsApp channel | Push + email for P1; WhatsApp in P2 |
| Gmail OAuth verification for restricted scopes | Email agent limited to test users | Use testing mode with judge test accounts, or IMAP with app password for the demo; labelled sample inbox |
| Open TTS weak in Arabic | Poor voice demo | English voice in P1; Arabic voice after benchmarking |
| Voice latency too high on open models | Clunky conversation | Small model for voice turns; push-to-talk instead of real time |
| Prompt injection through email/web | Unsafe action | No L3 tools in reading agents; Automation only runs approved actions; CI injection tests |
| Pay-per-use model costs grow with background agents | Bill spikes before May | Per-user token budget in gateway; schedules limited in judge env; small models for routine jobs |
| Travel / shopping data sources need paid APIs | Agents can't fetch real prices | Research-based estimates with clear "estimate" labels; links only |
| Rule data (renewals, visas) wrong | Wrong plan | Source + verified flag; "simulated" label; human verification before P2 |
