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
| `services/api` | FastAPI + LangGraph agents |
| `supabase` | Migrations, seed rules, RLS tests |
| `eval` | Golden cases and the evaluation runner |

Never commit real documents or personal data. Use the labelled samples in `eval/fixtures`.
