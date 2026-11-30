# Open items

Jarvis reads this first, every session, and keeps it current. One line per
item; an item goes in when it opens and comes out when it's done. Don't
rebuild "what's pending" by searching the handoff folders. Before Jarvis
stops, this file must hold everything a fresh session needs: `jarvis watch`
may `/clear` Jarvis after a long idle. Finished notes go to `jarvis log`,
not here.

Jarvis session: c333ce58-5209-4551-b039-36bb8f6ee210
Usage band: amber (5h 19% used, 13:41)

## Questions for the user
<!-- - <date> · <slug> · Q1 …  (batched from worker handoffs; remove when answered and passed back) -->

## Running workers
<!-- `jarvis spawn` adds: - <date HH:MM> · claude/claude-opus-5-5 high · term <id> · handoffs/briefs/<file>.md -->
<!-- `jarvis merge` removes the line -->

## Waiting on Jarvis
<!-- - handoff to review: handoffs/<file>.md · migration to apply · release to cut -->

## To-do
<!-- - next things to brief, in order; briefs queued behind the Claude cap go here -->
- Deploy for the user's own account, straight to production (no local run). Jarvis does it directly, no workers. Real values live only in Railway/Vercel/.env, never here.
- 1 Railway: Postgres, Redis, worker (build `npm run db:generate`, start `npm run worker`, builder not the Dockerfile), internal URLs, COMMENT_DM_MAX_PER_HOUR=90
- 2 Migrate prod DB from this machine with the public Postgres URL
- 3 Vercel: import fork, env vars (public Railway URLs, same ENCRYPTION_KEY), deploy, then set NEXTAUTH_URL on the worker
- 4 Login email: Resend with a domain, or Gmail SMTP via EMAIL_SERVER (waiting on the user's answer)
- 5 Meta app, Unified login path (docs/setup.md), webhook comments + messages, tester invite, publish Live
- 6 Connect Instagram, /api/health worker healthy, campaign keyword TEST, second-account comment -> SENT row
