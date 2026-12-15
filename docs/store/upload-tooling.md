# Store upload tooling (islamicquiz)

Ported 2026-12-15 from RoidNet-Ai/ekpssprep, adapted to
`com.roidnet.islamicquiz` / ASC version `1.0.0` (aligned from 1.0 via asc_version_align.yml so it matches pubspec/IPA). Every mutating step is a
separate explicit dispatch; nothing chains into submission by itself.

## Google Play

| Workflow | What it does |
|---|---|
| `play_upload.yml` mode=inspect | Read-only: details, listings, tracks, bundles, validate. |
| `play_upload.yml` mode=upload-draft | Uploads the signed AAB (artifact from an `android_release` run id, or built in-workflow with the RevenueCat/AdMob dart-defines) and commits it to **production as a DRAFT** with en-US + ar release notes from `fastlane/metadata/android/*/changelogs/`, then reads the track back. Draft != sent, draft != released. |
| `play_production.yml` | Same upload-draft under the fleet name. |
| `play_send_review.yml` mode=inspect/send | The explicit send: re-asserts the production track and commits with `changesNotSentForReview=false`, then reads back. `status=keep` default; `completed` is for later updates once live. |

Script: `tools/play/play_release.py` (`inspect|upload-draft|send-review`).
Auth: `secrets.FIREBASE_SA_JSON`. Release notes must be 1-500 chars per
language; the script refuses rather than truncating.

## Apple

| Workflow | What it does |
|---|---|
| `ios-build.yml` | macos signed IPA artifact. Shared distribution cert from org secrets; App Store profile fetched/created from ASC by `tools/ios/asc_fetch_profile.py` (no `PROFILE_B64` in this repo; if set, it wins). RevenueCat iOS key injected as in `release_apk.yml`. |
| `ios_publish.yml` | `tools/ios/asc_publish.py`: syncs `fastlane/metadata/ios` (incl. privacy URL), uploads the IPA, waits for VALID, attaches it to the target version (default `1.0.0`), keeps `releaseType=MANUAL`. **Never submits.** `dry_run` defaults true. Screenshots stay with `store_art.yml`. |
| `asc_submit.yml` mode=inspect/submit | `tools/ios/asc_submit.py`: combined review submission (version + 4 subscriptions + 2 IAPs + subscription group). Inspect prints items + blockers read-only; submit refuses while blockers exist (no VALID build, privacy URL mismatch, screenshot set < 10/10 COMPLETE). |
| `asc_metadata.yml` mode=inspect/apply | Privacy URL (`https://roidnet.com/links/app-privacy.html`) per appInfo locale + Terms/Privacy footer in descriptions. Inspect is read-only. |
| `store_art.yml` sets=all\|iphone\|ipad | Screenshot replacement incl. iPad `APP_IPAD_PRO_3GEN_129` from `fastlane/screenshots/<locale>/designed-ipad-2048x2732/` (2048x2732, numbered PNGs). A set with no local art is skipped, never emptied. |

Version alignment: the IPA short version must equal the target ASC version
string or `asc_publish.py` refuses before uploading (Apple will not attach
a mismatched build). Align pubspec version name with the ASC version, or
pass the matching `version` input, before publishing.

## Order of a release (each step its own dispatch, read-back in the log)

1. `play_upload.yml` inspect; `asc_submit.yml` inspect; `store_art.yml` verify.
2. `asc_metadata.yml` apply if inspect shows a privacy mismatch.
3. `store_art.yml` apply (final art only, visually reviewed).
4. `play_upload.yml` upload-draft, then `play_send_review.yml` send.
5. `ios-build.yml`, then `ios_publish.yml` dry_run=false, then
   `asc_submit.yml` submit.
