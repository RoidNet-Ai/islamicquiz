# Quiz citation gate

Run `flutter test test/citation_audit_test.dart`. The test checks every
playable question against the local manifest, its entire current content
fingerprint, allowed source URLs, and the bundled verse index. Any edit to a
question or its source requires a new audit before the test will pass. The
Quran fixture is the unmodified Uthmani 1.1 export from the [Tanzil Project](https://tanzil.net/download/).
Its attribution, license and redistribution terms are in the preserved
copyright block. It is a test fixture, not a Flutter runtime asset.

To refresh an audit: run `dart tool/export_citation_records.dart > /tmp/quiz-citations.json`,
then `python3 tool/audit_citations.py /tmp/quiz-citations.json --write` and review
all changes.

## Where a hadith item's text comes from

The item's own text, checked into the repository, comes first:
`test/fixtures/citations/hadith-texts.json`, one entry per item, holding the
matn, the collection, the number, the page URL and the fetch date. An item with
no stored text is reported `unverified` and fails the citation test. It is an
item nobody can check, so it does not pass.

`test/fixtures/citations/hadith-variants.json` holds the text of a lettered
locator (`muslim:1162e`) under that locator, for items that cite one.

**A locator matches only itself.** A lettered locator is a different report from
the bare number, and the page's first variant can lack the clause the lettered
item cites. There is no fallback from `1162e` to `1162`: a locator with no
stored text of its own is unverified, whatever else is on the page. This rule
exists because a fallback once turned a miscited item into a passing one.

A private corpus directory (`.citation-corpus`/`--hadith`) only fills gaps, for
example the Bukhari, Tirmidhi and Abu Dawud editions from the Arabic Hadith API
v1, whose sequential numbering matches the audited locators, and for the
matcher's own cases. It never overrides a stored text, and nothing passes
because a corpus happens to be on the machine. For the Muslim edition use exact
Sunnah.com locator pages, letter suffix included; the Arabic Hadith API's Muslim
index uses different numbering and substituting it silently would be wrong.

`verified_quotation` and `verified_range_quotation` require contiguous
matching for text marked as a direct quotation under plain-to-Uthmani
orthography normalization. `editorial_paraphrase` means the target exists;
it does not mean that software has established semantic entailment. A
reviewer still needs to check the prompt, correct option and explanation
against the passage. A title like “آية البر” is a conventional label, not
quoted verse text. `edition_reference` checks the known edition reference;
it does not claim that all edition facts were independently recomputed by
the test. Missing local hadith evidence is `unverified`, not a pass.

### What "undefended" means, and what it does not mean

`tool/verse_answer_gate.py` reports a count of undefended items per category. That
number is not a count of wrong citations. Read against every one of them on the
day it stood at 152, 150 answered their own citation and 2 did not. The list is
mostly keys that restate the verse instead of quoting a word of it - «الإحسان
إليهما» where the verse says «وبالوالدين إحسانا», «ثمانية» where at-Tawbah 60
lists eight categories and never counts them, «٩٥٠ سنة» where al-Ankabut 14 says
«ألف سنة إلا خمسين عاما». The gate cannot match a paraphrase or do arithmetic,
so it puts them in undefended; a reader would call every one answered.

Two things the count is for. It is the queue for the read-through, where each
item is judged by whether the cited text answers the question asked. And it is
the place where a paraphrase is allowed to sit only while someone has read it:
an item whose citation genuinely does not carry the answer belongs on the list
and stays there until it is re-cited or dropped.

Premise containment is an assertion in the same pass, not a column: every «...»
quotation in a stem must appear in the text the item cites, and the run exits
non-zero if one does not.

### When verified_quotation falls, the bank did not get worse

The verified_quotation count moves when a stem stops carrying a marked
quotation, and it moved twice on the day the giveaways were removed (351 -> 329
for the fiqh batch, 329 -> 292 for the sira batch). Those items did not stop
being checked. A stem that quoted the verse and then asked for a word from it
gave the answer away, so the quotation moved out of the stem; with nothing
marked to anchor, the audit counts the item as `editorial_paraphrase`, and
`tool/verse_answer_gate.py` carries the key against the cited verse instead.
Read the two counts together, never one alone.

A hadith item is held to the same rule as a verse item: any «...» in its stem
or its explanation is a claim that the report says those words, so the audit
checks it against the report's own text with the same normalization. The
`sunnah-exact` page for the cited locator is the source for every Muslim item,
so a quotation can be verified there even though the bulk Muslim edition cannot
be keyed by sunnah.com's lettered numbers. `hadith-matcher-cases.json` holds
positives copied from the captured pages and negatives that change one word
each; the audit reads it before auditing anything, so a check loosened until
everything passes fails there first.

The gate detected two omitted parts of direct Quran quotations (`an13_e1`,
`an41_m3`) and a hadith wording/locator mismatch (`ak47_e2`). The quotations
were repaired; the hadith item now uses the wording and order of al-Bukhari
69 rather than attributing it to al-Bukhari 6125. Uthmani spelling variants
are handled in normalization without modifying the licensed corpus.

## Mechanically generated Quran practice

A separate bank adds 590 unique questions while leaving the 429 earlier rows
unchanged: 160 verse endings, 160 surah identification, 90 preceding-verse,
90 following-verse and 90 verse membership. The non-playable old IDs stay in
Git history, not in the served bank. Generated prompts and answer verses
were selected only where the King Fahd Madinah Hafs v18 Imlaei field and the
verbatim Tanzil Simple Clean 1.1 export agree exactly. The Uthmani fixture
provides a second script/index check. Both Tanzil fixtures retain their
notices; see https://tanzil.net/docs/Text_License. The app includes the source
reference and link with every answer, and credits Tanzil on the Quran category
screen. The full text files are test inputs, not app assets.

Reproduce the generated bank with `python3 tool/generate_quran_questions.py
--king-fahd /path/to/original-hafs.json --records /tmp/generated-citations.json`.
The King Fahd mirror file is verified by SHA-256 and kept out of Git. If IDs
change, combine the generated records with the exported reviewed records,
then rerun the audit for the combined bank. The Flutter gate independently
rechecks generated question rules from the local verse index, including the
one correct answer, the precise positions of adjacent verses, and membership
of alternatives. Existing editorial paraphrases retain their separate status.
