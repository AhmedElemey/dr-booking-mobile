"""Drives the dev APK on the emulator with adb: taps by visible label, screenshots every step.
Flutter exposes its semantics to uiautomator, so labels show up as text or content-desc.
The test OTP comes from the TEST_OTP env (a repo secret); it is never printed and no screenshot is taken while it is typed."""
import os, re, subprocess, sys, time, xml.etree.ElementTree as ET

OUT = sys.argv[1] if len(sys.argv) > 1 else "shots"
OTP = os.environ.get("TEST_OTP", "")
PHONE = "01000000088"  # fake patient; rotate when the per-phone code limit is hit
PKG = "com.drbooking.app.dev"
subprocess.run(["mkdir", "-p", OUT])
n = 0
log = open(f"{OUT}/log.txt", "w")
FAILS = []

def say(*a):
    s = " ".join(str(x) for x in a)
    if OTP:
        s = s.replace(OTP, "******")
    print(s, flush=True)
    log.write(s + "\n"); log.flush()

def adb(*a):
    return subprocess.run(["adb", *a], capture_output=True, text=True).stdout

def need(cond, what):
    """A checkpoint the run depends on. Missing it fails the job instead of logging and carrying on."""
    if not cond:
        FAILS.append(what)
        say("FAIL:", what)
    return bool(cond)

def in_app():
    """True only when our activity is the resumed one: dumpsys window still lists a backgrounded app."""
    act = adb("shell", "dumpsys", "activity", "activities")
    for line in act.splitlines():
        if "topResumedActivity" in line or "mResumedActivity" in line:
            return PKG in line
    return False

def dump_state(tag):
    """Who is in front and is our process alive: a screen that vanishes needs this before any guess."""
    say("state:", tag)
    say("  pid:", (adb("shell", "pidof", PKG) or "none").strip())
    act = adb("shell", "dumpsys", "activity", "activities")
    for line in act.splitlines():
        if "mResumedActivity" in line or "topResumedActivity" in line:
            say("  resumed:", line.strip()[:160])
            break
    pid = (adb("shell", "pidof", PKG) or "").strip()
    if pid:
        out = adb("logcat", "-d", "-v", "brief", "--pid", pid, "-t", "400")
        with open(f"{OUT}/applog-{tag}.txt", "w") as f:
            f.write(out)
        for line in out.splitlines()[-40:]:
            say("  app:", line[:180])

def dump_logcat(tag):
    """Keep the device log around a step: a crash leaves its stack here even when the app just vanishes."""
    out = adb("logcat", "-d", "-v", "brief", "-t", "1200")
    path = f"{OUT}/logcat-{tag}.txt"
    with open(path, "w") as f:
        f.write(out)
    say("logcat saved:", path, "lines:", len(out.splitlines()))
    for line in out.splitlines():
        low = line.lower()
        if "fatal" in low or "exception" in low or "crash" in low or " drbooking" in low:
            say("  logcat:", line[:180])

def ensure_app():
    """The app can be killed or backgrounded under it mid-run; bring it back before a phase that needs it."""
    if in_app():
        return True
    say("app was not in the foreground, relaunching")
    adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1")
    time.sleep(12)
    return in_app()

def shot(name):
    global n
    n += 1
    with open(f"{OUT}/{n:02d}-{name}.png", "wb") as f:
        f.write(subprocess.run(["adb", "exec-out", "screencap", "-p"], capture_output=True).stdout)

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

def labels():
    return [x["label"].replace("\n", " | ")[:70] for x in nodes() if x["label"]]

def screen_size():
    m = re.search(r"(\d+)x(\d+)", adb("shell", "wm", "size"))
    return (int(m.group(1)), int(m.group(2))) if m else (320, 640)

def dismiss_banner():
    """A foreground push floats a banner over the bottom of the screen; it sits
    on top of whatever action is there, so swipe it away before tapping."""
    labs = labels()
    if any("Appointment confirmed" in l for l in labs) and "View" in labs:
        adb("shell", "input", "swipe", "300", "592", "20", "592", "200")
        time.sleep(1.2)
        return not any("Appointment confirmed" in l for l in labels())
    return True

def tap(*words, exact=False, wait=2.5, skip_header=False):
    # A node can be in the tree while its centre sits below the fold, and
    # `input tap` at that y does nothing at all. Scroll the target into the
    # viewport before tapping instead of reporting a tap that never happened.
    sw, sh = screen_size()
    dismiss_banner()
    for attempt in range(4):
        offscreen = False
        for x in nodes():
            l = x["label"].lower()
            if not l:
                continue
            if any((l == w.lower()) if exact else (w.lower() in l) for w in words):
                if not (0 <= x["x"] < sw and 0 <= x["y"] < sh):
                    offscreen = True
                    continue
                adb("shell", "input", "tap", str(x["x"]), str(x["y"]))
                time.sleep(wait)
                say("tapped:", x["label"][:50].replace("\n", " | "))
                return True
        if offscreen:
            scroll()
        else:
            # A ListView does not build what is below the fold, so a missing
            # action may simply be further down the page.
            scroll()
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

def scroll_top():
    """Back to the top of a list: a ListView only builds what is on screen, so a
    scrolled list hides rows (the account card, for one) from the dump."""
    for _ in range(3):
        adb("shell", "input", "swipe", "160", "200", "160", "620", "250")
        time.sleep(0.8)

def step(name):
    shot(name)
    labs = labels()
    say(f"[{n:02d} {name}]", labs[:22])
    return labs

adb("shell", "pm", "grant", "com.drbooking.app.dev", "android.permission.POST_NOTIFICATIONS")
adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1")
time.sleep(14)
step("launch")
need(in_app(), "the app is running after launch")
tap("English", exact=True)
step("home-en")
need(any("Find a doctor" in l or "All dentists" in l for l in labels()), "the English home screen renders")

# ---- guest: list, doctor page, slots
tap("All dentists", exact=True)
step("dentist-list")
tap("years of experience", wait=4)
step("doctor-page")
scroll()
step("doctor-slots")
scroll()
step("doctor-more")

def tab_bar():
    for x in nodes():
        if "Tab 1 of 3" in x["label"] or "\u0639\u0644\u0627\u0645\u0629 \u0627\u0644\u062a\u0628\u0648\u064a\u0628 \u0661" in x["label"]:
            return x
    return None

# Only the home tab carries the search field. "Your active bookings" is on the
# appointments tab as well, so counting it as home made go_home() stop one tab
# early and every later step looked for the search box on the wrong screen.
# The search field's hint is not in the semantics tree, so the home screen is
# recognised by its headline instead. Using the hint made at_home() false on
# every screen, which turned each go_home() into a restart.
HOME_MARKERS = (
    "Find a dentist and book in minutes",
    "\u0627\u0628\u062d\u062b \u0639\u0646 \u0637\u0628\u064a\u0628 \u0623\u0633\u0646\u0627\u0646 \u0648\u0627\u062d\u062c\u0632 \u0641\u064a \u062f\u0642\u0627\u0626\u0642",
    "Search for a doctor, clinic or specialty",
)

def at_home():
    return any(any(m in l for m in HOME_MARKERS) for l in labels())

def dismiss_snackbar():
    """Swipe the confirmation banner away: on main it sits over the success actions."""
    for _ in range(3):
        if not any("Appointment confirmed" in l for l in labels()):
            return True
        sw, sh = screen_size()
        y = int(sh * 0.92)
        adb("shell", "input", "swipe", str(sw - 15), str(y), "15", str(y), "200")
        time.sleep(1.5)
    left = any("Appointment confirmed" in l for l in labels())
    say("the confirmation banner would not go away:", left)
    return not left


def wait_for_home(seconds=40):
    """Poll for the one anchor every screen reaches after a restart: the home tab's search field."""
    deadline = time.time() + seconds
    while time.time() < deadline:
        if at_home():
            return True
        time.sleep(3)
    return False


def go_home(attempts=2):
    """Reach the home tab, or fail the run loudly.

    A pushed screen keeps the tab bar visible but swallows taps on it, and the
    waiting-list screen carries no Back label at all. Tapping and scrolling on
    such a screen burned minutes per call, so two runs died at the job timeout
    instead of reporting a result. Try one cheap way out, then restart the app
    and wait for the home anchor: bounded, and a missing anchor is a failed
    step with a screenshot rather than a silent hang.
    """
    if at_home():
        return True
    if tap("Back", "\u0631\u062c\u0648\u0639", exact=True, wait=2) and wait_for_home(8):
        return True
    for _ in range(attempts):
        say("go_home: restarting the app to reach the home tab")
        adb("shell", "am", "force-stop", PKG); time.sleep(2)
        adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1")
        if wait_for_home(40):
            return True
    shot("go-home-no-anchor")
    dump_state("go-home-no-anchor")
    need(False, "the app reaches its home screen after a restart (search field on the home tab)")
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
    # a wrong code first: the patient must stay on the code screen and be told it is wrong
    wrong = "000000" if OTP != "000000" else "111111"
    type_into_field(wrong)
    time.sleep(5)
    step("otp-wrong")
    still_on_code = any(("Enter the code" in l) or ("Verify" in l) or ("\u0623\u062f\u062e\u0644 \u0627\u0644\u0631\u0645\u0632" in l) for l in labels())
    errs = [l for l in labels() if any(k in l.lower() for k in ("incorrect", "wrong", "invalid", "\u063a\u064a\u0631 \u0635\u062d\u064a\u062d", "\u062e\u0637\u0623"))]
    limited = any("too many attempts" in l.lower() for l in labels())
    say("wrong code kept screen:", still_on_code, "error shown:", errs[:2], "rate limited:", limited)
    if limited:
        say("SKIPPED the wrong-code check: this test number is rate limited")
    else:
        need(still_on_code, "a wrong code leaves the patient on the code screen")
        need(bool(errs), "a wrong code shows an error message")
    for _ in range(10):
        adb("shell", "input", "keyevent", "KEYCODE_DEL")
    time.sleep(1)
    type_into_field(OTP)
    tap("Verify", "Continue", "Confirm", "Sign in", wait=6)  # the code auto-submits, so this may find nothing
    step("after-signin")
    signed_in = not any("Welcome to Dr-booking" in x["label"] for x in nodes())
    say("SIGNED IN:", signed_in)
    need(signed_in, "the OTP sign-in completed")
    if not signed_in:
        say("LOGIN BLOCKED:", [x["label"] for x in nodes() if "attempt" in x["label"].lower() or "wait" in x["label"].lower()][:2])
    tap("Appointments", wait=3)
    step("appointments-signedin")
    tap("Settings", wait=3)
    scroll_top()
    step("settings-signedin")

# ---- Arabic browse pass: every screen before the booking, in Arabic
go_home()
if tap("\u0627\u0644\u0639\u0631\u0628\u064a\u0629", exact=True, wait=4):
    step("ar2-home")
    need(any("\u0643\u0644 \u0627\u0644\u0623\u0637\u0628\u0627\u0621" in l for l in labels()), "the home screen switches to Arabic")
    tap("\u0643\u0644 \u0627\u0644\u0623\u0637\u0628\u0627\u0621", exact=True, wait=3)
    step("ar2-dentists")
    ar_cards = [x for x in nodes() if "\u0628\u0643\u0644\u064a" in x["label"]]
    say("ar cards:", [c["label"][:40] for c in ar_cards][:4])
    if ar_cards:
        adb("shell", "input", "tap", str(ar_cards[0]["x"]), str(ar_cards[0]["y"])); time.sleep(4)
        step("ar2-doctor")
        if tap("\u0627\u062d\u062c\u0632 \u0645\u0648\u0639\u062f", wait=6):
            step("ar2-slots")
            ar_slots = [x for x in nodes() if re.match(r"^[\d\u0660-\u0669]{1,2}[:.]", x["label"].strip())]
            say("ar slots:", [x["label"] for x in ar_slots][:6])
            if ar_slots:
                adb("shell", "input", "tap", str(ar_slots[0]["x"]), str(ar_slots[0]["y"])); time.sleep(2)
                if tap("\u0645\u062a\u0627\u0628\u0639\u0629", wait=5):
                    step("ar2-confirm")
                    need(any("\u0625\u0631\u0633\u0627\u0644 \u0637\u0644\u0628 \u0627\u0644\u062d\u062c\u0632" in l or "\u0633\u062c\u0651\u0644 \u0627\u0644\u062f\u062e\u0648\u0644 \u0644\u0644\u062a\u0623\u0643\u064a\u062f" in l for l in labels()),
                         "the Arabic confirm screen offers the confirm action")
                else:
                    need(False, "the Arabic slot screen offers the continue button")
            else:
                need(False, "the Arabic slot screen lists times")
        else:
            need(False, "the Arabic doctor page offers the booking button")
    else:
        need(False, "the Arabic dentist list shows the test doctor")
    go_home()
    tap("\u0645\u0648\u0627\u0639\u064a\u062f\u064a", wait=3)
    step("ar2-appointments")
    need(any("\u0645\u0648\u0627\u0639\u064a\u062f\u064a" in l for l in labels()), "the Arabic appointments tab opens")
    tap("\u0627\u0644\u0625\u0639\u062f\u0627\u062f\u0627\u062a", wait=3)
    step("ar2-settings")
    need(any("\u0627\u0644\u062d\u0633\u0627\u0628" in l or "\u0627\u0644\u0644\u063a\u0629" in l or "\u0623\u0641\u0631\u0627\u062f \u0627\u0644\u0639\u0627\u0626\u0644\u0629" in l for l in labels()),
         "the Arabic settings screen lists the account rows")
    if not tap("English", exact=True, wait=4):
        scroll()
        tap("English", exact=True, wait=4)
    step("back-to-english")
    need(any("Find a doctor" in l or "All dentists" in l for l in labels()), "the app switches back to English")
else:
    need(False, "the Arabic language switch is reachable from the home screen")

# ---- booking and cancel (signed in): the doctor with open slots is Dr Bakly Regression
def doctor_cards():
    return sorted([x for x in nodes() if "years of experience" in x["label"]], key=lambda x: x["y"])

def home_tab():
    for x in nodes():
        if "Tab 1 of 3" in x["label"] or "\u0639\u0644\u0627\u0645\u0629 \u0627\u0644\u062a\u0628\u0648\u064a\u0628 \u0661" in x["label"]:
            adb("shell", "input", "tap", str(x["x"]), str(x["y"])); time.sleep(3)
            return True
    return False

def slot_chips():
    return [x for x in nodes() if re.match(r"^\d{1,2}:\d{2}", x["label"].strip())]

booked = False
if OTP:
    go_home()
    tap("All dentists", exact=True, wait=3)
    cards = doctor_cards()
    say("cards:", [c["label"][:40] for c in cards][:6])
    target = next((c for c in cards if "bakly" in c["label"].lower()), cards[0] if cards else None)
    if target:
        adb("shell", "input", "tap", str(target["x"]), str(target["y"])); time.sleep(4)
        step("booking-doctor")
        if tap("Book an appointment", wait=6):
            step("slot-picker")
            for attempt in range(3):
                slots = slot_chips()
                say("slot chips:", [x["label"] for x in slots][:8])
                if slots:
                    adb("shell", "input", "tap", str(slots[0]["x"]), str(slots[0]["y"])); time.sleep(2)
                    step("slot-chosen")
                    break
                scroll()
                step(f"slot-scroll-{attempt}")
            if tap("Continue", wait=6):
                step("confirm-step")
                # probe: what sits below the fold on the confirm step (coupon,
                # note, payment), so the next pass can check the coupon path
                for _ in range(3):
                    scroll()
                say("confirm screen after scrolling:", labels()[:26])
                # the patient leaves the app on the confirm step and comes back
                adb("shell", "input", "keyevent", "KEYCODE_HOME"); time.sleep(4)
                adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1"); time.sleep(9)
                ensure_app()
                step("resumed-on-confirm")
                on_confirm = any("Confirm booking" in l for l in labels())
                say("draft survived backgrounding:", on_confirm)
                need(on_confirm, "the booking draft survives the app being backgrounded on the confirm step")
                if not on_confirm:
                    go_home()
                    tap("All dentists", exact=True, wait=3)
                    again = doctor_cards()
                    pick = next((c for c in again if "bakly" in c["label"].lower()), again[0] if again else None)
                    if pick:
                        adb("shell", "input", "tap", str(pick["x"]), str(pick["y"])); time.sleep(4)
                        if tap("Book an appointment", wait=6):
                            chips = slot_chips()
                            if chips:
                                adb("shell", "input", "tap", str(chips[0]["x"]), str(chips[0]["y"])); time.sleep(2)
                                tap("Continue", wait=6)
                                step("confirm-step-again")
                if any("Sign in to confirm" in x["label"] for x in nodes()):
                    say("NOT SIGNED IN AT CONFIRM: the confirm step still asks for a phone number")
                node = None
                for lbl in ("Send booking request", "Confirm and book", "Pay at clinic"):
                    node = next((x for x in nodes() if lbl.lower() in x["label"].lower()), None)
                    if node:
                        break
                if node:
                    # the edge case: two taps on confirm as fast as the phone can send them
                    adb("shell", "input", "tap", str(node["x"]), str(node["y"]))
                    adb("shell", "input", "tap", str(node["x"]), str(node["y"]))
                    time.sleep(7)
                    step("after-confirm")
                    booked = True
                    # Probe: is the confirmation banner sitting over the actions,
                    # and does a tap on the primary action move the route at all?
                    sw, sh = screen_size()
                    for i in range(6):
                        labs = labels()
                        btn = next(
                            (x for x in nodes()
                             if "go to my appointments" in x["label"].lower()), None)
                        banner = any("Appointment confirmed" in l for l in labs)
                        say(f"probe {i}: banner={banner} banner_visible={'View' in labs} "
                            f"button_y={btn['y'] if btn else None} screen_h={sh}")
                        if i == 0 and btn and 0 <= btn["y"] < sh:
                            adb("shell", "input", "tap", str(btn["x"]), str(btn["y"]))
                            time.sleep(4)
                            say("after the probe tap:", labels()[:6])
                        time.sleep(3)
                    # the confirmation actions live at the end of the scroll (PR #30 pins
                    # them); the confirmation banner sits over them on main, so clear it
                    # first or the tap lands on the banner and nothing moves
                    dismiss_snackbar()
                    for _ in range(3):
                        if tap("Go to My appointments", wait=5):
                            if not any("You are booked" in l for l in labels()):
                                break
                        dismiss_snackbar()
                        scroll()
                    step("booking-done")
                    if any("You are booked" in l for l in labels()):
                        say("FAIL: the success screen will not let go of the primary action")
            if not booked:
                step("no-confirm-button")
        else:
            step("no-book-button")
    say("booked:", booked)
    need(booked, "an appointment was booked through the app")
    if not tap("Appointments", wait=3):
        go_home(); tap("Appointments", wait=3)
    step("appointments-after-booking")
    counts = [re.search(r"(\d+)\s+of\s+6", l) for l in labels()]
    counts = [m.group(1) for m in counts if m]
    say("active bookings after the double tap:", counts[:2])
    need(counts[:1] == ["1"], "a double tap on the confirm button creates exactly one appointment")
    if booked:
        tap("Confirmed", "Dr Bakly", wait=4)
        step("appointment-detail")
        scroll()
        step("appointment-detail-scrolled")
        before = [l for l in labels() if re.search(r"\d{1,2}:\d{2}", l)]
        if tap("Reschedule", wait=5):
            step("reschedule-picker")
            rs = slot_chips()
            say("reschedule slots:", [x["label"] for x in rs][:8])
            if rs:
                # A tap on a chip that lands on the gap between chips leaves the
                # move button disabled, and the next tap does nothing at all, so
                # the whole walk then runs on a screen it never left.
                picked = False
                for _ in range(3):
                    adb("shell", "input", "tap", str(rs[0]["x"]), str(rs[0]["y"])); time.sleep(2)
                    step("reschedule-chosen")
                    if any(rs[0]["label"] in l and "Move appointment" in l for l in labels()):
                        picked = True
                        break
                if not picked:
                    say("the slot chip would not stay picked")
                moved = tap("Move appointment", wait=8)
                step("reschedule-done")
                need(moved, "the reschedule screen offers a move action")
                if moved:
                    tap("View", "Done", "Close", wait=4)
                    step("reschedule-after")
            else:
                need(False, "the reschedule screen offers another slot")
        else:
            need(False, "the reschedule action is reachable on the appointment screen")
        # come back to the appointment detail whatever happened above, then read the time
        go_home()
        tap("Appointments", wait=3)
        tap("Confirmed", "Dr Bakly", wait=4)
        scroll()
        step("appointment-detail-after-reschedule")
        on_detail = any("Appointment" in l for l in labels())
        after = [l for l in labels() if re.search(r"\d{1,2}:\d{2}", l)]
        say("time before:", before[:2], "after:", after[:2], "on detail:", on_detail)
        need(on_detail and bool(after) and after != before, "the reschedule moved the appointment to a new time")
        if any("call the clinic" in x["label"].lower() or "call to change" in x["label"].lower() for x in nodes()):
            say("CANCEL NOT OFFERED IN THE APP: the screen tells the patient to call the clinic")
        if tap("Cancel", wait=3):
            step("cancel-dialog")
            tap("Yes", "Confirm", "Cancel appointment", "OK", wait=5)
            step("after-cancel")
            need(any("cancelled" in l.lower() or "ملغ" in l for l in labels()), "the appointment reads as cancelled afterwards")
            need(not any("Cancel appointment" in l for l in labels()),
                 "a cancelled appointment no longer offers the cancel action")
        else:
            step("no-cancel-button")
            need(False, "the cancel action is reachable on the appointment screen")
# ---- slot taken mid-booking: another patient takes the slot while this one is on the confirm step
import json as _json, urllib.request

BASE = "https://moonlight-backend-test.onrender.com"
OTHER = "+201000000091"

def api(method, path, body=None, token=None):
    data = _json.dumps(body).encode() if body is not None else None
    headers = {"content-type": "application/json"}
    if token:
        headers["authorization"] = "Bearer " + token
    req = urllib.request.Request(BASE + path, data=data, method=method, headers=headers)
    with urllib.request.urlopen(req, timeout=40) as r:
        raw = r.read().decode()
        return _json.loads(raw) if raw.strip() else {}

def api_token(phone):
    return api("POST", "/api/v1/auth/otp/verify", {"phone": phone, "code": OTP})["accessToken"]

def free_slots():
    j = api("GET", "/api/v1/doctors/dr-bakly-regression/slots?days=7")
    return [s for d in j.get("days", []) for s in d.get("slots", [])]

ensure_app()
go_home()
free = free_slots()
say("free slots before the race:", [s.get("local") for s in free][:4])
if free:
    victim = free[0]
    if not tap("All dentists", exact=True, wait=3):
        go_home()
        tap("All dentists", exact=True, wait=3)
    race_cards = doctor_cards()
    race_pick = next((c for c in race_cards if "bakly" in c["label"].lower()), race_cards[0] if race_cards else None)
    if race_pick:
        adb("shell", "input", "tap", str(race_pick["x"]), str(race_pick["y"])); time.sleep(4)
        if tap("Book an appointment", wait=6):
            chips = slot_chips()
            if chips:
                adb("shell", "input", "tap", str(chips[0]["x"]), str(chips[0]["y"])); time.sleep(2)
                if tap("Continue", wait=6):
                    step("race-confirm")
                    other_tok = api_token(OTHER)
                    taken = api("POST", "/api/v1/appointments", {"slotId": victim["id"]}, other_tok)
                    say("another patient took the slot:", bool(taken.get("id")))
                    tap("Send booking request", wait=2)
                    labs = step("race-after-send")
                    told = [l for l in labs if any(k in l.lower() for k in ("taken", "just booked", "another patient", "no longer"))]
                    back_on_slots = any("Pick a time" in l for l in labs)
                    say("slot-taken message:", told[:2], "back on the slot list:", back_on_slots)
                    need(bool(told), "the app says the slot was taken while the patient was confirming")
                    need(back_on_slots, "the app sends the patient back to pick another time")
                    if taken.get("id"):
                        api("POST", "/api/v1/appointments/" + taken["id"] + "/cancel", None, other_tok)
                        say("cleaned up the other patient's booking")
                else:
                    need(False, "the race pass reached the confirm step")
        else:
            need(False, "the race pass reached the booking button")
    else:
        need(False, "the race pass found the test doctor")
else:
    need(False, "the race pass found a free slot to race for")

# ---- waiting list: join a day the doctor is full, then leave it again
ensure_app()
go_home()
tap("All dentists", exact=True, wait=3)
wl_cards = doctor_cards()
wl_target = next((c for c in wl_cards if "bakly" in c["label"].lower()), wl_cards[0] if wl_cards else None)
if wl_target:
    adb("shell", "input", "tap", str(wl_target["x"]), str(wl_target["y"])); time.sleep(4)
    if not any("bakly" in l.lower() for l in labels()):
        # The dentist list reorders as it loads, so the tap can land on another
        # doctor: the last run joined Dr. Sara Mahmoud's day instead of the test doctor's.
        say("waiting list: wrong doctor on screen, picking the test doctor again")
        go_home()
        tap("All dentists", exact=True, wait=3)
        again = doctor_cards()
        pick = next((c for c in again if "bakly" in c["label"].lower()), None)
        if pick:
            adb("shell", "input", "tap", str(pick["x"]), str(pick["y"])); time.sleep(4)
    need(any("bakly" in l.lower() for l in labels()), "the waiting-list pass is on the test doctor's page")
    if tap("Book an appointment", wait=6):
        if tap("Join the waiting list", wait=5):
            step("waiting-join-form")
            joined = tap("OK", exact=True, wait=7)
            step("waiting-date-picker")
            if any("Pick the day" in l for l in labels()):
                # only days with no free slots are selectable, so pick a day after the doctor's open ones
                for day in ("11, Friday", "12, Saturday", "13, Sunday", "14, Monday"):
                    if tap(day, wait=2):
                        tap("OK", exact=True, wait=7)
                        break
            step("waiting-joined")
            need(joined, "the waiting list can be joined from the slot screen")
            tap("Done", "Close", "OK", wait=3)
            if any("Dismiss" in l for l in labels()):
                tap("Cancel", exact=True, wait=3)
                say("the join sheet was still open and was dismissed")
            go_home()
            tap("Settings", wait=3)
            scroll_top()
            if tap("My waiting list", wait=5):
                step("waiting-list-screen")
                need(any("waiting" in l.lower() and "left" not in l.lower() for l in labels())
                     or any("bakly" in l.lower() for l in labels()),
                     "the joined day shows in My waiting list")
                if tap("Leave", "Remove", "Cancel", wait=4):
                    step("waiting-left")
        else:
            step("no-waiting-link")
            need(False, "the slot screen offers the waiting list")

    go_home()

# ---- a stale screen: the clinic cancels the visit while the app is asleep
ensure_app()
go_home()
try:
    mine_tok = api_token(PHONE)
    before = [a for a in api("GET", "/api/v1/appointments?pageSize=50", None, mine_tok).get("items", [])
              if a["status"] in ("Confirmed", "Pending")]
except Exception as e:
    before = []
    say("could not read my appointments:", e)
if not before:
    # nothing active, so make one to leave stale
    try:
        free = free_slots()
        if free:
            made = api("POST", "/api/v1/appointments", {"slotId": free[0]["id"]}, mine_tok)
            before = [made]
            say("booked one from the api to leave stale:", made.get("id"))
    except Exception as e:
        say("could not book one from the api:", e)

if before:
    victim = before[0]
    say("backgrounding on a stale appointment:", victim["id"], victim.get("startsAtLocal"))
    adb("shell", "input", "keyevent", "KEYCODE_HOME"); time.sleep(20)
    try:
        api("POST", "/api/v1/appointments/" + victim["id"] + "/cancel", None, mine_tok)
        say("the clinic cancelled it while the app was away")
    except Exception as e:
        say("cancel from the api failed:", e)
    adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1"); time.sleep(9)
    ensure_app()
    dismiss_snackbar()
    tap("Appointments", wait=4)
    dismiss_snackbar()
    step("after-long-background")
    shown = labels()
    if any("You are booked" in l for l in shown):
        say("FAIL: still on the success screen, so the stale check proves nothing")
        need(False, "the app leaves the success screen so a stale appointment can be seen")
    stale = any("Confirmed" in l or "\u0645\u0624\u0643\u062f" in l for l in shown)
    say("the list still shows it as confirmed:", stale)
    if tap("Cancel appointment", wait=5):
        step("stale-cancel-dialog")
        tap("Yes", "Confirm", "Cancel appointment", "OK", wait=5)
        step("stale-cancel-result")
        after = labels()
        told = [l for l in after if any(k in l.lower() for k in ("cancel", "already", "gone", "error", "wrong", "failed")) or "\u0645\u0644\u063a" in l]
        say("after cancelling a visit the clinic already cancelled:", told[:3])
        need(any("cancel" in l.lower() or "\u0645\u0644\u063a" in l for l in after),
             "a cancel the clinic already did ends on a clear state, not a dead button")
    else:
        say("no cancel action on the stale screen")
else:
    say("no active appointment to make stale")

# ---- a very long name with Arabic and emoji must not break the account card
LONG_NAME = "\u0623\u062d\u0645\u062f \u0639\u0628\u062f \u0627\u0644\u0631\u062d\u0645\u0646 \u0645\u062d\u0645\u062f \u0627\u0644\u0633\u064a\u062f \u0627\u0644\u0637\u0648\u064a\u0644 \u062c\u062f\u064b\u0627 \U0001F9B7\u2728 Dr. Test-Name-Very-Long-Indeed-2026"
try:
    name_tok = api_token(PHONE)
    api("PUT", "/api/v1/me", {"fullName": LONG_NAME}, name_tok)
    say("set a long arabic name with emoji")
except Exception as e:
    name_tok = None
    say("could not set the long name:", e)

# ---- records: My health and Family members, from Settings
ensure_app()
tap("Settings", wait=3)
scroll_top()
try:
    records_on = bool((api("GET", "/api/v1/features").get("features") or {}).get("patientRecords"))
except Exception as e:
    records_on = True
    say("could not read the clinic features:", e)
say("patientRecords on:", records_on)
if name_tok:
    # the app holds the profile it loaded at sign-in, so read it again
    adb("shell", "am", "force-stop", PKG); time.sleep(3)
    adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1"); time.sleep(11)
    ensure_app()
    tap("Settings", wait=4)
    scroll_top()
step("settings-long-name")
say("long name shown:", [l for l in labels() if "\U0001F9B7" in l or "Test-Name" in l or "\u0623\u062d\u0645\u062f" in l][:2])
say("records row present:", any(l.strip().lower() in ("my health", "my records", "سجلاتي الطبية") for l in labels()))
if not records_on:
    say("skipping the records check: the clinic has patientRecords off")
elif tap("My records", "My health", wait=5):
    step("records-my-health")
    dump_logcat("my-health")
    dump_state("my-health")
    need(not any("Offers and news" in l for l in labels()), "tapping the records row leaves the Settings screen")
    need(any("record" in l.lower() or "health" in l.lower() for l in labels()), "the records screen shows record content")
else:
    need(False, "the My records row is present in Settings")
ensure_app()
if not tap("Settings", wait=3):
    go_home()
    tap("Settings", wait=3)
if tap("Family members", wait=5):
    step("records-family")
    back()
else:
    need(False, "the Family members row is present in Settings")
step("settings-after-records")

# ---- a search that matches nothing says so
ensure_app()
go_home()
# The search box is not an EditText node and its hint is truncated in the
# semantics tree ("Search for a doctor, cli..."), so it is tapped by the part of
# the hint that does exist and the text goes to whatever took focus.
time.sleep(6)  # the headline paints before the search box does
scroll_top()   # the home feed restores scrolled, which puts the search box above the fold
reached = tap("Search for a doctor", "\u0627\u0628\u062d\u062b \u0639\u0646 \u0637\u0628\u064a\u0628", wait=2)
if reached:
    adb("shell", "input", "text", "zzzzzz"); time.sleep(4)
step("search-empty")
labs = labels()
said = [l for l in labs if ("no " in l.lower() and ("result" in l.lower() or "doctor" in l.lower() or "match" in l.lower())) or "\u0644\u0627 \u062a\u0648\u062c\u062f" in l or "\u0644\u0645 \u0646\u062c\u062f" in l]
say("empty search says:", said[:2])
need(reached, "the search field is reachable from the home screen")
need(bool(said), "a search with no matches tells the patient")

if name_tok:
    try:
        api("PUT", "/api/v1/me", {"fullName": "Claude Live Test"}, name_tok)
        say("restored the test name")
    except Exception as e:
        say("could not restore the name:", e)

# ---- language switch and RTL
ensure_app()
tap("Find a doctor", wait=3)
if any("\u0645\u0648\u0627\u0639\u064a\u062f\u064a" in l for l in labels()):
    step("home-ar-rtl")
elif tap("\u0627\u0644\u0639\u0631\u0628\u064a\u0629", exact=True, wait=4):
    step("home-ar-rtl")
    need(any("\u0645\u0648\u0627\u0639\u064a\u062f\u064a" in l or "\u0627\u0644\u0625\u0639\u062f\u0627\u062f\u0627\u062a" in l for l in labels()), "the app switched to Arabic")
else:
    need(False, "the Arabic language switch is reachable from the home screen")
for name, tab in (("appointments", "\u0645\u0648\u0627\u0639\u064a\u062f\u064a"), ("settings", "\u0627\u0644\u0625\u0639\u062f\u0627\u062f\u0627\u062a")):
    go_home()
    ensure_app()
    ok = tap(tab, wait=3)
    step("ar-" + name)
    labs = labels()
    signed_out = any("\u0625\u0631\u0633\u0627\u0644 \u0627\u0644\u0631\u0645\u0632" in l for l in labs)
    if name == "appointments":
        need(ok and (any("\u0645\u0648\u0627\u0639\u064a\u062f\u064a" in l for l in labs) or signed_out),
             "the Arabic appointments tab opens (or asks to sign in)")
    else:
        need(ok and any("\u0627\u0644\u0625\u0639\u062f\u0627\u062f\u0627\u062a" in l for l in labs),
             "the Arabic settings tab opens")
# ---- the appointment screens in Arabic: past tab holds the appointment this run cancelled
go_home()
tap("\u0645\u0648\u0627\u0639\u064a\u062f\u064a", wait=3)
if tap("\u0627\u0644\u0633\u0627\u0628\u0642\u0629", wait=4):
    step("ar-past")
    if tap("\u0628\u0643\u0644\u064a", wait=4):
        step("ar-appointment-detail")
        need(any("\u0645\u0644\u063a" in l or "\u0623\u0644\u063a" in l for l in labels()),
             "the Arabic appointment screen shows the cancelled state")
        scroll()
        step("ar-appointment-detail-scrolled")
# ---- the chosen language survives a restart
adb("shell", "am", "force-stop", PKG); time.sleep(3)
adb("shell", "monkey", "-p", PKG, "-c", "android.intent.category.LAUNCHER", "1"); time.sleep(11)
ensure_app()
step("after-restart")
need(any("\u0645\u0648\u0627\u0639\u064a\u062f\u064a" in l or "\u0627\u0644\u0625\u0639\u062f\u0627\u062f\u0627\u062a" in l for l in labels()),
     "the app keeps the chosen language after a restart")
dump_logcat("end")
say("done")
if FAILS:
    say("FAILED STEPS:", FAILS)
    sys.exit(1)
