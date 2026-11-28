# 5-user pilot (D-062): how to run it

**When:** Tuesday 1 Dec 2026 · fix round Wednesday 2 Dec (D-063) · freeze that evening (D-080).
**Goal:** do real residents finish the core task unaided, how long does it take, and what confuses
them? These numbers fill the deck's results slide and the Agent Card's pilot line.

## Before Tuesday (owner, about 30 minutes)

1. **Recruit 7** so that at least 5 finish: residents with their own visa, ideally one sponsor with
   family and one HR or PRO person. Survey volunteers (D-022 sign-ups) are a good start.
2. **Make the feedback form:** run `docs/research/create_pilot_form.gs` in
   script.google.com (`createPilotForm`, about 2 minutes). The log prints the form link and the
   responses spreadsheet.
3. **Message each tester** with: the APK link (or the web link), [TESTER_SHEET.md](TESTER_SHEET.md)
   as text or PDF, and the feedback form link.
4. Check the UAT server is on the latest deploy and the smoke test passes
   (`python -m app.smoke --api https://api.daftar.sugas-aitech.in`).

## During

- Testers work alone; don't help unless they ask. A task done after a hint counts as **assisted**.
- If you watch one live (a video call is fine), note where they hesitate, in their words.

## After (Tuesday evening)

1. Copy each tester's row into the tracker's **Pilot** sheet (one row per tester; first name or
   "Tester 3" only).
2. Every bug or confusing moment becomes a tracker row: Type **Bug**, Phase **5 · Test & pilot**,
   due 2 Dec. Fix the ones that block a task; note the rest.
3. Put the totals in the deck's results slide and in `Daftar.md` (testing strategy, pilot line):
   - finished unaided: X of 5
   - median time for the six tasks
   - average ease (1–5) and "would use" (1–5)
   - what testers would pay for a Family plan (for the business model slide)

## What counts

| Measure | From |
|---|---|
| Finished unaided | Each task: done / assisted / not done |
| Time | Minutes for each task, from the tester's own notes |
| Ease | "How easy was it?" 1–5 |
| Would use | "Would you use Daftar for your real documents?" 1–5 |
| Pay | Family plan, AED per month bucket |
| Confusions | Free text: where they got stuck |

Nobody uploads a real document photo: task 3 uses a fictional SAMPLE photo, and in task 2 only
the date the tester types is saved, in their own account, which they can delete afterwards.
