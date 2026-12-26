#!/usr/bin/env python3
"""Takes the screenshots in design/screenshots from the real app on an Android emulator.

    python3 -I tool/screenshots.py <en|sr|ru> [phase ...]      (run in app/)

Without phases it does a whole run for one language: it switches the emulator to that language,
installs apk/CallRecorder-<version>.apk fresh, goes through the first-time setup and then through
every screen, dialog and notification. It needs a rootable emulator (the system language is
changed with `adb root`), `ffmpeg` for the sample recordings, and it wipes the app, the folder
Recordings/CallRecorder and the call log entries of the sample numbers on that emulator.
Never point it at a real phone.
"""
import datetime
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from zoneinfo import ZoneInfo

APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(APP)
ADB = os.path.expanduser('~/Library/Android/sdk/platform-tools/adb')
SERIAL = os.environ.get('SERIAL', 'emulator-5554')
PKG = 'local.recorder.callrec'
DIR = '/sdcard/Recordings/CallRecorder'
LOCALES = {'en': 'en-US', 'sr': 'sr-Latn-RS', 'ru': 'ru-RU'}
RES = {'en': 'values', 'sr': 'values-b+sr+Latn', 'ru': 'values-ru'}
CALLER = '5550188'  # the number of the test call, saved as a contact
CALLER_NAME = 'Nikola'

# The sample list: days ago, time, seconds, call type (1 incoming, 2 outgoing, 0 not in the call log), number, name.
SAMPLES = [
    (0, '14.05.12', 222, 2, '+1 555 0142', 'Anna Weber'),
    (0, '09.12.40', 47, 1, '+1 555 0199', ''),
    (1, '18.30.05', 624, 1, '+1 555 0117', 'Marko'),
    (1, '11.02.33', 95, 2, '+1 555 0163', 'Dental clinic'),
    (3, '16.45.10', 31, 0, '', ''),
    (6, '10.20.48', 318, 2, '+1 555 0125', 'Мария'),
]
STARRED = ['Marko', 'Мария']

# Where the pictures go; OUT puts them somewhere else than design/screenshots.
OUT = os.environ.get('OUT', os.path.join(ROOT, 'design', 'screenshots'))

# The notes of the same call, as the language model would have written them.
NOTES = {
    'en': {'topic': 'Delivery to the flat on Saturday', 'summary': 'Marko needs somebody at the flat on Saturday morning for the delivery.',
           'facts': ['The delivery comes between ten and twelve.', 'The code for the gate is 4417, then the bell.'],
           'todo': ['Be at the flat on Saturday morning.', 'Bring the invoice to be signed.'], 'open': []},
    'sr': {'topic': 'Dostava u stan u subotu', 'summary': 'Marku treba neko u stanu u subotu ujutru zbog dostave.',
           'facts': ['Dostava stiže između deset i dvanaest.', 'Šifra za kapiju je 4417, pa zvono.'],
           'todo': ['Biti u stanu u subotu ujutru.', 'Poneti račun na potpis.'], 'open': []},
    'ru': {'topic': 'Доставка в квартиру в субботу', 'summary': 'Марко нужно, чтобы кто-то был в квартире в субботу утром во время доставки.',
           'facts': ['Доставка будет с десяти до двенадцати.', 'Код от калитки 4417, потом звонок.'],
           'todo': ['Быть в квартире в субботу утром.', 'Взять счёт на подпись.'], 'open': []},
}

# What was said in the sample call with Marko, as the phone would have written it down:
# milliseconds from the start, and the sentence. Shown on the call's page and found by the search.
TALK = {
    'en': [(3000, "Hey, it's Marko. Do you have a minute? It's about Saturday."), (9000, 'Sure, go ahead.'),
           (12000, 'The delivery comes between ten and twelve, so somebody has to be at the flat.'),
           (31000, "I can be there. What's the code for the gate?"),
           (36000, '4417, then the bell. And bring the invoice, they want it signed.'),
           (48000, 'Okay. Invoice, code 4417, Saturday morning.')],
    'sr': [(3000, 'Ćao, Marko ovde. Imaš li minut? Radi se o suboti.'), (9000, 'Naravno, reci.'),
           (12000, 'Dostava stiže između deset i dvanaest, pa neko mora da bude u stanu.'),
           (31000, 'Mogu ja da budem tamo. Koja je šifra za kapiju?'),
           (36000, '4417, pa zvono. I ponesi račun, hoće da ga potpišemo.'),
           (48000, 'Važi. Račun, šifra 4417, subota ujutru.')],
    'ru': [(3000, 'Привет, это Марко. Есть минута? Я насчёт субботы.'), (9000, 'Конечно, говори.'),
           (12000, 'Доставка будет с десяти до двенадцати, так что кто-то должен быть в квартире.'),
           (31000, 'Я могу там быть. Какой код от калитки?'),
           (36000, '4417, потом звонок. И возьми счёт, его нужно подписать.'),
           (48000, 'Хорошо. Счёт, код 4417, суббота утром.')],
}

# Labels of Android's own screens that the run has to tap, per language (Android 15 emulator).
SYSTEM = {
    'wireless': {'en': 'Wireless debugging', 'sr': 'Bežično otklanjanje grešaka', 'ru': 'Отладка по Wi-Fi'},
    'pair_code': {'en': 'Pair device with pairing code', 'sr': 'Uparite uređaj pomoću koda za uparivanje',
                  'ru': 'Подключить устройство с помощью кода подключения'},
    'menu': {'en': 'Show menu', 'sr': 'Prikaži meni', 'ru': 'Показать меню'},
    'back': {'en': 'Back', 'sr': 'Nazad', 'ru': 'Назад'},
}

lang = 'en'
arb = {}
strings = {}


# ---- the device ---------------------------------------------------------------------------------

def adb(*args, timeout=120):
    return subprocess.run([ADB, '-s', SERIAL, *args], capture_output=True, timeout=timeout).stdout.decode('utf-8', 'replace')


def sh(cmd, timeout=120):
    return adb('shell', cmd, timeout=timeout)


def emu(*args):
    return adb('emu', *args)


class Node:
    def __init__(self, n):
        self.label = n.get('text') or n.get('content-desc') or ''
        self.cls = n.get('class') or ''
        self.id = n.get('resource-id') or ''
        self.pkg = n.get('package') or ''
        self.x1, self.y1, self.x2, self.y2 = map(int, re.match(r'\[(-?\d+),(-?\d+)\]\[(-?\d+),(-?\d+)\]', n.get('bounds')).groups())
        self.x, self.y = (self.x1 + self.x2) // 2, (self.y1 + self.y2) // 2

    def __repr__(self):
        return '%d,%d %s' % (self.x, self.y, self.label.replace('\n', ' / ')[:90])


def ui():
    """What is on the screen now, as a list of nodes."""
    for _ in range(5):
        out = adb('exec-out', 'uiautomator', 'dump', '/dev/tty')
        i, j = out.find('<?xml'), out.rfind('</hierarchy>')
        if i >= 0 and j > 0:
            try:
                return [Node(n) for n in ET.fromstring(out[i:j + 12].encode('utf-8')).iter('node')]
            except ET.ParseError:
                pass
        time.sleep(1)
    return []


def matches(n, s, loose):
    if n.label == s or s in n.label.split('\n'):
        return True
    return loose and s in n.label


def find(s, loose=False, nodes=None, cls=''):
    hits = [n for n in (nodes if nodes is not None else ui()) if n.label and matches(n, s, loose) and n.cls.endswith(cls)]
    # The smallest node that carries the text: a row rather than the list around it.
    return min(hits, key=lambda n: (n.x2 - n.x1) * (n.y2 - n.y1)) if hits else None


def wait(s, timeout=20, loose=False, cls=''):
    end = time.time() + timeout
    while True:
        n = find(s, loose, cls=cls)
        if n:
            return n
        if time.time() > end:
            raise SystemExit('NOT ON SCREEN: %r\n%s' % (s, '\n'.join(map(repr, [n for n in ui() if n.label]))))
        time.sleep(0.7)


def gone(s, timeout=20, loose=False):
    end = time.time() + timeout
    while find(s, loose) and time.time() < end:
        time.sleep(0.7)


def tap_at(x, y):
    sh('input tap %d %d' % (x, y))
    time.sleep(0.8)


def tap(s, timeout=20, loose=False, cls=''):
    n = wait(s, timeout, loose, cls)
    tap_at(n.x, n.y)
    return n


def swipe(dy, x=540, y=1500, ms=400):
    """Moves the content by dy pixels: negative scrolls further down the page."""
    sh('input swipe %d %d %d %d %d' % (x, y, x, y + dy, ms))
    time.sleep(0.9)


def scroll_to(s, loose=False, tries=8, dy=-700):
    for _ in range(tries):
        n = find(s, loose)
        if n and 250 < n.y < 2150:
            return n
        swipe(dy)
    raise SystemExit('NOT FOUND BY SCROLLING: %r' % s)


def back():
    sh('input keyevent 4')
    time.sleep(0.8)


def shade(open_=True):
    sh('cmd statusbar ' + ('expand-notifications' if open_ else 'collapse'))
    time.sleep(1.2)


def focus():
    return sh('dumpsys window | grep mCurrentFocus').strip()


def launch():
    sh('am start -n %s/.MainActivity' % PKG)
    time.sleep(1.5)


def shot(name, pause=0.7):
    time.sleep(pause)
    out = os.path.join(OUT, lang)
    os.makedirs(out, exist_ok=True)
    path = os.path.join(out, name + '.png')
    data = screencap()
    if not data.startswith(b'\x89PNG'):
        raise SystemExit('screenshot failed: ' + name)
    with open(path, 'wb') as f:
        f.write(data)
    print('  shot', lang + '/' + name)
    return path


# ---- texts --------------------------------------------------------------------------------------

def load_texts():
    global arb, strings
    arb = json.load(open(os.path.join(APP, 'lib', 'l10n', 'app_%s.arb' % lang), encoding='utf-8'))
    tree = ET.parse(os.path.join(APP, 'android', 'app', 'src', 'main', 'res', RES[lang], 'strings.xml'))
    strings = {e.get('name'): (e.text or '').replace("\\'", "'") for e in tree.getroot().iter('string')}


def t(key, **args):
    """A text of the screens (lib/l10n)."""
    s = arb[key]
    for k, v in args.items():
        s = s.replace('{%s}' % k, str(v))
    return s


def a(key, *args):
    """A text of the Android side (strings.xml)."""
    s = strings[key]
    for i, v in enumerate(args, 1):
        s = s.replace('%%%d$s' % i, str(v))
    return s


def system(key):
    return SYSTEM[key][lang]


# ---- getting the emulator ready -----------------------------------------------------------------

def locale():
    """Switches the whole emulator to the language of the run."""
    want = LOCALES[lang]
    if '[' + want.replace('-Latn', '').replace('-', '_') in sh('dumpsys activity | grep -m1 mGlobalConfiguration'):
        print('system language is already', want)
        return
    print('switching the system language to', want)
    # The setting is what the system reads when it starts; it is written to disk a moment later.
    sh('settings put system system_locales %s' % want)
    time.sleep(6)
    adb('root')
    time.sleep(3)
    adb('wait-for-device')
    # Stopped and started in two calls: when the shell of the first one dies with the
    # framework, a "start" in the same line never runs and the emulator stays down.
    sh('setprop persist.sys.locale %s; stop' % want)
    time.sleep(3)
    adb('wait-for-device')
    sh('start')
    time.sleep(25)
    adb('wait-for-device')
    for _ in range(90):
        if 'Launcher' in focus() or 'launcher' in focus():
            break
        sh('wm dismiss-keyguard; input keyevent 82')
        time.sleep(2)
    else:
        raise SystemExit('the emulator did not come back: ' + focus())
    adb('unroot')
    time.sleep(3)
    adb('wait-for-device')
    time.sleep(5)
    print('system language:', sh('getprop persist.sys.locale').strip(), '|', sh('settings get system system_locales').strip())


def device_day(days_ago=0):
    tz = ZoneInfo(sh('getprop persist.sys.timezone').strip())
    now = datetime.datetime.fromtimestamp(int(sh('date +%s').strip()), tz)
    # Before the afternoon the samples of "today" would lie in the future, where the app does not
    # look for the name of the caller: then the whole set is one day older.
    h, m, sec = map(int, max(c for d, c, *_ in SAMPLES if d == 0).split('.'))
    if now < now.replace(hour=h, minute=m, second=sec) + datetime.timedelta(minutes=10):
        days_ago += 1
    return now - datetime.timedelta(days=days_ago), tz


def contact(name, number):
    data = 'content query --uri content://com.android.contacts/data --projection data1 --where "data1=\'%s\'"' % number
    if number in sh(data):
        return
    sh('content insert --uri content://com.android.contacts/raw_contacts --bind account_type:n: --bind account_name:n:')
    rid = re.search(r'_id=(\d+)', sh("content query --uri content://com.android.contacts/raw_contacts --projection _id --sort '_id DESC'")).group(1)
    row = 'content insert --uri content://com.android.contacts/data --bind raw_contact_id:i:%s --bind mimetype:s:vnd.android.cursor.item/' % rid
    sh(row + 'name --bind data1:s:"%s"' % name)
    sh(row + 'phone_v2 --bind data1:s:"%s" --bind data2:i:2' % number)


def samples():
    """Puts the sample recordings and their call log entries on the emulator."""
    sh('rm -f %s/*.m4a %s/*.aac; mkdir -p %s' % (DIR, DIR, DIR))
    # The phone's dialler, once its call list has been opened, blanks the names of the sample
    # calls whenever the call log changes. It starts again by itself for the next call.
    sh('am force-stop com.google.android.dialer')
    sh('content delete --uri content://call_log/calls --where "number LIKE \'+1 555 01%%\' OR number=\'%s\'"' % CALLER)
    # The call log and the contacts first, the files last: the app gives up looking for the name
    # of an old recording at once, so it must never see one before the phone knows the caller.
    # Real contacts, because the phone wipes a name from the call log when no contact stands behind it.
    for name, number in [(CALLER_NAME, CALLER)] + [(x[5], x[4]) for x in SAMPLES if x[5]]:
        contact(name, number)
    tmp = tempfile.mkdtemp(prefix='callrec-samples-')
    files = []
    for days, clock, seconds, kind, number, name in SAMPLES:
        day, tz = device_day(days)
        stamp = day.strftime('%Y-%m-%d') + ' ' + clock
        f = os.path.join(tmp, stamp + '.m4a')
        # A quiet tone, so that no real call audio is involved.
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'lavfi', '-i', 'sine=frequency=330:sample_rate=48000:duration=%d' % seconds,
                        '-filter:a', 'volume=0.15', '-ac', '1', '-c:a', 'aac', '-b:a', '64k', f], check=True)
        files.append((f, stamp))
        if kind:
            start = datetime.datetime.strptime(stamp, '%Y-%m-%d %H.%M.%S').replace(tzinfo=tz)
            ms = int(start.timestamp() * 1000) - 8000
            sh('content insert --uri content://call_log/calls --bind number:s:"%s" --bind type:i:%d --bind date:l:%d '
               '--bind duration:i:%d --bind new:i:0%s' % (number, kind, ms, seconds, ' --bind name:s:"%s"' % name if name else ''))
    time.sleep(2)
    for f, stamp in files:
        adb('push', f, DIR + '/' + stamp + '.m4a')
    # The transcript of the call with Marko, in the language of the run. It lies next to the
    # recordings, so the app shows it without the speech model being downloaded.
    marko = [stamp for (_, stamp), sample in zip(files, SAMPLES) if sample[5] == 'Marko'][0]
    text = os.path.join(tmp, 'talk.json')
    with open(text, 'w', encoding='utf-8') as out:
        json.dump({'v': 1, 'model': 'parakeet-v3', 'lines': [{'t': at, 'd': 4000, 'text': said, 'who': 2 - i % 2} for i, (at, said) in enumerate(TALK[lang])]}, out, ensure_ascii=False)
    sh('mkdir -p %s/.transcripts' % DIR)
    adb('push', text, '%s/.transcripts/%s.json' % (DIR, marko))
    notes = os.path.join(tmp, 'notes.json')
    with open(notes, 'w', encoding='utf-8') as out:
        json.dump({**NOTES[lang], 'v': 1, 'model': 'gemma-4-e2b'}, out, ensure_ascii=False)
    sh('mkdir -p %s/.notes' % DIR)
    adb('push', notes, '%s/.notes/%s.json' % (DIR, marko))
    print(sh('ls %s %s/.transcripts' % (DIR, DIR)))


def apk():
    version = re.search(r'^version:\s*([\d.]+)', open(os.path.join(APP, 'pubspec.yaml')).read(), re.M).group(1)
    return os.path.join(ROOT, 'apk', 'CallRecorder-%s.apk' % version)


def fresh():
    """The state of a phone on which the app was never installed."""
    emu('gsm', 'cancel', CALLER)  # a call left ringing by a run that failed
    adb('uninstall', PKG)
    sh('pkill -f "^callrec_helper"')
    sh('settings put global adb_wifi_enabled 0; settings put global development_settings_enabled 0; svc wifi enable')
    sh('cmd statusbar collapse; input keyevent 3')
    sh('rm -f %s/*.m4a %s/*.aac %s/.transcripts/*.json %s/.notes/*.json' % (DIR, DIR, DIR, DIR))
    contact(CALLER_NAME, CALLER)
    print(adb('install', apk(), timeout=300).strip())
    sh('settings put global development_settings_enabled 0')
    launch()
    time.sleep(3)


PHASES = {}


def phase(f):
    PHASES[f.__name__] = f
    return f


@phase
def prepare():
    locale()
    fresh()


def screencap():
    return subprocess.run([ADB, '-s', SERIAL, 'exec-out', 'screencap', '-p'], capture_output=True, timeout=60).stdout


def titles():
    """The titles of the app's notifications that are up now."""
    out = sh('dumpsys notification --noredact')
    found = []
    for block in out.split('NotificationRecord(')[1:]:
        if ' pkg=%s ' % PKG in block.split('\n', 1)[0]:
            found += re.findall(r'android\.title=\w+ \((.*)\)', block)
    return found


def has_title(title, among=None):
    return any(x.startswith(title) for x in (titles() if among is None else among))


def wait_title(title, timeout=60):
    end = time.time() + timeout
    while not has_title(title):
        if time.time() > end:
            raise SystemExit('NO NOTIFICATION: %r (up now: %r)' % (title, titles()))
        time.sleep(0.3)


def permission_dialog():
    """Android's own "Allow …?" dialog, if it is on the screen."""
    return next((n for n in ui() if n.id.endswith('permission_allow_button')), None)


def long_press(n):
    sh('input swipe %d %d %d %d 900' % (n.x, n.y, n.x, n.y))
    time.sleep(0.8)


def test_call(seconds=8):
    """An incoming call from the sample contact, answered and ended. The screen cannot be read
    while it lasts (the timers never stand still), so this goes by the notifications."""
    emu('gsm', 'call', CALLER)
    # Answer only once the phone rings, and see that it took: on a slow emulator the key
    # pressed too early opens the dialler and the call is left ringing.
    for _ in range(40):
        state = call_state()
        if state == 2:
            break
        if state == 1:
            sh('input keyevent 5')
        time.sleep(1.5)
    else:
        emu('gsm', 'cancel', CALLER)
        raise SystemExit('the test call was not answered')
    wait_title(a('g_recording_t', '').strip(), 60)
    time.sleep(seconds)


def call_state():
    """0 no call, 1 ringing, 2 in a call."""
    m = re.search(r'mCallState=(\d)', sh('dumpsys telephony.registry | grep -m1 mCallState'))
    return int(m.group(1)) if m else -1


def hang_up():
    emu('gsm', 'cancel', CALLER)
    wait_title(a('g_saved_t', '').strip(), 90)
    time.sleep(2.5)


@phase
def first_run():
    launch()
    # On a new phone the Setup page opens by itself, a moment after the list: wait for it and
    # go back, to show the list as it is on a first launch.
    wait(t('s1Button'), 60)
    back()
    wait(t('actionSetUp'), 30)
    shot('01-home-first-run')
    tap(t('actionSetUp'))
    wait(t('notifTitle'))
    shot('02-setup-step-1-developer-options')
    tap(t('allow'))
    time.sleep(2)
    n = permission_dialog()
    if n:
        shot('07-notification-permission')
        tap_at(n.x, n.y)
    gone(t('notifTitle'))
    tap(t('s1Button'))
    wait_title(a('n_dev_t'), 20)
    time.sleep(1.5)
    shot('17-guide-notification-in-settings')
    back()
    wait(t('s1Button'))
    sh('settings put global development_settings_enabled 1; svc wifi disable')
    wait(t('s2Button'))
    shot('03-setup-step-2-wifi')
    sh('svc wifi enable')
    wait(t('s3Button'), 60)
    shot('04-setup-step-3-wireless-debugging')
    sh('settings put global adb_wifi_enabled 1')
    wait(t('s4Button'), 30)
    shot('05-setup-step-4-pair')
    tap(t('language'))
    wait(t('languageSystem'))
    shot('06-language')
    back()


@phase
def pairing():
    sh('settings put global adb_wifi_enabled 1')
    launch()
    wait(t('s4Title'), 30, loose=True)
    time.sleep(2)
    if find(t('s4Button')):
        tap(t('s4Button'))
    wait(t('pairWaiting'))
    shot('08-setup-step-4-waiting')
    scroll_to(t('typeHere'))
    tap(t('typeHere'))
    scroll_to(t('pair'))
    shot('10-setup-step-4-type-here')
    tap(t('typeHide'))
    tap(t('s3Button'))
    # The words, not the switch beside them, and only once the list has stopped scrolling.
    wait(system('wireless'), 30, cls='TextView')
    wait_title(a('n_wait_t'), 20)
    time.sleep(1.5)
    shot('09-notification-what-to-tap')
    tap(system('wireless'), cls='TextView')
    tap(system('pair_code'), 30, cls='TextView')
    code = None
    for _ in range(30):
        code = next((n.label for n in ui() if re.fullmatch(r'\d{6}', n.label)), None)
        if code and has_title(a('n_enter_t')):
            break
        time.sleep(0.5)
    if not code:
        raise SystemExit('no pairing code on the screen')
    shot('11-pairing-code-on-screen')
    shade()
    wait(a('n_enter_action'))
    shot('12-notification-enter-code')
    tap(a('n_enter_action'))
    time.sleep(1.5)
    sh('input text ' + code)
    shot('13-notification-code-typed')
    send = next((n for n in ui() if n.id.endswith('remote_input_send')), None)
    if send:
        tap_at(send.x, send.y)
    else:
        sh('input keyevent 66')
    wait_title(a('n_connected_t'), 90)
    time.sleep(1.5)
    shot('14-notification-recording-is-on')
    tap(a('n_connected_t'), 60)
    wait(t('s6Waiting'), 30)
    shot('18-setup-step-5-test-call')
    # The test call ends the setup.
    sh('input keyevent 3')
    test_call()
    hang_up()
    launch()
    # Recording works; one step and the two offers are left. Leaving now keeps the way back on the main screen.
    wait(t('s7Skip'), 40)
    shot('15-setup-step-6-keep-the-app')
    scroll_to(t('setupLater'))
    tap(t('setupLater'))
    wait(t('setupContinue'))
    shot('19-setup-reminder-on-home')
    tap(t('setupContinue'))
    wait(t('keepDone'))
    tap(t('keepDone'))
    wait(t('s8Skip'), 20)
    shot('16-setup-transcripts')
    scroll_to(t('s8Skip'))
    tap(t('s8Skip'))
    wait(t('toRecordings'), 20)
    shot('19-setup-done')


def dark(name, pause=2):
    """The screen that is open now, once more in the dark theme."""
    sh('cmd uimode night yes')
    try:
        shot(name + '-dark', pause=pause)
    finally:
        sh('cmd uimode night no')
    time.sleep(1.5)


def home():
    """Back to the list of recordings, whatever page is open."""
    sh('cmd statusbar collapse')
    launch()
    for _ in range(6):
        nodes = ui()
        if find(t('settings'), nodes=nodes) and find('Call Recorder', nodes=nodes):
            return
        back()
    raise SystemExit('cannot get back to the list')


def row_menu(name):
    """Opens the three-dot menu of the recording with that name."""
    wait(name)  # the list is redrawn after every change
    nodes = ui()
    row = find(name, nodes=nodes)
    menu = min((n for n in nodes if n.label == system('menu')), key=lambda n: abs(n.y - row.y))
    tap_at(menu.x, menu.y)


def status_button():
    nodes = ui()
    for key in ('tipReady', 'tipReadyUnfinished', 'tipProblem', 'tipOff', 'tipStarting', 'tipRecording'):
        n = find(t(key), nodes=nodes, cls='Button')
        if n:
            return n
    raise SystemExit('no status icon')


@phase
def screens():
    # The list with nothing in it, as it is right after the setup.
    sh('rm -f %s/*.m4a %s/*.aac' % (DIR, DIR))
    home()
    wait(t('emptyNone'), 40)
    shot('47-home-empty')
    samples()
    home()
    wait('Anna Weber', 40)
    for name in STARRED:
        row_menu(name)
        if find(t('menuStar')):
            tap(t('menuStar'))
        else:
            back()
    time.sleep(1)
    shot('20-home')
    dark('20-home')
    row_menu('Anna Weber')
    wait(t('menuShare'))
    shot('21-home-recording-menu')
    tap(t('menuCopy'))
    shot('22-home-number-copied', pause=0.4)
    time.sleep(3)
    row_menu('Anna Weber')
    tap(t('delete'))
    wait(t('deleteTitle'))
    shot('23-home-delete-dialog')
    tap(t('cancel'))
    row = tap('Marko')
    time.sleep(4)
    shot('24-home-player')
    # While it plays the screen never stands still, and then it cannot be read: pause first.
    tap_at(row.x, row.y)
    dark('24-home-player')
    # The page of the call, with what was said in it.
    nodes = ui()
    mark = min((n for n in nodes if n.label == t('textTitle')), key=lambda n: abs(n.y - row.y))
    tap_at(mark.x, mark.y)
    wait(t('notesTitle'))
    shot('45-call-notes')
    dark('45-call-notes')
    swipe(-1100)
    shot('45-call-transcript')
    back()
    tap(t('close'))
    tap(t('filterIncoming'))
    shot('25-home-incoming')
    tap(t('filterAll'))
    tap(t('showStarred'))
    shot('26-home-starred')
    tap(t('showAll'))
    tap(t('search'))
    time.sleep(1)
    sh('input text Mar')
    shot('27-home-search', pause=1.2)
    tap(t('searchClose'))
    tap(t('search'))
    time.sleep(1)
    sh('input text zzz')
    shot('28-home-search-nothing', pause=1.2)
    tap(t('searchClose'))
    # A word that only the transcript has.
    tap(t('search'))
    time.sleep(1)
    sh('input text 4417')
    wait('0:36', 15)
    shot('46-home-search-what-was-said', pause=1.2)
    tap(t('searchClose'))
    long_press(wait('Dental clinic'))
    tap('Marko')
    wait(t('selectedCount', n=2))
    shot('29-home-several-selected')
    tap(t('close'))

    n = status_button()
    tap_at(n.x, n.y)
    wait(t('testButton'))
    shot('30-status')
    dark('30-status')
    tap(t('testButton'))
    wait(t('testOk'), 30)
    shot('31-status-test-passed', pause=0.3)
    time.sleep(4)
    tap(t('permsShow'))
    swipe(-1600)
    swipe(-1600)
    shot('32-status-permissions')
    back()

    tap(t('settings'))
    wait(t('recordCalls'))
    shot('33-settings')
    dark('33-settings')
    scroll_to(t('speechModel'))
    shot('37-settings-transcripts')
    swipe(-1600)
    swipe(-1600)
    shot('34-settings-more')
    tap(t('deleteOld'))
    wait(t('after30'))
    shot('35-settings-delete-old')
    back()
    tap(t('undoSetup'))
    wait(t('undoText'))
    shot('36-settings-undo-the-setup')
    back()
    back()


@phase
def extra():
    """The same screens with large text and with the phone on its side."""
    home()
    sh('settings put system font_scale 1.3')
    try:
        time.sleep(3)
        shot('60-home-large-text')
        tap(t('settings'))
        scroll_to(t('stereo'))
        shot('61-settings-large-text')
    finally:
        sh('settings put system font_scale 1.0')
    time.sleep(3)
    home()
    sh('settings put system accelerometer_rotation 0; settings put system user_rotation 1')
    try:
        time.sleep(3)
        shot('62-home-landscape')
        nodes = ui()
        row = find('Marko', nodes=nodes)
        if row:
            mark = min((n for n in nodes if n.label == t('textTitle')), key=lambda n: abs(n.y - row.y))
            tap_at(mark.x, mark.y)
            wait(t('notesTitle'))
            shot('63-call-landscape')
            back()
    finally:
        sh('settings put system user_rotation 0')
    time.sleep(2)


@phase
def calls():
    home()
    sh('input keyevent 3')
    test_call(5)
    shade()
    shot('40-notification-recording')
    tap_at(500, 650)  # the phone's own notification of the call, the first in the list
    time.sleep(2.5)
    shot('41-call-screen-rec-badge')
    launch()
    time.sleep(2.5)
    shot('42-home-during-call')
    hang_up()
    shot('43-home-after-call')
    shade()
    shot('44-notification-call-recorded')
    shade(False)


@phase
def problem():
    """What the app shows when calls are not recorded: switched off, and no Wi-Fi after the recorder has stopped."""
    home()
    tap(t('settings'))
    tap(t('recordCalls'))
    back()
    wait(t('turnOn'))
    shot('53-home-recording-off')
    tap(t('turnOn'))
    wait_title(a('g_ready_t'), 60)

    sh('svc wifi disable')
    time.sleep(3)
    sh('pkill -f "^callrec_helper"')
    wait(t('s2Button'), 60)
    shot('50-home-not-recording')
    n = status_button()
    tap_at(n.x, n.y)
    wait(t('testButton'))
    shot('51-status-not-recording')
    # The warning notification drops down over the page at about this moment: let it go first.
    dark('51-status-not-recording', pause=9)
    back()
    wait_title(a('g_alert_wifi'), 120)
    time.sleep(1.5)
    shade()
    shot('52-notification-not-recording')
    shade(False)
    sh('svc wifi enable')
    wait_title(a('g_ready_t'), 120)


def main():
    global lang
    if len(sys.argv) < 2 or sys.argv[1] not in LOCALES:
        raise SystemExit(__doc__)
    lang = sys.argv[1]
    load_texts()
    for name in (sys.argv[2:] or list(PHASES)):
        print('==', lang, name)
        PHASES[name]()


if __name__ == '__main__':
    main()
