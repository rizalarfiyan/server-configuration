#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

SSH_DIR="./ssh"
SSH_KEY="$SSH_DIR/id_rsa"
AUTHORIZED_KEYS="$HOME/.ssh/authorized_keys"

mkdir -p "$SSH_DIR" "$HOME/.ssh"
chmod 700 "$SSH_DIR" "$HOME/.ssh"

if [[ ! -f "$SSH_KEY" ]]; then
    echo "[INFO] Generating RSA 4096 key..."
    ssh-keygen -q -t rsa -b 4096 \
        -f "$SSH_KEY" -N "" -C "ttyd@docker-host"
else
    echo "[SKIP] SSH private key already exists."
fi

if [[ ! -f "$SSH_KEY.pub" ]]; then
    echo "[INFO] Restoring public key..."
    ssh-keygen -y -f "$SSH_KEY" > "$SSH_KEY.pub"
fi

touch "$AUTHORIZED_KEYS"
chmod 600 "$AUTHORIZED_KEYS"

if grep -qxF "$(cat "$SSH_KEY.pub")" "$AUTHORIZED_KEYS"; then
    echo "[SKIP] SSH key already authorized."
else
    echo "[INFO] Registering SSH public key..."
    cat "$SSH_KEY.pub" >> "$AUTHORIZED_KEYS"
fi

echo "[INFO] Registering SSH host keys..."

sudo awk '{print "docker-host " $1 " " $2}' \
    /etc/ssh/ssh_host_*_key.pub > "$SSH_DIR/known_hosts"

echo "[INFO] Setting file permissions..."

chmod 600 "$SSH_KEY" "$SSH_DIR/config"
chmod 644 "$SSH_KEY.pub" "$SSH_DIR/known_hosts"

echo "[OK] SSH setup completed."

