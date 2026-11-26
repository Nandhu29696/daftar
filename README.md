# Daftar

Personal AI agent for UAE life admin. Daftar reads a resident's documents, works out what must be
renewed and in what order, and acts on it once the user approves.

- Spec and Agent Card: [Daftar.md](Daftar.md)
- Phase-wise plan: [docs/PHASES.md](docs/PHASES.md)
- Sprint 0 plan (repo, CI, schema): [docs/PLAN.md](docs/PLAN.md)
- Project tracker: https://claude.ai/artifact/RjZ5n3uEY8tnAyqYao5DuY

| Folder | What |
|---|---|
| `apps/mobile` | Flutter app (Android, iOS, Web) |
| `docs` | Plans, ADRs, CI plan, research |

The backend (FastAPI API and agents, Supabase migrations, golden-case eval, VPS deploy) lives in
the separate private repository **daftar-api**: https://github.com/Nandhu29696/daftar-api

How to run both: [runapp.txt](runapp.txt).

Never commit real documents or personal data. Use the labelled samples in daftar-api's
`eval/fixtures`.
