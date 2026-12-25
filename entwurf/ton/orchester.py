"""Spielt Noten mit echten Orchesteraufnahmen ab (MuseScore_General, MIT-Lizenz) und mischt sie.
Braucht: apt install fluidsynth musescore-general-soundfont-lossless, pip install mido numpy scipy"""
import os, re, subprocess, tempfile, wave
from concurrent.futures import ThreadPoolExecutor
import mido, numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SF = "/usr/share/sounds/sf2/MuseScore_General_Full.sf2"
SR = 44100
# Name: Bank, Programm, Lautstaerke (dB), Ort (-1 links, 1 rechts), Hallanteil
INST = {
    "geigen": (20, 48, 3, -.45, .30), "geigen2": (25, 48, 4, -.2, .30), "bratschen": (30, 48, 6, .15, .28), "streicher": (0, 48, 6, 0, .28),
    "celli": (0, 48, 7, .35, .22), "baesse": (0, 43, 4, .45, .15), "langsam": (0, 49, -1, 0, .38), "zittern": (0, 44, 2, -.1, .35), "zupfen": (0, 45, 9, .1, .30),
    "geige": (0, 40, 0, -.2, .40), "cello": (0, 42, 3, .15, .38), "hoerner": (0, 60, -1, -.3, .42), "trompeten": (0, 56, -1, .25, .34), "posaunen": (0, 57, -6, .35, .30),
    "tuba": (0, 58, -2, .3, .24), "blech": (0, 61, 3, .1, .32), "chor": (0, 52, 0, 0, .48), "floete": (0, 73, 1, -.15, .42), "oboe": (0, 68, -2, .1, .40),
    "harfe": (0, 46, 8, -.4, .38), "klavier": (0, 0, 9, 0, .34), "pauken": (0, 47, 2, .1, .32), "taiko": (0, 116, 3, 0, .28), "gran": (8, 116, 4, 0, .34),
    "schlag": (128, 48, 4, .05, .34),
}
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def nr(s):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", s)
    return NAMES[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + 12 * (int(m[3]) + 1)


def akkord(s):
    m = re.fullmatch(r"([A-G][#b]?)(m|)", s)
    g = nr(m[1] + "0") % 12
    return [g, (g + (3 if m[2] else 4)) % 12, (g + 7) % 12]


class Stueck:
    """Zeit in Schlaegen, tempo in Schlaegen je Minute"""
    def __init__(self, tempo, saat=1):
        self.spb = 60 / tempo; self.noten = {}; self.wellen = {}; self.rng = np.random.default_rng(saat); self.gain = {}; self.extra = []

    def ton(self, wer, t, d, n, v=90, menschlich=1.0):
        self.noten.setdefault(wer, []).append((max(0, t * self.spb + self.rng.normal(0, .006) * menschlich), max(.04, d * self.spb), int(n), int(np.clip(v + self.rng.normal(0, 4) * menschlich, 8, 127))))

    def melodie(self, wer, t, text, v=90, okt=0, kurz=.94, betont=1):
        """'D4 2 A4 1.5 r 1': Ton und Laenge"""
        w = text.replace("|", " ").split()
        for name, d in zip(w[::2], map(float, w[1::2])):
            if name != "r":
                for i in ([wer] if isinstance(wer, str) else wer):
                    self.ton(i, t, d * kurz, nr(name) + 12 * okt, v + (6 if d >= 2 else 0) * betont)
            t += d
        return t

    def welle(self, wer, t0, t1, a, b):
        self.wellen.setdefault(wer, []).append((t0 * self.spb, t1 * self.spb, a, b))

    def lage(self, akk, tief, hoch):
        return [n for n in range(tief, hoch + 1) if n % 12 in akkord(akk)]

    def spielen(self, wer):
        bank, prog, *_ = INST[wer]
        mid = mido.MidiFile(ticks_per_beat=1000); tr = mido.MidiTrack(); mid.tracks.append(tr)
        ch = 9 if bank == 128 else 0
        ev = [(0, 0, mido.Message("control_change", channel=ch, control=0, value=bank if bank < 128 else 0)), (0, 1, mido.Message("program_change", channel=ch, program=prog))]
        for t, d, n, v in self.noten[wer]:
            ev += [(t + .01, 3, mido.Message("note_on", channel=ch, note=n, velocity=v)), (t + .01 + d, 2, mido.Message("note_off", channel=ch, note=n))]
        for t0, t1, a, b in self.wellen.get(wer, []):
            for k in range(33):
                ev.append((t0 + (t1 - t0) * k / 32, 1, mido.Message("control_change", channel=ch, control=11, value=int(np.clip(a + (b - a) * k / 32, 0, 127)))))
        ev.sort(key=lambda e: (e[0], e[1])); last = 0
        for t, _, m in ev: # Vorgabe 120 Schlaege je Minute: 1 s = 2000 Einheiten
            tick = round(t * 2000); tr.append(m.copy(time=tick - last)); last = tick
        with tempfile.TemporaryDirectory() as ort:
            mid.save(ort + "/a.mid")
            opt = ["-o", "synth.dynamic-sample-loading=1"] + (["-o", "synth.midi-bank-select=gs"])
            subprocess.run(["fluidsynth", "-ni", "-q", "-R0", "-C0", "-g", ".5", "-r", str(SR), "-T", "wav", "-O", "s24", *opt, "-F", ort + "/a.wav", SF, ort + "/a.mid"], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            with wave.open(ort + "/a.wav") as w:
                b = np.frombuffer(w.readframes(w.getnframes()), np.uint8).reshape(-1, 3)
        x = ((b[:, 0].astype(np.int32) << 8) | (b[:, 1].astype(np.int32) << 16) | (b[:, 2].astype(np.int32) << 24)).astype(np.float64) / 2 ** 31
        return x.reshape(-1, 2).T

    def mischen(self, laut=-15.0, saal=2.2):
        with ThreadPoolExecutor(3) as p:
            spuren = dict(zip(self.noten, p.map(self.spielen, self.noten)))
        n = max(x.shape[1] for x in spuren.values()) + int(SR * saal)
        trocken = np.zeros((2, n)); nass = np.zeros((2, n)); self.pegel = {}
        for wer, x in spuren.items():
            _, _, db, ort, hall = INST[wer]
            g = 10 ** ((db + self.gain.get(wer, 0)) / 20); mono = x.mean(0)
            breit = x * .5 + mono * .5
            a = (ort + 1) * np.pi / 4
            y = np.stack([breit[0] * np.cos(a), breit[1] * np.sin(a)]) * 1.41 * g
            if wer not in ("taiko", "gran", "pauken", "baesse", "tuba", "celli", "posaunen", "schlag", "klavier"):
                y = sosfilt(butter(2, 130, "high", fs=SR, output="sos"), y)
            self.pegel[wer] = round(float(20 * np.log10(np.sqrt((y ** 2)[:, np.abs(y).max(0) > 1e-4].mean()) + 1e-9)), 1) # nur wo es spielt
            trocken[:, :y.shape[1]] += y * (1 - hall * .5); nass[:, :y.shape[1]] += y * hall
        for t, x, g in self.extra:
            i = int(t * self.spb * SR); m = min(x.size, n - i); trocken[:, i:i + m] += x[:m] * g * .7; nass[:, i:i + m] += x[:m] * g * .5
        r = np.random.default_rng(4); t = np.arange(int(SR * saal)) / SR
        ir = r.normal(size=(2, t.size)) * np.exp(-t * 6.0 / saal) * np.minimum(1, t / .012)
        ir = sosfilt(butter(1, 4200, "low", fs=SR, output="sos"), sosfilt(butter(2, 160, "high", fs=SR, output="sos"), ir))
        ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
        for ms, g in ((17, .5), (29, .4), (43, .3)):
            ir[:, int(ms * SR / 1000)] += g * .4
        nass = np.stack([fftconvolve(nass[c], ir[c])[:n] for c in (0, 1)])
        y = trocken + nass * .9
        y = sosfilt(butter(2, 28, "high", fs=SR, output="sos"), y)
        # sanft verdichten, dann begrenzen
        e = np.sqrt(np.maximum(fftconvolve((y ** 2).mean(0), np.ones(4410) / 4410, "same"), 1e-10)); ref = np.sqrt((y ** 2).mean()) * 1.3
        y = y * np.minimum(1, (ref / e)) ** .35
        for _ in range(2):
            y *= 10 ** ((laut - 20 * np.log10(np.sqrt((y ** 2).mean()))) / 20)
            y = np.tanh(y * 1.05) / 1.05 if np.abs(y).max() > .9 else y
        stop = int(np.max(np.nonzero(np.abs(y).max(0) > .0006)[0])) + 1
        y = y[:, :stop]; k = int(SR * .4); y[:, -k:] *= np.linspace(1, 0, k)
        return y * min(1, .95 / np.abs(y).max())


def amboss(f=1.0):
    t = np.arange(int(SR * .9)) / SR
    x = sum(g * np.sin(2 * np.pi * f * h * t) * np.exp(-t * d) for h, g, d in ((920, .5, 9), (1507, .6, 7), (2381, .5, 10), (3190, .35, 14), (4720, .25, 20)))
    return x * np.minimum(1, t / .0008)


def mp3(x, ziel, titel):
    p = subprocess.Popen(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-metadata", "title=" + titel, "-metadata", "artist=Oathlight", "-b:a", "192k", ziel], stdin=subprocess.PIPE)
    p.communicate(x.T.astype("f4").tobytes())
