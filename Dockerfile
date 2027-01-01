# syntax=docker/dockerfile:1

# anvil with the toolchains its courses run on, in the versions CodeCrafters uses. See "Run it in Docker" in README.md.

FROM oven/bun:1.3.11-slim AS deps
WORKDIR /app
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile --production

# Debian with Python, and with git, curl, tar and a C toolchain already in it.
FROM python:3.14-trixie

# Toolchains. To add one, copy it from its official image here (a -trixie variant, so its libraries match) or
# install it with apt-get; to drop one, delete its lines.
COPY --from=rust:1.96-slim-trixie /usr/local/rustup /usr/local/rustup
COPY --from=rust:1.96-slim-trixie /usr/local/cargo /usr/local/cargo
COPY --from=golang:1.27-trixie /usr/local/go /usr/local/go
COPY --from=astral/uv:0.14.0 /uv /uvx /usr/local/bin/
ENV RUSTUP_HOME=/usr/local/rustup \
    PATH=/usr/local/cargo/bin:/usr/local/go/bin:$PATH \
    UV_LINK_MODE=copy

COPY --from=oven/bun:1.3.11-slim /usr/local/bin/bun /usr/local/bin/bun

# The home folder holds the toolchains' caches. It is open to any uid, so compose.yml can run as the owner of ./data.
RUN useradd --uid 1000 --no-create-home --home-dir /home/anvil anvil \
    && mkdir /data && chown anvil:anvil /data \
    && mkdir -m 1777 /home/anvil
ENV HOME=/home/anvil

WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json tsconfig.json ./
COPY docker/entrypoint.sh /usr/local/bin/anvil-entrypoint
COPY src ./src
COPY web ./web

# In a container, 127.0.0.1 is out of reach of a published port. Nothing outside Docker sets this.
ENV ANVIL_LISTEN=0.0.0.0
USER anvil
EXPOSE 4300
ENTRYPOINT ["anvil-entrypoint"]
