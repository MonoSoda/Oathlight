"""Symbole fuer den Alten Wald: grobe Bildpunkte, gedeckte Farben, dunkler Grund, Kupferrand.
python3 malen.py <Ordner mit den Koepfen aus koepfe.gd> <oathlight/icons> <Ausgabe>"""
import sys, os, glob
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt, binary_dilation, gaussian_filter
RAW, ICONS, OUT = sys.argv[1:4]
hexa = lambda s: np.array([int(s[i:i+2], 16) for i in (0, 2, 4)], float)
PAL = np.array([hexa(c) for c in '''0b090a 17110f 251a15 38261c 4f3524 6b4830 8a6040 a97c52 c79a69 dcbd8c efe0bb
1b211a 2a3523 3d4a2b 55612f 727a3c 98994f 16232a 22363f 31505a 4a6f76 709394 9fb9b0
3a1613 5c211a 83301f a94a28 cb6b32 e29145 f0bd62 2a2530 443c4c 625a68 8b8488 b5b0a6 5a2f45 7d4a5c'''.split()])
BAY = np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]) / 16.0 - 0.47
LAB = lambda c: np.stack([0.30*c[...,0]+0.59*c[...,1]+0.11*c[...,2], 0.75*(c[...,0]-c[...,1]), 0.55*(c[...,2]-0.5*(c[...,0]+c[...,1]))], -1)

def snap(rgb, dither=9.0):
    h, w = rgb.shape[:2]
    c = rgb + np.tile(BAY, (h//4+1, w//4+1))[:h, :w, None] * dither
    d = ((LAB(c)[:, :, None] - LAB(PAL)[None, None]) ** 2).sum(-1)
    return PAL[d.argmin(-1)]

def aged(rgb, keep=0.62):
    g = (rgb * [0.30, 0.59, 0.11]).sum(-1, keepdims=True)
    return np.clip((g + (rgb - g) * keep) * [1.0, 0.93, 0.82], 0, 255)

def moss(rgb):
    """Leuchtendes Gruen wird zu Moos, sonst rutscht es ins Tuerkise"""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    sel = (g > r * 1.25) & (g > b * 1.2)
    return np.where(sel[..., None], np.stack([g * 0.66, g * 0.78, g * 0.34], -1), rgb)

def small(img, n):
    a = np.asarray(img.convert('RGBA').resize((n, n), Image.BOX), float)
    # Farbe ohne den durchsichtigen Rand
    b = np.asarray(img.convert('RGBa').resize((n, n), Image.BOX), float)
    al = a[..., 3] / 255
    return np.where(al[..., None] > 0.02, b[..., :3] / np.maximum(al, 0.02)[..., None], 0), al > 0.45

N = 48
yy, xx = np.mgrid[0:N, 0:N]
def shape(m):
    """Feld mit gestuften Ecken, m Punkte vom Rand"""
    r = np.ones((N, N), bool)
    r[:m] = r[N-m:] = False; r[:, :m] = r[:, N-m:] = False
    d = np.minimum(xx, N-1-xx) + np.minimum(yy, N-1-yy)
    return r & (d >= 5 + m)

def tile(rgb, mask, tone, seed):
    rng = np.random.default_rng(seed)
    blot = gaussian_filter(rng.random((N, N)), 3.0); blot = (blot - blot.min()) / np.ptp(blot)
    glow = np.clip(1 - np.hypot(xx - 16, yy - 13) / 36, 0, 1)
    c = hexa(tone)[None, None] * (0.24 + 0.78 * glow[..., None]) * (0.80 + 0.36 * blot[..., None])
    c = snap(c, 16)
    edge = binary_dilation(mask, iterations=1) & ~mask
    c[edge] = PAL[0]
    c[mask] = rgb[mask]
    img = np.zeros((N, N, 4)); img[..., :3] = c
    img[..., 3] = 255 * shape(0)
    img[shape(0) & ~shape(1)] = [*PAL[0], 255]
    rim = shape(1) & ~shape(3)
    lit = (xx + yy) < N - 2
    img[rim, :3] = np.where(lit[rim][:, None], hexa('b9794f'), hexa('6b3f2c'))
    img[(shape(1) & ~shape(2)) & lit, :3] = hexa('dfa273')
    img[shape(3) & ~shape(4), :3] = PAL[0]
    return img

def save(img, name, k):
    im = Image.fromarray(img.clip(0, 255).astype('uint8'), 'RGBA')
    os.makedirs(os.path.dirname(f'{OUT}/{name}') or '.', exist_ok=True)
    im.resize((im.width*k, im.height*k), 0).save(f'{OUT}/{name}.png')

TONE = dict(archer='5d6b38', captain='7a3426', cat='2f5a5c', dwarf='8a5228', engineer='6f5236', guard='34566e', hare='8a6f34', healer='74404c', herald='9a7434',
    hunter='66692e', officer='6f5a30', reviver='3f6448', rider='44607c', spear='3f6a78', wolf='5b5c60', merrowin='2f5a50', odrun='84421f', qarrith='64283c', rauna='44606c',
    sileth='4a6b38', urshka='70422c', vharoth='46405a', ysmeth='50466e')
BOX = dict(captain=(86,8,226), archer=(96,26,222), hunter=(88,16,226), cat=(100,8,216), dwarf=(56,-14,290), engineer=(34,-8,290), guard=(56,16,280), hare=(76,-6,250),
    healer=(56,34,340), reviver=(56,34,340), rider=(56,16,270), herald=(56,16,270), merrowin=(78,8,262), odrun=(66,0,270), officer=(46,28,310), qarrith=(56,-8,262), rauna=(88,8,250),
    sileth=(90,-4,224), spear=(66,6,256), urshka=(66,0,272), vharoth=(26,-10,340), wolf=(76,8,254), ysmeth=(56,8,290)) # Ausschnitt: links, oben, Kante
for f in sorted(glob.glob(RAW + '/*.png')):
    k = os.path.basename(f)[:-4]
    im = Image.open(f).convert('RGBA')
    x, y, s = BOX.get(k, (30, 0, 330))
    rgb, m = small(im.crop((x, y, x+s, y+s)), N)
    rgb = aged(moss(rgb), 0.70)
    if k == "vharoth":
        rgb = rgb * 1.5 + 14
    # Pinsel: Licht von links oben, unten im Schatten
    rgb = rgb * (1.12 - 0.42 * (yy / N) ** 1.6)[..., None]
    rgb = np.clip((rgb - 96) * 1.18 + 100, 0, 255)
    save(tile(snap(rgb), m, TONE[k], len(k) * 7 + ord(k[0])), k, 4)
for k in ('ballista', 'barricade', 'catapult', 'pit', 'ram', 'spikes', 'tent', 'tower', 'raze'):
    im = Image.open(f'{ICONS}/{k}.png').convert('RGBA')
    b = im.getbbox(); s = int(max(b[2]-b[0], b[3]-b[1]) * 1.24); cx, cy = (b[0]+b[2])//2, (b[1]+b[3])//2
    rgb, m = small(im.crop((cx-s//2, cy-s//2, cx-s//2+s, cy-s//2+s)), N)
    # blaue Daecher werden zu altem Leinen in Rostrot
    blue = (rgb[..., 2] > rgb[..., 0] * 1.35) & (rgb[..., 2] > 90)
    g = rgb.mean(-1, keepdims=True)
    rgb = np.where(blue[..., None], g * np.array([1.05, 0.46, 0.32]) * 1.05, rgb)
    save(tile(snap(aged(moss(rgb), 0.66) * 1.05), m, '4c4336', ord(k[0])), k, 4)

# Zeichen auf den Knoepfen: Knochen, Kupfer, Eisen und altes Rot, plastisch gemalt
M = 32
qy, qx = np.mgrid[0:M, 0:M]
def ramp(cs, v):
    cs = np.array([hexa(c) for c in cs]); return cs[np.clip((v * len(cs)).astype(int), 0, len(cs)-1)]
BONE = ['5a4a38', '8a7656', 'b8a47a', 'dccb9e', 'f1e6c4']
COPPER = ['4a2618', '7d4224', 'ab6432', 'd28e48', 'f0bd70']
WOOD = ['2e1c12', '4b2f1c', '6b4629', '8a6038', 'a97c4c']
RED = ['431612', '6d2219', '963421', 'b94d2b', 'd8703c']
IRON = ['28323a', '43535c', '64777d', '8b9c9c', 'b7c1ba']
for f in sorted(glob.glob(ICONS + '/ui/*.png')):
    k = os.path.basename(f)[:-4]
    im = Image.open(f).convert('RGBA')
    rgb, m = small(im, M)
    lum = rgb.mean(-1)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    ink = m & (lum < (62 if k == "volley" else 95)) & (np.ptp(rgb, -1) < 70)
    body = m & ~ink
    rng = np.random.default_rng(ord(k[0]) * 31 + len(k))
    grain = gaussian_filter(rng.random((M, M)), (0.5, 1.6)); grain = (grain - grain.mean()) / grain.std()
    d = np.minimum(edt(np.pad(body, 1))[1:-1, 1:-1], 4.0)
    gx, gy = np.gradient(gaussian_filter(d, 0.6), axis=1), np.gradient(gaussian_filter(d, 0.6), axis=0)
    v = 0.60 + 0.34 * (gx * 0.7 + gy) + 0.09 * grain + 0.16 * (0.5 - qy / M)
    v = np.clip(v, 0.02, 0.99)
    out = np.zeros((M, M, 4))
    red = (r > 150) & (g < 125) if k != "volley" else (r > g * 1.35)
    gold = (r - b > 55) & ~red
    wood = gold & (lum < 118)
    steel = (b > r + 12)
    c = ramp(BONE, v)
    for sel, cs in ((gold, COPPER), (wood, WOOD), (red, RED), (steel, IRON)):
        c = np.where(sel[..., None], ramp(cs, v), c)
    out[body] = np.concatenate([c[body], np.full((body.sum(), 1), 255.0)], 1)
    out[ink] = [*hexa('120d0c'), 255]
    ring = binary_dilation(body, iterations=1) & ~m
    out[ring] = [*hexa('120d0c'), 255]
    save(out, 'ui/' + k, 3)
