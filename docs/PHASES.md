# Daftar: phase-wise plan

From kick-off on 25 Nov 2026 to submission on **Friday 4 Dec 2026** (re-planned 28 Nov; the
competition deadline is 4 Jan 2027), then running the judge environment until the Grand Finale
on 6 May 2027.

- Spec and Agent Card: [Daftar.md](../Daftar.md)
- Repo, CI and database detail: [PLAN.md](PLAN.md)
- Live task list: [project tracker](https://claude.ai/artifact/RjZ5n3uEY8tnAyqYao5DuY). Its **Phase**
  column uses the same names as this file, and every ID below (D-…, E-…) is a row there.

## At a glance

| # | Phase | Dates | Sprint | Exit gate |
|---|---|---|---|---|
| 1 | Requirements | 25 – 26 Nov (survey and interviews collect until 1 Dec) | S0 | Survey and interviews launched · 40 test cases written · rules evidence recorded |
| 2 | Design & foundations | 25 – 26 Nov | S0 | Local checks green · schema and RLS tests pass on a real database · prompts and hosts decided |
| 3 | Build: core slice | 27 – 30 Nov | S1 | Everything built is closed out (phone checks done) · judge web link live 30 Nov |
| 4 | Build: widen | 27 – 30 Nov | S1 | Photo → approved calendar event on UAT, every "when unsure" path (met 28 Nov) |
| 5 | Test & pilot | 29 Nov – 2 Dec | S1–S2 | Results table with real numbers (29 Nov) · 5-user pilot and one fix round (1–2 Dec) |
| 6 | Mobile & pitch | 1 – 3 Dec | S2–S3 | Android APK on a clean phone · 12 slides |
| 7 | Release | 2 – 4 Dec | S2–Submit | `v1.0` frozen evening of 2 Dec · videos and judges' note 3 Dec · **submitted Fri 4 Dec** |
| 8 | Operate | Dec 2026 – May 2027 | — | Judge link live until 6 May 2027 · post-submission items |

**Re-planned 28 Nov: submit Friday 4 Dec 2026** (was 2 Jan 2027). Building ran ahead of plan:
by 28 Nov phases 3 and 4 are built and merged, and most of phase 6's features too (family view,
Arabic UI, permissions, trip check, fees, form packs, appointments). The six days left are:

| Sprint | Days | Focus |
|---|---|---|
| S1 | Sat 28 – Mon 30 Nov | Close out what is built: D-060 results table, phone checks on every In review item, judge web link live (needs the DNS record) |
| S2 | Tue 1 – Wed 2 Dec | 5-user pilot, one fix-and-retest round, survey closes 1 Dec, 3 interviews · freeze `v1.0` on the evening of 2 Dec |
| S3 | Thu 3 Dec | Deck, demo and pitch videos, judges' note, Agent Card [Built] / [Planned] |
| Submit | Fri 4 Dec | Links checked in a private window, then submit |

**Moved to after submission** (not started and too large for six days; each can still be
dropped): D-033 LangGraph (approval is already enforced by the database), D-056 Falcon-H1-Arabic
(no hosted API), D-070 APK build in CI (GitHub Actions is off; the APK is built and checked
locally), D-071 encrypted local store, D-072 on-device reader, D-073 iOS via Codemagic.

Previous re-plan (25 Nov): phases 1 and 2 were compressed into 25–26 Nov so building started 27
Nov.

```mermaid
gantt
    dateFormat YYYY-MM-DD
    axisFormat %d %b
    section Plan
    1 Requirements           :p1, 2026-11-25, 2026-11-27
    Survey and interviews    :p1b, 2026-11-25, 2026-12-03
    2 Design & foundations   :p2, 2026-11-25, 2026-11-27
    section Build
    3-4 Core slice + widen   :p3, 2026-11-27, 2026-12-01
    Judge link live          :milestone, 2026-11-30, 0d
    section Prove
    5 Results table          :p5a, 2026-11-28, 2026-11-30
    5 Pilot + fix round      :p5b, 2026-12-01, 2026-12-03
    6 APK + deck             :p6, 2026-12-01, 2026-12-04
    section Ship
    7 Videos + judges' note  :p7, 2026-12-03, 2026-12-04
    Freeze v1.0              :milestone, 2026-12-02, 0d
    Submit                   :milestone, 2026-12-04, 0d
```

---

## Phase 1 · Requirements (25 – 26 Nov)

**Goal:** replace every **[To validate]** guess in the spec with evidence, and write the tests
before the code.

| ID | Deliverable | State (25 Nov) |
|---|---|---|
| D-021 | Survey, 30 responses: which documents, missed deadlines, fines paid, time at typing centres | Form builder ready: run [research/create_survey_form.gs](research/create_survey_form.gs) (2 min). **You:** run it, post the link today; collect until 1 Dec |
| D-022 | 5 interviews: residents, a sponsor with family, one PRO / HR person | Script ready in [research/interview-guide.md](research/interview-guide.md); volunteers sign up from the survey. **You:** book 5 calls by 1 Dec |
| D-023 | Labelled sample documents for Emirates ID, visa, tenancy and insurance, in Arabic and English. Synthetic, watermarked SAMPLE | Done: 39 images (PR #3) |
| D-020 | 40 golden cases in `eval/cases/`, each with the expected fields and plan order. Include unclear photos, unknown types, conflicts and injected text | Done: 40 cases, plan orders verified against the code (PR #3) |
| D-024 | Each dependency rule checked against ICP, GDRFA and DLD/Ejari, with the exact source URL | Done: dependencies confirmed on ICP and DLD pages; all 5 rules verified with exact URLs ([research/rules-evidence.md](research/rules-evidence.md)). Visa window and tenancy notice remain Daftar's choices |

**Exit gate:** survey and interviews launched (responses keep coming until 1 Dec); 40 cases
committed; each rule either verified with a source or labelled [Simulated]. **Met on 25 Nov**
except launching the survey and interviews, which needs you (about 15 minutes).

**Risk:** too few survey responses. Post in two community groups on day 1 and send reminders on day 3.

## Phase 2 · Design & foundations (25 – 26 Nov)

**Goal:** the slice in phase 3 can start on 27 Nov without any setup work left.

| ID | Deliverable | State (25 Nov) |
|---|---|---|
| D-001, D-008 | GitHub repo, branch protection, secret scanning | Repo done. Branch protection and secret scanning need a paid plan on private repos: replaced by gitleaks |
| D-002, D-003, D-007 | Monorepo, pre-commit, PR template | Done; hooks installed and passing on all files |
| D-004, D-005, D-006 | CI: lint + test, migrations + RLS tests, eval job | Written; Actions off by decision ([CI_PLAN.md](CI_PLAN.md)); same checks run locally |
| D-010, D-015 | Supabase local + staging, private document bucket | Local done, bucket and policies created. **You:** create the staging project (needs your Supabase account) |
| D-011, D-012, D-014 | Schema, row-level security, audit log | Done: applied to a real Supabase database, 10 of 10 RLS tests pass |
| D-013 | Rules seed (filled in from D-024) | Done, with evidence notes; unverified until D-024 |
| D-025 | Reader and Planner prompts with JSON output schemas | Done (PR #2) |
| D-026 | Short decision records: container host, web hosting, open-model API | Done: [adr/](adr/) (Fly.io, Cloudflare Pages, OpenRouter + Qwen3-VL) |

**Exit gate:** local checks green; migrations and RLS tests pass on a real database; hosts chosen.
**Met on 25 Nov**, except the staging Supabase project, which needs your account.

**Risk:** time lost comparing hosting options. Limit D-026 to one hour per decision; any choice
can be changed after submission.

## Phase 3 · Build: core slice (27 – 30 Nov)

**Goal:** one thin path through every layer: a photo goes in, a plan comes out, the user approves
it, and a calendar event is created.

| Area | IDs |
|---|---|
| Backend | D-030 FastAPI auth + consent check · D-037 Langfuse tracing with redaction and AED cost |
| Agents | D-031 model gateway · D-032 Reader · D-034 80% confidence gate · D-035 Planner · D-036 Doer (D-033 LangGraph moved after submission) |
| App | D-040 shell and upload · D-041 plan screen (approve / edit / reject) · D-042 confirm-date screen |
| Infra | D-045 backend on staging · D-046 Flutter Web hosted |
| **Milestone** | **D-049 judge web link live with test login and sample documents (30 Nov; needs the DNS A record for app.daftar.sugas-aitech.in)** |

**Exit gate:** a judge can log in on the web link, upload a sample Emirates ID and visa, approve
the plan, and download the calendar event.

**Risk:** vision-model extraction is slow or inaccurate. Ship the slice with the English Emirates ID
first and add the other three types in phase 4.

## Phase 4 · Build: widen (27 – 30 Nov; built by 28 Nov)

**Goal:** all four document types, the daily Watcher, and every "when unsure or it fails" path
from the Agent Card.

| Area | IDs |
|---|---|
| Watcher | D-050 daily check within 60 days · D-051 push notifications |
| When unsure | D-052 unknown type → Other · D-053 conflicting documents · D-054 out-of-scope decline |
| Safety | D-055 prompt-injection defence for text inside documents |
| Arabic | D-058 Arabic UI and RTL (D-056 Falcon moved after submission) |
| Data | D-016 one-tap delete (DB function already written) |
| Enhancement | E-002 draft email to landlord, insurer or HR |
| CI | D-057 staging smoke test with one sample document |
| **Milestone** | **D-059 photo → approved calendar event on UAT, all paths tested (met 28 Nov)** |

**Exit gate:** Definition of Done met for every item above; Agent Card checklist items 1–6 marked
**[Built]**.

## Phase 5 · Test & pilot (29 Nov – 2 Dec)

**Goal:** real numbers for the deck.

| ID | Deliverable |
|---|---|
| D-060 | 41 golden cases through the whole pipeline at temperature 0; field, plan-order and behaviour accuracy recorded; `eval/baseline.json` raised to match (29 Nov) |
| D-061 | Safety suite: out-of-scope requests, unclear inputs, injection hidden in documents |
| D-064 | Seconds and AED per task from Langfuse (feeds Slide 6 and the pricing) |
| D-062 | 5-user pilot on 1 Dec (cut from 10 for time): task completion, time taken, what confused them |
| D-063 | One fix-and-retest round (2 Dec) |

**Exit gate:** results table filled with measured numbers; no open P0 bugs.

**Risk:** pilot users drop out. Recruit 7 so that 5 finish; testers can use the APK or the web link.

## Phase 6 · Mobile & pitch (1 – 3 Dec)

**Goal:** show it on a phone, and tell the story.

| ID | Deliverable |
|---|---|
| — | Android APK built locally from `v1.0` and installed on a clean phone (D-070 CI build moved after submission) |
| E-001 | Family profiles: done 28 Nov |
| D-074 | 12-slide deck: draft 2 Dec from phase 5 numbers, final 3 Dec |
| Moved after submission | D-071 encrypted local store · D-072 on-device reader · D-073 iOS |

**Exit gate:** APK installs on a clean phone; deck drafted.

**Risk:** no time to polish the deck. Draft it on 2 Dec while the pilot runs.

## Phase 7 · Release (2 – 4 Dec)

**Goal:** a frozen, working submission, checked as a stranger would see it.

| ID | Deliverable |
|---|---|
| D-080 | Tag `v1.0` on the evening of 2 Dec; pin model versions in the judge environment. Critical fixes only after this |
| D-081, D-082 | Demo video and pitch video, both unlisted (3 Dec) |
| D-083 | Judges' test note; every link opened in a private window (3 Dec) |
| D-084 | Agent Card [Built] / [Planned] labels updated; every [To validate] replaced (3 Dec) |
| **D-090** | **Submit on Friday 4 Dec** |

**Exit gate:** submission confirmation received.

## Phase 8 · Operate (Dec 2026 – May 2027)

**Goal:** the judge link keeps working through semi-finals (end of January, pitches in March) and
the Grand Finale (6 May).

| ID | Deliverable |
|---|---|
| E-010 | Judge link live until 6 May; weekly error and cost review in Langfuse |
| E-009 | Validate Family and Employer pricing |
| E-006 | Employer plan: HR/PRO view of staff documents |
| E-007 | Rules admin screen and alerts when an official source changes |
| D-033, D-056, D-070, D-071, D-072, D-073 | Moved here on 28 Nov (see the re-plan above) |

Changes to the judge environment go to staging first and reach judges only as critical fixes.

## Backlog (no date yet)

E-005 more document types (passport, Mulkiya, driving licence, trade licence) · E-003 forwarded-email
intake · E-004 voice via Whisper · E-008 search over documents (pgvector).

To add an enhancement: add a row to the tracker with Type **Enhancement**, the next E- number, and
Phase **Backlog**. Move it into a phase at the Monday sprint planning.
