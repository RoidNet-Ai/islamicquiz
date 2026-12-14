#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Hadith-text gate: does the hadith the item cites contain the answer?

The verse gate asks this of Quran items. This asks it of the hadith items, and
it asks it of a text the item carries rather than of a corpus outside the repo:
test/fixtures/citations/hadith-texts.json holds, per item id, the matn of the
single hadith that item cites, with its collection, its number, the sunnah.com
URL and the date it was fetched.

Why stored per item: the audit's hadith corpus is deliberately not in the repo,
so an item whose text lives only outside cannot be re-checked by anyone who
clones this repository. Sixty-three matns are a few kilobytes.

    python3 tool/hadith_text_gate.py [--examples N]

Per hadith item:
  defended   the stored text contains the key's words
  missing    no stored text - the item cannot be checked, which is the state
             this gate exists to make visible
  key_missing  a text is stored and does not contain the key: either the key is
             a gloss of the hadith rather than its words, or the item is wrong
"""
import argparse
import json
import re
import sys

sys.path.insert(0, 'tool')
from verse_answer_gate import core, norm, parse_bank  # noqa: E402

TEXTS = 'test/fixtures/citations/hadith-texts.json'
COLLECTIONS = {
    'صحيح البخاري': 'bukhari',
    'صحيح مسلم': 'muslim',
    'جامع الترمذي': 'tirmidhi',
    'سنن أبي داود': 'abudawud',
}


def stem(word):
    for pre in ('ال', 'وال', 'بال'):
        if word.startswith(pre) and len(word) > len(pre) + 2:
            word = word[len(pre):]
            break
    for suf in ('ها', 'هم', 'ه', 'ات', 'ون', 'ين', 'ا'):
        if word.endswith(suf) and len(word) > len(suf) + 2:
            word = word[:-len(suf)]
            break
    return word


def contains(text, key):
    nt = norm(text)
    tokens = set(nt.split())
    stems = {stem(t) for t in tokens}
    words = [w for w in key.split() if len(w) >= 3]
    if key and key in nt:
        return True
    if not words:
        return False
    for w in words:
        if w in nt or any(w in t for t in tokens if len(t) >= len(w)):
            continue
        if stem(w) in stems or stem(w) in nt:
            continue
        return False
    return True


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--examples', type=int, default=8)
    args = ap.parse_args()

    bank = parse_bank('lib/core/questions.dart')
    texts = json.load(open(TEXTS, encoding='utf-8'))
    hadith_items = [i for i in bank
                    if not any('quran.com' in l for l in i['links'])]

    mappings = json.load(open('test/fixtures/citations/key-mappings.json',
                              encoding='utf-8'))
    counts = dict(defended=0, identity=0, wording=0, summary=0, miscited=0,
                  derived=0, unclassified=0, missing=0, no_ref=0,
                  unverified=0)
    by_collection = {}
    missing, key_missing = [], []
    distractor_bad = []
    for item in hadith_items:
        entry = texts.get(item['id'])
        if not entry:
            # A Mushaf item has no hadith to store.
            if 'مصحف' in (item.get('srcar') or ''):
                counts['no_ref'] += 1
                continue
            counts['missing'] += 1
            missing.append(item['id'])
            continue
        if entry.get('edition_numbering_unverified'):
            # The edition's numbering does not match the cited locator, so the
            # stored text is not evidence for this item. Counted apart and
            # never as defended.
            counts['unverified'] += 1
            continue
        coll = entry['collection']
        row = by_collection.setdefault(
            coll, dict(defended=0, identity=0, wording=0, summary=0,
                       miscited=0, derived=0, unclassified=0))
        key = core(item['options'][item['answer']])
        # A distractor sentence claims the matn does not mention the option it
        # rules out. Check that claim against the same stored text, so the
        # sentence cannot drift away from the report it describes.
        for named in re.findall(r'ولا (.+?) لأن النص لم يذكره', item['why']):
            nw = [w for w in norm(named).split() if len(w) >= 3]
            if not nw or any(w in norm(entry['text']).split() for w in nw):
                distractor_bad.append(item['id'])
        if contains(entry['text'], key):
            counts['defended'] += 1
            row['defended'] += 1
        else:
            m = mappings.get(item['id'])
            if not m:
                counts['unclassified'] += 1
                row['unclassified'] += 1
                key_missing.append((item['id'], coll, entry['number'], key))
            elif m['class'] == 'identity':
                # What the gate can see: the text's short form is in the matn,
                # and the entry says where the identity comes from. Whether
                # عمر is عمر بن الخطاب is a fact about the world, not a string
                # relation, so the source is what makes the entry true - and
                # this is the one class that depends on a person having
                # written something down correctly.
                has = norm(m.get('text_has') or '')
                in_text = bool(has) and all(
                    w in norm(entry['text']) for w in has.split() if len(w) >= 3)
                sourced = len((m.get('source') or '').strip()) >= 20
                if in_text and sourced:
                    counts['identity'] += 1
                    row['identity'] += 1
                else:
                    counts['unclassified'] += 1
                    row['unclassified'] += 1
                    key_missing.append((item['id'], coll, entry['number'], key))
            elif m['class'] == 'derived':
                # A key the report does not say and cannot: a count of a list it
                # gives, or a name later scholarship gave that list. The gate
                # can only check that the entry shows the list it was derived
                # from and says what the derivation is. It never counts these
                # as defended, and the count is reported on its own.
                has = norm(m.get('text_has') or '')
                in_text = bool(has) and all(
                    w in norm(entry['text']) for w in has.split() if len(w) >= 3)
                sourced = len((m.get('source') or '').strip()) >= 20
                if in_text and sourced:
                    counts['derived'] += 1
                    row['derived'] += 1
                else:
                    counts['unclassified'] += 1
                    row['unclassified'] += 1
                    key_missing.append((item['id'], coll, entry['number'], key))
            elif m['class'] in ('wording', 'summary', 'miscited'):
                counts[m['class']] += 1
                row[m['class']] += 1
            else:
                counts['unclassified'] += 1
                key_missing.append((item['id'], coll, entry['number'], key))

    print(f'hadith items: {len(hadith_items)}; stored texts: {len(texts)}\n')
    print(f"defended {counts['defended']}   identity {counts['identity']}   "
          f"wording {counts['wording']}   summary {counts['summary']}   "
          f"miscited {counts['miscited']}   derived {counts['derived']}   "
          f"unclassified {counts['unclassified']}   missing {counts['missing']}   "
          f"unverified {counts['unverified']}   mushaf {counts['no_ref']}")
    if distractor_bad:
        print('\ndistractor sentence not supported by the stored matn: '
              + ', '.join(sorted(set(distractor_bad))))
    print('\nby collection:')
    print(f"  {'':10} {'defended':>8} {'identity':>8} {'wording':>7} "
          f"{'summary':>7} {'miscited':>8} {'derived':>7} {'unclass':>7}")
    for coll in sorted(by_collection):
        c = by_collection[coll]
        print(f"  {coll:10} {c['defended']:>8} {c['identity']:>8} {c['wording']:>7} "
              f"{c['summary']:>7} {c['miscited']:>8} {c['derived']:>7} "
              f"{c['unclassified']:>7}")
    if missing:
        print(f'\nno stored text ({len(missing)}): {", ".join(missing[:args.examples])}'
              + (' ...' if len(missing) > args.examples else ''))
    if key_missing:
        print(f'\nstored text does not contain the key ({len(key_missing)}):')
        for row in key_missing[:args.examples]:
            print(f'  {row[0]}: {row[1]}:{row[2]}  key «{row[3]}»')
    return 1 if distractor_bad else 0


if __name__ == '__main__':
    sys.exit(main())
