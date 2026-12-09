#!/bin/sh
# Prepares /config/settings.json and starts transmission-daemon in the foreground.
#
# Environment (compatible with linuxserver/transmission):
#   USER, PASS     web UI credentials, applied on every start
#   PUID, PGID     user/group to run as (default 0 — root, which is what QNAP shares expect)
#   DOWNLOAD_DIR   default download folder, applied only when settings.json is created
#   WATCH_DIR      folder watched for .torrent files, applied only when settings.json is created
set -e

SETTINGS=/config/settings.json
mkdir -p /config

patch_settings() {
    tmp="$(mktemp)"
    jq "$@" "$SETTINGS" > "$tmp"
    mv "$tmp" "$SETTINGS"
}

if [ ! -s "$SETTINGS" ]; then
    echo "Creating $SETTINGS"
    jq -n \
        --arg download "${DOWNLOAD_DIR:-/downloads}" \
        --arg watch "${WATCH_DIR:-}" \
        '{
            "download-dir": $download,
            "incomplete-dir-enabled": false,
            "watch-dir": $watch,
            "watch-dir-enabled": ($watch != "")
        }' > "$SETTINGS"
    mkdir -p "${DOWNLOAD_DIR:-/downloads}" ${WATCH_DIR:+"$WATCH_DIR"}
fi

# Allow the web UI from any address/hostname; access is protected by USER/PASS instead
patch_settings '."rpc-whitelist-enabled" = false | ."rpc-host-whitelist-enabled" = false'

if [ -n "$USER" ] && [ -n "$PASS" ]; then
    # Transmission replaces the plain-text password with its hash on first save
    patch_settings --arg user "$USER" --arg pass "$PASS" \
        '."rpc-authentication-required" = true | ."rpc-username" = $user | ."rpc-password" = $pass'
fi

set -- transmission-daemon --foreground --config-dir /config

if [ "$PUID" != 0 ]; then
    chown -R "$PUID:$PGID" /config
    exec su-exec "$PUID:$PGID" "$@"
fi
exec "$@"
