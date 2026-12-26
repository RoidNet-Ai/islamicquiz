#!/usr/bin/env python3
"""Read a seeded sample of the generated bank against the verses it cites.

The generated items are not in the item-by-item read-through queue, because each
one was built from the corpus and the corpus is the proof. That argument is worth
testing rather than assuming, so this samples a fixed number with a fixed seed -
the same draw every time, on every machine - and checks each item's own relation
against the verse it cites:

  complete  the cited ayah ends with the key, and the stem quotes its beginning
  before    the key is the cited ayah, and the stem quotes the ayah after it
  after     the key is the ayah after the cited one, and the stem quotes the cited one
  member    the key is a verse of the surah the question names
  surah     the key is the surah that holds the quoted ayah

Every check is a relation between the item and the corpus, not a string search
for a word, which is what the citation audit already does.

Usage:
  python3 tool/sample_generated_read.py [--count 60] [--seed 20261214]
"""
import argparse
import json
import random
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tool'))
import verse_answer_gate as vg  # noqa: E402

FIXTURES = ROOT / 'test/fixtures/citations'


def load_records():
    import subprocess
    out = subprocess.run(['dart', 'run', 'tool/export_citation_records.dart'],
                         cwd=ROOT, capture_output=True, text=True)
    if out.returncode != 0:
        # An uncaught CalledProcessError here reads as a bare traceback and the
        # compiler's own message - the one thing that says why - is thrown away.
        # dart exits 254 when the script does not compile and 255 when it throws;
        # both mean no record was read, and the gate must say so in words.
        sys.exit(f'dart run tool/export_citation_records.dart exited '
                 f'{out.returncode}: no records were read.\n'
                 f'{out.stderr.strip()}')
    return json.loads(out.stdout)


def check(record, verses, surah_names):
    """Whether this item's key holds the relation its question asks for."""
    uid, cat, stem, options, answer, why, srcar, srcen, links = record['values']
    kind = uid.split('_')[1]
    refs = []
    for link in links:
        m = re.search(r'quran\.com/(\d+)/(\d+)', link)
        if m:
            refs.append((int(m.group(1)), int(m.group(2))))
    if not refs:
        return False, 'no verse locator'
    key = vg.norm(options[answer])
    quoted = re.search(r'«([^»]+)»', stem)
    qn = vg.norm(quoted.group(1)) if quoted else ''
    s, a = refs[0]
    if kind == 'complete':
        full = vg.norm(verses.get((s, a), ''))
        ok = bool(key) and full.endswith(key) and bool(qn) and full.startswith(qn)
    elif kind == 'before':
        ok = vg.norm(verses.get((s, a), '')) == key and bool(qn) \
            and qn in vg.norm(verses.get((s, a + 1), ''))
    elif kind == 'after':
        ok = vg.norm(verses.get((s, a + 1), '')) == key and bool(qn) \
            and qn in vg.norm(verses.get((s, a), ''))
    elif kind == 'member':
        ok = any(vg.norm(t) == key and ss == s for (ss, _), t in verses.items())
    elif kind == 'surah':
        ok = vg.norm(surah_names.get(str(s), '')) == key and bool(qn) \
            and qn in vg.norm(verses.get((s, a), ''))
    else:
        return False, f'unknown class {kind}'
    return ok, '' if ok else f'{kind} relation does not hold at {s}:{a}'


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--count', type=int, default=60)
    ap.add_argument('--seed', type=int, default=20261214)
    args = ap.parse_args()

    records = load_records()
    verses = vg.load_corpus(str(FIXTURES / 'quran-simple-clean.txt'))
    surah_names = json.loads((FIXTURES / 'surah-names.json').read_text())
    generated = sorted((r for r in records if r['values'][0].startswith('gen_')),
                       key=lambda r: r['values'][0])
    draw = random.Random(args.seed).sample(generated, args.count)

    bad = []
    for record in draw:
        uid = record['values'][0]
        ok, why = check(record, verses, surah_names)
        if not ok:
            bad.append((uid, why))
    print(f'sample {len(draw)} of {len(generated)} generated items, '
          f'seed {args.seed}')
    print(f'read against the corpus: {len(draw) - len(bad)} hold, {len(bad)} do not')
    for uid, why in bad:
        print(f'  {uid}: {why}')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
