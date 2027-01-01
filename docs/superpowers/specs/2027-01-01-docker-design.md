# Docker image for a homelab

## Intent

Run anvil (web app, git remote and test runner) as one always-on container in a homelab, so the learner can push from
any of their machines, and pushed code runs in the container rather than on the computer they work on. One learner.

## Goals

- `docker compose up -d` in a clone of this repo, then open `http://<homelab>:4300`.
- Rust, Go and Python courses work out of the box; another toolchain is a few lines in the `Dockerfile`.
- Everything worth keeping (config, repos, history, courses) is in one folder on the host; recreating the container
  loses nothing. Dependency caches survive in a named volume.
- Links and clone commands show the address the learner uses (LAN name, reverse proxy or Tailscale).
- amd64 and arm64.

## Non-goals

- A login, several users, or a fresh container per run. Publishing the image to a registry.
- The `docker` course (needs root and namespaces). Hints out of the box (no model command in the image).

## Anti-goals

- anvil outside Docker listening on anything but `127.0.0.1` by default.
- Root, the Docker socket or extra privileges for code that is pushed.

## Approaches

- **One image with the app and the toolchains (chosen by the learner).** Simple; runs share the container.
- One container per run, started by anvil: better isolation, but needs the Docker socket (root on the host) and a
  rewritten runner. Rejected.
- App container plus a runner container: two parts to keep in step, no gain for one user. Rejected.

## Design

Two environment variables, read by `loadConfig`; an empty value counts as unset:

- `ANVIL_LISTEN`: `127.0.0.1` (default) or `0.0.0.0`; anything else is an error, because the push hook calls the app
  on `127.0.0.1`. The image sets `0.0.0.0`.
- `ANVIL_URL`: overrides `url` in `anvil.yml`, same rules. `compose.yml` requires it. The Host and Origin checks are
  unchanged, so any other host name is refused. Listening on `0.0.0.0` without a url prints a warning.

Image: `python:3.14-trixie` (has git, curl, tar, a C toolchain) plus Bun 1.3.11, Rust 1.96, Go 1.27 and uv copied from
their official images: the versions CodeCrafters uses. User `anvil` (uid 1000); the home folder is usable by any uid.

`docker/entrypoint.sh` stops with the fix to run when `/data` is not writable, writes a starter `/data/anvil.yml`
(`dataDir: .`) when there is none, and starts the app.

`compose.yml`: `./data` at `/data`, a `home` volume at `/home/anvil` (cargo, Go and uv caches), an init process to reap
leftover processes, `restart: unless-stopped`, a health check, all capabilities dropped, no new privileges, memory and
process limits. `.env` holds `ANVIL_URL`, and optionally `ANVIL_PORT`, `ANVIL_UID`, `ANVIL_GID`, `ANVIL_MEMORY`.

The README says plainly that there is no login: whoever reaches the port can run code in the container.
