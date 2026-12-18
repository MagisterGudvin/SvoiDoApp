"""Upload one verified APK to an existing empty manual RuStore draft."""
import base64
import datetime
import http.client
import json
import os
from pathlib import Path
import secrets
import subprocess
import sys

HOST = "public-api-m.rustore.ru"
PACKAGE = "app.svoido.android"


def request(method, path, token=None, data=None, content_type="application/json"):
    headers = {"Content-Type": content_type}
    if token:
        headers["Public-Token"] = token
    connection = http.client.HTTPSConnection(HOST, timeout=180)
    try:
        # Never follow redirects, replay an upload or log response bodies.
        connection.request(method, "/public/" + path, data, headers)
        response = connection.getresponse()
        if response.status // 100 != 2:
            raise SystemExit(f"RuStore HTTP {response.status}")
        body = json.loads(response.read(2_000_000))
        if body.get("code") != "OK":
            raise SystemExit("RuStore rejected the request. Check the draft before retrying.")
        return body.get("body")
    finally:
        connection.close()


def authorize():
    key_id = os.environ.pop("RUSTORE_KEY_ID")
    private = base64.b64decode(os.environ.pop("RUSTORE_PRIVATE_KEY").strip(), validate=True)
    timestamp = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="milliseconds")
    # Keep the API credential out of command arguments, disk and child environments.
    fd = os.memfd_create("rustore")
    try:
        os.write(fd, private)
        os.lseek(fd, 0, 0)
        signature = subprocess.check_output(
            ["openssl", "dgst", "-sha512", "-keyform", "DER", "-sign", f"/proc/self/fd/{fd}"],
            pass_fds=(fd,), input=(key_id + timestamp).encode(), stderr=subprocess.DEVNULL,
        )
    finally:
        os.close(fd)
    payload = {"keyId": key_id, "timestamp": timestamp,
               "signature": base64.b64encode(signature).decode()}
    return request("POST", "auth/", data=json.dumps(payload).encode())["jwe"]


def check_draft(body, draft):
    if (str(body.get("versionId")) != draft or body.get("versionStatus") != "DRAFT"
            or body.get("publishType") != "MANUAL" or body.get("packages") != []):
        raise SystemExit("Expected an empty manual draft with matching versionId.")


def upload(file, draft):
    if not draft.isascii() or not draft.isdecimal() or int(draft) < 1:
        raise SystemExit("Invalid draft id")
    token = authorize()
    target = f"application/{PACKAGE}/version/{draft}"
    check_draft(request("GET", "v2/" + target, token), draft)
    boundary = secrets.token_hex(24)
    prefix = (f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="SvoiDo.apk"\r\n'
              'Content-Type: application/vnd.android.package-archive\r\n\r\n')
    data = prefix.encode() + file.read_bytes() + f"\r\n--{boundary}--\r\n".encode()
    request("POST", "v1/" + target + "/apk?isMainApk=true", token, data,
            f"multipart/form-data; boundary={boundary}")
    print("APK uploaded to the draft. No moderation or publication requested.")


if __name__ == "__main__":
    try:
        upload(Path(sys.argv[1]), sys.argv[2])
    except Exception as error:
        raise SystemExit(f"Upload stopped ({type(error).__name__}). Check draft before retrying.") from None
