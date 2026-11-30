# Self-host for $0

This guide runs OpenReply for one person, on free tiers only. You connect your own Instagram account through your own Meta app. You get a free `*.vercel.app` URL; no domain to buy.

It replaces Steps 1 to 3 of [setup.md](setup.md) (Railway and Vercel). The Meta app steps are the same, and this guide points you to them.

## What runs where

| Part | Where | Free limit that matters |
| --- | --- | --- |
| Web app, API, webhook, daily crons | Vercel Hobby | Personal, non-commercial use. Crons run at most once a day, which is what the repo uses. |
| PostgreSQL | Neon free | 0.5 GB storage per project. The database sleeps when idle and wakes on the next query, in about a second. |
| Redis (send queue, rate limiter) | Redis Cloud free | 30 MB, 30 connections. Plenty for one account. |
| Worker (`npm run worker`) | Google Cloud e2-micro | 1 always-free e2-micro per billing account, in us-west1, us-central1 or us-east1 only. 30 GB standard disk. 1 GB RAM, so it runs the worker only. |

Two variables must be identical on Vercel and the VM: `ENCRYPTION_KEY` and `NEXTAUTH_SECRET`. The web app encrypts your Instagram token with `ENCRYPTION_KEY` and the worker decrypts it. Different keys mean every send fails to decrypt.

Generate them once, on your machine, and keep them somewhere safe:

```bash
openssl rand -hex 32      # ENCRYPTION_KEY
openssl rand -base64 32   # NEXTAUTH_SECRET
openssl rand -base64 32   # CRON_SECRET (Vercel only)
```

## Step 1: Neon (PostgreSQL)

1. Sign up at [neon.tech](https://neon.tech) and create a project. Pick the region closest to `us-east1` or wherever you will put the VM.
2. Open Connect on the project dashboard. Turn **Connection pooling off** and copy the connection string. It looks like `postgresql://user:password@ep-something.us-east-2.aws.neon.tech/neondb?sslmode=require`, with no `-pooler` in the host.
3. Use this one direct URL as `DATABASE_URL` on both Vercel and the worker.

Why the direct URL: Vercel's build runs `prisma migrate deploy`, and migrations need a direct connection, not the pooler. The app keeps its own pool small (3 connections), so the direct URL is fine at runtime too.

## Step 2: Redis Cloud (Redis)

1. Sign up at [redis.io/try-free](https://redis.io/try-free) and create a free database (30 MB). Pick a cloud and region close to your VM.
2. Open the database, then Connect, and copy the Redis URL as given. It looks like `redis://default:password@redis-12345.c1.us-east-1-2.ec2.redns.redis-cloud.com:12345`.
3. Use it as `REDIS_URL` on both Vercel and the worker.

This is real Redis, so BullMQ's blocking commands work and an idle worker does not burn a request quota.

## Step 3: Google Cloud e2-micro (the worker)

1. Sign in at [console.cloud.google.com](https://console.cloud.google.com), create a project and turn on billing. The free tier needs a billing account, but stays at $0 inside the limits below.
2. Set a budget alert first: Billing, Budgets and alerts, Create budget. Amount $1, alerts at 50%, 90% and 100%. You get an email if anything starts costing money.
3. Compute Engine, VM instances, Create instance:

   | Setting | Value |
   | --- | --- |
   | Region | `us-west1`, `us-central1` or `us-east1`. Other regions are not free. |
   | Machine type | `e2-micro` |
   | Boot disk | Debian 12, **Standard persistent disk**, 30 GB or less. Balanced and SSD disks are not free. |
   | Firewall | Leave HTTP and HTTPS unchecked. |

4. Create it. SSH is the only port you need: the worker only makes outbound calls, to Neon, Redis Cloud and Instagram. Nothing connects to it.

Keep it to one e2-micro per billing account. A second one is billed.

## Step 4: Run the setup script

Open SSH from the VM list (the SSH button opens a browser terminal) and run:

```bash
curl -fsSLO https://raw.githubusercontent.com/gorock007/openreply/main/scripts/vm/setup-worker.sh
chmod +x setup-worker.sh
./setup-worker.sh https://github.com/gorock007/openreply.git
```

Use your own fork's URL. The script:

- adds a 2 GB swapfile, because `npm ci` does not fit in 1 GB of RAM;
- installs Node.js 24 and git;
- clones the repo to `/opt/openreply`, owned by a system user `openreply`;
- runs `npm ci` and `npm run db:generate` (the worker needs no `next build`);
- installs and starts a systemd service, `openreply-worker`.

The first run stops early. It writes `/etc/openreply/worker.env` with empty values and lists the ones to fill. Edit it:

```bash
sudo nano /etc/openreply/worker.env
```

| Variable | Value |
| --- | --- |
| `DATABASE_URL` | The direct Neon URL from Step 1. |
| `REDIS_URL` | The Redis Cloud URL from Step 2. |
| `ENCRYPTION_KEY` | The one you generated. Same as Vercel. |
| `NEXTAUTH_URL` | Your Vercel URL, for example `https://your-app.vercel.app`. Tracked links in DMs point here. |
| `NEXTAUTH_SECRET` | The one you generated. Same as Vercel. |
| `META_GRAPH_API_VERSION` | `v25.0` |
| `INSTAGRAM_APP_ID` | From your Meta app, Step 5 of setup.md. Fill it in after Step 7 below. |
| `INSTAGRAM_APP_SECRET` | Same. |
| `FACEBOOK_APP_SECRET` | Same. |
| `COMMENT_DM_MAX_PER_HOUR` | Optional. `90` is a reasonable start, see [setup.md](setup.md#environment-variables). |

You do not have the Meta values yet. Put `pending` in those three for now, and come back after Step 7. Then run the script again:

```bash
./setup-worker.sh
```

It prints `openreply-worker is running`. Watch the log with:

```bash
sudo journalctl -u openreply-worker -f
```

You should see `[DM Worker] Started`. The file is mode 600, readable by root only, and the script never prints its values.

## Step 5: Vercel (the web app)

1. Sign up at [vercel.com](https://vercel.com) on the Hobby plan. Add New Project and import your fork. It detects Next.js.
2. Before the first deploy, open Environment Variables and add:

   | Variable | Value |
   | --- | --- |
   | `DATABASE_URL` | The direct Neon URL. |
   | `REDIS_URL` | The Redis Cloud URL. |
   | `ENCRYPTION_KEY` | Same as the VM. |
   | `NEXTAUTH_SECRET` | Same as the VM. |
   | `CRON_SECRET` | The one you generated. |
   | `NEXTAUTH_URL` | `https://<project-name>.vercel.app`. Vercel shows the exact URL after the first deploy; fix it then if it differs, and redeploy. |
   | `EMAIL_SERVER`, `EMAIL_FROM`, `ALLOWED_EMAILS` | See Step 6. |
   | `META_GRAPH_API_VERSION` | `v25.0` |
   | `INSTAGRAM_APP_ID`, `INSTAGRAM_APP_SECRET`, `FACEBOOK_APP_SECRET`, `WEBHOOK_VERIFY_TOKEN` | Add after Step 7. `WEBHOOK_VERIFY_TOKEN` is any random string. |

3. Deploy. The build runs `prisma migrate deploy` against Neon, so the database tables are created here. You do not migrate by hand.

The free `*.vercel.app` URL is your `NEXTAUTH_URL` everywhere: on Vercel, on the VM, and in the Meta app.

## Step 6: Login email through Gmail

Login is email magic links. You send them from your own Gmail, so you need no Resend account and no domain.

1. Turn on 2-Step Verification on your Google account.
2. Go to [myaccount.google.com/apppasswords](https://myaccount.google.com/apppasswords) and create an app password. Copy the 16 characters without spaces.
3. Add these on Vercel:

   | Variable | Value |
   | --- | --- |
   | `EMAIL_SERVER` | `smtps://you%40gmail.com:APP_PASSWORD@smtp.gmail.com:465`. The `@` in your address becomes `%40`. |
   | `EMAIL_FROM` | `you@gmail.com` |
   | `ALLOWED_EMAILS` | `you@gmail.com`. Only you can sign in. Without it, anyone who finds your URL gets a workspace. |

Leave `RESEND_API_KEY` unset. Redeploy so the variables take effect.

## Step 7: The Meta app

Follow [setup.md](setup.md#the-meta-app), Steps 4 to 9: create the Meta app, collect the three secrets, add yourself as a tester, register the OAuth redirect, configure the webhook, and publish. Wherever it says your domain, use your `*.vercel.app` URL.

Then put the real values in both places:

- Vercel: `INSTAGRAM_APP_ID`, `INSTAGRAM_APP_SECRET`, `FACEBOOK_APP_SECRET`, `WEBHOOK_VERIFY_TOKEN`. Redeploy.
- VM: replace `pending` in `/etc/openreply/worker.env`, then `sudo systemctl restart openreply-worker`.

## Step 8: Test it end to end

1. Open your Vercel URL, sign in with your Gmail address, and click the link in the email.
2. Connect your Instagram account in Settings.
3. Create a campaign on one of your posts with a keyword.
4. From a different Instagram account, comment that keyword on the post.
5. The DM arrives within a few seconds. If it does not, check the worker log with `sudo journalctl -u openreply-worker -n 50` and Vercel's runtime logs for the webhook.

The polling reconciler also picks up missed comments every 5 minutes, so a missing webhook shows up as a late DM, not a lost one.

## Updating

Your fork can stay in step with upstream on its own: `.github/workflows/sync-upstream.yml` syncs `main` once a day, at 06:17 UTC.

GitHub turns Actions off on a new fork. Turn them on once: open your fork's Actions tab and click **I understand my workflows, go ahead and enable them**. Until you do, nothing syncs. You can also run the sync by hand from that tab.

Two things stop the sync:

- GitHub pauses scheduled workflows after 60 days without activity in the repo. It emails you first. To turn it back on, open the Actions tab, pick Sync upstream, and click Enable workflow.
- If upstream changed a workflow file, the sync fails. Click Sync fork on your fork's GitHub page instead.

What updates when:

- Web app: Vercel redeploys on every push to `main`, including the sync. Migrations run in that build.
- Worker: updates only when you tell it to. SSH into the VM and run:

  ```bash
  bash /opt/openreply/scripts/vm/setup-worker.sh --update
  ```

  This runs the copy of the script inside the repo, so you always get the latest one. It pulls, runs `npm ci` and `db:generate`, and restarts the service.

So after an upstream change, the web app runs the new version within minutes. The worker keeps running the old one until you update it. Most of the time that is harmless. When a change touches both sides, for example a new queue job or a new database column the worker reads, the worker can fail or skip work until it catches up. Update the worker soon after a sync, and after Vercel has deployed, so the database is already migrated.

### Optional: update the worker every day

To keep the worker in step without SSH, add a systemd timer that runs the update 30 minutes after the sync. Paste this into the VM's SSH terminal once:

```bash
sudo tee /etc/systemd/system/openreply-update.service >/dev/null <<'EOF'
[Unit]
Description=Update the OpenReply worker
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/bin/bash /opt/openreply/scripts/vm/setup-worker.sh --update
EOF

sudo tee /etc/systemd/system/openreply-update.timer >/dev/null <<'EOF'
[Unit]
Description=Update the OpenReply worker daily, after the upstream sync

[Timer]
OnCalendar=*-*-* 06:47:00 UTC
Persistent=true

[Install]
WantedBy=timers.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now openreply-update.timer
```

Check when it runs next with `systemctl list-timers openreply-update.timer`. Read the last run with `sudo journalctl -u openreply-update -n 50`. On a day with no upstream change, the update only reinstalls the same packages and restarts the worker. A Vercel build that takes over 30 minutes is rare. If it ever happens, the worker starts before the migration has run and catches up on the next day's run, or when you run the update by hand.

To turn it off: `sudo systemctl disable --now openreply-update.timer`.
