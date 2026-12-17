#!/usr/bin/env bash
# Run once on the owner's trusted machine with gh, OpenSSL and JDK 17.
set -euo pipefail
set +x
umask 077
repo=MagisterGudvin/SvoiDoApp
key=${1:?Pass a private path outside the checkout for svoido.p12}
for tool in gh keytool openssl; do command -v "$tool" >/dev/null; done
secrets=$(gh secret list -R "$repo" --json name --jq '.[].name')
variables=$(gh variable list -R "$repo" --json name --jq '.[].name')
if grep -q '^SVOIDO_SIGNING_' <<< "$secrets"$'\n'"$variables"; then
  echo 'Signing settings already exist. Refusing to replace them.' >&2
  exit 1
fi
if [[ -n $(git -C "$(dirname "$key")" rev-parse --show-toplevel 2>/dev/null) ]]; then
  echo 'Keep the signing key outside Git repositories.' >&2
  exit 1
fi
read -rs -p 'Signing password (at least 20 ASCII letters and digits): ' SIGNING_PASSWORD
echo
[[ "$SIGNING_PASSWORD" =~ ^[A-Za-z0-9]{20,}$ ]] || exit 1
export SIGNING_PASSWORD
if [[ ! -e "$key" ]]; then
  read -rs -p 'Repeat password: ' confirm
  echo
  [[ "$confirm" == "$SIGNING_PASSWORD" ]] || exit 1
  keytool -genkeypair -keystore "$key" -storetype PKCS12 -alias svoido \
    -storepass:env SIGNING_PASSWORD -keyalg RSA -keysize 4096 \
    -dname 'CN=SvoiDo Android' -validity 20000
fi
fingerprint=$(keytool -exportcert -keystore "$key" -alias svoido -storepass:env SIGNING_PASSWORD |
  openssl dgst -sha256 -r | cut -d' ' -f1)
[[ "$fingerprint" =~ ^[0-9a-f]{64}$ ]]
echo "Back up $key and keep its password in a password manager."
echo "SHA-256: $fingerprint"
openssl base64 -A -in "$key" | gh secret set SVOIDO_SIGNING_STORE -R "$repo"
printf '%s' "$SIGNING_PASSWORD" | gh secret set SVOIDO_SIGNING_PASSWORD -R "$repo"
unset SIGNING_PASSWORD
gh variable set SVOIDO_SIGNING_SHA256 -R "$repo" --body "$fingerprint"
