# Create the free Redis Cloud database in the user's browser and put its URL in .env
worker: codex
model: gpt-6-astra
started: 2026-11-30 15:18 · terminal: s_561a1d7e
Tasks: T-4

## Goal
A free 30 MB Redis Cloud database exists in the user's account, set up for BullMQ, and `REDIS_URL` in the local `.env` connects to it (PING returns PONG).

## Done so far
nothing yet for Redis. Neon (Postgres) is already set up and its URLs are in `.env`.

## Remaining
Use computer use. Redis Cloud (redis.io / cloud.redis.io) is already open and signed in, in the user's browser (they call it "ardia", most likely the Dia browser). Work in that tab.
1. Create a new database on the **Free** plan (30 MB). Cloud vendor **AWS**, region **us-east-1**. Name it `openreply`. Do not pick any paid plan, and do not enter payment details. If a step asks for a card or an upgrade, stop and hand off blocked.
2. Before or right after creating it, open the database's **Configuration** and set the **Data eviction policy** to **No eviction** (`noeviction`). BullMQ requires this; the default policy can silently drop queued DMs. Save.
3. Leave TLS off unless the free plan forces it on.
4. Read the **Public endpoint** (`host:port`) and the **default user password** (Security section, eye icon).
5. In `/Users/gorock/.paradev/projects/openreply/.env`, replace the empty line `REDIS_URL=` with `REDIS_URL=redis://default:<password>@<host>:<port>` (use `rediss://` only if TLS is on). Change no other line in `.env`.
6. Run the Acceptance command.

## Dead ends
- Upstash free: ruled out (an idle BullMQ worker exhausts its command quota in ~12 days).

## Acceptance
`cd /Users/gorock/.paradev/projects/openreply && node --env-file=.env -e "const R=require('ioredis');const r=new R(process.env.REDIS_URL,{lazyConnect:true,connectTimeout:8000,maxRetriesPerRequest:1});r.connect().then(()=>r.ping()).then(async p=>{const e=await r.config('GET','maxmemory-policy').catch(()=>['','(config blocked)']);console.log(p,e[1]);process.exit(p==='PONG'?0:1)}).catch(x=>{console.error(x.message);process.exit(1)})"`
Prints `PONG noeviction` (or `PONG (config blocked)` if Redis Cloud blocks CONFIG; then confirm the policy by eye in the console and say so in the handoff).

## File scope
- .env

## Context
- Hosting must cost $0. Single-user instance for the user's own Instagram workflow.
- `.env` is gitignored and holds secrets. **Never** print, paste or quote the password or the full URL: not in the terminal output you leave visible, not in the handoff. In the handoff write only the host's region and that `REDIS_URL` is set.
- **In the handoff's Files list, write `none`**: `.env` must never be committed.

## Libraries and design rules
<!-- written by nayo spawn from `araniko knowledge show`; replaced on every spawn -->
### Interface feel

- Dark mode is the default; light mode must work too.
- Follow the platform's conventions (macOS: sidebar, toolbar, ⌘K palette;
  iOS: standard navigation) before inventing a pattern.
- Colour and motion are reserved for things that need the user's attention.
  Nothing animates or changes colour on its own.
- Dense is fine, noisy is not: no banners, badges or toasts for events the
  user didn't ask to be told about.
- No mascots, cartoon faces or film references anywhere in the product.
  Why: the user wants the apps to feel like tools, not characters.
- Always show who did what and what it cost when an agent acted on the
  user's behalf.

### Releasing

- Agents release, deploy, tag and upload (TestFlight, App Store,
  production) when the work calls for it, and say in the handoff what was
  shipped and where. Araniko blocks none of it.
- Each project's Nayo commits and pushes its own main and never leaves the
  push for the user.
- Every release gets a changelog entry in the user's voice: what changed for
  the person using the app, not which files moved.
- Version numbers are semantic. A release that changes stored data bumps
  the minor version and ships a migration with a rollback note.

## Scope
- Must not touch: every file in the repo except `.env`; any other Redis Cloud database or subscription; account, billing or team settings.
- Shared files: none.

## Phase
Phase 1 of 1.

## Checks
The Acceptance command only. No app tests.

## Questions first
If something blocks you (a paywall, a CAPTCHA, a login prompt, a choice not covered here), write a `status: blocked` handoff saying exactly what is on screen and stop. Otherwise build straight through.
