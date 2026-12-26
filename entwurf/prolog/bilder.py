"""Malt die Einstellungen des Prologs. Jede Funktion gibt Ebenen von hinten nach vorn zurueck.
Aufruf: bilder.py <Vorlagenordner> [Einstellung ...]  -> oathlight/art/prolog/*.png und film.json
Danach zeigt schau.py jeden Augenblick, ohne das Spiel zu starten."""
import sys, os, json, math
from concurrent.futures import ProcessPoolExecutor
from pinsel import *
VOR = sys.argv[1] if len(sys.argv) > 1 and __name__ == '__main__' else os.environ.get('VOR', '')
ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../oathlight/art/prolog')


def ebene(bilder, x=0, y=0, tief=1.0, fps=8, hin=False, klar=None, hoch=None, quer=None, einmal=False):
    """tief: 0 steht still wie der Himmel, 1 geht mit der Kamera, mehr ist naeher. klar, hoch, quer: [[Sekunde, Wert], ...]"""
    b = bilder if isinstance(bilder, list) else [bilder]; al = np.max([f[..., 3] for f in b], 0) > 0; ys = np.where(al.any(1))[0]; xs = np.where(al.any(0))[0]
    if len(ys) == 0: return None
    y0, y1, x0, x1 = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1
    e = dict(bilder=[f[y0:y1, x0:x1] for f in b], x=int(x + x0), y=int(y + y0), tief=tief, fps=fps)
    if hin: e['hin'] = True
    if einmal: e['einmal'] = True
    for n, v in (('klar', klar), ('hoch', hoch), ('quer', quer)):
        if v: e[n] = v
    return e


def strahlen(cx, cy, farbe, k, n, w=W, h=H, zahl=22, weit=330, stark=.42, saat=2):
    x, y = netz(w, h); a = np.arctan2(y - cy, x - cx) / (2 * np.pi) * zahl; r = np.hypot(x - cx, y - cy); g = np.random.default_rng(saat).random(zahl)
    a = a + k / n * 0; i = np.floor(a).astype(int); f = a - i; br = .25 + .5 * (.5 + .5 * np.sin(2 * np.pi * (k / n + g[i % zahl])))
    q = np.clip((br - np.abs(f - .5) * 2) * 3, 0, 1) * np.clip(1 - r / weit, 0, 1) ** 1.1 * stark; q = np.floor(q * 5 + raster(h, w)) / 5
    o = leer(w, h); o[..., :3] = hx(farbe); o[..., 3] = np.clip(q, 0, 1); return o


def turm_bild(hoch, an=True, tint=None, k=0, farben=18):
    s = figur(f'{VOR}/{"turm_an" if an else "turm_aus"}_0.png', hoch, farben)
    return toenen(s, *tint) if tint else s


def funken(w, h, n, k, bilder, saat, farben=('ffd070', 'ff9030', 'fff0b0'), wind=20):
    """Funken steigen und verglimmen, die Schleife schliesst sich"""
    r = np.random.default_rng(saat); o = leer(w, h)
    for i in range(n):
        ph = (r.random() + k / bilder) % 1; x = r.random() * w + math.sin(ph * 9 + i) * 4 + ph * wind; y = h - ph * h * (.7 + .5 * r.random()); c = farben[r.integers(len(farben))]; g = r.random()
        if 0 <= x < w and 0 <= y < h and ph < .55 + g * .4:
            o[int(y), int(x), :3] = hx(c); o[int(y), int(x), 3] = 1
            if g > .8 and x + 1 < w: o[int(y), int(x) + 1] = o[int(y), int(x)]
    return o


def lichtrand(s, farbe, k=.7, von=(0, -1)):
    """Helle Kante dort, wo das Licht herkommt"""
    a = s[..., 3] > .5; n = np.roll(a, (-von[1], -von[0]), (0, 1)); e = a & ~n; s = s.copy(); s[e, :3] = s[e, :3] * (1 - k) + hx(farbe) * k; return s


def fahne(hoch, k, n, tuchfarben, stange='3a2438', rand='160c24', ph=0.0, breit=1.0):
    """Banner an langer Stange, weht nach rechts"""
    w, h = int(hoch * .7 * breit) + 6, hoch; o = leer(w, h); o[:, 2:4, :3] = hx(stange); o[:, 2:4, 3] = 1; o[:3, 2:4, :3] = hx('ffe07a'); L = w - 7; fh = hoch * .30; c = [hx(x) for x in tuchfarben]
    for i in range(L):
        u = i / L; dy = math.sin(u * 6 - 2 * math.pi * k / n + ph) * 2.6 * u ** .6 * hoch / 60 + u * hoch * .03; li = .5 + .5 * math.cos(u * 6 - 2 * math.pi * k / n + ph); sp = fh * (1 if u < .72 else 1)
        for j in range(int(sp)):
            v = j / fh
            if u > .74 and abs(v - .5) < (u - .74) * 1.6: continue
            y = int(3 + j + dy); f = c[min(int(li * 3), 2)]
            if v < .1 or v > .88: f = hx('f0b03c') if li > .4 else hx('b87828')
            elif abs(u - .36) * L < fh * .22 * (1 - abs(v - .5) * 2.4): f = hx('ffd860')
            if 0 <= y < h: o[y, 4 + i, :3] = f; o[y, 4 + i, 3] = 1
    return kante(o, rand)


# ------------------------------------------------------------------ Szene 8: Tarin

def tarin_nah():
    """Dunkel, nur seine Augen. Dann faengt die Klinge Feuer und das Licht wandert ueber sein Gesicht."""
    N = 10; g = himmel(['070818', '0d1030', '1c1a4a', '3a2560', '64305f'], bis=H, kurve=1.2); g = sterne(g, 90, 5, .8)
    g = ueber(g, wolken(7, ['0f1030', '1a1a48', '2a2560', '4a3478'], px=170, py=34, dicht=.45, licht=(.6, -.5), decke=0))
    warm = himmel(['1a0f30', '45204c', '8c3a50', 'd8683c', 'ffac54'], bis=H, kurve=1.1)
    warm = ueber(warm, wolken(7, ['3a1c44', '6e2c50', 'b84c48', 'ff9450'], px=170, py=34, dicht=.45, licht=(-.6, .5), decke=0))
    d = figur(f'{VOR}/nah_dunkel_0.png', H, 30, '05060f', satt=1.05); h = figur(f'{VOR}/nah_hell_0.png', H, 40, '2a0f1c', satt=1.12, kontrast=1.08)
    a, b = (.262 * W, H + 14), (.158 * W, -40)
    f = [klingenfeuer(W, H, a, b, k, N, 5, 25, wind=(-.12, -1)) for k in range(N)]; gl = [hof(330, 330, 'ff9a3c', .62 + .05 * math.sin(2 * math.pi * k / N * 2)) for k in range(N)]
    an = [[0, 0], [1.9, 0], [2.15, 1], [2.3, .55], [2.55, 1]]
    fk = [funken(W, H, 60, k, 24, 3) for k in range(24)]
    return [ebene(g, tief=.0), ebene(warm, tief=.0, klar=[[0, 0], [2.0, 0], [2.7, 1]]), ebene(gl, .2 * W - 165, -70, .8, klar=an), ebene(d, tief=1), ebene(h, tief=1, klar=an),
            ebene(f, tief=1, fps=14, klar=[[0, 0], [1.85, 0], [2.0, 1]]), ebene(fk, tief=1.5, fps=12, klar=[[0, 0], [2.0, 0], [2.3, 1]])]


def sonnenhimmel(sx, sy, saat=11):
    g = himmel(['181a4e', '33307c', '6a4490', 'b45a86', 'f0845c', 'ffb95a', 'ffe08c'], bis=H * .86, kurve=1.0); g = sterne(g, 60, 3, .3)
    g = schein(g, sx, sy, 210, 'ffd070', .75, .8, 7); x, y = netz(); r = np.hypot(x - sx, y - sy); g[r < 25, :3] = hx('fff6d0'); g[r < 21, :3] = hx('fffdf0')
    return g


def gesicht(s):
    """Augen, Brauen, Nase und Mund von Hand nachgezogen"""
    def p(punkte, c):
        for y, x0, x1 in punkte: s[y, x0:x1 + 1, :3] = hx(c)
    p([(122, 155, 161), (123, 155, 161), (124, 155, 161), (125, 154, 161), (126, 154, 161), (127, 154, 161), (128, 154, 161), (129, 155, 161), (122, 168, 176), (123, 168, 176), (124, 168, 176), (125, 168, 176), (126, 168, 176), (127, 168, 176), (128, 168, 176)], 'f0784a')
    p([(120, 152, 155), (121, 153, 158), (122, 156, 161), (123, 159, 161), (120, 174, 177), (121, 171, 176), (122, 168, 173), (123, 168, 170)], '1a0a12') # Brauen, zur Nase hin tief
    p([(125, 155, 161), (126, 154, 154), (126, 161, 161), (125, 168, 175), (126, 168, 168), (126, 175, 175)], '1a0a16')
    p([(126, 155, 160), (127, 155, 160), (126, 169, 174), (127, 169, 174)], 'fff0e6'); p([(126, 157, 159), (127, 157, 159), (126, 171, 173), (127, 171, 173)], '4a78f0'); p([(126, 158, 158), (127, 158, 158), (126, 172, 172), (127, 172, 172)], '10102c')
    p([(126, 157, 157), (126, 171, 171)], 'c8dcff'); p([(128, 156, 160), (128, 170, 174)], 'b04a3c')
    p([(130, 166, 166), (131, 166, 166), (132, 166, 167), (133, 166, 167), (134, 166, 168), (135, 166, 168)], 'cc5038'); p([(136, 162, 167)], 'a03c30'); p([(134, 163, 164), (133, 164, 164), (132, 164, 164)], 'ffa870')
    p([(141, 160, 169)], '7a2a28'); p([(140, 159, 159), (140, 170, 170)], '7a2a28'); p([(142, 162, 167)], 'e06a50'); p([(144, 163, 166)], 'b84a38'); return s


def tarin_held():
    """Das Heldenbild: Die Kamera faehrt an ihm hinauf bis zur Spitze des brennenden Schwerts, hinter ihm geht die Sonne auf"""
    N = 12; sx, sy = 366, 104; g = sonnenhimmel(sx, sy); T = 320; dy = -90 # die Figur ragt oben aus dem Bild
    w1 = wolken(21, ['5a3a80', '8c4a86', 'd86a70', 'ff9e60', 'ffd890'], px=190, py=26, dicht=.47, licht=(.3, .8), boden=120, w=W + 60)
    w2 = wolken(33, ['3c2c70', '6a3c80', 'b45478', 'ff8a5c', 'ffc878'], px=240, py=34, dicht=.36, licht=(.3, .8), boden=70, w=W + 90)
    st = [strahlen(sx, sy, 'ffe6a0', k, 8, zahl=26) for k in range(8)]
    m1 = berge(kamm(W + 40, 176, 58, 4, .8, 120), ['5c3f86', '7a4c90', 'a4628e', 'e08c78'], 5, 1, schnee=9, schneefarben=['a87aa8', 'e8a898', 'ffdcb0'], dunst='e08870', dunsttief=60)
    m2 = berge(kamm(W + 60, 190, 40, 9, .6, 90), ['33296a', '463478', '6a4484', '9c5c80'], 6, 1, dunst='7a4a80', dunsttief=40)
    hh = 290; s = figur(f'{VOR}/held_0.png', hh, 52, '1c1030', satt=1.12, kontrast=1.08); s = gesicht(lichtrand(s, 'ffd890', .55, (1, 0))); px, py = 132, 25
    rot = ['420c26', '641630', '962236', 'c8323a', 'ea5040', 'ff8a54']; gold = ['7a4a1c', 'b87828', 'f0b03c', 'ffe07a']
    um = [kante(tuch(W + 60, T, [(px + 186, py + 152), (px + 176, py + 262)], (1, -.12), 235, rot, k, N, 5.2, 12, gold, 4, weiter=.45, sack=.22), '2a0a20') for k in range(N)]
    a, b = (px + .375 * hh, py + .62 * hh), (px + .212 * hh, py + .06 * hh); fe = [klingenfeuer(W, T, a, b, k, N, 9, 15, wind=(.12, -1)) for k in range(N)]
    gl = [hof(330, 330, 'ffa040', .72 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)]; heiss = [[0, .0], [.5, 1]]
    fk = [funken(W, T, 110, k, 24, 8, wind=60) for k in range(24)]
    return [ebene(g, tief=0), ebene(w1, -30, 0, .06, quer=[[0, 0], [8, -14]]), ebene(st, tief=.0, fps=5), ebene(w2, -40, 0, .12, quer=[[0, 0], [8, -26]]), ebene(m1, -20, 0, .18), ebene(m2, -30, 0, .30),
            ebene(gl, (a[0] + b[0]) / 2 - 165, dy + (a[1] + b[1]) / 2 - 175, 1), ebene(um, 0, dy, 1, fps=11), ebene(s, px, dy + py, 1), ebene(fe, 0, dy, 1, fps=14), ebene(fk, 0, dy, 1.5, fps=12)]


def heer(art, hoch, tint=None, spiegel=False):
    s = lichtrand(figur(f'{VOR}/heer_{art}_0.png', hoch, 20, '1a1030', heller=1.15, satt=1.1), 'ffc080', .6); s = s[:, ::-1] if spiegel else s; return toenen(s, *tint) if tint else s


def tarin_fern():
    """Ganz weit: Tarin auf der Klippe, unten das Heer, und am Horizont springen neun Feuer an"""
    N = 12; sx, sy = 318, 104; g = sonnenhimmel(sx, sy)
    w1 = wolken(45, ['5a3a80', '8c4a86', 'd86a70', 'ff9e60', 'ffd890'], px=210, py=20, dicht=.42, licht=(0, .9), boden=86, w=W + 60)
    st = [strahlen(sx, sy, 'ffe6a0', k, 8, zahl=30, stark=.34) for k in range(8)]
    L1 = kamm(W + 30, 150, 50, 24, .85, 110); L2 = kamm(W + 50, 166, 34, 29, .5, 100); L3 = kamm(W + 80, 186, 24, 31, .4, 120)
    m1 = berge(L1, ['6a4a90', '8c5896', 'b86c90', 'f09c80'], 15, 1, schnee=10, schneefarben=['b088b0', 'f0b0a0', 'ffe4b8'], dunst='f09c70', dunsttief=46)
    m2 = tannen(berge(L2, ['40306e', '563c7c', '7c4c86', 'b86c7c'], 16, 1, dunst='b0607c', dunsttief=44), L2, 150, 3, ['2c2458', '4a3472', '8c5080'], (4, 8))
    m3 = tannen(berge(L3, ['221c4c', '322658', '4c3068', '7c4468'], 17, 1, dunst='5a3468', dunsttief=40), L3, 120, 5, ['161238', '2a1e4e', '6a3860'], (7, 13))
    o = [ebene(g, tief=0), ebene(w1, -30, 0, .1, quer=[[0, 0], [8, -12]]), ebene(st, tief=0, fps=5), ebene(m1, -15, 0, .25)]
    plaetze = [(66, 0, 34), (150, 0, 30), (226, 0, 27), (402, 0, 27), (470, 0, 31), (548, 0, 35)]; nah = [(112, 1, 56), (508, 1, 58), (268, 1, 44)]
    def feuer(lst, linie, tief, dx, erste, tint):
        for i, (x, _, hoch) in enumerate(lst):
            t = lichtrand(turm_bild(hoch, False, tint), 'ffb878', .6, (-1 if x > sx else 1, 0)); yy = linie[int(x + dx)] - hoch + 4; o.append(ebene(t, x - t.shape[1] / 2, yy, tief)); fh = max(14, int(hoch * .62)); fw = max(9, int(hoch * .36))
            wann = erste + i * .42; kl = [[0, 0], [wann, 0], [wann + .12, 1]]
            r = int(hoch * 1.5); o.append(ebene([hof(2 * r, 2 * r, 'ffb040', .8 + .06 * math.sin(4 * math.pi * k / N + i)) for k in range(N)], x - r, yy + hoch * .28 - r, tief, klar=[[0, 0], [wann, 0], [wann + .1, 1]]))
            o.append(ebene([flamme(fw, fh, (k + i * 5) % N, N, 2 + i) for k in range(N)], x - fw / 2, yy + hoch * .30 - fh, tief, fps=13, klar=kl))
    feuer(plaetze, L1, .25, 15, 1.7, ('5a3478', .72)); o.append(ebene(m2, -25, 0, .4)); feuer(nah, L2, .4, 25, .5, ('3a2464', .62)); o.append(ebene(m3, -40, 0, .6))
    r = np.random.default_rng(6)
    for j, (yy, hoch, tint, tief) in enumerate([(170, 44, ('6a3c74', .38), .62), (178, 58, ('4a2c68', .22), .72), (192, 78, ('2c1c50', .08), .86)]):
        reihe = leer(W + 100, H + 20); x = -40 + j * 23
        while x < W + 90:
            art = ['guard', 'spear', 'archer', 'rider', 'dwarf', 'wolf'][(j * 2 + r.integers(6)) % 6]; s = heer(art, hoch, tint, r.random() < .5); setze(reihe, s, x, yy - hoch * .5 + r.integers(-1, 2)); x += s.shape[1] * .60
        for x in range(30 + j * 37, W + 60, 150 - j * 14):
            if j and not 330 < x < 480: o.append(ebene([toenen(fahne(int(hoch * 1.15), k, N, ['1c2c78', '2c48b0', '5078e0'], ph=x), *tint) for k in range(N)], x - 50, yy - hoch * 1.25, tief, fps=10, hoch=[[0, 3], [6, 0]]))
        o.append(ebene(reihe, -50, 0, tief, hoch=[[0, 3], [6, 0]]))
    kw = W + 120; q = np.arange(kw) + 0.0; n = Rauschen(9); mitte = 362
    kl = 152 + np.clip(np.abs(q - mitte - 14) - 44, 0, 500) ** 1.25 * .50 + (n(q, q * 0, 11, 9, 3) - .5) * 9 * np.clip(np.abs(q - mitte - 10) / 40, .25, 1.6); kl = np.minimum(kl, 400)
    k1 = berge(kl, ['0e0a22', '1c1336', '3a2450', '82465a'], 21, 1, rand='f09a58', grob=11)
    for x in range(mitte - 90, mitte + 110): # Gras auf der Klippe
        if n.eins(np.array([x * .7]), np.array([5.]), 256, 16)[0] > .45 and abs(x - mitte) > 12 and kl[x] < H - 2:
            for i in range(int(2 + 4 * n.eins(np.array([x * 1.9]), np.array([9.]), 256, 16)[0])): yy = int(kl[x]) - i; xx = x + i // 2; k1[yy, xx, :3] = hx('ffb060' if i > 2 else '6a3a50'); k1[yy, xx, 3] = 1
    hh = 146; s = lichtrand(figur(f'{VOR}/fern_0.png', hh, 40, '140a24', satt=1.1, kontrast=1.08), 'ffd890', .6, (1, 0)); px, py = mitte - 60 - .47 * hh, 156 - hh * .985
    rot = ['3a0c24', '5c142c', '8a2032', 'bc3038', 'e85444', 'ff9058']; gold = ['7a4a1c', 'b87828', 'f0b03c', 'ffe07a']
    um = [kante(tuch(W, H, [(px + .47 * hh, py + .30 * hh), (px + .40 * hh, py + .74 * hh)], (-1, -.02), 112, rot, k, N, 4.6, 8, gold, 7, weiter=.30, sack=.24), '20081c') for k in range(N)]
    a, b = (px + .575 * hh, py + .40 * hh), (px + .728 * hh, py + .139 * hh); fe = [klingenfeuer(W, H, a, b, k, N, 4, 9, wind=(-.4, -1)) for k in range(N)]
    o += [ebene(k1, -60, 0, 1), ebene([hof(150, 150, 'ffa040', .8 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], b[0] - 80, b[1] - 60, 1), ebene(um, tief=1, fps=11), ebene(s, px, py, 1), ebene(fe, tief=1, fps=14),
          ebene([funken(W, H, 45, k, 24, 12, wind=-40) for k in range(24)], tief=1.5, fps=12)]
    return o


EINSTELLUNGEN = {'tarin_nah': tarin_nah, 'tarin_held': tarin_held, 'tarin_fern': tarin_fern}


def male(name):
    ebenen = [e for e in EINSTELLUNGEN[name]() if e]; os.makedirs(ZIEL, exist_ok=True); liste = []; gross = 0
    for i, e in enumerate(ebenen):
        b = e.pop('bilder'); h, w = b[0].shape[:2]; sp = max(1, min(len(b), 2040 // w)); zl = -(-len(b) // sp); o = Image.new('RGBA', (w * sp, h * zl))
        for j, f in enumerate(b): o.paste(bild(f), (j % sp * w, j // sp * h))
        n = f'{name}_{i:02d}.png'; v = np.asarray(o)
        if len(np.unique(v[..., 3])) < 3 or True:
            p = o.quantize(255, method=Image.FASTOCTREE, dither=Image.Dither.NONE)
            if np.abs(np.asarray(p.convert('RGBA'), int) - v).max() < 26: o = p
        o.save(f'{ZIEL}/{n}', optimize=True); gross += os.path.getsize(f'{ZIEL}/{n}'); e.update(bild=n, w=w, h=h, zahl=len(b), spalten=sp); liste.append(e)
    json.dump(liste, open(f'{ZIEL}/{name}.json', 'w')); return name, len(liste), gross // 1024


if __name__ == '__main__':
    os.environ['VOR'] = VOR; n = sys.argv[2:] or list(EINSTELLUNGEN)
    with ProcessPoolExecutor(4) as e:
        for r in e.map(male, n): print(*r, 'KB')
