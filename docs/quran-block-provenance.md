# The Quran block is frozen

`lib/core/generated_quran_questions.dart` holds 589 machine-checked Quran text
questions in five formats: 160 completion, 160 which-surah, 90 which-precedes,
89 which-follows, 90 which-of-these-verses. This file records where that block
came from, why the generator no longer produces it, and what guards it instead.

## Provenance

The block was generated once, at commit e9a3e7a ("Add 590 machine-checked Quran
text questions across five formats"), by `tool/generate_quran_questions.py`. Its
inputs were the King Fahd Madinah Hafs v18 corpus, pinned at
`sha256 5d8bb91726e482839d0057633cb1973031e4d706fa9604eea5e08892f20ba140`, and
the Tanzil simple-clean corpus, pinned at
`sha256 228df2a717671aeb9d2ff573002bd28d6b3f973f4bc7153554e3a81663d67610`, both
committed under `test/fixtures/citations/`. Only passages whose text is
identical in the two editions were used, and the output was run through
`dart format`, which is why the committed records are one field per line.

At that commit the generator reproduced the file: the same 590 ids, in the same
order, with whitespace the only difference.

## The three edits since, and why

The block has been edited by hand three times since it was generated. Each edit
is recorded here because a reader of the file cannot see them:

1. **4130850** dropped one item, `gen_before_102_4`, because its answer repeated
   its own quote: the question asked which ayah precedes a quoted one, and the
   keyed ayah was a run of the quoted words. 590 records became 589.
2. **c4517e2** moved the Al-Qadr item from 97:3 to 97:5. Surah 97 verse 3 is
   «ليلة القدر خير من ألف شهر», which contains the surah's own name, so the
   which-surah question answered itself. The same item now quotes 97:5
   «سلام هي حتى مطلع الفجر», and its id changed from `gen_surah_97_3` to
   `gen_surah_97_5` with it.
3. **2954856** (the owner's Latin-digit rule of 15 Dec 2026) rewrote the source
   lines of all 588 remaining records from Arabic-Indic to Latin digits. That
   rule holds in the app too: `S.numerals` turns any Arabic-Indic digit into a
   Latin one in every language, Arabic interface included, so the stored string
   and the rendered one agree. `test/arabic_numerals_test.dart` holds every
   Arabic UI string and every question field to it, and
   `test/rendered_digits_test.dart` renders the screens and fails on any
   Arabic-Indic digit that reaches the glass.

## Why the generator no longer reproduces it

The generator's verse pool is decided by `matches_uthmani()` in
`tool/audit_citations.py`, which has been rewritten since, for the citation
audit's own sake (the alef-aware matcher documented in `docs/citation-audit.md`).
Run against the pinned corpus today, the generator selects a different set: only
88 of the 589 ids coincide, and it asks for 590 records because its `COUNTS`
still sum to the pre-edit number.

With the generation-time version of that one function the current generator
reproduces the e9a3e7a block exactly, which is how the cause was established
rather than guessed. Restoring that version would mean a second copy of a rule
the audit owns, free to drift from it silently, which is the failure
`tool/gate_pin_check.py` exists to catch across repos. So the generator is
**not** the source of truth for this block and is marked frozen: it refuses to
write anything without `--rewrite-block`, and that flag is an owner decision to
replace the block, not a maintenance step.

Rewriting the block from today's generator would replace 502 of 589 items of
Quran content, change the count the app's Arabic-only notice states, and put new
verses in front of readers on engineering grounds. It has not been done.

## What guards the block now

- `tool/verify_generated_block.py`, in the `Gates (fast lane)` workflow as the
  step **Generated Quran block against the pinned corpus**. It downloads the
  King Fahd Hafs v18 corpus, verifies the pinned sha256, and re-derives every one
  of the 589 items' relations from that corpus: the quoted ayah must be at the
  locator the item cites, the key must be what the corpus says for that format,
  and a which-surah key must be the surah that holds the quote. It asserts the
  item count, so a run that reads nothing fails. Breaking one verse reference
  fails it with the id and the locator.
- `test/citation_audit_test.dart` and `tool/audit_citations.py`: every item's
  quotation is re-found in the Uthmani corpus and each record's digest is pinned,
  so an edit to any field fails until the item is re-verified.
- `test/generated_template_test.dart`: each generated item keys what its
  template asks for.
- `tool/sample_generated_read.py`: a seeded 60 of the 589 read against the corpus
  on every push, the same draw each time.

What none of this proves: that the block is the best set of verses for these
formats, or that a different selection would not be better. That is a content
judgement, and it is the owner's, not a test's.
