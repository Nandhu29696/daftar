# Daftar: CI/CD plan for later

**Status (25 Nov 2026):** GitHub Actions is switched off on purpose. The workflow files stay in
`.github/workflows/`, disabled on GitHub, so that turning CI on later takes a few minutes.
Until then, run `bash scripts/check.sh` before every push. It runs the same checks locally.

Prices below were checked on 25 Nov 2026 from third-party summaries of GitHub's, Codemagic's
and Supabase's pricing. Confirm them on the vendors' own pricing pages before paying for anything.
AED figures use the pegged rate of 1 USD = 3.6725 AED.

## 1. What is ready and what is switched off

| Piece | File | State now |
|---|---|---|
| PR checks: ruff, pytest, migrations + RLS tests, Flutter checks, Docker build | `.github/workflows/ci.yml` | Disabled on GitHub |
| Nightly agent evaluation on the golden cases | `.github/workflows/eval.yml` | Disabled on GitHub |
| Staging deploy: image to GHCR, `supabase db push`, deploy hook, smoke test | `.github/workflows/deploy-staging.yml` | Disabled on GitHub |
| Dependency update PRs (Dependabot) | removed; config in §6 | Off |
| Same checks on your machine | `scripts/check.sh` | **In use** |
| Secret scanning | gitleaks pre-commit hook | **In use** once `pre-commit install` is run |

## 2. When to switch CI on

Switch it on at the first of these that happens:
1. **Someone else commits to the repo.** Local checks only protect your own pushes.
2. **The judge link goes live (D-049, 8 Dec).** From then on, a broken deploy is visible to judges.
3. **Android builds start (D-070, 22 Dec).** Building an APK locally on every change is slow.

At the latest, CI must be on before `v1.0` is frozen on 30 Dec (D-080).

## 3. Runner prices (2026)

| Runner | USD per minute | AED per minute |
|---|---|---|
| Linux 2-core (all Daftar jobs except iOS) | 0.006 | 0.022 |
| Linux 2-core arm64 | 0.005 | 0.018 |
| Windows 2-core | 0.010 | 0.037 |
| macOS (iOS builds) | 0.062 | 0.228 |
| Codemagic macOS M2, after its free 500 min | 0.095 | 0.349 |

The included allowance on GitHub is a dollar amount, which each runner uses up at its own rate:

| GitHub plan | Price | Included each month | Same as |
|---|---|---|---|
| Free | $0 | $12 | ~2,000 Linux minutes |
| Pro (personal account) | about $4 / month | $18 | ~3,000 Linux minutes |
| **Public repository, any plan** | $0 | unlimited standard runners | — |

The $0.002/min fee announced for self-hosted runners has been postponed and is not charged now.
From June 2026, Copilot code review also uses Actions minutes on private repos.

## 4. How many minutes Daftar will use

The busiest month is December. These are estimates; replace them with the real numbers from
the repository's Actions usage page after the first week.

| Job | Minutes per run | Runs in December | Minutes |
|---|---|---|---|
| PR checks, all jobs | 13 | 120 PRs | 1,560 |
| Same checks again on push to `main` | 13 | 120 merges | 1,560 |
| Staging deploy | 4 | 120 merges | 480 |
| Nightly eval | 5 | 30 nights | 150 |
| Eval on PRs labelled `eval` | 5 | 20 | 100 |
| Android APK (from 22 Dec) | 10 | 10 | 100 |
| **Total as written today** | | | **~3,950** |

**With the savings in §5:** PR checks run only the jobs whose folders changed (about 6 minutes on
average), and CI no longer repeats on `main` after a PR has passed. That brings PR checks down to
about 720 minutes, and the month to about **1,550 minutes**.

## 5. Cost options

| Option | Monthly cost | Notes |
|---|---|---|
| **A. Keep CI off, run `scripts/check.sh`** | $0 | Today's setup. Fine while you are the only committer |
| **B. GitHub Free, workflows as written** | ~$12 over the allowance (≈ AED 44) | 3,950 min × $0.006 = $23.70, minus the $12 included |
| **C. GitHub Free + savings below** (recommended) | **$0** | ~1,550 min fits in the $12 allowance. Set a spending limit of $5 as a safety net |
| D. GitHub Pro | ~$4 (≈ AED 15) | 3,000 minutes included. Only needed if C overruns |
| E. Make the repo public | $0 | Unlimited minutes. Only once you are happy for the code to be seen, e.g. at `v1.0` |

**Savings to make before switching on (about 1 hour of work):**
1. Add `paths:` filters so each job runs only when its folder changes (`services/api/**`,
   `supabase/**`, `apps/mobile/**`).
2. In `ci.yml`, remove the `push: branches: [main]`. Deploy runs on `main` anyway, and the code
   was already checked in the PR.
3. Cache `uv`, Flutter and the Supabase Docker images (setup actions with `cache: true`).
4. Add `timeout-minutes: 15` to every job so a hung job cannot burn minutes.
5. Keep eval nightly and label-only (already done), because it also spends model credits.

### iOS builds

GitHub's macOS runners cost about 10 times as much as Linux. A 20-minute iOS build costs about
$1.24 (≈ AED 4.55). Use **Codemagic** instead (D-073): its 500 free macOS M2 minutes a month
cover about 25 builds. Free minutes apply to personal accounts only, not Codemagic Teams.

### Model API cost of the nightly eval

Each golden case reads about 3 documents and makes one Planner call, roughly 8,000 tokens.
40 cases come to about 320,000 tokens per run. At open-model API prices of $0.10–$1.00 per million
tokens, that is $0.03–$0.32 per run, or **$1–10 a month** for 30 nightly runs. Record the real
figure from Langfuse (D-064) and update this line.

### Other services the pipeline touches

| Service | Free tier | When to pay |
|---|---|---|
| Supabase | Free: 2 projects, 500 MB database, 1 GB storage. Pauses after a week of no activity | Pro at $25 / month (≈ AED 92) before the judge link goes live, so the judge project never pauses |
| GHCR (Docker images) | Counts against the plan's package storage | Delete untagged images older than 7 days |
| Container host for the API | Decided in D-026 | — |

## 6. Steps to switch on

1. Choose option C (or E) above. On GitHub, set the Actions spending limit
   (Settings → Billing → Spending limits).
2. Make the savings changes listed in §5 in a PR.
3. Add repository secrets (Settings → Secrets and variables → Actions):
   `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `STAGING_DEPLOY_HOOK`, `MODEL_GATEWAY_URL`,
   `MODEL_API_KEY`, plus the variables `SUPABASE_PROJECT_REF` and `STAGING_API_URL`.
4. Re-enable the workflows:
   ```sh
   gh workflow enable "CI"
   gh workflow enable "Deploy staging"
   gh workflow enable "Agent eval"
   ```
5. Open a test PR and confirm all four checks pass. Then protect `main` (finishes D-001):
   ```sh
   gh api -X PUT repos/Nandhu29696/daftar/branches/main/protection --input - <<'JSON'
   {"required_status_checks": {"strict": true, "contexts": [
      "Backend · lint + test", "Database · migrations + RLS tests",
      "App · analyze + test", "Backend · Docker build"]},
    "enforce_admins": false,
    "required_pull_request_reviews": null,
    "restrictions": null}
   JSON
   ```
   Branch protection on private repositories needs GitHub Pro or a public repo. On Free with a
   private repo, rely on the habit of merging only green PRs.
6. Bring back Dependabot by restoring `.github/dependabot.yml`:
   ```yaml
   version: 2
   updates:
     - package-ecosystem: uv
       directory: /services/api
       schedule: { interval: weekly }
     - package-ecosystem: pub
       directory: /apps/mobile
       schedule: { interval: weekly }
     - package-ecosystem: github-actions
       directory: /
       schedule: { interval: weekly }
     - package-ecosystem: docker
       directory: /services/api
       schedule: { interval: weekly }
   ```
   Weekly updates add about 4 short PRs a week, roughly 50 minutes a month.

## 7. Release pipeline (to write before 30 Dec)

`release.yml`, triggered by pushing a `v*` tag:
1. Run the full checks and the eval; fail if accuracy is below `eval/baseline.json`.
2. Build and push the image tagged `v1.0`, with pinned model versions in its environment.
3. Deploy the frozen judge environment (separate Supabase project and container service).
4. Build Flutter Web and the Android APK, and attach the APK to the GitHub release.
5. Smoke test the judge URL with one labelled sample document.

Estimated cost: about 30 Linux minutes per release ($0.18), plus one Codemagic iOS build.

## Sources

- GitHub Actions 2026 rates and allowances: [sengi.run](https://sengi.run/blog/github-actions-pricing-changes),
  [macrun.dev](https://macrun.dev/guides/github-actions-pricing-explained),
  [devshot.co](https://devshot.co/blog/github-actions-pricing)
- Codemagic: [docs.codemagic.io/billing/pricing](https://docs.codemagic.io/billing/pricing/)
- Supabase: [supabase.com/pricing](https://supabase.com/pricing.md),
  [billing FAQ](https://supabase.com/docs/guides/platform/billing-faq)
