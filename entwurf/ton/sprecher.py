"""Gesprochene Stimmen mit Supertonic 3 (Programm MIT, Modell OpenRAIL-M), 44 kHz, zehn Grundstimmen, deutsch und englisch.
Kaum bearbeitet: Koerper und Tonhoehe etwas tiefer, unten waermer, ein kleiner Raum. Verzerrung und Funkklang sind verboten.
Modell liegt nicht im Repository: SPRACH=<Ordner des Modells>. Braucht sherpa-onnx 1.13, ffmpeg mit rubberband."""
import os, subprocess, numpy as np, sherpa_onnx
from scipy.signal import butter, sosfilt, fftconvolve
d = os.environ['SPRACH'].rstrip('/') + '/'; R = 44100
# Grundstimme, Koerper in Halbtoenen (Groesse und Ton), nur Tonhoehe, Tempo, Raum, tiefe Unterstimme
WHO = {
    'tarin': (8, -.8, -.8, 1.0, .04, 0), 'soldat': (6, -.6, 0, 1.08, .03, 0), 'zwerg': (9, -1.6, -.4, .98, .05, 0), 'odrun': (4, -1.6, -.6, 1.02, .04, 0),
    'elf': (7, .3, -.4, .92, .09, 0), 'sileth': (3, -.6, -.8, .94, .08, 0), 'ysmeth': (4, -1.2, -1, .86, .13, 0), 'horde': (9, -3.0, -1, .94, .06, .22), 'urshka': (4, -3.0, -1.6, .92, .05, .14),
    'vharoth': (6, -2.8, -1.6, .84, .16, .26), 'waechter': (9, -1.2, -1, .86, .16, .08), 'merrowin': (6, .2, -.6, .82, .10, 0), 'pikk': (5, .8, 0, 1.08, .03, 0), 'tier': (7, .8, 0, 1.05, .04, 0),
    'rauna': (4, -2.0, -.4, .96, .05, 0), 'qarrith': (8, .4, -1.2, .92, .08, 0), 'chronik': (6, -1.0, 0, .92, .06, 0),
}
_t = None
def say(text, sid, speed, lang='de', steps=24):
    global _t
    if _t is None:
        m = sherpa_onnx.OfflineTtsSupertonicModelConfig(duration_predictor=d + 'duration_predictor.int8.onnx', text_encoder=d + 'text_encoder.int8.onnx', vector_estimator=d + 'vector_estimator.int8.onnx',
            vocoder=d + 'vocoder.int8.onnx', tts_json=d + 'tts.json', unicode_indexer=d + 'unicode_indexer.bin', voice_style=d + 'voice.bin')
        _t = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(supertonic=m, num_threads=2)))
    g = sherpa_onnx.GenerationConfig(); g.sid = sid; g.num_steps = steps; g.speed = speed; g.extra['lang'] = lang
    return np.array(_t.generate(text, g).samples, 'float32')
def ff(x, chain):
    p = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-af', chain, '-ar', str(R), '-f', 'f32le', '-'], input=x.astype('float32').tobytes(), capture_output=True, check=True)
    return np.frombuffer(p.stdout, 'float32').copy()
def bend(x, body, tone):
    f = 2 ** (body / 12)
    return ff(x, f'asetrate={int(R * f)},aresample={R},rubberband=tempo={1 / f}:pitch={2 ** (tone / 12)}:formant=preserved:transients=smooth:pitchq=quality')
def speak(who, text, lang='de', forest=False, loud=0.):
    sid, body, tone, tempo, room, under = WHO[who]
    a = say(text, sid, tempo, lang); a /= np.abs(a).max() + 1e-9
    x = bend(a, body, tone)
    if under: # derselbe Satz eine Quinte tiefer, leise darunter
        y = bend(a, body - 3, tone - 4); n = min(len(x), len(y)); y = sosfilt(butter(2, 1400, fs=R, output='sos'), y)
        x[:n] += under * y[:n] / (np.abs(y).max() + 1e-9)
    x = ff(x, 'highpass=f=60,bass=g=3.5:f=170:w=0.7,equalizer=f=3600:t=q:w=1:g=-2.5,treble=g=-1.5:f=9000,acompressor=threshold=-20dB:ratio=2.5:attack=8:release=120')
    if forest: room += .10
    s = .35 + 2.5 * room; m = int(s * R); t = np.arange(m) / R; rng = np.random.default_rng(3)
    ir = rng.normal(0, 1, m) * np.exp(-t * 6 / s); ir[:int(.018 * R)] = 0; ir = sosfilt(butter(1, 2200, fs=R, output='sos'), ir); ir /= np.sqrt((ir ** 2).sum())
    x = np.concatenate([x, np.zeros(int(.6 * s * R))]); x = x + 1.4 * room * fftconvolve(x, ir)[:len(x)]
    rms = np.sqrt(np.mean(x[np.abs(x) > .05 * np.abs(x).max()] ** 2)); x = x * .15 / rms * 10 ** (loud / 20)
    top = np.abs(x).max(); x = x * min(1., .95 / top); n = int(.04 * R); x[-n:] *= np.linspace(1, 0, n)
    return x
