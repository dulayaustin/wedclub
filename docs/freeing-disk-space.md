# Freeing Disk Space

When `bin/kamal build push` (or any Docker command) fails with:

```
error saving credentials: mkdir /home/vscode/.docker: no space left on device
```

the workspace volume is full. This is almost always Docker's build cache and dangling images from prior Kamal builds.

## Diagnose

```bash
df -h                # confirm which filesystem is full
docker system df     # see what Docker is holding
du -sh ~/.cache /tmp 2>/dev/null
```

## Reclaim space

Run in this order, stopping once `df -h` shows healthy free space.

### 1. Prune unused Docker resources

```bash
docker system prune -af --volumes
```

Removes:
- stopped containers
- unused networks
- dangling and unreferenced images
- unused volumes (the `--volumes` flag)

Usually frees the most space, fastest.

### 2. Prune the build cache

```bash
docker builder prune -af
```

Kamal builds produce layered build cache that `system prune` does not always clear. This drops it.

### 3. Clear user caches

```bash
rm -rf ~/.cache/*
```

Safe to delete — gets regenerated on demand by tools like bundler, yarn, etc.

### 4. Clear /tmp

```bash
sudo rm -rf /tmp/*
```

## Verify

```bash
df -h
```

Then retry the failing command:

```bash
bin/kamal build push
```

## If still full

- Check for large files: `sudo du -h -d 1 / 2>/dev/null | sort -hr | head -20`
- In a devcontainer/Codespace, you may need to rebuild the container with a larger disk allocation.
