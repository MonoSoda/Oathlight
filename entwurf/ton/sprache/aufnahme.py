"""Nimmt alle Zeilen mit Chatterbox (MIT) auf: abschnittsweise nach regie.py, jeder Abschnitt wird gegengehoert und notfalls neu gesprochen.
Aufruf: aufnahme.py <Modell> <Vorlagen> <zeilen.json> <Ziel>. Mehrere Laeufe teilen sich die Arbeit, fertige Zeilen bleiben."""
import sys, os, json, re, subprocess, difflib, zlib, numpy as np, torch, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from regie import teile
torch.set_num_threads(2)
from chatterbox.mtl_tts import ChatterboxMultilingualTTS
MODELL, VOR, ZEILEN, ZIEL = sys.argv[1:5]; os.makedirs(ZIEL, exist_ok=True)
m = ChatterboxMultilingualTTS.from_local(MODELL, 'cpu'); R = m.sr
ohr = subprocess.Popen([os.environ.get('PY', 'python3'), os.path.join(os.path.dirname(os.path.abspath(__file__)), 'hoerer.py')], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, bufsize=1)
def gehoert(l, f):
    ohr.stdin.write(f'{l}\t{f}\n'); ohr.stdin.flush()
    while True:
        z = ohr.stdout.readline()
        if z == '': raise SystemExit('Hoerer weg')
        if z[0] == '=': return z[1:].strip()
def glatt(t): return re.sub(r'[^a-zäöüß ]', '', t.lower().replace('-', ' '))
def putzen(x):
    n = int(.02 * R); e = np.array([np.sqrt((x[i:i + n] ** 2).mean()) for i in range(0, len(x) - n, n)]); ix = np.where(e > .045 * e.max())[0]
    if len(ix) < 5: return x
    lauf = np.split(ix, np.where(np.diff(ix) > 14)[0] + 1)
    if len(lauf) > 1 and len(lauf[-1]) < 12: lauf = lauf[:-1] # kurzes Gemurmel nach dem Satz
    a, b = max(0, lauf[0][0] - 3) * n, (lauf[-1][-1] + 7) * n
    x = x[a:b].copy(); k = min(int(.05 * R), len(x) // 4); x[-k:] *= np.linspace(1, 0, k); j = int(.01 * R); x[:j] *= np.linspace(0, 1, j)
    return x
def abschnitt(who, l, text, e, saat):
    best = None
    for take in range(5):
        torch.manual_seed(saat + 977 * take)
        # Viel Gefuehl beschleunigt, wenig Vorgabe bremst wieder
        w = m.generate(text, l, audio_prompt_path=f'{VOR}/{who}_{l}.wav', exaggeration=min(e, 1.3), cfg_weight=(.35, .45, .3, .55, .4)[take], temperature=(.8, .75, .85, .7, .65)[take])[0].numpy()
        x = putzen(w); f = f'{ZIEL}/tmp{os.getpid()}.wav'; sf.write(f, x, R); hat = gehoert(l, f)
        gut = difflib.SequenceMatcher(None, glatt(text), glatt(hat), autojunk=False).ratio(); s = len(x) / R; soll = len(text) / 14
        if s > soll * 1.9 + 1.2 or s < soll * .5: gut -= .3
        if best is None or gut > best[0]: best = (gut, x, hat, take)
        if gut >= (.88 if len(text) > 20 else .75) or (take >= 2 and best[0] > .8): break
    return best
Z = json.load(open(ZEILEN)); Z.sort(key=lambda z: (z['who'] == 'chronik') + 2 * (z['ort'] == 'ruf'))
for l in ('en', 'de'):
    for z in Z:
        name = f"{l}_{z['nr']:03d}"
        try: os.close(os.open(f'{ZIEL}/{name}.belegt', os.O_CREAT | os.O_EXCL))
        except FileExistsError: continue
        stuecke, marken, t, info = [np.zeros(int(.05 * R))], [[0, .05]], .05, []
        for i, (text, e, pause, bis) in enumerate([[z[l], z['gefuehl'], 0., 1.]] if 'gefuehl' in z else teile(z['de'], z[l])):
            gut, x, hat, take = abschnitt(z['who'], l, text, e, zlib.crc32((name + str(i)).encode()) % 10 ** 6)
            laut = .115 * 10 ** (np.clip((e - .7) * 5, -2, 2.5) / 20); x = x * laut / np.sqrt((x[np.abs(x) > .05 * np.abs(x).max()] ** 2).mean()); x *= min(1, .93 / np.abs(x).max())
            t += len(x) / R; marken.append([round(bis, 4), round(t, 2)]); stuecke += [x, np.zeros(int(pause * R))]
            if pause: t += int(pause * R) / R; marken.append([round(bis, 4), round(t, 2)])
            info.append([round(gut, 2), take, hat, text])
        sf.write(f'{ZIEL}/{name}.wav', np.concatenate(stuecke), R); json.dump({'marken': marken, 'info': info}, open(f'{ZIEL}/{name}.json', 'w'), ensure_ascii=False)
        print(name, z['who'], round(t, 1), [i[:2] for i in info], flush=True)
