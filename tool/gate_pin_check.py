#!/usr/bin/env python3
"""Refuse a repo whose gate copy is older than the template's.

Every repo carries its own copy of the gates. A fix in the template reaches nobody until the copy
is re-installed, and a stale copy does not fail: it answers a different question quietly. On Dec 11
2026 three repos looked red on the template gate and green on their own copies, or the other way
round, and the only way to find out was to compare two numbers by hand.

So each gate carries GATE_VERSION and this check compares the repo's copies with the template's,
naming both versions when they differ. It fetches the template every run rather than trusting a
table installed next to the gates: a pin that ships with the files can only ever agree with itself,
which is exactly the failure it exists to catch.

Unreachable template is not a pass. It prints UNMEASURED with the reason and exits 2, the same way
a push is not proven until the remote tip says so.

Usage:
  gate_pin_check.py [--app PATH] [--template OWNER/REPO] [--ref REF] [--token TOKEN]
Exit: 0 pinned, 1 drift, 2 unmeasured.
"""
import os
import re
import subprocess
import sys
import tempfile

# This check carries a version like the gates it compares, so it is compared too.
GATE_VERSION = '1'

VERSION = re.compile(r"^GATE_VERSION\s*=\s*'([^']+)'", re.M)
DEFAULT_TEMPLATE = 'RoidNet-Ai/basics-template'


def version_of(path):
    try:
        with open(path, encoding='utf-8') as fh:
            m = VERSION.search(fh.read())
    except OSError:
        return None
    return m.group(1) if m else None


def fetch_template(repo, ref, token):
    """Clone the template's main into a temp dir. Returns (path, error)."""
    url = 'https://github.com/%s.git' % repo
    if token:
        url = 'https://x-access-token:%s@github.com/%s.git' % (token, repo)
    tmp = tempfile.mkdtemp(prefix='gatepin-')
    r = subprocess.run(['git', 'clone', '--depth', '1', '--branch', ref, url, tmp],
                       capture_output=True, text=True, timeout=180)
    if r.returncode != 0:
        err = (r.stderr or r.stdout or '').strip().splitlines()
        return None, (err[-1] if err else 'git clone exited %d' % r.returncode)
    return tmp, None


def main(argv):
    app = '.'
    template = DEFAULT_TEMPLATE
    ref = 'main'
    token = os.environ.get('GITHUB_TOKEN') or os.environ.get('GH_TOKEN')
    i = 1
    while i < len(argv):
        a = argv[i]
        if a == '--app' and i + 1 < len(argv):
            app = argv[i + 1]; i += 2
        elif a == '--template' and i + 1 < len(argv):
            template = argv[i + 1]; i += 2
        elif a == '--ref' and i + 1 < len(argv):
            ref = argv[i + 1]; i += 2
        elif a == '--token' and i + 1 < len(argv):
            token = argv[i + 1]; i += 2
        else:
            print('usage: gate_pin_check.py [--app PATH] [--template OWNER/REPO] [--ref REF] [--token TOKEN]')
            return 2
    app = os.path.abspath(app)
    here = os.path.dirname(os.path.abspath(__file__))

    tmp, err = fetch_template(template, ref, token)
    if tmp is None:
        print('PIN UNMEASURED: could not read %s@%s (%s), so this repo\'s gate copies were not '
              'compared with the template. An unreachable template is not a pass.' % (template, ref, err))
        return 2
    tdir = os.path.join(tmp, 'tools', 'gates')
    if not os.path.isdir(tdir):
        print('PIN UNMEASURED: %s@%s has no tools/gates directory' % (template, ref))
        return 2

    drift, checked, versions, missing = [], 0, [], []
    for name in sorted(os.listdir(tdir)):
        if not name.endswith('.py'):
            continue
        tfile = os.path.join(tdir, name)
        rfile = os.path.join(app, 'tool', name)
        if not os.path.exists(rfile):
            # A gate the repo does not carry is not drift: apps differ in which gates they run.
            # It is reported, because a gate that was meant to be installed and never was looks
            # exactly like this, and that is for a person to read, not for this check to guess.
            missing.append(name)
            continue
        tv, rv = version_of(tfile), version_of(rfile)
        checked += 1
        if tv and rv:
            if tv != rv:
                drift.append('%s: repo has version %s, template has %s' % (name, rv, tv))
            else:
                versions.append('%s %s' % (name[:-3], tv))
        elif tv or rv:
            drift.append('%s: repo has %s, template has %s'
                         % (name, 'version ' + rv if rv else 'no GATE_VERSION',
                            'version ' + tv if tv else 'no GATE_VERSION'))
        else:
            # No version on either side: fall back to content, and say so.
            import hashlib
            def _h(p):
                return hashlib.sha256(open(p, 'rb').read()).hexdigest()
            if _h(tfile) != _h(rfile):
                drift.append('%s: no GATE_VERSION on either side and the files differ' % name)

    if drift:
        print('GATE PIN DRIFT: %d of %d gate files do not match %s@%s'
              % (len(drift), checked, template, ref))
        for d in drift:
            print('  ' + d)
        print('  reinstall the gate set from the template, then re-run')
        return 1
    print('PIN OK: %d gate files match %s@%s (%s)'
          % (checked, template, ref, ', '.join(versions) if versions else 'content-compared'))
    if missing:
        print('  note: %d template gate files are not installed here: %s'
              % (len(missing), ', '.join(missing)))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
