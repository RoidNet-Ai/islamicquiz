#!/usr/bin/env python3
"""Walk the real installed debug app. Missing screen labels fail this job."""
import re
import subprocess
import sys
import time
from pathlib import Path
from xml.etree import ElementTree

APK = Path('build/app/outputs/flutter-apk/app-debug.apk')
OUT = Path('build/emulator-shots')
REMOTE_TREE = '/sdcard/window.xml'


def adb(*args, timeout=30, check=True):
    return subprocess.run(['adb', *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          timeout=timeout, check=check).stdout


DUMP_ATTEMPTS = 3
DUMP_RETRY_PAUSE = 1.0


def candidates():
    # The hierarchy is rebuilt after every navigation and checked again before
    # selecting anything, rather than tapping a guessed screen coordinate.
    #
    # The dump is the one adb call that fails on a busy device. On a cold
    # emulator, just after a launch that has not drawn yet, uiautomator is killed
    # and exits 137 (SIGKILL). The failing run said the app was slow to draw in
    # the same breath: the launch reported "Status: timeout" and "LaunchState:
    # UNKNOWN". With check=True that raised, find() catches only AssertionError,
    # so one killed dump ended the whole walk, and a label that would have been
    # on screen a second later was never looked for again. Retried here; a retry
    # that runs out returns nothing, so the caller's own deadline decides instead
    # of an exception deciding.
    for attempt in range(DUMP_ATTEMPTS):
        try:
            adb('shell', 'uiautomator', 'dump', REMOTE_TREE, timeout=8)
            break
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired) as exc:
            status = getattr(exc, 'returncode', None) or type(exc).__name__
            print(f'uiautomator dump failed ({status}), '
                  f'attempt {attempt + 1} of {DUMP_ATTEMPTS}', flush=True)
            if attempt + 1 == DUMP_ATTEMPTS:
                return []
            time.sleep(DUMP_RETRY_PAUSE)
    data = adb('exec-out', 'cat', REMOTE_TREE, timeout=4)
    try:
        return list(ElementTree.fromstring(data).iter('node'))
    except ElementTree.ParseError:
        # A dump taken while the screen is still settling comes back truncated.
        # Returning nothing lets the caller look again; raising here killed the
        # whole walk inside dismiss_dialogs, which does not catch it.
        return []


def find(label, *, exact=True, seconds=32, retries=2):
    deadline = time.monotonic() + seconds
    visible = []
    while time.monotonic() < deadline:
        try:
            nodes = candidates()
            visible = [v for node in nodes for key in ('text', 'content-desc')
                       if (v := node.attrib.get(key))]
            for node in nodes:
                for key in ('text', 'content-desc'):
                    value = node.attrib.get(key, '')
                    if (value == label if exact else label in value):
                        return node
        except (subprocess.SubprocessError, ElementTree.ParseError):
            pass
        time.sleep(0.7)
    # Clear a launcher dialog and look again. A cold emulator can ANR its
    # launcher more than once, so this retries a couple of times; the dialog's
    # own probe passes retries=0 so it can never loop.
    if retries > 0 and dismiss_dialogs():
        return find(label, exact=exact, seconds=seconds, retries=retries - 1)
    raise AssertionError(f'Screen did not contain {label!r}; visible: {visible!r}')


def tap(label, *, exact=True, seconds=32, retries=2):
    node = find(label, exact=exact, seconds=seconds, retries=retries)
    bounds = list(map(int, re.findall(r'\d+', node.attrib.get('bounds', ''))))
    if len(bounds) != 4 or bounds[0] >= bounds[2] or bounds[1] >= bounds[3]:
        raise AssertionError(f'Invalid tap bounds for {label!r}: {bounds!r}')
    adb('shell', 'input', 'tap', str((bounds[0] + bounds[2]) // 2),
        str((bounds[1] + bounds[3]) // 2))


def back():
    adb('shell', 'input', 'keyevent', '4')


LAUNCHER_DIALOGS = (
    "Pixel Launcher isn't responding",
    "System UI isn't responding",
    "Launcher isn't responding",
)


def dismiss_dialogs():
    """Clear a launcher or system ANR dialog, and nothing else.

    Any other dialog is left alone, so a crash report from the app itself can
    never be dismissed into a green run.
    """
    for node in candidates():
        text = node.attrib.get('text') or ''
        if any(known in text for known in LAUNCHER_DIALOGS):
            print(f'Dismissing system dialog: {text!r}', flush=True)
            try:
                tap('Wait', seconds=3, retries=0)
            except AssertionError:
                print('Dialog offered no Wait button; leaving it', flush=True)
                return False
            return True
    return False


# A first launch does not end at the hub: the Arabic-only notice hands over to
# the «النسخة الكاملة» paywall, and closing that opens the «عرض خاص لك»
# discount offer (owner rule 2026-12-15). Those two screens are deliberate and
# tool/release_emulator_walk.py is what proves they appear, with their close
# controls and their prices. This walk only has to get past them to the hub a
# reader reaches once they are closed, so it closes them and says how many it
# closed - a run that silently skipped them would not be walking the real path.
PAYWALL_TITLE = 'النسخة الكاملة'
DISCOUNT_TITLE = 'عرض خاص لك'
PAYWALL_CLOSE = 'إغلاق'


def visible_texts():
    texts = []
    for node in candidates():
        for key in ('text', 'content-desc'):
            value = node.attrib.get(key)
            if value:
                texts.append(value)
    return texts


def close_launch_paywalls(rounds=3):
    """Close the paywall and the discount offer if either is up.

    Bounded on purpose: at most `rounds` screens, so a page that will not close
    fails the hub check that follows instead of looping here. Returns how many
    were closed.
    """
    closed = 0
    for _ in range(rounds):
        texts = visible_texts()
        if not any(PAYWALL_TITLE in t or DISCOUNT_TITLE in t for t in texts):
            return closed
        try:
            tap(PAYWALL_CLOSE, seconds=6, retries=0)
        except AssertionError:
            print('A purchase screen was up with no close control on it', flush=True)
            return closed
        closed += 1
        time.sleep(1.0)
    return closed



# Label matching, swept: the category row merges its title and its count into
# one node, so those taps are loose. 'التالي' stays exact on purpose, because a
# loose match would also hit 'الجولة التالية' (next round) on another screen and
# tap the wrong button. 'ابدأ جولة' and 'تذكير يومي' are single-node labels.


def shot(name, label, *, exact=True):
    find(label, exact=exact)
    png = adb('exec-out', 'screencap', '-p')
    if not png.startswith(b'\x89PNG\r\n\x1a\n') or len(png) < 4096:
        raise AssertionError(f'Screenshot did not contain a full PNG for {name}')
    (OUT / f'{name}.png').write_bytes(png)
    print(f'Confirmed {name}: {label}', flush=True)


def start(package):
    OUT.mkdir(parents=True, exist_ok=True)
    adb('wait-for-device')
    # A cold emulator ANRs its own launcher, and that dialog sits over the app
    # and swallows taps. Suppress the dialogs at the platform level; a missing
    # screen label still fails the walk, so this hides noise, not failures.
    adb('shell', 'settings', 'put', 'global', 'hide_error_dialogs', '1')
    print(adb('install', '-r', str(APK), timeout=120).decode(), flush=True)
    run = adb('shell', 'am', 'start', '-W', '-n', f'{package}/.MainActivity').decode()
    if 'Status: ok' not in run and 'Status: timeout' not in run:
        raise AssertionError(f'App did not start: {run}')
    # am start -W can time out on a cold Flutter frame. The next shot still
    # requires the actual on-device Home label, so a blank/crashed app fails.
    print(run, flush=True)


def home():
    """Back on the hub, clearing the first-launch screens on the way."""
    try:
        find('ابدأ جولة', seconds=8)
        return
    except AssertionError:
        pass
    dismiss_dialogs()
    # The Arabic-only notice is a first-launch dialog and sits over the hub
    # until it is acknowledged, so the hub is not reachable until it is gone.
    try:
        tap('فهمت', seconds=6, retries=0)
    except AssertionError:
        pass
    closed = close_launch_paywalls()
    if closed:
        print(f'Closed {closed} first-launch purchase screen(s)', flush=True)
    try:
        find('ابدأ جولة', seconds=20)
        return
    except AssertionError:
        pass
    adb('shell', 'am', 'start', '-W', '-n',
        'com.roidnet.islamicquiz/.MainActivity')
    close_launch_paywalls()
    find('ابدأ جولة', seconds=45)


def answer_buttons():
    """Clickable rows below the app bar, top first: the answer buttons."""
    found = []
    for node in candidates():
        bounds = list(map(int, re.findall(r'\d+', node.attrib.get('bounds', ''))))
        if len(bounds) != 4 or node.attrib.get('clickable') != 'true':
            continue
        width, height = bounds[2] - bounds[0], bounds[3] - bounds[1]
        if bounds[1] < 600 or width < 600 or not 60 < height < 400:
            continue
        found.append((bounds[1], bounds, node.attrib.get('text') or ''))
    return sorted(found)


def tap_first_option():
    """Tap the top answer button and say which node it was.

    A coordinate tap can miss without any error, so the caller checks that the
    answer registered and calls this again rather than trusting one tap.
    """
    buttons = answer_buttons()
    if not buttons:
        raise AssertionError('No answer button on screen')
    _, bounds, label = buttons[0]
    print(f'Tapping answer node {label!r} at {bounds}', flush=True)
    adb('shell', 'input', 'tap', str((bounds[0] + bounds[2]) // 2),
        str((bounds[1] + bounds[3]) // 2))


def answer_until_source(category, needle, name, tries=10):
    """Answer questions in a category until the card cites what we want.

    The card names its source in the question's own words, so the loop looks for
    a Quran verse reference or a hadith reference rather than a fixed string.
    """
    tap('ابدأ جولة')
    # The category row now carries its own count, so its node text is
    # "الأنبياء\n115 سؤالا" and an exact match no longer finds it.
    tap(category, exact=False)
    find('السؤال: 1 من 10', exact=False)
    for _ in range(tries):
        tap_first_option()
        find('التالي')
        # The card with the source sits below the answer buttons, so scroll it
        # into view before looking for the citation.
        adb('shell', 'input', 'swipe', '540', '1900', '540', '900', '300')
        time.sleep(1.0)
        visible = [node.attrib.get('text') or '' for node in candidates()]
        if any(needle in text for text in visible):
            shot(name, needle, exact=False)
            back()
            back()
            home()
            return
        tap('التالي')
    raise AssertionError(f'No {needle!r} source in {category} after {tries} answers')


def logcat_tail(lines=300):
    """What the device itself recorded, printed on the way out.

    A process that dies writes a tombstone to logcat and nothing at all to this
    walk, so the failure that matters is the one the device wrote down. Printing
    it on the failing run is the difference between "the app was not on screen"
    and knowing why.
    """
    try:
        dump = adb('logcat', '-d', '-t', str(lines), check=False).decode('utf-8', 'replace')
    except subprocess.SubprocessError as exc:
        print(f'logcat unavailable: {exc}', flush=True)
        return
    keep = [line for line in dump.splitlines()
            if re.search(r'flutter|AndroidRuntime|FATAL|Fatal signal|SIGSEGV|SIGABRT|roidnet',
                         line, re.I)]
    print('--- logcat (device) ---', flush=True)
    print('\n'.join(keep[-lines:]) or dump[-4000:], flush=True)
    print('--- end logcat ---', flush=True)


def english_leg():
    """The same walk with the interface in English.

    The English interface draws with the Latin face the app bundles, and no
    device had ever run it: this walk was Arabic only, and the store frames come
    from the test engine rather than from a phone. Tapping a category in English
    is the path this leg exists to hold.
    """
    home()
    tap('الإنجليزية')
    find('Start a round')
    tap('Start a round')
    find('Choose a category')
    tap('Prophets', exact=False)
    find('Question: 1/10', exact=False)
    shot('05-english-question', 'Question: 1/10', exact=False)
    back()
    back()


def main():
    start('com.roidnet.islamicquiz')
    # The emulator sometimes shows a launcher ANR dialog over a fresh app.
    home()
    shot('01-home', 'ابدأ جولة')
    tap('ابدأ جولة')
    tap('الأنبياء', exact=False)
    shot('02-question', 'السؤال: 1 من 10', exact=False)
    # Answer the first question, then bring the reveal card into view. The next
    # button only exists after an answer, so this fails if the tap did nothing.
    for attempt in (1, 2):
        tap_first_option()
        try:
            find('التالي', seconds=12)
            break
        except AssertionError:
            if attempt == 2:
                raise
            print('Answer did not register; tapping again', flush=True)
    adb('shell', 'input', 'swipe', '540', '1900', '540', '700', '300')
    time.sleep(1.0)
    shot('03-answer', 'التالي')
    back()
    back()
    home()
    # The reminder sheet lives behind the bell in the app bar.
    tap('تذكير يومي')
    shot('04-reminder', 'تذكير يومي', exact=False)
    back()
    english_leg()


def run():
    try:
        main()
    except AssertionError:
        logcat_tail()
        raise


SCREENS = {
    # First launch, in the order a fresh install shows them.
    'notice': '<hierarchy><node text="ملاحظة"/><node text="فهمت" '
              'bounds="[10,10][110,110]"/></hierarchy>',
    'paywall': '<hierarchy><node text="النسخة الكاملة"/>'
               '<node text="إزالة كل الإعلانات"/>'
               '<node content-desc="إغلاق" bounds="[10,10][110,110]"/></hierarchy>',
    'discount': '<hierarchy><node text="عرض خاص لك"/>'
                '<node content-desc="إغلاق" bounds="[10,10][110,110]"/></hierarchy>',
    'hub': '<hierarchy><node text="ابدأ جولة"/></hierarchy>',
    # A purchase screen with no way out, which must not become a loop.
    'paywall_no_close': '<hierarchy><node text="النسخة الكاملة"/></hierarchy>',
}

# What a tap on each screen leads to, and the label that does it.
ADVANCE = {
    ('notice', 'فهمت'): 'paywall',
    ('paywall', PAYWALL_CLOSE): 'discount',
    ('discount', PAYWALL_CLOSE): 'hub',
}


def _self_check_dump_retry():
    """A killed dump is retried, and a retry that runs out is not fatal.

    The failing run of 26 December died here: uiautomator dump exited 137, the
    walk raised out of find(), and the step went red without ever reaching a
    screen assertion. Both halves are pinned: a first dump that is killed must
    still return the hierarchy, and a dump that never succeeds must return
    nothing so the deadline decides, rather than raising.
    """
    global adb, DUMP_RETRY_PAUSE
    real_adb, real_pause = adb, DUMP_RETRY_PAUSE
    calls = []

    def killed(*args, **kwargs):
        calls.append(args)
        raise subprocess.CalledProcessError(137, args)

    def killed_once(*args, **kwargs):
        calls.append(args)
        if args[:3] == ('shell', 'uiautomator', 'dump') and len(calls) == 1:
            raise subprocess.CalledProcessError(137, args)
        if args[:1] == ('exec-out',):
            return SCREENS['hub'].encode()
        return b''

    DUMP_RETRY_PAUSE = 0
    try:
        adb = killed_once
        nodes = candidates()
        assert [n.attrib.get('text') for n in nodes] == ['ابدأ جولة'], nodes
        assert len(calls) == 3, calls  # killed dump, retried dump, then cat

        adb = killed
        calls.clear()
        assert candidates() == [], 'a dump that never succeeds must return nothing'
        assert len(calls) == DUMP_ATTEMPTS, calls
    finally:
        adb, DUMP_RETRY_PAUSE = real_adb, real_pause


def _self_check():
    """Drive home() through a first launch on synthetic screens, no device.

    Proves the launch path this walk depends on: the notice, then the paywall,
    then the discount, then the hub. It also proves the handling is what gets
    there - with close_launch_paywalls disabled the same launch must fail at the
    hub check - so removing it from home() cannot leave a green run behind.
    """
    global candidates, tap, find, dismiss_dialogs, adb
    real = (candidates, tap, find, dismiss_dialogs, adb)
    state = {'screen': 'notice', 'taps': []}

    def nodes():
        return list(ElementTree.fromstring(SCREENS[state['screen']]).iter('node'))

    def texts():
        return [v for node in nodes() for key in ('text', 'content-desc')
                if (v := node.attrib.get(key))]

    def fake_find(label, *, exact=True, seconds=32, retries=2):
        for node in nodes():
            for key in ('text', 'content-desc'):
                value = node.attrib.get(key, '')
                if (value == label if exact else label in value):
                    return node
        raise AssertionError(f'Screen {state["screen"]!r} did not contain {label!r}; '
                             f'visible: {texts()!r}')

    def fake_tap(label, *, exact=True, seconds=32, retries=2):
        fake_find(label, exact=exact)
        state['taps'].append(label)
        nxt = ADVANCE.get((state['screen'], label))
        if nxt is None:
            raise AssertionError(f'{label!r} on {state["screen"]!r} leads nowhere')
        state['screen'] = nxt

    def fake_dismiss():
        return False

    def fake_adb(*args, **kwargs):
        raise AssertionError(f'the launch path should not need adb: {args!r}')

    candidates, tap, find, dismiss_dialogs, adb = nodes, fake_tap, fake_find, fake_dismiss, fake_adb
    try:
        home()
        assert state['screen'] == 'hub', state['screen']
        assert state['taps'] == ['فهمت', PAYWALL_CLOSE, PAYWALL_CLOSE], state['taps']

        # Nothing up: it must not tap anything.
        state.update(screen='hub', taps=[])
        assert close_launch_paywalls() == 0, 'closed something on a clean hub'
        assert state['taps'] == [], state['taps']

        # A purchase screen with no close control: no tap, no loop.
        state.update(screen='paywall_no_close', taps=[])
        assert close_launch_paywalls() == 0
        assert state['taps'] == [], state['taps']

        # A screen that refuses to close: bounded by rounds, not endless.
        state.update(screen='paywall', taps=[])
        stuck = []

        def stubborn(label, *, exact=True, seconds=32, retries=2):
            stuck.append(label)

        tap = stubborn
        assert close_launch_paywalls(rounds=2) == 2, 'the bound was not honoured'
        assert len(stuck) == 2, stuck

        # And the handling is load-bearing: without it the launch fails.
        tap = fake_tap
        state.update(screen='notice', taps=[])
        real_closer = globals()['close_launch_paywalls']
        globals()['close_launch_paywalls'] = lambda rounds=3: 0
        try:
            home()
        except AssertionError:
            pass
        else:
            raise AssertionError('home() reached the hub with the paywall unclosed, '
                                 'so the first-launch handling is not doing anything')
        finally:
            globals()['close_launch_paywalls'] = real_closer
    finally:
        candidates, tap, find, dismiss_dialogs, adb = real
    _self_check_dump_retry()
    print('self-check ok: notice, paywall, discount, hub - and the hub is '
          'unreachable when the paywall is left up. A killed uiautomator dump is '
          'retried and does not end the walk', flush=True)


if __name__ == '__main__':
    if '--self-check' in sys.argv:
        _self_check()
    else:
        run()
