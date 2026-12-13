
# Bump when this gate learns a shape it could not judge before: every declaration
# naming the old value goes STALE and has to be re-checked.
GATE_VERSION = '7'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Answer-key gate.

The option the shipped table marks correct must be the module's authored correct
answer, compared as text, in both locales. The explanation must match too: an
explanation that names the wrong number tells the same false fact twice.

    python3 tool/answer_key_gate.py [app_dir]     # exit 0 clean, 1 on any defect

Why text and not the stored index: the renderer rotates the option order per
question, so the index alone says nothing. A table can carry the right option
set, the right question text and the right explanation and still mark the wrong
option correct.

A green here means the module and the table agree. It does not mean the rows are worth shipping: a
module written from the table satisfies this gate while carrying rows nobody would keep - it went
green on hazwopercourse on Dec 11 2026 with six fictional-division questions and twelve "Practice
only:" prefixes still in the bank - so whether a row belongs stays a judgement, and no gate makes it.

Two quoting traps this reads for, because both produced false results once:
a value carrying an apostrophe is written in double quotes, and a value can be
long enough that the formatter wraps the key onto its own line.
"""
import ast
import importlib.util
import io
import os
import re
import sys

def _strings_file(app):
    # Three layouts ship in this family: 104 apps keep the table at lib/core/strings.dart, 15 at
    # lib/core/l10n/strings.dart and one at lib/l10n/strings.dart. A hard-coded path made this
    # gate crash on the other sixteen - a gate that cannot find the file it judges is measuring
    # nothing while reporting red, so find the file, print which one was read, and name the
    # absence when there is none.
    import glob
    hits = sorted(glob.glob(app + '/lib/**/strings.dart', recursive=True))
    if not hits:
        return None
    pref = [h for h in hits if h.endswith('/core/strings.dart')]
    return (pref or hits)[0]



_KV = re.compile(r"'([A-Za-z_0-9]+)':\s*(?:'((?:[^'\\]|\\.)*)'|\"((?:[^\"\\]|\\.)*)\")", re.S)


def _section(text, name):
    i = text.index('static const %s' % name)
    j = text.find('static const ', i + 10)
    return text[i:] if j < 0 else text[i:j]


def _unesc(v):
    # a Dart literal escapes an apostrophe and a dollar; both branches must be unescaped
    # the same way or every value containing one reads as a mismatch
    return v.replace("\\'", "'").replace('\\$', '$')


def _parse(section):
    out = {}
    for m in _KV.finditer(section):
        # keep the FIRST occurrence of a duplicated key: where a map after the Arabic table
        # repeats keys, the later one overwrote the locale value and every question reported
        # as differing
        if m.group(1) in out:
            continue
        out[m.group(1)] = _unesc(m.group(2) if m.group(2) is not None else m.group(3))
    return out


def _option_problems(qid, where, opts):
    """Two options a student cannot tell apart are one option shown twice.

    py-078 in pybasics shipped '2 4 ' beside '2 4'; js-043 shipped '[1,2,3]' beside
    '[ 1, 2, 3 ]'. Both read as two choices and are one. Reported two ways: equal once runs of
    whitespace collapse, and equal once all whitespace goes.
    """
    out = []
    def _norm(x):
        return ' '.join((x or '').split())
    def _tight(x):
        return ''.join((x or '').split())
    for i in range(len(opts)):
        for j in range(i + 1, len(opts)):
            if _norm(opts[i]) == _norm(opts[j]):
                out.append('%s (%s) has two identical options once whitespace is normalised: %r and %r'
                           % (qid, where, opts[i], opts[j]))
            elif _tight(opts[i]) == _tight(opts[j]):
                out.append('%s (%s) has two options that differ only in spacing: %r and %r'
                           % (qid, where, opts[i], opts[j]))
    return out


_SINGLE_KINDS = ('', 'single', 'mcq', 'single_choice', 'single-choice')


def _sequence_problems(qid, where, q):
    """An ordering row: the choices are authored in the correct order, and that order is the key.

    Six of these shipped in securityplusprep on Dec 13 2026 with 4, 5 and 7 steps. Read as a
    single-choice row, each one had the wrong number of choices and no answer index, so the gate
    reported 21 problems over 12 rows that were well formed. A duplicate step does make the
    order ambiguous, which is a real defect, so that is still checked here.
    """
    out = []
    ch = q.get('choices')
    if not isinstance(ch, list) or len(ch) < 3:
        out.append('%s (%s) is a sequence row with %s steps; an ordering needs at least three'
                   % (qid, where, len(ch) if isinstance(ch, list) else 'no'))
        return out
    for i, step in enumerate(ch):
        if not isinstance(step, str) or not step.strip():
            out.append('%s (%s) sequence step %d is empty' % (qid, where, i + 1))
    out.extend(_option_problems(qid, where + ' sequence', ch))
    if q.get('answer') is not None:
        out.append('%s (%s) is a sequence row that also records answer %r; the authored order is the '
                   'key, so an answer index here means the row was meant to be single-choice'
                   % (qid, where, q.get('answer')))
    return out


def _match_problems(qid, where, q):
    """A matching row: [left, right] pairs. Both sides must be unique, because a repeated left or
    right makes the pairing ambiguous for the student, not just for this gate."""
    out = []
    pr = q.get('pairs')
    if not isinstance(pr, list) or len(pr) < 3:
        out.append('%s (%s) is a match row with %s pairs; a matching needs at least three'
                   % (qid, where, len(pr) if isinstance(pr, list) else 'no'))
        return out
    lefts, rights = [], []
    for i, pair in enumerate(pr):
        if (not isinstance(pair, list) or len(pair) != 2
                or not all(isinstance(x, str) and x.strip() for x in pair)):
            out.append('%s (%s) pair %d is not two non-empty strings: %r' % (qid, where, i + 1, pair))
            continue
        lefts.append(' '.join(pair[0].split()))
        rights.append(' '.join(pair[1].split()))
    for side, vals in (('left', lefts), ('right', rights)):
        for v in sorted({x for x in vals if vals.count(x) > 1}):
            out.append('%s (%s) repeats %r on the %s side, so the pairing is ambiguous'
                       % (qid, where, v[:60], side))
    if q.get('answer') is not None:
        out.append('%s (%s) is a match row that also records answer %r; the pairs are the key, so an '
                   'answer index here means the row was meant to be single-choice'
                   % (qid, where, q.get('answer')))
    return out


def _json_bank(app):
    """Read a bank that ships as JSON assets under assets/questions.

    Several course apps keep their questions there rather than in a Python module or the
    strings table: a manifest listing the categories, and one JSON file per category. The
    asset names the fields id, q, choices, answer, explanation - not the Dart model's names.
    A category named in the manifest with no file behind it is a silently empty bank in the
    app (the repository hides categories under four questions), so it is a failure here.

    Read before the scripts/ path: a repo that ships JSON has no *_quiz.py, and checking for
    the module first made this gate report "nothing to judge" over a 124-question bank.

    Three row shapes ship in these banks, and each one is judged on its own key:
      single-choice (no type, or single/mcq)  the answer index must point into four choices
      sequence                                the authored order IS the key, so the steps must be
                                              distinct and at least three
      match                                   the pairs ARE the key, so both sides must be unique
    A row whose type this gate does not know is a failure, not a pass: reading an unknown shape
    as single-choice is what produced 21 false problems over 12 good rows on Dec 13 2026, and a
    gate that reports a number it did not measure is worse than no gate at all.
    """
    import glob as _g
    import json as _j
    hits = _g.glob(os.path.join(app, '**', 'assets', 'questions', 'manifest.json'), recursive=True)
    if not hits:
        return None
    root = os.path.dirname(hits[0])
    problems = []
    try:
        man = _j.load(io.open(hits[0], encoding='utf-8'))
    except ValueError as e:
        return ('assets/questions', 0, 0, ['manifest.json is not valid JSON: %s' % e])
    cats = [c.get('id') for c in (man.get('categories') or []) if isinstance(c, dict)]
    files = {}
    for f in sorted(_g.glob(os.path.join(root, '*.json'))):
        if os.path.basename(f) != 'manifest.json':
            files[os.path.splitext(os.path.basename(f))[0]] = f
    for c in cats:
        if c not in files:
            problems.append('manifest lists category %r but assets/questions/%s.json does not exist' % (c, c))
    for c in sorted(files):
        if c not in cats:
            problems.append('assets/questions/%s.json is not listed in the manifest' % c)
    nq = checked = n_seq = n_match = 0
    seen_ids, seen_text = {}, {}
    for c in sorted(files):
        try:
            bank = _j.load(io.open(files[c], encoding='utf-8'))
        except ValueError as e:
            problems.append('%s.json is not valid JSON: %s' % (c, e))
            continue
        if bank.get('category') not in (None, c):
            problems.append('%s.json says its category is %r' % (c, bank.get('category')))
        for q in (bank.get('questions') or []):
            nq += 1
            qid = q.get('id') or ('<no id in %s>' % c)
            kind = q.get('type')
            kind = kind.strip().lower() if isinstance(kind, str) else ''
            if kind in _SINGLE_KINDS:
                ch = q.get('choices') or []
                a = q.get('answer')
                if len(ch) != 4:
                    problems.append('%s (%s) has %d choices' % (qid, c, len(ch)))
                problems.extend(_option_problems(qid, c, ch))
                if not isinstance(a, int) or isinstance(a, bool) or not (0 <= a < max(len(ch), 1)):
                    problems.append('%s (%s) records answer %r, which is not an index into its %d choices'
                                    % (qid, c, a, len(ch)))
                else:
                    checked += 1
            elif kind == 'sequence':
                n_seq += 1
                problems.extend(_sequence_problems(qid, c, q))
            elif kind == 'match':
                n_match += 1
                problems.extend(_match_problems(qid, c, q))
            else:
                problems.append('%s (%s) records type %r, which this gate cannot judge: a shape it '
                                'does not know is not a pass, so either teach the gate or fix the row'
                                % (qid, c, q.get('type')))
            if not (q.get('q') or '').strip():
                problems.append('%s (%s) has no question text' % (qid, c))
            if not (q.get('explanation') or '').strip():
                problems.append('%s (%s) has no explanation' % (qid, c))
            if qid in seen_ids:
                problems.append('%s appears twice (%s and %s)' % (qid, seen_ids[qid], c))
            else:
                seen_ids[qid] = c
            txt = (q.get('q') or '').strip()
            if txt and txt in seen_text:
                problems.append('%s (%s) repeats the question asked at %s' % (qid, c, seen_text[txt]))
            elif txt:
                seen_text[txt] = qid
    shapes = 'single %d, sequence %d, match %d' % (nq - n_seq - n_match, n_seq, n_match)
    return ('assets/questions: %d categories, %d files; %s' % (len(cats), len(files), shapes), nq, checked, problems)


def _dart_scan(text, start, openers='([', closers=')]'):
    """Return (body, end) for the bracketed group that starts at text[start-1]."""
    depth = 1
    k = start
    quote = None
    while k < len(text) and depth:
        ch = text[k]
        if quote:
            if ch == '\\':
                k += 2
                continue
            if ch == quote:
                quote = None
        elif ch in ('"', "'"):
            quote = ch
        elif ch in openers:
            depth += 1
        elif ch in closers:
            depth -= 1
        k += 1
    return text[start:k - 1], k


def _dart_value(body, name):
    """The literal after `name:` in a Dart constructor call, as a Python value."""
    import re as _re
    m = _re.search(r'(?<![\w.])' + _re.escape(name) + r'\s*:\s*', body)
    if not m:
        return None
    i = m.end()
    if i >= len(body):
        return None
    ch = body[i]
    if ch in ('"', "'"):
        j = i + 1
        out = []
        while j < len(body):
            c = body[j]
            if c == '\\':
                nxt = body[j + 1]
                out.append({'n': '\n', 't': '\t', "'": "'", '"': '"', '\\': '\\', '$': '$'}.get(nxt, nxt))
                j += 2
                continue
            if c == ch:
                break
            out.append(c)
            j += 1
        return ''.join(out)
    if ch == '[':
        inner, _end = _dart_scan(body, i + 1)
        items, k, quote = [], 0, None
        cur = []
        while k < len(inner):
            c = inner[k]
            if quote:
                if c == '\\':
                    cur.append(inner[k + 1]); k += 2; continue
                if c == quote:
                    items.append(''.join(cur)); cur = []; quote = None
                else:
                    cur.append(c)
            elif c in ('"', "'"):
                quote = c
            k += 1
        return items
    m2 = _re.match(r'-?\d+', body[i:])
    return int(m2.group(0)) if m2 else None


def _dart_args(body):
    """Split a positional argument list at top-level commas, keeping literals whole."""
    out, cur, depth, quote, k = [], [], 0, None, 0
    while k < len(body):
        ch = body[k]
        if quote:
            cur.append(ch)
            if ch == '\\':
                cur.append(body[k + 1]); k += 2; continue
            if ch == quote:
                quote = None
            k += 1
            continue
        if ch in ('"', "'"):
            quote = ch; cur.append(ch); k += 1; continue
        if ch in '([{':
            depth += 1
        elif ch in ')]}':
            depth -= 1
        if ch == ',' and depth == 0:
            out.append(''.join(cur).strip()); cur = []; k += 1; continue
        cur.append(ch); k += 1
    if ''.join(cur).strip():
        out.append(''.join(cur).strip())
    return out


def _dart_literal(src):
    """A Dart literal as a Python value: a string, a list of them, or an int."""
    s = (src or '').strip()
    if not s:
        return None
    if s[0] in ('"', "'"):
        q, out, k = s[0], [], 1
        while k < len(s):
            c = s[k]
            if c == '\\':
                out.append({'n': '\n', 't': '\t', "'": "'", '"': '"', '\\': '\\', '$': '$'}.get(s[k + 1], s[k + 1]))
                k += 2
                continue
            if c == q:
                break
            out.append(c); k += 1
        return ''.join(out)
    if s[0] == '[':
        inner, _end = _dart_scan(s, 1)
        return [_dart_literal(x) for x in _dart_args(inner)]
    if re.match(r'-?\d+$', s):
        return int(s)
    return None


def _dart_ctor_names(text, cls):
    """The positional parameter names of `const <cls>(...)`, in order."""
    m = re.search(r'const\s+' + re.escape(cls) + r'\s*\(([^)]*)\)', text, re.S)
    if not m:
        return None
    names = re.findall(r'this\.([A-Za-z_]\w*)', m.group(1))
    return names or None


def _dart_role(names):
    """Which constructor parameter carries the id, the question, the options, the key, the reason."""
    role = {}
    for i, n in enumerate(names):
        ln = n.lower()
        if ln == 'id':
            role['id'] = i
        elif ln in ('q', 'question', 'text', 'qtext', 'prompt'):
            role['q'] = i
        elif ln in ('options', 'choices', 'opts', 'answers'):
            role['options'] = i
        elif ln in ('answer', 'correct', 'key', 'answerindex', 'correctindex'):
            role['answer'] = i
        elif ln in ('why', 'explanation', 'exp', 'reason'):
            role['explanation'] = i
    return role


def _dart_parts(path, text):
    """The file plus every `part` it declares, because a bank can be split across them."""
    out, d = [text], os.path.dirname(path)
    for m in re.finditer(r"^\s*part\s+'([^']+)'\s*;", text, re.M):
        sub = os.path.join(d, m.group(1))
        if os.path.exists(sub):
            out.append(io.open(sub, encoding='utf-8').read())
    return out


def _dart_positional_rows(texts, cls):
    """Rows written as positional `Cls(...)` consts, one value list each."""
    rows = []
    pat = cls + '('
    for text in texts:
        i = 0
        while True:
            i = text.find(pat, i)
            if i < 0:
                break
            before = text[max(0, i - 14):i]
            if re.search(r'(class|const)\s*$', before) or (i and (text[i - 1].isalnum() or text[i - 1] == '_')):
                i += len(pat)
                continue
            body, end = _dart_scan(text, i + len(pat))
            rows.append(([_dart_literal(a) for a in _dart_args(body)], body))
            i = end
    return rows


def _dart_positional_bank(path, text):
    """A bank authored as positional consts, judged on the field the constructor puts the key in.

    islamicquiz keeps 518 reviewed rows and 589 generated rows this way, split across a `part`
    file. The named-Question reader found the file, found no rows, and reported 0 questions, so
    that app shipped with no key check at all. A shape the gate cannot read is not a pass: it is
    a bank nobody is judging.
    """
    texts = _dart_parts(path, text)
    m = re.search(r'class\s+([A-Z]\w*)\s*\{', text)
    if not m:
        return None
    cls = m.group(1)
    names = _dart_ctor_names(text, cls)
    if not names:
        return None
    role = _dart_role(names)
    rows = _dart_positional_rows(texts, cls)
    if not rows:
        return None
    rel = os.path.relpath(path, os.path.dirname(os.path.dirname(os.path.dirname(path))))
    problems = []
    missing = [r for r in ('options', 'answer') if r not in role]
    if missing:
        problems.append('the %s(...) constructor does not name a %s field, so this gate cannot find '
                        'the key in %d rows and will not pretend they passed'
                        % (cls, ' or '.join(missing), len(rows)))
    seen_ids, seen_q = {}, {}
    checked = 0
    for n, (vals, body) in enumerate(rows, 1):
        if len(vals) != len(names):
            problems.append('row %d has %d arguments; %s(...) takes %d, so at least one value is '
                            'missing or extra and the row cannot be read'
                            % (n, len(vals), cls, len(names)))
            continue
        def get(r):
            return vals[role[r]] if r in role else None
        qid = get('id') or ('<row %d without id>' % n)
        opts = get('options')
        if not isinstance(opts, list) or len(opts) != 4:
            problems.append('%s has %s choices' % (qid, len(opts) if isinstance(opts, list) else 'no'))
        else:
            problems.extend(_option_problems(qid, rel, opts))
        a = get('answer')
        if not isinstance(a, int) or isinstance(a, bool) or not (0 <= a < max(len(opts or []), 1)):
            problems.append('%s records answer %r, which is not an index into its %s choices'
                            % (qid, a, len(opts) if isinstance(opts, list) else 'no'))
        else:
            checked += 1
        if not (get('q') or '').strip():
            problems.append('%s has no question text' % qid)
        if 'explanation' in role and not (get('explanation') or '').strip():
            problems.append('%s has no explanation' % qid)
        if qid in seen_ids:
            problems.append('%s appears twice' % qid)
        seen_ids[qid] = True
        qt = (get('q') or '').strip()
        if qt and qt in seen_q:
            problems.append('%s repeats the question asked at %s' % (qid, seen_q[qt]))
        elif qt:
            seen_q[qt] = qid
    label = '%s; positional %s(...) rows %d' % (rel, cls, len(rows))
    return (label, len(rows), checked, problems)


def _dart_bank(app):
    """Read a bank authored as Dart consts, named `Question(...)` or positional `Q(...)`.

    Two shapes ship. One app keeps named `Question(...)` rows in lib/data/questions.dart and
    records the correct index per row. islamicquiz keeps positional rows across
    lib/core/questions.dart and the `part` file it declares. Both are judged here, and a file
    whose shape neither reader understands is a failure, never a silent zero.
    """
    import glob as _g
    hits = _g.glob(os.path.join(app, '**', 'lib', '**', 'questions.dart'), recursive=True)
    if not hits:
        return None
    path = hits[0]
    text = io.open(path, encoding='utf-8').read()
    problems = []
    rows = []
    i = 0
    while True:
        i = text.find('Question(', i)
        if i < 0:
            break
        body, end = _dart_scan(text, i + len('Question('))
        row = {k: _dart_value(body, k) for k in
               ('id', 'qEn', 'qAr', 'choicesEn', 'choicesAr', 'correct', 'expEn', 'expAr')}
        # `class Question {` and the constructor `const Question({...})` match the same text
        # and hold no data; only a block that carries an id or a question is a row.
        if row['id'] is None and row['qEn'] is None:
            i = end
            continue
        rows.append(row)
        i = end
    if not rows:
        pos = _dart_positional_bank(path, text)
        if pos is not None:
            return pos
        return (os.path.relpath(path, app), 0, 0,
                ['no Question(...) or positional rows found in %s, so this gate read none of its '
                 'questions: an unreadable shape is a bank nobody is judging'
                 % os.path.relpath(path, app)])
    seen_ids, seen_q = {}, {}
    checked = 0
    for r in rows:
        qid = r.get('id') or '<row without id>'
        ce, ca = r.get('choicesEn') or [], r.get('choicesAr') or []
        if len(ce) != 4:
            problems.append('%s has %d English choices' % (qid, len(ce)))
        if len(ca) != 4:
            problems.append('%s has %d Arabic choices' % (qid, len(ca)))
        problems.extend(_option_problems(qid, 'en', ce))
        problems.extend(_option_problems(qid, 'ar', ca))
        c = r.get('correct')
        if not isinstance(c, int) or not (0 <= c < max(len(ce), 1)):
            problems.append('%s records correct %r, which is not an index into its %d choices'
                            % (qid, c, len(ce)))
        else:
            checked += 1
        for f in ('qEn', 'qAr', 'expEn', 'expAr'):
            if not (r.get(f) or '').strip():
                problems.append('%s has an empty %s' % (qid, f))
        if qid in seen_ids:
            problems.append('%s appears twice' % qid)
        seen_ids[qid] = True
        q = (r.get('qEn') or '').strip()
        if q and q in seen_q:
            problems.append('%s repeats the question asked at %s' % (qid, seen_q[q]))
        elif q:
            seen_q[q] = qid
    return (os.path.relpath(path, app) + '; named Question(...) rows %d' % len(rows), len(rows), checked, problems)


def _quiz_module(app):
    d = os.path.join(app, 'scripts')
    if not os.path.isdir(d):
        import gate_scope
        sys.exit(gate_scope.declare_or_fail(app, 'answer_key', GATE_VERSION,
            'FAIL %s: no scripts directory, so there is no generator and no bank to check' % app))
    for name in sorted(os.listdir(d)):
        if name.endswith('_quiz.py'):
            path = os.path.join(d, name)
            spec = importlib.util.spec_from_file_location('q_' + name[:-3], path)
            m = importlib.util.module_from_spec(spec)
            import pathlib as _pl
            m.D = _pl.Path(d)
            spec.loader.exec_module(m)
            if hasattr(m, 'F'):
                return name, m.F
    import gate_scope
    why = gate_scope.reason_for(app, 'answer_key', GATE_VERSION)
    if why:
        print('NOT APPLICABLE answer_key: %s' % why)
        sys.exit(0)
    raise SystemExit('FAIL %s: no *_quiz.py exposing F in %s' % (app, d))


def _bank(app):
    """The question bank the app is actually built from, and the slots it computed.

    One *_quiz.py is not the bank. scholarshipguide appends eleven practice rows to F
    inside generate_sch.py, between two exec calls, and loans_content.py only runs after
    L and both() exist; homerepaircourse keeps its bank in Q and rotates each question's
    options while writing. Reading one module therefore compares 48 shipped questions
    against 29 and calls the difference a content loss. modchain runs the app's own
    generators in a throwaway copy and hands back the namespace they left, which is the
    bank by definition. The single-module read stays as the fallback for an app with no
    generator, or one whose generator will not run.
    """
    try:
        import modchain
    except Exception:
        modchain = None
    if modchain is not None:
        try:
            ns = modchain.build(app)
        except Exception:
            ns = {}
        # F and Q are both banks in this fleet: homerepaircourse builds F for part of its
        # questions and Q for all of them, so the longer one is the bank.
        F = ns.get('F') or []
        Q = ns.get('Q') or []
        if hasattr(Q, '__len__') and len(Q) > len(F):
            F = Q
        if F:
            files = ns.get('_modchain_files') or ['generator']
            return 'generator: ' + ', '.join(files), F, ns.get('slots')
    name, F = _quiz_module(app)
    return name, F, None


def check(app):
    """Return (quiz module name, question count, marked positions read, problems)."""
    app = os.path.abspath(app)
    import gate_scope
    status, text = gate_scope.check(app, 'answer_key', GATE_VERSION)
    if status == 'stale':
        print('STALE DECLARATION answer_key: %s' % text)
        raise SystemExit(1)
    jb = _json_bank(app)
    if jb is not None:
        if status == 'ok':
            raise SystemExit('FAIL %s: tool/gate_scope.tsv declares answer_key not applicable, '
                             'but %s carries %d questions this gate now reads'
                             % (app, jb[0], jb[1]))
        return jb
    db = _dart_bank(app)
    if db is not None:
        if status == 'ok':
            raise SystemExit('FAIL %s: tool/gate_scope.tsv declares answer_key not applicable, '
                             'but %s carries %d questions this gate now reads'
                             % (app, db[0], db[1]))
        return db
    name, F, slots = _bank(app)
    if status == 'ok':
        raise SystemExit('FAIL %s: tool/gate_scope.tsv declares answer_key not applicable, '
                         'but scripts/%s exposes %d questions this gate now reads'
                         % (app, name, len(F)))
    f = _strings_file(app)
    if not f:
        raise SystemExit('FAIL %s: no lib/**/strings.dart, so this gate has no table to read' % app)
    print('table: %s' % os.path.relpath(f, app))
    table = io.open(f, encoding='utf-8').read()
    course = io.open(os.path.join(app, 'lib/core/course_data.dart'), encoding='utf-8').read()
    en = _parse(_section(table, '_en'))
    ar = _parse(_section(table, '_ar'))
    m = re.search(r'const quizCorrect = (\[[^\]]*\])', course)
    if not m:
        raise SystemExit('no quizCorrect array in course_data.dart')
    keys = ast.literal_eval(m.group(1).replace('\n', ' '))
    problems = []
    if len(keys) != len(F):
        problems.append('quizCorrect has %d entries, the bank has %d questions'
                        % (len(keys), len(F)))
    if slots is not None:
        if len(slots) != len(keys):
            problems.append('the generator computed %d slots, the table marks %d'
                            % (len(slots), len(keys)))
        else:
            moved = [i for i, (a, b) in enumerate(zip(slots, keys)) if a != b]
            if moved:
                problems.append('quizCorrect disagrees with the slots the generator computed '
                                'at %d question(s), first q%d: table %d, generator %d'
                                % (len(moved), moved[0], keys[moved[0]], slots[moved[0]]))
    checked = 0
    for i, q in enumerate(F):
        if len(q) < 12:
            # Q shape: (en text, en option list, slot, en explanation, ar text,
            # ar option list, ar explanation). The options arrive as a list and the slot is
            # shared by both locales, which is how homerepaircourse writes its bank. Compare
            # the option list in order, then the text the slot marks.
            prefix = 'q%d' % i
            for lang, table_, qtext, opts, explain, slot in (
                    ('en', en, q[0], q[1], q[3], q[2]),
                    ('ar', ar, q[4], q[5], q[6], q[2])):
                if table_.get(prefix) != qtext:
                    problems.append('%s %s question text differs from the module' % (prefix, lang))
                have = [table_.get('%s_a%d' % (prefix, j)) for j in range(len(opts))]
                if have != list(opts):
                    problems.append('%s %s options differ from the module' % (prefix, lang))
                    continue
                if table_.get(prefix + '_x') != explain:
                    problems.append('%s %s explanation differs from the module: table %r, module %r'
                                    % (prefix, lang, (table_.get(prefix + '_x') or '')[:70], explain[:70]))
                marked = table_.get('%s_a%d' % (prefix, slot))
                checked += 1
                if marked != list(opts)[slot]:
                    problems.append('%s %s marks %r correct; the module says %r'
                                    % (prefix, lang, marked, list(opts)[slot]))
            continue
        module_options = [q[1], q[2], q[3], q[4]]
        problems.extend(_option_problems('q%d' % i, 'module', module_options))
        for lang, table_, qtext, correct, explain in (
                ('en', en, q[0], q[1], q[5]),
                ('ar', ar, q[6], q[7], q[11])):
            prefix = 'q%d' % i
            if table_.get(prefix) is None:
                problems.append('%s missing from the %s table' % (prefix, lang))
                continue
            if table_[prefix] != qtext:
                problems.append('%s %s question text differs from the module' % (prefix, lang))
            have = [j for j in range(8) if '%s_a%d' % (prefix, j) in table_]
            if len(have) != len(module_options):
                problems.append('%s %s has %d options; the module authors %d'
                                % (prefix, lang, len(have), len(module_options)))
                continue
            if table_.get(prefix + '_x') != explain:
                problems.append('%s %s explanation differs from the module: table %r, module %r'
                                % (prefix, lang, (table_.get(prefix + '_x') or '')[:70], explain[:70]))
            if i >= len(keys):
                continue
            marked = table_.get('%s_a%d' % (prefix, keys[i]))
            checked += 1
            if marked is None:
                problems.append('%s %s marks option %d, which the table does not have'
                                % (prefix, lang, keys[i]))
            elif marked != correct:
                problems.append('%s %s marks %r correct; the module says %r'
                                % (prefix, lang, marked, correct))
    return name, len(F), checked, problems


def main():
    app = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
    name, nq, checked, problems = check(app)
    label = os.path.basename(os.path.abspath(app).rstrip('/'))
    if problems:
        print('FAIL %s: %d problems against %d questions (%s)'
              % (label, len(problems), nq, name))
        for p in problems[:12]:
            print('  ' + p)
        if len(problems) > 12:
            print('  ... %d more' % (len(problems) - 12))
        return 1
    if 'positional' in name:
        print('ok %s: %d questions, %d with a correct index into four choices, no repeated id or '
              'question, no empty text or explanation (%s)' % (label, nq, checked, name))
        return 0
    if name.endswith('questions.dart'):
        print('ok %s: %d questions, %d with a correct index into four choices, four English and '
              'four Arabic choices each, no repeated id or question, no empty text or explanation (%s)'
              % (label, nq, checked, name))
        return 0
    if name.startswith('assets/questions'):
        print('ok %s: %d questions, %d with a recorded answer index and four choices, no repeated '
              'id or question, no empty text, manifest and folder agree (%s)'
              % (label, nq, checked, name))
        return 0
    print('ok %s: %d questions, %d marked positions, all options, explanations and keys match the module (%s)'
          % (label, nq, checked, name))
    return 0


if __name__ == '__main__':
    sys.exit(main())
