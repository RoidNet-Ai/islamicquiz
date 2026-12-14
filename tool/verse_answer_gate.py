#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Verse-answer gate: does the cited verse actually say the answer?

Every other gate in this repo checks that a citation resolves: the surah and
ayah numbers are real, the quoted words are in the corpus, the source line
agrees with the record. None of them checks the relation that a reader depends
on - that the verse the item points at contains the answer the item keys.

That is how an item can cite An-Nisa' 157-158, quote it correctly, pass every
gate, and key the wrong prophet. This gate reads the verse and asks whether the
answer is in it.

    python3 tool/verse_answer_gate.py [--bank lib/core/questions.dart]
                                      [--corpus test/fixtures/citations/quran-simple-clean.txt]
                                      [--examples N]

What it counts, per category:
  defended   the key's words are in the cited verse (whole key, or every word
             of it once honorifics are removed)
  location   the key names a surah and the item's citation is in that surah,
             which is the answer for a "which surah" item; the premise quoted
             in the stem is also checked against the verse
  undefended the verse does not contain the answer - the item is not defended
             by its own citation
  no_verse   the item cites no Quran verse (a hadith, or the Mushaf's own
             structure), so there is no verse text to check

A key that is a label rather than a word of the verse ("Ayat al-Kursi", "the
longest ayah") is undefended here by design: the verse does not say its own
nickname. Those need either a stored explanation of why the label applies, or
a rewrite that keys a word the verse does contain.
"""
import argparse
import re
import sys

TASHKEEL = re.compile(r'[\u064B-\u0652\u0670\u06D6-\u06ED\u0640]')
PUNCT = re.compile(r'[،؛:.,«»"\'()\[\]!?؟\-–—]')
HONORIFICS = [
    'عليه الصلاة والسلام', 'صلى الله عليه وسلم', 'عليهما السلام',
    'عليه السلام', 'عليها السلام', 'رضي الله عنه', 'رضي الله عنها',
    'رضي الله عنهم', 'ﷺ',
]


def norm(text):
    """Rasm-level normalisation: the forms that differ between editions and
    between a careful writer and a plain one."""
    t = TASHKEEL.sub('', text)
    t = PUNCT.sub(' ', t)
    for a, b in (('أ', 'ا'), ('إ', 'ا'), ('آ', 'ا'), ('ٱ', 'ا'),
                 ('ى', 'ي'), ('ة', 'ه'), ('ؤ', 'و'), ('ئ', 'ي'),
                 ('ء', '')):
        t = t.replace(a, b)
    return re.sub(r'\s+', ' ', t).strip()


def core(answer):
    a = answer
    for h in HONORIFICS:
        a = a.replace(h, ' ')
    a = norm(a)
    for prefix in ('سوره ', 'سورة '):
        if a.startswith(prefix):
            a = a[len(prefix):]
    return a.strip()


def load_corpus(path):
    verses = {}
    with open(path, encoding='utf-8') as fh:
        for line in fh:
            line = line.rstrip('\n')
            if not line or line.startswith('#'):
                continue
            parts = line.split('|', 2)
            if len(parts) != 3:
                continue
            s, a, text = parts
            verses[(int(s), int(a))] = text
    return verses


def parse_bank(path):
    """Read the Q(...) entries: id, category, stem, options, answer index,
    explanation, Arabic source line and links."""
    src = open(path, encoding='utf-8').read()
    out = []
    for block in re.split(r'\n  Q\(\n', src)[1:]:
        body = block.split('\n  ),')[0]
        lines = [l.strip() for l in body.split('\n')]
        qid = lines[0].strip(',').strip("'")
        cat = lines[1].strip(',').strip("'")
        stem = lines[2].rstrip(',')
        m = re.search(r'\[(.*?)\],\n    (\d),', body, re.S)
        if not m:
            continue
        options = [o.strip().strip("',") for o in m.group(1).split("',")]
        answer = int(m.group(2))
        rest = body.split(m.group(0))[1]
        quoted = [l.strip() for l in rest.split('\n') if l.strip().startswith("'")]
        why = quoted[0].rstrip(',') if quoted else ''
        srcar = quoted[1].rstrip(',') if len(quoted) > 1 else ''
        links = re.findall(r"'(https://quran\.com/[^']+)'", body)
        out.append(dict(id=qid, cat=cat, stem=stem, options=options,
                        answer=answer, why=why, srcar=srcar, links=links))
    return out


def refs_of(links):
    refs = []
    for link in links:
        m = re.search(r'quran\.com/(\d+)/(\d+)(?:-(\d+))?', link)
        if not m:
            continue
        s = int(m.group(1))
        a1 = int(m.group(2))
        a2 = int(m.group(3)) if m.group(3) else a1
        refs.append((s, a1, a2))
    return refs


def verse_text(refs, verses):
    texts = []
    for s, a1, a2 in refs:
        for a in range(a1, a2 + 1):
            if (s, a) in verses:
                texts.append(verses[(s, a)])
    return ' '.join(texts)


def quoted_premise(stem):
    """The words the stem asks about, if it quotes any."""
    parts = re.findall(r'«([^»]+)»', stem)
    return [p for p in parts if len(norm(p)) >= 8]


AR_DIGITS = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')


_UNITS = {'واحد': 1, 'واحدة': 1, 'احد': 1, 'احدى': 1, 'اثنان': 2,
          'اثنتان': 2, 'اثنين': 2, 'اثنتين': 2, 'ثلاث': 3, 'ثلاثة': 3,
          'اربع': 4, 'اربعة': 4, 'خمس': 5, 'خمسة': 5, 'ست': 6, 'ستة': 6,
          'سبع': 7, 'سبعة': 7, 'ثمان': 8, 'ثمانية': 8, 'تسع': 9,
          'تسعة': 9, 'عشر': 10, 'عشرة': 10}
_TENS = {'عشرون': 20, 'عشرين': 20, 'ثلاثون': 30, 'ثلاثين': 30,
         'اربعون': 40, 'اربعين': 40, 'خمسون': 50, 'خمسين': 50,
         'ستون': 60, 'ستين': 60, 'سبعون': 70, 'سبعين': 70,
         'ثمانون': 80, 'ثمانين': 80, 'تسعون': 90, 'تسعين': 90}
_HUNDREDS = {'مئة': 100, 'مائة': 100, 'مئتان': 200, 'مائتان': 200,
             'مئتين': 200, 'مائتين': 200, 'ثلاثمئة': 300, 'ثلاثمائة': 300,
             'اربعمئة': 400, 'اربعمائة': 400, 'خمسمئة': 500,
             'خمسمائة': 500, 'ستمئة': 600, 'ستمائة': 600, 'سبعمئة': 700,
             'سبعمائة': 700, 'ثمانمئة': 800, 'ثمانمائة': 800,
             'تسعمئة': 900, 'تسعمائة': 900}
_THOUSANDS = {'الف', 'الاف', 'الفا'}


def _word_tables():
    """The number words under the same normalisation the gate uses."""
    def normed(m):
        out = {}
        for k, v in m.items():
            out.setdefault(norm(k), v)
        return out
    return (normed(_UNITS), normed(_TENS), normed(_HUNDREDS),
            {norm(w) for w in _THOUSANDS})


def word_int(text):
    """A count written in Arabic words, as an integer.

    The mushaf facts are counted from the corpus, and a key may state the count
    in words - «ستة آلاف ومئتان وست وثلاثون آية». as_int used to read digits
    only, so those keys fell through to undefended and the mushaf class looked
    smaller than it is.
    """
    units, tens, hundreds, thousands = _word_tables()
    total = 0
    current = 0
    for raw in norm(text).split():
        w = raw
        if len(w) > 1 and w.startswith('و') and (
                w[1:] in units or w[1:] in tens or w[1:] in hundreds
                or w[1:] in thousands):
            w = w[1:]
        if w in thousands:
            total += (current or 1) * 1000
            current = 0
        elif w in hundreds:
            current += hundreds[w]
        elif w in tens:
            current += tens[w]
        elif w in units:
            current += units[w]
    return total + current


def as_int(text):
    t = norm(text).translate(AR_DIGITS)
    m = re.search(r'\d+', t)
    if m:
        return int(m.group())
    value = word_int(text)
    return value or None


def count_facts(verses):
    """Facts that are counts over the whole corpus rather than a verse.

    «كم مرة ذكر اسم أحمد» cannot be answered by any single verse: it is a count
    over all 6,236. Counting it here is what makes the item checkable, and the
    item still names as-Saff 61:6 as the one occurrence.
    """
    def occurrences(word):
        w = norm(word)
        return sum(1 for _, _, text in verses if w in norm(text).split())
    return {'ahmad_count': occurrences('أحمد'),
            'muhammad_count': occurrences('محمد')}


def mushaf_facts(verses):
    """The properties of the Mushaf that are facts about the corpus rather
    than statements inside a verse. Each is counted here, so an item that asks
    for one is defended by arithmetic on the corpus, not by a locator."""
    by_s = {}
    for s, _, _ in verses:
        by_s[s] = by_s.get(s, 0) + 1
    facts = count_facts(verses)
    facts.update({
        'surah_count': len(by_s),
        'ayah_count': len(verses),
        'first_surah': min(by_s),
        'last_surah': max(by_s),
        'surah_after_first': min(by_s) + 1,
        'longest_surah': max(by_s, key=lambda k: by_s[k]),
        'longest_ayah': max(verses, key=lambda v: len(v[2].split()))[0],
    })
    return facts


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--all', action='store_true',
                    help='list every undefended id, not just the examples')
    ap.add_argument('--ids', action='store_true',
                    help='print all undefended ids on one line, for a batch read')
    ap.add_argument('--bank', action='append', default=None)
    ap.add_argument('--corpus',
                    default='test/fixtures/citations/quran-simple-clean.txt')
    ap.add_argument('--examples', type=int, default=6)
    args = ap.parse_args()

    verses = load_corpus(args.corpus)
    banks = args.bank or ['lib/core/questions.dart',
                          'lib/core/generated_quran_questions.dart']
    bank = []
    for path in banks:
        bank.extend(parse_bank(path))
    surah_names = {}
    try:
        import json
        names = json.load(open('test/fixtures/citations/surah-names.json',
                               encoding='utf-8'))
        surah_names = {norm(v): int(k) for k, v in names.items()}
    except Exception:
        pass

    facts = mushaf_facts([(s, a, t) for (s, a), t in verses.items()])
    declared = {}
    try:
        import json
        raw = json.load(open('test/fixtures/citations/mushaf-facts.json',
                             encoding='utf-8'))
        declared = {k: v for k, v in raw.items()
                    if not k.startswith('_') and k != 'stated'}
        stated = raw.get('stated', {})
    except Exception:
        declared, stated = {}, {}

    counts = {}
    undefended = {}
    premise_bad = []
    distractor_claims_bad = []
    for item in bank:
        cat = item['cat']
        counts.setdefault(cat, dict(defended=0, inflected=0, location=0,
                                    mushaf=0, stated=0, undefended=0,
                                    no_verse=0,
                                    premise_missing=0))
        if item['id'] in stated:
            # A fact the corpus cannot derive (the ajza' count needs juz
            # marks). The item is kept only while its explanation states the
            # fact itself, and the class is capped so it cannot grow into the
            # place where hard items go to die.
            key = core(item['options'][item['answer']])
            why = norm(item['why'])
            stem = lambda w: w[:-2] if len(w) > 4 and w.endswith(('ون', 'ين')) else w
            if len(stated) <= 10 and stem(key) and stem(key) in why:
                counts[cat]['stated'] += 1
            else:
                counts[cat]['undefended'] += 1
                undefended.setdefault(cat, []).append(item['id'])
            continue
        refs = refs_of(item['links'])
        # A declared fact is checked whether or not the item also cites a verse:
        # «how often is the name أحمد used» is a count over the whole corpus and
        # still names as-Saff 61:6 as the one place it occurs.
        if not refs or item['id'] in declared:
            fact_name = declared.get(item['id'])
            if fact_name and fact_name in facts:
                want = facts[fact_name]
                raw = norm(item['options'][item['answer']])
                if fact_name in ('surah_count', 'ayah_count', 'juz_count',
                                 'ahmad_count', 'muhammad_count'):
                    ok = as_int(raw) == want
                else:
                    # A surah fact: the key names that surah, or gives its
                    # number. Both are checked against the counted fact.
                    ok = as_int(raw) == want or any(
                        n == want and name and name in raw
                        for name, n in surah_names.items())
                if ok:
                    counts[cat]['mushaf'] += 1
                else:
                    counts[cat]['undefended'] += 1
                    undefended.setdefault(cat, []).append(item['id'])
                continue
            counts[cat]['no_verse'] += 1
            continue
        text = verse_text(refs, verses)
        if not text:
            counts[cat]['no_verse'] += 1
            continue
        ntext = norm(text)
        key = core(item['options'][item['answer']])
        words = [w for w in key.split() if len(w) >= 3]

        premise_ok = True
        for q in quoted_premise(item['stem']):
            nq = norm(q)
            # A quotation may be a fragment with ellipsis; test its longest
            # run of words.
            runs = [r for r in nq.split('...') if len(r.split()) >= 3]
            for r in runs:
                if r not in ntext:
                    premise_ok = False
        # A distractor sentence is a factual claim about the cited text: that it
        # names the key and not the option being ruled out. Check it the same
        # way the key is checked, so the sentence cannot drift away from the
        # text it describes.
        for named in re.findall(r'ولا (.+?) لأن النص لم يذكره', item['why']):
            nw = [w for w in norm(named).split() if len(w) >= 3]
            if not nw or any(w in ntext.split() for w in nw):
                distractor_claims_bad.append(item['id'])
        if not premise_ok:
            counts[cat]['premise_missing'] += 1
            premise_bad.append(item['id'])

        # A key word counts as present when it is in the verse or inside one
        # of the verse's own words: the corpus writes داود as داوود, and an
        # orthographic doubling is not a different answer.
        def skel(text):
            return re.sub(r'(.)\1+', r'\1', text)
        nskel = skel(ntext)
        tokens = set(ntext.split())

        def stem(w):
            for pre in ('ال', 'وال', 'بال'):
                if w.startswith(pre) and len(w) > len(pre) + 2:
                    w = w[len(pre):]
                    break
            for suf in ('ها', 'هم', 'ه', 'ات', 'ون', 'ين', 'ا'):
                if w.endswith(suf) and len(w) > len(suf) + 2:
                    w = w[:-len(suf)]
                    break
            return w

        stems = {stem(t) for t in tokens}
        def present_stem(w):
            return stem(w) in stems or stem(w) in nskel
        def present(w):
            if w in ntext:
                return True
            if any(w in t for t in tokens if len(t) >= len(w)):
                return True
            return skel(w) in nskel
        if key and key in ntext:
            counts[cat]['defended'] += 1
        elif words and all(present(w) for w in words):
            counts[cat]['defended'] += 1
        elif key in surah_names and any(surah_names[key] == s for s, _, _ in refs):
            if premise_ok:
                counts[cat]['location'] += 1
            else:
                counts[cat]['undefended'] += 1
                undefended.setdefault(cat, []).append(item['id'])
        elif words and all(present_stem(w) for w in words):
            counts[cat]['inflected'] += 1
        else:
            counts[cat]['undefended'] += 1
            undefended.setdefault(cat, []).append(item['id'])

    print(f'bank: {len(bank)} items; corpus: {len(verses)} verses\n')
    hdr = (f"{'category':10} {'defended':>9} {'inflected':>10} {'location':>9} "
           f"{'mushaf':>7} {'stated':>7} {'undefended':>11} {'no_verse':>9} "
           f"{'premise!':>9}")
    print(hdr)
    print('-' * len(hdr))
    total = dict(defended=0, inflected=0, location=0, mushaf=0, stated=0,
                 undefended=0, no_verse=0, premise_missing=0)
    for cat in sorted(counts):
        c = counts[cat]
        for k in total:
            total[k] += c[k]
        print(f"{cat:10} {c['defended']:>9} {c['inflected']:>10} {c['location']:>9} "
              f"{c['mushaf']:>7} {c['stated']:>7} {c['undefended']:>11} "
              f"{c['no_verse']:>9} {c['premise_missing']:>9}")
    print('-' * len(hdr))
    print(f"{'TOTAL':10} {total['defended']:>9} {total['inflected']:>10} "
          f"{total['location']:>9} {total['mushaf']:>7} {total['stated']:>7} "
          f"{total['undefended']:>11} {total['no_verse']:>9} "
          f"{total['premise_missing']:>9}")

    if distractor_claims_bad:
        print('\ndistractor sentence not supported by the cited text: '
              + ', '.join(sorted(set(distractor_claims_bad))))
    if premise_bad:
        print('\npremise not contained in the cited text: '
              + ', '.join(premise_bad))
    print('\nundefended, by category:')
    for cat in sorted(undefended):
        ids = undefended[cat]
        shown = ids if args.all else ids[:args.examples]
        print(f'  {cat}: {len(ids)}  {", ".join(shown)}'
              + ('' if args.all or len(ids) <= args.examples else ' ...'))
    if args.ids:
        print('\nall undefended ids: ' + ','.join(
            i for cat in sorted(undefended) for i in undefended[cat]))
    # Premise containment is an assertion, not a column: an item that shows a
    # quotation its own cited text does not contain is asking about something
    # that is not there, and the run fails rather than reporting a count.
    return 1 if (premise_bad or distractor_claims_bad) else 0


if __name__ == '__main__':
    sys.exit(main())
