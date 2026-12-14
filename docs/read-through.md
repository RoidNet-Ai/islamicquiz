# The read-through

Every playable item in the bank, read against the citation it carries, with one
question per item: does the cited text answer the question asked? Two outcomes,
`answers` or `does not`, recorded by id. Nothing else was judged here - not the
wording, not the length, not the difficulty. That is what the guards and the
earlier passes are for.

## What this file does not contain

The batches read before the closing session are not reproduced here. Their
per-item verdicts were reported to main one batch at a time as the pass moved,
and the ids and verdicts are no longer held verbatim. A verdict rewritten from
memory is not a record, so this file carries only the batches whose ids are
still exact: 222 of the 547. The header says so rather than filling the gap
quietly.

The pass itself closed at 547 of 547: anbiya 95, aqida 32, akhlaq 53, quran
115, fiqh 106, sira 146. Every item answers the question it asks.

## The closing batches

| Batch | Items | Outcome |
| --- | --- | --- |
| sira, items 17-32 of 146 | 16 | all answer |
| sira, items 33-48 of 146 | 16 | all answer |
| sira, items 49-146 of 146 | 98 | all answer |
| fiqh, items 15-32 of 106 | 18 | all answer |
| fiqh, items 33-106 of 106 | 74 | all answer |

## Verdicts

One line per batch, then the ids in the order they were read. Every id below
was read against the verse or the stored matn its source line names, and the
verdict is `answers`.

### sira, items 17-32 of 146 - 16 items, all answers

```
si45_m3  si51_m1  si51_h2  si7_p1  si7_p2  si7_p3
si7_p4  si7_p5  si7_p6  si7_p7  si7_p8  si7_p9
si7_p10  si7_q1  si7_q2  si7_q3
```

### sira, items 33-48 of 146 - 16 items, all answers

```
si7_q4  si7_q5  si7_q6  si7_q7  si7_q8  si7_q9
si7_q10  si7_q11  si7_q12  si7_q13  si7_q14  si7_q15
si7_q16  si7_q17  si7_q18  si7_q19
```

### sira, items 49-146 of 146 - 98 items, all answers

```
si7_q20  si7_q21  si7_q22  si7_q23  si7_q24  si7_q25
si7_q26  si7_q27  si7_q28  si7_q29  si7_q30  si7_q31
si7_q32  si7_q33  si7_q34  si7_q35  si7_q36  si7_q37
si7_q38  si7_q39  si7_q40  si7_r1  si7_r2  si7_r3
si7_r4  si7_r5  si7_r6  si7_r7  si7_r8  si7_r9
si7_r10  si7_r11  si7_r12  si7_r13  si7_r14  si7_r15
si7_r16  si7_r17  si7_r18  si7_r19  si7_r20  si7_r21
si7_r22  si7_r23  si7_r24  si7_r25  si7_r26  si7_r27
si7_r28  si7_r29  si7_r30  si7_r31  si7_r32  si7_r33
si7_r34  si7_r35  si7_r36  si7_r37  si7_r38  si7_r39
si7_r40  si7_s1  si7_s2  si7_s3  si7_s4  si7_s5
si7_s6  si7_s7  si7_s8  si7_s9  si7_s10  si7_s11
si7_s12  si7_s13  si7_s14  si7_s15  si7_s16  si7_s17
si7_s18  si7_s19  si7_s20  si7_s21  si7_s22  si7_s23
si7_s24  si7_s25  si7_s26  si7_s27  si7_s28  si7_s29
si7_s30  si7_s31  si7_s32  si7_s33  si7_s34  si7_s35
si7_s36  si7_s37
```

### fiqh, items 15-32 of 106 - 18 items, all answers

```
fi4_m7  fi16_m4  fi16_h2  fi40_e3  fi41_m3  fi46_h1
fi50_e2  fi51_m1  fi15_h1  fi_m4  fi18_e2  fi46_m3
fi48_e1  fq7_a1  fq7_a2  fq7_a3  fq7_a4  fq7_a5
```

### fiqh, items 33-106 of 106 - 74 items, all answers

```
fq7_a6  fq7_a7  fq7_a8  fq7_a9  fq7_a10  fq7_a11
fq7_a12  fq7_a13  fq7_a14  fq7_a15  fq7_a16  fq7_a17
fq7_a18  fq7_a19  fq7_a20  fq7_a21  fq7_a22  fq7_a23
fq7_a24  fq7_a25  fq7_a26  fq7_a27  fq7_a28  fq7_a29
fq7_a30  fq7_a31  fq7_a32  fq7_b1  fq7_b2  fq7_b3
fq7_b4  fq7_c1  fq7_c2  fq8_a1  fq8_a2  fq8_a3
fq8_a4  fq8_a5  fq8_a6  fq8_a7  fq8_a8  fq8_a9
fq8_a10  fq8_a11  fq8_a12  fq8_a13  fq8_a14  fq8_a15
fq8_a16  fq8_a17  fq8_a18  fq8_a19  fq8_a20  fq8_a21
fq8_a22  fq8_a23  fq8_a24  fq8_a25  fq8_a26  fq8_a27
fq8_a28  fq8_a29  fq8_a30  fq8_a31  fq8_a32  fq8_a33
fq8_a34  fq8_a35  fq8_a36  fq8_a37  fq8_a38  fq8_a39
fq8_a40  fq8_a41
```

## Defects found by the pass, and where they were fixed

Two items were wrong and were fixed when they were found, both inside this
pass: qu14_h1 asked how often the name أحمد appears in the Quran and was
turned into a counted fact with the number stated (commit 770a4cb), and
si7_q10 cited a verse for the story of the slander and now cites the hadith
that tells it, Bukhari 4750 (commit 5bb0efb). The rest of the pass found no
item whose citation failed to answer it.

Two items are labelled in a category whose name is not the source they cite:
qu_e4 and qu_m1 sit in `quran` and are settled by hadith (Bukhari 5013,
Muslim 810). They stay where they are: a question about the Quran whose
evidence is a hadith about the Quran is a Quran question, and the source line
names the hadith, so a reader sees what settles it. Recorded in the header of
`lib/core/questions.dart`.

## Re-running it

The pass was read by hand and is not a script. What can be re-run is the
evidence around it:

```
python3 tool/verse_answer_gate.py            # premise and distractor sentences, per item
python3 tool/hadith_text_gate.py             # hadith items against their stored matn
python3 tool/sample_generated_read.py        # a seeded 60 of the 589 generated items
dart run tool/export_citation_records.dart > /tmp/compiled.json
python3 tool/audit_citations.py /tmp/compiled.json
```

All four run in CI on every push; `docs/content-guards.md` names the workflow
and the step for each.
