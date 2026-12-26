"""Textton: kurzer, trockener Piep je Figur, wie man ihn aus klassischen Rollenspielen kennt. Selbst erzeugt.
Schmale Pulswelle, sofort da, nach 30 ms weg, immer gleiche Hoehe. python3 textton.py <Zielordner>"""
import sys, wave, numpy as np
R = 44100
#        Hz   Pulsbreite  Laenge  Weichheit (Obergrenze in Hz)
WER = {'chronik': (440, .5, .024, 3200), 'tarin': (660, .25, .030, 7000), 'soldat': (587, .25, .030, 6500), 'elf': (880, .5, .030, 7500), 'zwerg': (392, .25, .034, 5500),
       'tier': (784, .25, .028, 7500), 'pikk': (988, .25, .026, 8000), 'horde': (294, .25, .036, 5000), 'qarrith': (523, .125, .032, 7500), 'vharoth': (220, .25, .042, 4000)}
for w, (hz, breit, lang, dach) in WER.items():
    n = int(R * (lang + .012)); t = np.arange(n) / R; x = np.zeros(n)
    for k in range(1, int(dach * 1.6 / hz) + 1): # nur Obertoene bis zum Dach, so rauscht und klirrt nichts
        x += 2 / (k * np.pi) * np.sin(np.pi * k * breit) * np.cos(2 * np.pi * k * hz * t) / np.sqrt(1 + (k * hz / dach) ** 4)
    h = np.minimum(t / .0015, 1) * np.where(t < lang * .6, 1 - .25 * t / (lang * .6), .75 * np.exp(-(t - lang * .6) / .006))
    h[-200:] *= np.linspace(1, 0, 200); x *= h; x -= x.mean() * h / h.mean()
    x *= .075 / np.sqrt((x[:int(R * lang)] ** 2).mean()) # gleich laut fuer alle
    with wave.open(f'{sys.argv[1]}/{w}_text.wav', 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(R); f.writeframes((np.clip(x, -1, 1) * 32767).astype('<i2').tobytes())
    print(w, hz, '%.2f' % abs(x).max())
