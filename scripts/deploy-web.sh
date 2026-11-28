#!/usr/bin/env bash
# Build the Flutter web app and put it live on the VPS (D-046). Run from the app repo root in
# Git Bash:
#
#   bash scripts/deploy-web.sh <ssh-user>@<server-ip> [uat|prod]
#
# The server must serve REMOTE_DIR on the web domain (app.daftar.sugas-aitech.in) with HTTPS:
#   - the UAT VPS uses nginx: docs/deploy/WEB_ON_NGINX.md, REMOTE_DIR=/var/www/daftar-web
#   - the daftar-api deploy kit's Caddy serves /opt/daftar/web (the default below)
# Uploading a new build needs no restart; files are never cached, so judges get it at once.
#
#   REMOTE_DIR=/var/www/daftar-web bash scripts/deploy-web.sh root@<server-ip>
set -euo pipefail

TARGET=${1:?usage: deploy-web.sh user@host [uat|prod]}
ENV_NAME=${2:-uat}
ENV_FILE="apps/mobile/env/${ENV_NAME}.json"
REMOTE_DIR="${REMOTE_DIR:-/opt/daftar/web}"

[ -f "$ENV_FILE" ] || { echo "Missing $ENV_FILE (copy ${ENV_NAME}.example.json and fill it)"; exit 1; }

echo "==> Building the web app with $ENV_FILE"
(cd apps/mobile && flutter build web --release --dart-define-from-file="env/${ENV_NAME}.json")

echo "==> Uploading to $TARGET:$REMOTE_DIR"
TGZ="$(mktemp -d)/daftar-web.tgz"
tar -czf "$TGZ" -C apps/mobile/build/web .
scp -q "$TGZ" "$TARGET:/tmp/daftar-web.tgz"
rm -f "$TGZ"
# Unpack beside the live folder, then swap, so nobody loads a half-copied build.
ssh "$TARGET" "set -e; sudo mkdir -p $REMOTE_DIR && sudo chown \$(id -un) $REMOTE_DIR && \
  rm -rf $REMOTE_DIR.new && mkdir $REMOTE_DIR.new && tar -xzf /tmp/daftar-web.tgz -C $REMOTE_DIR.new && \
  rm /tmp/daftar-web.tgz && rm -rf $REMOTE_DIR.old && \
  mv $REMOTE_DIR $REMOTE_DIR.old && mv $REMOTE_DIR.new $REMOTE_DIR && rm -rf $REMOTE_DIR.old"

WEB_URL=$(sed -n 's/.*"WEB_BASE_URL": *"\([^"]*\)".*/\1/p' "$ENV_FILE")
echo "==> Checking ${WEB_URL:-the web domain}"
if [ -n "$WEB_URL" ] && curl -fsS -o /dev/null "$WEB_URL/" && curl -fsS -o /dev/null "$WEB_URL/privacy.html"; then
  echo "Live: $WEB_URL  (privacy: $WEB_URL/privacy.html)"
else
  echo "Uploaded. If the site doesn't load yet: DNS for the web domain must point at the server,"
  echo "and its web server must serve $REMOTE_DIR there (docs/deploy/WEB_ON_NGINX.md)."
fi
