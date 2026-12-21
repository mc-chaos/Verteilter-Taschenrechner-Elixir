#!/bin/sh
# step-ca-init.sh - create the local step-ca authority for the TLS sidecar.
#
# Idempotent: the first run initialises the CA, later runs only re-export the
# public root certificate. Everything secret stays below secrets/ (gitignored);
# the public root goes to certs/ (gitignored too) so tests can trust it.
#
# Layout (all paths relative to the repository root):
#   secrets/step-ca/config/ca.json        CA config (encrypted keys inside)
#   secrets/step-ca/certs/root_ca.crt     public root certificate
#   secrets/step-ca/secrets/pwd           CA and provisioner password
#   certs/root_ca.crt                    exported copy for clients/tests
#
# The step-ca compose service mounts this directory as /home/step, which is
# exactly the layout the step-ca image expects (CONFIGPATH and PWDPATH).
#
# The leaf profile is 24h lifetime with a 1h minimum; the sidecar renews when
# 8h are left (TLS_RENEW_INTERVAL). Run this script before the first
# `podman-compose up`.

set -eu

repo_root="$(git rev-parse --show-toplevel)"
cd "${repo_root}"

step_image="${STEP_CA_IMAGE:-docker.io/smallstep/step-ca:0.28.1}"
ca_dir="${STEP_CA_DIR:-secrets/step-ca}"
public_dir="${TLS_PUBLIC_DIR:-certs}"
ca_name="${STEP_CA_NAME:-vt-calculator-ca}"
provisioner="${STEP_CA_PROVISIONER:-webui}"

config_file="${ca_dir}/config/ca.json"
password_file="${ca_dir}/secrets/pwd"
root_cert="${ca_dir}/certs/root_ca.crt"
exported_root="${public_dir}/root_ca.crt"

die() {
  printf 'step-ca-init: %s\n' "$*" >&2
  exit 1
}

command -v podman >/dev/null 2>&1 || die "podman is required"
command -v openssl >/dev/null 2>&1 || die "openssl is required"
command -v python3 >/dev/null 2>&1 || die "python3 is required"

umask 077
mkdir -p "${ca_dir}/config" "${ca_dir}/certs" "${ca_dir}/secrets"
chmod 700 "${ca_dir}"

# The public root is mounted into the TLS sidecar, which runs as the nginx
# user (101) and not as the host user: its directory must be traversable and
# the file readable, independently of the umask above.
umask 022
mkdir -p "${public_dir}"
chmod 755 "${public_dir}"

# 1. Password for the CA key and the JWK provisioner. Generated once.
if [ ! -s "${password_file}" ]; then
  openssl rand -base64 32 >"${password_file}"
  chmod 600 "${password_file}"
  printf 'step-ca-init: generated %s\n' "${password_file}"
fi

# 2. Initialise the CA once. The container writes the whole PKI into the
#    mounted directory; --dns names the CA certificate for localhost (host
#    access) and webui (compose DNS).
if [ ! -s "${config_file}" ]; then
  podman run --rm \
    --userns=keep-id \
    -v "${repo_root}/${ca_dir}:/home/step:U" \
    -w /home/step \
    "${step_image}" \
    step ca init \
    --deployment-type standalone \
    --name "${ca_name}" \
    --dns step-ca \
    --dns localhost \
    --address ":9000" \
    --provisioner "${provisioner}" \
    --password-file /home/step/secrets/pwd \
    --provisioner-password-file /home/step/secrets/pwd \
    --acme
  printf 'step-ca-init: initialised CA %s\n' "${ca_name}"
fi

# 3. Enforce the leaf profile: 24h lifetime, 1h minimum. step ca init does not
#    expose these durations, so the config is patched deterministically.
#    step-ca reads the provisioners from authority.provisioners (there is no
#    top-level key); the JWK provisioner gets the same bounds in options.x509,
#    the schema written by `step ca provisioner add --x509-*-dur`. The legacy
#    claims key is kept for older CA versions.
python3 - "${config_file}" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as handle:
    ca = json.load(handle)

claims = {
    "minTLSCertDuration": "1h",
    "defaultTLSCertDuration": "24h",
    "maxTLSCertDuration": "24h",
}
authority = ca.setdefault("authority", {})
authority.setdefault("claims", {}).update(claims)
for provisioner in authority.get("provisioners", []):
    if provisioner.get("type") == "JWK":
        provisioner.setdefault("options", {}).setdefault("x509", {}).update(claims)
        provisioner.setdefault("claims", {}).update(claims)

rendered = json.dumps(ca, indent=2) + "\n"
with open(path, encoding="utf-8") as handle:
    current = handle.read()
if current != rendered:
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(rendered)
PY

# 4. Export the public root. Clients (the sidecar, tests, curl) trust it.
[ -s "${root_cert}" ] || die "missing ${root_cert} after init"
install -m 0644 "${root_cert}" "${exported_root}"

printf 'step-ca-init: root exported to %s\n' "${exported_root}"
printf 'step-ca-init: done (config %s)\n' "${config_file}"
