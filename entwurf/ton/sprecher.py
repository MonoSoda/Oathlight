"""Gesprochene Stimmen. Zwei freie deutsche Sprachstimmen (Thorsten-Voice mit Gefuehlen und Kerstin, beide CC0),
je Figur tiefer oder hoeher, rauer und in einen Raum gestellt.
Modelle liegen nicht im Repository: SPRACH=<Ordner mit t/ und k/>. Braucht sherpa-onnx, soundfile, ffmpeg mit rubberband."""
import os, subprocess, glob, numpy as np, soundfile as sf, sherpa_onnx
from scipy.signal import butter, sosfilt, fftconvolve
S = os.environ['SPRACH']; R = 22050
FEEL = dict(amused=0, angry=1, disgusted=2, drunk=3, neutral=4, sleepy=5, surprised=6, whisper=7)
# Modell, Koerper (Halbtoene, Groesse und Tonhoehe zusammen), nur Tonhoehe, Tempo, Rauheit, Unterstimme, Hall, Fluestern
WHO = {
    'tarin': ('t', 0.4, 0, .98, .05, 0, .05, 0), 'soldat': ('t', -1.2, 0, 1.0, .12, 0, .05, 0), 'zwerg': ('t', -2.6, -1, .96, .20, .08, .07, 0),
    'odrun': ('k', -2.2, 0, .98, .14, 0, .06, 0), 'elf': ('k', 0.0, 0, .92, .0, 0, .14, .04), 'sileth': ('k', 1.0, 0, .94, .0, 0, .12, .04), 'ysmeth': ('k', -1.5, -1, .86, .04, 0, .18, .20),
    'horde': ('t', -3.0, -1, .92, .20, .10, .05, 0), 'urshka': ('k', -3.4, -1, .92, .20, .08, .05, 0), 'vharoth': ('t', -3.2, -1.5, .88, .10, .14, .13, .04), 'waechter': ('t', -2.2, -1.5, .88, .08, .08, .14, .08),
    'merrowin': ('t', -0.8, -1, .88, .03, 0, .12, .15), 'pikk': ('t', 3.6, 0, .98, .12, 0, .04, 0), 'tier': ('k', 2.0, 0, 1.05, .22, 0, .08, 0), 'rauna': ('k', -2.0, 0, .92, .22, .06, .07, 0),
    'qarrith': ('t', 1.0, -1, .94, .06, 0, .12, .14), 'chronik': ('t', -1.8, 0, .90, .02, 0, .14, 0),
}
_m = {}
def model(k):
    if k not in _m:
        d = glob.glob(f'{S}/{k}/*/')[0]
        v = sherpa_onnx.OfflineTtsVitsModelConfig(model=glob.glob(d + '*.onnx')[0], tokens=d + 'tokens.txt', data_dir=d + 'espeak-ng-data', noise_scale=.6, noise_scale_w=.7)
        _m[k] = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(vits=v, num_threads=2)))
    return _m[k]
def raw(k, text, feel, tempo):
    a = model(k).generate(text, sid=FEEL[feel] if k == 't' else 0, speed=tempo)
    return bend(np.array(a.samples, 'float32'), a.sample_rate, 0, 0)
def bend(x, r, body, tone):
    """body: Koerper und Tonhoehe zusammen, tone: nur die Tonhoehe. Die Laenge bleibt"""
    f = 2 ** (body / 12)
    chain = f'asetrate={int(r * f)},aresample={R},rubberband=tempo={1 / f}:pitch={2 ** (tone / 12)}:formant=preserved:transients=smooth'
    p = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(r), '-ac', '1', '-i', '-', '-af', chain, '-f', 'f32le', '-'], input=x.tobytes(), capture_output=True, check=True)
    return np.frombuffer(p.stdout, 'float32').copy()
def band(x, lo, hi): return sosfilt(butter(2, [lo, min(hi, R * .47)], 'band', fs=R, output='sos'), x)
def speak(who, text, feel='neutral', forest=False, seed=1):
    k, body, tone, tempo, rough, under, wet, hush = WHO[who]; rng = np.random.default_rng(seed)
    a = raw(k, text, feel, tempo); x = bend(a, R, body, tone); x /= np.abs(x).max() + 1e-9
    n = len(x)
    def add(y, g):
        nonlocal x
        m = min(len(x), len(y)); x[:m] += g * y[:m] / (np.abs(y).max() + 1e-9)
    if under: add(bend(a, R, body - 4, tone - 5), under)
    if rough: # Kehle: die Stimme schlaegt mit halber Tonhoehe gegen sich selbst
        env = sosfilt(butter(2, 70, fs=R, output='sos'), np.abs(x)); t = np.arange(n) / R
        jit = np.cumsum(34 + 7 * np.interp(t, np.arange(0, t[-1] + .1, .05), rng.normal(0, 1, len(np.arange(0, t[-1] + .1, .05))))) / R
        x = x * (1 - .55 * rough * (.5 + .5 * np.sin(2 * np.pi * jit)) ** 2)
        x = (1 - .35 * rough) * x + .5 * rough * band(np.tanh(5 * x), 90, 3200)
    if hush or forest:
        h = hush + (.16 if forest else 0)
        y = band(rng.normal(0, 1, n), 900, 5200) * sosfilt(butter(2, 40, fs=R, output='sos'), np.abs(band(x, 300, 4000)))
        add(np.roll(y, int(.02 * R)), .55 * h)
        x *= 1 - .3 * h
    if forest: # hohl, wie aus einem Stamm
        d = int(.0068 * R); y = x.copy(); y[d:] += .55 * x[:-d]; x = .9 * y + .3 * band(y, 180, 900); wet = wet + .11
    s = .5 + 1.6 * wet; m = int(s * R); t = np.arange(m) / R
    ir = rng.normal(0, 1, m) * np.exp(-t * 5.5 / s); ir[:int(.012 * R)] = 0; ir = sosfilt(butter(2, 2400, fs=R, output='sos'), ir); ir /= np.sqrt((ir ** 2).sum())
    x = np.concatenate([x, np.zeros(int(.5 * s * R))]); x = x + wet * fftconvolve(x, ir)[:len(x)]
    x = band(x, 55, 9000); loud = np.sqrt(np.mean(x[np.abs(x) > .06 * np.abs(x).max()] ** 2)); x = np.tanh(x * .17 / loud / .9) * .9
    x[-int(.05 * R):] *= np.linspace(1, 0, int(.05 * R))
    return x
