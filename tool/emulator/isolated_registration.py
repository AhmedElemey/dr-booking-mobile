import json
import os
import re
import subprocess
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

out = Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)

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


def until(predicate, label, duration=35):
    cutoff = time.monotonic() + duration
    while time.monotonic() < cutoff:
        for n in nodes():
            if predicate(n):
                return n
        time.sleep(1)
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


adb('shell', 'am', 'start', '-a', 'android.intent.action.MAIN', '-c', 'android.intent.category.LAUNCHER', '-p', 'com.drbooking.app.dev')
english = next((n for n in nodes() if n['label'] == 'English'), None)
if english:
    tap(english)
home = until(lambda n: 'EditText' in n['cls'], 'home-search')
checkpoint('01-fresh-home')
tap(home)
gesture('text', 'REGNOSEARCHRESULTZZZ')
gesture('keyevent', '66')
try:
    until(visible('No dentists match your search'), 'empty-search')
    checkpoint('02-empty-search')
except AssertionError:
    # The home filter may require the visible Search action. Try it once instead of inferring a product failure.
    tap(until(lambda n: n['label'].strip().lower() == 'search', 'search-action'))
    until(visible('No dentists match your search'), 'empty-search-confirmed')
    checkpoint('02-empty-search')
gesture('keyevent', '4')
tap(until(visible('Appointments'), 'appointments-tab'))
until(visible('Send code'), 'login-form')
input_field('phone-field', '01000000099')
tap(until(visible('Send code'), 'send-code'))
until(visible('Resend code'), 'otp-screen')
# Only the runner's generated in-process fixture code. Never print it or capture it in a screenshot.
gesture('text', os.environ['ISOLATED_OTP'])
until(visible('One last thing'), 'new-patient-profile')
checkpoint('03-new-patient-profile')
input_field('name-field', 'REG%sAndroid%sRegistration')
tap(until(visible('Continue'), 'save-profile'))
until(visible('My appointments'), 'registered-patient-home')
checkpoint('04-registered-patient')
