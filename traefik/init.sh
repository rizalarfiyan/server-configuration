#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

ACME_DIR="./letsencrypt"
ACME_FILE="$ACME_DIR/acme.json"

if [[ ! -d "$ACME_DIR" ]]; then
    echo "[INFO] Creating Let's Encrypt directory..."
    mkdir -p "$ACME_DIR"
else
    echo "[SKIP] Let's Encrypt directory already exists."
fi

if [[ ! -f "$ACME_FILE" ]]; then
    echo "[INFO] Creating ACME storage file..."
    touch "$ACME_FILE"
else
    echo "[SKIP] ACME storage file already exists."
fi

echo "[INFO] Setting file permissions..."

chmod 700 "$ACME_DIR"
chmod 600 "$ACME_FILE"

echo "[OK] Let's Encrypt setup completed."
