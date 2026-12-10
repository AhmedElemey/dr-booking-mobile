import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
package = os.environ['EMULATOR_APP_ID']
activity = os.environ['EMULATOR_APP_ACTIVITY']

def adb(*args):
    return subprocess.check_output(['adb', *args], text=True)

def say(*args):
    print(*args, flush=True)

def nodes():
    # uiautomator refuses to dump while the screen is animating and leaves the
    # previous file in place, so a stale dump silently sends every later tap to
    # the wrong coordinates. Remove the file first, retry, and return nothing
    # rather than old bounds when the dump keeps failing.
    xml = ""
    for _ in range(3):
        subprocess.run(["adb", "shell", "rm", "-f", "/sdcard/ui.xml"], capture_output=True)
        r = subprocess.run(
            ["adb", "shell", "uiautomator", "dump", "/sdcard/ui.xml"],
            capture_output=True, text=True,
        )
        if "dumped" in (r.stdout + r.stderr).lower():
            xml = adb("shell", "cat", "/sdcard/ui.xml")
            if "<hierarchy" in xml:
                break
        xml = ""
        time.sleep(1.5)
    if "<hierarchy" not in xml:
        say("UI DUMP FAILED")
        return []
    try:
        root = ET.fromstring(xml[xml.index("<"):])
    except Exception:
        return []
    out = []
    for e in root.iter("node"):
        label = ((e.get("text") or "") + " " + (e.get("content-desc") or "")).strip()
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", e.get("bounds") or "")
        if m:
            x1, y1, x2, y2 = map(int, m.groups())
            out.append({"label": label, "x": (x1 + x2) // 2, "y": (y1 + y2) // 2, "cls": e.get("class") or "", "y1": y1})
    return out


def checkpoint(name):
    with (out / (name + '.png')).open('wb') as f:
        subprocess.run(['adb', 'exec-out', 'screencap', '-p'], stdout=f, check=True)
    say(name)


def until(predicate, label, duration=35, capture=True):
    cutoff = time.monotonic() + duration
    while time.monotonic() < cutoff:
        for n in nodes():
            if predicate(n):
                return n
        time.sleep(1)
    if capture:
        checkpoint('failed-' + label)
    raise AssertionError(label)


def visible(text):
    return lambda n: text.lower() in n['label'].lower()


def tap(n):
    adb('shell', 'input', 'tap', str(n['x']), str(n['y'])); time.sleep(0.5)


def gesture(*args):
    adb('shell', 'input', *args)


def input_field(label, value, hide_keyboard=True):
    tap(until(lambda n: 'EditText' in n['cls'], label))
    gesture('text', value)
    if hide_keyboard:
        gesture('keyevent', '4')


def launch():
    opened = adb('shell', 'am', 'start', '-W', '-n', f'{package}/{activity}')
    if 'Status: ok' not in opened:
        say('ADB did not confirm launch before its timeout; waiting for the actual UI')
    item = until(lambda n: 'EditText' in n['cls'] or n['label'] == 'English', 'language-or-home', duration=65)
    if item['label'] == 'English':
        tap(item)
    return until(lambda n: 'EditText' in n['cls'], 'home-search')


def empty_search():
    # Work from the active, already-tested Android process. No fresh launch or package clear.
    tap(until(lambda n: n['label'].strip().lower().startswith('find a doctor'), 'find-a-doctor-tab'))
    home = until(lambda n: 'EditText' in n['cls'], 'warm-home-search')
    checkpoint('01-fresh-home')
    tap(home)
    gesture('text', 'REGNOSEARCHRESULTZZZ')
    gesture('keyevent', '66')
    try:
        until(visible('No dentists match your search'), 'empty-search-keyboard', duration=8)
    except AssertionError:
        # Home's actionable suffix uses the All dentists semantic label.
        visible_button = lambda n: n['label'].strip().lower() in {'all dentists', 'search'}
        tap(until(visible_button, 'search-action'))
        until(visible('No dentists match your search'), 'empty-search')
    checkpoint('02-empty-search')


def register():
    adb('shell', 'am', 'force-stop', package)
    adb('shell', 'pm', 'clear', package)
    launch()
    tap(until(lambda n: n['label'].strip().lower().startswith('appointments'), 'appointments-tab'))
    until(visible('Send code'), 'login-form')
    input_field('phone-field', '01000000099')
    tap(until(visible('Send code'), 'send-code'))
    until(visible('Resend code'), 'otp-screen')
    tap(until(lambda n: 'EditText' in n['cls'], 'otp-entry'))
    # Only this runner's generated fixture code, never printed. Disable screenshots until verification succeeds.
    gesture('text', os.environ['ISOLATED_OTP'])
    until(visible('One last thing'), 'new-patient-profile', capture=False)
    checkpoint('03-new-patient-profile')
    input_field('name-field', 'REG%sAndroid%sRegistration')
    tap(until(visible('Finish'), 'save-profile'))
    until(visible('My appointments'), 'registered-patient-home')
    checkpoint('04-registered-patient')


def delete_account():
    # Search can leave a detail route open; return home then go to Settings.
    if not any(n['label'].strip().lower().startswith('settings') for n in nodes()):
        gesture('keyevent', '4')
    tap(until(lambda n: n['label'].strip().lower().startswith('settings'), 'settings-tab'))
    for _ in range(5):
        button = next((n for n in nodes() if n['label'].strip() == 'Delete account'), None)
        if button:
            break
        gesture('swipe', '160', '530', '160', '220', '350')
    else:
        raise AssertionError('delete account button is not present')
    tap(button)
    until(visible('Delete your account?'), 'deletion-confirmation')
    checkpoint('05-delete-confirmation')
    tap(until(lambda n: n['label'].strip() == 'Cancel', 'cancel-deletion'))
    tap(until(lambda n: n['label'].strip() == 'Delete account', 'account-still-present'))
    until(visible('Delete your account?'), 'reopened-confirmation')
    options = [n for n in nodes() if n['label'].strip() == 'Delete account']
    assert options, 'confirm delete button is absent'
    tap(options[-1])
    # Verify the actual guest-only prompt, rather than the short-lived snackbar alone.
    until(visible('Sign in to book and manage appointments'), 'guest-after-deletion')
    checkpoint('06-guest-after-deletion')


failed = []
for name, probe in [('new patient registration', register), ('empty search', empty_search), ('account deletion', delete_account)]:
    try:
        probe()
        say('PASS:', name)
    except (AssertionError, subprocess.CalledProcessError) as error:
        failed.append(name)
        say('FAIL:', name, str(error) if isinstance(error, AssertionError) else 'adb command failed')
if failed:
    raise SystemExit('Failed checkpoints: ' + ', '.join(failed))
