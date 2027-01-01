#!/bin/sh
# Starts anvil on /data, writing a first config there when it has none.
set -e

if ! [ -w /data ] || ! [ -x /data ]; then
  echo "anvil: cannot write to the data folder as user $(id -u):$(id -g). On the Docker host, next to compose.yml, run:" >&2
  echo "  sudo chown -R $(id -u):$(id -g) data" >&2
  exit 1
fi

if ! [ -e /data/anvil.yml ]; then
  cat > /data/anvil.yml <<'YML'
# anvil's config; anvil.example.yml in the anvil repo shows every setting. Courses you start on the web page are
# added here. The address and port are set in .env beside compose.yml, so leave out url and port.
dataDir: .
YML
  echo "anvil: wrote a new config to anvil.yml in the data folder"
fi

exec bun run /app/src/main.ts /data/anvil.yml "$@"
