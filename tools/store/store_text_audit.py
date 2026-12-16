#!/usr/bin/env python3
"""Store text audit/fix (Play + Apple), API only.

audit: read-only live check vs repo fastlane metadata; prints flags.
fix:   push repo texts to both stores (Play: details w/o phone, listings,
       production release notes plain per locale, commit
       changesNotSentForReview=false; Apple: appInfo + version
       localizations, copyright, releaseType MANUAL), then re-read.
Never submits Apple for review. Stops Apple scope on 429.
Env: PACKAGE_NAME, BUNDLE_ID, PLAY_SA_JSON (file play-sa.json), ASC_*.
"""
import hashlib, json, os, re, sys, time
import jwt, requests
from google.oauth2 import service_account
from google.auth.transport.requests import AuthorizedSession

MODE = sys.argv[1] if len(sys.argv) > 1 else "audit"
PKG = os.environ["PACKAGE_NAME"]; BUNDLE = os.environ["BUNDLE_ID"]
TERMS = "https://roidnet.com/links/app-terms.html"
PRIVACY = "https://roidnet.com/links/app-privacy.html"
issues = []

def flag(label, text):
    t = text or ""; out = []
    if re.search(r"</?(en-US|ar|ar-SA|es[^>]*)>", t): out.append("LANG_TAG")
    if re.search(r"[\u0660-\u0669\u06f0-\u06f9]", t): out.append("ARABIC_INDIC_DIGITS")
    if re.search(r"TODO|lorem|placeholder", t, re.I): out.append("PLACEHOLDER")
    if re.search(r"\+\d[\d ]{8,}\d", t): out.append("PHONE_IN_TEXT")
    if re.search(r"the best|#1|number one|الأفضل|الوحيد|guaranteed|مضمون", t, re.I): out.append("BANNED_CLAIM")
    if out: issues.append(f"{label}: {','.join(out)}")
    return ",".join(out) or "-"

def rd(path):
    return open(path, encoding="utf-8").read().strip() if os.path.exists(path) else None

def sha(t): return hashlib.sha256((t or "").encode()).hexdigest()[:10]

# ---------- Play ----------
creds = service_account.Credentials.from_service_account_file(
    "play-sa.json", scopes=["https://www.googleapis.com/auth/androidpublisher"])
s = AuthorizedSession(creds)
B = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PKG}"
PLAY_LOCALES = [("en-US", "en-US"), ("ar", "ar")]

def play_read(tag):
    e = s.post(B + "/edits", json={}); eid = e.json()["id"]
    d = s.get(f"{B}/edits/{eid}/details").json()
    print(tag, "PLAY_DETAILS", json.dumps(d, ensure_ascii=False))
    if d.get("contactPhone"): issues.append(f"{tag} PLAY contactPhone present")
    if d.get("contactEmail") != "info@roidnet.com": issues.append(f"{tag} PLAY contactEmail={d.get('contactEmail')}")
    if d.get("contactWebsite") != "https://roidnet.com/": issues.append(f"{tag} PLAY contactWebsite={d.get('contactWebsite')}")
    lst = s.get(f"{B}/edits/{eid}/listings").json().get("listings", [])
    print(tag, "PLAY_LISTING_LOCALES", [x.get("language") for x in lst])
    for x in lst:
        lang = x.get("language")
        for field in ("title", "shortDescription", "fullDescription"):
            v = x.get(field) or ""
            print(tag, "PLAY", lang, field, "len", len(v), "sha", sha(v), "flags", flag(f"{tag} PLAY {lang} {field}", v), repr(v[:70]))
        full = x.get("fullDescription") or ""
        if TERMS not in full or PRIVACY not in full:
            issues.append(f"{tag} PLAY {lang} fullDescription missing terms/privacy link")
        folder = dict(PLAY_LOCALES).get(lang)
        if folder:
            for field, fn in (("title","title.txt"),("shortDescription","short_description.txt"),("fullDescription","full_description.txt")):
                want = rd(f"fastlane/metadata/android/{folder}/{fn}")
                if want is not None and (x.get(field) or "").strip() != want:
                    issues.append(f"{tag} PLAY {lang} {field} != repo")
        for typ in ("icon", "featureGraphic", "phoneScreenshots"):
            r = s.get(f"{B}/edits/{eid}/listings/{lang}/{typ}")
            n = len(r.json().get("images", [])) if r.ok else f"ERR{r.status_code}"
            print(tag, "PLAY_IMAGES", lang, typ, n)
            if typ == "phoneScreenshots" and n != 8: issues.append(f"{tag} PLAY {lang} phoneScreenshots={n} != 8")
            if typ in ("icon","featureGraphic") and n != 1: issues.append(f"{tag} PLAY {lang} {typ}={n} != 1")
    tr = s.get(f"{B}/edits/{eid}/tracks").json().get("tracks", [])
    for t in tr:
        for rel in t.get("releases", []):
            print(tag, "PLAY_TRACK", t.get("track"), rel.get("status"), rel.get("versionCodes"), rel.get("name"))
            for n in rel.get("releaseNotes", []):
                print(tag, "PLAY_NOTE", t.get("track"), n.get("language"), "len", len(n.get("text") or ""),
                      "flags", flag(f"{tag} PLAY note {n.get('language')}", n.get("text")), repr(n.get("text")))
            if t.get("track") == "production":
                langs = {n.get("language") for n in rel.get("releaseNotes", [])}
                if langs != {"en-US", "ar"}: issues.append(f"{tag} PLAY production note locales={langs}")
                for lang, folder in PLAY_LOCALES:
                    want = rd(f"fastlane/metadata/android/{folder}/changelogs/default.txt")
                    got = next((n.get("text") for n in rel.get("releaseNotes", []) if n.get("language") == lang), None)
                    if want and (got or "").strip() != want:
                        issues.append(f"{tag} PLAY production note {lang} != repo changelog")
    s.delete(f"{B}/edits/{eid}")
    return d

def play_fix():
    e = s.post(B + "/edits", json={}); eid = e.json()["id"]
    d = s.get(f"{B}/edits/{eid}/details").json()
    d.pop("contactPhone", None)
    d.update({"contactEmail": "info@roidnet.com", "contactWebsite": "https://roidnet.com/", "defaultLanguage": "en-US"})
    r = s.put(f"{B}/edits/{eid}/details", json=d); print("FIX PLAY details", r.status_code, r.text[:300] if not r.ok else "")
    for lang, folder in PLAY_LOCALES:
        m = f"fastlane/metadata/android/{folder}"
        body = {"language": lang, "title": rd(f"{m}/title.txt"),
                "shortDescription": rd(f"{m}/short_description.txt"),
                "fullDescription": rd(f"{m}/full_description.txt")}
        r = s.put(f"{B}/edits/{eid}/listings/{lang}", json=body)
        print("FIX PLAY listing", lang, r.status_code, r.text[:300] if not r.ok else "")
    prod = s.get(f"{B}/edits/{eid}/tracks/production").json()
    releases = prod.get("releases") or []
    notes = [{"language": lang, "text": rd(f"fastlane/metadata/android/{folder}/changelogs/default.txt")}
             for lang, folder in PLAY_LOCALES]
    assert all(0 < len(n["text"]) <= 500 for n in notes)
    for rel in releases:
        rel["releaseNotes"] = notes
    r = s.put(f"{B}/edits/{eid}/tracks/production", json={"track": "production", "releases": releases})
    print("FIX PLAY production notes", r.status_code, r.text[:500] if not r.ok else "",
          [(x.get("status"), x.get("versionCodes")) for x in releases])
    v = s.post(f"{B}/edits/{eid}:validate"); print("FIX PLAY validate", v.status_code, v.text[:500])
    c = s.post(f"{B}/edits/{eid}:commit", params={"changesNotSentForReview": "false"})
    print("FIX PLAY commit send-for-review", c.status_code, c.text[:800])
    if not c.ok:
        # Play may insist changes are auto-sent; retry plain commit in fresh edit is
        # unsafe (edit consumed?) - report verbatim instead.
        issues.append(f"PLAY commit failed {c.status_code}: {c.text[:300]}")

# ---------- Apple ----------
API = "https://api.appstoreconnect.apple.com"
_tok = [None, 0]
def token():
    now = int(time.time())
    if _tok[0] and now < _tok[1] - 60: return _tok[0]
    _tok[1] = now + 780
    _tok[0] = jwt.encode({"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": _tok[1],
                          "aud": "appstoreconnect-v1"}, os.environ["ASC_KEY_P8"],
                         algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"})
    return _tok[0]

def call(method, path, body=None, **params):
    r = requests.request(method, API + path, params=params,
                         headers={"Authorization": "Bearer " + token(),
                                  "Content-Type": "application/json"},
                         data=None if body is None else json.dumps(body))
    if r.status_code == 429:
        print("APPLE_429_STOP", method, path); sys.exit(3)
    return r.status_code, (r.json() if r.content else {})

def getall(path, **params):
    out, url, first = [], path, True
    while url:
        if first: st, d = call("GET", url, **params); first = False
        else:
            r = requests.get(url, headers={"Authorization": "Bearer " + token()})
            if r.status_code == 429: print("APPLE_429_STOP"); sys.exit(3)
            st, d = r.status_code, r.json()
        if st >= 300:
            print("APPLE_GET_ERR", path, st, json.dumps(d)[:400]); return out
        out += d.get("data", []); url = (d.get("links") or {}).get("next")
    return out

VF = {"description.txt":"description","keywords.txt":"keywords","support_url.txt":"supportUrl",
      "marketing_url.txt":"marketingUrl","promotional_text.txt":"promotionalText","release_notes.txt":"whatsNew"}
AF = {"name.txt":"name","subtitle.txt":"subtitle","privacy_url.txt":"privacyPolicyUrl"}

def apple_state():
    apps = getall("/v1/apps", **{"filter[bundleId]": BUNDLE, "limit": 5})
    app = apps[0]; print("APPLE app", app["id"], app["attributes"].get("name"), app["attributes"].get("primaryLocale"))
    infos = getall(f"/v1/apps/{app['id']}/appInfos")
    for info in infos:
        print("APPLE appInfo", info["id"], info["attributes"].get("appStoreState"), info["attributes"].get("state"))
    vers = getall(f"/v1/apps/{app['id']}/appStoreVersions", **{"filter[platform]": "IOS", "limit": 10})
    for v in vers:
        a = v["attributes"]
        print("APPLE version", a.get("versionString"), a.get("appStoreState"), "releaseType", a.get("releaseType"),
              "copyright", repr(a.get("copyright")), "id", v["id"])
    return app, infos, vers

def apple_read(tag):
    app, infos, vers = apple_state()
    for info in infos:
        for loc in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations", limit=50):
            a = loc["attributes"]; lang = a.get("locale")
            print(tag, "APPLE infoLoc", lang, "name", repr(a.get("name")), "subtitle", repr(a.get("subtitle")),
                  "privacy", a.get("privacyPolicyUrl"))
            for fn, attr in AF.items():
                want = rd(f"fastlane/metadata/ios/{lang}/{fn}")
                if want is not None and (a.get(attr) or "").strip() != want:
                    issues.append(f"{tag} APPLE {lang} {attr} != repo ({a.get(attr)!r} vs {want!r})")
    for v in vers:
        a = v["attributes"]
        if a.get("releaseType") != "MANUAL": issues.append(f"{tag} APPLE releaseType={a.get('releaseType')}")
        if not a.get("copyright"): issues.append(f"{tag} APPLE copyright empty")
        for loc in getall(f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations", limit=50):
            la = loc["attributes"]; lang = la.get("locale")
            for attr in ("description","keywords","promotionalText","whatsNew","supportUrl","marketingUrl"):
                val = la.get(attr) or ""
                print(tag, "APPLE verLoc", lang, attr, "len", len(val), "sha", sha(val),
                      "flags", flag(f"{tag} APPLE {lang} {attr}", val), repr(val[:70]))
            desc = la.get("description") or ""
            if TERMS not in desc or PRIVACY not in desc:
                issues.append(f"{tag} APPLE {lang} description missing Terms(EULA)/Privacy footer")
            kw = la.get("keywords") or ""
            if len(kw) != 100: issues.append(f"{tag} APPLE {lang} keywords len={len(kw)} != 100")
            if ", " in kw: issues.append(f"{tag} APPLE {lang} keywords has spaces after commas")
            parts = [p for p in kw.split(",") if p]
            if len(parts) != len(set(parts)): issues.append(f"{tag} APPLE {lang} keywords repeats")
            for fn, attr in VF.items():
                want = rd(f"fastlane/metadata/ios/{lang}/{fn}")
                if want is not None and (la.get(attr) or "").strip() != want:
                    issues.append(f"{tag} APPLE {lang} {attr} != repo")
            for st_ in getall(f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets", limit=50):
                shots = getall(f"/v1/appScreenshotSets/{st_['id']}/appScreenshots", limit=50)
                states = [x["attributes"].get("assetDeliveryState", {}).get("state") for x in shots]
                print(tag, "APPLE shots", lang, st_["attributes"].get("screenshotDisplayType"), len(shots), states)
                if len(shots) != 10: issues.append(f"{tag} APPLE {lang} {st_['attributes'].get('screenshotDisplayType')} shots={len(shots)} != 10")
            pls = getall(f"/v1/appStoreVersionLocalizations/{loc['id']}/placements", limit=50)
            types = sorted(p["attributes"].get("placementType") for p in pls)
            print(tag, "APPLE placements", lang, types)
            if len(types) < 2: issues.append(f"{tag} APPLE {lang} placements={types}")
        st, d = call("GET", f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail")
        notes = (d.get("data") or {}).get("attributes", {}).get("notes") if st < 300 else None
        print(tag, "APPLE reviewDetail", st, "notes_len", len(notes or ""), repr((notes or "")[:80]))
        if not notes: issues.append(f"{tag} APPLE review notes empty")
    st, d = call("GET", f"/v1/apps/{app['id']}/appAvailability")
    if st < 300 and d.get("data"):
        tas = getall(f"/v2/appAvailabilities/{d['data']['id']}/territoryAvailabilities", limit=200)
        avail = sum(1 for t in tas if t["attributes"].get("available"))
        print(tag, "APPLE availability", avail, "/", len(tas))
        if avail < 175: issues.append(f"{tag} APPLE availability {avail}/175")
    else:
        print(tag, "APPLE availability read", st, json.dumps(d)[:300])
        issues.append(f"{tag} APPLE availability unreadable {st}")

def apple_fix():
    app, infos, vers = apple_state()
    for info in infos:
        locs = {x["attributes"]["locale"]: x for x in getall(f"/v1/appInfos/{info['id']}/appInfoLocalizations", limit=50)}
        for lang, loc in locs.items():
            attrs = {}
            for fn, attr in AF.items():
                want = rd(f"fastlane/metadata/ios/{lang}/{fn}")
                if want is not None and (loc["attributes"].get(attr) or "").strip() != want: attrs[attr] = want
            if attrs:
                st, d = call("PATCH", f"/v1/appInfoLocalizations/{loc['id']}",
                             {"data": {"type": "appInfoLocalizations", "id": loc["id"], "attributes": attrs}})
                print("FIX APPLE infoLoc", lang, list(attrs), st, json.dumps(d)[:400] if st >= 300 else "")
                if st >= 300: issues.append(f"APPLE infoLoc {lang} patch {st}: {json.dumps(d)[:250]}")
    for v in vers:
        a = v["attributes"]
        attrs = {}
        if a.get("releaseType") != "MANUAL": attrs["releaseType"] = "MANUAL"
        if not a.get("copyright"): attrs["copyright"] = "2026 RoidNet"
        if attrs:
            st, d = call("PATCH", f"/v1/appStoreVersions/{v['id']}",
                         {"data": {"type": "appStoreVersions", "id": v["id"], "attributes": attrs}})
            print("FIX APPLE version", attrs, st, json.dumps(d)[:400] if st >= 300 else "")
            if st >= 300: issues.append(f"APPLE version patch {st}")
        locs = {x["attributes"]["locale"]: x for x in getall(f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations", limit=50)}
        for lang, loc in locs.items():
            for fn, attr in VF.items():
                want = rd(f"fastlane/metadata/ios/{lang}/{fn}")
                if want is None or (loc["attributes"].get(attr) or "").strip() == want: continue
                st, d = call("PATCH", f"/v1/appStoreVersionLocalizations/{loc['id']}",
                             {"data": {"type": "appStoreVersionLocalizations", "id": loc["id"], "attributes": {attr: want}}})
                print("FIX APPLE verLoc", lang, attr, st, json.dumps(d)[:400] if st >= 300 else "")
                if st >= 300:
                    # whatsNew locked on first version is expected; record, don't fail whole run
                    issues.append(f"APPLE verLoc {lang} {attr} patch {st}: {json.dumps(d)[:250]}")

if MODE == "fix":
    play_read("BEFORE"); apple_read("BEFORE")
    print("=== ISSUES BEFORE", len(issues)); [print("ISSUE", i) for i in issues]; issues.clear()
    play_fix(); apple_fix()
    print("=== READ-BACK")
    play_read("AFTER"); apple_read("AFTER")
else:
    play_read("LIVE"); apple_read("LIVE")
print("=== ISSUES", len(issues))
for i in issues: print("ISSUE", i)
print("RESULT", MODE, "issues", len(issues))
