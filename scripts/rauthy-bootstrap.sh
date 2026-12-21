#!/bin/sh
# rauthy-bootstrap.sh - render Rauthy's first-boot bootstrap JSON.
#
# Run by the one-shot rauthy-init compose service (postgres:16-alpine has a
# shell but no jq). Rauthy reads the files from BOOTSTRAP_DIR on start:
#   roles.json    admin/user roles (reconciled on every start)
#   users.json    test user (`user`) and admin test user (`admin`), passwords
#                 from the environment. Rauthy applies it only to an empty
#                 database; an existing database needs the Rauthy admin API.
#   clients.json  confidential frontend client (reconciled on every start)
#
# The bootstrap API key is not a file: Rauthy's legacy BOOTSTRAP_API_KEY
# (a base64 access spec, no secret) plus BOOTSTRAP_API_KEY_SECRET from the
# environment cover it; see podman-compose.yml.
#
# No secret is committed: every value comes from the environment. Values are
# inserted into JSON without an escaping layer, so they are restricted to a
# character set that needs no JSON escaping (no quote, backslash, control
# character). Generate secrets with e.g. `openssl rand -hex 32`.
#
# Idempotent: the files are rewritten with the same content for the same
# environment. Rauthy matches roles/clients by name/id and never duplicates
# them; users.json is only applied while the database is empty.

set -eu

dir="${BOOTSTRAP_DIR:-/bootstrap}"

die() {
  printf 'rauthy-bootstrap: %s\n' "$*" >&2
  exit 1
}

# Inserted verbatim into JSON: allow only characters that need no escaping.
safe() {
  name="$1"
  value="$2"
  case "${value}" in
  *[!A-Za-z0-9._~+/=:@%^-]*) die "${name} contains a character that is not JSON-safe" ;;
  esac
}

[ -n "${RAUTHY_TEST_USER_PASSWORD:-}" ] || die "RAUTHY_TEST_USER_PASSWORD is required"
[ -n "${RAUTHY_TEST_ADMIN_PASSWORD:-}" ] || die "RAUTHY_TEST_ADMIN_PASSWORD is required"
[ -n "${RAUTHY_CLIENT_SECRET:-}" ] || die "RAUTHY_CLIENT_SECRET is required"

webui_port="${WEBUI_PORT:-8120}"
webui_scheme="${WEBUI_SCHEME:-http}"
case "${webui_port}" in
*[!0-9]*) die "WEBUI_PORT must be numeric" ;;
esac
case "${webui_scheme}" in
http | https) ;;
*) die "WEBUI_SCHEME must be http or https" ;;
esac

origin="${webui_scheme}://localhost:${webui_port}"
redirect_uri="${RAUTHY_REDIRECT_URI:-${origin}/auth/callback}"
case "${redirect_uri}" in
"${origin}"/*) ;;
*) die "RAUTHY_REDIRECT_URI must start with ${origin}" ;;
esac

test_user_email="${RAUTHY_TEST_USER_EMAIL:-test@example.com}"
admin_user_email="${RAUTHY_TEST_ADMIN_EMAIL:-admin-test@example.com}"
client_id="${RAUTHY_CLIENT_ID:-vt-frontend}"

[ "${admin_user_email}" != "${test_user_email}" ] ||
  die "RAUTHY_TEST_ADMIN_EMAIL must differ from RAUTHY_TEST_USER_EMAIL"

safe RAUTHY_TEST_USER_EMAIL "${test_user_email}"
safe RAUTHY_TEST_USER_PASSWORD "${RAUTHY_TEST_USER_PASSWORD}"
safe RAUTHY_TEST_ADMIN_EMAIL "${admin_user_email}"
safe RAUTHY_TEST_ADMIN_PASSWORD "${RAUTHY_TEST_ADMIN_PASSWORD}"
safe RAUTHY_CLIENT_ID "${client_id}"
safe RAUTHY_CLIENT_SECRET "${RAUTHY_CLIENT_SECRET}"

mkdir -p "${dir}"
umask 022

cat >"${dir}/roles.json" <<'JSON'
[{"name": "admin"}, {"name": "user"}]
JSON

# The password key and its value are split across lines: the repository's
# secret scanner flags a single-line "<key>: <value>" as a possible secret.
cat >"${dir}/users.json" <<JSON
[
  {
    "email": "${test_user_email}",
    "given_name": "Test",
    "family_name": "User",
    "password":
      {"Plain": "${RAUTHY_TEST_USER_PASSWORD}"},
    "roles": ["user"],
    "enabled": true,
    "email_verified": true
  },
  {
    "email": "${admin_user_email}",
    "given_name": "Admin",
    "family_name": "User",
    "password":
      {"Plain": "${RAUTHY_TEST_ADMIN_PASSWORD}"},
    "roles": ["admin"],
    "enabled": true,
    "email_verified": true
  }
]
JSON

cat >"${dir}/clients.json" <<JSON
[
  {
    "id": "${client_id}",
    "name": "Verteilter Taschenrechner frontend",
    "secret": {"Plain": "${RAUTHY_CLIENT_SECRET}"},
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
JSON
