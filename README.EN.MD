# Install ReSIDE

[RU](README.RU.MD) · [EN](README.EN.MD) · [TR](README.TR.MD)

[ReSIDE v0.0.3](https://github.com/requorum/reside/releases/tag/v0.0.3)

[![Latest release downloads](https://img.shields.io/github/downloads/requorum/reside/latest/total)](https://github.com/requorum/reside/releases/latest)

ReSIDE Server runs in Docker on your VPS. Use the hosted browser dashboard. The container contains a single executable and no website.

## Prepare

Sign in to [your account](https://lk.re-side.dev) with Discord. Obtain hero slots and your account UUID. Use a fresh Debian 12/13 or Ubuntu 24.04 AMD64 VPS with sudo. For HTTPS assign a public IPv4 directly to the host. Allow inbound TCP 80 and 443. Block external access to 8080.

## One-command installation

It downloads a root installer. Review install.sh and nginx-ip.sh first. Have your UUID, public IP and ACME email ready. Running the HTTPS installer accepts the Let’s Encrypt terms.

```bash
f=$(mktemp) && wget -qO "$f" https://raw.githubusercontent.com/requorum/reside/main/install.sh && sudo bash "$f" --https
```

## Install from the release archive

Use this method to load the image from the release archive. Install Docker Engine, Compose v2 and the GitHub CLI first.

```bash
gh repo clone requorum/reside reside-install && cd reside-install
gh release download v0.0.3 -R requorum/reside -p reside-docker-amd64.tar.gz
sudo bash install.sh --archive reside-docker-amd64.tar.gz
sudo bash nginx-ip.sh
```

## Manual setup

Run the downloaded install.sh with --generate-only to create .env and docker-compose.yml. Existing files are preserved. For manual startup install Docker Engine with Compose v2 and obtain the image first.

```bash
sudo bash install.sh --generate-only
sudo sh -c "cd /opt/reside && docker compose config --quiet && docker compose up -d"
```

## Connect

Approve the device in your account. Open the [web client](https://do.re-side.dev) → Servers → Add. Enter a name, https://YOUR_IP and RESIDE_WEB_TOKEN. After activation, keep the installation settings and data together. Never share keys in chat.

```bash
sudo less /opt/reside/.env
sudoedit /opt/reside/.env
sudo sh -c "cd /opt/reside && docker compose up -d --force-recreate"
```

## Certificate renewal

nginx-ip.sh assumes a dedicated IP with no existing sites. It uses HTTP-01, Certbot and a systemd timer. IP certificates last six days. Renewal runs twice daily when due. Keep port 80 reachable. Configure a separate proxy for NAT or IPv6.

```bash
sudo systemctl list-timers reside-renew.timer
sudo /opt/reside-acme/venv/bin/certbot renew --cert-name reside-ip --dry-run
sudo nginx -t
```

## Update and back up

Stop the server before backing up data and .env together to secure storage. Set RESIDE_VERSION to a published version. To roll back, restore the previous version and a compatible backup.

```bash
sudo sh -c 'cd /opt/reside && docker compose stop && umask 077 && tar czf /root/reside-$(date +%Y%m%d-%H%M%S).tgz .env docker-compose.yml data'
sudoedit /opt/reside/.env
sudo sh -c "cd /opt/reside && docker compose pull && docker compose up -d"
```

## Troubleshooting

A root 404 is expected. For 401 check the token. For 502 check container health and device approval. For TLS errors check the IP, ports and timer. MCP defaults to off. RESIDE_MCP_ENABLED=true enables Bearer-authenticated /mcp. RESIDE_MCP_ALLOW_CONTROL=true enables changes. The web token also grants normal API access. Include the version, steps and sanitized logs in bug reports.

```bash
sudo sh -c "cd /opt/reside && docker compose ps && docker compose logs --tail 40"
sudo journalctl -u reside-renew.service -n 20
```

Use `--version X.Y.Z` to select the release when creating a new installation. For an existing installation, change `RESIDE_VERSION` in `.env` explicitly. Archive installation uses only the local image and stops if its tag differs from the Compose configuration.

## Environment variables

The installer creates `/opt/reside/.env`. After editing it, run `sudo docker compose up -d` from `/opt/reside`. For an existing installation, use the Compose template from this version and preserve custom ports and volumes. For native binaries, export variables to the process environment.

| Variable | Default | Purpose |
|---|---|---|
| `RESIDE_VERSION` | `0.0.3` | Image tag. Read by Compose. |
| `RESIDE_WEB_TOKEN` | — | Server access token. MCP requires at least 32 visible ASCII characters. |
| `RESIDE_MCP_ENABLED` | `false` | Enables MCP diagnostics and queries. |
| `RESIDE_MCP_ALLOW_CONTROL` | `false` | Allows MCP to change settings and manage accounts. Requires MCP_ENABLED. |
| `RESIDE_HEALTH_KEY` | — | A separate non-empty key enables System Health. |
| `RESIDE_CORS_ORIGINS` | — | Comma-separated extra browser origins. Include scheme and port, such as `https://panel.example:8443`. Bare IPs use HTTPS. Specify `http://` explicitly for HTTP. Requires `RESIDE_WEB_TOKEN`. |
| `RESIDE_LOG_ARCHIVE` | `false` | Enables the rotating log archive. |
| `RESIDE_SIDE_STORAGE` | `false` | Enables sys.side storage. An existing database requires this mode. |
| `RESIDE_SECRET_KEY` | — | External encryption key, 32 bytes encoded as Base64. Omit to use the local key. Keep it stable for existing data. |
| `RESIDE_DATA_DIR` | `/data` | Container data directory. A custom path requires a matching volume. |
| `RESIDE_DEVICE_FILE` | `/data/reside-device.bin` | Device activation file. |
| `RESIDE_TLS_TERMINATED` | `1` | HTTPS ends at the reverse proxy. The installer configures this. |
| `RESIDE_TRUSTED_PROXY_IPS` | — | Comma-separated trusted reverse proxy IP addresses. |
| `RESIDE_ALLOW_INSECURE_LAN` | `0` | Set to 1 to allow insecure HTTP on a trusted LAN. |
| `RESIDE_VERBOSE_LOG` | — | Any set value enables verbose logging. Unset it to disable. |
| `RESIDE_UI_SELECTED_PUBLICATION_INTERVAL_MS` | `50` | Selected account publication interval, ms. |
| `RESIDE_UI_FLEET_PUBLICATION_INTERVAL_MS` | `250` | Fleet publication interval, ms. |
| `RESIDE_UI_ACCOUNTS_PUBLICATION_INTERVAL_MS` | `500` | Account list publication interval, ms. |
| `RESIDE_V2_DETAIL_BATCH_INTERVAL_MS` | `33` | Detailed map batch interval, ms. |
| `RESIDE_V2_SUMMARY_BATCH_INTERVAL_MS` | `500` | Summary batch interval, ms. |
| `RESIDE_V2_FLEET_BATCH_INTERVAL_MS` | `33` | Fleet batch interval, ms. |
| `RESIDE_V2_BATCH_MAX_OPERATIONS` | `128` | Operation limit for a map delta. |
| `RESIDE_V2_BATCH_MAX_BYTES` | `524288` | Size limit for a map delta, bytes. |

## Client and browser extension

The Windows desktop client [`reside-client.exe`](https://github.com/requorum/reside/releases/latest/download/reside-client.exe) requires a license. Use [`reside-remote.exe`](https://github.com/requorum/reside/releases/latest/download/reside-remote.exe) on Windows only for CAPTCHAs. Enter your server address and access token.

If you need the browser extension, download and extract [`browser-extension.zip`](https://github.com/requorum/reside/releases/latest/download/browser-extension.zip), open the browser extensions page and load the extracted folder in developer mode.

## Configure with MCP

Connect an MCP-compatible agent to inspect server and account status, read diagnostic logs, and help configure modules, conditions and schedules.

1. Set `RESIDE_MCP_ENABLED=true` in `.env`. MCP is disabled by default.
2. Use a `RESIDE_WEB_TOKEN` of at least 32 visible ASCII characters and recreate the container with `sudo docker compose up -d`.
3. Give the agent the HTTP MCP endpoint `https://YOUR_SERVER/mcp`. Configure `Authorization: Bearer <token>` through the agent's secret store.
4. Keep `RESIDE_MCP_ALLOW_CONTROL=false` for diagnostics. Set it to `true` when a trusted agent should apply settings or manage accounts.

The web token also grants access to the regular API. For a third-party agent, restrict access to `POST /mcp` in your reverse proxy and inject the token there.

## Run locally without Docker

Put the launcher and release binary in the same folder. On Windows, run `start-server.bat` beside `reside-server.exe`. On Linux, put `start-server.sh` beside `reside-server`, run `chmod +x reside-server start-server.sh`, then run `./start-server.sh`.

The server listens on `http://127.0.0.1:8080`. For MCP on Windows, set `RESIDE_WEB_TOKEN` in your terminal and run `start-server-mcp.bat` from it. On Linux, set the token and `RESIDE_MCP_ENABLED=true` in the environment. Use the UUID from the account portal for first activation.
