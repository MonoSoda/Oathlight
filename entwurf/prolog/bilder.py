"""Malt die Einstellungen des Prologs. Jede Funktion gibt Ebenen von hinten nach vorn zurueck.
Aufruf: bilder.py <Vorlagenordner> [Einstellung ...]  -> oathlight/art/prolog/*.png und film.json
Danach zeigt schau.py jeden Augenblick, ohne das Spiel zu starten."""
import sys, os, json, math
from concurrent.futures import ProcessPoolExecutor
from pinsel import *
VOR = sys.argv[1] if len(sys.argv) > 1 and __name__ == '__main__' else os.environ.get('VOR', '')
ZIEL = os.environ.get('ZIEL') or os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../oathlight/art/prolog')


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


def der_sturm():
    """Der Waechter haelt seinen Turm allein gegen das Heer, die Glefe brennt mit dem Feuer des Turms. Unten brennt das Tal"""
    N = 12; g, m1 = nordnacht(97, 1.0); L2 = kamm(W + 50, 204, 14, 95, .4, 110); m2 = tannen(berge(L2, ['140c28', '28163a', '50263e', '984a40'], 16, 1, dunst='50263e', dunsttief=40, h=H + 40), L2, 90, 3, ['100a22', '28163a', 'b05a40'], (6, 13), von=290)
    o = [ebene(g, tief=0), ebene(m1, -15, 0, .2), ebene([hof(420, 200, 'ff7030', .62 + .07 * math.sin(4 * math.pi * k / N)) for k in range(N)], -40, 70, .4), ebene(m2, -25, 0, .4)] + dorf(L2, [60, 86, 112, 140, 168], 25, brennt=True, tief=.4)
    o += [ebene([hof(420, 420, 'ffa840', .6 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], 170, -150, 1), ebene(kante(lichtrand(turm_bild(400, False, ('2c1c44', .25), farben=30), 'ffb878', .5), '0c0818'), 380 - 200, -206, .9)]
    def f(n, hoch, licht, von, sp=False):
        im = Image.open(f'{VOR}/{n}_0.png').convert('RGBA'); im = im.crop(im.getbbox()); q = klein(im, round(im.width * hoch / im.height / 1.06), hoch, 34, satt=.95); q = q[:, ::-1] if sp else q; return kante(np.pad(lichtrand(q, licht, .6, von), ((1, 1), (1, 1), (0, 0))), '0c0818')
    def ruck(t0, weg, rueck, dauer=7): # stuermt heran, wird getroffen, taumelt zurueck
        return [[0, weg], [t0, 0], [t0 + .12, 0], [t0 + .5, rueck], [dauer, rueck * 1.15]]
    boden = 200; kl, k1 = klippe(29, 196, 300, 230, farben=('120e2a', '241c44', '4a3058', '945058'), rand='ffc890')
    for n, h, x, t0, weg, rk in (('sturm_undead_r', 84, 120, 9, -60, -60), ('sturm_goblin_r', 62, 158, 9, -70, -60), ('sturm_orc_r', 100, 176, 1.0, -90, -52)):
        q = f(n, h, 'ffb060', (1, 0)); o.append(ebene(q, x, boden - h, 1, quer=ruck(t0, weg, rk) if t0 < 5 else [[0, weg], [3.4, -8]], hoch=[[i * .22, -2.0 * (i % 2)] for i in range(17)]))
    for n, h, x, t0, weg, rk in (('sturm_goblin_l', 62, 404, 9, 80, 0), ('sturm_undead_l', 86, 374, 2.0, 90, 58), ('sturm_orc_l', 100, 430, 9, 90, 0)):
        q = f(n, h, 'ffb060', (-1, 0)); o.append(ebene(q, x, boden - h, 1, quer=ruck(t0, weg, rk) if t0 < 5 else [[0, weg], [3.4, 6]], hoch=[[i * .24, -2.0 * ((i + 1) % 2)] for i in range(16)]))
    # Er selbst, einmal nach links und einmal nach rechts gewandt
    def held(sp):
        T = H + 40; b = leer(W, T); gl = Image.open(f'{VOR}/sturm_glefe_0.png').convert('RGBA'); gl = gl.crop(gl.getbbox()); gl = gl.crop((0, 0, gl.width, int(gl.height * .92))); gl = gl.resize((round(gl.width * 142 * 4 / gl.height), 142 * 4), Image.LANCZOS).rotate(-62, expand=True, resample=Image.BICUBIC)
        gg = kante(np.pad(klein(gl, gl.width // 4, gl.height // 4, 16), ((1, 1), (1, 1), (0, 0))), '0c0818'); w = f('sturm_hueter', 116, 'ffc070', (0, -1)); hx0 = 300 - w.shape[1] // 2; hy = boden + 20 - 116
        setze(b, w, hx0, hy); mx, my = 312, hy + 60; setze(b, gg, mx - gg.shape[1] // 2, my - gg.shape[0] // 2)
        d = np.array([math.sin(math.radians(62)), -math.cos(math.radians(62))]); a1, b1 = np.array([mx, my]) + d * 32, np.array([mx, my]) + d * 72; fe = [klingenfeuer(W, T, tuple(a1), tuple(b1), k, N, 7, 13, wind=(-.5, -1)) for k in range(N)]
        return (b[:, ::-1], [q[:, ::-1] for q in fe]) if sp else (b, fe)
    for sp, kl2 in ((True, [[0, 1], [1.45, 1], [1.46, 0]]), (False, [[0, 0], [1.45, 0], [1.46, 1]])):
        b, fe = held(sp); wucht = [[0, 0], [.85, 0], [1.0, -12], [1.4, -4]] if sp else [[1.46, 0], [1.85, 0], [2.0, 12], [2.5, 4]]; o += [ebene(b, 0, -20, 1, klar=kl2, quer=wucht), ebene(fe, 0, -20, 1, fps=14, klar=kl2, quer=wucht)]
    o.append(ebene(k1, -60, 0, 1)); bl = leer(); bl[...] = [*hx('ffe0b0'), 1]
    for t0 in (1.0, 2.0): o.append(ebene(bl, tief=0, klar=[[0, 0], [t0 - .02, 0], [t0, .45], [t0 + .16, 0]]))
    o += [schneefall(90, 6, ('ffd0a0', 'a06070')), ebene([funken(W, H, 100, k, 24, 5, wind=60) for k in range(24)], tief=1.2, fps=12)]; return o


def letzter_turm():
    """Tarin, Hueter des letzten Turms, haelt sein Schwert in die Flamme. Sie geht auf die Klinge ueber, der Turm erlischt"""
    N = 12; g = himmel(['04061a', '0a0e30', '1a1848', '38245e', '6c3060'], bis=200); g = sterne(g, 170, 31, .5); w1 = wolken(171, ['0a0c28', '181444', '34205c', '6a3068'], px=190, py=28, dicht=.5, licht=(0, .9), boden=110, w=W + 80); m1 = berge(kamm(W + 30, 168, 48, 72, .9, 100), ['0c0e2c', '1a1a44', '322860', '5c3c74'], 15, 1, schnee=12, schneefarben=['2c3068', '5050a0', '8c78b8'], dunst='4a2858', dunsttief=60, h=H + 40)
    aus = [[0, 1], [3.6, 1], [5.3, 0]]; o = [ebene(g, tief=0), ebene(w1, -40, 0, .06, quer=[[0, 0], [8, -26]]), ebene(m1, -15, 0, .2)]
    for x, hh in ((84, 46), (176, 36), (452, 40), (540, 50)): o.append(ebene(turm_bild(hh, False, ('1a1844', .55)), x, 172 - hh, .3)) # die anderen sind schon dunkel
    # Krallen des Turms ragen hinter der Schale auf
    def kralle(x0, sp, breit, hoch, farben, rand, w=170, h=230):
        im = Image.new('RGBA', (w * 4, h * 4)); d = ImageDraw.Draw(im); P = []; Q = []
        for i in range(33):
            t = i / 32; cx = 30 + 74 * math.sin(t * 2.2) ** 1.0 * (1 - .25 * t); cy = h - t * hoch; b = breit * (1 - t) ** .7 + 1; P.append((cx - b, cy)); Q.append((cx + b, cy))
        d.polygon([(x * 4, y * 4) for x, y in P + Q[::-1]], fill='#' + farben[1]); d.polygon([(x * 4, y * 4) for x, y in [((p[0] * 2 + q[0]) / 3, p[1]) for p, q in zip(P, Q)] + P[::-1]], fill='#' + farben[0])
        for i in range(3, 30, 4): d.line([(P[i][0] * 4, P[i][1] * 4), (Q[i][0] * 4, Q[i][1] * 4 + 10)], fill='#' + farben[0], width=4)
        s = klein(im, w, h); s = s[:, ::-1] if sp else s; return kante(lichtrand(s, rand, .7, (-1, 0) if sp else (1, 0)), '05061a')
    mitte = 372; boden = 196; st = ('1c1a44', '2c2858')
    o.append(ebene([hof(440, 440, 'ff9438', .78 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], mitte - 220, 120 - 220, 1, klar=aus))
    for sp, x in ((True, mitte - 196), (False, mitte + 26)): o.append(ebene(kralle(0, not sp, 17, 214, st, '6a5cb0'), x, -34, .92)); o.append(ebene(kralle(0, not sp, 17, 214, ('3a2348', '5c3450'), 'ffb060'), x, -34, .92, klar=aus))
    # Schale aus Stein mit goldenem Reif
    def schale(far, reif, rand):
        w, h = 132, 62; im = Image.new('RGBA', (w * 4, h * 4)); d = ImageDraw.Draw(im); q = lambda l: [(x * 4, y * 4) for x, y in l]
        d.polygon(q([(4, 8), (128, 8), (112, 34), (88, 46), (84, 61), (48, 61), (44, 46), (20, 34)]), fill='#' + far[1]); d.polygon(q([(80, 8), (128, 8), (112, 34), (88, 46), (84, 61), (70, 61), (74, 42)]), fill='#' + far[0]); d.polygon(q([(4, 8), (34, 8), (40, 40), (20, 34)]), fill='#' + far[2])
        for x in (28, 54, 80, 104): d.line(q([(x, 12), (44 + (x - 28) * .5, 44)]), fill='#' + far[0], width=4)
        d.rectangle([0, 4 * 4, w * 4, 10 * 4], fill='#' + reif[0]); d.rectangle([0, 4 * 4, w * 4, 6 * 4], fill='#' + reif[1])
        for x in range(12, 130, 18): d.polygon(q([(x - 3, 7), (x, 4), (x + 3, 7), (x, 10)]), fill='#' + reif[2])
        return kante(lichtrand(np.pad(klein(im, w, h), ((1, 1), (1, 1), (0, 0))), rand, .6), '05061a')
    sx, sy = mitte - 67, boden - 60; dunkel = schale(('14143a', '222250', '34346c'), ('4a4068', '6c5c88', '8878a0'), '7a78c0'); hell = schale(('3a2040', '6a3c50', 'a8644c'), ('b87828', 'ffd860', 'fff0b0'), 'ffe0a0')
    kleiner = [[0, 1], [3.9, 1], [4.1, .55], [4.25, .9], [4.5, .3], [4.65, .6], [5.0, 0]]
    o.append(ebene([flamme(92, 108, k, N, 5) for k in range(N)], mitte - 46, sy + 8 - 104, 1, fps=13, klar=[[0, 1], [3.3, 1], [3.7, 0]])); o.append(ebene([flamme(60, 50, k, N, 8) for k in range(N)], mitte - 30, sy + 8 - 46, 1, fps=13, klar=[[0, 0], [3.3, 0], [3.6, 1], *kleiner[1:]]))
    im = Image.open(f'{VOR}/tarin_beugt_0.png').convert('RGBA'); bb = im.getbbox(); im = im.crop(bb); hh = 118; ww = round(im.width * hh / im.height); s = klein(im, ww, hh, 60, satt=1.08); warm = kante(np.pad(lichtrand(s, 'ffc070', .65, (1, 0)), ((1, 1), (1, 1), (0, 0))), '140a20'); kalt = warm.copy(); kalt[..., :3] = kalt[..., :3] * [.36, .38, .70]
    tx = mitte + 8 - ww; ty = boden - hh + 1; o += [ebene(kalt, tx, ty, 1), ebene(warm, tx, ty, 1, klar=aus)]
    y, x = np.where(s[..., 3] > .5); k0 = x.argmax(); spitze = (tx + x[k0], ty + y[k0]); griff = (tx + ww * .47, ty + hh * .47); T = H
    o.append(ebene([klingenfeuer(W, T, (griff[0] + 10, griff[1] + 5), spitze, k, N, 4, 9, wind=(-.25, -1)) for k in range(N)], 0, 0, 1, fps=14, klar=[[0, 0], [2.0, 0], [2.3, 1], [5.2, 1], [5.9, .75]]))
    o += [ebene(dunkel, sx, sy, 1), ebene(hell, sx, sy, 1, klar=aus)]; kl, k1 = klippe(41, boden - 1, 300, 330, farben=('0c0e2c', '181a40', '2c2858', '4c3c70'), rand='8c78b8'); o.append(ebene(k1, -60, 0, 1))
    for j, (yy, hoch) in enumerate(((228, 46),)): # unten draengt die Horde herauf
        reihe = leer(W + 100, H + 60); x = -10; r = np.random.default_rng(12)
        while x < W + 80: q = horde(['orc', 'undead', 'goblin'][r.integers(3)], hoch, ('0a0824', .72), r.random() < .5); setze(reihe, q, x, yy - q.shape[0] + r.integers(-2, 3)); x += q.shape[1] * .85
        o.append(ebene(reihe, -50, 26, 1.25, hoch=[[0, 26], [6.5, -4]]))
    return o + [ebene([funken(W, H, 110, k, 24, 5, wind=20) for k in range(24)], tief=1.2, fps=12, klar=[[0, .8], [2.0, 1], [6, .4]])]


def gesicht(s):
    """Tarin im Heldenbild: Hautton waermer, Augen, Brauen, Nase und Mund von Hand nachgezogen (Masse fuer hh = 370)"""
    def p(punkte, c):
        for y, x0, x1 in punkte: s[y, x0:x1 + 1, :3] = hx(c)
    f = s[164:216, 204:262]; haut = (f[..., 0] > .7) & (f[..., 1] > .42) & (f[..., 0] > f[..., 2] + .1) & (f[..., 3] > 0); f[haut, :3] = np.clip(f[haut, :3] * [1, .93, .88] + [0, .01, .13], 0, 1)
    # nahes Auge
    p([(y, 223, 237) for y in (176, 177)] + [(178, 222, 238), (179, 222, 238), (180, 222, 238), (181, 222, 237), (182, 222, 236), (183, 223, 236), (184, 223, 236)], 'ffdcb2')
    p([(173, 231, 238), (174, 227, 236), (175, 224, 231), (176, 223, 226)], '1c0e1e') # Braue, zur Nase hin tief
    p([(178, 227, 237), (179, 224, 239), (180, 223, 225), (180, 237, 238)], '180a18'); p([(180, 226, 236), (181, 225, 236), (182, 226, 235), (183, 228, 234)], 'fffaf4'); p([(180, 226, 228), (180, 235, 236)], 'd8c8dc')
    p([(180, 229, 233), (181, 229, 233), (182, 229, 233), (183, 230, 232)], '4a62e8'); p([(180, 229, 233)], '2a2a80'); p([(182, 230, 232), (183, 230, 232)], '86b4ff'); p([(180, 231, 231), (181, 231, 231), (182, 231, 231)], '0e0c2c'); p([(180, 230, 230), (181, 230, 230)], 'ffffff')
    p([(184, 228, 234)], 'd08a70'); p([(177, 228, 236)], 'e8a884')
    # fernes Auge
    p([(y, 209, 216) for y in range(176, 185)], 'e8906c'); p([(174, 210, 213), (175, 211, 216), (176, 214, 217)], '1c0e1e')
    p([(178, 209, 215), (179, 208, 216)], '180a18'); p([(180, 209, 215), (181, 209, 215), (182, 210, 214)], 'f0dce4'); p([(180, 210, 213), (181, 210, 213), (182, 210, 213), (183, 211, 212)], '4458d0'); p([(180, 210, 213)], '26266c'); p([(183, 211, 212), (182, 210, 210)], '7aa4f4'); p([(180, 212, 212), (181, 212, 212)], '0e0c2c'); p([(181, 211, 211)], 'ffffff'); p([(184, 210, 213)], 'b8604c')
    # Nase und Mund
    p([(191, 216, 218), (192, 216, 220)], 'a84c40'); p([(190, 218, 219), (189, 218, 219), (188, 218, 218)], 'fff0d0')
    p([(201, 216, 226), (200, 227, 228)], '7a2c30'); p([(200, 218, 220), (200, 222, 224)], 'c8604c'); p([(202, 217, 224)], 'e08068'); p([(203, 218, 223)], 'f09c80'); p([(205, 218, 223)], 'c87058'); return s


def tarin_held():
    """Das Heldenbild: Die Kamera faehrt an ihm hinauf bis zur Spitze des brennenden Schwerts, hinter ihm geht die Sonne auf"""
    N = 12; sx, sy = 366, 104; g = sonnenhimmel(sx, sy); T = 390; dy = -118 # die Figur ragt oben aus dem Bild
    w1 = wolken(21, ['5a3a80', '8c4a86', 'd86a70', 'ff9e60', 'ffd890'], px=190, py=26, dicht=.47, licht=(.3, .8), boden=120, w=W + 60)
    w2 = wolken(33, ['3c2c70', '6a3c80', 'b45478', 'ff8a5c', 'ffc878'], px=240, py=34, dicht=.36, licht=(.3, .8), boden=70, w=W + 90)
    st = [strahlen(sx, sy, 'ffe6a0', k, 8, zahl=26) for k in range(8)]
    m1 = berge(kamm(W + 40, 176, 58, 4, .8, 120), ['5c3f86', '7a4c90', 'a4628e', 'e08c78'], 5, 1, schnee=9, schneefarben=['a87aa8', 'e8a898', 'ffdcb0'], dunst='e08870', dunsttief=60)
    m2 = berge(kamm(W + 60, 190, 40, 9, .6, 90), ['33296a', '463478', '6a4484', '9c5c80'], 6, 1, dunst='7a4a80', dunsttief=40)
    hh = 370; s = gesicht(figur(f'{VOR}/held_0.png', hh, 96, '1c1030', satt=1.08, streu=.25)); px, py = 113, 0
    rot = ['420c26', '641630', '962236', 'c8323a', 'ea5040', 'ff8a54']; gold = ['7a4a1c', 'b87828', 'f0b03c', 'ffe07a']
    um = [kante(tuch(W + 60, T, [(px + 276, py + 226), (px + 280, py + 330)], (1, -.12), 235, rot, k, N, 5.2, 12, gold, 4, weiter=.45, sack=.22), '2a0a20') for k in range(N)]
    a, b = (px + .372 * hh, py + .70 * hh), (px + .150 * hh, py + .19 * hh); fe = [klingenfeuer(W, T, a, b, k, N, 9, 15, wind=(.12, -1)) for k in range(N)]
    gl = [hof(330, 330, 'ffa040', .72 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)]; heiss = [[0, .0], [.5, 1]]
    fk = [funken(W, T, 110, k, 24, 8, wind=60) for k in range(24)]
    return [ebene(g, tief=0), ebene(w1, -30, 0, .06, quer=[[0, 0], [8, -14]]), ebene(st, tief=.0, fps=5), ebene(w2, -40, 0, .12, quer=[[0, 0], [8, -26]]), ebene(m1, -20, 0, .18), ebene(m2, -30, 0, .30),
            ebene(gl, (a[0] + b[0]) / 2 - 165, dy + (a[1] + b[1]) / 2 - 175, 1), ebene(um, 0, dy, 1, fps=11), ebene(s, px, dy + py, 1), ebene(fe, 0, dy, 1, fps=14), ebene(fk, 0, dy, 1.5, fps=12)]


def heer(art, hoch, tint=None, spiegel=False):
    s = lichtrand(figur(f'{VOR}/heer_{art}_0.png', hoch, 20, '1a1030', heller=1.15, satt=1.1), 'ffc080', .6); s = s[:, ::-1] if spiegel else s; return toenen(s, *tint) if tint else s


def tarin_ruecken(hoch, n):
    """Tarin von hinten nach dem Modell, das Schwert erhoben. Der Umhang weht. Gibt Bilder, Klinge (a, b) und die Hoehe der Fuesse zurueck"""
    im = Image.open(f'{VOR}/held_tarin_0.png').convert('RGBA'); im = im.crop(im.getbbox()); f = hoch / im.height; w = max(1, round(im.width * f / 1.10))
    s = klein(im, w, hoch, 0, satt=1.08); r, g, b = s[..., 0], s[..., 1], s[..., 2]; y, x = np.mgrid[0:hoch, 0:w]; da = s[..., 3] > .5
    # Umhang: rot und gold unterhalb des Kragens, ohne Beine und Schulterplatten
    rot = da & (r > g * 1.5) & (r > b * 1.5) & (y > hoch * .37); zeilen = np.where(rot.sum(1) > w * .2)[0]; oben, unten = zeilen[0], zeilen[-1]
    c = s[..., :3] * [.80, .66, .82] + np.array([.05, .02, .08]); m = Image.fromarray((np.clip(c[da], 0, 1) * 255).astype(np.uint8)[None]).quantize(44, method=Image.MEDIANCUT, kmeans=3).convert('RGB'); s[da, :3] = np.asarray(m)[0] / 255
    bein = da & (y > unten + 1); s[bein, :3] = s[bein, :3] * [.66, .70, .98]
    kopf = np.where((da & (y > hoch * .25) & (y < hoch * .36)).any(0))[0]; kopf = kopf[kopf < w * .72]; kx0, kx1 = None, None
    haar = da & (s[..., :3].sum(-1) < .95) & (y > hoch * .24) & (y < hoch * .40); ks = np.where(haar.sum(0) > 4)[0]; kx0, kx1 = ks[0], ks[-1]; ky = np.where(haar.sum(1) > 6)[0][0]
    for xx in range(kx0, kx1 + 1): # goldener Kranz aus spitzen Blaettern
        u = (xx - kx0) / max(kx1 - kx0, 1); yy = int(ky + 5 + 2.4 * math.sin(u * math.pi)); gold = 'ffd75a' if u > .55 else 'd08c30'; s[yy, xx, :3] = hx(gold); s[yy + 1, xx, :3] = hx('8a5020')
        if (xx - kx0) % 3 != 2: s[yy - 1, xx, :3] = hx('fff0a0' if u > .55 else 'f0b040')
        if (xx - kx0) % 3 == 1: s[yy - 2, xx, :3] = hx('fff0a0' if u > .4 else 'f0b040')
    # Falten von Hand: dunkle und helle Bahnen, zum Saum breiter
    q = np.clip((y - oben) / max(unten - oben, 1), 0, 1); mitte = np.array([np.where(rot[k])[0].mean() if rot[k].any() else w * .45 for k in range(hoch)])[:, None]; B = []
    for k in range(n):
        T = 2 * math.pi * k / n; o = leer(w + 40, hoch); welle = np.sin((x - mitte) / (4.2 + 3.4 * q) + 1.2 * np.sin(q * 3 - T)); t = s.copy(); auf = rot & (g < r * .62)
        t[auf & (welle > .62), :3] = t[auf & (welle > .62), :3] * .72 + hx('ff7050') * .28; t[auf & (welle < -.45), :3] *= .72
        for yy in range(hoch):
            d = 0 if yy < oben else (-7.0 * q[yy, 0] ** 1.5 - 2.6 * q[yy, 0] * math.sin(q[yy, 0] * 4.2 - T)); zeile = t[yy].copy(); umh = rot[yy] | (da[yy] & (x[yy] < mitte[yy, 0]) & (oben < yy <= unten) & (r[yy] > b[yy] * 1.3))
            fest = zeile.copy(); fest[umh] = 0
            if umh.any(): # was der Umhang freigibt, bleibt im Schatten statt leer
                xs = np.where(umh)[0]; fest[xs[-1] - 4:xs[-1] + 1] = [*hx('2a1230'), 1]
            o[yy, 30:30 + w] = np.where(fest[..., 3:] > 0, fest, o[yy, 30:30 + w])
            for xx in np.where(umh)[0]:
                for e in (math.floor(d), math.ceil(d)): o[yy, 30 + xx + e] = zeile[xx]
        B.append(kante(np.pad(lichtrand(lichtrand(o, 'ffb870', .6, (1, 0)), 'ffe0a0', .7), ((1, 1), (1, 1), (0, 0))), '180a20'))
    return B, (31 + w * .80, hoch * .345), (31 + w * .945, 4)


def gefaehrte(kind, hoch, strecke=1.14):
    """Held von hinten im Gegenlicht"""
    im = Image.open(f'{VOR}/held_{kind}_0.png').convert('RGBA'); im = im.crop(im.getbbox()); f = hoch / im.height
    s = klein(im, max(1, round(im.width * f / strecke)), hoch, 0, satt=1.05); s[..., :3] = s[..., :3] * [.66, .54, .74] + np.array([.06, .03, .10]); a = s[..., 3] > .5
    m = Image.fromarray((np.clip(s[a][:, :3], 0, 1) * 255).astype(np.uint8)[None]).quantize(30, method=Image.MEDIANCUT, kmeans=3).convert('RGB'); s[a, :3] = np.asarray(m)[0] / 255
    s = lichtrand(lichtrand(s, 'ffb870', .55, (1, 0)), 'ffd890', .7); s = np.pad(s, ((1, 1), (1, 1), (0, 0))); return kante(s, '180a20')


def tarin_fern(): return sonnenbild(False)
def ende_wache(): return sonnenbild(True)


def sonnenbild(gruppe):
    """Schlussbild: Tarin vor der riesigen aufgehenden Sonne, das Schwert zum Himmel. Unten jubelt das Heer, am Horizont springen neun Feuer an"""
    N = 12; sx, sy = 300, 128; g = himmel(['141646', '2c2a72', '603c8c', 'a85088', 'ec7a60', 'ffae58', 'ffd884'], bis=H * .80, kurve=1.05); g = sterne(g, 90, 3, .35)
    g = schein(g, sx, sy, 260, 'ffcc68', .8, .8, 8); x, y = netz(); r = np.hypot(x - sx, y - sy); g[r < 63, :3] = hx('ffe89c'); g[r < 59, :3] = hx('fff4c8'); g[r < 52, :3] = hx('fffce8')
    w1 = wolken(45, ['5a3a80', '8c4a86', 'd86a70', 'ff9e60', 'ffd890'], px=210, py=20, dicht=.40, licht=(0, .9), boden=70, w=W + 60)
    w0 = wolken(52, ['8c4a86', 'd86a70', 'ff9e60', 'ffd890'], px=260, py=9, dicht=.40, licht=(0, .9), boden=150, decke=112, w=W + 60) # duenne Baenke vor der Sonne
    st = [strahlen(sx, sy, 'ffe6a0', k, 8, zahl=30, stark=.44, weit=360) for k in range(8)]
    L1 = kamm(W + 30, 168, 40, 24, .85, 110); L2 = kamm(W + 50, 178, 26, 29, .5, 100)
    m1 = berge(L1, ['6a4a90', '8c5896', 'b86c90', 'f09c80'], 15, 1, schnee=10, schneefarben=['b088b0', 'f0b0a0', 'ffe4b8'], dunst='f09c70', dunsttief=46)
    m2 = tannen(berge(L2, ['40306e', '563c7c', '7c4c86', 'b86c7c'], 16, 1, dunst='b0607c', dunsttief=44), L2, 190, 3, ['2c2458', '4a3472', '8c5080'], (4, 9))
    o = [ebene(g, tief=0), ebene(st, tief=0, fps=5), ebene(w1, -30, 0, .05, quer=[[0, 0], [8, -12]]), ebene(w0, -30, 0, .05, quer=[[0, 0], [8, 10]]), ebene(m1, -15, 0, .2)]
    plaetze = [(206, 34), (394, 34), (168, 38), (436, 37), (96, 40), (508, 41)]; nah = [(222, 58), (388, 60), (40, 60)]
    def feuer(lst, linie, tief, dx, erste, takt, tint):
        for i, (x, hoch) in enumerate(lst):
            t = lichtrand(turm_bild(hoch, False, tint), 'ffc080', .75, (-1 if x > sx else 1, 0)); yy = linie[int(x + dx)] - hoch + 4; o.append(ebene(t, x - t.shape[1] / 2, yy, tief)); fh = max(14, int(hoch * .62)); fw = max(9, int(hoch * .36)); wann = erste + i * takt
            q = int(hoch * 1.3); o.append(ebene([hof(2 * q, 2 * q, 'ffc050', .8 + .06 * math.sin(4 * math.pi * k / N + i)) for k in range(N)], x - q, yy + hoch * .28 - q, tief, klar=[[0, 0], [wann, 0], [wann + .1, 1]]))
            o.append(ebene([flamme(fw, fh, (k + i * 5) % N, N, 2 + i) for k in range(N)], x - fw / 2, yy + hoch * .30 - fh, tief, fps=13, klar=[[0, 0], [wann, 0], [wann + .12, 1]]))
    feuer(plaetze, L1, .2, 15, 1.5, .34, ('4a2c74', .72)); o.append(ebene(m2, -25, 0, .32)); feuer(nah, L2, .32, 25, .5, .34, ('301c5c', .62))
    r = np.random.default_rng(6)
    for j, (yy, hoch, tint, tief) in enumerate([(196, 42, ('6a3c74', .45), .5), (206, 56, ('4a2c68', .28), .64), (222, 76, ('2c1c50', .14), .8)]):
        reihe = leer(W + 100, H + 40); x = -40 + j * 23
        while x < W + 90:
            art = ['guard', 'spear', 'archer', 'rider', 'dwarf', 'wolf'][(j * 2 + r.integers(6)) % 6]; s = heer(art, hoch, tint, r.random() < .5); setze(reihe, s, x, yy - hoch * .5 + r.integers(-1, 2)); x += s.shape[1] * .60
        for x in range(26 + j * 41, W + 60, 118 - j * 8):
            if not (130 < x < 500 if gruppe else 250 < x < 372 + j * 12): o.append(ebene([toenen(fahne(int(hoch * 1.05), k, N, ['1c2c78', '2c48b0', '5078e0'], ph=x), *tint) for k in range(N)], x - 50, yy - hoch * 1.1, tief, fps=10))
        o.append(ebene(reihe, -50, 0, tief))
    kw = W + 120; q = np.arange(kw) + 0.0; n = Rauschen(9); mitte = 360; hoehe = 178
    kl = hoehe + (np.clip(np.abs(q - mitte - 4) - 126, 0, 500) ** 1.32 * .36 + np.clip(np.abs(q - mitte) - 34, 0, 60) * .15 if gruppe else np.clip(np.abs(q - mitte) - 24, 0, 500) ** 1.32 * .36) + (n(q, q * 0, 9, 9, 3) - .5) * 9 * np.clip((np.abs(q - mitte) - 14) / 30, 0, 1.6); kl = np.minimum(kl, 400)
    k1 = berge(kl, ['0c0820', '1a1132', '3a2450', '8a4a5c'], 21, 1, rand='ffae60', grob=11, h=H + 60)
    for x in range(mitte - (190 if gruppe else 70), mitte + (194 if gruppe else 74)): # Gras auf der Klippe
        a = n.eins(np.array([x * .7, x * 1.9]), np.array([5., 9.]), 256, 16)
        if a[0] > .42 and abs(x - mitte) > 14 and kl[x] < H + 50:
            for i in range(int(2 + 4 * a[1])): k1[int(kl[x]) - i, x + i // 2] = [*hx('ffc070' if i > 2 else '7a4054'), 1]
    helden = []
    if gruppe: # wer dabei steht, entscheidet die Geschichte: wer = Kennung fuer das Spiel
        for wer, x, hoch, tiefer in [('ysmeth', 182, 98, 9), ('rauna', 243, 88, 3), ('sileth', 211, 88, 11), ('urshka', 408, 102, 6), ('odrun', 349, 68, 3), ('pikk', 373, 56, 13)]:
            f = gefaehrte(wer, hoch); fuss = f.shape[1] / 2; e = ebene(f, x - fuss, hoehe + 1 + tiefer - f.shape[0], 1); e['wer'] = wer; helden.append(e)
    hh = 152; B, a, b = tarin_ruecken(hh, N); fx, fy = 311 - 30 - 44, hoehe + 2 - hh; bw, bh = B[0].shape[1] + 60, hh + 50
    F = [klingenfeuer(bw, bh, (a[0], a[1] + 40), (b[0], b[1] + 40), k, N, 4, 9, wind=(-.25, -1)) for k in range(N)]
    o += [ebene(k1, -60, 0, 1), ebene([hof(170, 170, 'ffb040', .85 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], fx + b[0] - 85, fy + b[1] - 62, 1), *helden, ebene(B, fx, fy, 1, fps=10), ebene(F, fx, fy - 40, 1, fps=14),
          ebene([funken(W, H + 20, 55, k, 24, 12, wind=-40) for k in range(24)], tief=1.4, fps=12)]
    return o


def ende_allein():
    """Das einsame Ende: Tarin sitzt mit der Laterne am Feuer, das er nun allein huetet. Blaue Stunde, Schnee, neun ferne Lichter"""
    N = 12; g = himmel(['070a22', '0e1540', '1e2a68', '3c4a8c', '7a6c9c', 'd8967c', 'ffc088'], bis=176, kurve=.92); g = sterne(g, 240, 13, .75)
    w1 = wolken(61, ['1a2258', '2c3470', '54528c', 'a8708c'], px=230, py=16, dicht=.36, licht=(0, .9), boden=90, w=W + 60)
    L1 = kamm(W + 30, 176, 52, 34, .85, 110); L2 = kamm(W + 50, 188, 30, 39, .5, 100); schnee = ['5a68a4', '8c98c8', 'd0c8dc']
    m1 = berge(L1, ['1c2858', '2c3a70', '4a5488', '8a7c9c'], 15, 1, schnee=16, schneefarben=schnee, dunst='8a7494', dunsttief=50); m2 = tannen(berge(L2, ['101a40', '1c2852', '30406c', '5c6490'], 16, 1, schnee=9, schneefarben=schnee, dunst='40487c', dunsttief=40), L2, 170, 3, ['0c1434', '1a2650', '6474a4'], (5, 11))
    o = [ebene(g, tief=0), ebene(w1, -30, 0, .05, quer=[[0, 0], [12, -14]]), ebene(m1, -15, 0, .2)]
    for lst, linie, tief, dx, tint in [([(150, 26), (206, 28), (262, 24), (404, 26), (470, 28), (80, 28)], L1, .2, 15, ('2a3468', .72)), ([(118, 42), (444, 44)], L2, .32, 25, ('182250', .66))]:
        for i, (x, hoch) in enumerate(lst):
            if tief > .3 and not o[-1].get('m2'): o.append(dict(ebene(m2, -25, 0, .32), m2=1))
            t = turm_bild(hoch, False, tint); yy = linie[int(x + dx)] - hoch + 4; fh, fw = max(9, int(hoch * .42)), max(6, int(hoch * .26)); q = int(hoch * 1.0); o.append(dict(ebene(t, x - t.shape[1] / 2, yy, tief), m2=1))
            o.append(dict(ebene([hof(2 * q, 2 * q, 'ffa848', .7 + .06 * math.sin(4 * math.pi * k / N + i)) for k in range(N)], x - q, yy + hoch * .28 - q, tief), m2=1)); o.append(dict(ebene([flamme(fw, fh, (k + i * 5) % N, N, 2 + i) for k in range(N)], x - fw / 2, yy + hoch * .30 - fh, tief, fps=12), m2=1))
    kw = W + 120; q = np.arange(kw) + 0.0; n = Rauschen(9); kl = 186 + np.clip(np.abs(q - 350) - 110, 0, 500) ** 1.3 * .22 + (n(q, q * 0, 22, 9, 3) - .5) * 7
    k1 = berge(kl, ['141c44', '26305c', '44507c', '6c74a0'], 21, 1, schnee=20, schneefarben=['6c7ab4', 'a4acd8', 'e8dcec'], rand='f4e8f4', grob=14, h=H + 40)
    # Tarins Turm steht gross am Rand, sein Feuer waermt das Bild
    t = turm_bild(168, False, ('28305c', .40), farben=24); t = lichtrand(t, 'ffb060', .5, (0, -1)); tx, ty = 344, 24; o.append(ebene(t, tx, ty, .9)); mx = tx + t.shape[1] / 2
    o.append(ebene([hof(230, 230, 'ff9a3c', .62 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], mx - 115, ty + 44 - 115, .9)); o.append(ebene([flamme(36, 62, k, N, 5) for k in range(N)], mx - 18, ty + 52 - 62, .9, fps=13)); o.append(ebene(k1, -60, 0, 1))
    im = Image.open(f'{VOR}/sitzt_0.png').convert('RGBA'); im = im.crop(im.getbbox()); s = klein(im, round(im.width * 78 / im.height), 78, 0, satt=1.0); s[..., :3] = s[..., :3] * [.62, .60, .86] + np.array([.02, .03, .09]); s = kante(np.pad(lichtrand(lichtrand(s, 'ffb060', .6, (1, 0)), '9cb0f0', .4), ((1, 1), (1, 1), (0, 0))), '0a0c24')
    sx, sy = 222, 188 - 69; o += [ebene([hof(120, 120, 'ffc060', .85 + .08 * math.sin(4 * math.pi * k / N)) for k in range(N)], sx + 5 - 60, sy + 38 - 60, 1), ebene(s, sx, sy, 1)]
    flocken = []; r = np.random.default_rng(4); fl = [(r.random(), r.random(), r.integers(1, 3), r.random() * 6.28, r.random() < .3) for _ in range(150)]
    for k in range(48):
        b = leer(W, H)
        for a, c, v, ph, nah in fl:
            yy = int(((c + v * k / 48) % 1) * H); xx = int((a * W + 9 * math.sin(2 * math.pi * k / 48 + ph)) % W); b[yy, xx] = [*hx('ffffff' if nah else 'a8b4e0'), 1]
            if nah and xx + 1 < W: b[yy, xx + 1] = b[yy, xx]
        flocken.append(b)
    o.append(ebene(flocken, tief=1.3, fps=8))
    for e in o: e.pop('m2', None)
    return o


# ------------------------------------------------------------------ Somnar, der Gott der Albtraeume

SNACHT = ['05030f', '0c0820', '181038', '2c1a58', '4c2a80']


def somnar(n=10, w=460, h=250, saat=3):
    """Riesige Gestalt aus Rauch mit Sternen im Mantel, zerbrochener Hoernerkrone und Maske. Gibt Mantel, Kopf, Augen und die beiden Haende zurueck"""
    S = 5; cx = w / 2; x, y = netz(w, h); r = Rauschen(saat); mantel = []; rng = np.random.default_rng(saat); st = [(int(rng.random() * w), int(rng.random() * h), rng.random()) for _ in range(420)]
    for k in range(n):
        T = 2 * math.pi * k / n; a, b = 7 * math.cos(T), 7 * math.sin(T); q = np.clip((y - 62) / (h - 62), 0, 1); br = np.where(y > 58, 20 + 175 * q ** .62, 0); u = np.abs(x - cx)
        z = r(x + a + 300, y * .6 + b + 200, 34, 40, 4); z2 = r(x * 1.0 - a + 900, y + b * 2 + 500, 60, 60, 4); rand = br + (z - .5) * (26 + 90 * q); innen = np.clip((rand - u) / 60, 0, 1)
        an = (u < rand + (raster(h, w) - .5) * 3) & (y > 56 + 10 * z); hell = np.clip(.20 + (z2 - .42) * 1.7 + (1 - innen) ** 3 * .75, 0, 1); o = leer(w, h); o[..., :3] = stufen(hell, SNACHT + ['8a48c8'], .6); o[..., 3] = an
        for sx, sy, c in st:
            if an[sy, sx] and innen[sy, sx] > .25 and (c * 7 + k / n) % 1 > .22: o[sy, sx, :3] = hx('ffffff' if c > .8 else ('b890ff' if c > .4 else '6a50b0'))
        mantel.append(o)
    im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im)
    def v(p, c, spiegel=False): d.polygon([((cx + (-px if spiegel else px)) * S, py * S) for px, py in p], fill='#' + c)
    def horn(p0, p1, p2, dick, c, ende=1.0):
        for t in range(41):
            t = t / 40 * ende; q = [(1 - t) ** 2 * p0[i] + 2 * t * (1 - t) * p1[i] + t * t * p2[i] for i in (0, 1)]; g = dick * (1 - t) ** .8 + .5
            for f, dx, cc in ((1, 0, c[0]), (.62, -.3, c[1]), (.25, -.5, c[2])): d.ellipse([((cx + q[0] + dx * g) - g * f) * S, (q[1] + dx * g * .5 - g * f) * S, ((cx + q[0] + dx * g) + g * f) * S, (q[1] + dx * g * .5 + g * f) * S], fill='#' + cc)
    c = ('1a1034', '3c2664', '7a54a8')
    for m, enden in ((-1, (1, .62, 1, 1)), (1, (1, 1, .45, .8))): # rechts und links verschieden abgebrochen
        for (a, b, e, g), en in zip([((9, 42), (34, 30), (40, -4), 5), ((12, 48), (56, 44), (72, 8), 5.4), ((13, 56), (60, 66), (94, 34), 5), ((4, 36), (12, 16), (14, -14), 4.4)], enden): horn((m * a[0], a[1] + 16), (m * b[0], b[1] + 16), (m * e[0], e[1] + 16), g, c, en)
    # Schultern aus Rauch, Kragen aus Zacken
    for m in (False, True):
        for i in range(5): v([(6 + i * 9, 98 + i * 3), (16 + i * 9, 102 + i * 4), (22 + i * 13, 74 + i * 9)], ('241444', '34205c')[i % 2], m)
    v([(0, 40), (12, 44), (18, 58), (16, 76), (9, 94), (0, 108)], 'b8a4d8'); v([(0, 40), (12, 44), (18, 58), (16, 76), (9, 94), (0, 108)], 'e4d8f4', True)
    v([(6, 42), (12, 44), (18, 58), (16, 76), (9, 94), (0, 108), (7, 88), (11, 70)], '7a64a8'); v([(0, 72), (3.4, 88), (0, 92)], '8a74b4'); v([(0, 72), (2.4, 88), (0, 92)], 'c4b4e0', True)
    for p, e in (([(-3, 41), (-6, 50), (-3.4, 55), (-7, 63), (-6, 63), (-2, 55), (-4.6, 50), (-1.4, 41)], 0), ([(10, 90), (6, 82), (8, 76), (5, 70), (6.4, 70), (9.6, 76), (7.6, 82), (11, 88)], 0)): v(p, '1a1034')
    for m in (False, True): v([(2.6, 70), (13.6, 60.5), (15.4, 63), (12, 71.5), (6, 73.6)], '0a0618', m); v([(5, 97), (3, 104), (5.6, 100)], '4a3478', m)
    v([(-2.6, 52), (0, 46.5), (2.6, 52), (0, 60)], '0a0618'); kopf = kante(lichtrand(klein(im, w, h, 0), 'b878ff', .6), '080414')
    im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im)
    for m in (False, True): v([(4.6, 70), (12.8, 62.4), (13.8, 63.6), (11, 70), (6.6, 72)], 'ff4a5a', m); v([(6.6, 69.6), (12, 64.4), (12.4, 65.4), (10, 69), (7.6, 70.6)], 'ffd0a0', m); v([(8.8, 68.6), (10.2, 66.8), (10.4, 68), (9.4, 69.2)], 'fffbe8', m)
    v([(-1.6, 52), (0, 48.5), (1.6, 52), (0, 57.6)], 'ff4a5a'); v([(-.7, 52), (0, 50), (.7, 52), (0, 56)], 'ffe8c0'); augen = klein(im, w, h, 0)
    klein_auge = leer(w, h); r2 = np.random.default_rng(8)
    for i in range(16): # viele kleine Augen im Mantel
        ex, ey = int(cx + (r2.random() - .5) * 230), int(122 + r2.random() * 95); g = r2.integers(2, 5)
        for dx in range(-g, g + 1):
            for dy in range(-1, 2):
                if abs(dy) <= (1 if abs(dx) < g * .6 else 0): klein_auge[ey + dy + (abs(dx) > g * .7) * -1, min(max(ex + dx, 0), w - 1)] = [*hx('ffe0b0' if abs(dx) < 1 else ('ff5a60' if dy == 0 else '9a2050')), 1]
    haende = []
    for m in (1, -1): # knochige Hand am langen Arm, der aus der Schulter kommt
        ih = Image.new('RGBA', (170 * S, 150 * S)); dh = ImageDraw.Draw(ih)
        def arm(p, dick, cc):
            for (x0, y0, g0), (x1, y1, g1) in zip(p, p[1:]):
                for t in range(25):
                    t /= 24; X, Yy, g = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, (g0 + (g1 - g0) * t) * dick; X += 50; Yy += 30; dh.ellipse([(X - g) * S, (Yy - g) * S, (X + g) * S, (Yy + g) * S], fill='#' + cc)
        for dick, cc, ox in ((1, '1c1238', 0), (.66, '46307a', -.7), (.26, '9a78d0', -1.4)):
            arm([(-40 + ox, 34 + ox, 15), (-8 + ox, -2 + ox, 11), (12 + ox, -10 + ox, 9.5), (24 + ox, -4 + ox, 8), (46 + ox, 24 + ox, 6.5), (56 + ox, 38 + ox, 9)], dick, cc)
            for i, (kx, ky, ex, ey) in enumerate([(40, 48, 32, 68), (50, 50, 46, 82), (61, 50, 62, 86), (71, 47, 77, 80), (77, 38, 90, 60)]): arm([(56 + ox, 38 + ox, 6), (kx + ox, ky + ox, 4.0), ((kx + ex) / 2 + (i - 2) * 1.5 + ox, (ky + ey) / 2 - 3 + ox, 3.3), (ex + ox, ey + ox, .7)], dick, cc)
        o = kante(lichtrand(klein(ih, 170, 150, 0), 'b878ff', .5), '080414'); yy, xx = np.mgrid[:150, :170]; naeh = np.clip((np.hypot(xx - 10, yy - 64) - 4) / 44, 0, 1); o[..., 3] *= naeh > raster(150, 170) * .9 + .05; haende.append(o if m == 1 else o[:, ::-1]) # die Schulter loest sich im Rauch auf
    return dict(mantel=mantel, kopf=kopf, augen=augen, kleine=klein_auge, haende=haende, w=w, h=h, n=n)


def somnar_ebenen(s, x, y, tief, auf=None, hoch=None, haende=True, wach=1):
    """Setzt Somnar mit der Maske auf x, y. auf: Verlauf, wie die Augen aufgehen"""
    ox, oy = x - s['w'] / 2, y - 66; z = 0; o = [ebene(s['mantel'], ox, oy, tief, fps=6, hoch=hoch), ebene(s['kopf'], ox, oy, tief, hoch=hoch)]
    if wach: o += [ebene(s['kleine'], ox, oy, tief, hoch=hoch, klar=[[a + .5, b] for a, b in auf] if auf else None), ebene([hof(130, 90, 'ff4a6a', .55 + .08 * math.sin(2 * math.pi * k / 8), hoch=2) for k in range(8)], x - 65, y - 48, tief, hoch=hoch, klar=auf), ebene(s['augen'], ox, oy, tief, hoch=hoch, klar=auf)]
    return o


def dorf(linie, plaetze, dx=0, brennt=False, gross=1.0, nacht=True, tief=1.0, N=10):
    """Kleine Haeuser mit warmen Fenstern, auf Wunsch in Flammen. Gibt Ebenen zurueck"""
    b = leer(W + 80, H + 20); feuer = []; r = np.random.default_rng(int(sum(plaetze)))
    for i, x in enumerate(plaetze):
        bw, bh, dh = int(r.integers(13, 20) * gross), int(r.integers(8, 11) * gross), int(r.integers(9, 13) * gross); fy = int(linie[int(x + dx)]) + 3; x0 = int(x)
        for yy in range(bh): b[fy - yy, x0:x0 + bw] = [*(hx('2c2244') * (1 if (yy // 2) % 2 else .86)), 1]; b[fy - yy, x0 + int(bw * .66):x0 + bw, :3] *= .7
        for yy in range(dh):
            q = yy / dh; a, e = int(x0 - 2 + q * bw * .42), int(x0 + bw + 2 - q * bw * .42); b[fy - bh - yy, a:e] = [*(hx('4a3058') * (1 if yy % 3 else .8)), 1]; b[fy - bh - yy, a:a + 1, :3] = hx('a07890'); b[fy - bh - yy, int((a + e) / 2 + 2):e, :3] *= .68
        for q in (.2, .55):
            f = x0 + int(bw * q); b[fy - bh + 3:fy - bh + 6, f:f + 3, :3] = hx('ffc860'); b[fy - bh + 4, f, :3] = hx('fff0b0')
        if brennt: feuer.append((x0 + bw / 2, fy - bh - dh * .3, int(bw * 1.1), int((bh + dh) * 1.5), i))
    o = [ebene(b, -dx, 0, tief)]
    for x, y, fw, fh, i in feuer:
        o.append(ebene([hof(fh * 3, fh * 3, 'ff8030', .55 + .08 * math.sin(4 * math.pi * k / N + i)) for k in range(N)], x - dx - fh * 1.5, y - fh * 1.9, tief)); o.append(ebene([flamme(fw, fh, (k + i * 3) % N, N, i + 2) for k in range(N)], x - dx - fw / 2, y - fh + 5, tief, fps=12))
    return o


def turm_mit_feuer(o, x, fuss, hoch, tief, tint, N=12, klar=None, i=0, feuer=1.0, farben=FLAMME, glut='ffb040', bild=None):
    """Haengt Turm, Lichthof und Flamme an. x: Mitte, fuss: Bodenhoehe"""
    t = lichtrand(bild if bild is not None else turm_bild(hoch, False, tint, farben=22), 'ffb878' if farben is FLAMME else 'c890ff', .5); yy = fuss - hoch; fh, fw = max(11, int(hoch * .48 * feuer)), max(8, int(hoch * .28 * feuer)); q = int(hoch * 1.25)
    o.append(ebene([hof(2 * q, 2 * q, glut, .75 + .06 * math.sin(4 * math.pi * k / N + i)) for k in range(N)], x - q, yy + hoch * .28 - q, tief, klar=klar)); o.append(ebene(t, x - t.shape[1] / 2, yy, tief)); o.append(ebene([flamme(fw, fh, (k + i * 5) % N, N, 2 + i, farben) for k in range(N)], x - fw / 2, yy + hoch * .31 - fh, tief, fps=13, klar=klar))


def schneefall(n, saat, farben=('ffffff', 'a8b4e0'), tief=1.3, wind=0, fps=10, K=40):
    r = np.random.default_rng(saat); fl = [(r.random(), r.random(), r.integers(1, 3), r.random() * 6.28, r.random() < .35) for _ in range(n)]; o = []
    for k in range(K):
        b = leer(W, H + 20)
        for a, c, v, ph, nah in fl:
            yy = int(((c + v * k / K) % 1) * (H + 20)); xx = int((a * W + 7 * math.sin(2 * math.pi * k / K + ph) + wind * v * W * k / K) % W); b[yy, xx] = [*hx(farben[0 if nah else 1]), 1]
            if nah: b[yy, (xx + 1) % W] = b[yy, xx]; b[min(yy + 1, H + 19), xx] = b[yy, xx]
        o.append(b)
    return ebene(o, 0, -10, tief, fps=fps)


def alte_nacht():
    """Vor langer Zeit: Ueber einem schlafenden Dorf richtet sich Somnar auf, seine Haende greifen ueber den Kamm"""
    s = somnar(); g = himmel(['06041a', '120a34', '2a1656', '50246c', '8a3a70', 'c8606c'], bis=190); g = sterne(g, 130, 21, .5); g = schein(g, 300, 96, 210, '9a50d0', .55, 1, 6)
    w1 = wolken(71, ['0c0826', '1c1244', '3a2064', '7a3c80'], px=200, py=26, dicht=.46, licht=(0, .9), boden=90, w=W + 60); w2 = wolken(77, ['0a061e', '160e38', '2c1a54', '5a2e70'], px=240, py=30, dicht=.40, licht=(0, .9), boden=46, w=W + 100)
    L1 = kamm(W + 30, 178, 46, 44, .85, 110); L2 = kamm(W + 50, 200, 26, 49, .5, 100); L3 = kamm(W + 80, 214, 14, 41, .3, 130)
    m1 = berge(L1, ['0e0a28', '1a1240', '2e1e5c', '5c3478'], 15, 1, dunst='3a1e58', dunsttief=50, rand='8a50a8', h=H + 40); m2 = tannen(berge(L2, ['0a081e', '140e32', '221848', '3a2458'], 16, 1, dunst='241444', dunsttief=40, h=H + 40), L2, 190, 3, ['080618', '161034', '3a2458'], (5, 12)); m3 = tannen(berge(L3, ['070516', '0e0a24', '1a1236', '2c1c48'], 17, 1, h=H + 40), L3, 70, 8, ['050410', '100c26', '2c1c48'], (12, 24), bis=230)
    m3 = tannen(m3, L3, 70, 9, ['050410', '100c26', '2c1c48'], (12, 24), von=450); steig = [[0, 74], [.3, 74], [4.6, 0]]; auf = [[0, 0], [4.0, 0], [4.2, 1], [4.35, .1], [4.6, 1]]
    greif = [[a, b] for a, b in steig] + [[5.4, 0], [5.8, -16], [6.05, 5], [6.3, 2]]; ha = [ebene(s['haende'][1], 106, 48, .14, hoch=greif), ebene(s['haende'][0], 324, 50, .14, hoch=greif)]
    blitz = leer(); blitz[...] = [*hx('b8a0ff'), 1]
    return [ebene(g, tief=0), ebene(w1, -30, 0, .05, quer=[[0, 0], [10, -18]])] + somnar_ebenen(s, 300, 62, .14, auf, steig) + ha + [ebene(w2, -50, 0, .2, quer=[[0, 0], [10, 30]]), ebene(m1, -15, 0, .22)] + [ebene(m2, -25, 0, .45)] + dorf(L3, [262, 292, 320, 352, 384, 414], 40, tief=.8) + [ebene(m3, -40, 0, .8), ebene(blitz, tief=0, klar=[[0, 0], [3.95, 0], [4.0, .45], [4.1, 0], [4.2, .3], [4.35, 0]])]


def kette(a, b, bauch, farben=('7a4a18', 'f0b040', 'fff0a8'), glied=9):
    """Glied fuer Glied aus Licht"""
    o = leer(); n = int(np.hypot(b[0] - a[0], b[1] - a[1]) / (glied * .72)); im = Image.new('RGBA', (W * 4, H * 4)); d = ImageDraw.Draw(im); at = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + bauch * 4 * t * (1 - t))
    for i in range(n):
        (x0, y0), (x1, y1) = at(i / n), at((i + 1.35) / n)
        for br, c in (((3.4 if i % 2 else 1.6), farben[0]), ((2.4 if i % 2 else 1.1), farben[1]), ((1.2 if i % 2 else .5), farben[2])):
            dx, dy = x1 - x0, y1 - y0; L = math.hypot(dx, dy); nx, ny = -dy / L * br, dx / L * br; q = [(x0 + nx * .5, y0 + ny * .5), (x0 + dx * .2 + nx, y0 + dy * .2 + ny), (x0 + dx * .8 + nx, y0 + dy * .8 + ny), (x1 + nx * .5, y1 + ny * .5), (x1 - nx * .5, y1 - ny * .5), (x0 + dx * .8 - nx, y0 + dy * .8 - ny), (x0 + dx * .2 - nx, y0 + dy * .2 - ny), (x0 - nx * .5, y0 - ny * .5)]
            d.polygon([(u * 4, w * 4) for u, w in q], fill='#' + c)
    return kante(klein(im, W, H, 0), '3a1c20')


def der_bann():
    """Die Voelker schwoeren am Feuer. Lichtketten aus den Tuermen ziehen Somnar in die Tiefe"""
    N = 12; s = somnar(); g = himmel(['0c0a30', '241650', '542868', '9c4470', 'e8785c', 'ffb868'], bis=188); g = sterne(g, 80, 23, .4); g = schein(g, 300, 150, 230, 'ffb050', .5, .7, 6)
    w1 = wolken(81, ['1c1244', '4a2468', '9a4470', 'f08a5c'], px=210, py=22, dicht=.45, licht=(0, .9), boden=90, w=W + 60); L1 = kamm(W + 30, 176, 40, 54, .85, 110); L2 = kamm(W + 50, 196, 22, 59, .5, 100)
    m1 = berge(L1, ['20143c', '38205a', '60346c', 'b0607a'], 15, 1, dunst='8a4468', dunsttief=50, rand='ffb070', h=H + 40); m2 = tannen(berge(L2, ['120c28', '20143e', '38204e', '6a3454'], 16, 1, dunst='38204e', dunsttief=40, h=H + 40), L2, 170, 3, ['0e0a22', '221640', '7a3c54'], (5, 11))
    sink = [[0, 0], [1.6, 0], [1.9, 7], [2.6, 5], [6.6, 128]]; o = [ebene(g, tief=0), ebene(w1, -30, 0, .05, quer=[[0, 0], [8, -14]])] + somnar_ebenen(s, 300, 50, .14, [[0, 1], [4.4, 1], [5.2, 0]], sink)
    tuerme = [(150, 84), (450, 84), (222, 62), (380, 62), (84, 66), (518, 66)]
    for i, (x, hoch) in enumerate(tuerme):
        fuss = L1[int(x + 15)] + 5; ziel = (300 - (-1) ** (i + 1) * (34 + 10 * (i // 2)), 112 + (i // 2) * 15); an = .3 + i * .17
        for hell in (0, 1): o.append(ebene(kette((x, fuss - hoch * .74), ziel, 10 - 14 * hell * 0), 0, 0, .16, klar=[[0, 0], [an, 0], [an + .1, 1], [4.6 + i * .1, 1], [5.6, 0]] if not hell else [[0, 0], [1.5, 0], [1.7, 1], [2.4, 0]]))
    o.append(ebene(m1, -15, 0, .22))
    for i, (x, hoch) in enumerate(tuerme): turm_mit_feuer(o, x, L1[int(x + 15)] + 5, hoch, .22, ('3a1c50', .66), N, i=i)
    o.append(ebene(m2, -25, 0, .4)); kw = W + 120; q = np.arange(kw) + 0.0; n = Rauschen(19); kl = 196 + (n(q, q * 0, 30, 9, 3) - .5) * 9 + np.abs(q - 360) * .03
    boden = berge(kl, ['0c081c', '1a1030', '3a1e3c', '8a4440'], 21, 1, rand='ff9a50', grob=13, h=H + 50); o.append(ebene([hof(300, 170, 'ff9030', .62 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], 150, 96, .9)); o.append(ebene(boden, -60, 0, .9)); o.append(ebene([flamme(40, 58, k, N, 9) for k in range(N)], 280, 148, .9, fps=13))
    def volk(kind, hoch, x, sp=False):
        im = Image.open(f'{VOR}/volk_{kind}_0.png').convert('RGBA'); im = im.crop(im.getbbox()); f = klein(im, max(1, round(im.width * hoch / im.height / 1.1)), hoch, 26, satt=1.05); f[..., :3] = f[..., :3] * [.62, .48, .66] + np.array([.04, .02, .07]); f = lichtrand(lichtrand(f, 'ffa050', .6, (-1 if x > 300 else 1, 0)), 'ffc070', .6); f = f[:, ::-1] if sp else f
        o.append(ebene(kante(np.pad(f, ((1, 1), (1, 1), (0, 0))), '10081a'), x - f.shape[1] / 2, 212 - hoch, 1.15))
    volk('guard', 92, 226); volk('archer', 90, 180); volk('dwarf', 66, 366); volk('wolf', 88, 418); o.append(ebene([funken(W, H, 60, k, 24, 5) for k in range(24)], tief=1.4, fps=12)); return o


def klippe(saat, hoehe, mitte, breit, h=H + 40, farben=('141c44', '26305c', '44507c', '6c74a0'), rand='f4e8f4', nach=.35):
    q = np.arange(W + 120) + 0.0; n = Rauschen(saat); kl = hoehe + np.clip(np.abs(q - 60 - mitte) - breit, 0, 500) ** 1.3 * nach + (n(q, q * 0, 22, 9, 3) - .5) * 7
    return kl, berge(kl, list(farben), saat, 1, schnee=20, schneefarben=['6c7ab4', 'a4acd8', 'e8dcec'], rand=rand, grob=14, h=h)


def nordnacht(saat=91, rot=0.0):
    """Himmel und Berge am Rand der Welt, mit Nordlicht. rot: Brand im Tal"""
    g = himmel(['050820', '0a1236', '142250', '24386c', '48588c', '9088a8'] if not rot else ['050820', '0c1034', '20184a', '4c2450', '94384c', 'e87848'], bis=190); g = sterne(g, 260, saat, .75); x, y = netz(); n = Rauschen(saat)
    if not rot:
        for m, c in ((46, '40d0a0'), (72, '58a0e0')):
            z = m + 16 * np.sin(x / 70 + m) + 26 * (n(x, y * 0, 60, 60, 3) - .5); q = np.where(y < z, np.exp(-(z - y) / 26), np.exp(-(y - z) / 4)) * (.35 + .5 * n(x, y * 0 + 50, 9, 60, 2)); q = np.floor(q * 6 + raster(H, W)) / 6; g[..., :3] += (hx(c) - g[..., :3]) * np.clip(q, 0, 1)[..., None] * .7
    L1 = kamm(W + 30, 160, 62, saat, .9, 100); m1 = berge(L1, ['18244e', '26366a', '405084', '7480a8'] if not rot else ['1c1a40', '30264e', '5c3450', 'b05a4c'], 15, 1, schnee=18, schneefarben=['5a6cac', '8c9cd0', 'd8dcf0'] if not rot else ['5a4470', 'a06470', 'f0a070'], dunst='3c4c80' if not rot else '70304a', dunsttief=60, h=H + 40); return g, m1


def die_wacht():
    """Am Rand der Welt: ein Turm im Schnee, ein einzelner Waechter, unten im Tal die Lichter seines Dorfs"""
    N = 12; g, m1 = nordnacht(); L2 = kamm(W + 50, 204, 18, 95, .4, 110); m2 = tannen(berge(L2, ['101a40', '1c2852', '30406c', '5c6490'], 16, 1, schnee=9, schneefarben=['5a68a4', '8c98c8', 'd0c8dc'], dunst='30406c', dunsttief=40, h=H + 40), L2, 150, 3, ['0c1434', '1a2650', '6474a4'], (6, 13))
    o = [ebene(g, tief=0), ebene(m1, -15, 0, .2), ebene([hof(230, 90, 'ffb050', .5 + .03 * math.sin(2 * math.pi * k / N)) for k in range(N)], 90, 140, .4), ebene(m2, -25, 0, .4)] + dorf(L2, [150, 174, 196, 220, 244], 25, tief=.4)
    kl, k1 = klippe(29, 188, 372, 74); im = turm_bild(170, False, ('2a3466', .30), farben=26); turm_mit_feuer(o, 392, 192, 170, .95, None, N, bild=im, feuer=.78); o.append(ebene(k1, -60, 0, 1)); im = Image.open(f'{VOR}/waechter_0.png').convert('RGBA'); im = im.crop(im.getbbox()); f = klein(im, round(im.width * 74 / im.height / 1.12), 74, 26); f[..., :3] = f[..., :3] * [.8, .74, .95]; f = kante(np.pad(lichtrand(lichtrand(f, 'ffb060', .6, (1, 0)), 'c8d4ff', .4), ((1, 1), (1, 1), (0, 0))), '0a0c24')
    o.append(ebene(f, 306, 190 - 73, 1)); o.append(schneefall(150, 4)); return o


def frostheer(hoch, tint, saat, N=8):
    """Ferne Kolonne mit Fackeln und Speeren"""
    r = np.random.default_rng(saat); b = [leer(W + 100, 60) for _ in range(N)]; x = 4
    bilder = [toenen(horde(a, hoch, (tint, 0)), tint, .78) for a in ('undead', 'orc', 'darkelf')]
    while x < W + 60:
        f = bilder[r.integers(3)]; yy = 58 - f.shape[0] + int(r.integers(-1, 2)); fk = [(x + int(q), yy - 3 + int(r.integers(0, 3))) for q in r.integers(2, max(3, f.shape[1] - 3), 2) if x + q < W + 96]
        for k in range(N):
            setze(b[k], f, x, yy + (k // 2 + x) % 2)
            for fx, fy in fk:
                fy += (k // 2) % 2; b[k][fy:fy + 5, fx] = [*hx('3a2030'), 1]; b[k][fy - 1, fx - 1:fx + 2] = [*hx('ff7030'), 1]; b[k][fy - 2, fx] = [*hx('fff0b0'), 1]; b[k][fy - 3 - k % 2, fx] = [*hx('ffa040'), 1]
        x += int(f.shape[1] * .92)
    return b


def das_tal():
    """Ein Heer kommt ueber das Eis, das Dorf brennt. Der Waechter steht am Feuer und darf nicht fort"""
    N = 12; g, m1 = nordnacht(97, 1.0); L2 = kamm(W + 50, 200, 14, 95, .4, 110); m2 = tannen(berge(L2, ['140c28', '28163a', '50263e', '984a40'], 16, 1, schnee=9, schneefarben=['5a3a5c', '9a5458', 'ffa060'], dunst='50263e', dunsttief=40, h=H + 40), L2, 110, 3, ['100a22', '28163a', 'b05a40'], (6, 13), von=290)
    o = [ebene(g, tief=0), ebene(m1, -15, 0, .2), ebene([hof(420, 200, 'ff7030', .62 + .07 * math.sin(4 * math.pi * k / N)) for k in range(N)], 0, 70, .4), *[ebene(frostheer(h1, c1, sa), -40, y1, .32, fps=5, quer=[[0, -v1], [7, v1]]) for h1, c1, sa, y1, v1 in ((11, '4a2440', 3, 128, 12), (14, '34183a', 5, 134, 18), (18, '1c1030', 8, 142, 28))], ebene(m2, -25, 0, .4)] + dorf(L2, [96, 126, 150, 176, 204, 232], 25, brennt=True, tief=.4, gross=1.15)
    o += [ebene([wolken(103, ['1a0e24', '34182e', '6a2c34', 'c05a38'], px=90, py=46, dicht=.5, licht=(0, .9), boden=120, schub=0)], 0, 0, .3, quer=[[0, -20], [7, 24]], hoch=[[0, 10], [7, -14]], klar=[[0, .75], [7, .9]])]
    kl, k1 = klippe(29, 188, 388, 74, farben=('120e2a', '241c44', '4a3058', '945058'), rand='ffc890'); im = turm_bild(170, False, ('2c1c44', .35), farben=26); turm_mit_feuer(o, 412, 192, 170, .95, None, N, bild=im, feuer=.78); o.append(ebene(k1, -60, 0, 1)); im = Image.open(f'{VOR}/waechter_0.png').convert('RGBA'); im = im.crop(im.getbbox()); f = klein(im, round(im.width * 74 / im.height / 1.12), 74, 26); f[..., :3] = f[..., :3] * [.62, .5, .72]; f = f[:, ::-1]; f = kante(np.pad(lichtrand(lichtrand(f, 'ff9040', .8, (-1, 0)), 'ffa860', .5), ((1, 1), (1, 1), (0, 0))), '0a0618')
    o.append(ebene(f, 316, 190 - 73, 1)); o += [schneefall(90, 6, ('ffd0a0', 'a06070')), ebene([funken(W, H, 90, k, 24, 5, wind=60) for k in range(24)], tief=1.2, fps=12)]; return o


def waechter_nah():
    """Sein Gesicht im Schein des Brands"""
    N = 12; g, m1 = nordnacht(97, 1.0); f = figur(f'{VOR}/waechter_vorn_0.png', 236, 48, '0c0818', satt=1.05); dunkel = f.copy(); dunkel[..., :3] = dunkel[..., :3] * [.62, .56, .86]; fl = []
    warm = lichtrand(f, 'ff9a48', .7, (-1, 0)); warm[..., :3] = np.clip(warm[..., :3] * [1.05, .84, .74], 0, 1)
    return [ebene(g, tief=0), ebene(m1, -15, 30, .1), ebene([hof(460, 300, 'ff7030', .6 + .08 * math.sin(4 * math.pi * k / N)) for k in range(N)], -90, 0, .1), ebene(f, 182, -8, 1), ebene(dunkel, 182, -8, 1), ebene(warm, 182, -8, 1, klar=[[0, .9], [.3, .6], [.5, .95], [.9, .55], [1.2, .85], [1.6, .6], [1.9, .95], [2.3, .5], [2.7, .8], [3.2, .25], [4.2, .05]]), schneefall(130, 8, ('ffe0c0', 'b08090'), 1.5), ebene([funken(W, H, 60, k, 24, 6, wind=70) for k in range(24)], tief=1.3, fps=12, klar=[[0, 1], [2.6, 1], [3.6, 0]])]


def die_feste():
    """Er loescht das Feuer. Dann waechst die Festung aus dem Fels rund um den Turm"""
    N = 12; g, m1 = nordnacht(111); g2 = himmel(['06041a', '140a38', '32185c', '642878', 'a83c88'], bis=190); g2 = sterne(g2, 120, 3, .5); g2 = schein(g2, 300, 120, 200, 'b050ff', .45, 1, 6); w1 = wolken(121, ['0c0626', '1e1046', '401c6c', '8a3ca0'], px=190, py=30, dicht=.55, licht=(0, .9), boden=110, w=W + 80)
    m1b = berge(kamm(W + 30, 160, 62, 111, .9, 100), ['120a30', '22144a', '402468', '7a3c90'], 15, 1, schnee=14, schneefarben=['3c2a70', '6a48a0', 'b080d8'], dunst='32185c', dunsttief=60, h=H + 40); um = [[0, 0], [1.6, 0], [3.0, 1]]; o = [ebene(g, tief=0), ebene(m1, -15, 0, .2), ebene(g2, tief=0, klar=um), ebene(m1b, -15, 0, .2, klar=um), ebene(w1, -40, 0, .12, quer=[[0, 0], [7, -40]], klar=um)]
    hh = 208; vor = {n: Image.open(f'{VOR}/{n}_0.png').convert('RGBA') for n in ('burg_hinten', 'burg_vorn', 'burg_turm')}; px, py = 300 - hh / 2, -8; hinten = lichtrand(klein(vor['burg_hinten'], hh, hh, 30, satt=.8, heller=.62), 'c070ff', .6, (-1, 0)); vorn = lichtrand(klein(vor['burg_vorn'], hh, hh, 26, satt=.8, heller=.5), 'c070ff', .6); t = lichtrand(klein(vor['burg_turm'], hh, hh, 26, satt=.6, heller=.8), 'c8d0ff', .4)
    a = t[..., 3] > .5; ys = np.where(a.any(1))[0]; ty, tb = ys[0], ys[-1]; th = tb - ty; fuss = 188; py = fuss - tb # Turmfuss auf der Klippe
    o.append(ebene([hof(220, 220, 'c050ff', .75 + .08 * math.sin(4 * math.pi * k / N)) for k in range(N)], 190, py + ty + 40 - 110, 1, klar=[[0, 0], [1.2, 0], [1.8, 1]]))
    o.append(ebene(kante(hinten, '0a0420'), px, py, 1, hoch=[[0, 190], [2.2, 190], [2.4, 150], [2.55, 150], [3.0, 84], [3.15, 84], [3.6, 30], [3.75, 30], [4.1, 0]], quer=[[0, 0]] + [[2.2 + i * .07, (-1) ** i * 1.0] for i in range(27)] + [[4.12, 0]]))
    o.append(ebene([hof(200, 200, 'ffa840', .8 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], 200, py + ty + 40 - 100, 1, klar=[[0, 1], [1.1, 1], [1.7, 0]])); o.append(ebene(kante(t, '0c0a24'), px, py, 1)); fl = (40, 62); o.append(ebene([flamme(*fl, k, N, 5) for k in range(N)], 300 - 20, py + ty + th * .34 - 62, 1, fps=13, klar=[[0, 1], [.7, 1], [.8, .3], [.9, 1], [1.2, .2], [1.3, .9], [1.6, 0]]))
    o.append(ebene([flamme(44, 72, k, N, 6, KALT) for k in range(N)], 300 - 22, py + ty + th * .34 - 72, 1, fps=13, klar=[[0, 0], [.75, 0], [.8, .8], [.9, .1], [1.2, .8], [1.3, .2], [1.6, 1]]))
    o.append(ebene(kante(vorn, '0a0420'), px, py, 1, hoch=[[0, 130], [2.5, 130], [2.7, 90], [2.85, 90], [3.3, 40], [3.45, 40], [3.9, 0]])); kl, k1 = klippe(29, 186, 300, 96, farben=('0c0a26', '1a143c', '34245c', '6a4488'), rand='c8a8f0'); o.append(ebene(k1, -60, 0, 1))
    staub = [wolken(131, ['2a2048', '4a386c', '8068a0'], px=70, py=26, dicht=.45 + .1 * (k % 2), licht=(0, -.8), decke=168, boden=212, schub=k * 9) for k in range(6)]; o.append(ebene(staub, 0, 6, 1.1, fps=7, klar=[[0, 0], [2.2, 0], [2.4, .85], [4.0, .85], [4.8, 0]])); o.append(schneefall(150, 9, ('ffffff', '9a90d0'))); return o


def das_auge():
    """Tief unter der Festung geht ein Auge auf"""
    n = 14; x, y = netz(); cx, cy = 300, 108; r = Rauschen(6); stein = r(x, y, 40, 26, 5); ad = np.abs(r(x + 300, y, 60, 40, 4) - .5); B = []
    for k in range(n):
        auf = min(max((k - 1) / 7, 0), 1); auf = auf * auf * (3 - 2 * auf); hoehe = 66 * auf; u = np.clip(np.abs(x - cx) / 148, 0, 1); lid_o = cy - hoehe * (1 - u ** 2.1); lid_u = cy + hoehe * .82 * (1 - u ** 1.7); innen = (y > lid_o) & (y < lid_u) & (u < 1); blick = [0, 0, 0, 0, 0, 0, 0, 0, 0, -14, -14, -14, 9, 9][k]
        d = np.hypot(x - cx - blick, (y - cy)); w = np.arctan2(y - cy, x - cx - blick); fa = r.eins(w * 9 + 40, d / 16, 256, 16); fa2 = r.eins(w * 26 + 80, d / 40, 256, 16)
        hell = np.clip(.20 + (stein - .45) * 1.3, 0, .55); nah = np.exp(-np.clip(np.minimum(np.abs(y - lid_o), np.abs(y - lid_u)), 0, 99) / 11) * auf * (1 - u ** 4); hell = hell + nah * .45; falte = np.exp(-np.abs(((y - lid_o) / 12) % 1.0 - .5) * 9) * (y < lid_o) * np.clip(1 - (lid_o - y) / 60, 0, 1) * (1 - u ** 3); hell -= falte * .16
        o = leer(); o[..., :3] = stufen(np.clip(hell, 0, 1), ['040210', '0c0620', '1c0e38', '3a1850', '78285c', 'd84858'], .7); o[..., 3] = 1; m = (ad < .012) & ~innen; o[m, :3] = o[m, :3] * .3 + hx('ff4a5a') * .7 * (.35 + .65 * auf)
        weiss = stufen(np.clip(.35 + fa2 * .4 - d / 400, 0, 1), ['1a0418', '4a0c28', '8a1c34', 'c04038'], .6); iris = stufen(np.clip(1.1 - d / 62 + (fa - .5) * .7 + (fa2 - .5) * .4, 0, 1), ['5a0c1c', 'a81c28', 'f04a30', 'ff9a40', 'ffe080', 'fff8d8'], .5); o[innen, :3] = np.where((d < 60)[..., None], iris, weiss)[innen]; o[innen & (d >= 57) & (d < 61), :3] = hx('2a0410')
        pup = (np.abs(x - cx - blick) < (11 - 5 * min(k / 9, 1)) * np.sqrt(np.clip(1 - ((y - cy) / 54) ** 2, 0, 1))); o[innen & pup, :3] = hx('08020c'); gl = innen & (np.hypot((x - cx - blick + 24), (y - cy + 26) * 1.2) < 6); o[gl, :3] = hx('fffaf0'); sch = innen & (y - lid_o < 9); o[sch, :3] *= .45; B.append(o)
    ko = kamm(W + 100, 34, 0, 3); zo = np.arange(W + 100) + 0.0; n2 = Rauschen(33); decke = 14 + 60 * np.abs(2 * n2.eins(zo / 34, zo * 0, 256, 16) - 1) ** 2 * (.3 + np.abs(zo - 350) / 350); v = berge(H - decke, ['040210', '0a0618', '140c28', '241640'], 5, 1, rand='4a1c44')[::-1]; boden = berge(H - 6 - 50 * np.abs(2 * n2.eins(zo / 40 + 30, zo * 0, 256, 16) - 1) ** 2 * (.3 + np.abs(zo - 350) / 330), ['040210', '0a0618', '140c28', '241640'], 6, 1, rand='6a2440')
    st = [funken(W, H, 70, k, 24, 15, farben=('ff6a50', '8a3050', 'ffb070'), wind=0) for k in range(24)]; gl = [hof(560, 320, 'ff3a4a', .30 + .06 * math.sin(4 * math.pi * k / 8)) for k in range(8)]
    return [ebene(B, tief=.4, fps=7, einmal=True), ebene(gl, 20, -50, .4, klar=[[0, 0], [.4, 0], [1.2, 1]]), ebene(v, -50, 0, 1.2, quer=[[0, 0]] + [[.2 + i * .06, (-1) ** i * 1.4] for i in range(20)] + [[1.5, 0]]), ebene(boden, -50, 0, 1.3), ebene(st, tief=1.5, fps=12)]


def horde(art, hoch, tint, spiegel=False):
    im = Image.open(f'{VOR}/horde_{art}_0.png').convert('RGBA'); im = im.crop(im.getbbox()); f = klein(im, round(im.width * hoch / im.height), hoch, 22, heller=1.1); f = f[:, ::-1] if spiegel else f; return toenen(kante(np.pad(lichtrand(f, 'd070ff', .55), ((1, 1), (1, 1), (0, 0))), '0a0418'), *tint)


def vharoth_bild():
    """Vharoth ruft die Verratenen. Hinter ihm waechst Somnars Schatten in die Wolken"""
    N = 12; s = somnar(); g = himmel(['06031a', '14083a', '34125c', '6c2074', 'b83a78', 'f0706c'], bis=196); g = sterne(g, 70, 27, .35); g = schein(g, 300, 140, 220, 'd050b0', .5, .9, 6); w1 = wolken(141, ['0c0626', '1e1046', '4a1c6c', 'b04490'], px=190, py=26, dicht=.52, licht=(0, .9), boden=100, w=W + 80); w2 = wolken(147, ['0a0420', '180c3a', '34145a', '7a2c80'], px=230, py=34, dicht=.42, licht=(0, .9), boden=60, w=W + 100)
    schatten = dict(s); schatten['mantel'] = [toenen(f, '2a1050', .45) for f in s['mantel']]; schatten['kopf'] = toenen(s['kopf'], '3a1860', .50); o = [ebene(g, tief=0), ebene(w1, -40, 0, .06, quer=[[0, 0], [8, -30]])] + somnar_ebenen(schatten, 352, 56, .12, [[0, 0], [3.2, 0], [3.6, 1]], [[0, 26], [7, 0]]) + [ebene(w2, -50, 0, .18, quer=[[0, 0], [8, 34]])]
    bl = leer(); bl[...] = [*hx('d8b0ff'), 1]
    def blitz(x0, saat):
        b = leer(); r = np.random.default_rng(saat); im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im); p = [(x0, -4)]
        while p[-1][1] < 150: p.append((p[-1][0] + r.integers(-13, 14), p[-1][1] + r.integers(7, 17)))
        d.line(p, fill='#a060ff', width=3); d.line(p, fill='#fff4ff', width=1); q = p[len(p) // 3]; z = [q]
        for _ in range(5): z.append((z[-1][0] + (1 if x0 < 300 else -1) * r.integers(5, 14), z[-1][1] + r.integers(4, 12)))
        d.line(z, fill='#c090ff', width=1); return np.asarray(im, float) / 255
    for x0, t0, sa in ((112, 1.1, 3), (490, 3.2, 5), (196, 5.3, 8)): o.append(ebene(bl, tief=0, klar=[[0, 0], [t0, 0], [t0 + .04, .4], [t0 + .14, .05], [t0 + .2, .3], [t0 + .4, 0]])); o.append(ebene(blitz(x0, sa), 0, 0, .1, klar=[[0, 0], [t0, 0], [t0 + .02, 1], [t0 + .22, 1], [t0 + .34, 0]]))
    r = np.random.default_rng(7)
    for j, (yy, hoch, tint, tief) in enumerate([(178, 30, ('4a1c64', .55), .5), (190, 42, ('34145a', .34), .66), (212, 58, ('1c0c3c', .10), .85)]):
        reihe = leer(W + 100, H + 40); x = -30 + j * 17
        while x < W + 90:
            art = ['orc', 'undead', 'darkelf', 'goblin', 'imp', 'ogre'][(j * 3 + r.integers(6)) % 6]; f = horde(art, int(hoch * (1.35 if art == 'ogre' else 1)), tint, r.random() < .5); setze(reihe, f, x, yy - f.shape[0] * .75 + r.integers(-1, 2)); x += f.shape[1] * .82
        for x in range(20 + j * 39, W + 60, 124): 
            if not 230 < x < 420: o.append(ebene([toenen(fahne(int(hoch * 1.9), k, N, ['3a1040', '6a1c58', 'a83070'], ph=x), *tint) for k in range(N)], x - 50, yy - hoch * 1.7, tief, fps=10))
        o.append(ebene(reihe, -50, 0, tief))
    im = Image.open(f'{VOR}/vharoth_0.png').convert('RGBA'); f = klein(im, 228, 266, 40, satt=1.0, heller=1.15); f = kante(lichtrand(lichtrand(f, 'ff80c0', .6, (-1, 0)), 'd890ff', .6), '08031a'); kl, k1 = klippe(29, 199, 256, 62, farben=('08041a', '140a30', '2c1650', '5c2c78'), rand='d070ff'); o.append(ebene([hof(260, 230, 'b040e0', .5 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], 122, 10, 1)); o.append(ebene(k1, -60, 0, 1)); o.append(ebene(f, 133, -26, 1)); o.append(ebene([klingenfeuer(228, 300, (32, 95), (21, 42), k, N, 6, 13, farben=KALT, wind=(.4, -1)) for k in range(N)], 133, -60, 1, fps=13))
    o.append(ebene([funken(W, H, 80, k, 24, 5, farben=('d070ff', 'ff70c0', '8a40d0'), wind=20) for k in range(24)], tief=1.4, fps=12)); return o


def erloschen():
    """Turm um Turm wird dunkel, Doerfer brennen, die Horde zieht durchs Land"""
    N = 12; s = somnar(); g = himmel(['06051c', '100c36', '241a54', '4c2a66', '8c3c60', 'd86048'], bis=186); g = sterne(g, 110, 37, .5); w1 = wolken(151, ['0c0a28', '1c1444', '3a2058', '8a3c5c'], px=220, py=24, dicht=.50, licht=(0, .9), boden=96, w=W + 60)
    dunkel = dict(s); dunkel['mantel'] = [toenen(f, '1c1040', .5) for f in s['mantel']]; dunkel['kopf'] = toenen(s['kopf'], '2a1650', .62); L1 = kamm(W + 30, 164, 40, 64, .85, 110); L2 = kamm(W + 50, 184, 24, 69, .5, 100); L3 = kamm(W + 80, 204, 14, 61, .3, 130)
    m1 = berge(L1, ['161034', '261a4a', '44285c', '8a4664'], 15, 1, dunst='4c2850', dunsttief=50, rand='b0586a', h=H + 40); m2 = tannen(berge(L2, ['100c28', '1c143c', '34204c', '6a3450'], 16, 1, dunst='34183c', dunsttief=40, h=H + 40), L2, 170, 3, ['0c0920', '1c143c', '6a3450'], (5, 12)); m3 = berge(L3, ['0a0718', '140e28', '241638', '44243c'], 17, 1, rand='7a3440', h=H + 40)
    o = [ebene(g, tief=0), ebene(w1, -30, 0, .05, quer=[[0, 0], [8, -20]])] + somnar_ebenen(dunkel, 300, 74, .1, [[0, 0], [5.2, 0], [5.5, 1]], [[0, 70], [1, 70], [6.6, 0]]) + [ebene(m1, -15, 0, .22)]
    for i, (x, hoch, t0) in enumerate([(98, 40, 3.6), (178, 46, 2.7), (252, 42, 4.3), (352, 44, 1.9), (432, 48, 3.2), (512, 42, 1.2)]): turm_mit_feuer(o, x, L1[int(x + 15)] + 5, hoch, .22, ('2a1c50', .62), N, [[0, 1], [t0, 1], [t0 + .1, .3], [t0 + .18, .8], [t0 + .4, 0]], i)
    o.append(ebene(m2, -25, 0, .4)); o += dorf(L2, [120, 146, 172], 25, brennt=True, tief=.4) + dorf(L2, [396, 424, 450], 25, brennt=True, tief=.4); turm_mit_feuer(o, 300, L2[325] + 7, 86, .42, ('201644', .55), N, [[0, 1], [5.0, 1], [5.1, .3], [5.2, .9], [5.3, .3], [5.45, .7], [5.7, 0]], 8); o.append(ebene(m3, -40, 0, .7)); r = np.random.default_rng(9)
    for j, (yy, hoch, tief, v) in enumerate([(204, 32, .8, 26), (222, 50, 1.0, 44)]):
        reihe = leer(W + 200, H + 50); x = -40 + j * 30
        while x < W + 180:
            art = ['orc', 'goblin', 'undead', 'darkelf', 'imp', 'ogre'][(j * 2 + r.integers(6)) % 6]; f = horde(art, int(hoch * (1.35 if art == 'ogre' else 1)), ('0c0720', .62 - j * .06)); f = lichtrand(f, 'ff7050', .5); setze(reihe, f, x, yy - f.shape[0] * .82 + r.integers(-1, 2)); x += f.shape[1] * .9
        o.append(ebene(reihe, -100, 0, tief, quer=[[0, -v], [7.5, v]], hoch=[[i * .22, (i % 2) * 1.2] for i in range(36)]))
    o.append(ebene([funken(W, H, 90, k, 24, 5, wind=50) for k in range(24)], tief=1.3, fps=12)); return o


def feste_bild(hh=150):
    """Die fertige Festung aus den Vorlagen, mit dem Turm in der Mitte. Gibt Bild und Feuerstelle zurueck"""
    teil = lambda n, a, l, k: lichtrand(klein(Image.open(f'{VOR}/{n}_0.png').convert('RGBA'), hh, hh, 28, satt=.8, heller=a), l, .6, k)
    o = kante(teil('burg_hinten', .62, 'c070ff', (-1, 0)), '0a0420'); t = teil('burg_turm', .8, 'c8d0ff', (0, -1)); a = t[..., 3] > .5; y = np.where(a.any(1))[0]; o = ueber(o, kante(t, '0c0a24')); return ueber(o, kante(teil('burg_vorn', .5, 'c070ff', (0, -1)), '0a0420')), y[0] + (y[-1] - y[0]) * .33, y[-1]


def ausbruch():
    """Kapitel 9: Alle Feuer sind aus. Somnar richtet sich hinter der Feste auf und greift nach den Mauern"""
    N = 12; s = somnar(); g = himmel(['06031a', '14083a', '3a1258', '7a2068', 'c83c60', 'ff7a58'], bis=192); g = sterne(g, 60, 33, .3); g = schein(g, 300, 120, 230, 'ff5070', .5, .9, 6); w1 = wolken(161, ['0c0626', '221048', '5a1c64', 'd04c70'], px=190, py=28, dicht=.54, licht=(0, .9), boden=100, w=W + 80)
    L1 = kamm(W + 30, 168, 50, 71, .9, 100); m1 = berge(L1, ['120a30', '22144a', '402468', '8a3c70'], 15, 1, schnee=14, schneefarben=['3c2a70', '6a48a0', 'd080b0'], dunst='4a1c58', dunsttief=60, h=H + 40); f, fy, fuss = feste_bild(); py = 192 - fuss; kl, k1 = klippe(29, 190, 300, 84, farben=('0c0a26', '1a143c', '34245c', '6a4488'), rand='e8a0d0')
    steig = [[0, 96], [2.6, 4], [3.0, 0]]; greif = steig + [[3.3, -16], [3.6, 5], [3.8, 0]]; auf = [[0, 0], [1.9, 0], [2.0, 1], [2.1, .1], [2.3, 1]]; bl = leer(); bl[...] = [*hx('ffb0c0'), 1]; beben = [[0, 0]] + [[.3 + i * .07, (-1) ** i * 1.2] for i in range(36)] + [[3.0, 0]]
    o = [ebene(g, tief=0), ebene(w1, -40, 0, .06, quer=[[0, 0], [8, -34]])] + somnar_ebenen(s, 300, 58, .14, auf, steig) + [ebene(s['haende'][1], 106, 44, .14, hoch=greif), ebene(s['haende'][0], 324, 46, .14, hoch=greif)] + [ebene(m1, -15, 0, .2), ebene(bl, tief=0, klar=[[0, 0], [1.9, 0], [1.95, .5], [2.1, 0], [2.2, .3], [2.4, 0]]), ebene([hof(180, 180, 'c050ff', .7 + .08 * math.sin(4 * math.pi * k / N)) for k in range(N)], 210, py + fy - 90, 1), ebene(f, 300 - f.shape[1] / 2, py, 1, quer=beben), ebene([flamme(30, 48, k, N, 6, KALT) for k in range(N)], 285, py + fy - 48, 1, fps=13)]
    o += [ebene(k1, -60, 0, 1.05, quer=beben), schneefall(150, 9, ('ffffff', 'c090c0')), ebene([funken(W, H, 80, k, 24, 5, farben=('ff70a0', 'd070ff', 'ffb070')) for k in range(24)], tief=1.3, fps=12)]; return o


def gebannt():
    """Kapitel 9: Vier Eide brennen wieder. Goldene Ketten ziehen Somnar zurueck in die Tiefe"""
    N = 12; s = somnar(); g = himmel(['0a0a30', '20205c', '50387c', 'a05880', 'f08c60', 'ffc878'], bis=192); g = sterne(g, 90, 33, .4); g = schein(g, 300, 160, 240, 'ffc060', .55, .7, 6); w1 = wolken(161, ['20184a', '54306c', 'a85878', 'ffa868'], px=190, py=24, dicht=.46, licht=(0, .9), boden=100, w=W + 80); L1 = kamm(W + 30, 168, 50, 71, .9, 100)
    m1 = berge(L1, ['2a2458', '44386c', '6c4c80', 'c07c84'], 15, 1, schnee=16, schneefarben=['5c5090', 'a07ca8', 'ffd0a8'], dunst='a05878', dunsttief=60, h=H + 40); f, fy, fuss = feste_bild(); py = 192 - fuss; kl, k1 = klippe(29, 190, 300, 104, farben=('141434', '26244c', '483c6c', '8a6488'), rand='ffe0b0'); f = toenen(f, '6a4470', .18)
    o = [ebene(g, tief=0), ebene(w1, -40, 0, .06, quer=[[0, 0], [8, -20]])] + somnar_ebenen(s, 300, 56, .14, [[0, 1], [2.6, 1], [3.6, 0]], [[0, 0], [.9, 0], [1.2, 7], [1.8, 5], [5.0, 124]])
    feuer = [(196, 184), (404, 184), (150, 196), (450, 196)]
    K = []
    for i, (x, y) in enumerate(feuer):
        ziel = (300 - (-1) ** (i + 1) * (40 + 8 * (i // 2)), 104 + (i // 2) * 18); an = .15 + i * .2; K.append(ebene(kette((x, y - 14), ziel, -8), 0, 0, 1, klar=[[0, 0], [an, 0], [an + .1, 1], [3.6, 1], [4.6, 0]]))
    o += [ebene(m1, -15, 0, .2), ebene(f, 300 - f.shape[1] / 2, py, 1), ebene([flamme(30, 48, k, N, 6, KALT) for k in range(N)], 285, py + fy - 48, 1, fps=13, klar=[[0, 1], [3.8, 1], [4.4, .35]]), *K, ebene(k1, -60, 0, 1.05)]
    for i, (x, y) in enumerate(feuer): o += [ebene([hof(110, 110, 'ffb040', .8 + .06 * math.sin(4 * math.pi * k / N + i)) for k in range(N)], x - 55, y - 72, 1.05), ebene([flamme(24, 40, (k + 5 * i) % N, N, 3 + i) for k in range(N)], x - 12, y - 38 + 4, 1.05, fps=13)]
    return o + [schneefall(110, 9, ('ffffff', 'ffd8b0')), ebene([funken(W, H, 80, k, 24, 5) for k in range(24)], tief=1.3, fps=12)]


def heimsuchung():
    """Kapitel 9: Somnar beugt sich ueber ein brennendes Dorf. Vorn ruft ein Maedchen nach seinem Vater, der nicht zu ihm durchkommt"""
    N = 12; s = somnar(); g = himmel(['0a0318', '260a34', '5a1840', 'a83040', 'f06038', 'ffb060'], bis=196); g = schein(g, 300, 170, 240, 'ff7040', .6, .8, 6); w1 = wolken(181, ['14081e', '34102e', '6c1e38', 'd05038'], px=170, py=30, dicht=.56, licht=(0, .9), boden=110, w=W + 80)
    L1 = kamm(W + 30, 186, 22, 73, .7, 100); m1 = berge(L1, ['1a0a24', '30122e', '561e34', 'a84038'], 15, 1, dunst='7a2838', dunsttief=50, rand='ff9050', h=H + 40); L2 = kamm(W + 50, 208, 8, 95, .3, 110); m2 = berge(L2, ['0e0616', '1c0c20', '34142a', '6a2830'], 16, 1, rand='ffa060', h=H + 40)
    o = [ebene(g, tief=0), ebene(w1, -40, 0, .06, quer=[[0, 0], [8, -34]])] + somnar_ebenen(s, 300, 60, .14, [[0, 1]], [[0, -14], [6, 6]]) + [ebene(s['haende'][1], 106, 46, .14, hoch=[[0, -34], [1.6, -30], [2.0, 10], [2.2, 4], [6, 10]]), ebene(s['haende'][0], 324, 48, .14, hoch=[[0, -34], [2.8, -30], [3.2, 10], [3.4, 4], [6, 10]]), ebene(m1, -15, 0, .22), ebene([hof(520, 200, 'ff7030', .6 + .08 * math.sin(4 * math.pi * k / N)) for k in range(N)], 40, 90, .4), ebene(m2, -25, 0, .6)] + dorf(L2, [120, 160, 204, 250, 356, 404, 450, 492], 25, brennt=True, gross=1.5, tief=.6)
    def mensch(kind):
        S = 6; w, h = 60, 90; im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im); P = lambda l, c: d.polygon([(x * S, y * S) for x, y in l], fill='#' + c); R = lambda x, y, r, c: d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill='#' + c)
        if kind: # Rueckenansicht, einen Arm ausgestreckt, zwei Zoepfe
            P([(26, 78), (30, 78), (30, 89), (25, 89)], '2a1428'); P([(33, 78), (37, 78), (38, 89), (33, 89)], '2a1428'); P([(27, 55), (36, 55), (43, 80), (20, 80)], '6a2840'); P([(32, 55), (36, 55), (43, 80), (35, 80)], '8a3c48'); P([(34, 56), (37, 58), (52, 50), (51, 47)], '7a3444'); R(53, 48, 2.2, 'd89070'); P([(27, 56), (24, 58), (19, 70), (22, 71)], '5a2038'); R(20, 71, 2, 'b87060')
            R(31, 45, 8.6, '3a1c22'); R(33, 43, 6, '5a2c28'); P([(24, 48), (27, 50), (23, 62), (20, 61)], '3a1c22'); P([(36, 49), (39, 47), (42, 60), (39, 61)], '4a2426'); R(22, 57, 1.6, 'ffc060'); R(40, 57, 1.6, 'ffc060')
        else: # der Vater, faellt auf die Knie und streckt die Hand aus
            P([(24, 60), (40, 60), (44, 88), (20, 88)], '241020'); P([(23, 34), (39, 32), (42, 64), (22, 64)], '3a1a2c'); P([(24, 36), (22, 42), (4, 46), (4, 42)], '3a1a2c'); R(4, 44, 2.6, 'c07860'); R(30, 26, 6.6, '2a141c'); P([(38, 36), (42, 38), (46, 56), (42, 57)], '30162a')
        return im
    vater = kante(lichtrand(klein(mensch(False), 34, 50, 0), 'ffb060', .7), '0a0410'); maedchen = kante(lichtrand(np.pad(klein(mensch(True), 66, 98, 0), ((1, 1), (1, 1), (0, 0))), 'ffb060', .7, (1, 0)), '0a0410')
    o += [ebene(vater, 352, 152, .85), ebene([flamme(44, 50, k, N, 9) for k in range(N)], 296, 160, .9, fps=12), ebene([flamme(34, 36, (k + 4) % N, N, 4) for k in range(N)], 330, 174, .9, fps=12), ebene([flamme(30, 28, (k + 7) % N, N, 6) for k in range(N)], 384, 182, .9, fps=12)]; kl, k1 = klippe(47, 204, 250, 330, farben=('0a0412', '180a1c', '301426', '5a2430'), rand='ffa060')
    o += [ebene(k1, -60, 0, 1), ebene(maedchen, 222, 112, 1, hoch=[[0, 0]] + [[.8 + i * .16, -1.0 * (i % 2)] for i in range(24)])]
    return o + [ebene([funken(W, H, 130, k, 24, 5, wind=40) for k in range(24)], tief=1.3, fps=12)]


def opfer():
    """Kapitel 9: Vharoth springt vom Turm auf Somnar zu. Seine Glefe brennt wieder golden und zerschlaegt die Maske"""
    N = 12; s = somnar(); g = himmel(['06031a', '1c0a3a', '4a1650', '8a2c5c', 'e0683c', 'ffc060'], bis=196); g = schein(g, 300, 120, 240, 'ff9050', .5, .9, 6); w1 = wolken(161, ['14082a', '34124a', '6c2458', 'f07048'], px=190, py=28, dicht=.5, licht=(0, .9), boden=100, w=W + 80); L1 = kamm(W + 30, 190, 24, 71, .8, 100); m1 = berge(L1, ['120a30', '28143e', '4a2050', 'a04858'], 15, 1, schnee=14, schneefarben=['4a2c60', '8a4c78', 'ffb090'], dunst='6a2c50', dunsttief=60, h=H + 40)
    T0 = 2.6; ruck = [[0, 0], [T0, 0], [T0 + .08, -7], [T0 + .3, 4], [T0 + .7, 10], [7, 26]]
    o = [ebene(g, tief=0), ebene(w1, -40, 0, .06, quer=[[0, 0], [8, -34]])] + somnar_ebenen(s, 300, 72, .3, [[0, 1], [T0, 1], [T0 + .1, .2], [T0 + .3, .9], [T0 + .5, .2], [7, .25]], ruck) + [ebene(s['haende'][1], 106, 58, .3, hoch=[[0, 0], [T0, 0], [T0 + .3, -26], [7, 20]]), ebene(s['haende'][0], 324, 60, .3, hoch=[[0, 0], [T0, 0], [T0 + .4, -26], [7, 20]])]
    im = Image.new('RGBA', (90 * 4, 110 * 4)); d = ImageDraw.Draw(im); Q = lambda l, f, b: d.line([(x * 4, y * 4) for x, y in l], fill='#' + f, width=b) # Risse aus Licht, Mitte 45,50
    for l in ([(45, 50), (38, 36), (42, 24), (36, 10)], [(45, 50), (56, 40), (58, 28)], [(45, 50), (34, 58), (30, 70)], [(45, 50), (50, 66), (46, 80), (49, 92)], [(45, 50), (60, 56), (64, 66)]): Q(l, 'ff9a30', 12); Q(l, 'fff4c0', 6)
    spalt = [[0, 0], [T0, 0], [T0 + .05, 1]]; o += [ebene([hof(230, 230, 'ffc050', .75 + .1 * math.sin(4 * math.pi * k / N)) for k in range(N)], 185, -42, .3, klar=spalt, hoch=ruck), ebene(klein(im, 90, 110, 0), 255, 24, .3, klar=spalt, hoch=ruck), ebene(m1, -15, 0, .4)]
    # Er selbst, mit wehendem Umhang und der Glefe im Anschlag
    F = 200; b = leer(F, F); gl = Image.open(f'{VOR}/sturm_glefe_0.png').convert('RGBA'); gl = gl.crop(gl.getbbox()); gl = gl.crop((0, 0, gl.width, int(gl.height * .92))); gl = gl.resize((round(gl.width * 112 * 4 / gl.height), 112 * 4), Image.LANCZOS).rotate(-38, expand=True, resample=Image.BICUBIC); gg = kante(np.pad(klein(gl, gl.width // 4, gl.height // 4, 16), ((1, 1), (1, 1), (0, 0))), '0c0818')
    im = Image.open(f'{VOR}/sturm_hueter_0.png').convert('RGBA'); im = im.crop(im.getbbox()).rotate(-24, expand=True, resample=Image.BICUBIC); im = im.crop(im.getbbox()); hh = 100; w = kante(np.pad(lichtrand(klein(im, round(im.width * hh / im.height), hh, 34), 'ffd080', .7, (1, 0)), ((1, 1), (1, 1), (0, 0))), '0c0818'); setze(b, w, 92 - w.shape[1] // 2, 78); mx, my = 124, 112; setze(b, gg, mx - gg.shape[1] // 2, my - gg.shape[0] // 2)
    r = np.array([math.sin(math.radians(38)), -math.cos(math.radians(38))]); a1, b1 = np.array([mx, my]) + r * 28, np.array([mx, my]) + r * 60; fe = [klingenfeuer(F, F, tuple(a1), tuple(b1), k, N, 7, 12, wind=(.1, -1)) for k in range(N)]
    # Glefenspitze b1 trifft bei T0 die Maske (300, 74)
    ex, ey = 300 - b1[0], 78 - b1[1]; qx = [[0, -190], [.7, -170], [T0, 0], [7, 0]]; hy = [[0, 110], [.7, 96], [1.5, 34], [T0, 0], [T0 + .3, 5], [7, 30]]; o += [ebene([hof(200, 200, 'ffb040', .6 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], ex + b1[0] - 100, ey + b1[1] - 100, 1, quer=qx, hoch=hy), ebene(b, ex, ey, 1, quer=qx, hoch=hy), ebene(fe, ex, ey, 1, fps=14, quer=qx, hoch=hy)]
    bl = leer(); bl[...] = [*hx('fff0c0'), 1]; o.append(ebene(bl, tief=0, klar=[[0, 0], [T0 - .02, 0], [T0, .9], [T0 + .5, 0], [5.6, 0], [6.8, .8]]))
    return o + [ebene([funken(W, H, 130, k, 24, 5, wind=30) for k in range(24)], tief=1.3, fps=12)]


EINSTELLUNGEN = {'heimsuchung': heimsuchung, 'opfer': opfer, 'der_sturm': der_sturm, 'letzter_turm': letzter_turm, 'ausbruch': ausbruch, 'gebannt': gebannt, 'alte_nacht': alte_nacht, 'der_bann': der_bann, 'die_wacht': die_wacht, 'das_tal': das_tal, 'waechter_nah': waechter_nah, 'die_feste': die_feste, 'das_auge': das_auge, 'vharoth': vharoth_bild, 'erloschen': erloschen, 'ende_wache': ende_wache, 'ende_allein': ende_allein, 'tarin_nah': tarin_nah, 'tarin_held': tarin_held, 'tarin_fern': tarin_fern}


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
