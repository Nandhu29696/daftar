# Daftar — Personal AI Agent for UAE Life Admin

**Category:** Best Personal AI Agent · Create AI Agents Championship 2026
**Submission deadline:** 4 January 2027 (target: submit **Friday 4 December 2026**, re-planned 28 Nov)
**Status labels:** **[Built]** works today · **[Planned]** on the roadmap · **[To validate]** replace with your own survey, interview or test result before submitting

> Daftar reads a UAE resident's documents, works out what must be renewed and in what order, and acts on it once the user approves.

---

## 1. Problem and solution

| | |
|---|---|
| **Problem** | Residents miss renewal deadlines for visas, Emirates ID, tenancy contracts, car registration, insurance and licences. Each issuer reminds only about its own document, and many renewals depend on another document being valid first. |
| **Who** | Every adult resident, several times a year. Sponsors also manage family members' documents. |
| **Cost** | Late fines, blocked renewals, airport problems, time spent at typing centres. [To validate: X of 30 survey respondents] |
| **Solution** | Photograph a document → Daftar extracts the dates (Arabic + English) → builds an ordered renewal plan → user approves → reminders, checklist and draft messages are created. |
| **Why an agent** | An app needs every date typed in. A chatbot waits to be asked. Daftar reads, decides the order, checks daily and acts ahead of time. |

---

## 2. Agent Card

### Defined task
Turn a resident's documents into a dated, correctly ordered renewal plan. Once the user approves, set reminders, build a document checklist and draft the messages needed.

### Triggers
- The user photographs, uploads or forwards a document.
- The daily check finds a deadline within 60 days.

### Workflow
1. Receive the document (photo, PDF or forwarded email).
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

### Shape — four agents (LangGraph)
| Agent | Role |
|---|---|
| Reader | Extracts fields and confidence from each document |
| Planner | Applies dependency rules, builds the ordered plan |
| Watcher | Runs the daily check and wakes the Planner |
| Doer | Carries out only actions the user approved |

### Human approval points
- Confirming any date read below 80% confidence
- Adding any calendar event
- Sending or sharing any drafted message
- Adding a family member's documents
- Sending a document to the server model (privacy consent)

### When unsure or it fails
- Unclear photo → asks for a retake, says which part is unreadable
- Unknown document type → saves as "Other", asks for the expiry date, never guesses
- Conflicting documents → flags both and asks
- Out of scope (legal advice, payments, government submission) → declines, points to the official channel
- Model or server error → retries once, then tells the user and keeps the last confirmed plan

### Limitations
- Never submits, pays or signs anything
- Fixed set of document types at launch
- Glare and poor photos reduce accuracy
- Rules table maintained by hand; may lag official changes
- Not legal or immigration advice
- No official government API yet; anything shown as one is labelled **[Simulated]**

---

## 3. Architecture

```mermaid
flowchart LR
    subgraph Phone["On the phone"]
        P1[Camera or PDF] --> P2[On-device Reader<br/>llama.cpp + small Qwen3]
        P2 --> P3[Encrypted store<br/>SQLCipher]
        P4[Approve screen<br/>approve, edit, reject]
        P5[Device calendar]
    end
    subgraph Server["On the server"]
        S1[FastAPI core<br/>login, consent check] --> S2[Planner + Watcher<br/>rules table, daily check]
        S2 --> GW[Model gateway<br/>open models only]
        S2 --> DB[(Supabase<br/>deadlines, actions)]
        S1 --> LF[Langfuse<br/>traces, cost]
        S3[Doer agent<br/>checklist, drafts]
    end
    P2 -- consent --> S1
    S2 -- plan --> P4
    P4 -- approved --> S3
    S3 -- events --> P5
```

Judges' web version: same server path, labelled sample documents, no on-device step.

### Tech stack (all open source / open-weight)
| Layer | Choice |
|---|---|
| App | Flutter — Android, iOS and Web (judge link) |
| Backend | Python, FastAPI |
| Agents | LangGraph (approval = graph interrupt) |
| Planning model | Qwen3 (Apache 2.0) |
| Arabic | Falcon-H1-Arabic (TII, UAE) |
| Document reading | Qwen-VL + PaddleOCR fallback |
| Voice | Whisper large-v3 (faster-whisper / whisper.cpp) |
| On-device | llama.cpp or MLC LLM with a small Qwen3 |
| Data | Supabase (Postgres, auth, storage, pgvector) |
| Local storage | SQLite + SQLCipher (Drift) |
| Observability | Langfuse |
| Notifications | Firebase Cloud Messaging |
| Model hosting | Ollama (dev) → pay-per-use open-model API (judge env) |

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
- Read on the phone by default; leaves the phone only with consent
- Encrypted at rest and in transit; row-level security on every table
- ID numbers and names redacted from Langfuse traces
- One tap deletes all data from phone and server
- Judge environment uses labelled sample documents only

---

## 4. SDLC

**Method:** 1-week sprints · plan Monday · demo + full test run Friday · trunk-based Git · CI on every pull request.

### Phases
1. **Requirements** — Canvas, Agent Card, survey, interviews, 40 test cases written first
2. **Design** — architecture, schema, prompts, rules table
3. **Build** — one slice end to end (photo → approved calendar event), then widen
4. **Test** — unit, agent evaluation, safety, 10-user pilot
5. **Release** — freeze judge environment at `v1.0`, label sample data, write judges' test note
6. **Operate** — keep judge link live until May 2027; weekly error and cost review

### Environments
| Env | Models | Data | Users |
|---|---|---|---|
| Development | Ollama, small Qwen3 | Local Supabase, fake data | You |
| Staging | Open-model API | Cloud Supabase, sample data | You + pilot users |
| Judge | Same API, pinned versions | Labelled sample documents | Judges until May 2027 |

### CI/CD (GitHub Actions)
1. Lint: ruff, `dart analyze`
2. Tests: pytest, `flutter test`
3. Agent evaluation: 40 golden cases at temperature 0; fail if accuracy drops
4. Build: backend Docker image, Flutter Web, Android APK, iOS via macOS runner or Codemagic → TestFlight
5. Deploy: backend to a container host; web to static hosting
6. Smoke test: one sample document end to end on staging

### Testing strategy
| Level | Checks |
|---|---|
| Unit | Date maths, rule logic |
| Integration | API + database + row-level security |
| Agent evaluation | Correct fields and plan order on 40 fixed cases |
| Safety | Out-of-scope requests, unclear inputs, prompt injection hidden in a document |
| Pilot | 10 real users complete the task |
| Performance | Seconds and cost per task |

### Definition of done
- [ ] Works end to end on staging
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
- [ ] Emirates ID, visa, tenancy and insurance read into fields
- [ ] Confidence check asks when unsure
- [ ] Dependency rules for these 4 document types
- [ ] Plan screen with approve / edit / reject
- [ ] Calendar event + checklist after approval
- [ ] Daily check with push notification
- [ ] Judge web version with test login and sample documents
- [ ] On-device reading on Android
- [ ] Family profiles
- [ ] Draft email to landlord, insurer or HR

---

## 6. Business model
| Plan | Who pays | Price |
|---|---|---|
| Free | — | One person |
| Family | Main sponsor | AED X / month [To validate] |
| Employer | HR / PRO teams | AED X / employee / month [To validate] |

Cost per task = model tokens + hosting + storage + notifications. [To validate: measure in Langfuse]

---

## 7. Risks and fallbacks
| Risk | Fallback |
|---|---|
| Free model tiers rate-limit during judging | Paid open-model API + second provider in the gateway |
| On-device model too slow | Server path with consent; on-device as Android-only feature |
| Arabic or glare-heavy documents read badly | Ask below 80% confidence; PaddleOCR second reader |
| No Mac / Apple account for iOS | Judges use web link; show Android; iOS by semi-finals |
| Judge env changes after submission | Freeze `v1.0`; critical fixes only |
| Rules wrong or outdated | Source + verified flag per rule; unverified labelled simulated |

---

## 8. Links
- Judge test link and login: _add_
- Demo video (unlisted): _add_
- Pitch video (unlisted): _add_
- Test results and logs: _add_
