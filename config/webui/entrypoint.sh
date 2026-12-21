#!/bin/sh
# entrypoint.sh - issue and renew the TLS leaf for the nginx sidecar, then
# run nginx in the foreground.
#
# Runs unprivileged: as the nginx user (101) by default, or as the host UID
# when podman is started with --userns=keep-id (see podman-compose.yml). The
# step CLI is copied into the image from the step-ca image by
# container/Containerfile.webui because the nginx image does not ship it.
#
# Flow:
#   1. write a minimal step defaults file under /tmp (STEPPATH),
#   2. wait until step-ca answers its health endpoint,
#   3. issue the leaf certificate if the cert volume is empty,
#   4. start `step ca renew --daemon` in the background; every renewal runs
#      `nginx -s reload`,
#   5. exec nginx in the foreground.
#
# All paths and names come from the environment (see config/env-template).
#
# Lives in config/webui/ because services/webui/ belongs to the smith role
# (docs/agents.md); it is operational nginx configuration.

set -eu

: "${CA_URL:?CA_URL is required}"
: "${CA_ROOT:?CA_ROOT is required}"
: "${CERT_NAME:?CERT_NAME is required}"
: "${CERT_SANS:?CERT_SANS is required}"
: "${CERT_FILE:?CERT_FILE is required}"
: "${KEY_FILE:?KEY_FILE is required}"
: "${PROVISIONER:?PROVISIONER is required}"
: "${PROVISIONER_PASSWORD_FILE:?PROVISIONER_PASSWORD_FILE is required}"

# The CA caps one-time-token validity at 1h even though the issued leaf is
# valid for 24h (CA profile) and renewed by the daemon below. The token is
# consumed immediately, so it only has to outlive the issuance request.
cert_ttl="${CERT_TTL:-55m}"
renew_interval="${RENEW_INTERVAL:-8h}"
wait_retries="${CA_WAIT_RETRIES:-60}"
wait_delay="${CA_WAIT_DELAY:-2}"

# step writes its own state below STEPPATH. The root filesystem is read-only;
# /tmp is a tmpfs. defaults.json lets the renew daemon find CA URL and root
# without repeating the flags on every call.
STEPPATH="${STEPPATH:-/tmp/step}"
export STEPPATH
mkdir -p "${STEPPATH}/config"
cat >"${STEPPATH}/config/defaults.json" <<JSON
{"ca-url":"${CA_URL}","root":"${CA_ROOT}"}
JSON

log() {
  printf 'webui-entrypoint: %s\n' "$*" >&2
}

# Wait for the CA. A failing attempt is expected while step-ca starts.
i=0
while ! step ca health --ca-url "${CA_URL}" --root "${CA_ROOT}" >/dev/null 2>&1; do
  i=$((i + 1))
  if [ "${i}" -ge "${wait_retries}" ]; then
    log "step-ca not reachable at ${CA_URL} after ${wait_retries} attempts"
    exit 1
  fi
  sleep "${wait_delay}"
done

# Build the SAN flags without unquoted expansion. `step ca token` knows only
# --san (dns|ip|email|uri); an IP literal is detected as an IP SAN there.
# `step ca certificate --san` and --token are mutually exclusive, so the
# certificate request takes its SANs from the token.
set --
old_ifs="${IFS}"
IFS=','
for san in ${CERT_SANS}; do
  if [ -n "${san}" ]; then
    set -- "$@" --san "${san}"
  fi
done
IFS="${old_ifs}"

if [ ! -s "${CERT_FILE}" ] || [ ! -s "${KEY_FILE}" ]; then
  log "issuing ${CERT_NAME} from ${CA_URL}"
  # step's CLI parser wants every flag before the positional subject.
  token="$(
    step ca token "$@" \
      --ca-url "${CA_URL}" \
      --root "${CA_ROOT}" \
      --provisioner "${PROVISIONER}" \
      --password-file "${PROVISIONER_PASSWORD_FILE}" \
      --not-after "${cert_ttl}" \
      "${CERT_NAME}"
  )"
  # Use a temporary pair and rename, so nginx never sees a half-written file.
  # SANs come from the token (--san and --token are mutually exclusive).
  step ca certificate \
    --token "${token}" \
    --ca-url "${CA_URL}" \
    --root "${CA_ROOT}" \
    "${CERT_NAME}" "${CERT_FILE}.new" "${KEY_FILE}.new"
  chmod 600 "${KEY_FILE}.new"
  mv "${CERT_FILE}.new" "${CERT_FILE}"
  mv "${KEY_FILE}.new" "${KEY_FILE}"
else
  log "using existing certificate ${CERT_FILE}"
fi

# Renew in the background: renew when renew_interval is left, reload nginx
# after each successful renewal. A failed renewal keeps the old certificate
# and nginx running; the daemon retries.
step ca renew --daemon \
  --expires-in "${renew_interval}" \
  --exec "nginx -s reload" \
  "${CERT_FILE}" "${KEY_FILE}" &

exec nginx -g 'daemon off;'
