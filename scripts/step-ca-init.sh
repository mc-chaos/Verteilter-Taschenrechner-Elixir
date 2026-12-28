#!/usr/bin/env bash
# Linting: shellcheck -x scripts/step-ca-init.sh
# Testing: bash -n scripts/step-ca-init.sh; --help; mit podman ausfuehren
# Frameworks: bash, podman, smallstep/step-cli image
#
# Initializes the internal step-ca PKI for compose (secrets/step-ca, git-
# ignored) and exports the dev trust anchor certs/root_ca.crt (also ignored).
# Uses the standalone deployment type and a JWK provisioner named "admin".
# The generated password is stored 0600 in secrets/step-ca/secrets/password;
# only that file and certs/root_ca.crt are mounted individually read-only into
# the unprivileged webui sidecar (which maps its UID 101 via keep-id).
#
# Safe to re-run: an existing PKI is never removed; its permissions are
# repaired and its root is re-exported.
set -euo pipefail
umask 077

readonly PROG="${0##*/}"
readonly STEP_CLI_IMAGE="docker.io/smallstep/step-cli:0.31.0@sha256:107e8497646c0e7c06cc5b6fd6fa13b5d2001909df6d7da3706b8541ed42bddf"
readonly CA_NAME="Verteilter Taschenrechner Dev CA"
readonly PROVISIONER="admin"

usage() {
  cat <<EOF
Usage: $PROG [--help]

Initialize an internal step-ca PKI in secrets/step-ca and export its root
certificate to certs/root_ca.crt. Requires podman and the pinned step-cli
image ($STEP_CLI_IMAGE).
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

command -v podman > /dev/null 2>&1 || die "podman not found"

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd -- "$script_dir/.." && pwd -P)"
pki_dir="${STEP_CA_PKI_DIR:-$repo_root/secrets/step-ca}"
certs_dir="${STEP_CA_EXPORT_DIR:-$repo_root/certs}"
password_file="$pki_dir/secrets/password"
ca_config="$pki_dir/config/ca.json"
root_cert="$pki_dir/certs/root_ca.crt"

export_root() {
  [ -s "$root_cert" ] || die "root certificate missing: $root_cert"
  # Public trust anchor: readable by clients; private keys stay in secrets/.
  chmod 0644 -- "$root_cert"
  mkdir -p -- "$certs_dir"
  cp -- "$root_cert" "$certs_dir/root_ca.crt"
  chmod 0644 -- "$certs_dir/root_ca.crt"
  printf 'Exported root certificate: %s\n' "$certs_dir/root_ca.crt"
}

harden_permissions() {
  if [ -d "$pki_dir" ]; then
    chmod 0700 -- "$pki_dir"
  fi
  local dir
  for dir in config certs secrets db templates; do
    if [ -d "$pki_dir/$dir" ]; then
      chmod 0700 -- "$pki_dir/$dir"
    fi
  done
  if [ -d "$pki_dir/config" ]; then
    find "$pki_dir/config" -type f -exec chmod 0600 -- {} +
  fi
  if [ -d "$pki_dir/db" ]; then
    find "$pki_dir/db" -type f -exec chmod 0600 -- {} +
  fi
  if [ -d "$pki_dir/secrets" ]; then
    find "$pki_dir/secrets" -type f -exec chmod 0600 -- {} +
  fi
  if [ -f "$root_cert" ]; then
    chmod 0644 -- "$root_cert"
  fi
  if [ -f "$password_file" ]; then
    chmod 0600 -- "$password_file"
  fi
}

if [ -f "$ca_config" ]; then
  printf 'PKI already initialized in %s; repairing permissions and re-exporting root.\n' "$pki_dir" >&2
  harden_permissions
  export_root
  exit 0
fi

if ! podman image exists "$STEP_CLI_IMAGE" > /dev/null 2>&1; then
  printf 'Pulling %s ...\n' "$STEP_CLI_IMAGE" >&2
  podman pull "$STEP_CLI_IMAGE"
fi

mkdir -p -- "$pki_dir/config" "$pki_dir/certs" "$pki_dir/secrets"
chmod 0700 -- "$pki_dir" "$pki_dir/config" "$pki_dir/certs" "$pki_dir/secrets"

if [ ! -s "$password_file" ]; then
  ca_pw="$(dd if=/dev/urandom bs=24 count=1 2> /dev/null | base64 | tr -d '\n')"
  [ -n "$ca_pw" ] || die "could not generate a password for the CA"
  (umask 077; printf '%s\n' "$ca_pw" > "$password_file")
  unset ca_pw
fi
chmod 0600 -- "$password_file"

printf 'Initializing step-ca PKI in %s ...\n' "$pki_dir" >&2

podman run --rm \
  --userns keep-id \
  -v "$pki_dir:/home/step:z" \
  --entrypoint /usr/local/bin/step \
  "$STEP_CLI_IMAGE" ca init \
  --deployment-type standalone \
  --name "$CA_NAME" \
  --dns step-ca \
  --dns localhost \
  --address ":9000" \
  --provisioner "$PROVISIONER" \
  --password-file /home/step/secrets/password \
  --provisioner-password-file /home/step/secrets/password \
  --with-ca-url https://step-ca:9000

harden_permissions
export_root
printf 'step-ca PKI ready in %s.\n' "$pki_dir" >&2
