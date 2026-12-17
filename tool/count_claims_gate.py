#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Count-claims gate.

Every "N questions" claim a repo makes about the size of its bank, in its store copy, fastlane
metadata or README, must equal the number of rows the bank actually ships.

Why: awscloudpractitioner's listing said 600 questions while the bank held 1,107. The copy was
correct when it was written and then the bank grew four times (600 -> 718 -> 1,015 -> 1,074 ->
1,107) without anyone touching the store text, so the listing understated the app by 507 rows. A
bank that grows silently makes its own advertising wrong, and nothing about a build notices.

    python3 tool/count_claims_gate.py [app_dir]     # exit 0 clean, 1 on any mismatch

A release note is not a listing. `fastlane/metadata/<locale>/changelogs/*` and every
`release_notes.txt` describe one release: "1,136 questions" was true on the day that release
shipped, and "10 new questions every day" says how fast the bank grows, not how big it is.
Comparing either with today's bank invents a defect out of a correct sentence, and a gate that
fails on a correct sentence hides the real ones behind it. So those files are read, printed and
never compared. The listing itself (title, short and full description, promotional text, store
copy, README) still is: that is where a claim about the bank is made.

Five kinds of number are read but not compared, and every exemption is printed, because a silent
exemption is how a check stops checking:
  - a number a per-day or per-release phrase turns into a rate ("10 new questions every day",
    "20 questions each release", "10 أسئلة جديدة كل يوم"). This is tested on every line of every
    file, changelogs included, so a rate can never be read as a total even where a changelog is
    read at all.
  - a number on a line from a release note (a changelog or a What's New field)
  - a line that also states a duration ("90 minutes for 65 questions") is a mock length
  - a number introduced by a threshold word ("categories under 10 questions are hidden")
  - a line carrying the marker `count-claim-exempt`, with its reason after the marker

The bank is read with the same readers the answer-key gate uses, so a repo whose bank is JSON
assets, named Dart consts or positional Dart consts is compared on the same row count that gate
judges.
"""
import io
import os
import re
import sys

GATE_VERSION = '1'

# the number must stand on its own: "CLF-C02 practice questions" is an exam code, not a count
CLAIM = re.compile(r'(?<![\w-])(\d[\d,]*)\+?\s+(?:original |practice |sourced )*questions', re.I)
AR_CLAIM = re.compile(r'(?<![\w-])(\d[\d,]*)\+?\s*(?:سؤال|أسئلة)')
THRESHOLD = re.compile(r'(?:under|fewer than|less than|at least|over|more than|up to)\s+$', re.I)
DURATION = re.compile(r'\b\d+\s*(?:minutes?|mins?|hours?|seconds?|دقيقة|دقائق|ساعة)\b', re.I)
MARKER = re.compile(r'count-claim-exempt')

# Files that describe a release, not the size of the bank.
RELEASE_NOTE_DIRS = ('changelogs',)
RELEASE_NOTE_FILES = ('release_notes.txt',)

# A per-day or per-release phrase makes a count a rate. The few words that may sit between the
# count and that phrase are the ones that say what the count is of: "10 new questions every day",
# "20 added questions each release", "10 أسئلة جديدة كل يوم".
FILLER = r'(?:new|fresh|added|extra|more|جديد|جديدة|إضافي|إضافية)'
PERIOD_EN = r'(?:day|week|month|year|release|update|version|build)'
PERIOD_AR = r'(?:يوم|أسبوع|شهر|سنة|إصدار|تحديث|نسخة)'
PERIODIC = (
    r'(?:every|each|per|once\s+a|a|an)\s+' + PERIOD_EN +
    r'|(?:daily|weekly|monthly|yearly)'
    r'|(?:in|with)\s+(?:this|each|every)\s+(?:release|update|version|build)'
    r'|ل?كل\s+' + PERIOD_AR +
    r'|في\s+' + PERIOD_AR +
    r'|(?:يومي|أسبوعي|شهري|سنوي)(?:ا|اً|ًا)?'
)
# Anchored on the count, so "1,136 questions, plus a daily challenge" stays a bank claim: the rate
# has to attach to the number, not merely share its line.
RATE_AFTER = re.compile(r'^\s*(?:' + FILLER + r'\s+)*,?\s*(?:' + PERIODIC + r')', re.I)
RATE_BEFORE = re.compile(r'(?:' + PERIODIC + r')\s*:?\s*$', re.I)

# store copy, fastlane metadata and the README are the files that become a listing. docs/ is left
# out on purpose: a figure there can be a guard's own coverage ("1,143 questions checked") rather
# than the size of the bank, and a gate that cannot tell those apart would fail on a correct number.
SCAN_DIRS = ('store', 'fastlane')
TEXT_EXT = ('.txt', '.md', '.json', '.yaml', '.yml')


def _files(app):
    """Every text file a listing claim can live in: store copy, fastlane metadata, README."""
    out = []
    for root, dirs, names in os.walk(app):
        dirs[:] = [d for d in dirs if d not in ('.git', 'build', 'node_modules', '.dart_tool')]
        rel = os.path.relpath(root, app)
        top = rel.split(os.sep)[0]
        for n in names:
            r = os.path.relpath(os.path.join(root, n), app)
            if not n.lower().endswith(TEXT_EXT):
                continue
            if top in SCAN_DIRS or r.lower() in ('readme.md', 'readme.txt'):
                out.append(r)
    return sorted(out)


def is_release_note(rel):
    """True for a file that describes one release: a changelog or a What's New field."""
    parts = [p.lower() for p in rel.split(os.sep)]
    if parts[-1] in RELEASE_NOTE_FILES:
        return True
    return any(p in RELEASE_NOTE_DIRS for p in parts[:-1])


def bank_rows(app):
    """How many rows the bank ships, or None when this repo has no bank to compare against."""
    import answer_key_gate as akg
    jb = akg._json_bank(app)
    if jb is not None:
        return jb[1], jb[0]
    db = akg._dart_bank(app)
    if db is not None:
        return db[1], db[0]
    return None, None


def claims_in(line):
    """Every numeric question-count claim on a line, in English or Arabic, as (start, end, value,
    phrase)."""
    out = []
    for rx in (CLAIM, AR_CLAIM):
        for m in rx.finditer(line):
            out.append((m.start(), m.end(), int(m.group(1).replace(',', '')), m.group(0).strip()))
    return out


def rate_phrase(line, start, end):
    """The per-day or per-release phrase that makes this count a rate, or None.

    Read on the line itself rather than by file kind, so the rule holds in a changelog, in a
    listing and in a README alike.
    """
    m = RATE_AFTER.match(line[end:])
    if m:
        return ' '.join(m.group(0).split()).lstrip(', ')
    m = RATE_BEFORE.search(line[:start])
    if m:
        return ' '.join(m.group(0).split()).rstrip(': ')
    return None


def check(app):
    """Return (claims compared, exemptions, problems)."""
    app = os.path.abspath(app)
    rows, where = bank_rows(app)
    if rows is None:
        return None
    compared, exempt, problems = 0, [], []
    for rel in _files(app):
        try:
            lines = io.open(os.path.join(app, rel), encoding='utf-8', errors='replace').read().splitlines()
        except OSError:
            continue
        note = is_release_note(rel)
        for n, line in enumerate(lines, 1):
            for start, end, value, phrase in claims_in(line):
                if MARKER.search(line):
                    exempt.append('%s:%d %s (marker)' % (rel, n, phrase))
                    continue
                rate = rate_phrase(line, start, end)
                if rate:
                    exempt.append('%s:%d %s (a rate, "%s", not the size of the bank)'
                                  % (rel, n, phrase, rate))
                    continue
                if note:
                    exempt.append('%s:%d %s (release note: describes one release, not the bank)'
                                  % (rel, n, phrase))
                    continue
                if THRESHOLD.search(line[:start]):
                    exempt.append('%s:%d %s (threshold)' % (rel, n, phrase))
                    continue
                if DURATION.search(line):
                    exempt.append('%s:%d %s (a duration is stated on the line)' % (rel, n, phrase))
                    continue
                compared += 1
                if value != rows:
                    problems.append('%s:%d claims %d questions; the bank ships %d (%s)'
                                    % (rel, n, value, rows, where))
    return compared, exempt, problems


def main():
    app = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
    label = os.path.basename(os.path.abspath(app).rstrip('/'))
    import gate_scope
    status, text = gate_scope.check(os.path.abspath(app), 'count_claims', GATE_VERSION)
    if status == 'stale':
        print('STALE DECLARATION count_claims: %s' % text)
        return 1
    result = check(app)
    if result is None:
        if status == 'ok':
            print('NOT APPLICABLE count_claims (declared for gate version %s): %s' % (GATE_VERSION, text))
            return 0
        why = gate_scope.reason_for(os.path.abspath(app), 'count_claims', GATE_VERSION)
        if why:
            print('NOT APPLICABLE count_claims: %s' % why)
            return 0
        print('FAIL %s: no question bank, so a question-count claim here cannot be checked '
              'against anything' % label)
        return 1
    compared, exempt, problems = result
    rows, where = bank_rows(app)
    for e in exempt:
        print('  exempt %s' % e)
    if problems:
        print('FAIL %s: %d of %d question-count claims disagree with the bank (%d rows, %s)'
              % (label, len(problems), compared, rows, where))
        for p in problems:
            print('  ' + p)
        return 1
    print('ok %s: %d question-count claims, all equal to the bank (%d rows, %s); %d read and not '
          'compared' % (label, compared, rows, where, len(exempt)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
