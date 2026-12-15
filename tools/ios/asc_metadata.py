#!/usr/bin/env python3
"""Apple listing URLs for islamicquiz: inspect or apply, nothing else.

The owner URLs (2026-12-12) are:
  privacy  https://roidnet.com/links/app-privacy.html
  terms    https://roidnet.com/links/app-terms.html

privacy lives in appInfoLocalizations.privacyPolicyUrl (one per locale);
terms has no API field, so it must appear as a labelled link in each
version localization description (Apple Guideline 3.1.2 / EULA footer).

Modes:
  inspect  read-only: print live privacy/support/marketing URLs per locale
           and whether each description carries the terms + privacy links.
  apply    PATCH privacyPolicyUrl where it differs, append the labelled
           Terms/Privacy footer to a description that lacks either link,
           then read everything back. Touches no build, no screenshots,
           no prices, and never submits.

Env (set by the workflow): ASC_KEY_P8, ASC_KEY_ID, ASC_ISSUER_ID, BUNDLE_ID.
"""
import argparse
import json
import os
import sys
import time

import jwt
import requests

API = "https://api.appstoreconnect.apple.com"
PRIVACY_URL = "https://roidnet.com/links/app-privacy.html"
TERMS_URL = "https://roidnet.com/links/app-terms.html"
FOOTER = ("\n\nTerms of Use (EULA): " + TERMS_URL +
          "\nPrivacy Policy: " + PRIVACY_URL)


def say(kind, msg):
    print("%-9s %s" % (kind, msg), flush=True)


class Client:
    def __init__(self):
        self.key = os.environ["ASC_KEY_P8"]
        self.kid = os.environ["ASC_KEY_ID"]
        self.iss = os.environ["ASC_ISSUER_ID"]
        self._tok = None
        self._exp = 0

    def token(self):
        now = int(time.time())
        if self._tok and now < self._exp - 60:
            return self._tok
        self._exp = now + 780
        self._tok = jwt.encode(
            {"iss": self.iss, "iat": now, "exp": self._exp,
             "aud": "appstoreconnect-v1"}, self.key, algorithm="ES256",
            headers={"kid": self.kid, "typ": "JWT"})
        return self._tok

    def call(self, method, path, body=None, **params):
        headers = {"Authorization": "Bearer " + self.token()}
        if body is not None:
            headers["Content-Type"] = "application/json"
        r = requests.request(method, API + path, headers=headers,
                             params=params or None,
                             data=None if body is None else json.dumps(body),
                             timeout=120)
        if r.status_code >= 300:
            raise RuntimeError("%s %s -> %s %s" %
                               (method, path, r.status_code, r.text[:600]))
        return r.json() if r.content else {}

    def all(self, path, **params):
        out, url, first = [], path, True
        while url:
            if first:
                body = self.call("GET", url, **params)
                first = False
            else:
                body = requests.get(
                    url, headers={"Authorization": "Bearer " + self.token()},
                    timeout=120).json()
            out += body.get("data", [])
            url = (body.get("links") or {}).get("next")
        return out


def state(c, bundle):
    apps = c.all("/v1/apps", **{"filter[bundleId]": bundle, "limit": 5})
    if not apps:
        raise SystemExit("no app for bundle id %s" % bundle)
    app = apps[0]
    say("app", "%s -> %s" % (bundle, app["id"]))
    infos = c.all("/v1/apps/%s/appInfos" % app["id"])
    info_locs = []
    for info in infos:
        say("appInfo", "%s state=%s" % (info["id"],
            info["attributes"].get("appStoreState")))
        for loc in c.all("/v1/appInfos/%s/appInfoLocalizations" % info["id"],
                         limit=50):
            a = loc["attributes"]
            info_locs.append(loc)
            say("privacy", "%s live=%r want=%r %s" % (
                a.get("locale"), a.get("privacyPolicyUrl"), PRIVACY_URL,
                "OK" if a.get("privacyPolicyUrl") == PRIVACY_URL
                else "MISMATCH"))
    versions = c.all("/v1/apps/%s/appStoreVersions" % app["id"],
                     **{"filter[platform]": "IOS", "limit": 20})
    ver_locs = []
    for v in versions:
        a = v["attributes"]
        say("version", "%s %s releaseType=%s" % (
            a.get("versionString"), a.get("appStoreState"),
            a.get("releaseType")))
        for loc in c.all(
                "/v1/appStoreVersions/%s/appStoreVersionLocalizations"
                % v["id"], limit=50):
            la = loc["attributes"]
            desc = la.get("description") or ""
            ver_locs.append((v, loc))
            say("desc", "%s %s terms_link=%s privacy_link=%s support=%r "
                "marketing=%r" % (
                    a.get("versionString"), la.get("locale"),
                    TERMS_URL in desc, PRIVACY_URL in desc,
                    la.get("supportUrl"), la.get("marketingUrl")))
    return app, info_locs, ver_locs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=["inspect", "apply"],
                    default="inspect")
    args = ap.parse_args()
    c = Client()
    app, info_locs, ver_locs = state(c, os.environ["BUNDLE_ID"])
    problems = [loc["attributes"].get("locale") for loc in info_locs
                if loc["attributes"].get("privacyPolicyUrl") != PRIVACY_URL]
    missing_footer = [(v["attributes"].get("versionString"),
                       loc["attributes"].get("locale"))
                      for v, loc in ver_locs
                      if TERMS_URL not in (loc["attributes"].get("description") or "")
                      or PRIVACY_URL not in (loc["attributes"].get("description") or "")]
    say("summary", "privacy_mismatch_locales=%s footer_missing=%s" %
        (problems or "none", missing_footer or "none"))
    if args.mode == "inspect":
        say("result", "inspect only; nothing written")
        return 0
    for loc in info_locs:
        if loc["attributes"].get("privacyPolicyUrl") == PRIVACY_URL:
            continue
        c.call("PATCH", "/v1/appInfoLocalizations/%s" % loc["id"],
               {"data": {"type": "appInfoLocalizations", "id": loc["id"],
                         "attributes": {"privacyPolicyUrl": PRIVACY_URL}}})
        say("patched", "%s privacyPolicyUrl -> %s" %
            (loc["attributes"].get("locale"), PRIVACY_URL))
    for v, loc in ver_locs:
        desc = loc["attributes"].get("description") or ""
        if TERMS_URL in desc and PRIVACY_URL in desc:
            continue
        c.call("PATCH", "/v1/appStoreVersionLocalizations/%s" % loc["id"],
               {"data": {"type": "appStoreVersionLocalizations",
                         "id": loc["id"],
                         "attributes": {"description": desc.rstrip() + FOOTER}}})
        say("patched", "%s %s description footer appended" % (
            v["attributes"].get("versionString"),
            loc["attributes"].get("locale")))
    say("readback", "re-reading live state")
    state(c, os.environ["BUNDLE_ID"])
    say("result", "apply done; nothing submitted")
    return 0


if __name__ == "__main__":
    sys.exit(main())
