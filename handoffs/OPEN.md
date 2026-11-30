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
- (T-1) After the kit merges: send the user the sign-up checklist (Neon direct URL, Redis Cloud free, GCP e2-micro + $1 budget alert, Gmail app password, Meta app per docs/setup.md Steps 4-9); then Nayo migrates DB, sets Vercel env + deploys, user runs scripts/vm/setup-worker.sh on the VM, end-to-end LINK test. Plan approved by user 2026-11-30.
<!-- - only work not done yet, in the order Nayo will do it; briefs queued behind the Claude cap go here.
     When something ships, its line comes out; if the user should check it by eye, add
     `manual test (<what>): <steps>` under Questions for the user. Dropped, retired or FYI items leave this file. -->
