#!/usr/bin/env python3
"""Fetch this app's RevenueCat public SDK keys at build time.

The public keys (goog_... / appl_...) are what the app ships with, but
they are not committed to the repo and not stored as repo secrets:
this script reads them from the RevenueCat API with the org
REVENUECAT_DEV_KEY CI secret and exports them to GITHUB_ENV (masked)
for the build step's --dart-define. Only presence and the key prefix
are logged, never the value.
"""
import json
import os
import sys
import urllib.request

PROJECT = os.environ.get("RC_PROJECT_ID", "projab50171a")
BASE = "https://api.revenuecat.com/v2"


def find_key(node, prefix):
    if isinstance(node, str):
        return node if node.startswith(prefix) else None
    if isinstance(node, dict):
        for value in node.values():
            found = find_key(value, prefix)
            if found:
                return found
    if isinstance(node, list):
        for value in node:
            found = find_key(value, prefix)
            if found:
                return found
    return None


def main():
    dev_key = os.environ.get("REVENUECAT_DEV_KEY", "")
    if not dev_key:
        print("REVENUECAT_DEV_KEY secret absent; public keys not fetched")
        return 0
    req = urllib.request.Request(
        f"{BASE}/projects/{PROJECT}/apps?limit=20",
        headers={
            "Authorization": f"Bearer {dev_key}",
            "Accept": "application/json",
        },
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.load(resp)
    apps = data.get("items", [])
    exported = {}
    # API v2 app objects may not carry the public key; probe the
    # public-keys subresources and log only statuses/field names.
    for app in apps:
        for suffix in ("public_keys", "api_keys", "public_api_keys"):
            url = f"{BASE}/projects/{PROJECT}/apps/{app.get('id')}/{suffix}"
            probe = urllib.request.Request(
                url,
                headers={
                    "Authorization": f"Bearer {dev_key}",
                    "Accept": "application/json",
                },
            )
            try:
                with urllib.request.urlopen(probe, timeout=30) as resp:
                    payload = json.load(resp)
                print(f"probe {suffix} for {app.get('type')}: {resp.status}")
                prefix = "goog_" if app.get("type") == "play_store" else "appl_"
                key = find_key(payload, prefix)
                if key:
                    app["_public_key"] = key
            except Exception as exc:
                print(f"probe {suffix} for {app.get('type')}: {exc}")
    for app in apps:
        app_type = app.get("type", "")
        if app_type == "play_store":
            key = app.get("_public_key") or find_key(app, "goog_")
            if key:
                exported["RC_ANDROID_KEY"] = key
        elif app_type == "app_store":
            key = app.get("_public_key") or find_key(app, "appl_")
            if key:
                exported["RC_IOS_KEY"] = key
    env_file = os.environ.get("GITHUB_ENV")
    for name, key in exported.items():
        print(f"::add-mask::{key}")
        print(f"{name} fetched from RevenueCat ({key[:5]}..., len {len(key)})")
        if env_file:
            with open(env_file, "a", encoding="utf-8") as fh:
                fh.write(f"{name}={key}\n")
    if not exported:
        print(
            "No public SDK keys found on the RevenueCat apps; "
            "paywall will show purchases unavailable",
            file=sys.stderr,
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
