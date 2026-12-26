"""Kurze Laute der Figuren aus freien Aufnahmen: schneiden, angleichen, ablegen.
python3 -I laute.py <Ordner mit den entpackten Sammlungen> <Zielordner>
Quellen: siehe entwurf/ton/laute_quellen.txt"""
import sys, subprocess, numpy as np
R = 44100
# Ziel: (Datei, von, bis in Sekunden, Tonhoehe als Faktor)
WAS = {
 'qarrith_lachend': ('daemon/DL DEMON SNIGGER 2.wav', 0, 9, 1.0),
 'qarrith_fragend': ('daemon/DL DEMON SNIGGER 1.wav', 0, 9, 1.0),
 'qarrith_seufzend': ('daemon/DL DEMON SNARL 2.wav', 0, 9, 1.0),
 'urshka_lachend': ('ork/ORC LAUGH.wav', 0, 1.7, 1.06),
 'urshka_entschlossen': ('ork/ORC GROWL.wav', 0, 9, 1.06),
 'urshka_schrei': ('ork/ORC FIGHT.wav', 0, 9, 1.06),
 'urshka_seufzend': ('ork/ORC GROWL 2.wav', 0, 9, 1.06),
 'tarin_schrei': ('robot/Human_Good_02.wav', 0, 9, 1.0),
 'tarin_lachend': ('robot/Human_Good_23.wav', 0, 9, 1.0),
 'tarin_ueberrascht': ('robot/Human_Good_04.wav', 0, 9, 1.0),
 'tarin_seufzend': ('robot/Human_Good_25.wav', 0, 9, 1.0),
}
for ziel, (f, a, b, ton) in WAS.items():
    x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{sys.argv[1]}/{f}', '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32)
    x = x[int(a * R):int(b * R)].copy()
    e = np.sqrt(np.convolve(x ** 2, np.ones(882) / 882, 'same')); an = np.where(e > .04 * e.max())[0]
    x = x[max(an[0] - 300, 0):an[-1] + 1500]
    if ton != 1: x = np.interp(np.arange(0, len(x) - 1, ton), np.arange(len(x)), x)
    aus = min(int(.12 * R), len(x) // 3); x[-aus:] *= np.cos(np.linspace(0, np.pi / 2, aus)) ** 2; x[:200] *= np.linspace(0, 1, 200)
    e = np.sqrt(np.convolve(x ** 2, np.ones(4410) / 4410, 'same')).max()
    x *= min(.17 / e, 8); x = np.where(abs(x) > .6, np.sign(x) * (.6 + .35 * np.tanh((abs(x) - .6) / .35)), x)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', f'{sys.argv[2]}/{ziel}.ogg'], input=x.astype('<f4').tobytes(), check=True)
    print('%-22s %.2f s  Spitze %.2f' % (ziel, len(x) / R, abs(x).max()))
