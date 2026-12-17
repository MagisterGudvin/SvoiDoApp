"""Reproduce the exact Android key and certificate from the owner's random secret."""
import datetime as dt
import hashlib
import os
from pathlib import Path
import re
import sys

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization as ser
from cryptography.hazmat.primitives.asymmetric import ec


def identity(seed):
    if not re.fullmatch(r"[a-zA-Z0-9]{64}", seed) or len(set(seed)) < 16:
        raise SystemExit("Use 64 random alphanumeric characters in SVOIDO_SIGNING_SEED")
    # These parameters and the certificate encoding are permanent. Android
    # compares the full certificate, including its self-signature, on upgrade.
    raw = hashlib.scrypt(seed.encode("ascii"), salt=b"app.svoido.android/signing/v1",
                         n=2**17, r=8, p=1, maxmem=256 << 20, dklen=32)
    key = ec.derive_private_key(int.from_bytes(raw, "big"), ec.SECP256R1())
    name = x509.Name([x509.NameAttribute(x509.NameOID.COMMON_NAME, "SvoiDo Android")])
    cert = (x509.CertificateBuilder().subject_name(name).issuer_name(name)
            .public_key(key.public_key()).serial_number(27)
            .not_valid_before(dt.datetime(2025, 1, 1, tzinfo=dt.timezone.utc))
            .not_valid_after(dt.datetime(2099, 1, 1, tzinfo=dt.timezone.utc))
            .sign(key, hashes.SHA256(), ecdsa_deterministic=True))
    return key, cert


if __name__ == "__main__":
    os.umask(0o077)
    directory = Path(sys.argv[1])
    key, cert = identity(os.environ.pop("SVOIDO_SIGNING_SEED"))
    digest = cert.fingerprint(hashes.SHA256()).hex()
    expected = os.environ.get("CERT_SHA256", "")
    if expected != digest and (expected or os.environ.get("BOOTSTRAP_VERSION") != "0.14.0+27"):
        raise SystemExit("Missing or different SvoiDo signing certificate")
    with (directory / "cert.pem").open("xb") as file:
        file.write(cert.public_bytes(ser.Encoding.PEM))
    with (directory / "key.pk8").open("xb") as file:
        file.write(key.private_bytes(ser.Encoding.DER, ser.PrivateFormat.PKCS8, ser.NoEncryption()))
    print(digest)
