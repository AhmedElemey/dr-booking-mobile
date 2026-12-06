"""Drives the dev APK on the emulator with adb: taps by visible text, screenshots every step.
Flutter exposes its semantics to uiautomator, so labels show up as text or content-desc."""
import re, subprocess, sys, time, xml.etree.ElementTree as ET

OUT = sys.argv[1] if len(sys.argv) > 1 else "shots"
subprocess.run(["mkdir", "-p", OUT])
n = 0

def adb(*a, **k):
    return subprocess.run(["adb", *a], capture_output=True, text=True, **k).stdout

def shot(name):
    global n
    n += 1
    with open(f"{OUT}/{n:02d}-{name}.png", "wb") as f:
        f.write(subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True).stdout)

def nodes():
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
    xml = adb("shell", "cat", "/sdcard/ui.xml")
    open(f"{OUT}/{n:02d}-ui.xml", "w").write(xml)
    try:
        root = ET.fromstring(xml[xml.index("<"):])
    except Exception:
        return []
    out = []
    for e in root.iter("node"):
        label = (e.get("text") or "") + " " + (e.get("content-desc") or "")
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", e.get("bounds") or "")
        if label.strip() and m:
            x1, y1, x2, y2 = map(int, m.groups())
            out.append((label.strip(), (x1 + x2) // 2, (y1 + y2) // 2))
    return out

def tap(*words, wait=2.5):
    for _ in range(4):
        for label, x, y in nodes():
            if any(w.lower() in label.lower() for w in words):
                adb("shell", "input", "tap", str(x), str(y))
                time.sleep(wait)
                print("tapped", label)
                return True
        time.sleep(2)
    print("NOT FOUND", words)
    return False

def labels():
    return [l for l, _, _ in nodes()]

adb("shell", "pm", "grant", "com.drbooking.app.dev", "android.permission.POST_NOTIFICATIONS")
adb("shell", "monkey", "-p", "com.drbooking.app.dev", "-c", "android.intent.category.LAUNCHER", "1")
time.sleep(12)
shot("launch")
print("launch labels:", labels()[:20])
tap("English")
shot("after-english")
print("home labels (en):", labels()[:30])
tap("Find", "Search", "Doctors", "dentist")
shot("search")
print("search labels:", labels()[:30])
adb("shell", "input", "keyevent", "KEYCODE_BACK")
time.sleep(2)
shot("back")
