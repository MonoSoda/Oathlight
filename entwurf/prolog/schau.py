"""Zeigt Augenblicke des Prologs wie im Spiel: schau.py <Ziel.jpg> [Seitenverhaeltnis] name:sek[:blickx,blicky] ..."""
import sys, json, os
import numpy as np
from PIL import Image
Z = os.environ.get('ZIEL', '') and os.environ['ZIEL'] + '/' or os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../oathlight/art/prolog/'); W, H, VW, VH = 600, 220, 520, 200


def wert(k, t):
    if t <= k[0][0]: return k[0][1]
    for (a, u), (b, v) in zip(k, k[1:]):
        if t <= b: return u + (v - u) * (t - a) / max(b - a, 1e-6)
    return k[-1][1]


def augenblick(name, t, blick=(300, 110), seite=2.7, mal=2):
    ph = max(seite / VW, 1 / VH); vw, vh = seite / ph, 1 / ph; o = Image.new('RGBA', (int(vw * mal), int(vh * mal)), (0, 0, 0, 255))
    for e in json.load(open(Z + name + '.json')):
        a = Image.open(Z + e['bild']).convert('RGBA'); n = e['zahl']; f = int(t * e['fps'])
        if e.get('hin'): f = f % max(2 * n - 2, 1); f = f if f < n else 2 * n - 2 - f
        elif e.get('einmal'): f = min(f, n - 1)
        else: f %= n
        kl = wert(e['klar'], t) if 'klar' in e else 1
        if kl <= 0: continue
        c = a.crop((f % e['spalten'] * e['w'], f // e['spalten'] * e['h'], (f % e['spalten'] + 1) * e['w'], (f // e['spalten'] + 1) * e['h'])).resize((e['w'] * mal, e['h'] * mal), 0)
        if kl < 1: c.putalpha(c.getchannel('A').point(lambda v: int(v * kl)))
        x = e['x'] - 300 - (blick[0] - 300) * e['tief'] + vw / 2 + (wert(e['quer'], t) if 'quer' in e else 0); y = e['y'] - 110 - (blick[1] - 110) * e['tief'] + vh / 2 + (wert(e['hoch'], t) if 'hoch' in e else 0)
        s = Image.new('RGBA', o.size); s.paste(c, (round(x * mal), round(y * mal))); o = Image.alpha_composite(o, s)
    return o.convert('RGB')


def sanft(u): u = min(max(u, 0), 1); return u * u * (3 - 2 * u)


def szene(film, i, t, seite=2.4, mal=2):
    """Augenblick t der Szene i nach dem Schnittplan film.json"""
    e = [x for x in film[i] if x['ab'] <= t][-1]; u = sanft((t - e['ab'] - e.get('warte', 0)) / e['fahrt']); a, b = e['von'], e['bis']
    return augenblick(e['bild'], t - e['ab'], (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u), seite, mal)


if __name__ == '__main__' and sys.argv[1] == 'film': # schau.py film <Ziel.mp4> <Szene> <Sekunden>
    import subprocess
    from concurrent.futures import ProcessPoolExecutor
    film = json.load(open(Z + 'film.json')); i = int(sys.argv[3]); n = int(float(sys.argv[4]) * 15)
    with ProcessPoolExecutor(4) as x: fs = list(x.map(szene, [film] * n, [i] * n, [k / 15 for k in range(n)], chunksize=8))
    w, h = fs[0].size; w, h = w // 2 * 2, h // 2 * 2; p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{w}x{h}', '-r', '15', '-i', '-', '-c:v', 'libx264', '-crf', '17', '-pix_fmt', 'yuv420p', sys.argv[2]], stdin=subprocess.PIPE)
    for f in fs: p.stdin.write(f.crop((0, 0, w, h)).tobytes())
    p.stdin.close(); p.wait()
elif __name__ == '__main__':
    a = sys.argv[2:]; s = 2.7
    if ':' not in a[0]: s = float(a.pop(0))
    b = []
    for k in a:
        k = k.split(':'); b.append(augenblick(k[0], float(k[1]), tuple(map(float, k[2].split(','))) if len(k) > 2 else (300, 110), s, 3 if len(a) < 3 else 2))
    sp = 1 if len(b) < 3 else 2; w, h = b[0].size; o = Image.new('RGB', (w * sp, h * -(-len(b) // sp)))
    for i, f in enumerate(b): o.paste(f, (i % sp * w, i // sp * h))
    o.save(sys.argv[1], quality=92)
