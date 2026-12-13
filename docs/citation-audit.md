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
all changes. Supply the locally authorized Arabic test inputs in the ignored
`.citation-corpora/` directory, or point `--hadith` to an alternate private
directory. Use the Arabic Hadith API v1 `bukhari.json`, `tirmidhi.json` and
`abudawud.json` editions; their sequential numbering matches the audited
cited locators. For `muslim-sunnah-exact.json`, use a JSON object keyed by
exact Sunnah.com locator including any letter suffix. The Arabic Hadith API
Muslim index uses different numbering; substituting it silently would be
wrong. That text is never checked into the repository. Only verdicts and
content hashes are stored for the hadith corpus.

`verified_quotation` and `verified_range_quotation` require contiguous
matching for text marked as a direct quotation under plain-to-Uthmani
orthography normalization. `editorial_paraphrase` means the target exists;
it does not mean that software has established semantic entailment. A
reviewer still needs to check the prompt, correct option and explanation
against the passage. A title like “آية البر” is a conventional label, not
quoted verse text. `edition_reference` checks the known edition reference;
it does not claim that all edition facts were independently recomputed by
the test. Missing local hadith evidence is `unverified`, not a pass.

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
