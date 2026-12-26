"""Pinsel fuer die gemalten Prologbilder: Himmel, Wolken, Berge, Flammen, Stoff, Figuren nach Vorlage.
Alles arbeitet in echten Bildpunkten. Ein Bild ist ein Feld [Hoehe, Breite, 4] mit Werten 0 bis 1."""
import numpy as np
from PIL import Image, ImageDraw

W, H = 600, 220
B8 = np.array([[0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26], [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
               [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25], [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21]]) / 64.0


def hx(c): return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0
def leer(w=W, h=H): return np.zeros((h, w, 4))
def raster(h, w, x0=0, y0=0): return B8[(np.arange(h)[:, None] + y0) % 8, (np.arange(w)[None] + x0) % 8]


def stufen(t, farben, streu=1.0):
    """t (0 bis 1) in Farbstufen, dazwischen gepunktet wie bei alten Spielen"""
    c = np.array([hx(x) for x in farben]); n = len(c) - 1
    v = np.clip(t, 0, 0.99999) * n; i = v.astype(int); f = v - i
    f = 0.5 + (f - 0.5) / max(streu, 1e-3)
    return c[np.clip(i + (f > raster(*t.shape)), 0, n)]


class Rauschen:
    """Weiches Rauschen, das sich nach px und py Bildpunkten nahtlos wiederholt"""
    def __init__(self, saat): self.r = np.random.default_rng(saat); self.g = {}
    def eins(self, x, y, nx, ny):
        k = (nx, ny)
        if k not in self.g: self.g[k] = self.r.random((ny, nx))
        g = self.g[k]; xi = np.floor(x).astype(int); yi = np.floor(y).astype(int); u = x - xi; v = y - yi
        u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); a = lambda i, j: g[(yi + j) % ny, (xi + i) % nx]
        return (a(0, 0) * (1 - u) + a(1, 0) * u) * (1 - v) + (a(0, 1) * (1 - u) + a(1, 1) * u) * v
    def __call__(self, x, y, px, py, lagen=4):
        """x, y in Bildpunkten, px, py: Groesse der groebsten Zelle"""
        s = 0; a = 0.5; ges = 0; nx, ny = 64, 64
        for i in range(lagen):
            f = 2 ** i; s = s + a * self.eins(x / px * f, y / py * f, nx * f if nx * f < 1024 else 1024, ny); ges += a; a *= 0.5
        return s / ges


def netz(w=W, h=H): return np.meshgrid(np.arange(w) + 0.0, np.arange(h) + 0.0)


def ueber(unten, oben):
    a = oben[..., 3:]; o = unten.copy(); o[..., :3] = unten[..., :3] * (1 - a) + oben[..., :3] * a
    o[..., 3:] = a + unten[..., 3:] * (1 - a); return o


def himmel(farben, w=W, h=H, bis=None, kurve=1.0):
    x, y = netz(w, h); o = leer(w, h); o[..., :3] = stufen(np.clip(y / (bis or h), 0, 1) ** kurve, farben); o[..., 3] = 1; return o


def sterne(b, n, saat, tief=0.6):
    r = np.random.default_rng(saat); h, w = b.shape[:2]
    for i in range(n):
        x, y = r.integers(w), int(r.random() ** 1.4 * h * tief); c = [hx('ffffff'), hx('b9c4ff'), hx('ffe2c0'), hx('6f79b8')][r.integers(4)]
        b[y, x, :3] = c
        if i % 17 == 0:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)): b[min(max(y + dy, 0), h - 1), min(max(x + dx, 0), w - 1), :3] = b[y, x, :3] * .45 + b[min(max(y + dy, 0), h - 1), min(max(x + dx, 0), w - 1), :3] * .55
    return b


def schein(b, cx, cy, r, farbe, k=0.7, flach=1.0, stufig=6):
    """Lichthof in gepunkteten Stufen"""
    h, w = b.shape[:2]; x, y = netz(w, h); q = np.clip(1 - np.hypot(x - cx, (y - cy) / flach) / r, 0, 1) ** 1.6 * k
    q = np.floor(q * stufig + raster(h, w)) / stufig; q = np.clip(q, 0, 1)[..., None]
    b[..., :3] = b[..., :3] + (1 - b[..., :3]) * hx(farbe) * q; return b


def hof(w, h, farbe, k=0.8, flach=1.0, stufig=6, hoch=1.7):
    """Lichthof als eigene Ebene, halb durchsichtig in Stufen"""
    x, y = netz(w, h); q = np.clip(1 - np.hypot((x - w / 2 + .5) / (w / 2), (y - h / 2 + .5) / (h / 2)), 0, 1) ** hoch * k
    q = np.floor(q * stufig + raster(h, w)) / stufig; o = leer(w, h); o[..., :3] = hx(farbe); o[..., 3] = np.clip(q, 0, 1); return o


def wolken(saat, farben, w=W, h=H, px=150, py=30, dicht=0.5, licht=(0, -1), rand=0.09, boden=None, decke=None, schub=0.0, lagen=5):
    """Wolkenbaenke mit hellem Rand zur Lichtseite. farben: von Schatten bis Licht"""
    x, y = netz(w, h); n = Rauschen(saat); x = x + schub
    warp = n(x + 900, y + 300, 90, 40, 2) * 40
    f = lambda a, b: n(a + warp, b + warp * .3, px, py, lagen)
    d = f(x, y); s = f(x + licht[0] * 7, y + licht[1] * 7)
    grenze = 1 - dicht + (np.clip((y - (boden or h)) / 30, 0, 1) * 0.5) + (np.clip(((decke or 0) - y) / 30, 0, 1) * 0.5)
    a = d > grenze + (raster(h, w) - .5) * 0.035
    hell = np.clip(0.42 + (d - s) * 5.5 - (d - grenze) * 1.2 + (1 - np.clip((d - grenze) / rand, 0, 1)) * 0.35, 0, 1)
    o = leer(w, h); o[..., :3] = stufen(hell, farben, .55); o[..., 3] = a; return o


def kamm(w, grund, hoch, saat, spitz=1.0, breit=90, fein=5):
    n = Rauschen(saat); x = np.arange(w) + 0.0; z = np.zeros(w); a = 1.0; ges = 0
    for i in range(fein):
        q = n.eins(x / breit * 2 ** i, np.zeros(w) + 3.3 * i, 256, 16); q = q * (1 - spitz) + (1 - np.abs(2 * q - 1)) * spitz
        z += q * a; ges += a; a *= .48
    return grund - hoch * z / ges


def berge(linie, farben, saat, licht=1, h=H, schnee=None, schneefarben=None, dunst=None, dunsttief=70, grob=16, rand=None):
    """Bergkette unter der Linie. Grate laufen schraeg nach unten, eine Seite liegt im Licht"""
    w = len(linie); x, y = netz(w, h); t = y - linie[None]; n = Rauschen(saat)
    st = n(x * 1.0, t * .25, grob, 30, 3) * 26
    lauf = x + licht * -0.55 * t + st
    g = n.eins(lauf / grob, t / 190 + 2, 256, 16); g2 = n.eins(lauf / grob * 2.3 + 9, t / 70, 256, 16)
    dx = np.gradient(np.convolve(np.pad(linie, 4, mode='edge'), np.ones(9) / 9, 'valid'))
    flanke = np.clip(dx * licht * .55, -.5, .5)[None] * np.exp(-np.clip(t, 0, None) / 40)
    hell = np.clip(.45 + (g - .5) * 1.0 + (g2 - .5) * .45 + flanke - np.clip(t, 0, 90) / 300, 0, 1)
    c = stufen(hell, farben, .35)
    if schnee is not None:
        tief = schnee * (0.55 + 0.9 * n.eins(lauf / grob * 1.6 + 40, t / 30, 256, 16))
        m = (t < tief) & (g2 + g > .55); c = np.where(m[..., None], stufen(np.clip(hell * 1.15, 0, 1), schneefarben, .35), c)
    if dunst is not None:
        q = np.clip(t / dunsttief, 0, 1); q = np.floor(q * 6 + raster(h, w)) / 6; c = c * (1 - q[..., None] * .85) + hx(dunst) * q[..., None] * .85
    if rand is not None: c = np.where(((t >= 0) & (t < 1))[..., None], hx(rand), c)
    o = leer(w, h); o[..., :3] = c; o[..., 3] = t >= 0; return o


def tannen(b, linie, n, saat, farben, gross=(8, 16), licht=1, von=0, bis=None):
    """Nadelbaeume auf einer Linie, Reihe fuer Reihe gemalt"""
    r = np.random.default_rng(saat); h, w = b.shape[:2]; xs = np.sort(r.random(n)) * ((bis or w) - von) + von
    for cx in xs[r.permutation(n)]:
        cx = int(cx); fuss = int(linie[min(max(cx, 0), w - 1)] + r.integers(0, 4)); g = r.uniform(*gross); dunkel = r.random() < .5
        for i in range(int(g)):
            q = i / g; zack = ((i % 4) / 3.0) * .28; br = int(max(0, (q * .85 + zack * q) * g * .36)); yy = int(fuss - g + i)
            if not 0 <= yy < h: continue
            for dx in range(-br, br + 1):
                if 0 <= cx + dx < w:
                    k = 0 if dx * licht < -br * .2 or dunkel and dx * licht < br * .4 else (2 if i % 4 == 0 and dx * licht > br * .4 else 1)
                    b[yy, cx + dx, :3] = hx(farben[k]); b[yy, cx + dx, 3] = 1
        for i in range(2):
            if 0 <= fuss + i < h and 0 <= cx < w: b[fuss + i, cx, :3] = hx(farben[0]); b[fuss + i, cx, 3] = 1
    return b


FLAMME = ('7a1f2c', 'c8372a', 'f0702a', 'ffae38', 'ffe07a', 'fffbe0')
KALT = ('2a1050', '5a1f98', '9a3fe0', 'd070ff', 'f0b8ff', 'ffffff')


def flamme(w, h, k, n, saat=1, farben=FLAMME, zug=0.0, wild=1.0):
    """Lodernde Flamme, Bild k von n, laeuft nahtlos. Steht unten in der Mitte"""
    x, y = netz(w, h); r = Rauschen(saat); q = (h - 1 - y) / (h - 1); zelle = max(w / 4.2, 2.2); lang = zelle * 1.5
    lauf = lang * 4 * k / n
    # 4 Zellen je Schleife: das Rauschen wiederholt sich dort
    g = r.r.random((4, 64)) if not hasattr(r, 'q') else r.q; r.q = g
    def f(a, b):
        xi = np.floor(a).astype(int); yi = np.floor(b).astype(int); u = a - xi; v = b - yi; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        z = lambda i, j: g[(yi + j) % 4, (xi + i) % 64]
        return (z(0, 0) * (1 - u) + z(1, 0) * u) * (1 - v) + (z(0, 1) * (1 - u) + z(1, 1) * u) * v
    a = f(x / zelle + 7, (y + lauf) / lang); b = f(x / zelle * 2 + 21, (y + lauf) / lang * 2)
    mitte = (w - 1) / 2 + zug * w * q ** 1.6 + (a - .5) * w * .38 * q * wild
    br = w * .5 * (np.clip(q / .16, 0, 1) ** .6) * (1 - q) ** .72 * 1.12
    v = 1 - np.abs(x - mitte) / np.maximum(br, .01) + (a * .7 + b * .5 - .62) * (.35 + q * 1.1) * wild - q * .16
    v = np.where(br > .4, v, -1); o = leer(w, h); i = np.clip((v * 1.25) * len(farben), 0, len(farben) - 1).astype(int)
    o[..., :3] = np.array([hx(c) for c in farben])[i]; o[..., 3] = v > .02; return o


def klingenfeuer(w, h, a, b, k, n, saat=3, dick=9, farben=FLAMME, wind=(.55, -1.0)):
    """Feuer rund um eine Klinge von a nach b, weht mit dem Wind"""
    x, y = netz(w, h); a = np.array(a, float); b = np.array(b, float); d = b - a; L = np.hypot(*d); d /= L
    s = np.clip((x - a[0]) * d[0] + (y - a[1]) * d[1], 0, L); ab = np.stack([x - a[0] - s * d[0], y - a[1] - s * d[1]]); dist = np.hypot(*ab)
    wn = np.array(wind) / np.hypot(*wind); hin = ab[0] * wn[0] + ab[1] * wn[1]
    g = np.random.default_rng(saat).random((8, 8)); lauf = 8 * k / n
    def f(p, q):
        xi = np.floor(p).astype(int); yi = np.floor(q).astype(int); u = p - xi; v = q - yi; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v)
        z = lambda i, j: g[(yi + j) % 8, (xi + i) % 8]
        return (z(0, 0) * (1 - u) + z(1, 0) * u) * (1 - v) + (z(0, 1) * (1 - u) + z(1, 1) * u) * v
    laengs = x * wn[0] + y * wn[1]; quer = x * -wn[1] + y * wn[0]
    r1 = f(quer / (dick * .75), laengs / (dick * 1.5) - lauf / 2 * 2); r2 = f(quer / (dick * .4), laengs / (dick * .8) - lauf)
    zunge = dick * (.5 + 2.9 * np.clip(r1 * .75 + r2 * .5 - .28, 0, 1.2)) * (.55 + .6 * np.sin(np.pi * np.clip(s / L * .8 + .2, 0, 1)))
    reich = np.where(hin > 0, zunge, dick * .5); v = 1 - dist / np.maximum(reich, .1)
    i = np.clip(v * 1.15 * len(farben), 0, len(farben) - 1).astype(int); o = leer(w, h)
    o[..., :3] = np.array([hx(c) for c in farben])[i]; o[..., 3] = v > 0; return o


def tuch(w, h, linie, zug, laenge, farben, k, n, falten=5, wucht=9, saum=None, saat=1, ss=4, weiter=1.5, sack=.25):
    """Wehender Stoff: haengt an der Linie (zwei Punkte), weht in Richtung zug. farben von dunkel nach hell"""
    rng = np.random.default_rng(saat); im = Image.new('RGBA', (w * ss, h * ss)); d = ImageDraw.Draw(im); a, b = np.array(linie, float); z = np.array(zug, float); z /= np.hypot(*z)
    nq = np.array([-z[1], z[0]]); U, V = 46, 40; ph = rng.random(4) * 6.28; T = 2 * np.pi * k / n; P = np.zeros((U + 1, V + 1, 2)); S = np.zeros((U + 1, V + 1))
    mitte = (a + b) / 2
    for i in range(U + 1):
        u = i / U
        for j in range(V + 1):
            v = j / V; q = a + (b - a) * v; q = mitte + (q - mitte) * (1 + weiter * u ** .8)
            welle = np.sin(5.2 * u * (1 + .15 * v) - T + ph[0] + v * 1.2) * wucht * u ** .8 + np.sin(9.5 * u - 2 * T + ph[1] + v * 3) * wucht * .32 * u
            falte = np.sin(v * np.pi * falten + ph[2] + 1.4 * np.sin(3.2 * u - T + ph[3]))
            P[i, j] = q + z * laenge * u * (.90 + .16 * v + .05 * np.sin(v * np.pi * falten * 2 + T) + .05 * np.sin(v * 5 + T)) + nq * (welle + falte * 2.2 * u) + np.array([0, sack * laenge * u * u])
            S[i, j] = .47 + .30 * falte + .13 * np.sin(v * np.pi * falten * 2.3 + 2.2 * np.sin(4 * u - T)) + .26 * np.cos(5.2 * u * (1 + .15 * v) - T + ph[0] + v * 1.2) - .12 * (1 - u)
    c = np.array([hx(x) for x in farben])
    for i in range(U):
        for j in range(V):
            t = np.clip((S[i, j] + S[i + 1, j + 1]) / 2, 0, .999); f = c[int(t * len(c))]; u = (i + .5) / U
            if saum and u > .93: f = hx(saum[int(t * len(saum))])
            elif saum and .875 < u < .90: f = hx(saum[int(t * len(saum))])
            p = [tuple(P[i + g, j + e] * ss) for g, e in ((0, 0), (1, 0), (1, 1), (0, 1))]
            d.polygon(p, fill=tuple(int(v * 255) for v in f) + (255,), outline=tuple(int(v * 255) for v in f) + (255,))
    return klein(im, w, h, 0)


def klein(im, w, h, farben=0, streu=.5, kontrast=1.0, satt=1.0, heller=1.0):
    """Verkleinert auf echte Bildpunkte: harte Kanten, wenige Farben"""
    a = np.asarray(im.convert('RGBA'), float) / 255; p = a.copy(); p[..., :3] *= p[..., 3:]
    q = np.stack([np.asarray(Image.fromarray(p[..., i].astype(np.float32), 'F').resize((w, h), Image.BOX)) for i in range(4)], -1).astype(float)
    al = q[..., 3] > .45; c = q[..., :3] / np.maximum(q[..., 3:], 1e-4)
    g = c @ [.3, .59, .11]; c = g[..., None] + (c - g[..., None]) * satt; c = np.clip((c * heller - .5) * kontrast + .5, 0, 1)
    if farben:
        c = np.clip(c + (raster(h, w)[..., None] - .5) * .05 * streu, 0, 1); m = Image.fromarray((c * 255).astype(np.uint8)); nur = Image.fromarray((c[al] * 255).astype(np.uint8)[None])
        pal = nur.quantize(farben, method=Image.MEDIANCUT, kmeans=3); c = np.asarray(m.quantize(palette=pal, dither=Image.Dither.NONE).convert('RGB'), float) / 255
    o = np.dstack([c, al.astype(float)]); return o


def figur(pfad, hoch, farben=28, rand='140f22', **k):
    """Vorlage aus vorlagen.gd als Bildpunktfigur, mit dunkler Kante. Gibt Bild und Massstab zurueck"""
    im = Image.open(pfad).convert('RGBA'); f = hoch / im.height; o = klein(im, max(1, round(im.width * f)), hoch, farben, **k)
    if rand: o = kante(o, rand)
    return o


def kante(o, farbe, staerke=1.0):
    a = o[..., 3] > .5; p = np.pad(a, 1); n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]; e = n & ~a
    o = o.copy(); o[e, :3] = hx(farbe); o[e, 3] = staerke; return o


def setze(b, s, x, y):
    """s auf b legen, linke obere Ecke x, y"""
    x, y = int(round(x)), int(round(y)); h, w = b.shape[:2]; sh, sw = s.shape[:2]; x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + sw, w), min(y + sh, h)
    if x1 > x0 and y1 > y0: b[y0:y1, x0:x1] = ueber(b[y0:y1, x0:x1], s[y0 - y:y1 - y, x0 - x:x1 - x])
    return b


def toenen(b, farbe, k): b = b.copy(); b[..., :3] = b[..., :3] * (1 - k) + hx(farbe) * k; return b
def bild(b): return Image.fromarray((np.clip(b, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
