# Daftar: phase-wise plan

From kick-off on 25 Nov 2026 to submission on 2 Jan 2027 (deadline 4 Jan), then running the judge
environment until the Grand Finale on 6 May 2027.

- Spec and Agent Card: [Daftar.md](../Daftar.md)
- Repo, CI and database detail: [PLAN.md](PLAN.md)
- Live task list: [project tracker](https://claude.ai/artifact/RjZ5n3uEY8tnAyqYao5DuY). Its **Phase**
  column uses the same names as this file, and every ID below (D-…, E-…) is a row there.

## At a glance

| # | Phase | Dates | Sprint | Exit gate |
|---|---|---|---|---|
| 1 | Requirements | 25 Nov – 1 Dec | S0 | 30 survey responses · 40 test cases written |
| 2 | Design & foundations | 25 Nov – 2 Dec | S0 | CI green on first PR · schema applied · prompts drafted |
| 3 | Build: core slice | 2 – 8 Dec | S1 | Judge web link live (8 Dec) |
| 4 | Build: widen | 9 – 14 Dec | S2 | Photo → approved calendar event on staging, with every "when unsure" path |
| 5 | Test & pilot | 15 – 21 Dec | S3 | Results table with real numbers · 10 pilot users done |
| 6 | Mobile & pitch | 22 – 28 Dec | S4 | Android build · 12 slides drafted |
| 7 | Release | 29 Dec – 2 Jan | S5 | `v1.0` frozen 30 Dec · submitted 2 Jan |
| 8 | Operate | Jan – May 2027 | — | Judge link live until 6 May 2027 |

Phases 1 and 2 run side by side in the first week: research in the mornings, setup work in the
afternoons. From phase 3 on, each phase is one weekly sprint: plan on Monday, then demo and a
full test run on Friday.

```mermaid
gantt
    dateFormat YYYY-MM-DD
    axisFormat %d %b
    section Plan
    1 Requirements           :p1, 2026-11-25, 2026-12-02
    2 Design & foundations   :p2, 2026-11-25, 2026-12-03
    section Build
    3 Core slice             :p3, 2026-12-02, 2026-12-09
    Judge link live          :milestone, 2026-12-08, 0d
    4 Widen                  :p4, 2026-12-09, 2026-12-15
    section Prove
    5 Test & pilot           :p5, 2026-12-15, 2026-12-22
    6 Mobile & pitch         :p6, 2026-12-22, 2026-12-29
    section Ship
    7 Release                :p7, 2026-12-29, 2027-01-03
    Freeze v1.0              :milestone, 2026-12-30, 0d
    Submit                   :milestone, 2027-01-02, 0d
```

---

## Phase 1 · Requirements (25 Nov – 1 Dec)

**Goal:** replace every **[To validate]** guess in the spec with evidence, and write the tests
before the code.

| ID | Deliverable |
|---|---|
| D-021 | Survey, 30 responses: which documents, missed deadlines, fines paid, time at typing centres |
| D-022 | 5 interviews: residents, a sponsor with family, one PRO / HR person |
| D-023 | Labelled sample documents for Emirates ID, visa, tenancy and insurance, in Arabic and English. Synthetic, watermarked SAMPLE |
| D-020 | 40 golden cases in `eval/cases/`, each with the expected fields and plan order. Include unclear photos, unknown types, conflicts and injected text |
| D-024 | Each dependency rule checked against ICP, GDRFA and DLD/Ejari, with the exact source URL |

**Exit gate:** 30 responses in; 40 cases committed; each rule either verified with a source or
labelled [Simulated].

**Risk:** too few survey responses. Post in two community groups on day 1 and send reminders on day 3.

## Phase 2 · Design & foundations (25 Nov – 2 Dec)

**Goal:** the slice in phase 3 can start on 2 Dec without any setup work left.

| ID | Deliverable | State |
|---|---|---|
| D-001, D-008 | GitHub repo, branch protection, secret scanning | To do |
| D-002, D-003, D-007 | Monorepo, pre-commit, PR template | Written locally |
| D-004, D-005, D-006 | CI: lint + test, migrations + RLS tests, eval job | Written |
| D-010, D-015 | Supabase local + staging, private document bucket | To do |
| D-011, D-012, D-014 | Schema, row-level security, audit log | Written, not yet run on a database |
| D-013 | Rules seed (filled in from D-024) | Placeholders |
| D-025 | Reader and Planner prompts with JSON output schemas | To do |
| D-026 | Short decision records: container host, web hosting, open-model API | To do |

**Exit gate:** CI green on the first PR; migrations applied to staging; hosts chosen.

**Risk:** time lost comparing hosting options. Limit D-026 to one hour per decision; any choice
can be changed after submission.

## Phase 3 · Build: core slice (2 – 8 Dec)

**Goal:** one thin path through every layer: a photo goes in, a plan comes out, the user approves
it, and a calendar event is created.

| Area | IDs |
|---|---|
| Backend | D-030 FastAPI auth + consent check · D-037 Langfuse tracing with redaction and AED cost |
| Agents | D-031 model gateway · D-032 Reader · D-033 LangGraph with approval interrupts · D-034 80% confidence gate · D-035 Planner · D-036 Doer |
| App | D-040 shell and upload · D-041 plan screen (approve / edit / reject) · D-042 confirm-date screen |
| Infra | D-045 backend on staging · D-046 Flutter Web hosted |
| **Milestone** | **D-049 judge web link live with test login and sample documents (8 Dec)** |

**Exit gate:** a judge can log in on the web link, upload a sample Emirates ID and visa, approve
the plan, and download the calendar event.

**Risk:** vision-model extraction is slow or inaccurate. Ship the slice with the English Emirates ID
first and add the other three types in phase 4.

## Phase 4 · Build: widen (9 – 14 Dec)

**Goal:** all four document types, the daily Watcher, and every "when unsure or it fails" path
from the Agent Card.

| Area | IDs |
|---|---|
| Watcher | D-050 daily check within 60 days · D-051 push notifications |
| When unsure | D-052 unknown type → Other · D-053 conflicting documents · D-054 out-of-scope decline |
| Safety | D-055 prompt-injection defence for text inside documents |
| Arabic | D-056 Falcon-H1-Arabic + PaddleOCR fallback · D-058 Arabic UI and RTL |
| Data | D-016 one-tap delete (DB function already written) |
| Enhancement | E-002 draft email to landlord, insurer or HR |
| CI | D-057 staging smoke test with one sample document |
| **Milestone** | **D-059 photo → approved calendar event on staging, all paths tested (14 Dec)** |

**Exit gate:** Definition of Done met for every item above; Agent Card checklist items 1–6 marked
**[Built]**.

## Phase 5 · Test & pilot (15 – 21 Dec)

**Goal:** real numbers for the deck.

| ID | Deliverable |
|---|---|
| D-060 | 40 golden cases run at temperature 0; field accuracy and plan-order accuracy recorded; `eval/baseline.json` raised to match |
| D-061 | Safety suite: out-of-scope requests, unclear inputs, injection hidden in documents |
| D-064 | Seconds and AED per task from Langfuse (feeds Slide 6 and the pricing) |
| D-062 | 10-user pilot: task completion, time taken, what confused them |
| D-063 | One fix-and-retest round |

**Exit gate:** results table filled with measured numbers; no open P0 bugs.

**Risk:** pilot users drop out. Recruit 14 so that 10 finish.

## Phase 6 · Mobile & pitch (22 – 28 Dec)

**Goal:** show it on a phone, and tell the story.

| ID | Deliverable |
|---|---|
| D-070 | Android APK built in CI |
| D-071, D-072 | Encrypted local store; on-device reading on Android (falls back to the server, with consent) |
| E-001 | Family profiles (the schema already supports them) |
| D-073 | iOS via Codemagic → TestFlight (P2: if there is no Mac, judges use the web link) |
| D-074 | 12-slide deck drafted from phase 5 numbers |

**Exit gate:** APK installs on a clean phone; deck drafted.

**Risk:** the on-device model is too slow. Keep the server path; present on-device as an
Android-only feature.

## Phase 7 · Release (29 Dec – 2 Jan)

**Goal:** a frozen, working submission, checked as a stranger would see it.

| ID | Deliverable |
|---|---|
| D-080 | Tag `v1.0` on 30 Dec; pin model versions in the judge environment. Critical fixes only after this |
| D-081, D-082 | Demo video and pitch video, both unlisted |
| D-083 | Judges' test note; every link opened in a private window |
| D-084 | Agent Card [Built] / [Planned] labels updated; every [To validate] replaced |
| **D-090** | **Submit on 2 Jan, two days before the deadline** |

**Exit gate:** submission confirmation received.

## Phase 8 · Operate (Jan – May 2027)

**Goal:** the judge link keeps working through semi-finals (end of January, pitches in March) and
the Grand Finale (6 May).

| ID | Deliverable |
|---|---|
| E-010 | Judge link live until 6 May; weekly error and cost review in Langfuse |
| E-009 | Validate Family and Employer pricing |
| E-006 | Employer plan: HR/PRO view of staff documents |
| E-007 | Rules admin screen and alerts when an official source changes |

Changes to the judge environment go to staging first and reach judges only as critical fixes.

## Backlog (no date yet)

E-005 more document types (passport, Mulkiya, driving licence, trade licence) · E-003 forwarded-email
intake · E-004 voice via Whisper · E-008 search over documents (pgvector).

To add an enhancement: add a row to the tracker with Type **Enhancement**, the next E- number, and
Phase **Backlog**. Move it into a phase at the Monday sprint planning.
