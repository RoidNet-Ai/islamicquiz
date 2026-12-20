# Arabic notes

This app is not like the others: almost all of its Arabic is religious content
with a citation attached, and the standard for it is not "does it read well" but
"does it match the source it names".

## What was checked, and against what

- The 128 UI strings in `lib/core/strings.dart` were read. They hold up. The
  count forms are correct (one, two, few, many), the disclaimer says the quiz is
  for learning and not for fatwa, and the Qur'an text credit names Tanzil and
  the muṣḥaf it was matched to.
- Eight questions were drawn at random from the 589 generated Qur'an questions
  and their verse fragments were checked character by character against a real
  text source - `api.alquran.cloud`, edition `quran-simple` - not against the
  app's own claim. Ten verses in total, because four of the questions quote a
  verse and ask for the next one: Al-Munafiqun 15, Ash-Shu'ara 182, Yusuf 72-73,
  Hud 25-26, Al-Waqi'ah 40-41, Al-Buruj 12-13. Every quoted fragment matched,
  unvocalised.
- The answer key for the six questions whose answer is checkable from the text
  was also checked: for each "which verse comes next" question the marked answer
  is the actual next verse, and for each "which surah" question the marked surah
  is the one the verse is in. Six of six correct.

## What was not checked

The question banks: 589 generated Qur'an questions and the hand-written bank in
`lib/core/questions.dart`, roughly 7,900 Arabic strings. Ten verses and six
answer keys is a sample, not a review. Nothing in the hand-written bank was
verified against its citation.

## How much was looked at

About 128 UI strings read in full; 10 verses and 6 answer keys verified against
an external Qur'an text. That is under 2% of this app's Arabic by string count,
and it is a spot check of the highest-risk category, not coverage.

## For whoever picks this up

The structure is good - every question carries `sourceAr`, `sourceEn` and a link
- so a real review is possible without guessing: work through the bank in
citation order and check each verse against the linked page. The generated bank
says it was produced by `tool/generate_quran_questions.py`; if that script pulls
from a text source, the verses are only as right as that source and the run that
made them.
