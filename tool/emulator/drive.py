"""Drives the dev APK on the emulator with adb: taps by visible label, screenshots every step.
Flutter exposes its semantics to uiautomator, so labels show up as text or content-desc.
The test OTP comes from the TEST_OTP env (a repo secret); it is never printed and no screenshot is taken while it is typed."""
import os, re, subprocess, sys, time, xml.etree.ElementTree as ET

OUT = sys.argv[1] if len(sys.argv) > 1 else "shots"
OTP = os.environ.get("TEST_OTP", "")
PHONE = "01000000088"  # fake patient
subprocess.run(["mkdir", "-p", OUT])
n = 0
log = open(f"{OUT}/log.txt", "w")

def say(*a):
    s = " ".join(str(x) for x in a)
    if OTP:
        s = s.replace(OTP, "******")
    print(s, flush=True)
    log.write(s + "\n"); log.flush()

def adb(*a):
    return subprocess.run(["adb", *a], capture_output=True, text=True).stdout

def shot(name):
    global n
    n += 1
    with open(f"{OUT}/{n:02d}-{name}.png", "wb") as f:
        f.write(subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True).stdout)

def nodes():
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
    xml = adb("shell", "cat", "/sdcard/ui.xml")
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

def labels():
    return [x["label"].replace("\n", " | ")[:70] for x in nodes() if x["label"]]

def tap(*words, exact=False, wait=2.5, skip_header=False):
    for _ in range(3):
        for x in nodes():
            l = x["label"].lower()
            if not l:
                continue
            if any((l == w.lower()) if exact else (w.lower() in l) for w in words):
                adb("shell", "input", "tap", str(x["x"]), str(x["y"]))
                time.sleep(wait)
                say("tapped:", x["label"][:50].replace("\n", " | "))
                return True
        time.sleep(2)
    say("NOT FOUND:", words)
    return False

def type_into_field(text, index=0):
    fields = [x for x in nodes() if "EditText" in x["cls"]]
    if len(fields) <= index:
        say("NO FIELD", index, "found", len(fields))
        return False
    adb("shell", "input", "tap", str(fields[index]["x"]), str(fields[index]["y"]))
    time.sleep(1)
    adb("shell", "input", "text", text)
    time.sleep(1)
    return True

def back():
    adb("shell", "input", "keyevent", "KEYCODE_BACK"); time.sleep(2)

def scroll():
    adb("shell", "input", "swipe", "160", "480", "160", "160", "300"); time.sleep(1.5)

def step(name):
    shot(name)
    say(f"[{n:02d} {name}]", labels()[:22])

adb("shell", "pm", "grant", "com.drbooking.app.dev", "android.permission.POST_NOTIFICATIONS")
adb("shell", "monkey", "-p", "com.drbooking.app.dev", "-c", "android.intent.category.LAUNCHER", "1")
time.sleep(14)
step("launch")
tap("English", exact=True)
step("home-en")

# ---- guest: list, doctor page, slots
tap("All dentists", exact=True)
step("dentist-list")
tap("years of experience", wait=4)
step("doctor-page")
scroll()
step("doctor-slots")
scroll()
step("doctor-more")

def go_home():
    for _ in range(5):
        if any("Tab 1 of 3" in x["label"] for x in nodes()):
            return True
        if not tap("Back", exact=True, wait=2):
            adb("shell", "input", "keyevent", "KEYCODE_BACK"); time.sleep(2)
    return False

go_home()

# ---- sign in (Appointments tab asks for it)
tap("Appointments", wait=3)
step("appointments-signedout")
tap("Sign in", "Log in", "Continue", wait=3)
step("login-screen")
type_into_field(PHONE)
tap("Send", "Continue", "Next", "Get code", wait=4)
step("otp-screen")
if OTP:
    type_into_field(OTP)
    tap("Verify", "Continue", "Confirm", "Sign in", wait=6)
    step("after-signin")
    tap("Appointments", wait=3)
    step("appointments-signedin")
    tap("Settings", wait=3)
    step("settings-signedin")

# ---- booking and cancel (signed in): find a doctor that has open slots
def doctor_cards():
    return sorted([x for x in nodes() if "years of experience" in x["label"]], key=lambda x: x["y"])

if OTP:
    go_home()
    tap("All dentists", exact=True)
    booked = False
    for i in range(6):
        cards = doctor_cards()
        if i >= len(cards):
            break
        adb("shell", "input", "tap", str(cards[i]["x"]), str(cards[i]["y"])); time.sleep(4)
        if not tap("Book an appointment", wait=4):
            tap("Back", exact=True); continue
        step(f"slot-picker-{i}")
        slots = [x for x in nodes() if re.search(r"\b\d{1,2}:\d{2}\b", x["label"]) and "checkbox" in x["cls"].lower() or re.fullmatch(r"\d{1,2}:\d{2}( ?[AP]M)?", x["label"])]
        say("slot nodes:", [x["label"] for x in slots][:6])
        if slots:
            adb("shell", "input", "tap", str(slots[0]["x"]), str(slots[0]["y"])); time.sleep(2)
            step("slot-chosen")
            scroll()
            tap("Confirm booking", "Confirm", "Book now", "Book", wait=5)
            step("after-confirm")
            booked = True
            break
        tap("Back", exact=True); tap("Back", exact=True)
    say("booked:", booked)
    go_home()
    tap("Appointments", wait=3)
    step("appointments-after-booking")
    if booked:
        tap("Cancel", wait=3)
        step("cancel-dialog")
        tap("Yes", "Confirm", "Cancel appointment", wait=4)
        step("after-cancel")
    go_home()

# ---- language switch and RTL
tap("Find a doctor", wait=3)
tap("العربية", exact=True, wait=3)
step("home-ar-rtl")
for tab in ("المواعيد", "الإعدادات"):
    tap(tab, wait=3)
    step("ar-" + tab)
say("done")
