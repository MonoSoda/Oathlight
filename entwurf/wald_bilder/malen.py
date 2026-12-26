"""Malt die Pflanzen fuer den Alten Wald als kleine Pixelbilder, ganz aus Rechnung, nichts abgepaust.
Jede Pflanze hat drei Schichten hintereinander (hinten, Mitte, vorn), damit beim Heranfahren Tiefe entsteht.
Rot = Helligkeit in Stufen, Gruen = 1 Holz, 0 Laub, Alpha = da. Die Farben mischt der Shader (Winter, Herbst, Tanne).
python3 malen.py <Ausgabe.png>   Ein Feld ist 128 x 128, unten Mitte steht der Fuss."""
import sys, numpy as np
from PIL import Image
F = 128; STEPS = 8
LEAF = [[(0,0),(1,0),(0,1)], [(0,0),(1,0),(1,1),(2,1)], [(0,0),(0,1),(1,1)], [(0,0),(1,0),(2,0),(1,1)], [(0,0),(-1,1),(0,1),(1,1)]]
class Bild:
    def __init__(s, seed): s.v = np.zeros((F, F)); s.w = np.zeros((F, F)); s.a = np.zeros((F, F)); s.r = np.random.default_rng(seed)
    def dot(s, x, y, v, wood=0):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < F and 0 <= y < F: s.v[y, x] = np.clip(v, 0, 1); s.w[y, x] = wood; s.a[y, x] = 1
    def limb(s, p, q, r0, r1, light=0., gnarl=1.):
        n = int(max(abs(q[0]-p[0]), abs(q[1]-p[1])) * 1.5) + 2; w = s.r.normal(0, 1, 4) * gnarl
        for i in range(n):
            t = i / (n-1); x = p[0] + (q[0]-p[0])*t + np.sin(t*5+w[0])*w[1]*.8; y = p[1] + (q[1]-p[1])*t; r = r0 + (r1-r0)*t
            for k in np.arange(-r, r+.5, 1):
                side = k / max(r, .6); bark = .16 * (np.sin(y*.9 + k*2.2 + w[2]*3) > .35)
                s.dot(x+k, y, .46 - .30*side - bark + light, 1)
    def clump(s, cx, cy, r, base, flat=.78, tight=1.):
        """Laubbueschel: erst dunkler Grund, dann Blaetter von unten rechts nach oben links immer heller"""
        n = int(r*r*2.3*tight); a = s.r.random(n)*2*np.pi; d = np.sqrt(s.r.random(n))*r*(1+.16*np.sin(a*5+s.r.random()*6))
        pts = np.stack([np.cos(a)*d, np.sin(a)*d*flat], 1); lit = (-pts[:,0]*.45 - pts[:,1]/flat*.89)/r
        for i in np.argsort(lit + s.r.normal(0, .16, n)):
            v = base + .30*lit[i] + s.r.normal(0, .035)
            if lit[i] > .55 and s.r.random() < .35: v += .14
            for dx, dy in LEAF[s.r.integers(len(LEAF))]: s.dot(cx+pts[i,0]+dx, cy+pts[i,1]+dy, v - .10*(dy > 0))
    def rim(s): # dunkle Kante unten rechts, trennt vom Boden
        a = s.a > 0; e = a & ~(np.roll(a, -1, 0) & np.roll(a, -1, 1)); s.v[e] *= .55
    def rgba(s):
        o = np.zeros((F, F, 4), 'uint8'); o[..., 0] = np.round(s.v*(STEPS-1))/(STEPS-1)*255; o[..., 1] = s.w*255; o[..., 3] = s.a*255; return o
def eiche(seed, wide, tall, trunk, holes=.0):
    b, m, f = Bild(seed), Bild(seed+1), Bild(seed+2); r = np.random.default_rng(seed); g = (64, 122); top = 122 - trunk
    for k in range(7): # Wurzeln
        x = r.uniform(-11, 11); m.limb((64+x*.25, 117), (64+x, 122+r.uniform(-1, 3)), 1.6, .5, -.08)
    m.limb(g, (64+r.uniform(-3, 3), top), 3.6, 2.4); tips = []
    for k in range(7):
        a = np.pi*(.14+.72*k/6)+r.normal(0, .08); l = tall*r.uniform(.40, .66); q = (64+np.cos(a)*l*wide/tall*1.05, top-np.sin(a)*l*.85)
        m.limb((64, top+r.uniform(0, 7)), q, 1.9, .6); tips.append(q)
    n = 26
    for k in range(n):
        a = k*2.39996; d = np.sqrt((k+.5)/n); x = 64+np.cos(a)*d*wide*.86; y = top-tall*.46+np.sin(a)*d*tall*.50
        if r.random() < holes and d > .3: continue
        up = (top-y)/tall; size = r.uniform(7.5, 11.5)*(1.08-.30*d)
        base = .20+.46*up-.13*(x-64)/wide
        (b if np.sin(a) > .35 or k % 4 == 0 else (m if k % 2 else f)).clump(x, y, size, base-(.14 if np.sin(a) > .35 else 0)+(.05 if k % 2 == 0 else 0))
    for q in tips: f.clump(q[0], q[1]-3, r.uniform(6, 9), .30+.40*(top-q[1])/tall)
    for x in (b, m, f): x.rim()
    return b, m, f
def tanne(seed, wide, tall):
    b, m, f = Bild(seed), Bild(seed+1), Bild(seed+2); r = np.random.default_rng(seed)
    m.limb((64, 122), (64, 122-tall*.94), 2.8, .7)
    for k in range(5): x = r.uniform(-8, 8); m.limb((64, 118), (64+x, 123), 1.3, .5, -.08)
    rows = 17
    for t in range(rows):
        u = t/(rows-1); y = 122-tall*(.17+.80*u); w = wide*(1-u)**.86+2
        for s in (b, m, f):
            for side in (-1, 1):
                l = w*r.uniform(.72, 1.05)*(1. if s is not f else .62)
                for i in range(int(l*1.5)):
                    p = i/(l*1.5); x = 64+side*l*p; yy = y+l*.44*p**1.3+r.normal(0, .5)
                    for h in range(int(r.integers(3, 7)*(1.15-.5*p))+1): # haengende Nadeln
                        s.dot(x+r.integers(-1, 2), yy+h, .34+.30*u-.10*side*p-.105*h+(.16 if h == 0 else 0)+r.normal(0, .03)-(.13 if s is b else 0))
    for x in (b, m, f): x.rim()
    return b, m, f
def busch(seed, wide, tall):
    b, m, f = Bild(seed), Bild(seed+1), Bild(seed+2); r = np.random.default_rng(seed)
    for k in range(9): x = r.uniform(-wide*.7, wide*.7); m.limb((64+x*.75, 122+r.uniform(-3, 1)), (64+x, 122-tall*.6), 1.0, .5, -.05, .6)
    for k in range(17):
        a = k*2.39996; d = np.sqrt((k+.5)/17); x = 64+np.cos(a)*d*wide; y = 122-tall*.62+np.sin(a)*d*tall*.42; up = (122-y)/tall
        (b if k % 3 == 0 else (m if k % 3 == 1 else f)).clump(x, y, r.uniform(5, 8), .10+.52*up-.10*(x-64)/wide)
    for x in (b, m, f): x.rim()
    return b, m, f
def schilf(seed, wide, tall, many):
    """Hohe Halme mit Blaettern, die wie Aehren schraeg nach oben stehen, zwei Punkte breit"""
    out = [Bild(seed+i) for i in range(3)]; r = np.random.default_rng(seed)
    for k in range(many):
        s = out[k % 3]; x = 64+(k-(many-1)/2)/many*wide*2+r.normal(0, 1.2); h = tall*r.uniform(.62, 1); bend = r.normal(0, .10)+(x-64)/wide*.16; n = int(h); shade = r.uniform(-.08, .08)-(.10 if k % 3 == 0 else 0)
        for i in range(n):
            t = i/n; px = x+bend*h*t**1.7; py = 121-i+(k % 3-1)*2; v = .16+.60*t+shade
            s.dot(px, py, v+.10); s.dot(px+1, py, v-.12)
            if i % 5 == (k % 5) and t > .16:
                l = int(4+5*np.sin(np.pi*min(1, t*1.05))); d = 1 if (i//5) % 2 else -1
                for q in range(1, l):
                    yy = py-q*.95; s.dot(px+d*q*.75, yy, v+.16-.02*q); s.dot(px+d*q*.75, yy+1, v-.02)
    return out
def farn(seed):
    out = [Bild(seed+i) for i in range(3)]; r = np.random.default_rng(seed)
    for k in range(11):
        s = out[k % 3]; a = np.pi*(.06+.88*k/10)+r.normal(0, .06); l = r.uniform(17, 25)
        for i in range(int(l)):
            t = i/l; x = 64+np.cos(a)*i; y = 121-np.sin(a)*i*.95+9*t*t
            s.dot(x, y, .30+.30*t)
            for q in range(1, int(5*(1-t))+2): s.dot(x-q*np.sin(a)*.8, y-q*.55, .42+.34*t-.05*q); s.dot(x+q*np.sin(a)*.8, y+q*.55, .24+.22*t-.03*q)
    return out
def halme(seed):
    out = [Bild(seed+i) for i in range(3)]; r = np.random.default_rng(seed)
    for k in range(9):
        x = 64+(k-4)*2.6; h = r.uniform(7, 14)*(1-.05*abs(k-4)); bend = (k-4)*.10
        for i in range(int(h)): s = out[1]; s.dot(x+bend*i*i/h, 121-i, .30+.62*i/h)
    return out
FELDER = [tanne(10, 27, 112), tanne(20, 23, 98), eiche(31, 44, 78, 40), eiche(47, 38, 70, 46, .10), eiche(58, 52, 84, 36), eiche(63, 40, 66, 52, .16),
          busch(70, 30, 44), busch(80, 23, 34), schilf(90, 21, 56, 12), schilf(95, 11, 40, 7), farn(100), halme(110)]
if __name__ == '__main__':
    o = np.zeros((F*3, F*len(FELDER), 4), 'uint8')
    for x, l in enumerate(FELDER):
        for y, b in enumerate(l): o[y*F:(y+1)*F, x*F:(x+1)*F] = b.rgba()
    Image.fromarray(o).save(sys.argv[1])
