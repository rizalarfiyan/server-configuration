#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
ENV_FILE=.env
DB_FILE=users_database.yml

die() { echo "[ERROR] $*" >&2; exit 1; }
info() { echo "[INFO] $*"; }

ensure_setup() {
  [[ -f "$ENV_FILE" ]] || { cp .env.example "$ENV_FILE"; info "Created $ENV_FILE; set DOMAIN before starting Authelia."; }
  [[ -f "$DB_FILE" ]] || { cp users_database.yml.example "$DB_FILE"; chmod 600 "$DB_FILE"; }

  local key size value temp found
  for key in AUTHELIA_JWT_SECRET AUTHELIA_SESSION_SECRET AUTHELIA_STORAGE_ENCRYPTION_KEY; do
    case "$key" in
      AUTHELIA_STORAGE_ENCRYPTION_KEY) size=32 ;;
      *) size=48 ;;
    esac
    value="$(sed -n "s/^${key}=//p" "$ENV_FILE" | tail -n 1)"
    if [[ -z "$value" ]]; then
      value="$(openssl rand -hex "$size")"
      temp="$(mktemp)"
      found=0
      while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" == "$key="* ]]; then
          if (( found == 0 )); then printf '%s=%s\n' "$key" "$value" >> "$temp"; found=1; fi
        else
          printf '%s\n' "$line" >> "$temp"
        fi
      done < "$ENV_FILE"
      (( found )) || printf '%s=%s\n' "$key" "$value" >> "$temp"
      mv "$temp" "$ENV_FILE"
    fi
  done
}

valid_username() { [[ "$1" =~ ^[a-zA-Z0-9_.-]+$ ]]; }

yaml_quote() {
  local value=${1//\\/\\\\}
  value=${value//\"/\\\"}
  value=${value//$'\n'/ }
  printf '"%s"' "$value"
}

user_exists() { awk -v user="$1" '$0 == "  " user ":" { found=1 } END { exit !found }' "$DB_FILE"; }

hash_password() {
  command -v docker >/dev/null || die 'Docker is required to create the password hash.'
  docker run --rm authelia/authelia:latest authelia crypto hash generate argon2 --password "$1" \
    | sed -n 's/^.*Digest: //p'
}

remove_user_block() {
  local username=$1 output=$2
  awk -v target="  ${username}:" '
    /^  [^ ]/ { if ($0 == target) { skip=1; next } else { skip=0 } }
    !skip { print }
  ' "$DB_FILE" > "$output"
}

write_user() {
  local username=$1 display=$2 password_hash=$3 email=$4 groups=$5 temp group
  temp="$(mktemp)"
  remove_user_block "$username" "$temp"
  if ! grep -q '^users:' "$temp"; then printf 'users:\n' > "$temp"; fi
  # Normalize a blank database to the canonical root mapping.
  if ! grep -q '^  [^ ]' "$temp"; then
    printf 'users:\n' > "$temp"
  fi
  printf '  %s:\n    displayname: %s\n    password: %s\n    email: %s\n    groups:\n' \
    "$username" "$(yaml_quote "$display")" "$(yaml_quote "$password_hash")" "$(yaml_quote "$email")" >> "$temp"
  IFS=',' read -r -a group_list <<< "$groups"
  for group in "${group_list[@]}"; do
    group="${group//[[:space:]]/}"
    [[ -n "$group" ]] && printf '      - %s\n' "$(yaml_quote "$group")" >> "$temp"
  done
  mv "$temp" "$DB_FILE"
  chmod 600 "$DB_FILE"
}

prompt_user() {
  local mode=$1 username display password email groups password_hash
  read -r -p 'Username: ' username
  valid_username "$username" || die 'Use letters, numbers, dot, underscore, or hyphen in usernames.'
  if [[ "$mode" == edit ]] && ! user_exists "$username"; then die "User not found: $username"; fi
  if [[ "$mode" == add ]] && user_exists "$username"; then die "User already exists: $username (use edit)."; fi
  read -r -p 'Display name: ' display
  read -r -s -p 'Password: ' password; printf '\n'
  read -r -p 'Email: ' email
  read -r -p 'Groups [admins]: ' groups; groups=${groups:-admins}
  [[ -n "$display" && -n "$password" && -n "$email" ]] || die 'Display name, password, and email are required.'
  password_hash="$(hash_password "$password")"
  [[ -n "$password_hash" ]] || die 'Authelia did not return a password hash.'
  write_user "$username" "$display" "$password_hash" "$email" "$groups"
  unset password password_hash
  info "User '$username' saved."
}

list_users() {
  awk '
    /^  [^ ]/ { user=$0; sub(/^  /,"",user); sub(/:$/,"",user); name=""; email=""; groups="" }
    /^    displayname:/ { name=$0; sub(/^    displayname: *"?/,"",name); sub(/"?$/,"",name) }
    /^    email:/ { email=$0; sub(/^    email: *"?/,"",email); sub(/"?$/,"",email) }
    /^      - / { group=$0; sub(/^      - *"?/,"",group); sub(/"?$/,"",group); groups=groups (groups?",":"") group }
    /^  [^ ]/ && NR>1 { if (user!="") print user "\t" name "\t" email "\t" groups }
    END { if (user!="") print user "\t" name "\t" email "\t" groups }
  ' "$DB_FILE"
}

ensure_setup
case "${1:-help}" in
  init) prompt_user add ;;
  add|new) prompt_user add ;;
  edit) prompt_user edit ;;
  remove|delete)
    username=${2:-}; valid_username "$username" || die 'Usage: ./command.sh remove USERNAME'
    user_exists "$username" || die "User not found: $username"
    temp="$(mktemp)"; remove_user_block "$username" "$temp"; mv "$temp" "$DB_FILE"; chmod 600 "$DB_FILE"
    info "User '$username' removed."
    ;;
  list) list_users ;;
  *) echo 'Usage: ./command.sh [init|add|edit|remove USERNAME|list]'; exit 2 ;;
esac
