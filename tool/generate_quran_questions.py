#!/usr/bin/env python3
"""Build deterministic text questions from passages identical in both editions.

FROZEN - THIS IS NOT THE SOURCE OF TRUTH FOR THE COMMITTED BLOCK.

lib/core/generated_quran_questions.dart was generated once, at commit e9a3e7a,
and then edited by hand. Its selection is a function of matches_uthmani() in
tool/audit_citations.py, which has been rewritten since for the citation
audit's sake: run today, this script selects a different 502 of 589 verses, so
it can no longer reproduce the committed block and must not be used to rewrite
it. See docs/quran-block-provenance.md for the provenance and for what now
guards the block.

Running it writes lib/core/generated_quran_questions.dart and
test/fixtures/citations/surah-names.json. It refuses to do either unless
--rewrite-block is passed, which is an owner decision, not a maintenance step.
"""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import random
import re
import unicodedata

from audit_citations import FIXTURES, ROOT, matches_uthmani, quran_read

SIMPLE_HASH = '228df2a717671aeb9d2ff573002bd28d6b3f973f4bc7153554e3a81663d67610'
KING_FAHD_HASH = '5d8bb91726e482839d0057633cb1973031e4d706fa9604eea5e08892f20ba140'
COUNTS = dict(complete=160, surah=160, before=90, after=90, member=90)
NUMERALS = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩')
PROMPTS = {
    'complete': 'أكمل الآية باختيار تتمّتها:',
    'surah': 'في أيّ سورة وردت الآية الآتية؟',
    'before': 'أيّ آية تسبق هذه الآية مباشرةً في السورة نفسها؟',
    'after': 'أيّ آية تلي هذه الآية مباشرةً في السورة نفسها؟',
    'member': 'أيّ من الآيات الآتية وردت في سورة ',
}


def read_simple():
    data = (FIXTURES / 'quran-simple-clean.txt').read_bytes()
    if hashlib.sha256(data).hexdigest() != SIMPLE_HASH:
        raise ValueError('Unexpected Tanzil Simple Clean bytes')
    return {(int(p[0]), int(p[1])): p[2]
            for line in data.decode().splitlines()
            if (p := line.split('|', 2))[0].isdigit()}


def dart(x):
    if isinstance(x, list):
        return '[' + ', '.join(map(dart, x)) + ']'
    if isinstance(x, int):
        return str(x)
    return "'" + x.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$').replace('\n', '\\n') + "'"


def evenly_balance(pool, total, rng):
    groups = defaultdict(list)
    for key in pool:
        groups[key[0]].append(key)
    for bucket in groups.values():
        rng.shuffle(bucket)
    indexes = list(groups)
    while indexes and total:
        rng.shuffle(indexes)
        for index in indexes[:]:
            if groups[index]:
                yield groups[index].pop()
                total -= 1
                if total == 0:
                    return
            else:
                indexes.remove(index)
    if total:
        raise ValueError(f'{total} candidates short')


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument('--king-fahd', type=Path, required=True, help='local, unmodified Hafs v18 JSON')
    cli.add_argument('--records', type=Path, required=True, help='destination for generated audit records JSON')
    cli.add_argument('--rewrite-block', action='store_true',
                     help='overwrite the frozen block; needs an owner decision, '
                          'see docs/quran-block-provenance.md')
    args = cli.parse_args()
    if not args.rewrite_block:
        raise SystemExit(
            'The committed Quran block is frozen and this script no longer '
            'reproduces it.\nIt would write lib/core/generated_quran_questions.dart '
            'and test/fixtures/citations/surah-names.json.\n'
            'See docs/quran-block-provenance.md. Pass --rewrite-block only with '
            'an owner decision to replace the block.')
    raw = args.king_fahd.read_bytes()
    if hashlib.sha256(raw).hexdigest() != KING_FAHD_HASH:
        raise ValueError('Unexpected King Fahd Hafs v18 file digest')
    king = {(x['sora'], x['aya_no']): x for x in json.loads(raw.decode('utf-8-sig'))}
    simple, uthmani = read_simple(), quran_read()
    assert simple.keys() == king.keys() == uthmani.keys()
    agree = {k: v for k, v in simple.items() if v == king[k]['aya_text_emlaey']}
    # Text must belong to only one locator to admit a single right answer.
    occurrences = Counter(simple.values())
    valid = {k: v for k, v in agree.items() if occurrences[v] == 1
             and 3 <= len(v.split()) <= 12 and len(v) <= 88 and matches_uthmani(v, uthmani[k])}
    rng = random.Random(30786)
    starts = defaultdict(int)
    for v in simple.values():
        terms = v.split()
        for n in range(1, len(terms)):
            starts[' '.join(terms[:n])] += 1
    names = {s: ''.join(c for c in x['sora_name_ar'] if unicodedata.category(c) != 'Mn') for (s, a), x in king.items() if a == 1}
    names[3] = 'آل عمران'
    # The King Fahd name list spells a final alif maqsura as ya, so Surah 42
    # comes out as الشوري. The name is الشورى; corrected here so a regeneration
    # cannot put it back.
    names[42] = 'الشورى'
    en = {s: x['sora_name_en'] for (s, a), x in king.items() if a == 1}
    (FIXTURES / 'surah-names.json').write_text(json.dumps(names, ensure_ascii=False, indent=2)+'\n')
    used = set()
    records = []
    for kind, count in COUNTS.items():
        pool = []
        for key, verse in valid.items():
            if key in used:
                continue
            s, a = key
            words = verse.split()
            if kind == 'complete' and (len(words) < 5 or starts[' '.join(words[:-2])] != 1):
                continue
            if kind in {'before', 'after'}:
                off = -1 if kind == 'before' else 1
                if (s, a + off) not in valid or (s, a + off) in used:
                    continue
            pool.append(key)
        picked = 0
        named_surahs = set()
        for key in evenly_balance(pool, len(pool), rng):
            s, a = key
            verse = valid[key]
            if kind == "member" and s in named_surahs:
                continue
            if key in used:
                continue
            answer_ref = key
            stem = PROMPTS[kind]
            refs = [key]
            if kind == 'complete':
                words = verse.split()
                prefix = ' '.join(words[:-2])
                correct = ' '.join(words[-2:])
                distractors = {' '.join(v.split()[-2:]) for p, v in valid.items() if p[0] != s}
                distractors.discard(correct)
                why = 'الآية كاملة: «' + verse + '».'
                q = stem + '\n«' + prefix + '»'
            elif kind == 'surah':
                correct = names[s]
                distractors = set(names.values()) - {correct}
                why = 'وردت هذه الآية في سورة ' + names[s] + '.'
                q = stem + '\n«' + verse + '»'
            else:
                if kind in {'before', 'after'}:
                    answer_ref = (s, a + (-1 if kind == 'before' else 1))
                    if answer_ref in used:
                        continue
                    refs.append(answer_ref)
                    q = stem + '\n«' + verse + '»'
                    why = 'الآية المطلوبة: «' + valid[answer_ref] + '».'
                else:
                    q = stem + names[s] + '؟'
                    why = 'وردت الآية في سورة ' + names[s] + ': «' + verse + '».'
                correct = valid[answer_ref]
                length = len(correct.split())
                distractors = {v for p, v in valid.items() if p[0] != s and abs(len(v.split()) - length) <= 1}
            # Keep display widths in the ballpark without making the correct answer a giveaway.
            close = [v for v in sorted(distractors) if abs(len(v) - len(correct)) <= (5 if kind == 'complete' else 11)]
            if len(close) < 3:
                continue
            opts = [correct, *rng.sample(close, 3)]
            rng.shuffle(opts)
            a0 = min(k[1] for k in refs)
            a1 = max(k[1] for k in refs)
            locator = str(a0) if a0 == a1 else f'{a0}-{a1}'
            uid = f'gen_{kind}_{s}_{a}'
            fields = [uid, 'quran', q, opts, opts.index(correct), why,
                      f'القرآن الكريم: سورة {names[s]}، {locator}'.translate(NUMERALS),
                      f'Quran: {en[s]} {locator}', [f'https://quran.com/{s}/{locator}']]
            records.append({'ref': f'{s}:{locator}', 'values': fields,
                            'proof': {'type': kind, 'prompt': f'{s}:{a}', 'answer': f'{s}:{answer_ref[1]}', 'surahName': names[s]}})
            used.update(refs)
            named_surahs.add(s)
            picked += 1
            if picked == count:
                break
        if picked != count:
            raise ValueError(f'{kind}: {picked} of {count} generated')
    rng.shuffle(records)
    target = ROOT / 'lib/core/generated_quran_questions.dart'
    target.write_text('// Generated by tool/generate_quran_questions.py; do not edit.\npart of \'questions.dart\';\n\nconst generatedQuranQuestions = <Q>[\n' + '\n'.join('  Q(' + ', '.join(map(dart,r['values'])) + '),' for r in records) + '\n];\n')
    args.records.write_text(json.dumps(records, ensure_ascii=False))
    print(dict(Counter(r['proof']['type'] for r in records)))


if __name__ == '__main__':
    main()
