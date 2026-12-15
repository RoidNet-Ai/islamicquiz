# Content verification, 2026-12-15

An independent re-check of the whole playable bank against its sources,
run because the owner asked for religious accuracy with reliable sources
before any store submission. It does not replace `source-review.md`,
`citation-audit.md`, `content-guards.md` or `read-through.md`; it records
what was re-derived from scratch, what was read by hand, and the nine
items that changed as a result.

## The bank

1,136 playable questions in six categories, Arabic primary, English
rendering for 702 of them.

| Category | Reviewed | Generated | Total | Free (35%, cap 100) |
| --- | ---: | ---: | ---: | ---: |
| anbiya (prophets) | 95 | 0 | 95 | 33 |
| quran | 115 | 589 | 704 | 100 (capped; 35% would be 246) |
| sira | 146 | 0 | 146 | 51 |
| fiqh | 106 | 0 | 106 | 37 |
| aqida | 32 | 0 | 32 | 11 |
| akhlaq | 53 | 0 | 53 | 18 |
| **Total** | **547** | **589** | **1,136** | **250** |

Free counts use `floor(0.35 * n)` capped at 100 per category, the
owner's rule for lesson/question apps. Two consequences worth knowing:
the quran category is mostly generated practice, so its free share is
100 of 704 (14%), and if the gate opens the first N items in bank order
the free quran set is almost all reviewed items, because
`allQuestions` lists reviewed before generated. Interleaving is a
gating decision, not a content one; it is recorded here so it is made
deliberately.

English coverage: 542 of 547 reviewed items and the 160 generated
`gen_surah` items. The five reviewed items without English are
`qu8_e1`, `qu3_m4`, `qu15_e1`, `qu16_h1`, `qu17_e1` (first word / first
ayah items, where the answer is the Arabic wording itself). The other
429 generated items have no English rendering; their stems quote the
ayah, so an English mode that shows them needs the Arabic passage on
screen, which the `shown above` phrasing in the existing translations
already assumes.

## Method and scope, stated plainly

- **Generated 589: proved mechanically, all of them.** Each item was
  re-derived from the Tanzil Simple Clean fixture in this repo:
  `gen_complete` stem + key is the whole ayah, `gen_surah` key is the
  canonical surah name of the ayah shown, `gen_after`/`gen_before` key
  is the neighbouring ayah, `gen_member` key occurs in the named surah,
  and no distractor also satisfies the template. `gen_surah` was also
  checked for ambiguity: no shown ayah occurs verbatim in another surah
  whose name is among the options. Result: 589/589, no failures.
- **Reviewed 547: read by hand, all of them.** Every stem, key,
  distractor set, explanation and source line was read against the
  cited verse or report. Quoted text was additionally machine-checked:
  152 Quran quotations and 10 hadith quotations in stems/explanations
  are contained in the cited passages.
- **Hadith 64: locators and grades.** 41 Bukhari, 17 Muslim, 5 Tirmidhi,
  1 Abu Dawud; every source line matches its sunnah.com link and its
  stored text in `hadith-texts.json`. Bukhari and Muslim need no grade.
  The other six: Tirmidhi 69 (hasan sahih), 413 (hasan gharib in
  Tirmidhi's words, graded sahih by al-Albani), 696 (hasan gharib),
  761 (hasan, graded sahih by al-Albani), 2715 (hasan sahih), and Abu
  Dawud 3607 (graded sahih by al-Albani). None is weak, and none is
  presented in the app as anything other than its collection and number.
- **English 702: partly read, partly machine-checked.** Answer index
  and option count match the Arabic for all 702; no Arabic text remains
  in English fields. The fiqh (106) and aqida (32) renderings were read
  in full against the Arabic; the other categories were sampled
  (seeded, 4 per category) plus the 160 generated surah names checked
  structurally. That is a sample, not a full read, and it is recorded
  as one.
- **Structure:** no duplicate ids, no duplicate stems, no duplicate
  options inside an item, four options everywhere, answer positions
  roughly even (reviewed 147/136/140/124), the key is the strictly
  longest option in 24.7% of reviewed items (chance is ~25%), and there
  are no "all of the above" options. Three pairs share a source and a
  key with different asks (`qu_e2`/`qu43_e1`, `an17_e1`/`an47_m3`,
  `aq50_h1`/`si7_q18`); a few more ask the same fact from another angle
  (for example `si7_p1`/`si7_r26`). None is a verbatim repeat.
- **Disputed matters:** the fiqh and aqida items are bound to the verse
  or report they cite ("as the verse mentions", "in this narration")
  rather than stated as a school ruling. The one count that schools
  state differently, the obligations of wudu (`fi14_m1`), is asked as
  what the verse of al-Ma'idah mentions, and the explanation lists the
  four acts in the verse. No item was found that presents a contested
  ruling as the general ruling.

The citation audit was reproduced before editing (byte-identical
`verdicts.json`) and re-run after; the only verdict records that moved
are the nine edited items, all still `pass`. `verse_answer_gate.py`
and `hadith_text_gate.py` totals are unchanged by the edits.

## The nine fixes

One real error, the rest ambiguity or precision. Arabic and English
were changed together in every case.

1. **`an52_m2` was wrong.** It asked which prophet Allah said of
   «وكان عند الله وجيهًا» and keyed Isa. That phrase is about Musa
   (al-Ahzab 69); Isa is «وجيهًا في الدنيا والآخرة ومن المقربين»
   (Aal-Imran 45), which is what the explanation already quoted. The
   stem now asks with the Aal-Imran wording.
2. **`an43_e1`** keyed «الفلك» for Noah's vessel with «السفينة» as a
   distractor, but the Quran also calls it «السفينة» (al-Ankabut 15).
   The ask is now bound to Surat Hud, and the explanation says why.
3. **`qu4_e7`** offered «الانشراح» as a distractor for the surah of
   «ألم نشرح لك صدرك»; al-Inshirah is an alternate name of the same
   surah. Replaced with «العصر».
4. **`fq7_c1`** offered «إلى المغرب» against the key «إلى الليل» for
   completing the fast; sunset is when the fast ends, so both read as
   correct. The distractor is now «إلى العشاء».
5. **`qu42_m3`** asked in which surah the disciples said «نحن أنصار
   الله» and keyed as-Saff; the words also occur at Aal-Imran 52. The
   explanation now says so (Aal-Imran is not among the options).
6. **`fq7_a23`** asked "what punishment does the verse mention" without
   saying whose. It now names the adulterer and the adulteress.
7. **`fq8_a6`** asked when a marriage tie may be concluded without the
   waiting-period context of al-Baqarah 235. The stem now carries it.
8. **`fi14_m2`** had «القياس» (analogy) as a distractor among prayers.
   It is now «قيام الليل».
9. **`si7_q4`** called the fifth of the spoils "Allah's share"; the
   verse assigns it to Allah, the Messenger and those named with them.
   The stem now asks that, and the quotation moved to the explanation.

## Left for the owner

Nothing in the bank is known-wrong or disputed after these fixes. Two
product decisions are recorded above rather than made here: whether
the free quran set should interleave generated practice with reviewed
items, and whether the 429 untranslated generated items and five
untranslated reviewed items stay Arabic-only in English mode. The
explanations also carry a repeated boilerplate ("nor X, which the text
does not mention…") on many items; it is accurate but reads as
generated text, and shortening it is an editorial pass over ~100
explanations, not a correctness fix.
