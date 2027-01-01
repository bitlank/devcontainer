# devcontainer

Base devcontainer image + launcher scripts, published to GHCR and GitHub Releases.

## Layout

- `src/Dockerfile` — base image (`ghcr.io/bitlank/devcontainer:latest`): Debian (latest), Node 22, Python + uv, Docker CLI, Claude Code, Codex, Cursor Agent CLI, OpenCode, Pi. Lean `dev` user (UID 1000 + sudo); starts as root via entrypoint.
- `src/defaults/` — agent default configs baked into the image (`/usr/share/devcontainer/defaults/`). System policy at build time: Codex → `/etc/codex`, Claude → `/etc/claude-code`, OpenCode → `/etc/opencode`. Cursor and Pi have no `/etc` path; entrypoint seed-if-missing copies `cursor/cli-config.json` (yolo), trusts `/workspace` via `projects/workspace/.workspace-trusted`, and copies `pi/settings.json` (project trust always) when absent.
- `src/dev-entrypoint.sh` — remaps `dev` to `HOST_UID`/`HOST_GID` (groupmod only when GID free), `chown -xdev` on `/home/dev`, seeds missing home-only defaults, then `exec runuser -u dev`.
- `src/devcontainer.sh` — launcher that runs the image with a Docker-in-Docker sidecar. **Source of truth for the launcher.** Passes `HOST_UID`/`HOST_GID` from the host.
- `dev.sh` — thin bootstrap users curl into their project; downloads the latest `devcontainer.sh` release into `.dev/devcontainer.sh` and execs it.
- `.github/workflows/publish.yaml` — on tag `v*`: builds `src/` for linux/amd64+arm64, pushes to ghcr.io, attaches `src/devcontainer.sh` + `dev.sh` as release assets.
- `.github/workflows/nightly.yaml` — daily cron + `workflow_dispatch`: no-cache rebuild of `src/` for linux/amd64+arm64, pushes `:latest` and a UTC date tag (`YYYY-MM-DD`) to ghcr.io. Does not create a GitHub Release. No local build/test pipeline.
- `README.md` — user-facing docs for `.dev/` project customization (volumes/ports/env/Dockerfile). Read it before changing user-facing behavior.

## Editing rules

- **Never edit `.dev/devcontainer.sh`** — it's a downloaded copy that gets overwritten from the latest release. Edit `src/devcontainer.sh` instead.
- The rest of `.dev/` in this repo is transient dogfood state (this repo also uses its own devcontainer); treat as gitignored scratch.

## dind sidecar

Launcher lazily starts a shared `devcontainer-dind` container (volume `devcontainer-dind-storage`) and tears it down when the last `dev-*` container exits. Cold start backgrounds `docker system prune -af --filter "until=24h"` then `docker volume prune -af` (kept separate — Docker rejects `until=…` combined with `--volumes`).
