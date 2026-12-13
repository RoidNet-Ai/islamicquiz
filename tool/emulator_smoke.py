#!/usr/bin/env python3
"""Walk the real installed debug app. Missing screen labels fail this job."""
import re
import subprocess
import time
from pathlib import Path
from xml.etree import ElementTree

APK = Path('build/app/outputs/flutter-apk/app-debug.apk')
OUT = Path('build/emulator-shots')
REMOTE_TREE = '/sdcard/window.xml'


def adb(*args, timeout=30, check=True):
    return subprocess.run(['adb', *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          timeout=timeout, check=check).stdout


def candidates():
    # The hierarchy is rebuilt after every navigation and checked again before
    # selecting anything, rather than tapping a guessed screen coordinate.
    adb('shell', 'uiautomator', 'dump', REMOTE_TREE, timeout=8)
    data = adb('exec-out', 'cat', REMOTE_TREE, timeout=4)
    return list(ElementTree.fromstring(data).iter('node'))


def find(label, *, exact=True, seconds=32, _retry=True):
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
    # One retry after clearing a launcher dialog; never for the dialog's own
    # probe, which would loop.
    if _retry and dismiss_dialogs():
        return find(label, exact=exact, seconds=seconds, _retry=False)
    raise AssertionError(f'Screen did not contain {label!r}; visible: {visible!r}')


def tap(label, *, exact=True, seconds=32):
    node = find(label, exact=exact, seconds=seconds)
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
                tap('Wait', seconds=3)
            except AssertionError:
                print('Dialog offered no Wait button; leaving it', flush=True)
                return False
            return True
    return False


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
    print(adb('install', '-r', str(APK), timeout=120).decode(), flush=True)
    run = adb('shell', 'am', 'start', '-W', '-n', f'{package}/.MainActivity').decode()
    if 'Status: ok' not in run and 'Status: timeout' not in run:
        raise AssertionError(f'App did not start: {run}')
    # am start -W can time out on a cold Flutter frame. The next shot still
    # requires the actual on-device Home label, so a blank/crashed app fails.
    print(run, flush=True)


def home():
    """Back on the hub, relaunching once if the emulator dropped the app."""
    try:
        find('ابدأ جولة', seconds=8)
        return
    except AssertionError:
        pass
    dismiss_dialogs()
    adb('shell', 'am', 'start', '-W', '-n',
        'com.roidnet.islamicquiz/.MainActivity')
    find('ابدأ جولة', seconds=45)


def tap_first_option():
    """Tap the topmost clickable row below the app bar: the first answer."""
    seen = []
    for node in candidates():
        bounds = list(map(int, re.findall(r'\d+', node.attrib.get('bounds', ''))))
        if len(bounds) != 4:
            continue
        width, height = bounds[2] - bounds[0], bounds[3] - bounds[1]
        seen.append((node.attrib.get('clickable'), width, height,
                     node.attrib.get('text') or node.attrib.get('content-desc') or ''))
        if node.attrib.get('clickable') != 'true':
            continue
        if bounds[1] < 500 or width < 600 or height < 60:
            continue
        adb('shell', 'input', 'tap', str((bounds[0] + bounds[2]) // 2),
            str((bounds[1] + bounds[3]) // 2))
        return
    raise AssertionError(f'No answer button on screen; nodes={seen[:12]}')


def answer_until_source(category, needle, name, tries=10):
    """Answer questions in a category until the card cites what we want.

    The card names its source in the question's own words, so the loop looks for
    a Quran verse reference or a hadith reference rather than a fixed string.
    """
    tap('ابدأ جولة')
    tap(category)
    find('السؤال: ١ من ١٠', exact=False)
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


def main():
    start('com.roidnet.islamicquiz')
    # The emulator sometimes shows a launcher ANR dialog over a fresh app.
    home()
    shot('01-home', 'ابدأ جولة')
    # The language switch is the icon button that replaced the old text button.
    tap('الإنجليزية')
    shot('02-english', 'Start a round')
    tap('العربية')
    find('ابدأ جولة')
    # One Quran question and one fiqh question, because the two cite different
    # sites and the listing promises a source on every answer.
    answer_until_source('القرآن الكريم', 'سورة', '03-quran-source')
    answer_until_source('الفقه', 'حديث', '04-fiqh-source')
    # The daily set now draws from every category, so open it on the device too.
    tap('خيارات الاختبار')
    tap('تحدي اليوم')
    shot('05-daily', 'السؤال: ١ من ١٠', exact=False)
    back()
    home()
    tap('خيارات الاختبار')
    tap('الإعدادات')
    shot('06-settings', 'سياسة الخصوصية')


if __name__ == '__main__':
    main()
