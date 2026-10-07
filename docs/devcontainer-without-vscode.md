# Running the Dev Container Without VS Code

The `.devcontainer/` setup is based on the open [Dev Container spec](https://containers.dev/), so VS Code is just one way to run it. This guide uses the official [Dev Container CLI](https://github.com/devcontainers/cli).

## Prerequisites

- [Docker](https://www.docker.com/) (Docker Desktop, OrbStack, Colima, or Docker Engine)
- The repo checked out into a directory named **`wedclub`**. `.devcontainer/compose.yaml` mounts `../../wedclub`, so any other folder name breaks the bind mount.

## Publish the ports first

VS Code handles `forwardPorts` in `devcontainer.json` itself. Other tools ignore that setting. The `rails-app` service doesn't publish any ports, so `localhost:4000` won't reach the app until you add them to `.devcontainer/compose.yaml`:

```yaml
services:
  rails-app:
    # ...existing config...
    ports:
    - "4000:4000"   # Rails
    - "8025:8025"   # Mailpit web UI
```

Postgres is already published on host port **5433**. Connect with `psql -h localhost -p 5433 -U postgres` (password `postgres`).

## Dev Container CLI

The CLI is the reference implementation of the spec. It builds the image, installs the devcontainer features (GitHub CLI, Postgres client, Active Storage tooling), sets `DB_HOST=postgres`, and runs `bin/setup --skip-server` as the `postCreateCommand`. You get the same environment as in VS Code.

### Install

```bash
npm install -g @devcontainers/cli
```

### Start the container

From the repo root on your host:

```bash
devcontainer up --workspace-folder .
```

The first run builds the image and prepares the database, which takes a few minutes. Later runs reuse the existing container.

### Open a shell

```bash
devcontainer exec --workspace-folder . bash
```

### Run the app

Inside the container, `rails server` listens only on `localhost`, so the published port can't reach it. Set `BINDING` so it accepts outside connections:

```bash
devcontainer exec --workspace-folder . env BINDING=0.0.0.0 bin/dev
```

Then open:

- App: <http://localhost:4000>
- Mailpit: <http://localhost:8025>

### Run tests and other commands

```bash
devcontainer exec --workspace-folder . bundle exec rspec
devcontainer exec --workspace-folder . bin/rubocop
devcontainer exec --workspace-folder . bin/rails console
```

### Rebuild after changing `.devcontainer/`

```bash
devcontainer up --workspace-folder . --remove-existing-container
```

### Stop

The CLI has no `down` command. Stop the containers with Compose instead (the project name is `wedclub`, from `compose.yaml`):

```bash
docker compose -p wedclub stop      # stop, keep containers
docker compose -p wedclub down      # remove containers (DB volume is kept)
```

## Troubleshooting

- **`localhost:4000` refuses the connection.** The `ports:` entries are missing, or the server was started without `BINDING=0.0.0.0`. Check with `docker compose -p wedclub ps`: the `rails-app` row should list `0.0.0.0:4000->4000/tcp`.
- **The container starts but `/workspaces/wedclub` is empty.** The checkout directory isn't named `wedclub`. See the prerequisites.
- **`could not translate host name "postgres"`.** `DB_HOST` points at the wrong host, or the `postgres` service isn't running. Start it with `docker compose -p wedclub up -d postgres`.
- **Out of disk space during the build.** See [freeing-disk-space.md](freeing-disk-space.md).
