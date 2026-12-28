#!/bin/sh
# TLS sidecar entrypoint: request the WebUI leaf from the internal step-ca on
# first start, then renew it in the background and reload nginx afterwards.
# POSIX sh: the nginx-unprivileged Alpine image ships no bash.
set -eu

cert_dir="/certs"
cert_file="${cert_dir}/tls.crt"
key_file="${cert_dir}/tls.key"

ca_url="${STEP_CA_URL:-https://step-ca:9000}"
ca_root="${STEP_CA_ROOT:-/step-ca/certs/root_ca.crt}"
provisioner="${STEP_CA_PROVISIONER:-admin}"
provisioner_password_file="${STEP_CA_PROVISIONER_PASSWORD_FILE:-/step-ca/secrets/password}"
common_name="${STEP_CA_COMMON_NAME:-webui}"
not_after="${STEP_CA_NOT_AFTER:-24h}"
renew_before="${STEP_CA_RENEW_BEFORE:-8h}"
renew_interval="${STEP_CA_RENEW_INTERVAL:-3600}"

issue_cert() {
    step ca certificate "$common_name" "$cert_file" "$key_file" \
        --ca-url "$ca_url" \
        --root "$ca_root" \
        --provisioner "$provisioner" \
        --provisioner-password-file "$provisioner_password_file" \
        --san localhost \
        --san webui \
        --not-after "$not_after" \
        --force
}

if [ ! -s "$cert_file" ] || [ ! -s "$key_file" ] ||
    step certificate needs-renewal "$cert_file" --expires-in "$renew_before"; then
    issue_cert
fi

nginx -g 'daemon off;' &
nginx_pid=$!

trap 'kill -TERM "$nginx_pid" 2>/dev/null || true' TERM INT

(
    while sleep "$renew_interval"; do
        if step certificate needs-renewal "$cert_file" --expires-in "$renew_before"; then
            if issue_cert; then
                nginx -s reload
            fi
        fi
    done
) &
renew_pid=$!

wait "$nginx_pid"
status=$?
kill "$renew_pid" 2>/dev/null || true
exit "$status"
