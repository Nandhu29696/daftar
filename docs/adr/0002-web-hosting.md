# ADR 0002: Host the Flutter Web build on Cloudflare Pages

**Status:** Accepted, 25 Nov 2026 (D-026)

## Context

The judges' link is the Flutter Web build: plain static files that call the API. It must be fast
from the UAE, never sleep, and cost nothing at our traffic.

## Options

| Host | Free tier (third-party summaries, Nov 2026) | Notes |
|---|---|---|
| **Cloudflare Pages** | Unlimited bandwidth and static requests; ~500 builds a month | Global edge including the Gulf; commercial use allowed |
| Firebase Hosting | Generous free Spark plan; one source quotes ~10 GB a month of transfer | Natural fit if we used more of Firebase; we only use FCM |

## Decision

Cloudflare Pages: one project for staging (`staging` branch or preview URL) and one for the judge
link, served from a custom domain if we register one.

## Cost

$0. A custom domain is optional, about $10 a year.

## Consequences

- D-046 deploys with `wrangler pages deploy build/web` (locally now, from CI later).
- Set `Cache-Control` so a new build is picked up straight away (`index.html` not cached).

Sources: [toolradar.com](https://toolradar.com/compare/cloudflare-pages-vs-firebase-hosting),
[freetier.co](https://freetier.co/alternatives/cloudflare-pages)
