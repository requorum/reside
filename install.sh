#!/usr/bin/env bash
# ReSIDE server for a dedicated Debian or Ubuntu amd64 VPS.
set -Eeuo pipefail
umask 077
die() { echo "$*" >&2; exit 1; }
[[ $EUID == 0 ]] || die 'Run with sudo bash install.sh'
[[ $(uname -m) == x86_64 ]] || die 'Requires amd64'
source /etc/os-release
case "$ID" in debian|ubuntu) ;; *) die 'Requires Debian or Ubuntu';; esac
version=0.0.1
archive=
https=false
generate=false
while (($#)); do
case "$1" in
  --version)
    (($# >= 2)) || die 'Missing version'
    version=${2#v}
    shift 2 ;;
  --archive)
    (($# >= 2)) || die 'Missing archive'
    archive=$(realpath -- "$2")
    [[ -f $archive ]] || die 'Missing archive'
    shift 2 ;;
  --generate-only) generate=true; shift ;;
  --https) https=true; shift ;;
  *) die 'Usage: install.sh [--version X.Y.Z] [--archive PATH] [--https | --generate-only]' ;;
esac
done
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die 'Expected a version X.Y.Z'
if $generate && { $https || [[ -n "$archive" ]]; }; then
  die '--generate-only cannot be combined with --https or --archive'
fi
dir=/opt/reside
[[ ! -L "$dir" ]] || die 'Unexpected symlink'
install -d -m 700 "$dir"
cd "$dir"
exec 9>.install.lock
flock -n 9 || die 'Installer already running'
export DEBIAN_FRONTEND=noninteractive
if [[ ! -s .env ]]; then
  read -rsp 'Account UUID from lk.re-side.dev: ' uuid
  echo
  uuid=${uuid//-/}
  [[ $uuid =~ ^[0-9a-fA-F]{32}$ ]] || die 'Expected a 32-digit hexadecimal UUID'
  secret() { od -An -N32 -tx1 /dev/urandom | tr -d ' \n'; }
  {
    printf 'RESIDE_VERSION=%s\nRESIDE_ACCOUNT_UUID=%s\n' "$version" "$uuid"
    printf 'RESIDE_MACHINE_ID=%s\nRESIDE_WEB_TOKEN=%s\n' "$(secret)" "$(secret)"
    printf 'RESIDE_MCP_ENABLED=false\nRESIDE_MCP_ALLOW_CONTROL=false\n'
    cat <<'ENV_OPTIONS'

# A separate non-empty key enables System Health.
# RESIDE_HEALTH_KEY=

# Enables the rotating log archive.
# RESIDE_LOG_ARCHIVE=false

# Enables sys.side storage. An existing database requires this mode.
# RESIDE_SIDE_STORAGE=false

# External encryption key, 32 bytes encoded as Base64. Omit to use the local key. Keep it stable for existing data.
# RESIDE_SECRET_KEY=

# Container data directory. A custom path requires a matching volume.
# RESIDE_DATA_DIR=/data

# Device activation file.
# RESIDE_DEVICE_FILE=/data/reside-device.bin

# HTTPS ends at the reverse proxy. The installer configures this.
# RESIDE_TLS_TERMINATED=1

# Comma-separated trusted reverse proxy IP addresses.
# RESIDE_TRUSTED_PROXY_IPS=

# Set to 1 to allow insecure HTTP on a trusted LAN.
# RESIDE_ALLOW_INSECURE_LAN=0

# Any set value enables verbose logging. Unset it to disable.
# RESIDE_VERBOSE_LOG=

# Selected account publication interval, ms.
# RESIDE_UI_SELECTED_PUBLICATION_INTERVAL_MS=50

# Fleet publication interval, ms.
# RESIDE_UI_FLEET_PUBLICATION_INTERVAL_MS=250

# Account list publication interval, ms.
# RESIDE_UI_ACCOUNTS_PUBLICATION_INTERVAL_MS=500

# Detailed map batch interval, ms.
# RESIDE_V2_DETAIL_BATCH_INTERVAL_MS=33

# Summary batch interval, ms.
# RESIDE_V2_SUMMARY_BATCH_INTERVAL_MS=500

# Fleet batch interval, ms.
# RESIDE_V2_FLEET_BATCH_INTERVAL_MS=33

# Operation limit for a map delta.
# RESIDE_V2_BATCH_MAX_OPERATIONS=128

# Size limit for a map delta, bytes.
# RESIDE_V2_BATCH_MAX_BYTES=524288

# Additional browser origins, comma-separated. A bare IP uses HTTPS. Requires RESIDE_WEB_TOKEN.
# RESIDE_CORS_ORIGINS=https://panel.example:8443,192.0.2.10
ENV_OPTIONS
  } > .env.new
  mv .env.new .env
fi
chmod 600 .env
if [[ ! -e docker-compose.yml ]]; then
cat > docker-compose.yml.new <<'COMPOSE'
services:
  reside-server:
    image: ghcr.io/requorum/reside:${RESIDE_VERSION:-0.0.1}
    restart: unless-stopped
    user: "10001:10001"
    read_only: true
    security_opt: ["no-new-privileges:true"]
    cap_drop: [ALL]
    tmpfs:
      - /tmp:rw,noexec,nosuid,nodev,size=32m,mode=1777
    ports:
      - "127.0.0.1:8080:8080"
    volumes:
      - ./data:/data
    environment:
      RESIDE_ACCOUNT_UUID: "${RESIDE_ACCOUNT_UUID:-}"
      RESIDE_MACHINE_ID: "${RESIDE_MACHINE_ID:?generate a stable ID with install.sh}"
      RESIDE_WEB_TOKEN: "${RESIDE_WEB_TOKEN:?generate the token with install.sh}"
      RESIDE_TLS_TERMINATED: "${RESIDE_TLS_TERMINATED:-1}"
      RESIDE_MCP_ENABLED: "${RESIDE_MCP_ENABLED:-false}"
      RESIDE_MCP_ALLOW_CONTROL: "${RESIDE_MCP_ALLOW_CONTROL:-false}"
      RESIDE_HEALTH_KEY:
      RESIDE_CORS_ORIGINS:
      RESIDE_LOG_ARCHIVE:
      RESIDE_SIDE_STORAGE:
      RESIDE_SECRET_KEY:
      RESIDE_DATA_DIR: "${RESIDE_DATA_DIR:-/data}"
      RESIDE_DEVICE_FILE: "${RESIDE_DEVICE_FILE:-/data/reside-device.bin}"
      RESIDE_TRUSTED_PROXY_IPS:
      RESIDE_ALLOW_INSECURE_LAN:
      RESIDE_VERBOSE_LOG:
      RESIDE_UI_SELECTED_PUBLICATION_INTERVAL_MS:
      RESIDE_UI_FLEET_PUBLICATION_INTERVAL_MS:
      RESIDE_UI_ACCOUNTS_PUBLICATION_INTERVAL_MS:
      RESIDE_V2_DETAIL_BATCH_INTERVAL_MS:
      RESIDE_V2_SUMMARY_BATCH_INTERVAL_MS:
      RESIDE_V2_FLEET_BATCH_INTERVAL_MS:
      RESIDE_V2_BATCH_MAX_OPERATIONS:
      RESIDE_V2_BATCH_MAX_BYTES:
    logging:
      driver: json-file
      options:
        max-size: "10m"
        max-file: "3"
COMPOSE
mv docker-compose.yml.new docker-compose.yml
fi
if [[ ! -d data ]]; then install -d -o 10001 -g 10001 -m 700 data; fi
echo 'Keep /opt/reside/.env private. To view: sudo less /opt/reside/.env'
if $generate; then exit 0; fi
if ! command -v docker >/dev/null; then
  apt-get update
  apt-get install -y ca-certificates curl
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  chmod 644 /etc/apt/keyrings/docker.asc
  printf 'deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/%s %s stable\n' "$ID" "${UBUNTU_CODENAME:-$VERSION_CODENAME}" >/etc/apt/sources.list.d/reside-docker.list
  chmod 644 /etc/apt/sources.list.d/reside-docker.list
  apt-get update
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin
  systemctl enable --now docker
fi
docker compose version >/dev/null || die 'Install the Docker Compose v2 plugin'
docker compose config --quiet
if [[ -n "$archive" ]]; then
  docker load -i "$archive"
  image=$(docker compose config --images)
  [[ "$image" =~ ^ghcr\.io/requorum/reside:[0-9]+\.[0-9]+\.[0-9]+$ ]] || die 'Unexpected image in Compose configuration'
  docker image inspect "$image" >/dev/null 2>&1 || die "Archive does not contain $image. Check RESIDE_VERSION in .env."
  docker compose up -d --pull never
else
  docker compose up -d --pull missing
fi
sleep 5
docker compose ps
echo 'Approve this device in lk.re-side.dev. Configure HTTPS with nginx-ip.sh.'
if $https; then
  command -v curl >/dev/null || apt-get install -y curl ca-certificates
  curl -fsSL "https://raw.githubusercontent.com/requorum/reside/v$version/nginx-ip.sh" -o "$dir/nginx-ip.sh.new"
  mv "$dir/nginx-ip.sh.new" "$dir/nginx-ip.sh"
  bash "$dir/nginx-ip.sh"
fi
echo 'After activation, remove the UUID from .env. Keep the machine ID and data together.'
