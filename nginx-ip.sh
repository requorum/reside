#!/usr/bin/env bash
# Dedicated IPv4 VPS. Existing sites and default virtual hosts are left intact.
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo 'Run with sudo'; exit 1; }
source /etc/os-release
case "$ID" in ubuntu|debian) ;; *) echo 'Debian or Ubuntu required'; exit 1;; esac
ip=${1:-}
email=${2:-}
if [[ -z $ip ]]; then read -rp 'Public IPv4: ' ip </dev/tty; fi
if [[ -z $email ]]; then read -rp 'ACME email: ' email </dev/tty; fi
[[ $email =~ ^[^[:space:]@]+@[^[:space:]@]+$ ]] || exit 1
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y python3-venv nginx ca-certificates iproute2
python3 - "$ip" <<'PY'
import ipaddress,sys
ip=ipaddress.IPv4Address(sys.argv[1])
if not ip.is_global or ip.is_multicast:
    sys.exit('Expected public unicast IPv4')
PY
ip -4 -o address show | awk '{print $4}' | cut -d/ -f1 | grep -Fx "$ip" >/dev/null || {
  echo 'The public IP must be assigned directly to this VPS. NAT needs a custom listener.'; exit 1;
}
base=/opt/reside-acme
root=/var/www/reside-acme
conf=/etc/nginx/conf.d/reside-ip.conf
cert=/etc/letsencrypt/live/reside-ip
install -d -m 755 "$root" "$base"
exec 9>"$base/lock"
flock -n 9 || exit 1
if [[ -e "$conf" ]] && ! grep -Fxq "# ReSIDE $ip" "$conf"; then echo 'Existing configuration differs'; exit 1; fi
python3 -m venv "$base/venv"
"$base/venv/bin/pip" install --upgrade 'certbot>=5.4,<7'
nginx -t
if ! nginx -T 2>/dev/null | grep -E '^[[:space:]]*include[[:space:]]+/etc/nginx/conf\.d/\*\.conf[[:space:]]*;' >/dev/null; then
  echo 'Enable include /etc/nginx/conf.d/*.conf; inside the nginx http block first.' >&2
  exit 1
fi
tmp=$(mktemp -d)
trap 'rm -f "$tmp/previous" "$tmp/site"; rmdir "$tmp"' EXIT
if [[ -f $conf ]]; then cp "$conf" "$tmp/previous"; fi
activate() {
  install -m 644 "$tmp/site" "$conf"
  if ! nginx -t || ! systemctl reload nginx; then
    if [[ -f "$tmp/previous" ]]; then cp "$tmp/previous" "$conf"; else rm -f "$conf"; fi
    nginx -t && systemctl reload nginx
    exit 1
  fi
}
systemctl enable --now nginx
cat > "$tmp/site" <<EOF
# ReSIDE $ip
server {
    listen $ip:80;
    server_name $ip;
    location ^~ /.well-known/acme-challenge/ { root $root; }
    location / { return 308 https://$ip\$request_uri; }
}
EOF
if [[ ! -s "$conf" ]]; then activate; fi
"$base/venv/bin/certbot" certonly --non-interactive --agree-tos -m "$email" \
  --preferred-profile shortlived --webroot -w "$root" --ip-address "$ip" --cert-name reside-ip --keep-until-expiring
cat >> "$tmp/site" <<EOF
map \$http_upgrade \$reside_connection {
    default upgrade;
    '' close;
}
server {
    listen $ip:443 ssl;
    server_name $ip;
    ssl_certificate $cert/fullchain.pem;
    ssl_certificate_key $cert/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    client_max_body_size 8m;
    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Host $ip;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection \$reside_connection;
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
        proxy_buffering off;
        access_log off;
    }
}
EOF
activate
cat > /etc/systemd/system/reside-renew.service <<'EOF'
[Unit]
Description=Renew ReSIDE IPv4 certificate
After=network-online.target nginx.service
[Service]
Type=oneshot
ExecStart=/opt/reside-acme/venv/bin/certbot renew --cert-name reside-ip --quiet --deploy-hook "nginx -t && systemctl reload nginx"
EOF
cat > /etc/systemd/system/reside-renew.timer <<'EOF'
[Unit]
Description=Check the ReSIDE certificate twice daily
[Timer]
OnCalendar=*-*-* 00,12:00:00
RandomizedDelaySec=30m
Persistent=true
[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now reside-renew.timer
echo "Server URL: https://$ip"
systemctl list-timers reside-renew.timer --no-pager
