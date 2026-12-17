# Content guards

The bank is religious content, so the tests that matter most are the ones that
tie what a reader sees to the citation behind it. Each guard below states what
it checks, how many items it checked, and what it does not prove. A count
without its denominator is not a clean bill of health.

## Where these run

Every content gate below runs on every push to `main` and on every pull request,
in the workflow `.github/workflows/gates.yml` (job `gates`, on `ubuntu-latest`).
The emulator capture in `ci.yml` stays manual: it boots a device, and a gate
that only runs when someone dispatches it is not a gate.

| Gate | File | Step in `gates.yml` |
| --- | --- | --- |
| Locale content | `tools/l10n_content_gate.py` | `Locale content gate` |
| Answer key, ids, empty text | `tool/answer_key_gate.py` | `Answer-key gate` |
| Question-count claims | `tool/count_claims_gate.py` | `Question-count claims gate` |
| Verse premise and distractor sentences | `tool/verse_answer_gate.py` | `Verse answer gate` |
| Hadith items against their stored matn | `tool/hadith_text_gate.py` | `Hadith text gate` |
| Citation audit, Quran quotations re-found | `tool/audit_citations.py` | `Citation audit` |
| Seeded read of the generated bank | `tool/sample_generated_read.py` | `Generated sample read` |
| Every Dart guard in this file, including the surah-name spelling test and the citation verdict test | `test/` | `flutter test` |

No gate carries a baseline or a skip that silences a file. There is no
`tool/gate_scope.tsv` in this repo, which is the file that would let a gate
declare itself not applicable; every gate listed above fails on a real
violation, and each one is proven to fail by mutation rather than assumed to:

| Gate | Mutation | What it named |
| --- | --- | --- |
| Verse answer gate | changed one word of the cited ayah 93:6 in the corpus | `premise not contained in the cited text: si7_p4`, exit 1 |
| Hadith text gate | put a word into a stored matn that the item's own distractor sentence says the matn does not mention | `distractor sentence not supported by the stored matn: fi18_e1`, exit 1 |
| Citation audit | moved one record's locator to the neighbouring ayah, then changed its source link instead | `an_e2 33:41 Locator or edition does not match the source`, exit 1 both times |
| Generated sample read | appended a word to every corpus verse so the relations stop holding | `before relation does not hold at 10:95` and others, exit 1 |
| Question-count claims | put a false total in the Android full description (`1,500 questions` where the bank holds 1,136) | `fastlane/metadata/android/en-US/full_description.txt:42 claims 1500 questions; the bank ships 1136`, exit 1 |

## Question-count claims: the listing, not the release note

`tool/count_claims_gate.py` compares an "N questions" claim with the bank's row
count in the files that become a listing: the title, the short and full
descriptions, the promotional text, `store/` copy and the README. It does not
compare a release note. `fastlane/metadata/*/changelogs/*` and every
`*/release_notes.txt` describe one release, so "1,136 questions" there was true
when that release shipped, and "10 new questions every day" is a rate rather
than a size. Reading either as the bank's size fails a correct sentence, and a
gate that fails on a correct sentence hides the real failures behind it. Both
are printed as exemptions with the reason, so the output says what was read and
why it was not compared.

The per-day and per-release rule is tested on every line of every file,
changelogs included, so a rate can never be read as a total even in a file the
gate does read.

The citation audit's hadith side reads `test/fixtures/citations/hadith-texts.json`,
the stored matn per item, so it runs from a clone with nothing else installed. A
corpus directory fills gaps for the matcher cases when one is present; it never
overrides a stored text, and an item with no stored text is reported unverified
rather than passed.

## Source line binding

`test/source_line_binding_test.dart`

| Guard | Checked | What it proves |
| --- | --- | --- |
| Quran source lines carry the ayah numbers of their reference | 906 lines | The numbers a reader sees are the numbers of the citation record |
| Hadith source lines carry the number of their reference | 99 lines | Same, for the hadith number |
| Hadith source lines name the collection of their reference | 99 lines, all four collections | Bukhari, Muslim, Tirmidhi and Abu Dawud are never swapped |

Each test asserts its denominator, so a scan that finds nothing fails instead of
passing quietly. Breaking one line from ٣٧-٣٨ to ٣٧-٣٩ fails the first guard
with the question id and both values.

## Surah names

`test/surah_names_test.dart`

- Every one of the 114 names is compared with `surah-names-canonical.json`,
  taken from the Quran.com chapters API. Alef forms are normalised because
  editions differ there; ى and ي never are, because that difference is the
  defect the guard exists for.
- Every Quran source line must name the surah its reference belongs to, 882
  lines checked. Right spelling on the wrong number is the same failure to a
  reader, and this is the guard that catches it.

## An upstream spelling fact

The King Fahd Hafs dataset spells a final alif maqsura as ya, so its own name
for surah 42 is الشوري. That is a fact about the dataset, not about this app,
and any project reading it inherits the spelling. The generator overrides the
name with a comment saying why; do not remove the override, and do not "fix"
the dataset spelling by relaxing the guard.

## The ﷺ ligature: scanned, deliberately not guarded

A scan for the Prophet named in the app's own prose without ﷺ returns 118 raw
hits. All of them are legitimate, in four groups:

1. «النبي» in questions that ask which prophet is meant, where the answer is the
   name, and in stems that name another prophet (هود، صالح، يحيى، زكريا).
2. «محمد» inside a Quranic quotation, where the ligature must not appear.
3. «محمد» as the name of the surah, in lists of surah names.
4. App prose where the ligature is already there; those hits came from a
   three-character window that was too short, not from a missing ligature.

I tried to classify these by machine and the classifier put 74 of them in a
bucket that turned out to be "which prophet" riddles, so the grouping above was
read by hand rather than computed.

This is not a guard on purpose. To make it pass, a rule would have to exclude
quotations and surah names, and a rule that fuzzy would either fail on good copy
until someone added exceptions, or push someone to insert ﷺ inside a verse. In
Quranic text a well-meaning guard is more dangerous than no guard. If you run
this scan and find 118, nothing is wrong.

## The English side

`test/english_scripture_guard_test.dart`

| Guard | Checked | What it proves |
| --- | --- | --- |
| No answer key is a quotation | 2,808 option fields | No key is presented as «...», so no human rendering of a verse stands where the answer goes |
| No Quran item's English field quotes a verse | 270 rendered Quran items | The ayah stays in the Arabic stem; the English line only names the surah |
| No English field renders a passage at all | 4,212 English fields | No English rendering of a verse or a report sits anywhere in the bank, in any category |

The third guard is the one that changed the bank. Two hundred and eighteen
English stems and eighty-one explanations quoted the passage they were about,
in English, beside the Arabic quotation the reader also sees. Every one of them
now asks its question about the passage shown above instead of rendering it,
and none was dropped: the Arabic stem carries the quotation in each case, so
all 702 renderings survive with their keys untouched. A rendering may only be
added back as a rendering if it is checked against a named translation, which
is a decision about the app's English, not something this guard can settle.

`test/arabic_notice_coverage_test.dart`

| Guard | Checked | What it proves |
| --- | --- | --- |
| The notice counts the bank | 1,136 items, 702 rendered, 434 Arabic only | The two numbers in the notice are the counted sets, and every unrendered item is a Quran item |
| An Arabic-only item says so on its screen | 10 sampled items, all 5 hand-written ones included | The question screen puts the item on the side the notice claims |

The counts are recomputed from the bank, so a hardcoded or stale number fails.
The five hand-written Quran items whose key is scripture are the reason the
second column exists: their key is a Quranic word or verse, so they carry no
English field at all.

## What none of this proves

These guards tie the visible line to the citation record. They do not prove that
the record points at the verse containing the quoted words. That is covered
elsewhere: `tool/audit_citations.py` re-finds every marked quotation in the
corpus and fails when the locator disagrees, and each generated question carries
a proof of both its prompt verse and its answer verse. Nothing here replaces
reading the verse against the prompt, the answer and the explanation.

## What reading found that the gates could not, and the reverse

Reading all 547 items by hand found three things no gate here could see. An item
can quote a verse exactly, key a word that is in that verse, and still ask
something the verse does not settle: si7_q10 cited a verse for the story of the
slander, and that verse does not name the incident, so the item now cites the
hadith that tells it. A count written in words can be wrong while every
quotation is right: qu14_h1 asked how often the name أحمد appears in the Quran
and now answers with the number it counted. And a note about an item is not
evidence about the item: three items labelled miscited turned out to be sound
and the labels were wrong, and eight items spelled surah 78 as النبأ where the
app's own text has النبإ, which no surah-name test could catch because the older
one folded alef forms on purpose. In the other direction, the gates hold what a
read cannot keep holding: premise containment, so a stem quoting a passage its
cited text does not contain fails on every push; the distractor sentences,
checked against the same text that defends the key; a locator that matches only
itself, with each item's digest pinned so a changed item fails until someone
re-verifies it; the relations inside all 589 generated items, which nobody can
read on every change and the corpus can; and the surah spelling, which no longer
folds anything. The pass is why those guards exist, and the guards are why the
pass only has to happen once.

## Running them

```
flutter analyze
flutter test
dart run tool/export_citation_records.dart > /tmp/compiled.json
python3 tool/audit_citations.py /tmp/compiled.json
```

Add `--write` to the last line only when you mean to regenerate
`test/fixtures/citations/verdicts.json`, which happens when an item's own fields
changed and the item was re-verified. Never edit that file by hand. The matcher
cases want `.citation-corpora/`, which is not in the repo; without it they are
skipped and the items themselves are still checked against their stored texts.

## Ask versus key

`test/question_form_test.dart`

| Guard | Checked | What it proves |
| --- | --- | --- |
| The interrogative at the head of a question matches the shape of its key | 1,138 questions | A student who knows the verse finds the answer in the form the question asked for |

The rules: «بم» needs a «بـ» or «كـ» answer, and a noun rather than a clause,
unless the verb takes «بأن» (وصف، أخبر، جعل، شبّه، نبّأ، عرّف، بيّن، استجاب،
وعد، أمر، طمأن); «علام» needs «على» or «أن»; «لماذا» needs «لأن» or «لـ»;
«هل» needs «نعم» or «لا»; «كم» needs a number; «ما» must not be answered with a
«بـ» phrase. The test asserts its denominator, so a scan that sees no questions
fails instead of passing.

What it does not prove is sense. si7_s1 asked «بم أقسم الله» (by what did He
swear) and keyed what He swore to. The citation audit passed it because the
quote is exact and the source line is right; only reading the ask against the
key shows that a student looks for «بربك» and finds nothing. The item was
rewritten to «ما الذي أقسم الله عليه», and 19 more items in the bank had the
same relation wrong. The form rule and the manual read are two different passes
and both are needed: the rule catches shapes, the read catches meaning.

## Generated items

`test/generated_template_test.dart`

| Guard | Checked | What it proves |
| --- | --- | --- |
| Every generated item keys what its template asks for | 589 generated items | The key is the right completion, the right neighbouring ayah, or the right surah name |

The citation audit proves each generated quote exists in the Uthmani corpus. It
does not prove the key answers the template: a completion item whose key is a
different ayah, or a "which surah" item keyed to the neighbouring surah, passes
an existence check and fails a reader. This guard reads the plain-text corpus
and checks the relation:

- `gen_complete` — the stem plus the key is the whole ayah
- `gen_surah` — the key is the canonical name of the surah the ayah belongs to
- `gen_after` / `gen_before` — the key is the ayah that follows or precedes it in
  the same surah, and that neighbour exists
- `gen_member` — the key is a run of the ayah's own words

All 589 pass. Changing one generated item's key to a neighbouring surah fails
the guard with the id, the key and the wanted name.

## The generated block is frozen

`lib/core/generated_quran_questions.dart` was generated once at e9a3e7a and has
been edited by hand three times since. The generator no longer reproduces it -
its verse pool depends on a matcher the citation audit has since rewritten - so
it is marked frozen and refuses to write without an owner decision. The block
itself is checked against the pinned King Fahd corpus on every push.
`docs/quran-block-provenance.md` has the provenance, the three edits with their
commits, and what each guard proves.

## What a generated Quran item must carry

Every generated item is built from the Tanzil simple-clean corpus, and it counts
as verified only when the audit recomputes all four of these from that corpus on
every run: the ayah the stem quotes appears in the corpus exactly, after rasm
normalization; the keyed answer is stated by the corpus for the item's own form,
an ayah of the same surah for the surah, member, before and after forms, and the
exact continuation of the quoted ayah for the completion form; every distractor
is excluded by the corpus rather than by opinion, because it belongs to another
surah or completes a different ayah; and the source line names the surah and the
ayah numbers the item relies on. A generated item that cannot be checked this
way is dropped, not softened, and the count reported is the verified one.

Current state: 589 of 589 generated items pass. Five hundred and one pass the
generated checks directly (surah 145, completion 134, before 75, after 72,
membership 75) and 88 pass the quotation path, because their stems quote the
ayah and the matcher verifies those words. Nothing in the generated block is
unverified.
