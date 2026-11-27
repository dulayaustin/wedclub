# Deploying Wedclub

Production runs on **Kamal 2** → a **Hetzner Cloud (Singapore)** server, with the
container image in **GitHub Container Registry (ghcr.io)** and a **DigitalOcean
Managed PostgreSQL** cluster (Singapore region).

Current production targets:


| What             | Value                                                          |
| ---------------- | -------------------------------------------------------------- |
| App server       | `5.223.79.8` (Hetzner, Singapore) → `app.wedclub.ph`           |
| Database         | DigitalOcean Managed Postgres, **1 GB** node, Singapore (SGP1) |
| Registry         | `ghcr.io/dulayaustin/wedclub`                                  |
| Deploys run from | the project **dev container** (Docker + Kamal preinstalled)    |


## One-time setup

### 1. Server (Hetzner Singapore)

- Create a Cloud server (Ubuntu 22.04+, Shared AMD, ~2 GB RAM) in **Singapore**.
- Add your SSH key; note the public IP (ours: `5.223.79.8`).
- Point the app **A record** at that IP — see §4.

### 2. Managed Postgres (DigitalOcean)

A single DO cluster cleanly hosts the **four** databases Rails needs (primary +
Solid Cache/Queue/Cable), with bundled daily backups and a flat price.

> **Why DO over Neon/Supabase?** Solid Queue and Solid Cable poll Postgres
> continuously, so the workload is always-on. Neon's scale-to-zero never triggers
> (you'd pay for always-on compute and eat cold-start latency), and Supabase makes
> the four-database layout awkward. DO is flat-priced, co-located in Singapore,
> and the four DBs are just four `CREATE DATABASE`s on one cluster.

1. Create the cluster: **PostgreSQL**, **Singapore (SGP1)**, **Regular SSD, 1 GB**.
  (Ignore the Kafka/Valkey/OpenSearch engines — Solid* runs everything in Postgres.)
2. Create the four databases:
  ```sql
   CREATE DATABASE wedclub_production;
   CREATE DATABASE wedclub_production_cache;
   CREATE DATABASE wedclub_production_queue;
   CREATE DATABASE wedclub_production_cable;
  ```
   Leave the default `doadmin` user and `defaultdb` database alone.
3. Create user `wedclub` (DO grants it access to every DB in the cluster); copy its
  generated password — that's `DB_PASSWORD`.
4. **Trusted Sources** → remove open access, add the Hetzner IP `5.223.79.8` (and
  your workstation IP if you run migrations locally).
5. Note host / port (`25060`, **direct** connection) / user / `sslmode=require`.

> **1 GB connection budget.** The 1 GB node caps connections at ~22. We connect
> **direct** — *not* via DO's PgBouncer pooler, which attaches to a single database
> and would break the four-database layout — and keep concurrency low in
> `config/deploy.yml`: `WEB_CONCURRENCY=1`, `RAILS_MAX_THREADS=3`,
> `JOB_CONCURRENCY=1`. `RAILS_MAX_THREADS` also sets the per-database pool size
> (the `pool:` key in `config/database.yml`). If you ever hit
> `FATAL: too many connections`, resize the cluster to 2 GB (live, ~2 min) rather
> than reaching for the pooler.

### 3. GitHub Container Registry

Create a **classic** Personal Access Token with the `**write:packages`** scope and
verify it:

```bash
echo ghp_xxx | docker login ghcr.io -u dulayaustin --password-stdin   # Login Succeeded
```

### 4. Domain & DNS (Porkbun)

The domain is registered at **Porkbun**, and DNS is managed there directly.

- Add an **A record**: `app` → `5.223.79.8`.
- Plain DNS with **no proxy** is exactly what Let's Encrypt needs for the cert
challenge — nothing else to configure.
- Verify before the first deploy: `getent hosts app.wedclub.ph` → `5.223.79.8`.

> *(Optional, later)* You can move DNS to Cloudflare for CDN/DDoS by pointing
> Porkbun's nameservers at Cloudflare. If you do, keep the `app` record **DNS only
> (grey cloud)** for the first deploy, then optionally flip to **Proxied** with
> **SSL/TLS → Full (Strict)** — never "Flexible" (redirect loop with `force_ssl`).

### 5. config/deploy.yml

Already filled for production: server IP, `app.wedclub.ph`, ghcr owner
`dulayaustin`, the DO `DB_HOST`/`DB_PORT`/`DB_USERNAME`, and the 1 GB connection
budget. Review these if any target changes.

### 6. Secrets — two contexts, two mechanisms

**Local deploys** (from the dev container) read secrets from `.kamal/secrets.local`
— a single **gitignored** file. Create it from the template and fill it in:

```bash
cp .kamal/secrets.local.example .kamal/secrets.local
# edit .kamal/secrets.local (KEY=value, no quotes):
#   KAMAL_REGISTRY_PASSWORD=ghp_xxx     # the write:packages PAT
#   DB_PASSWORD=...                     # the DO Postgres password
```

`.kamal/secrets` extracts those with `sed`, and reads `RAILS_MASTER_KEY` from
`config/master.key`. No `export` needed each session.

> The values are **extracted** (not `source`d) because Kamal's dotenv parser
> pre-expands `$VAR` before the shell runs, so a sourced value arrives empty. The
> env var is checked **first**, so CI (below) always takes priority over the file.

**CI deploys** (the manual GitHub Actions workflow) read from **repository
secrets** — *Settings → Secrets and variables → Actions → Repository secrets*:
`KAMAL_REGISTRY_PASSWORD`, `DB_PASSWORD`, `RAILS_MASTER_KEY` (contents of
`config/master.key`), and `SSH_PRIVATE_KEY` (the deploy private key).

### 7. SSH key for the deploy machine

First, check whether the devcontainer already has the key:

```bash
cd ~/.ssh
ls          # check whether the `wedclub_deploy` ssh is already in place
```

If it's missing, copy it in from your **local machine** (not the devcontainer):

1. On your local machine, print the key and copy its contents:
  ```bash
   cat ~/.ssh/wedclub_deploy
  ```
2. In the VS Code devcontainer, create `~/.ssh/wedclub_deploy` and paste the copied contents into it.

The deploy key (`~/.ssh/wedclub_deploy`, whose public half is on the server) is not
a default name, so net-ssh won't auto-discover it — load it into the **ssh-agent**
before deploying (this is also how CI does it):

```bash
chmod 600 ~/.ssh/wedclub_deploy
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/wedclub_deploy
ssh -i ~/.ssh/wedclub_deploy root@5.223.79.8 'echo ok'   # expect: ok
```

> Transfer the key **binary-safe** (base64 round-trip or VS Code drag-and-drop).
> Pasting it through an editor mangles the base64 body and yields
> `Load key ...: error in libcrypto`. Validate with
> `ssh-keygen -y -f ~/.ssh/wedclub_deploy` (prints the public key, no error).

## First deploy

```bash
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/wedclub_deploy   # if not already loaded
bin/kamal setup                                            # bootstrap Docker, build, push, boot, request cert
bin/kamal app exec --primary "bin/rails db:prepare"        # schema + Solid tables across all 4 DBs
```

Then open `https://app.wedclub.ph`. If the cert fails, check DNS (§4), port 80
open, and that `proxy.host` matches the hostname.

## Routine deploys

```bash
# Backward-compatible migrations first, then ship the code:
bin/kamal app exec --primary "bin/rails db:migrate"
bin/kamal deploy
```

## Useful commands

```bash
bin/kamal logs           # tail logs
bin/kamal console        # rails console on the server
bin/kamal app exec --interactive --reuse "bin/rails dbconsole"
bin/kamal rollback       # revert to the previous image
bin/kamal details        # container status
bin/kamal lock release   # clear a stale deploy lock (see gotchas)
```

## Notes & gotchas

- **Stale deploy lock**: an interrupted run leaves
`mkdir: .kamal/lock-wedclub: File exists`. Clear it with `bin/kamal lock release`
(or `ssh ... 'rmdir .kamal/lock-wedclub'`), then re-run.
- **Registry login `denied`**: usually a shadowing env var. The Rails devcontainer
template used to pass `KAMAL_REGISTRY_PASSWORD` through from the host, landing as
the literal string `$KAMAL_REGISTRY_PASSWORD` and overriding the real token. It's
been removed from `.devcontainer/devcontainer.json`, but if `denied` recurs,
check `printenv KAMAL_REGISTRY_PASSWORD` is empty (`unset` it if not) so
`.kamal/secrets` falls through to the file.
- **SSL**: handled by kamal-proxy via Let's Encrypt. `config.assume_ssl` and
`config.force_ssl` are enabled in `config/environments/production.rb`; `/up` is
excluded from the SSL redirect and host check so health checks pass.
- **Background jobs**: Solid Queue runs inside Puma (`SOLID_QUEUE_IN_PUMA: true`).
Split to a dedicated `job` role/host only when one server isn't enough.
- **Active Storage** is `:amazon` (AWS S3, `ap-southeast-1`) — see
[docs/aws-s3-setup.md](docs/aws-s3-setup.md). Uploaded files are **not** part of the
DB backups; bucket versioning is the safety net. `bin/rails storage:check` verifies
the bucket from inside the container. The `wedclub_storage` volume only holds files
predating the switch and can be dropped once `storage:migrate_to_amazon` has run.
- **Rate limiting**: if you add Rack::Attack, exclude `/up` or deploys will fail
the health check.

