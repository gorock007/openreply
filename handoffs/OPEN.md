# Open items

Nayo reads this first, every session, and keeps it current. One line per
item; an item goes in when it opens and comes out when it's done. Don't
rebuild "what's pending" by searching the handoff folders. Before Nayo
stops, this file must hold everything a fresh session needs: the user may
clear Nayo after a long idle.

Nayo session: s_8c1cc6b9
Usage band: <green | amber | red> — `handoffs/bin/nayo status` writes it from the statusline reading

## Questions for the user
<!-- - <date> · <slug> · Q1 …  (batched from worker handoffs; remove when answered and passed back) -->

## Running workers
<!-- `nayo spawn` adds: - <date HH:MM> · claude/claude-opus-5-5 high · term <id> · handoffs/briefs/<file>.md -->
<!-- `nayo merge` removes the line -->

## Waiting on Nayo
<!-- - handoff to review: handoffs/<file>.md · migration to apply · release to cut -->

## To-do
- (T-1) Kit merged (f3ba6da). Waiting on user: sign-ups (Neon direct URL, Redis Cloud, GCP e2-micro, Gmail app password) with values in local .env. Then Nayo: Vercel import + env + deploy (migrations run in vercel-build), user runs setup-worker.sh on VM, Meta app Steps 4-9 against the vercel.app URL, end-to-end LINK test. Also tell user to enable Actions on the fork.
<!-- - only work not done yet, in the order Nayo will do it; briefs queued behind the Claude cap go here.
     When something ships, its line comes out; if the user should check it by eye, add
     `manual test (<what>): <steps>` under Questions for the user. Dropped, retired or FYI items leave this file. -->
