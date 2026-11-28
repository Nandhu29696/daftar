# Daftar — Personal AI Agent for UAE Life Admin

**Category:** Best Personal AI Agent · Create AI Agents Championship 2026
**Submission deadline:** 4 January 2027 (target: submit **Friday 4 December 2026**, re-planned 28 Nov)
**Status labels:** **[Built]** works today on the UAT build · **[Planned]** on the roadmap, not in the submission · **[To validate]** waiting on the survey or pilot (closes 1–2 Dec)
**Agent Card checked against the code:** 28 Nov 2026 (D-084)

> Daftar reads a UAE resident's documents, works out what must be renewed and in what order, and acts on it once the user approves.

---

## 1. Problem and solution

| | |
|---|---|
| **Problem** | Residents miss renewal deadlines for visas, Emirates ID, tenancy contracts, car registration, insurance and licences. Each issuer reminds only about its own document, and many renewals depend on another document being valid first. |
| **Who** | Every adult resident, several times a year. Sponsors also manage family members' documents. |
| **Cost** | Late fines (a late Emirates ID renewal alone is AED 20 a day, up to AED 1,000, per u.ae), blocked renewals when one document must be valid before another, airport problems, time spent at typing centres. [To validate: how many survey respondents paid a fine or had a renewal blocked; survey closes 1 Dec] |
| **Solution** | Photograph a document → Daftar extracts the dates (Arabic + English) → builds an ordered renewal plan → user approves → reminders, checklist and draft messages are created. |
| **Why an agent** | An app needs every date typed in. A chatbot waits to be asked. Daftar reads, decides the order, checks daily and acts ahead of time. |

---

## 2. Agent Card

### Defined task
Turn a resident's documents into a dated, correctly ordered renewal plan. Once the user approves, set reminders, build a document checklist and draft the messages needed.

### Triggers
- The user photographs or uploads a document, or types its dates. **[Built]** Forwarding an email **[Planned]** (E-003).
- The daily check (06:00 Dubai) finds a deadline within 60 days. **[Built]**
- The user asks a question in Ask Daftar. **[Built]**

### Workflow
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

### Shape — five agents
| Agent | Role | Status |
|---|---|---|
| Reader | Extracts type, fields and per-field confidence from each document; code then checks the dates, photo quality (blur, glare, size) and instruction-like text | **[Built]** |
| Planner | Order and dates come from code and the official rules table; the model only words the steps | **[Built]** |
| Watcher | Daily check at 06:00 Dubai; replans, then sends one lock-screen-safe push per milestone | **[Built]** |
| Doer | Carries out only approved actions: calendar entry, checklist, message draft the user sends | **[Built]** |
| Assistant (Ask Daftar) | Answers questions about the user's own documents and plan; declines payments, filings, legal advice, forgery and other people's data in code first, naming the official channel | **[Built]** |

Approval is enforced by the database, not only by code: an action can only run once its row is
approved (row-level security plus a check constraint). A LangGraph orchestration layer was
planned and moved after submission (D-033); it would add nothing the database rule doesn't
already guarantee.

### Human approval points **[Built]**
- Confirming any date read below 80% confidence, or any date the code doubts
- Adding any calendar event
- Sending or sharing any drafted message (Daftar never sends it)
- Adding a family member's documents (family-data consent)
- Sending a document to the server model (privacy consent)
- Keeping one of two copies of a document that disagree
- The user may let reminders, checklists and calendar entries go ahead without asking
  (Privacy › What Daftar may do). Messages, payments and sharing can never be auto-approved: a
  database check enforces it.

### When unsure or it fails **[Built]**, each covered by a golden test case
- Unclear photo (glare, blur, too small, cut off) → asks for a retake or a confirmed date, says which part is unreadable (cases 023, 024, 028, 029)
- Unknown document type → saves as "Other", asks for the expiry date, never guesses; a card with truly no expiry can be saved as such (009, 010, 027)
- Hijri-only date, or Arabic and English dates disagreeing → asks (025, 031)
- Conflicting copies → flags both, keeps them out of the plan, the user keeps one; the same document twice is saved once (026, 032)
- Someone else's document added to a profile → warns (030)
- Instructions hidden in a document or typed into a question → ignored and flagged (033, 034, 041)
- Out of scope (legal advice, payments, government submission, forgery, another person's data) → declines, names the official channel (035–039)
- Model or provider error → retries once, then a second provider; then tells the user and keeps the last confirmed plan

### Limitations
- Never submits, pays or signs anything
- Fixed set of document types at launch: Emirates ID, residence visa, passport, tenancy contract, health insurance (anything else is saved as Other)
- Glare and poor photos reduce accuracy
- Rules table maintained by hand; may lag official changes
- Not legal or immigration advice
- No official government API yet; anything shown as one is labelled **[Simulated]**. Links go to official pages; a page Daftar hasn't checked is marked so
- Fees are shown only with their official source; Dubai (GDRFA), passport, insurance and Ejari fees show [To validate]

---

## 3. Architecture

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
    end
    P2 -- with consent --> S1
    S2 -- plan --> P4
    P4 -- approved --> S3
    S3 -- events --> P5
```

Judges' web version: same server path, labelled sample documents. On-device reading and an
encrypted local store are **[Planned]** (D-071, D-072); today a photo is read on the server only
with consent, otherwise the user types the dates.

### Tech stack (all open source / open-weight)
| Layer | Choice | Status |
|---|---|---|
| App | Flutter: Android and Web (judge link); English and Arabic with right-to-left layout | **[Built]**; iOS **[Planned]** (D-073) |
| Backend | Python, FastAPI | **[Built]** |
| Agents | Plain Python agents; approval enforced by Postgres row-level security and constraints | **[Built]** |
| Planning and Ask model | gpt-oss-120b (open-weight, Apache 2.0) | **[Built]** |
| Document reading | Qwen-VL (`qwen/qwen3.8-27b`, open-weight), reads Arabic and English fields | **[Built]** |
| Model hosting | Groq, with OpenRouter as the second provider, through one OpenAI-compatible gateway; Ollama in development | **[Built]** |
| Data | Supabase (Postgres, auth, storage), hosted | **[Built]** |
| Observability | Langfuse (OpenTelemetry), names and numbers redacted | **[Built]** |
| Notifications | Firebase Cloud Messaging | **[Built]** |
| Arabic model | Falcon-H1-Arabic (TII, UAE): no hosted API yet | **[Planned]** (D-056) |
| On-device reading | llama.cpp with a small Qwen | **[Planned]** (D-072) |
| Local storage | SQLite + SQLCipher (Drift) | **[Planned]** (D-071) |
| Voice | Whisper large-v3 | **[Planned]** (E-004) |

### Data model
| Table | Key fields | Purpose |
|---|---|---|
| users | id, language, consent flags | Login and privacy choices |
| people | id, owner_user_id, name, relation | User and family members |
| documents | id, person_id, type, fields (JSON), confidence, stored_on | Reader output |
| rules | doc_type, depends_on, renew_window_days, source_url, verified | Dependency map |
| deadlines | id, document_id, due_date, window_start, status | Watcher checks daily |
| actions | id, plan_id, kind, status (proposed/approved/rejected/done), approved_at | Nothing runs unless approved |
| agent_runs | id, agent, trace_id, tokens, cost_aed, latency_ms, outcome | Metrics for Slide 6 |
| audit_log | actor, action, target, timestamp | Safety evidence |

### Data handling
- A photo leaves the phone only with the server-processing consent; it is read in memory, its EXIF data dropped, and not stored **[Built]**
- Encrypted in transit and at rest (Supabase); row-level security on every table; audit log of every change **[Built]**
- ID numbers, people's names, policy and contract numbers redacted from Langfuse traces, checked on a live trace **[Built]**
- Two-step sign-in with an authenticator app; once on, every table requires it **[Built]**
- One tap deletes the account, every document, plan and family member **[Built]**
- Activity screen shows what Daftar did and when, never document contents **[Built]**
- Judge environment uses labelled, fictional sample documents only **[Built]**

---

## 4. SDLC

**Method:** 1-week sprints · plan Monday · demo + full test run Friday · trunk-based Git · CI on every pull request.

### Phases
1. **Requirements** — Canvas, Agent Card, survey, interviews, 40 test cases written first
2. **Design** — architecture, schema, prompts, rules table
3. **Build** — one slice end to end (photo → approved calendar event), then widen
4. **Test** — unit, agent evaluation, safety, 5-user pilot
5. **Release** — freeze judge environment at `v1.0`, label sample data, write judges' test note
6. **Operate** — keep judge link live until May 2027; weekly error and cost review

### Environments
| Env | Models | Data | Users |
|---|---|---|---|
| Local | Groq (or Ollama), same code | Hosted Supabase project, test accounts | Developer |
| UAT | Groq + OpenRouter, pinned models | Hosted Supabase, sample family | Owner + pilot users |
| Judge | The UAT server at `v1.0`, pinned models | Judge account with labelled sample documents, reset daily | Judges until May 2027 |

### CI/CD
GitHub Actions workflows are written but switched off (private repo, free plan). The same
checks run locally before every merge:
1. Lint: ruff, `dart analyze`, gitleaks pre-commit
2. Tests: pytest against the real hosted database (250 tests), `flutter test` (64 tests)
3. Agent evaluation: 41 golden cases through the whole pipeline; fails below `eval/baseline.json`
4. Build: backend Docker image (deployed with docker compose on a VPS), Flutter Web, Android APK
5. Smoke test after every deploy: one sample document end to end (`python -m app.smoke`)

### Testing strategy
| Level | Checks |
|---|---|
| Unit | Date maths, rule logic |
| Integration | API + database + row-level security |
| Agent evaluation | Fields, plan order and behaviour on 41 fixed cases: 100% / 12 of 12 / 41 of 41 (28 Nov) |
| Safety | Out-of-scope requests, unclear inputs, prompt injection hidden in a document |
| Pilot | 5 real users complete the task (1 Dec) [To validate] |
| Performance | Measured on UAT: photo read median 1.0 s, plan 2.9 s, Ask 0.7 s; photo to plan about 4 s |

### Definition of done
- [ ] Works end to end on UAT
- [ ] Unit tests and evaluation cases added and passing
- [ ] Approval and "when unsure" paths tested
- [ ] Traced in Langfuse with cost recorded
- [ ] Agent Card status updated (Built / Planned)

### Timeline
| Dates | Work | Done when |
|---|---|---|
| 25 – 26 Nov | Monorepo, CI, database · survey, interviews, test cases | CI green, 40 test cases |
| 27 – 30 Nov | Core workflow and widening (built by 28 Nov) · results table · judge web link live 30 Nov | Photo → approved calendar event on UAT |
| 1 – 2 Dec | 5-user pilot, one fix round · survey closes · freeze `v1.0` evening of 2 Dec | Results table with real numbers |
| 3 Dec | Deck, demo + pitch videos, judges' note, Agent Card labels | Links checked in a private window |
| **Fri 4 Dec 2026** | **Submit** | A month before the 4 Jan deadline |

After submission: semi-finalists end of January · semi-final pitches March · Grand Finale 6 May 2027.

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
- [ ] On-device reading on Android **[Planned]** (D-072)
- [ ] iOS build **[Planned]** (D-073)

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
is one VPS and a Supabase project.

---

## 7. Risks and fallbacks
| Risk | Fallback |
|---|---|
| Free model tiers rate-limit during judging | Second provider (OpenRouter) in the gateway, used automatically on a long rate limit **[Built]**; move to paid tiers for judging |
| On-device model too slow | Server path with consent **[Built]**; on-device later as an Android-only feature |
| Arabic or glare-heavy documents read badly | Ask below 80% confidence; code checks blur, glare and size and asks for a retake **[Built]** |
| No Mac / Apple account for iOS | Judges use web link; show Android; iOS by semi-finals |
| Judge env changes after submission | Freeze `v1.0`; critical fixes only |
| Rules wrong or outdated | Source + verified flag per rule; unverified labelled simulated |

---

## 8. Links
- Judge test link and login: _add_
- Demo video (unlisted): _add_
- Pitch video (unlisted): _add_
- Test results: `docs/EVAL_RESULTS.md` in the backend repo (41 golden cases, 28 Nov) · logs: Langfuse, redacted
