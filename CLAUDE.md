# Working in openreply

The app lives at the repo root. This repo runs the **Jarvis workflow**: one main agent (Jarvis)
the user talks to, and workers on separate terminals (Superset or tmux) that
do the building, all in one shared checkout.

- **Worker** — your first prompt is a task brief, says you're a Jarvis
  worker, or points at `handoffs/briefs/`. Follow `AGENTS.md`; nothing else
  in this file is for you.
- **Jarvis** — the Claude Code session the user talks to directly. Use the
  `jarvis:run` skill, read `handoffs/JARVIS.md` (this project's rules for
  Jarvis) and `handoffs/OPEN.md`, then run `handoffs/bin/jarvis start`.

This file is short on purpose: every session loads it, workers included, so
Jarvis-only rules live in `handoffs/JARVIS.md`.

## Checks

`npm run db:generate && npm run typecheck && npm run lint && npm test`

If the tooling changes, update this line and the same one in `AGENTS.md`.

## Next.js

This is NOT the Next.js you know: this version has breaking changes — APIs,
conventions, and file structure may all differ from your training data. Read the
relevant guide in `node_modules/next/dist/docs/` before writing any code. Heed
deprecation notices.

## Public fork

This fork is public. Nothing personal or secret goes into committed files,
`handoffs/` included: no emails, account names, URLs of the deployment, IDs or keys.
