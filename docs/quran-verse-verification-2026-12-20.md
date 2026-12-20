# Verse verification of the hand-written bank, 20 December 2026

An independent check of `lib/core/questions.dart` against an external Qur'an
text, run because every question in that bank carries a verse citation and
nothing in it had been checked against the text it names. The generated bank
(`lib/core/generated_quran_questions.dart`, 589 items) was not touched.

## What the bank actually cites

| Citation | Items |
| --- | ---: |
| Qur'an verse (`القرآن الكريم: سورة …`) | 475 |
| Madinah mushaf, structural facts | 8 |
| Hadith (Bukhari 41, Muslim 17, Tirmidhi 5, Abu Dawud 1) | 64 |
| **Total hand-written** | **547** |

The job as briefed assumed every hand-written question cites a verse. Sixty-four
of them cite a hadith instead, so a Qur'an text cannot settle them. They were
checked separately, against the reports themselves rather than against the
repository's stored copies; see the hadith section below.

## Sources used

- `api.alquran.cloud`, editions `quran-simple` and `quran-uthmani` (full mushaf,
  6,236 ayahs, fetched whole rather than per verse).
- `api.quran.com` API v4, `quran/verses/uthmani`, all 114 chapters, as the second
  independent text.
- The repository's own fixtures only as a third check: `quran-simple-clean.txt`
  agrees with `api.alquran.cloud` word for word on 6,230 of 6,236 ayahs; the six
  differences are edition spellings (`بعد ما`/`بعدما`, `يا ويلتي`/`يا ويلتا`,
  `الزني`/`الزنا`, `يا حسرتي`/`يا حسرتا`), not wording.
- The two external providers differ on 62 of the 633 cited verses in rasm only
  (hamza seat `الءاخر`/`الاخر`, and the basmala prefixed to ayah 1 by
  alquran.cloud and not by quran.com). No cited verse differs in wording
  between them.

## What was checked, and how

1. **Every citation resolves.** All 475 verse citations name a surah that maps to
   the number in the link and in the English line, and every cited ayah exists in
   that surah. No unknown surah name, no out-of-range ayah, no disagreement
   between the Arabic line, the English line and the `quran.com` link.
2. **Every quotation is in the text.** 152 `«…»` quotations in stems and
   explanations, compared unvocalised against the cited passage in both
   providers: 152 of 152 found. (A quotation was accepted only inside the ayahs
   the item cites, not anywhere in the surah.)
3. **Every answer was read against the verse.** All 475 verse items and all 8
   mushaf items were read one at a time: stem, options, marked key, and the
   cited ayah text. Where a phrase identifies a surah, the phrase was also
   searched across the whole mushaf to confirm it occurs in the key surah and
   in no other option surah.
4. **The structural facts were computed, not recalled.** 114 surahs, 6,236
   ayahs, 30 ajza', first surah al-Fatihah, last an-Nas, second al-Baqarah,
   longest surah al-Baqarah (286), longest ayah by word count 2:282 — all
   recomputed from the fetched mushaf and all as the bank states them. The
   seven "how many ayahs in surah X" items were counted the same way.

## Result on the Qur'an-cited items

- **483 items that cite a verse or the mushaf were checked; 0 were wrong.** No
  citation, no quotation and no answer key needed a change.
- Nothing was flagged as unverifiable: every cited verse exists and every
  citation points at the verse it names.

## The 64 hadith-cited items

Checked against the reports themselves, not against `hadith-texts.json`, since a
stored copy is the thing that would be wrong if anything were. Two sources:

- The 41 Bukhari, 5 Tirmidhi and 1 Abu Dawud items against a fresh download of
the same public edition (`fawazahmed0/hadith-api`, Arabic), whose sequential
numbering was confirmed to match sunnah.com by opening four of the cited pages
(`bukhari:69`, `bukhari:1454`, `tirmidhi:761`, `abudawud:3607`).
- The 17 Muslim items against the sunnah.com page for their exact lettered
locator (12 distinct locators), because that collection's numbering cannot be
substituted across editions.

**63 of 64 are correct. One is wrong.**

- `si6_e9` — «من الصحابي الذي نزل النبي ﷺ في بيته كما في رواية صحيح مسلم؟», key
  أبو أيوب الأنصاري, cited as Sahih Muslim **2053a**. That report is the garlic
  hadith: Abu Ayyub reports that when food was brought to the Prophet he ate
  from it and sent the rest, and one day the food came back untouched because it
  had garlic in it. It says nothing about where the Prophet stayed. The
  explanation — «ذكرت الرواية نزول النبي ﷺ عند أبي أيوب الأنصاري» — is not true
  of the report it cites.
- The answer itself is right and the report that carries it is in the same
  collection: **Sahih Muslim 2053c**, «Allah's Messenger had alighted in his
  house (of Abu Ayyub Ansari at the time of his emigration to Medina) and he
  occupied the lower storey, whereas Abu Ayyub Ansari lived in the upper
  storey…». The defect is the lettered locator, not the question.
- The fix is to change the three citation fields from 2053a to 2053c (Arabic
  line, English line, and `https://sunnah.com/muslim:2053c`). It was not applied:
  the job's rule is to report rather than edit when a citation is in question,
  and the repository was not writable from this session.
- One naming note, not an error: `si51_m1` keys المقداد بن عمرو while Bukhari 3952
  names him المقداد بن الأسود. Same man, and the option set makes him the only
  candidate.

## A documentation conflict worth settling

`docs/content-verification.md` (15 December) records a full hand read of all 547
reviewed items and nine fixes. `docs/arabic-notes.md` (20 December, 00:16) says
"Nothing in the hand-written bank was verified against its citation." Both are in
the same repository and cannot both be current. This pass found no error, which
is consistent with the December 15 account; the 20 December note should be
corrected so the next reader does not repeat the work.

## nooraniqaida.learnquran: the word glosses

The app's own Arabic attached to verses is `assets/data/vocab.json`: **94 words**,
each with a gloss in nine languages (846 strings), each pinned to its first
occurrence (`s`, `a`). `tool/vocab_src.txt` holds the same 94 lines. There is no
set of 127 in the repository; 94 glossed words plus the 47 everyday-MSA starter
words is 141. The 94 were checked, not 127.

- Every one of the 94 words occurs in the verse it is pinned to, and the app's
  bundled Qur'an text matches the external text for all 94 of those verses
  (five differ only in the hamza spelling `الءاخر`/`الاخر`).
- **0 glosses are wrong.** **3 are narrower than the verse they are pinned to:**
  - `لَهُمْ` pinned to 2:11, glossed "for them". The verse is «وَإِذَا قِيلَ
    لَهُمْ» — "and when it is said **to them**". The gloss omits the sense used.
  - `كَانَ` pinned to 2:75, glossed "he was". The verse is «وَقَدْ كَانَ
    فَرِيقٌ مِّنْهُمْ» — "and **there was** a party of them". "He" is the wrong
    person for this occurrence.
  - `عَن` pinned to 2:48, glossed "from, about". The verse is «لَا تَجْزِي
    نَفْسٌ عَن نَّفْسٍ شَيْئًا» — no soul avails **for** another. "From" does not
    carry it.
- None of the three misleads a reader today: the Core Words screen shows the
  word, the gloss and the count, and the frequent-word list shows only
  "first seen 2:11". The verse text is never displayed beside the gloss. If a
  future screen shows the two together, these three need the verse's sense added
  in all nine languages.

## Heads

- `RoidNet-Ai/islamicquiz` — `b623dca40716af2e0de70b650144168f0bb9b520`
  ("Arabic: the bank checked over all of it, and the support message fixed"),
  the head this audit read. The one defect it found is fixed in the commit that
  lands this file, and nothing else in the bank changed.
- `RoidNet-Ai/nooraniqaida.learnquran` —
  `ecf3b2dfdc3682eed7d96de44fc1b94d53cf847e` ("docs: what the Arabic audit read
  in this app, and what it did not"), unchanged.

No commit was made by the audit itself: the si6_e9 citation is fixed in the
commit that lands this file, and the other repository is untouched.
