#!/usr/bin/env bash
# Linting: shellcheck -x scripts/rauthy-bootstrap.sh
# Testing: bash -n scripts/rauthy-bootstrap.sh; --help; run in rauthy-init
# Frameworks: bash, psql (postgres:16-alpine)
#
# One-shot Rauthy bootstrap for the compose stack:
#   1. creates (idempotently) Rauthy's PostgreSQL role and database;
#   2. renders roles.json, users.json and clients.json for Rauthy 0.38.4's
#      first-boot bootstrap into the bootstrap volume (RAUTHY_BOOTSTRAP_DIR).
#
# All secret values come from the environment; nothing is committed. Values
# that would need JSON escaping (double quote, backslash, control characters)
# are rejected instead of silently mangled. The redirect URI must match the
# configured public origin (WEBUI_SCHEME, WEBUI_PORT), never a literal port.
set -euo pipefail

readonly PROG="${0##*/}"

usage() {
  cat <<EOF
Usage: $PROG [--help]

Creates Rauthy's database role/database and renders the first-boot bootstrap
JSON files (roles.json, users.json, clients.json) into RAUTHY_BOOTSTRAP_DIR.
Reads all values from the environment (see config/env-template).
EOF
}

die() {
  printf '%s: %s\n' "$PROG" "$*" >&2
  exit 1
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    *)
      die "unknown argument: $1 (see --help)"
      ;;
  esac
done

bootstrap_dir="${RAUTHY_BOOTSTRAP_DIR:-/app/bootstrap}"
rauthy_user="${RAUTHY_DATABASE_USER:-rauthy}"
rauthy_pw="${RAUTHY_DATABASE_PASSWORD:-replace-me}"
rauthy_db="${RAUTHY_DATABASE_NAME:-rauthy}"
client_id="${RAUTHY_CLIENT_ID:-verteilter-taschenrechner}"
client_secret="${RAUTHY_CLIENT_SECRET:-replace-me}"
test_client_id="${RAUTHY_TEST_CLIENT_ID:-verteilter-taschenrechner-test}"
test_user_email="${RAUTHY_TEST_USER_EMAIL:-test@example.invalid}"
test_user_password="${RAUTHY_TEST_USER_PASSWORD:-replace-me}"
webui_scheme="${WEBUI_SCHEME:-https}"
webui_port="${WEBUI_PORT:-8120}"
phx_host="${PHX_HOST:-localhost}"
origin="${webui_scheme}://${phx_host}:${webui_port}"
redirect_uri="${RAUTHY_REDIRECT_URI:-${origin}/auth/callback}"

require_json_safe() {
  local name="$1" value="$2"
  [ -n "$value" ] || die "$name must not be empty"
  case "$value" in
    *'"'* | *\\* | *$'\n'* | *$'\r'* | *$'\t'*)
      die "$name contains a character that needs JSON escaping"
      ;;
  esac
  if [[ "$value" =~ [[:cntrl:]] ]]; then
    die "$name contains a control character"
  fi
}

require_json_safe "RAUTHY_DATABASE_USER" "$rauthy_user"
require_json_safe "RAUTHY_DATABASE_PASSWORD" "$rauthy_pw"
require_json_safe "RAUTHY_DATABASE_NAME" "$rauthy_db"
require_json_safe "RAUTHY_CLIENT_ID" "$client_id"
require_json_safe "RAUTHY_CLIENT_SECRET" "$client_secret"
require_json_safe "RAUTHY_TEST_CLIENT_ID" "$test_client_id"
require_json_safe "RAUTHY_TEST_USER_EMAIL" "$test_user_email"
require_json_safe "RAUTHY_TEST_USER_PASSWORD" "$test_user_password"
require_json_safe "RAUTHY_REDIRECT_URI" "$redirect_uri"

# Rauthy validates confidential client secrets as exactly 64 alphanumeric
# characters (SECRET_LEN_CLIENTS in the Rauthy source).
[[ "$client_secret" =~ ^[A-Za-z0-9]{64}$ ]] ||
  die "RAUTHY_CLIENT_SECRET must be exactly 64 alphanumeric characters"

[[ "$rauthy_user" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] ||
  die "invalid Rauthy database role: $rauthy_user"
[[ "$rauthy_db" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] ||
  die "invalid Rauthy database name: $rauthy_db"

case "$redirect_uri" in
  "${webui_scheme}://localhost:${webui_port}"*) ;;
  *)
    die "redirect URI must start with ${webui_scheme}://localhost:${webui_port}: $redirect_uri"
    ;;
esac

command -v psql > /dev/null 2>&1 || die "psql not found"

PGHOST="${PGHOST:-db}" PGPORT="${PGPORT:-5432}" \
  psql --no-psqlrc --set=ON_ERROR_STOP=1 --dbname=postgres \
  --set=rauthy_user="$rauthy_user" \
  --set=rauthy_pw="$rauthy_pw" \
  --set=rauthy_db="$rauthy_db" <<'SQL'
SELECT format('CREATE ROLE %I LOGIN PASSWORD %L', :'rauthy_user', :'rauthy_pw')
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'rauthy_user')
\gexec
SELECT format('ALTER ROLE %I WITH LOGIN PASSWORD %L', :'rauthy_user', :'rauthy_pw')
\gexec
SELECT format('CREATE DATABASE %I OWNER %I', :'rauthy_db', :'rauthy_user')
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = :'rauthy_db')
\gexec
SELECT format('ALTER DATABASE %I OWNER TO %I', :'rauthy_db', :'rauthy_user')
\gexec
SQL

printf 'Rauthy database role and database are ready.\n' >&2

mkdir -p -- "$bootstrap_dir"

write_file() {
  local name="$1" tmp
  tmp="$(mktemp "${bootstrap_dir}/.${name}.XXXXXX")"
  cat > "$tmp"
  chmod 0644 -- "$tmp"
  mv -- "$tmp" "${bootstrap_dir}/${name}"
}

write_file roles.json <<'EOF'
[
  {"name": "admin"},
  {"name": "user"}
]
EOF

write_file users.json <<EOF
[
  {
    "email": "${test_user_email}",
    "given_name": "Test",
    "family_name": "User",
    "password": {"Plain": "${test_user_password}"},
    "roles": ["user"],
    "enabled": true,
    "email_verified": true
  }
]
EOF

write_file clients.json <<EOF
[
  {
    "id": "${client_id}",
    "name": "Verteilter Taschenrechner",
    "secret": {"Plain": "${client_secret}"},
    "redirect_uris": ["${redirect_uri}"],
    "post_logout_redirect_uris": ["${origin}/"],
    "allowed_origins": ["${origin}"],
    "enabled": true,
    "flows_enabled": ["authorization_code", "refresh_token"],
    "challenges": ["S256"],
    "access_token_alg": "EdDSA",
    "id_token_alg": "EdDSA",
    "auth_code_lifetime": 60,
    "access_token_lifetime": 1800,
    "scopes": ["openid", "profile", "email"],
    "default_scopes": ["openid", "profile", "email"],
    "force_mfa": false
  },
  {
    "id": "${test_client_id}",
    "name": "Verteilter Taschenrechner Test",
    "redirect_uris": ["${redirect_uri}"],
    "post_logout_redirect_uris": ["${origin}/"],
    "allowed_origins": ["${origin}"],
    "enabled": true,
    "flows_enabled": ["authorization_code", "refresh_token"],
    "challenges": ["S256"],
    "access_token_alg": "EdDSA",
    "id_token_alg": "EdDSA",
    "auth_code_lifetime": 60,
    "access_token_lifetime": 1800,
    "scopes": ["openid", "profile", "email"],
    "default_scopes": ["openid", "profile", "email"],
    "force_mfa": false
  }
]
EOF

printf 'Rendered Rauthy bootstrap files into %s.\n' "$bootstrap_dir" >&2
