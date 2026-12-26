"""Alle Stuecke noch einmal wie auf einem alten Spielgeraet: dieselben Noten wie das Orchester, aber nur drei
Rechteckstimmen, eine Dreieckstimme fuer den Bass und Rauschen als Schlagwerk. Laenge und Tempo sind gleich.
Aufruf: acht.py <Ordner mit den .npy des Orchesters> <Zielordner> <Kuerzel=Zieldatei> ..."""
import subprocess, sys
import numpy as np
from scipy.signal import butter, decimate, sosfilt
import stuecke as st
from orchester import SR

FELD = 60 # so oft je Sekunde aendert sich etwas, wie beim Bildtakt der alten Geraete
FEIN = 4 # Ueberabtastung gegen Kratzen
# Wer die Melodie fuehrt, wer begleitet, wer den Bass haelt. Kleinere Zahl geht vor
SINGT = {"trompeten": 0, "hoerner": 1, "geige": 1, "oboe": 1, "floete": 1, "cello": 2, "klavier": 2, "geigen": 2, "posaunen": 5}
SPIELT = {"klavier": 0, "harfe": 0, "geigen2": 1, "bratschen": 1, "hoerner": 2, "cello": 2, "geigen": 2, "zupfen": 2, "trompeten": 3, "celli": 4}
KLINGT = {"streicher": 0, "chor": 0, "blech": 0, "zittern": 1, "langsam": 1, "geigen": 2, "bratschen": 2, "zupfen": 2, "harfe": 3}
TRAEGT = {"baesse": 0, "tuba": 0, "celli": 1, "posaunen": 2, "cello": 3}


def felder(s, rang, n, tief=False):
    """Je Feld: Tonhoehe, Lautstaerke, Alter der Note. Eine Stimme spielt immer nur einen Ton"""
    liste = sorted((e for w in rang if w in s.noten for e in ((t, d, m, v, rang[w]) for t, d, m, v in s.noten[w])), key=lambda e: e[0])
    hoehe = np.zeros(n); kraft = np.zeros(n); alter = np.zeros(n); wert = np.full(n, 1e9)
    for t, d, m, v, r in liste:
        a = int(round(t * FELD)); b = min(n, max(a + 2, int((t + d) * FELD)))
        if a >= n: continue
        # Vorrang: Rang, dann laut, dann hoch (Bass: tief)
        w = r * 100 - v * .5 + (m if tief else -m) * .4
        k = np.arange(a, b); frei = w <= wert[a:b]
        k = k[frei]; hoehe[k] = m; kraft[k] = v / 127; alter[k] = k - a; wert[k] = w
    return hoehe, kraft, alter


def akkorde(s, n):
    """Ganze Akkorde wechseln reihum so schnell, dass sie wie einer klingen"""
    toene = [[] for _ in range(n)]
    for w, r in KLINGT.items():
        for t, d, m, v in s.noten.get(w, []):
            a = int(round(t * FELD))
            for k in range(a, min(n, max(a + 2, int((t + d) * FELD)))): toene[k].append((r, m, v, k - a))
    hoehe = np.zeros(n); kraft = np.zeros(n); alter = np.zeros(n)
    for k, l in enumerate(toene):
        if l:
            r = min(x[0] for x in l); c = sorted({x[1]: x for x in l if x[0] == r}.values(), key=lambda x: x[1])[-4:]
            x = c[(k // 3) % len(c)]; hoehe[k] = x[1]; kraft[k] = x[2] / 127; alter[k] = x[3]
    return hoehe, kraft, alter


def huelle(kraft, alter, halb, rest):
    """Jeder Ton klingt ab, keiner bleibt liegen. 16 Lautstaerken wie frueher"""
    e = kraft * (rest + (1 - rest) * .5 ** (alter / FELD / halb)) * .5 ** (np.maximum(0, alter / FELD - .7) / .35)
    return np.round(np.minimum(1, e * 1.1) * 15) / 15


def stimme(hoehe, laut, alter, form, n, beben=0.0):
    f = 440 * 2 ** ((hoehe - 69) / 12) * (1 + beben * np.clip((alter / FELD - .22) / .2, 0, 1) * np.sin(2 * np.pi * 6 * alter / FELD))
    schritt = SR * FEIN // FELD
    ph = np.cumsum(np.repeat(np.where(hoehe > 0, f, 0), schritt)) / (SR * FEIN) % 1
    if form == "dreieck": x = np.round((4 * np.abs(ph - .5) - 1) * 7.5) / 7.5
    else: x = np.where(ph < form, 1.0, -1.0) + 1 - 2 * form
    e = np.repeat(laut, schritt); g = 48 * FEIN; e = np.convolve(e, np.ones(g) / g, "same")
    return decimate(x * e, FEIN, ftype="fir")[:n]


def schlaege(s, n, rng):
    y = np.zeros(n + SR * 2)
    def rausch(lang, stufe): return np.repeat(rng.choice([-1., 1.], lang // stufe + 1), stufe)[:lang]
    def legt(t, x, g): i = int(t * SR); m = min(x.size, y.size - i); y[i:i + m] += x[:m] * g if m > 0 else 0
    for w, noten in s.noten.items():
        if w not in ("gran", "taiko", "pauken", "schlag"): continue
        for t, d, m, v in noten:
            v = (v / 127) ** 1.4
            if w == "schlag": wie = "becken" if m in (49, 52, 55, 57, 59, 51) else "wirbel" if m in (37, 38, 39, 40) else "tief"
            else: wie = {"gran": "gross", "taiko": "tief", "pauken": "tief"}[w]
            if wie == "becken": k = int(SR * .7); x = rausch(k, 3) * np.exp(-np.arange(k) / SR / .16) * .34
            elif wie == "wirbel": k = int(SR * .13); x = rausch(k, 5) * np.exp(-np.arange(k) / SR / .035) * .42
            else:
                k = int(SR * .26); z = np.arange(k) / SR; f0, f1, ab = (46, 150, .085) if wie == "gross" else (74, 120, .06)
                x = np.round(np.sin(2 * np.pi * np.cumsum(f0 + f1 * np.exp(-z / .022)) / SR) * 7) / 7 * np.exp(-z / ab) * (.95 if wie == "gross" else .55)
                x[:int(SR * .02)] += rausch(int(SR * .02), 9) * .25
            legt(t, x, v)
    for t, x, g in s.extra: # Amboss: kurzer heller Klang
        k = int(SR * .2); z = np.arange(k) / SR; legt(t * s.spb, np.sign(np.sin(2 * np.pi * 1245 * z)) * np.exp(-z / .04), g * .3)
    return y[:n]


def klingen(s, n):
    """n: Laenge in Abtastwerten"""
    m = n // (SR // FELD) + 1; rng = np.random.default_rng(8)
    h1, k1, a1 = felder(s, SINGT, m); h2, k2, a2 = felder(s, SPIELT, m); h3, k3, a3 = akkorde(s, m); hb, kb, ab = felder(s, TRAEGT, m, True)
    gleich = (h1 == h2) & (k1 > 0); h2 = np.where(gleich, h2 - 12, h2) # beide Stimmen auf demselben Ton: eine Oktave tiefer
    for h, tief, hoch in ((h1, 57, 93), (h2, 48, 88), (h3, 55, 84), (hb, 31, 57)):
        for _ in range(4): h[(h > 0) & (h < tief)] += 12; h[h > hoch] -= 12
    links = stimme(h2, huelle(k2, a2, .16, .28), a2, .125, n) * .26
    rechts = stimme(h3, huelle(k3, a3, .2, .25), a3, .5, n) * .15
    mitte = stimme(h1, huelle(k1, a1, .3, .5), a1, .25, n, .006) * .36 + stimme(hb, (kb > 0) * .5 ** (np.maximum(0, ab / FELD - .5) / .2), ab, "dreieck", n) * .42 + schlaege(s, n, rng) * .62
    # Echo der Melodie, wie es die alten Komponisten mit leisen Wiederholungen machten
    e = int(s.spb * .75 * SR); echo = np.zeros(n); echo[e:] = (stimme(h1, huelle(k1, a1, .3, .5), a1, .125, n) * .10)[:-e]
    y = np.stack([mitte + links * 1.25 + rechts * .75 + echo * .6, mitte + links * .75 + rechts * 1.25 + echo * 1.4])
    return sosfilt(butter(1, 9000, "low", fs=SR, output="sos"), sosfilt(butter(2, 35, "high", fs=SR, output="sos"), y))


def pegel(y, laut):
    for _ in range(3):
        y = y * 10 ** ((laut - 20 * np.log10(np.sqrt((y ** 2).mean()))) / 20); y = np.tanh(y * 1.1) / 1.1
    return y


if __name__ == "__main__":
    ein, aus = sys.argv[1:3]
    for paar in sys.argv[3:]:
        kurz, ziel = paar.split("=")
        lang = lambda k: np.load(f"{ein}/{k}.npy", mmap_mode="r").shape[1]
        laut = -17.5 if kurz[:2] in ("sa", "vh") or kurz == "burgk" else -19 if kurz in ("titel", "prolog", "sieg", "ende") else -22.5
        if kurz == "titel":
            a, b = (pegel(klingen(f()[0], lang(k)), laut) for f, k in ((st.ta, "ta"), (st.tb, "tb")))
            an = int(3.4 * SR); bn = int(1.6 * SR); y = np.zeros((2, a.shape[1] + b.shape[1] - an)); y[:, :a.shape[1]] += a; y[:, a.shape[1] - an:] += b
            n = y.shape[1] - bn; y[:, :bn] += y[:, n:]; y = y[:, :n]
        else:
            s, name, *ende = st.sa(int(kurz[2])) if kurz[:2] == "sa" else st.STUECKE[kurz]()
            n = int((ende[0] * s.spb + 3) * SR) if kurz in ("fa", "fb", "fc") else lang(kurz)
            y = pegel(klingen(s, n), laut)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-ar", "32000", "-q:a", "1", f"{aus}/{ziel}.ogg"], input=y.T.astype("f4").tobytes(), check=True)
        k = SR * 8; print(kurz, round(y.shape[1] / SR, 1), "s", [int(20 * np.log10(np.sqrt((y[:, i:i + k] ** 2).mean()) + 1e-9)) for i in range(0, y.shape[1] - k // 2, k)], flush=True)
