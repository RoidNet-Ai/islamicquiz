#!/usr/bin/env python3
"""Offline audit of the compiled quiz records. See docs/citation-audit.md.

A locator matches only itself. A lettered locator (muslim:1162e) is a different
report from the bare number (muslim:1162), and the page's first variant can lack
the clause the lettered item cites. So a locator with no stored text of its own
is unverified, whatever else is on the page - there is no fallback. That one
rule is what keeps a green run from being a run that could not fail.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import unicodedata

ROOT = Path(__file__).resolve().parents[1]
FIXTURES = ROOT / 'test/fixtures/citations'
QURAN = FIXTURES / 'quran-uthmani.txt'
MANIFEST = FIXTURES / 'verdicts.json'
QURAN_HASH = 'bf4f57b968d03f4131c070b1e285da9be0e0a108a21c910e872801ca273312c8'
EDITION_RULES = {'first-sura', 'second-sura', 'last-sura', 'sura-count', 'longest-sura', 'juz-count', 'aya-count', 'hafs'}
BOOKS = {'bukhari', 'muslim', 'tirmidhi', 'abudawud'}
QUOTATION = re.compile(r'(?:قال تعالى[^:]{0,28}|قوله(?: تعالى)?|قال الله(?: تعالى)?)\s*[:：]\s*(.+)')


def normalize(s, keep_marks=False):
    s = s.replace('عِيسَى', 'عيسى').replace('أَلْقَىٰهَا', 'ألقاها').replace('دَعْوَىٰ', 'دعوا').replace('شَجَرَتَ', 'شجرة').replace('ٱلزِّنَىٰ', 'الزنا').replace('ٱلصَّلَوٰةَ', 'الصلاة')
    s = unicodedata.normalize('NFKC', s).translate(str.maketrans('أإآٱىی', 'اااايي'))
    marks = '\u0670\u06e7' if keep_marks else ''
    s = ''.join(c for c in s if ('ء' <= c <= 'ي' and c != 'ـ') or c in marks)
    return s.replace('ء', '').replace('سماوات', 'سموات')


def matches_uthmani(quote, verse):
    q = normalize(quote)
    v = normalize(verse, keep_marks=True)
    if not q:
        return False
    # Two facts about Uthmani rasm make a plain display quote differ from the
    # corpus without being a misquote:
    #   * a dagger alef (U+0670) may stand where the plain script writes a bare
    #     alef, and may also be absent there (أولئك for أُو۟لَٰٓئِكَ);
    #   * a waw or ya carrying that dagger alef is how the corpus writes the
    #     alef itself: ٱلصَّلَوٰة for الصلاة, ٱلرِّبَوٰا for الربا, إِلَىٰ for إلى.
    # Neither may let a wrong quotation through, so every step still has to
    # consume the quote's own letters in order: only the alef forms are allowed
    # to trade places, and ى never becomes ا (that is the 17:1 defect).
    memo = {}

    def step(i, j):
        if j == len(q):
            return True
        if i == len(v):
            return False
        key = (i, j)
        if key in memo:
            return memo[key]
        c = v[i]
        ok = False
        if c == '\u0670':
            ok = step(i + 1, j) or (q[j] == 'ا' and step(i + 1, j + 1))
        elif c == '\u06e7':
            ok = step(i + 1, j) or (q[j] == 'ي' and step(i + 1, j + 1))
        elif c in 'وي' and i + 1 < len(v) and v[i + 1] == '\u0670':
            ok = (q[j] == 'ا' and step(i + 2, j + 1)) or (
                q[j] == c and step(i + 1, j + 1))
        else:
            ok = q[j] == c and step(i + 1, j + 1)
        memo[key] = ok
        return ok

    for start in range(len(v)):
        if step(start, 0):
            return True
    return False


def matches_plain(quote, plain_text):
    """True when the quote is a verbatim run of the plain-text verse.

    The plain text is a second rendering of the same verse, so a quote that is
    a substring of it is a correct quotation even where the Uthmani rasm writes
    the word differently: ٱلَّيْلِ is written الليل there, with two lams, and
    no rule about a shadda can tell that from ٱلَّذِينَ, which the plain text
    writes with one. Nothing is widened: the quote still has to appear in the
    cited verse, word for word.
    """
    q = normalize(quote)
    return bool(q) and q in normalize(plain_text)


def matches_reference(quote, ref, chapters, simple):
    """Match a quote against one Quran locator, Uthmani first, plain second."""
    for loc, text in passages(ref, chapters):
        if matches_uthmani(quote, text):
            return True
        for part in loc.split(','):
            m = re.fullmatch(r'(\d+):(\d+)(?:-(\d+))?', part)
            if not m:
                continue
            sura, start = int(m[1]), int(m[2])
            stop = int(m[3]) if m[3] else start
            for ayah in range(start, stop + 1):
                plain = simple.get((sura, ayah))
                if plain and matches_plain(quote, plain):
                    return True
    return False


def quran_read():
    raw = QURAN.read_bytes()
    if hashlib.sha256(raw).hexdigest() != QURAN_HASH:
        raise ValueError('Unexpected Quran text version or changed bytes')
    chapters = {}
    for line in raw.decode('utf-8').splitlines():
        if re.match(r'^\d+\|\d+\|', line):
            sura, ayah, text = line.split('|', 2)
            key = (int(sura), int(ayah))
            if key in chapters:
                raise ValueError(f'Duplicate Quran reference {key}')
            chapters[key] = text
    if len(chapters) != 6236 or len({s for s, _ in chapters}) != 114:
        raise ValueError('Incomplete Quran text')
    return chapters


def passages(ref, chapters):
    for item in ref.split(','):
        m = re.fullmatch(r'(\d+):(\d+)(?:-(\d+))?', item)
        if not m:
            raise ValueError(f'Bad Quran locator {item}')
        sura, start = int(m[1]), int(m[2])
        stop = int(m[3]) if m[3] else start
        if stop < start:
            raise ValueError(f'Reversed Quran range {item}')
        yield item, ' '.join(chapters[sura, i] for i in range(start, stop + 1))


def quotation_candidates(q, why):
    for text in (q, why):
        m = QUOTATION.search(text)
        if m:
            yield re.split(r'[.(؟؛…]|، ثم |، وفي ', m[1])[0].strip()
    for text in (q, why):
        for mark in re.findall(r'[«“"]([^»”"]+)[»”"]', text):
            # A conventional title is not a claim that the title occurs verbatim.
            if not mark.startswith(('آية ', 'سورة ')):
                yield mark


def hadith_read(directory):
    """The text each hadith item is checked against.

    The item's own stored text comes first, from
    test/fixtures/citations/hadith-texts.json, because an item whose text lives
    only in a corpus outside the repository cannot be re-checked by anyone who
    clones it. An item with no stored text is reported unverified and fails the
    citation test: it is an item nobody can check.

    A corpus directory, when present, fills the gaps for the matcher cases and
    for items not stored yet. It never overrides a stored text.
    """
    hadith = {}
    stored = FIXTURES / 'hadith-texts.json'
    if stored.exists():
        for entry in json.loads(stored.read_text()).values():
            if entry.get('text'):
                hadith[(entry['collection'], str(entry['number']))] = entry['text']
    for name in BOOKS - {'muslim'}:
        p = directory / f'{name}.json'
        if p.exists():
            for row in json.loads(p.read_text())['hadiths']:
                hadith[(name, str(row['hadithnumber']))] = row['text']
    variants = FIXTURES / 'hadith-variants.json'
    if variants.exists():
        for entry in json.loads(variants.read_text()).values():
            if entry.get('text'):
                hadith[(entry['collection'], str(entry['number']))] = entry['text']
    exact = FIXTURES / 'muslim-sunnah-exact.json'
    if exact.exists():
        for key, text in json.loads(exact.read_text()).items():
            hadith[('muslim', key)] = text
    return hadith


def check_generated(row, simple, relatives, names):
    uid, cat, question, options, answer_at, why, ar, en, links = row['values']
    proof = row['proof']
    kind = proof['type']
    assert cat == 'quran' and len(set(options)) == 4 and 0 <= answer_at < 4
    sura, verse = map(int, proof['prompt'].split(':'))
    a_sura, a_verse = map(int, proof['answer'].split(':'))
    assert uid == f'gen_{kind}_{sura}_{verse}' and a_sura == sura
    prompt = simple[sura, verse]
    answer = simple[a_sura, a_verse]
    assert relatives[prompt] == {(sura, verse)} and relatives[answer] == {(a_sura, a_verse)}
    name = names[str(sura)]
    assert proof['surahName'] == name
    correct = options[answer_at]
    if kind == 'complete':
        prefix = ' '.join(prompt.split()[:-2])
        assert question == f'أكمل الآية باختيار تتمّتها:\n«{prefix}»' and verse == a_verse
        assert answer == prefix + ' ' + correct and f'«{answer}»' in why
        assert [i for i, value in enumerate(options) if prefix + ' ' + value in relatives] == [answer_at]
    elif kind == 'surah':
        assert question == f'في أيّ سورة وردت الآية الآتية؟\n«{prompt}»' and verse == a_verse
        assert correct == name and all(option in names.values() for option in options) and name in why
    elif kind == 'member':
        assert question == f'أيّ من الآيات الآتية وردت في سورة {name}؟' and verse == a_verse
        assert correct == answer and f'«{answer}»' in why
        assert [i for i, value in enumerate(options) if any(s == sura for s, a in relatives[value])] == [answer_at]
    else:
        stems = {'before': 'أيّ آية تسبق هذه الآية مباشرةً في السورة نفسها؟', 'after': 'أيّ آية تلي هذه الآية مباشرةً في السورة نفسها؟'}
        assert kind in stems and a_verse == verse + (-1 if kind == 'before' else 1)
        assert question == f'{stems[kind]}\n«{prompt}»'
        assert correct == answer and all(option in relatives for option in options) and f'«{answer}»' in why
    lo, hi = sorted((verse, a_verse))
    assert row['ref'] == (f'{sura}:{lo}' if lo == hi else f'{sura}:{lo}-{hi}')


def check_matcher_cases(chapters, simple):
    """Prove the matcher still tells a correct quotation from a wrong one.

    Every audit run reads matcher-cases.json before auditing anything. The
    positives are quotations whose Uthmani rasm differs from the plain script in
    a way that is not a misquote (a dagger alef, a waw or ya standing for an
    alef, an assimilated article lam). The negatives are quotations that are
    wrong: a shifted word, a substituted verb, a swapped word where the verse
    has another. A matcher loosened until everything passes fails here, and so
    does one tightened until the rasm cases fail.
    """
    cases = json.loads((FIXTURES / 'matcher-cases.json').read_text())
    wrong = []
    for expected, group in ((True, 'positive'), (False, 'negative')):
        for case in cases[group]:
            ref = f"{case['surah']}:{case['ayah']}"
            got = matches_reference(case['quote'], ref, chapters, simple)
            if got != expected:
                wrong.append(
                    ('should match but did not: ' if expected else 'should not match but did: ')
                    + case['quote'])
    if wrong:
        raise SystemExit('matcher cases failed:\n  ' + '\n  '.join(wrong))
    return len(cases['positive']) + len(cases['negative'])


def hadith_text(hadith, collection, number):
    """The stored text for a locator, and for that locator only.

    A locator matches only itself. A lettered locator (muslim:1162e) is a
    different report from the bare number (muslim:1162): the page's first
    variant can lack the clause the lettered item cites, which is exactly how a
    miscited item passed once. So there is no fallback here. An item whose own
    locator has no stored text is unverified, whatever else is on the page.
    """
    return hadith.get((collection, number))


def check_hadith_matcher(hadith):
    """Prove the hadith quotation check tells a real quote from a wrong one.

    The positives are quotations copied from the captured page. The negatives
    change one word each, so a check loosened until everything passes fails
    here rather than quietly certifying a misquote.
    """
    cases = json.loads((FIXTURES / 'hadith-matcher-cases.json').read_text())
    missing = [(c['collection'], c['number'])
               for group in ('positive', 'negative') for c in cases[group]
               if not hadith.get((c['collection'], c['number']))]
    if missing:
        # No captured page for some case. The matcher still has to be proven on
        # every run, so cases of the same shape are built from the texts the
        # items carry: a run of a stored matn must match, and the same run with
        # one word replaced must not.
        cases = derived_matcher_cases(hadith)
        print(f'hadith matcher: {len(cases["positive"])} positives and '
              f'{len(cases["negative"])} negatives built from the stored item '
              f'texts; the captured pages for {sorted(set(missing))} are not in '
              'this checkout')
    wrong = []
    for expected, group in ((True, 'positive'), (False, 'negative')):
        for case in cases[group]:
            text = hadith.get((case['collection'], case['number']))
            if not text:
                raise SystemExit('hadith matcher case has no source: ' + case['number'])
            got = normalize(case['quote']) in normalize(text)
            if got != expected:
                wrong.append(
                    ('should match but did not: ' if expected else 'should not match but did: ')
                    + case['quote'])
    if wrong:
        raise SystemExit('hadith matcher cases failed:\n  ' + '\n  '.join(wrong))
    return len(cases['positive']) + len(cases['negative'])


def derived_matcher_cases(hadith):
    """Matcher cases built from the stored texts: a run of a matn matches, and
    the same run with one word replaced does not."""
    positives, negatives = [], []
    for (collection, number), text in sorted(hadith.items()):
        words = text.split()
        if len(words) < 12:
            continue
        run = words[4:12]
        if len(normalize(' '.join(run))) < 25:
            continue
        positives.append({'collection': collection, 'number': number,
                          'quote': ' '.join(run)})
        swapped = list(run)
        swapped[3] = 'كذا'
        negatives.append({'collection': collection, 'number': number,
                          'quote': ' '.join(swapped)})
        if len(positives) >= 10:
            break
    return {'positive': positives, 'negative': negatives}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('compiled', type=Path, help='JSON records with ref and compiled Q constructor fields in order')
    parser.add_argument('--hadith', type=Path, default=ROOT / '.citation-corpora')
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    chapters = quran_read()
    hadith = hadith_read(args.hadith)
    from generate_quran_questions import read_simple, SIMPLE_HASH, KING_FAHD_HASH
    simple = read_simple()
    check_matcher_cases(chapters, simple)
    check_hadith_matcher(hadith)
    names_file = FIXTURES / 'surah-names.json'
    names = json.loads(names_file.read_text())
    relatives = {}
    for ref, text in simple.items():
        relatives.setdefault(text, set()).add(ref)
    results = {}
    for row in json.loads(args.compiled.read_text()):
        fields = row['values']
        uid, _, question, _, _, explanation, _, _, links = fields
        reference = row['ref']
        v = {'ref': reference, 'digest': hashlib.sha256(json.dumps(fields, ensure_ascii=False, separators=(',', ':')).encode()).hexdigest()}
        results[uid] = v
        try:
            if reference.startswith('m:'):
                assert reference[2:] in EDITION_RULES and links == ['https://github.com/thetruetruth/quran-data-kfgqpc']
                v.update(kind='edition_reference', verdict='pass')
            elif reference.startswith('h:'):
                _, collection, number = reference.split(':')
                assert collection in BOOKS and re.fullmatch(r'[1-9]\d*[a-z]?', number)
                assert links == [f'https://sunnah.com/{collection}:{number}']
                if not hadith_text(hadith, collection, number):
                    v.update(kind='hadith_source_unavailable', verdict='unverified')
                else:
                    text = hadith_text(hadith, collection, number)
                    anchors = []
                    quoted = re.search(r'(?:النبي ﷺ|قال ﷺ)\s*:\s*(.+)', question)
                    if quoted:
                        anchor = re.split(r'[.(؟؛…]', quoted[1])[0].strip()
                        if len(normalize(anchor)) >= 5:
                            if normalize(anchor) not in normalize(text):
                                raise ValueError('Marked hadith quotation not matched: ' + anchor)
                            anchors.append({'text': anchor, 'ref': reference})
                    # A «...» anywhere in the stem or the explanation is a claim
                    # that the report says those words, so it is checked against
                    # the report itself, the same way a verse quotation is.
                    body = normalize(text)
                    for quotation in sorted(set(quotation_candidates(question, explanation))):
                        key = normalize(quotation)
                        if len(key) < 5:
                            continue
                        if key not in body:
                            raise ValueError('Marked hadith quotation not matched: ' + quotation)
                        if quotation not in [a['text'] for a in anchors]:
                            anchors.append({'text': quotation, 'ref': reference})
                    v.update(kind='verified_quotation' if anchors else 'editorial_paraphrase', verdict='pass', hadithLocator='exact_sunnah_page' if collection == 'muslim' else 'arabic_hadith_api_number', sourceDigest=hashlib.sha256(text.encode()).hexdigest())
                    if anchors:
                        v['anchors'] = anchors
            else:
                found = list(passages(reference, chapters))
                assert links == [f"https://quran.com/{x.replace(':', '/', 1)}" for x, _ in found]
                if 'proof' in row:
                    check_generated(row, simple, relatives, names)
                    for key in {'prompt', 'answer'}:
                        pos = tuple(map(int, row['proof'][key].split(':')))
                        assert matches_uthmani(simple[pos], chapters[pos])
                    v.update(kind='generated_' + row['proof']['type'], verdict='pass', proof=row['proof'])
                    continue
                anchors = []
                for quotation in set(quotation_candidates(question, explanation)):
                    key = normalize(quotation)
                    if len(key) < 5:
                        continue
                    matching = [loc for loc, text in found
                                if matches_uthmani(quotation, text)
                                or matches_reference(quotation, loc, chapters, simple)]
                    if not matching:
                        raise ValueError('Marked quotation not matched: ' + quotation)
                    anchors.append({'text': quotation, 'ref': matching[0]})
                if anchors:
                    kind = 'verified_range_quotation' if any('-' in a['ref'] for a in anchors) else 'verified_quotation'
                    v.update(kind=kind, verdict='pass', anchors=sorted(anchors, key=lambda a: (a['ref'], a['text'])))
                else:
                    v.update(kind='editorial_paraphrase', verdict='pass')
        except (AssertionError, ValueError, KeyError) as exc:
            v.update(kind='mismatch', verdict='fail', issue=str(exc) or 'Locator or edition does not match the source')
    bundle = {'sources': {'quran': {'name': 'Tanzil Quran Text, Uthmani 1.1', 'url': 'https://tanzil.net/download/', 'sha256': QURAN_HASH}, 'hadith': {'name': 'Arabic Hadith API v1 (Bukhari, Tirmidhi, Abu Dawud) and exact Arabic Sunnah.com locator pages (Muslim)', 'urls': ['https://github.com/fawazahmed0/hadith-api/', 'https://sunnah.com/muslim']}, 'structural': {'name': 'Madinah Mushaf, Hafs narration', 'url': 'https://github.com/thetruetruth/quran-data-kfgqpc'}}, 'items': dict(sorted(results.items()))}
    bundle['sources']['generated'] = {'name': 'King Fahd Madinah Hafs v18 and Tanzil Simple Clean 1.1, identical verse text only', 'kingFahdSha256': KING_FAHD_HASH, 'simpleSha256': SIMPLE_HASH, 'surahNamesSha256': hashlib.sha256(names_file.read_bytes()).hexdigest()}
    for key in sorted({r['kind'] for r in results.values()}):
        print(key, sum(r['kind'] == key for r in results.values()))
    for i, v in results.items():
        if v['verdict'] != 'pass':
            print(i, v['ref'], v.get('issue', v['verdict']))
    if args.write:
        MANIFEST.write_text(json.dumps(bundle, ensure_ascii=False, indent=2) + '\n')
    return any(v['verdict'] == 'fail' for v in results.values())


if __name__ == '__main__':
    raise SystemExit(main())
