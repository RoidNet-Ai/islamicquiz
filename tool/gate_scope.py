# -*- coding: utf-8 -*-
"""A repo's declaration of which gates do not apply to it, and why - pinned to a gate version.

Some repos genuinely have nothing for a gate to judge: an app with no quiz has no bank, so
answer_key has no rows; a hand-authored table with no module blocks has no block ownership to
prove. Leaving those red says the repo is broken when it is not, and skipping them silently
says a gate passed when it never ran.

So the repo declares it, in tool/gate_scope.tsv, one row per gate:

    <gate>	<gate version>	<reason>

The version is the one the gate printed when the row was written (GATE_VERSION in the gate).
It is there because a declaration is a claim about a gate, and a gate that learns a new shape
makes old claims false: on 2026-12-11 four repos declared answer_key not applicable because
their bank was not in the shape the gate could read, and the next day the gate learned to read
assets/questions JSON and those four shipped 124, 126, 78 and 124 questions it now judges. A
declaration that cannot go stale is a silent exemption.

So:
  version matches    -> NOT APPLICABLE <gate> (declared for gate version X): <reason>, exit 0
  version differs    -> STALE DECLARATION <gate>: declared for X, this gate is Y; re-check it
                        and update the row, exit 1
  no version column  -> same as a stale row: an unstamped claim cannot be trusted, exit 1
  no row             -> the gate fails as it always did
"""
import os

FILENAME = 'tool/gate_scope.tsv'


def _rows(app):
    path = os.path.join(app, FILENAME)
    if not os.path.exists(path):
        return []
    out = []
    with open(path, encoding='utf-8') as fh:
        for line in fh:
            line = line.rstrip('\n')
            if not line or line.startswith('#'):
                continue
            parts = [p.strip() for p in line.split('\t')]
            if len(parts) < 2:
                continue
            gate = parts[0]
            if len(parts) >= 3:
                out.append((gate, parts[1], parts[2]))
            else:
                out.append((gate, '', parts[1]))
    return out


def check(app, gate, current_version):
    """(status, text): 'none', 'ok' with the reason, or 'stale' with what to do."""
    for g, ver, why in _rows(app):
        if g != gate:
            continue
        if ver != current_version:
            return ('stale', 'declared for gate version %s, this gate is %s; re-check whether %s '
                             'still has nothing to judge, then update the row in %s'
                             % (ver or '(none)', current_version, gate, FILENAME))
        return ('ok', why)
    return ('none', '')


def reason_for(app, gate, current_version=None):
    status, text = check(app, gate, current_version)
    return text if status == 'ok' else None


def declare_or_fail(app, gate, current_version, failure):
    """Print NOT APPLICABLE and return 0 when a current declaration covers this gate, print
    the stale message and return 1 when one exists but is out of date, else print the
    failure and return 1."""
    status, text = check(app, gate, current_version)
    if status == 'ok':
        print('NOT APPLICABLE %s (declared for gate version %s): %s' % (gate, current_version, text))
        return 0
    if status == 'stale':
        print('STALE DECLARATION %s: %s' % (gate, text))
        return 1
    print(failure)
    return 1
