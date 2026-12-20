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
verified against its citation. Corrected 20 Dec 2026: that was true when it was
written; the bank has since been read in full against an external Qur'an text and
the hadith reports, and no citation was wrong. The record is in
`quran-verse-verification-2026-12-20.md`.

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

## Second pass, 20 December 2026 (a second reader)

The UI table was read again in full (every string in `lib/core/strings.dart`), and
the support-message boilerplate was fixed: the adjective مخصصة was stranded at the
end of the sentence and أنا قادم من تطبيق was a calque of "I am coming from the
app". Nothing else in the UI table was wrong. The disclaimer still says the quiz
is for learning and not for fatwa, the credit still names Tanzil and the muṣḥaf,
and the count forms are still correct.

The bank was checked structurally this time, over all of it rather than a sample:
547 hand-written questions plus 589 generated ones, 1,136 in total.

- 0 duplicate ids, 0 duplicate question stems, 0 empty stems.
- 0 questions with a wrong option count or an answer index outside the options.
- 0 questions with the same option twice - which is the check that matters most
  here, because a repeated option means two answers are right and the key picks
  one of them by accident.

Then 14 questions were drawn at random across the bank and checked against an
external text, `api.alquran.cloud` edition `quran-simple`, not against the app's
own citation. 14 of 14 were consistent with the verse they cite.

One thing worth recording about that check: a mechanical matcher flagged six of
the fourteen as "answer not found in the verse", and all six were the matcher's
fault - داود against دَاوُود, النصر against نَصْر, الإحسان against إِحْسَانًا - or a
question whose answer is the name of the surah rather than a phrase inside it.
A false negative from a word matcher looks exactly like a finding, so the notes
say so before anyone trusts one.

One citation weakness, not an error: `qu7_e2` answers "سبع آيات" (seven verses)
and cites Al-Fātiḥah 1-7. The count is right, but the number is not stated inside
the sūrah - it is a count of the sūrah's own verses - and the source line does not
say that. A reader who opens the cited text will not find "seven" in it.

Still not done, and it is the biggest remaining job in this app: the rest of the
547 hand-written questions verified against their citations, and the
hadith-sourced ones checked against the repo's own fixtures
(`test/fixtures/citations/hadith-texts.json`, `verdicts.json`). That is a job of
hours, not minutes, and it should be done in citation order.
