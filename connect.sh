#!/usr/bin/env bash
# Configure an existing HyperiumOS system to pull signed updates from this repository.
set -euo pipefail

SERVER_URL="${1:-https://futurelordisbadatcoding.github.io/HyperiumOS-Updates}"
SERVER_URL="${SERVER_URL%/}"
CHANNEL="stable"

if [[ ! "${SERVER_URL}" =~ ^https?://[A-Za-z0-9._:/-]+$ ]]; then
    echo "ERROR: invalid update server URL: ${SERVER_URL}" >&2
    exit 2
fi

if [ "$(id -u)" -ne 0 ]; then
    if [ -f "$0" ]; then
        exec sudo bash "$0" "$@"
    fi
    echo "Run with sudo: curl -fsSL ${SERVER_URL}/connect.sh | sudo bash" >&2
    exit 1
fi

mkdir -p /usr/share/keyrings /etc/hyperiumos /etc/apt/sources.list.d
curl -fsSL "${SERVER_URL}/hyperiumos-archive-keyring.gpg" \
    -o /usr/share/keyrings/hyperiumos-archive-keyring.gpg
chmod 0644 /usr/share/keyrings/hyperiumos-archive-keyring.gpg

printf 'UPDATE_SERVER_URL=%s\nUPDATE_CHANNEL=%s\n' "${SERVER_URL}" "${CHANNEL}" \
    > /etc/hyperiumos/updater.conf
chmod 0644 /etc/hyperiumos/updater.conf

printf '# Managed by HyperiumOS Update Server\ndeb [signed-by=/usr/share/keyrings/hyperiumos-archive-keyring.gpg] %s/apt %s main\n' \
    "${SERVER_URL}" "${CHANNEL}" > /etc/apt/sources.list.d/hyperiumos.list
chmod 0644 /etc/apt/sources.list.d/hyperiumos.list

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y hyperiumos-updater hyperiumos-sysmon hyperiumos-branding

if command -v systemctl >/dev/null 2>&1; then
    systemctl daemon-reload || true
    systemctl enable --now hyperiumos-system-update.timer >/dev/null 2>&1 || true
fi

echo "HyperiumOS updated and connected to ${SERVER_URL} (${CHANNEL})."
