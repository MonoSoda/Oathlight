"""Schritte und Waffen je Truppentyp, Bogen und Pfeile. Alles selbst berechnet. geraeusche.py <Zielordner>"""
import sys
import numpy as np
from klang import wav
from scipy.signal import butter, sosfilt
SR = 32000


def zeit(d): return np.arange(int(d * SR)) / SR
def rausch(rng, n, lo, hi):
    x = sosfilt(butter(2, [lo, min(hi, SR * .47)], "band", fs=SR, output="sos"), rng.standard_normal(n + 400))[400:]
    return x / (x.std() + 1e-9)
def dazu(y, t, x, g=1.0):
    i = int(t * SR); m = min(x.size, y.size - i)
    if m > 0: y[i:i + m] += x[:m] * g
def dumpf(f, tief, ab): z = zeit(ab * 6); return np.sin(2 * np.pi * np.cumsum(f + tief * np.exp(-z / .012)) / SR) * np.exp(-z / ab)
def knack(rng, lo, hi, ab): z = zeit(ab * 6); return rausch(rng, z.size, lo, hi) * np.exp(-z / ab) * np.minimum(1, z / .0015)
def klirr(rng, f, ab, n=5):
    z = zeit(ab * 6); return sum(np.sin(2 * np.pi * f * k * (1 + rng.uniform(-.02, .02)) * z + rng.uniform(0, 6)) * np.exp(-z * (1 + i * .5) / ab) / (1 + i * .6) for i, k in enumerate((1, 1.47, 2.09, 2.56, 3.41)[:n])) * np.minimum(1, z / .001)
def fertig(y, spitze):
    y = sosfilt(butter(2, 45, "high", fs=SR, output="sos"), y); y[-400:] *= np.linspace(1, 0, 400); return np.tanh(y / np.abs(y).max() * 1.15) / np.tanh(1.15) * spitze


def tritte(rng, wie):
    """Viele Fuesse, aber kein Gleichschritt: ein Hauptschlag, drumherum versetzte leisere"""
    fuesse, breit, d = {"schwer": (4, .10, .5), "ruestung": (7, .09, .42), "leicht": (6, .13, .36), "pfote": (7, .17, .36)}[wie]
    y = np.zeros(int(d * SR))
    for i in range(fuesse):
        t = .01 + (0 if i == 0 else rng.uniform(0, breit)); g = 1.0 if i == 0 else rng.uniform(.25, .55)
        if wie == "schwer":
            dazu(y, t, dumpf(58 * rng.uniform(.9, 1.1), 60, .045), g); dazu(y, t, knack(rng, 250, 1100, .035), g * .20)
            if i < 2: dazu(y, t + .03, klirr(rng, rng.uniform(900, 1200), .03, 3), .07)
        elif wie == "ruestung":
            dazu(y, t, dumpf(88 * rng.uniform(.9, 1.1), 50, .025), g * .8); dazu(y, t, knack(rng, 500, 2200, .022), g * .12)
            if i % 2: dazu(y, t + .02, klirr(rng, rng.uniform(1700, 2600), .025, 3), .05)
        elif wie == "leicht":
            dazu(y, t, knack(rng, 700, 3200, .030), g * .16); dazu(y, t, dumpf(120, 30, .014), g * .35) # Gras und weiche Stiefel
        else:
            dazu(y, t, dumpf(105 * rng.uniform(.9, 1.2), 40, .012), g * .8); dazu(y, t + .008, knack(rng, 1800, 5200, .010), g * .06) # Ballen, dann Krallen
    return fertig(y, {"schwer": .46, "ruestung": .34, "leicht": .33, "pfote": .32}[wie])


def hieb(rng, wie):
    y = np.zeros(int(.42 * SR))
    if wie == "axt": # Wucht auf Holz und Eisen
        dazu(y, .01, dumpf(92 * rng.uniform(.9, 1.1), 130, .05), 1.0); dazu(y, .01, knack(rng, 350, 1800, .030), .30); dazu(y, .014, klirr(rng, rng.uniform(520, 680), .06), .16)
    elif wie == "speer": # Schaft schlaegt an, Spitze gleitet ab
        dazu(y, .01, dumpf(310 * rng.uniform(.9, 1.15), 90, .022), .8); dazu(y, .01, knack(rng, 900, 3000, .014), .25)
        z = zeit(.14); dazu(y, .03, rausch(rng, z.size, 2600, 5200) * np.sin(np.pi * z / .14) ** 2, .05); dazu(y, .035, klirr(rng, rng.uniform(1900, 2400), .045), .12)
    else: # Kralle: zwei schnelle Risse
        for k in range(2):
            z = zeit(.085); dazu(y, .01 + k * .075, rausch(rng, z.size, 900 + 300 * k, 3400) * (z / .085) ** .5 * np.exp(-z / .035), .30)
        dazu(y, .085, dumpf(130, 60, .025), .6)
    return fertig(y, .55)


def salve(rng):
    """Ein Trupp schiesst: Sehnen schnalzen dunkel und kurz versetzt, danach nur ein leiser Luftzug"""
    y = np.zeros(int(.52 * SR))
    for i in range(5):
        t = .008 + (0 if i == 0 else rng.uniform(.01, .10)); g = 1.0 if i == 0 else rng.uniform(.3, .6)
        z = zeit(.10); f = rng.uniform(150, 205)
        dazu(y, t, (np.sin(2 * np.pi * f * z) + .5 * np.sin(2 * np.pi * f * 2.02 * z)) * np.exp(-z / .020), g * .55)
        dazu(y, t, knack(rng, 600, 2200, .009), g * .30)
        z = zeit(.26); luft = rausch(rng, z.size, 800, 2600) * np.sin(np.pi * np.minimum(1, z / .26)) ** 1.5 * np.exp(-z / .11)
        dazu(y, t + .03, luft, g * .13)
    return fertig(y, .42)


def bolzen(rng):
    y = np.zeros(int(.4 * SR)); dazu(y, .008, dumpf(135, 160, .024), .9); dazu(y, .008, knack(rng, 700, 2400, .012), .35); dazu(y, .05, klirr(rng, 780, .02, 2), .08)
    z = zeit(.2); dazu(y, .02, rausch(rng, z.size, 600, 1600) * np.exp(-z / .06), .05)
    return fertig(y, .45)


if __name__ == "__main__":
    ziel = sys.argv[1]
    for wie, name in (("ruestung", "marsch"), ("schwer", "marsch_schwer"), ("leicht", "marsch_leicht"), ("pfote", "marsch_pfote")):
        for k in range(4): wav(f"{ziel}/{name}_{k + 1}.wav", tritte(np.random.default_rng(100 + k), wie), SR)
    for wie in ("axt", "speer", "kralle"):
        for k in range(3): wav(f"{ziel}/{wie}_{k + 1}.wav", hieb(np.random.default_rng(200 + k), wie), SR)
    for k in range(4): wav(f"{ziel}/pfeil_{k + 1}.wav", salve(np.random.default_rng(300 + k)), SR)
    wav(f"{ziel}/armbrust.wav", bolzen(np.random.default_rng(9)), SR)
