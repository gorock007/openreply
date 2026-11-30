# T-4: Create free Redis Cloud and configure local connection
status: done
agent: codex gpt-6-astra
brief: handoffs/briefs/2026-11-30-1518-redis-cloud-setup.md

## What the user asked
Create a free 30 MB Redis Cloud database for BullMQ in the signed-in browser, set noeviction, save REDIS_URL locally, and verify connectivity.

## What changed
Created openreply on the Free 30 MB plan at $0/month, using AWS us-east-1 (N. Virginia). Saved Data eviction policy as no eviction. TLS remains off. REDIS_URL is set in the local .env; every other line was preserved. No payment details were entered.

## Files
none

## Checks run
- Ran the exact Acceptance command: exit 0, output PONG undefined. Connectivity succeeds, but CONFIG GET maxmemory-policy returns an empty array rather than a policy or error.
- Retried the same scoped acceptance query with object-key fallback: PONG undefined, exit 1 because the stricter policy assertion could not read a value.
- Inspected only that CONFIG response using JSON output: PONG [], exit 0. No credentials were printed.
- Confirmed no eviction visually in Redis Cloud Configuration after a page reload, alongside 30 MB and $0/mo. TLS off was also visually confirmed.
- No app tests, build, lint, formatter, or full suite were run; this task changes only local environment configuration.

## Libraries used
- ioredis — existing dependency used for the supplied PING and CONFIG acceptance query; no dependency changes.

## Notes for Nayo
No app source, dependencies, lockfiles, toolchains, or shared files changed. Nothing remains to configure. Never commit .env. The supplied acceptance script assumes CONFIG returns an array containing the policy; this service returns [], so console verification is the policy evidence. No commit, push, tag, or PR was performed. Suggested commit message: none; local secret configuration only.

## Checks (run by Araniko)
Passed · 3 of 3 · 8.3 s · 2026-11-30 15:23 · in `/Users/gorock/.paradev/projects/openreply`
- `npm run lint` · passed · 5.3 s
- `npm run typecheck` · passed · 1.4 s
- `npm run test` · passed · 1.6 s
