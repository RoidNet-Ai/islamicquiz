#!/usr/bin/env python3
"""Check the committed Quran block against the pinned King Fahd corpus.

The block in lib/core/generated_quran_questions.dart is frozen (see
docs/quran-block-provenance.md): it was generated once, then edited by hand, and
tool/generate_quran_questions.py would select different verses today. So there is
no reproduction check to run. What can be checked is the thing that matters: every
verse reference the block carries still points at the verse the item quotes, in
the published corpus, and the key is still what that verse says.

This reads the corpus from the file given on the command line, verifies its
sha256 against the pin the generator uses, and then re-derives each generated
item's relation from it:

  complete  the cited ayah ends with the key and begins with the quoted words
  before    the key is the cited ayah, and the quote is the ayah after it
  after     the key is the ayah after the cited one, and the quote is the cited one
  member    the key is a verse of the surah the item names
  surah     the key is the surah that holds the quoted ayah

Every item must be checked or the run fails, so a scan that reads nothing cannot
pass. Exit: 0 every item holds, 1 something does not, 2 the corpus is not the
pinned one.

Usage:
  verify_generated_block.py --king-fahd /path/hafsData_v18.json
"""
import argparse
import hashlib
import json
import sys
import unicodedata
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tool'))

import verse_answer_gate as vg  # noqa: E402
from generate_quran_questions import KING_FAHD_HASH  # noqa: E402
from sample_generated_read import check, load_records  # noqa: E402


def corpus(path):
    raw = path.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if digest != KING_FAHD_HASH:
        raise SystemExit(f'corpus is not the pinned file: {digest}')
    rows = json.loads(raw.decode('utf-8-sig'))
    verses = {(x['sora'], x['aya_no']): x['aya_text_emlaey'] for x in rows}
    names = {x['sora']: ''.join(c for c in x['sora_name_ar']
                                if unicodedata.category(c) != 'Mn')
             for x in rows if x['aya_no'] == 1}
    # The same two corrections the generator applies, so a name check compares
    # the corpus with what the app is allowed to show.
    names[3] = 'آل عمران'
    names[42] = 'الشورى'
    return verses, {str(k): v for k, v in names.items()}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--king-fahd', type=Path, required=True,
                    help='the published Hafs v18 JSON, unmodified')
    args = ap.parse_args()

    verses, names = corpus(args.king_fahd)
    records = load_records()
    generated = [r for r in records if r['values'][0].startswith('gen_')]
    if len(generated) != 589:
        print(f'the committed block holds {len(generated)} generated items, not '
              f'589; this guard is written for the frozen block and has to be '
              f'updated with it')
        return 1

    bad = []
    kinds = Counter()
    for record in generated:
        uid = record['values'][0]
        kinds[uid.split('_')[1]] += 1
        ok, why = check(record, verses, names)
        if not ok:
            bad.append((uid, why))

    print(f'corpus: {len(verses)} verses, sha256 matches the pin')
    print(f'checked {len(generated)} generated items against it: '
          f'{", ".join(f"{k} {v}" for k, v in sorted(kinds.items()))}')
    print(f'{len(generated) - len(bad)} hold, {len(bad)} do not')
    for uid, why in bad:
        print(f'  {uid}: {why}')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
