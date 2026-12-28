#!/usr/bin/env python3
"""Print the SPKI pins of the TLS chain served at a URL.

Usage: spki_pins.py <url> <root-ca-file>

Chromium does not read NODE_EXTRA_CA_CERTS - that variable only affects Node.
Playwright (and the Robot Browser library) can still be given the project CA
without disabling certificate checks: ``--ignore-certificate-errors-spki-list``
accepts SHA-256 SPKI hashes and Chromium keeps verifying the chain, against
exactly these public keys.

The hashes are derived from the chain the TLS sidecar presents, and the
handshake is verified against the given root CA first: a wrong or untrusted
chain produces no pins. Nothing is hardcoded, so a rotated CA needs no edit.
"""

import base64
import hashlib
import re
import subprocess
import sys
from urllib.parse import urlsplit


def _openssl(arguments, data):
    try:
        return subprocess.run(
            ["openssl", *arguments],
            input=data,
            capture_output=True,
            check=True,
        ).stdout
    except (OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"spki_pins: openssl failed: {error}")


def main():
    url, ca_file = sys.argv[1], sys.argv[2]
    target = urlsplit(url)
    hostname = target.hostname
    port = target.port or 443

    chain = _openssl(
        [
            "s_client",
            "-connect",
            f"{hostname}:{port}",
            "-servername",
            hostname,
            "-showcerts",
            "-CAfile",
            ca_file,
        ],
        b"",
    ).decode()

    if "Verify return code: 0 (ok)" not in chain:
        sys.exit(f"spki_pins: the served chain does not verify against {ca_file}")

    pins = []
    for pem in re.findall(
        r"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", chain, re.S
    ):
        # Only CA certificates: a leaf pin would change with every renewal.
        details = _openssl(["x509", "-noout", "-text"], pem.encode()).decode()
        if "CA:TRUE" not in details:
            continue
        public_key = _openssl(["x509", "-pubkey", "-noout"], pem.encode())
        spki = _openssl(["pkey", "-pubin", "-outform", "der"], public_key)
        pins.append(base64.b64encode(hashlib.sha256(spki).digest()).decode())

    print(",".join(pins))


if __name__ == "__main__":
    main()
