# Play Data Safety + Apple App Privacy answers — islamicquiz (ready to copy)

Facts (code-verified 2026-12-15): no account/login; AdMob ads (UMP consent);
RevenueCat subscriptions; no location, contacts, photos, messages, health.

## Google Play Data Safety
- Data collected: Device or other IDs (Advertising ID) — collected, shared
  with Google (AdMob), purpose Advertising or marketing, optional (consent).
- App interactions / diagnostics: collected by AdMob/RevenueCat SDKs, shared
  with those processors, purposes Advertising/Analytics/App functionality.
- Purchase history: collected via Google Play Billing/RevenueCat, purpose
  App functionality (entitlement), not shared for advertising.
- Personal info, location, financial info (card data): NOT collected.
- Encrypted in transit: Yes. Deletion: users can email info@roidnet.com;
  on-device data can be cleared in app settings.
- Account creation: none. Data deletion URL: not applicable (no account).

## Apple App Privacy
- Tracking: No (no ATT prompt, no cross-app tracking).
- Data linked to you: Purchases (Purchase History) — App Functionality.
- Data not linked to you: Device ID, Advertising Data (Third-Party
  Advertising); Product Interaction, Crash Data, Performance Data, Other
  Diagnostic Data (Analytics/App Functionality/Third-Party Advertising).
- No location, contacts, health, browsing history, user content.

Note: the ASC App Privacy questionnaire has no API; answers above are the
copy-ready set for the console. Play Data Safety form likewise has no public
API write; the CSV/answers here are the prepared set.
