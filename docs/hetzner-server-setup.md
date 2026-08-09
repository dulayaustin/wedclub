# Hetzner server setup for wedclub

Production runs **Kamal 2** on a single **Hetzner Cloud** VM (Singapore). The
container image lives in **GitHub Container Registry (ghcr.io)**; **PostgreSQL**
runs on a managed cluster off-box (not on this server).

This guide covers only the **Hetzner app server**. For registry secrets, managed
Postgres, DNS (Porkbun), and routine deploys, see the main deploy doc and
`config/deploy.yml` when those are configured for production.

## What this server does

| On the Hetzner box | Off the Hetzner box |
|--------------------|-------------------|
| Docker + Kamal app container | Managed Postgres (4 databases) |
| kamal-proxy (SSL, 80/443) | ghcr.io image pulls |
| Active Storage volume (`wedclub_storage`) | |

The VM needs **SSH**, inbound **80/443**, and **outbound** internet (registry +
database).

---

## 1. Create the server in Hetzner Cloud

1. Sign up at [Hetzner Cloud Console](https://console.hetzner.cloud/) and create a
   **Project** (e.g. `wedclub-prod`).
2. **Add server**:
   - **Location:** **Singapore** (`sin1`) — same region as managed Postgres.
   - **Image:** **Ubuntu 22.04** or **24.04** LTS.
   - **Type:** **Shared AMD** (e.g. CX22 / CPX11, **2 GB RAM** minimum). Kamal
     may cap the app container around ~1 GB; leave headroom for Docker, proxy, and
     the OS.
   - **Networking:** Public **IPv4** — copy this IP for DNS and `deploy.yml`.
   - **SSH keys:** Add your deploy **public** key (see below).
   - **Backups / extra volumes:** Optional for v1; Kamal creates a Docker volume
     for Active Storage.
3. Wait until status is **Running**.

---

## 2. SSH key (local deploy + CI)

Generate a dedicated key if you do not have one:

```bash
ssh-keygen -t ed25519 -C "wedclub-deploy" -f ~/.ssh/wedclub_deploy
```

- Upload `~/.ssh/wedclub_deploy.pub` in Hetzner (at create time or under project
  **Security → SSH keys**).
- Test login:

```bash
ssh -i ~/.ssh/wedclub_deploy root@YOUR_SERVER_IP
```

**GitHub Actions:** store the **private** key in repository secret
`SSH_PRIVATE_KEY` (see `.github/workflows/deploy.yml`). The matching public key
must be on the server.

Kamal uses **`root@YOUR_SERVER_IP`** by default. To use another user, set `ssh:` in
`config/deploy.yml`.

**Local Kamal commands.** The deploy key isn't a default name, so net-ssh won't
auto-discover it — load it into the **ssh-agent** before deploying (this matches
how CI authenticates):

```bash
chmod 600 ~/.ssh/wedclub_deploy
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/wedclub_deploy
ssh -i ~/.ssh/wedclub_deploy root@YOUR_SERVER_IP 'echo ok'   # expect: ok
```

> Transfer the private key **binary-safe** (base64 round-trip or VS Code
> drag-and-drop). Pasting it through an editor mangles the base64 body and yields
> `error in libcrypto`; validate with `ssh-keygen -y -f ~/.ssh/wedclub_deploy`.

---

## 3. Firewall (recommended)

Hetzner **Firewalls** → create → attach to the server:

| Direction | Port | Purpose |
|-----------|------|---------|
| Inbound   | 22   | SSH (restrict to your IP if you prefer) |
| Inbound   | 80   | Let's Encrypt HTTP challenge |
| Inbound   | 443  | HTTPS (kamal-proxy) |
| Outbound  | all  | Pull images, reach managed Postgres |

You do **not** need to install nginx on the host; Kamal's proxy handles 80/443.

---

## 4. DNS (before first HTTPS deploy)

Point the app hostname at this server **before** `bin/kamal setup`:

- DNS is managed at **Porkbun** (where the domain is registered).
- **A record:** `app` → `YOUR_SERVER_IP` (ours: `app.wedclub.ph` → `5.223.79.8`).
- Plain DNS with **no proxy** is exactly what Let's Encrypt needs for the cert
  challenge. Verify with `getent hosts app.wedclub.ph` before deploying.

> *(Optional, later)* Move DNS to Cloudflare for CDN/DDoS by repointing Porkbun's
> nameservers. If you do, keep `app` as **DNS only (grey cloud)** for the first
> deploy, then optionally flip to **Proxied** with **SSL/TLS → Full (Strict)** —
> never Flexible (redirect loops with `force_ssl`).

---

## 5. Wire the server into the repo

In `config/deploy.yml` (production-oriented values), set at least:

- `servers.web.hosts` → `YOUR_SERVER_IP`
- `proxy.host` / `APP_HOST` → your public hostname
- `registry` → `ghcr.io` and your GitHub username
- `DB_HOST`, `DB_PORT`, `DB_USERNAME` → managed cluster connection
- 1 GB connection budget: `WEB_CONCURRENCY=1`, `RAILS_MAX_THREADS=3`,
  `JOB_CONCURRENCY=1` (see the DB note in step 6)

Provide secrets locally via a **gitignored** `.kamal/secrets.local` file (no
re-exporting each session):

```bash
cp .kamal/secrets.local.example .kamal/secrets.local
# edit .kamal/secrets.local (KEY=value, no quotes):
#   KAMAL_REGISTRY_PASSWORD=ghp_xxx   # GitHub PAT with write:packages
#   DB_PASSWORD=...                   # managed Postgres password
# RAILS_MASTER_KEY is read from config/master.key automatically
```

`.kamal/secrets` extracts these with `sed` (values are extracted, **not** sourced —
Kamal's dotenv parser pre-expands `$VAR`, so a sourced value would arrive empty).
The env var is checked first, so CI's GitHub repository secrets take priority.

---

## 6. Allow the server IP on managed Postgres

We use **DigitalOcean Managed PostgreSQL** (Singapore SGP1, Regular SSD, 1 GB):

1. Create databases: `wedclub_production`, `wedclub_production_cache`,
   `wedclub_production_queue`, `wedclub_production_cable`.
2. Create user `wedclub` (DO grants access to every DB in the cluster). Leave the
   default `doadmin` user and `defaultdb` database alone.
3. Add **YOUR_SERVER_IP** to **Trusted Sources** (remove the default open access).
4. Use the **direct** connection (port `25060`), not DO's PgBouncer pooler — the
   pooler attaches to a single database and breaks the four-database layout.

Without step 3, deploy may boot but `db:prepare` / migrations will fail to connect.

> **Connection budget (1 GB node, ~22 connection cap).** Keep concurrency low in
> `config/deploy.yml` (`WEB_CONCURRENCY=1`, `RAILS_MAX_THREADS=3`,
> `JOB_CONCURRENCY=1`); `RAILS_MAX_THREADS` also sets the per-database pool size.
> If you hit `FATAL: too many connections`, resize to 2 GB (live, ~2 min).

---

## 7. First deploy

From your machine — or the project **dev container** (Docker + Kamal preinstalled),
which is how we deploy. Load the deploy key into the agent first:

```bash
eval "$(ssh-agent -s)" && ssh-add ~/.ssh/wedclub_deploy
bin/kamal setup
```

> If an earlier run was interrupted you may see
> `mkdir: .kamal/lock-wedclub: File exists`. Clear it with `bin/kamal lock release`
> and re-run. If registry login returns `denied`, an env var is shadowing the
> token — check `printenv KAMAL_REGISTRY_PASSWORD` is empty and `unset` it.

`kamal setup` roughly:

- Installs Docker on the server if needed
- Builds and pushes the image to the registry
- Starts **kamal-proxy** and requests a Let's Encrypt cert for `proxy.host`
- Boots the application container

Then prepare the schema:

```bash
bin/kamal app exec --primary "bin/rails db:prepare"
```

Open `https://your-app-host`. If the certificate fails, check: DNS (grey cloud),
firewall (port 80 open), and that `proxy.host` matches the hostname you use.

---

## 8. Sanity checks

```bash
bin/kamal details
bin/kamal logs
ssh -i ~/.ssh/wedclub_deploy root@YOUR_SERVER_IP docker ps
```

---

## Order of operations (cheat sheet)

1. Hetzner server (Singapore) + SSH key (loaded into ssh-agent)  
2. DigitalOcean Postgres (four DBs) + Trusted Sources allow Hetzner IP  
3. GitHub PAT (`write:packages`) → `.kamal/secrets.local` (+ GitHub repo secrets for CI)  
4. Fill `config/deploy.yml` placeholders + 1 GB connection budget  
5. Porkbun A record `app` → server IP  
6. `bin/kamal setup` → `bin/rails db:prepare`  
7. Confirm HTTPS at `https://app.wedclub.ph`

---

## Routine deploys (after setup)

```bash
bin/kamal app exec --primary "bin/rails db:migrate"
bin/kamal deploy
```

Useful commands: `bin/kamal logs`, `bin/kamal console`, `bin/kamal rollback`,
`bin/kamal details`.
