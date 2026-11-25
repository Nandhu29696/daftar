# ADR 0001: Run the API on Fly.io

**Status:** Accepted, 25 Nov 2026 (D-026) · **Revisit:** if monthly cost passes $25 or latency
from the UAE is poor in the pilot

## Context

The FastAPI backend (Planner, Watcher, Doer, model gateway calls) needs to run all the time from
8 Dec: judges can arrive at any hour, and the Watcher runs daily. Heavy model work happens at the
model API (ADR 0003), so the container itself is small: about 1 GB RAM including PaddleOCR as a
fallback reader. One staging app now, one frozen judge app from 30 Dec.

## Options (prices from Nov 2026 comparisons; confirm before paying)

| Host | Always-on 1 GB | Notes |
|---|---|---|
| **Fly.io** | **about $5–8 / month** | Per-second machines, Docker image as is, deploy hook or `fly deploy` |
| Render | $7 (512 MB, too small) or $25 (2 GB) | Free tier sleeps after 15 minutes, so unusable for judges |
| Railway | about $10+ (RAM $10/GB-month plus CPU) | No free tier |
| Google Cloud Run | not compared in this search | Scales to zero; cold starts would be visible to judges |

## Decision

Fly.io, one shared-CPU machine with 1 GB RAM per environment, in the region closest to the UAE
that Fly offers (check the region list when creating the app). `min_machines_running = 1` so it
never sleeps.

## Cost

| Environment | From | USD / month | AED / month |
|---|---|---|---|
| Staging | 2 Dec | ~$7 | ~26 |
| Judge (frozen `v1.0`) | 30 Dec to 6 May 2027 | ~$7 | ~26 |

## Consequences

- `deploy-staging.yml` uses Fly's deploy hook (`STAGING_DEPLOY_HOOK`) or `flyctl deploy` once CI is on.
- Personal data stays in Supabase (ADR 0003 sends only document images the user consented to).
  Pick the Supabase region nearest the UAE too, and review UAE data-protection (PDPL) duties before
  the pilot.

Sources: [findstack.com](https://findstack.com/resources/railway-vs-render-vs-fly-io),
[techsy.io](https://techsy.io/en/blog/railway-vs-render-vs-fly-io),
[infratally.com](https://infratally.com/articles/heroku-alternatives-cost/)
