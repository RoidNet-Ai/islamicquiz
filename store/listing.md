# Islamic Quiz: Daily Challenge: listing copy, and where every field lives

Written 14 Dec 2026. The copy itself lives in `fastlane/metadata/`, one file per field, and that is the only copy in this repo. This sheet maps each field to its file and records the console answers. If a value here disagrees with a file under `fastlane/metadata/`, the file is right and this sheet is stale.

Default language on both stores: English (United States). Arabic is an additional language with a full listing of its own, not a translation stub.

## Google Play

| Field | Value | Characters |
| --- | --- | --- |
| App name, en-US (limit 30) | `Islamic Quiz: Daily Challenge` | 29 / 30 |
| Short description, en-US (limit 80) | `Islamic Quiz: answer questions, read the explanations and try the daily set.` | 76 / 80 |
| Full description, en-US (limit 4,000) | `fastlane/metadata/android/en-US/full_description.txt` | 3158 / 4,000 |
| App name, ar (limit 30) | `أسئلة دينية: مسابقة إسلامية` | 27 / 30 |
| Short description, ar (limit 80) | `أسئلة دينية مع الشرح والمصدر: تدرب حسب الموضوع وجرّب تحدي اليوم.` | 64 / 80 |
| Full description, ar (limit 4,000) | `fastlane/metadata/android/ar/full_description.txt` | 2465 / 4,000 |
| Category | Education |  |
| Contains ads | yes. Every ad answer on both stores is the ads-on set (see `docs/store/store-forms.md`) |  |
| In-app purchases | **no**. No billing code in this app. |  |
| Privacy policy | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |  |
| Terms of use | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html |  |
| Support email | info@roidnet.com |  |

## App Store

| Field | en-US | ar-SA |
| --- | --- | --- |
| Name | `Islamic Quiz: Daily Challenge` (29 / 30) | `أسئلة دينية: مسابقة إسلامية` (27 / 30) |
| Subtitle | `6 categories, daily quiz` (24 / 30) | `ست فئات وتحدٍّ يومي` (19 / 30) |
| Keywords | `religion,prophets,quran,fiqh,trivia,questions,seerah,aqidah,sunnah,islam,manner,hadith` (86 / 100 bytes) | `قرآن,أنبياء,فقه,سيرة,عقيدة,أخلاق,صحابة,حديث,مصادر` (90 / 100 bytes) |
| Description | `description.txt` (631 / 4,000) | `description.txt` (487 / 4,000) |

| App Store record | Value |
| --- | --- |
| Category | Education |
| Age rating | 4+ |
| Privacy policy URL | https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html |
| Support URL | https://roidnet.com/ |
| Default language | English (United States) |

## Contact in the listing

- Privacy policy: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-privacy.html (English and Arabic on one page, written for these ten apps).
- Terms of use: https://roidnet-ai.github.io/roidnet-dashboard/legal/app-terms.html (English and Arabic, same page pair).
- Support email: info@roidnet.com, the address the app itself shows in Settings.
- Support URL for the App Store record: https://roidnet.com/ (the company site, which carries the contact address).
- No phone number goes in any listing field. The app shows +963 933 025 098 in Settings; the listing still does not print it, because the stores take a support email and not a number.

## Claims in this copy, and where each was checked

| Claim | Checked against |
| --- | --- |
| six categories | `lib/core/questions.dart`: anbiya, quran, sira, fiqh, aqida, akhlaq |
| ten questions a day | the daily challenge deals one question per category per pass, so the set is not one subject |

## Language

The UI and the questions are in Arabic and English.

## Ads

The app carries a live Google AdMob banner. The app id and the banner unit are in `lib/core/ads/ad_config.dart`, and the SDK starts on launch behind Google's UMP consent form. The Play "contains ads" answer and every data-safety and App Privacy answer about the advertising identifier are the ads-on set, recorded in `docs/store/store-forms.md`.
