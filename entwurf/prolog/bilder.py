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


def held_ruecken(k, n, w=300, h=230, fuss=(170, 200)):
    """Tarin von hinten, von Hand gezeichnet: lange Beine, breite Schultern, Schwert steil nach oben. Gibt Umhang, Koerper und Klinge (a, b) zurueck"""
    S = 6; im = Image.new('RGBA', (w * S, h * S)); d = ImageDraw.Draw(im); X, Y = fuss; T = 2 * math.pi * k / n; at = math.sin(T) * .35 # Atem
    def P(p): return [((X + x) * S, (Y + y - (at if y < -46 else 0)) * S) for x, y in p]
    def v(p, c): d.polygon(P(p), fill='#' + c)
    stahl, hell, licht, blau, blau2, gold, leder, rot, dunkel = '4a3c68', '7c6690', 'e8a888', '1c1c50', '34357c', 'c07c30', '3a1c28', '7a1c30', '1a1030'
    # Beine: Stand breit, das Gewicht auf dem rechten Bein
    for m, ausw in ((-1, 1.0), (1, 1.15)):
        a = lambda p: [(m * x * (ausw if y > -30 else 1), y) for x, y in p]
        v(a([(1.0, -48), (8.6, -48), (9.6, -34), (8.8, -25), (4.2, -25), (2.2, -34)]), blau); v(a([(6.2, -47), (8.6, -48), (9.6, -34), (8.8, -25), (7.2, -25)]), blau2)
        v(a([(4.0, -26), (9.0, -26), (10.2, -18), (9.0, -6), (5.4, -6), (4.2, -17)]), stahl); v(a([(7.6, -26), (9.0, -26), (10.2, -18), (9.0, -6), (7.8, -6), (8.8, -17)]), hell)
        v(a([(3.8, -28), (9.4, -28), (9.8, -24.5), (3.6, -24.5)]), gold); v(a([(5.2, -7), (9.2, -7), (11.6, -1.5), (11.6, .6), (4.8, .6)]), stahl); v(a([(8.0, -7), (9.2, -7), (11.6, -1.5), (11.6, .6), (9.6, .6)]), hell)
    # Rock aus Streifen, Guertel, Rumpf
    for i in range(7):
        x0 = -9.4 + i * 2.69; f = 1.22; v([(x0, -56), (x0 + 2.75, -56), ((x0 + 2.75) * f, -41 + abs(i - 3) * .5), ((x0 + 1.3) * f, -38.5 + abs(i - 3) * .5), (x0 * f, -41 + abs(i - 3) * .5)], (rot, stahl)[i % 2] if i < 5 else ('b03038', licht)[i % 2])
    v([(-9.6, -59), (9.6, -59), (9.6, -55), (-9.6, -55)], leder); v([(-9.6, -57.6), (9.6, -57.6), (9.6, -56.6), (-9.6, -56.6)], gold)
    v([(-9.0, -59), (9.0, -59), (13.2, -76), (11.5, -82), (-11.5, -82), (-13.2, -76)], stahl); v([(5.4, -59), (9.0, -59), (13.2, -76), (11.5, -82), (8.0, -82), (8.6, -74)], hell)
    v([(-.5, -59), (.5, -59), (.6, -80), (-.6, -80)], dunkel)
    # linker Arm, Faust an der Seite
    v([(-11, -81), (-16.6, -78), (-19.4, -68), (-15.4, -66.6), (-11.6, -73)], blau); v([(-19.6, -69), (-15.2, -67.4), (-14.8, -56), (-18.6, -55.6)], stahl); v([(-19.9, -69.6), (-15.0, -68), (-15.2, -66), (-20, -67.4)], gold); v([(-18.8, -56), (-14.6, -56.4), (-14.4, -51), (-18.4, -50.4)], leder)
    # rechter Arm hoch, Schwert darueber
    v([(10.0, -83), (16.8, -78), (21.4, -90), (16.4, -93)], blau2); v([(16.0, -92), (21.8, -90), (22.6, -104), (18.4, -105)], hell); v([(19.8, -91), (21.8, -90), (22.6, -104), (21.0, -104.4)], licht); v([(15.6, -91), (22.2, -88.8), (22.4, -91.4), (16, -93.6)], gold); v([(18.0, -104.6), (23.0, -104.4), (23.2, -110), (18.2, -110)], leder)
    v([(19.8, -103), (21.2, -103), (21.4, -100.4), (19.8, -100.4)], gold); v([(14.6, -111), (27.0, -111), (28.2, -113.4), (13.6, -113.4)], gold); v([(18.2, -113), (23.4, -113), (22.8, -152), (20.8, -157), (18.8, -152)], 'ffe8b0')
    # Schulterplatten
    v([(-9, -84.5), (-15, -83.5), (-18.4, -78), (-17, -74), (-12, -78)], stahl); v([(-17.6, -76), (-17, -73.4), (-11.4, -77), (-12, -78.6)], gold)
    v([(8.6, -85.5), (15.4, -86), (20.4, -82), (19.8, -76), (13, -77.5)], hell); v([(14, -85.8), (15.4, -86), (20.4, -82), (19.8, -76), (17.6, -77)], licht); v([(12.6, -79), (19.9, -77.6), (19.8, -75.2), (12.6, -76.8)], gold)
    # Hals, Tuch, Kopf leicht zur Klinge gewandt
    v([(-4.4, -82), (4.4, -82), (5.6, -86.5), (-5.6, -86.5)], '9a2434'); v([(1, -82), (4.4, -82), (5.6, -86.5), (2, -86.5)], 'd84a40'); v([(-2.8, -86), (3, -86), (3, -89), (-2.8, -89)], 'a0604c')
    v([(-5.6, -96), (-6.0, -91.5), (-4.6, -88), (-3.4, -90), (-2.2, -86.6), (-.6, -89.4), (1.2, -86.8), (2.4, -89.4), (3.9, -87.6), (5.4, -92), (5.6, -97), (3.6, -101.6), (0, -103), (-3.8, -101.4)], '1c1024')
    v([(4.0, -95), (6.4, -94), (6.0, -90.4), (4.4, -89)], 'e08c60'); v([(1.6, -102), (3.6, -101.6), (5.6, -97), (5.4, -93.6), (4.0, -96)], '4a2c48')
    for i in range(6): x = -5.8 + i * 2.1; v([(x, -97.4 - .6 * math.sin(i)), (x + 1.9, -97.8), (x + 1.7, -101.6 - 1.2 * math.sin((i + .5) / 6 * math.pi))], ('b87028', 'ffcf50')[i > 3])
    v([(-6, -98.4), (6, -98.4), (6, -96.6), (-6, -96.6)], 'c07c30'); v([(2.5, -98.4), (6, -98.4), (6, -96.6), (2.5, -96.6)], 'ffcf50')
    koerper = lichtrand(klein(im, w, h, 0), 'ffcc80', .75, (1, 0)); koerper = kante(koerper, '180a20')
    farben = ['300a22', '4c1028', '74182e', 'a82834', 'd84840', 'ff8a54']; gold2 = ['5c3018', '9a6020', 'e0a038', 'ffdc78']
    um = kante(tuch(w, h, [(X + 9, Y - 83 - at), (X - 9.5, Y - 60 - at)], (-1, .30), 88, farben, k, n, 4.2, 7, gold2, 7, weiter=1.25, sack=.16), '180a20')
    return um, koerper, (X + 20.8, Y - 113 - at), (X + 20.8, Y - 155 - at)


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
        for wer, x, hoch, tiefer in [('ysmeth', 190, 98, 10), ('rauna', 254, 86, 2), ('sileth', 224, 88, 9), ('urshka', 402, 102, 6), ('odrun', 341, 68, 3), ('pikk', 366, 56, 13)]:
            f = gefaehrte(wer, hoch); fuss = f.shape[1] / 2; e = ebene(f, x - fuss, hoehe + 1 + tiefer - f.shape[0], 1); e['wer'] = wer; helden.append(e)
    B = [held_ruecken(k, N) for k in range(N)]; fx, fy = 300 - 172, hoehe - 199.5
    a, b = B[0][2], B[0][3]; F = [klingenfeuer(300, 230, B[k][2], B[k][3], k, N, 4, 9, wind=(-.25, -1)) for k in range(N)]
    o += [ebene(k1, -60, 0, 1), ebene([hof(170, 170, 'ffb040', .85 + .06 * math.sin(4 * math.pi * k / N)) for k in range(N)], fx + b[0] - 85, fy + b[1] - 62, 1), ebene([x[0] for x in B], fx, fy, 1, fps=11), *helden, ebene([x[1] for x in B], fx, fy, 1, fps=11), ebene(F, fx, fy, 1, fps=14),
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


EINSTELLUNGEN = {'ende_wache': ende_wache, 'ende_allein': ende_allein, 'tarin_nah': tarin_nah, 'tarin_held': tarin_held, 'tarin_fern': tarin_fern}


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
