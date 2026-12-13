# Reads /config/secrets.env without running it as shell code: only KEY=value lines with the known keys and
# letters/digits as value are taken. Sourced by the entrypoint and by `backup` (both run as root).
SECRETS_FILE=/config/secrets.env
read_secrets() {
  local line key val
  while IFS= read -r line || [ -n "$line" ]; do
    [[ "$line" =~ ^(POSTGRES_PASSWORD|APP_DB_PASSWORD|APP_SECRET)=([A-Za-z0-9]{16,})$ ]] || continue
    key="${BASH_REMATCH[1]}"; val="${BASH_REMATCH[2]}"
    printf -v "$key" '%s' "$val"
  done < "$SECRETS_FILE"
}
