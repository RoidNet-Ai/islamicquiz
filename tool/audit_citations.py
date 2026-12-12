#!/usr/bin/env python3
"""Offline audit of the compiled quiz records. See docs/citation-audit.md."""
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
    # Dagger alef and small ya represent letters omitted in Uthmani rasm;
    # normalized display quotes may write those letters in plain script.
    # Find a contiguous source substring using a finite-state scan instead of
    # stripping arbitrary letters from the quote.
    tokens = list(v)
    for start, c in enumerate(tokens):
        if c not in {q[0], '\u0670', '\u06e7'}:
            continue
        offsets = {0}
        for letter in tokens[start:start + len(q) * 2 + 3]:
            if letter in '\u0670\u06e7':
                rendered = {'\u0670': 'ا', '\u06e7': 'ي'}[letter]
                offsets |= {i + 1 for i in offsets if i < len(q) and q[i] == rendered}
            else:
                offsets = {i + 1 for i in offsets if i < len(q) and q[i] == letter}
            if len(q) in offsets:
                return True
            if not offsets:
                break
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
    hadith = {}
    for name in BOOKS - {'muslim'}:
        p = directory / f'{name}.json'
        if p.exists():
            for row in json.loads(p.read_text())['hadiths']:
                hadith[(name, str(row['hadithnumber']))] = row['text']
    exact = directory / 'muslim-sunnah-exact.json'
    if exact.exists():
        for key, text in json.loads(exact.read_text()).items():
            hadith[('muslim', key)] = text
    return hadith


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('compiled', type=Path, help='JSON records with ref and compiled Q constructor fields in order')
    parser.add_argument('--hadith', type=Path, default=ROOT / '.citation-corpora')
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    chapters = quran_read()
    hadith = hadith_read(args.hadith)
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
                if not hadith.get((collection, number)):
                    v.update(kind='hadith_source_unavailable', verdict='unverified')
                else:
                    text = hadith[collection, number]
                    anchors = []
                    quoted = re.search(r'(?:النبي ﷺ|قال ﷺ)\s*:\s*(.+)', question)
                    if quoted:
                        anchor = re.split(r'[.(؟؛…]', quoted[1])[0].strip()
                        if len(normalize(anchor)) >= 5:
                            if normalize(anchor) not in normalize(text):
                                raise ValueError('Marked hadith quotation not matched: ' + anchor)
                            anchors.append({'text': anchor, 'ref': reference})
                    v.update(kind='verified_quotation' if anchors else 'editorial_paraphrase', verdict='pass', hadithLocator='exact_sunnah_page' if collection == 'muslim' else 'arabic_hadith_api_number', sourceDigest=hashlib.sha256(text.encode()).hexdigest())
                    if anchors:
                        v['anchors'] = anchors
            else:
                found = list(passages(reference, chapters))
                assert links == [f"https://quran.com/{x.replace(':', '/', 1)}" for x, _ in found]
                anchors = []
                for quotation in set(quotation_candidates(question, explanation)):
                    key = normalize(quotation)
                    if len(key) < 5:
                        continue
                    matching = [loc for loc, text in found if matches_uthmani(quotation, text)]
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
