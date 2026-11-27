#!/usr/bin/env python3
"""App Store Connect API の読み取り用ヘルパー（監視用・リポジトリ外扱い）。"""
import json
import sys
import time
import urllib.request

import jwt

KEY_ID = "3944J4P6A3"
ISSUER_ID = "eecd08fd-e6bb-4f64-8bab-0e696d311fc7"
KEY_PATH = "/workspace/downloads/AuthKey_3944J4P6A3.p8"
APP_ID = "6840171390"
BASE = "https://api.appstoreconnect.apple.com"


def token():
    with open(KEY_PATH) as f:
        key = f.read()
    now = int(time.time())
    payload = {"iss": ISSUER_ID, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}
    return jwt.encode(payload, key, algorithm="ES256", headers={"kid": KEY_ID, "typ": "JWT"})


def get(path):
    req = urllib.request.Request(BASE + path, headers={"Authorization": f"Bearer {token()}"})
    try:
        with urllib.request.urlopen(req) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", "replace")
        return {"__error__": e.code, "body": body}


if __name__ == "__main__":
    path = sys.argv[1]
    print(json.dumps(get(path), ensure_ascii=False, indent=2))
