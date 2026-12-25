"""Je drei neue Fassungen fuer Titel (ta, tb, tc) und Schlacht (sa, sb, sc). Alles selbst erfunden.
Gemeinsam ist nur das Motiv des Eids: Stufen 1 5 4 2 3. Aufruf: varianten.py <Ordner> [Kuerzel ...]"""
import sys
import numpy as np
from orchester import Stueck, akkord, amboss, mp3, nr


def takte(text, lang):
    """'Dm | C:2 F:2' -> [(Beginn, Laenge, Akkord)]"""
    out = []
    for i, takt in enumerate(text.split("|")):
        t = i * lang
        for a in takt.split():
            name, _, d = a.partition(":")
            d = float(d) if d else lang
            out.append((t, d, name)); t += d
    return out


def grund(s, wer, t0, folge, tief, v, kurz=.9):
    for t, d, a in folge:
        n = min(k for k in range(tief, tief + 12) if k % 12 == akkord(a)[0])
        for i in ([wer] if isinstance(wer, str) else wer):
            s.ton(i, t0 + t, d * kurz, n, v)


def flaeche(s, wer, t0, folge, tief, hoch, v, kurz=.86):
    for t, d, a in folge:
        for n in s.lage(a, tief, hoch):
            s.ton(wer, t0 + t, d * kurz, n, v)


def stoss(s, wer, t0, folge, zeiten, tief, hoch, v, d=.3):
    for t, lang, a in folge:
        for z in zeiten:
            if z < lang:
                for n in s.lage(a, tief, hoch):
                    s.ton(wer, t0 + t + z, d, n, v)


def figur(s, wer, t0, folge, muster, schritt, tief, v, d=.8, betont=()):
    """muster: Stufen im Akkord (0 1 2, 3 = Oktave), '-' Pause"""
    for t, lang, a in folge:
        c = akkord(a); g = min(k for k in range(tief, tief + 12) if k % 12 == c[0])
        leiter = [g, g + (c[1] - c[0]) % 12, g + (c[2] - c[0]) % 12]
        for i in range(int(round(lang / schritt))):
            m = muster[int(round(t / schritt) + i) % len(muster)]
            if m != "-":
                m = int(m); s.ton(wer, t0 + t + i * schritt, schritt * d, leiter[m % 3] + 12 * (m // 3), v + (16 if (int(round(t / schritt)) + i) % len(muster) in betont else 0))


def trommel(s, wer, t0, takt, wie_oft, schritt, muster, note, v=100):
    """'X..x' X laut, x mittel, o leise"""
    for b in range(wie_oft):
        for i, z in enumerate(muster):
            if z in "Xxo":
                s.ton(wer, t0 + b * takt + i * schritt, .5, note, v + {"X": 10, "x": -12, "o": -36}[z])


def wirbel(s, wer, t0, t1, note, a, b, schritt=.125):
    n = int((t1 - t0) / schritt)
    for i in range(n):
        s.ton(wer, t0 + i * schritt, schritt, note, a + (b - a) * (i / n) ** 1.5)


def ta():
    """Der Schwur: einsames Horn, dann das ganze Orchester"""
    s = Stueck(82, 1)
    A = "D4 2 A4 2 | G4 1.5 E4 .5 F4 2 | F4 1 G4 1 A4 1 C5 1 | A4 3 r 1 | D5 2 C5 1 A4 1 | Bb4 1.5 A4 .5 G4 2 | F4 1 G4 .5 A4 .5 E4 2 | D4 3 r 1"
    B = "A4 1 C5 1 F5 2 | E5 1.5 D5 .5 C5 2 | D5 1 E5 .5 F5 .5 G5 1 F5 1 | E5 3 r 1 | F5 2 E5 1 C5 1 | D5 1.5 C5 .5 Bb4 2 | A4 1 Bb4 1 A4 1 C#5 1 | D5 3 r 1"
    ak = takte("Dm | C:2 F:2 | Bb:2 F:2 | Am | Dm:2 F:2 | Bb:2 Gm:2 | Dm:2 A:2 | Dm", 4)
    bk = takte("F | C | Bb:2 Gm:2 | A | Dm:2 Am:2 | Bb:2 Gm:2 | F:2 A:2 | Dm", 4)
    # Vorspiel: Harfe, tiefe Streicher atmen
    for i, a in enumerate(["Dm", "Bb", "F", "A"]):
        f = [(0, 4, a)]; figur(s, "harfe", i * 4, f, "01234321", .5, 45, 62, 1.5)
        s.ton("gran", i * 4, 2, 40, 62)
    s.melodie("oboe", 8, "A4 1.5 G4 .5 F4 2 | E4 3 r 1", 66)
    t = 16; s.melodie("hoerner", t, A, 78); figur(s, "harfe", t, ak, "0123", .5, 45, 60, 1.5); grund(s, "zupfen", t, ak, 36, 70, .5); s.melodie("floete", t + 12, "r 1 E5 .5 F5 .5 E5 1 C5 1", 56); s.melodie("floete", t + 28, "r 1 A4 .5 C5 .5 D5 2", 58)
    t = 48; s.melodie(["geigen", "geigen2"], t, B, 88); s.melodie("cello", t, B, 78, -1); flaeche(s, "bratschen", t, bk, 52, 66, 62); figur(s, "celli", t, bk, "0212", .5, 38, 66, .7, (0,)); grund(s, "baesse", t, bk, 28, 78)
    trommel(s, "pauken", t, 4, 7, .5, "X.....x.", 38, 74); s.melodie("hoerner", t + 12, "r 1 E4 1 A4 1 C#5 1", 80); flaeche(s, "chor", t + 16, bk[len([b for b in bk if b[0] < 16]):] and [(a - 16, d, k) for a, d, k in bk if a >= 16], 57, 74, 74)
    wirbel(s, "schlag", 76, 80, 38, 18, 78); wirbel(s, "pauken", 77, 80, 45, 34, 96)
    t = 80; s.ton("schlag", t, 4, 57, 100)
    s.melodie(["trompeten", "hoerner"], t, A, 102); s.melodie("trompeten", t, A, 84, 1); s.melodie("geigen", t, A, 96, 1); s.melodie("posaunen", t, A, 88, -1)
    flaeche(s, "chor", t, ak, 57, 76, 92); figur(s, "bratschen", t, ak, "0121", .25, 50, 80, .8, (0,)); figur(s, "geigen2", t, ak, "2101", .25, 62, 74, .8, (0,)); figur(s, "celli", t, ak, "0010", .5, 38, 88, .75, (0, 3)); grund(s, ["baesse", "tuba"], t, ak, 28, 92)
    trommel(s, "taiko", t, 4, 8, .5, "X..xX.xx", 48, 92); trommel(s, "gran", t, 4, 8, .5, "X...X...", 40, 98); trommel(s, "schlag", t, 4, 8, .25, "x..ox.oox..ox.oo", 38, 66); trommel(s, "pauken", t, 4, 8, .5, "X...x...", 38, 86)
    t = 112; s.ton("schlag", t, 4, 57, 104); s.melodie(["trompeten", "geigen"], t, "F5 2 E5 1 C5 1 | D5 1.5 C5 .5 Bb4 2 | A4 1 Bb4 1 A4 1 C#5 1", 104); s.melodie("hoerner", t, "F4 2 E4 1 C4 1 | D4 1.5 C4 .5 Bb3 2 | A3 1 Bb3 1 A3 1 C#4 1", 100)
    ck = [(a - 16, d, k) for a, d, k in bk if 16 <= a < 28]; flaeche(s, "chor", t, ck, 57, 76, 94); flaeche(s, "posaunen", t, ck, 45, 60, 88); grund(s, ["baesse", "tuba"], t, ck, 28, 94); figur(s, "bratschen", t, ck, "0121", .25, 50, 84, .8, (0,)); figur(s, "celli", t, ck, "0010", .5, 38, 90, .75, (0, 3)); trommel(s, "taiko", t, 4, 3, .5, "X.xXX.xx", 48, 96); trommel(s, "gran", t, 4, 3, .5, "X...X...", 40, 98)
    t = 124; s.ton("schlag", t, 4, 57, 90); s.ton("gran", t, 3, 40, 100)
    for w, n in (("hoerner", (50, 57, 62)), ("posaunen", (38, 45, 50)), ("streicher", (62, 65, 69, 74)), ("chor", (57, 62, 65, 69))):
        for k in n: s.ton(w, t, 3.2, k, 90)
    s.melodie("harfe", t + 4, "D4 .5 A4 .5 G4 .5 E4 .5 F4 1.5 A4 .5 D5 4", 60); s.melodie("hoerner", t + 8, "D4 1.5 r .5", 46)
    return s, "Titel A – Der Schwur"


def tb():
    """Aufbruch: Reiterschritt im Sechsertakt, Fernweh"""
    s = Stueck(214, 2); L = 6
    A = "A4 3 E5 3 | D5 2 B4 1 C5 3 | C5 2 D5 1 E5 2 G5 1 | E5 5 r 1 | A5 3 G5 2 E5 1 | F5 2 E5 1 D5 3 | C5 2 D5 1 B4 3 | A4 5 r 1"
    B = "G5 3 C5 2 D5 1 | E5 2 F5 1 G5 3 | A5 3 F5 2 A5 1 | G5 5 r 1 | F5 2 E5 1 D5 3 | E5 2 D5 1 C5 3 | D5 2 C5 1 B4 2 G#4 1 | A4 5 r 1"
    ak = takte("Am | G:3 C:3 | F:3 C:3 | Am:3 Em:3 | F:3 C:3 | Dm | Dm:3 E:3 | Am", L); bk = takte("C | C:3 Em:3 | F | C:3 G:3 | Dm | C:3 Am:3 | Dm:3 E:3 | Am", L)
    v = takte("Am | Am | F | E", L); figur(s, "zupfen", 0, v, "021", 1, 45, 72, .6, (0,)); trommel(s, "taiko", 0, L, 4, 1, "x..o.o", 52, 72); s.melodie("floete", 12, "r 3 C5 2 D5 1 | E5 5 r 1", 60)
    t = 24; s.melodie("floete", t, A, 78); s.melodie("oboe", t, A, 60); figur(s, "zupfen", t, ak, "021", 1, 45, 74, .6, (0,)); grund(s, "zupfen", t, ak, 33, 78, .5); trommel(s, "taiko", t, L, 8, 1, "x..o.o", 52, 72); figur(s, "harfe", t, ak, "012345", 1, 57, 50, 1.6)
    t = 72; s.melodie(["geigen", "geigen2"], t, A, 92); s.melodie("hoerner", t, A, 82, -1); figur(s, "bratschen", t, ak, "010212", 1, 50, 74, .55, (0, 3)); figur(s, "celli", t, ak, "0-1", 1, 41, 84, .6, (0,)); grund(s, "baesse", t, ak, 28, 86, .6); trommel(s, "taiko", t, L, 8, 1, "X.xX.o", 48, 84); trommel(s, "schlag", t, L, 8, .5, "x...o.x...oo", 38, 54)
    wirbel(s, "schlag", 114, 120, 38, 22, 84, .25)
    t = 120; s.ton("schlag", t, 4, 57, 98); s.melodie("trompeten", t, B, 98); s.melodie("hoerner", t, B, 94, -1); s.melodie("geigen", t, B, 84); figur(s, "geigen2", t, bk, "012321", 1, 60, 74, .55, (0, 3)); figur(s, "bratschen", t, bk, "010212", 1, 50, 80, .55, (0, 3)); figur(s, "celli", t, bk, "0-1", 1, 41, 88, .6, (0,)); grund(s, ["baesse", "tuba"], t, bk, 28, 88, .6); trommel(s, "taiko", t, L, 8, 1, "X.xX.x", 48, 90); trommel(s, "schlag", t, L, 8, .5, "x...o.x.o.oo", 38, 62); trommel(s, "pauken", t, L, 8, 1, "X..x..", 45, 80)
    # Atempause: Klavier allein
    t = 168; s.melodie("klavier", t, A, 66); figur(s, "klavier", t, ak, "021", 1, 45, 46, 1.4); s.melodie("cello", t + 24, "A3 3 G3 3 | F3 3 D3 3 | F3 3 E3 3 | A3 5 r 1", 62); trommel(s, "gran", t + 24, L, 4, 1, "o.....", 40, 90)
    wirbel(s, "schlag", 210, 216, 38, 18, 92, .25); wirbel(s, "pauken", 210, 216, 40, 30, 100, .5)
    t = 216; s.ton("schlag", t, 4, 57, 108); s.melodie(["trompeten", "geigen"], t, B, 106); s.melodie("hoerner", t, B, 104, -1); s.melodie("posaunen", t, B, 92, -1); flaeche(s, "chor", t, bk, 60, 77, 86); figur(s, "geigen2", t, bk, "012321", 1, 60, 80, .55, (0, 3)); figur(s, "bratschen", t, bk, "010212", 1, 50, 86, .55, (0, 3)); figur(s, "celli", t, bk, "0-1", 1, 41, 94, .6, (0,)); grund(s, ["baesse", "tuba"], t, bk, 28, 96, .6); trommel(s, "taiko", t, L, 8, 1, "X.xXxx", 48, 98); trommel(s, "gran", t, L, 8, 1, "X.....", 40, 100); trommel(s, "schlag", t, L, 8, .5, "x.o.o.x.o.oo", 38, 70); trommel(s, "pauken", t, L, 8, 1, "X..x..", 45, 88)
    t = 264; s.ton("schlag", t, 4, 57, 108); ck = takte("F:3 C:3 | Dm | Dm:3 E:3 | Am", L); m = "A5 3 G5 2 E5 1 | F5 2 E5 1 D5 3 | C5 2 D5 1 B4 3"; s.melodie(["trompeten", "geigen"], t, m, 108); s.melodie(["hoerner", "posaunen"], t, m, 100, -1); flaeche(s, "chor", t, ck[:-1], 60, 77, 90); figur(s, "bratschen", t, ck[:-1], "010212", 1, 50, 88, .55, (0, 3)); grund(s, ["baesse", "tuba"], t, ck[:-1], 28, 96, .6); trommel(s, "taiko", t, L, 3, 1, "XxxXxx", 48, 100); trommel(s, "gran", t, L, 3, 1, "X..X..", 40, 100)
    t = 282; s.ton("schlag", t, 4, 57, 110); s.ton("gran", t, 4, 40, 112)
    for w, n in (("blech", (57, 60, 64, 69)), ("posaunen", (45, 52)), ("streicher", (57, 60, 64, 69, 76)), ("chor", (57, 64, 69)), ("tuba", (33,)), ("pauken", (45,))):
        for k in n: s.ton(w, t, 4, k, 104)
    return s, "Titel B – Aufbruch"


def tc():
    """Letztes Licht: Klavier und Cello, wird langsam gross"""
    s = Stueck(74, 3)
    A = "C4 2 G4 2 | F4 1.5 D4 .5 Eb4 2 | Ab4 2 G4 1 F4 1 | G4 3 r 1 | C5 2 Bb4 1 G4 1 | Ab4 1.5 G4 .5 F4 2 | Eb4 1 F4 1 D4 2 | C4 3 r 1"
    B = "G5 2 Eb5 1 F5 1 | G5 1.5 Ab5 .5 Bb5 2 | C6 2 Bb5 1 G5 1 | Ab5 3 r 1 | G5 2 F5 1 Eb5 1 | F5 1.5 Eb5 .5 D5 2 | Eb5 1 D5 1 C5 1 B4 1 | C5 3 r 1"
    ak = takte("Cm | Bb:2 Eb:2 | Fm | Eb:2 G:2 | Ab:2 Eb:2 | Fm | Cm:2 G:2 | Cm", 4); bk = takte("Eb | Eb:2 Gm:2 | Ab:2 Eb:2 | Fm | Cm | Bb | Cm:2 G:2 | Cm", 4)
    v = takte("Cm | Ab", 4); figur(s, "klavier", 0, v, "02345432", .5, 36, 58, 1.7); s.melodie("klavier", 2, "G5 1 F5 .5 D5 .5 Eb5 2", 52)
    t = 8; s.melodie("cello", t, A, 84, 0, 1.0); figur(s, "klavier", t, ak, "0234", .5, 36, 54, 1.7); s.melodie("klavier", t + 12, "r 2 G5 1 D5 1", 48); s.melodie("klavier", t + 28, "r 1 G5 1 Eb5 2", 50)
    t = 40; s.melodie("geige", t, A, 84, 1, 1.0); s.melodie("cello", t, "Eb4 2 D4 2 | D4 2 Bb3 2 | C4 3 r 1 | Bb3 2 B3 2 | Eb4 2 Eb4 2 | C4 3 r 1 | G3 2 G3 2 | Eb4 3 r 1", 66); figur(s, "klavier", t, ak, "0234", .5, 36, 60, 1.7); figur(s, "harfe", t, ak, "-3-4", .5, 48, 50, 1.5); grund(s, "zupfen", t, ak, 36, 72, .5); flaeche(s, "bratschen", t + 16, [(a - 16, d, k) for a, d, k in ak if a >= 16], 52, 67, 50)
    trommel(s, "gran", t + 16, 4, 4, 1, "o...", 40, 100); wirbel(s, "pauken", 69, 72, 43, 26, 92); wirbel(s, "schlag", 70, 72, 38, 14, 60)
    t = 72; s.ton("schlag", t, 4, 57, 88); s.melodie(["geigen", "geigen2"], t, B, 98, 0, 1.0); s.melodie("hoerner", t, B, 92, -1, 1.0); s.melodie("celli", t, B, 80, -2, 1.0); flaeche(s, "chor", t, bk, 58, 75, 82); figur(s, "bratschen", t, bk, "0121", .5, 51, 76, .8, (0,)); figur(s, "klavier", t, bk, "0234", .5, 36, 78, 1.6); grund(s, ["baesse", "tuba"], t, bk, 28, 86); trommel(s, "gran", t, 4, 8, 1, "X.x.", 40, 88); trommel(s, "pauken", t, 4, 8, .5, "X.....xx", 43, 78); trommel(s, "taiko", t + 16, 4, 4, .5, "X..x..x.", 48, 82)
    s.melodie("trompeten", t + 16, "G5 2 F5 1 Eb5 1 | F5 1.5 Eb5 .5 D5 2 | Eb5 1 D5 1 C5 1 B4 1 | C5 3 r 1", 84)
    t = 104; s.melodie("klavier", t, "C5 2 G5 2 | F5 1.5 D5 .5 Eb5 2 | Ab5 2 G5 1 F5 1 | G5 3 r 1", 60); figur(s, "klavier", t, ak[:5], "0234", .5, 36, 48, 1.7); s.melodie("cello", t + 8, "C4 2 Ab3 2 | Bb3 2 B3 2", 58)
    s.melodie("cello", t + 16, "C4 1.5 G3 .5 Eb3 3", 60); s.melodie("klavier", t + 16, "C3 .5 G3 .5 C4 .5 Eb4 .5 G4 .5 C5 3", 46)
    return s, "Titel C – Letztes Licht"


def sa(v=1):
    """Sturmangriff: jagende Streicher, Trommeln, Hoerner rufen, Trompeten antworten.
    v = 1 bis 3: gleiches Stueck, anderer Anfang, andere Antworten, anderes Luftholen"""
    s = Stueck(146, 3 + v)
    T = "D4 3 F4 1 | A4 3 r 1 | Bb4 1.5 A4 .5 G4 1 F4 1 | E4 3 r 1 | D4 3 F4 1 | C5 2 Bb4 2 | A4 1 G4 1 F4 1 E4 1 | D4 3 r 1"
    k = takte("Dm | Dm | Bb:2 Gm:2 | A | Dm | F:2 Gm:2 | Dm:2 A:2 | Dm", 4); d8 = takte("Dm | " * 7 + "A", 4)
    def jagd(t, f, v, voll=True):
        figur(s, "celli", t, f, "0010012101001210"[:16], .5, 38, v, .5, (0, 3, 6, 8, 11, 14)); figur(s, "baesse", t, f, "0--0--0-", .5, 26, v + 4, .6, (0,))
        if voll: figur(s, "bratschen", t, f, "0000100020001010", .25, 50, v - 12, .6, (0, 4, 8, 12))
    def pauk(t, n, v, dicht=True):
        trommel(s, "taiko", t, 4, n, .5, "X..X..X." if not dicht else "X.xX.xXx", 45, v); trommel(s, "gran", t, 4, n, .5, "X.....x.", 38, v + 4)
        if dicht: trommel(s, "schlag", t, 4, n, .25, "x.oox.oox.oox.xx", 38, v - 34)
    if v == 1:
        pauk(0, 4, 88, False); jagd(8, d8[:6], 82, False)
    elif v == 2: # die Hoerner rufen zuerst, dann erst die Trommeln
        s.melodie(["hoerner", "posaunen"], 0, "D4 1.5 A4 .5 A4 2 | G4 1.5 E4 .5 F4 2", 98); s.ton("gran", 0, 3, 38, 104); s.ton("gran", 4, 3, 38, 104); wirbel(s, "schlag", 6, 8, 38, 16, 84); pauk(8, 2, 90, False); jagd(8, d8[:6], 84, False)
    else: # die Streicher jagen allein los
        jagd(0, d8[:4], 74, False); jagd(8, d8[:6], 86); trommel(s, "gran", 0, 4, 2, .5, "X.......", 38, 92); pauk(8, 2, 88, False); s.melodie("trompeten", 12, "r 2 A4 .33 A4 .33 A4 .34 D5 1", 88)
    trommel(s, "taiko", 14, 4, 1, .25, "xXXX", 50, 88)
    t = 16; jagd(t, d8[:4], 88); pauk(t, 4, 92); stoss(s, "posaunen", t, d8[:4], (0, 1.5), 38, 50, 96, .35); stoss(s, "hoerner", t + 8, d8[:2], (0, 1.5, 3), 50, 62, 96, .35); wirbel(s, "schlag", 30, 32, 38, 30, 88)
    t = 32; s.ton("schlag", t, 4, 57, 96); s.melodie(["hoerner", "posaunen"], t, T, 102, -1 + 0); s.melodie("hoerner", t, T, 100); jagd(t, k, 90); pauk(t, 8, 94); 
    ruf = [("r 3 A4 .33 A4 .33 A4 .34", "r 2 E5 .5 E5 .5 A4 1", "r 2 A4 .5 A4 .5 D5 1"), ("r 2 D5 .5 C5 .5 A4 1", "r 3 A4 .5 C#5 .5", "r 1 D5 .5 E5 .5 F5 1 D5 1"), ("r 2.5 A4 .5 D5 1", "r 2 C#5 .33 C#5 .33 C#5 .34 E5 1", "r 2 F5 .5 E5 .5 D5 1")][v - 1]
    for z, x in zip((4, 12, 28), ruf): s.melodie("trompeten", t + z, x, 92)
    t = 64; s.ton("schlag", t, 4, 57, 102); s.melodie(["trompeten", "geigen"], t, T, 104, 1 - 0); s.melodie("trompeten", t, T, 90); s.melodie("hoerner", t, "F4 3 D4 1 | F4 3 r 1 | D4 2 Bb3 2 | C#4 3 r 1 | F4 3 D4 1 | A4 2 G4 2 | F4 2 C#4 2 | D4 3 r 1", 92); jagd(t, k, 94); figur(s, "geigen2", t, k, "2101", .25, 62, 74, .6, (0,)); pauk(t, 8, 98); grund(s, "tuba", t, k, 26, 90, .7)
    # Luftholen: Klavier, Herzschlag, zitternde Streicher
    solo = ("klavier", "cello", "oboe")[v - 1]
    t = 96; s.ton("schlag", t, 4, 57, 100); s.ton("gran", t, 4, 38, 118); s.melodie(solo, t + 2, ("D5 1 A4 1 | G4 1.5 E4 .5 F4 2 | D5 1 A4 1 Bb4 2 | A4 3", "A4 1 F4 1 | E4 1.5 F4 .5 D4 2 | A4 1 F4 1 G4 2 | E4 3", "D5 1.5 E5 .5 | F5 1 E5 1 D5 2 | A4 1 D5 1 Bb4 2 | C#5 3")[v - 1], (78, 92, 88)[v - 1], -1 if v == 2 else 0); s.melodie("klavier", t + 2, "D3 2 | Bb2 4 | Gm 0 G2 4 | A2 3".replace("Gm 0 ", ""), 70); trommel(s, "gran", t + 4, 4, 3, .5, "x.o.....", 38, 82); flaeche(s, "zittern", t + 8, takte("Gm | A", 4), 55, 67, 52)
    t = 112; r = takte("Bb | Gm | A | A", 4); figur(s, "celli", t, r, "0", .5, 38, 78, .5, ()); figur(s, "celli", t + 8, r[2:], "0", .25, 38, 84, .5, ()); wirbel(s, "schlag", t + 4, 128, 38, 16, 108); trommel(s, "taiko", t, 4, 3, .5, "X...X...", 45, 86); trommel(s, "taiko", t + 12, 4, 1, .25, "X.X.X.X.XXXXXXXX", 47, 96); s.melodie("hoerner", t, ("D4 2 F4 2 | G4 2 Bb4 2 | A4 2 C#5 2 | E5 3 r 1", "F4 2 D4 2 | Bb4 2 G4 2 | E4 1 A4 1 C#5 2 | E5 3 r 1", "Bb3 1 D4 1 F4 2 | G4 1 D4 1 Bb4 2 | C#5 2 A4 2 | E5 3 r 1")[v - 1], 92); s.melodie("posaunen", t, "Bb2 4 | G2 4 | A2 4 | A2 3 r 1", 92)
    t = 128
    for rep in (0, 32):
        q = t + rep; s.ton("schlag", q, 4, 57, 110); s.melodie(["trompeten", "geigen"], q, T, 112, 1); s.melodie(["hoerner", "trompeten"], q, T, 108); s.melodie("posaunen", q, T, 104, -1); flaeche(s, "chor", q, k, 57, 77, 98, .8); jagd(q, k, 100); figur(s, "geigen2", q, k, "2101", .25, 62, 82, .6, (0,)); pauk(q, 8, 106); grund(s, "tuba", q, k, 26, 98, .7); trommel(s, "pauken", q, 4, 8, .5, "X..x..x.", 38, 92)
    t = 192; s.extra = []
    for z in (0, 1.5, 3):
        s.ton("gran", t + z, 2, 38, 120); s.ton("taiko", t + z, 1, 43, 120)
        for w, n in (("blech", (50, 57, 62, 65)), ("posaunen", (38, 45)), ("streicher", (50, 57, 62, 65, 74)), ("tuba", (26,))):
            for m in n: s.ton(w, t + z, .4 if z < 3 else 1.5, m, 116)
    s.ton("schlag", t + 3, 4, 57, 116)
    return s, f"Schlacht {v} – Sturmangriff"


def sb():
    """Kriegsmarsch: schwer, langsam, Hammerschlaege und Rufe"""
    s = Stueck(92, 5)
    T = "C4 2 Db4 1 C4 1 | G4 2 F4 1 Eb4 1 | Db4 1.5 Eb4 .5 F4 1 Eb4 1 | C4 3 r 1 | G4 2 Ab4 1 G4 1 | Bb4 1.5 Ab4 .5 G4 2 | F4 1 Eb4 1 Db4 1 B3 1 | C4 3 r 1"
    k = takte("Cm:2 Db:2 | Cm | Db:2 Bbm:2 | Cm | Cm:2 Fm:2 | Eb | Db:3 G:1 | Cm", 4); R = "C2 .75 C2 .25 Db2 .5 C2 .5 r .5 Eb2 .5 Db2 .5 C2 .5"; hart = amboss(.86); hell = amboss(1.0)
    def riff(t, n, v, tuba=True):
        for b in range(n):
            s.melodie(["celli", "baesse"] + (["posaunen", "tuba"] if tuba else []), t + b * 4, R, v, 0, .8, 0); s.melodie("bratschen", t + b * 4, R, v - 8, 2, .7, 0)
    def stampf(t, n, v, amb=True):
        trommel(s, "gran", t, 4, n, .5, "X..xX...", 38, v + 6); trommel(s, "taiko", t, 4, n, .25, "X..xx...X..xx.xx", 43, v); trommel(s, "pauken", t, 4, n, .5, "X...x...", 36, v - 14)
        if amb:
            for b in range(n): s.extra += [(t + b * 4 + 1, hart, .16 * v / 100), (t + b * 4 + 3, hart, .16 * v / 100), (t + b * 4 + 3.5, hell, .09 * v / 100)]
    def ruf(t, n, v):
        for b in range(n):
            for z in (3, 3.5):
                for m in (48, 55, 60): s.ton("chor", t + b * 4 + z, .32, m, v)
    stampf(0, 4, 84, False); riff(8, 2, 80, False); s.extra += [(5, hart, .12), (7, hart, .12), (13, hart, .13), (15, hart, .13)]
    t = 16; riff(t, 4, 94); stampf(t, 4, 94); ruf(t + 8, 2, 104); s.melodie("hoerner", t + 12, "r 2 G4 .5 G4 .5 C5 1", 98)
    t = 32; s.ton("schlag", t, 4, 57, 96); s.melodie(["hoerner", "posaunen"], t, T, 106); s.melodie("trompeten", t + 12, "r 1 C5 .5 C5 .5 Db5 .5 C5 1.5", 94); s.melodie("trompeten", t + 28, "r 1 G4 .5 G4 .5 C5 2", 98); figur(s, "celli", t, k, "0-00", .25, 36, 92, .6, (0,)); grund(s, ["baesse", "tuba"], t, k, 24, 98, .7); figur(s, "bratschen", t, k, "0-00", .25, 48, 80, .6, (0,)); stampf(t, 8, 98); stoss(s, "geigen", t, k, (1, 1.5), 67, 79, 80, .25)
    # Stille vor dem Sturm
    t = 64; s.ton("gran", t, 4, 36, 122); s.melodie("klavier", t + 1, "C5 1 G4 1 F4 1 | Db4 1.5 r .5 Eb4 2 | C5 1 G4 1 Ab4 1 G4 1 | B4 3 r 1", 76); s.melodie("klavier", t, "C2 4 | Ab1 4 | F1 4 | G1 4", 72); s.extra += [(t + 7, hart, .07), (t + 15, hart, .10)]; trommel(s, "gran", t + 8, 4, 2, .5, "x.o...o.", 38, 86); wirbel(s, "pauken", t + 12, t + 16, 43, 22, 108); wirbel(s, "schlag", t + 13, t + 16, 38, 16, 98)
    t = 80; s.ton("schlag", t, 4, 57, 112); s.melodie(["trompeten", "geigen"], t, T, 112, 1); s.melodie(["hoerner", "blech"], t, T, 110); s.melodie("posaunen", t, T, 108, -1); figur(s, "celli", t, k, "0-00", .25, 36, 100, .6, (0,)); figur(s, "bratschen", t, k, "0-00", .25, 48, 90, .6, (0,)); grund(s, ["baesse", "tuba"], t, k, 24, 106, .7); flaeche(s, "chor", t, k, 48, 67, 100, .7); stampf(t, 8, 108); trommel(s, "schlag", t, 4, 8, .25, "x..ox.oox..ox.xx", 38, 74)
    t = 112; s.ton("schlag", t, 4, 57, 108); riff(t, 2, 110); stampf(t, 2, 110); ruf(t, 2, 116); s.melodie(["trompeten", "hoerner"], t, "r 2 C5 .5 Db5 .5 C5 1 | r 2 G5 .5 F5 .5 Eb5 1", 108)
    t = 120; s.ton("schlag", t, 4, 57, 118); s.ton("gran", t, 4, 36, 124); s.extra.append((t, hart, .2))
    for w, n in (("blech", (48, 55, 60, 63)), ("posaunen", (36, 43)), ("streicher", (48, 55, 60, 72)), ("tuba", (24,)), ("chor", (48, 55, 60)), ("taiko", (43,))):
        for m in n: s.ton(w, t, 1.2, m, 118)
    return s, "Schlacht B – Kriegsmarsch"


def sc():
    """Ritt in die Schlacht: Galopp, Hoerner, wehende Banner"""
    s = Stueck(384, 6); L = 12 # Achtel im Zwoelfachteltakt
    T = "E4 3 B4 6 A4 2 G4 1 | F#4 3 G4 3 E4 6 | C5 3 B4 3 A4 3 G4 3 | B4 9 r 3 | E5 6 D5 3 B4 3 | C5 3 B4 3 A4 6 | G4 3 A4 3 F#4 3 D#4 3 | E4 9 r 3"
    k = takte("Em | D:3 Em:9 | C:6 Am:6 | Em:6 B:6 | Em:6 G:6 | Am | Em:6 B:6 | Em", L); e4 = takte("Em | Em | C | B", L)
    def galopp(t, f, v, hoch=True):
        figur(s, "celli", t, f, "0-00-10-02-1", 1, 40, v, .6, (0, 3, 6, 9)); figur(s, "baesse", t, f, "0-----0--0--", 1, 28, v + 4, 1.2, (0,))
        if hoch: figur(s, "bratschen", t, f, "2-12-12-12-1", 1, 52, v - 8, .6, (0, 3, 6, 9))
    def huf(t, n, v, voll=True):
        trommel(s, "taiko", t, L, n, 1, "X.xx.xX.xx.x" if voll else "X.o..oX.o..o", 48, v); trommel(s, "gran", t, L, n, 1, "X........x..", 40, v + 4)
        if voll: trommel(s, "schlag", t, L, n, 1, "x.ox.ox.ox.x", 38, v - 32)
    huf(0, 4, 84, False); galopp(12, takte("Em | C | B", L), 82, False); s.melodie("hoerner", 24, "r 6 E4 2 E4 1 B4 3 | r 6 B4 2 B4 1 F#4 3", 88)
    t = 48; s.ton("schlag", t, 4, 57, 90); s.melodie("hoerner", t, T, 102); s.melodie("posaunen", t, T, 84, -1); galopp(t, k, 88); huf(t, 8, 92); stoss(s, "geigen", t + 36, [(0, 12, "B")], (6, 8, 9), 66, 78, 84, .8)
    t = 144; s.ton("schlag", t, 4, 57, 102); s.melodie(["geigen", "trompeten"], t, T, 104, 1 - 0); s.melodie("geigen2", t, T, 96); s.melodie("hoerner", t, "G4 3 G4 6 E4 3 | D4 3 E4 3 B3 6 | E4 6 C4 6 | E4 6 D#4 3 r 3 | G4 6 G4 6 | E4 6 C4 6 | B3 6 B3 6 | G4 9 r 3", 94); galopp(t, k, 94); huf(t, 8, 98); grund(s, "tuba", t, k, 28, 90, .7); trommel(s, "pauken", t, L, 8, 1, "X.....x..x..", 40, 84)
    # Atem: Cello und Klavier
    t = 240; s.ton("gran", t, 4, 38, 118); f = takte("Em | C | Am | B", L); figur(s, "klavier", t, f, "012345", 2, 40, 62, 1.6); s.melodie("cello", t, "E4 3 B4 6 A4 3 | F#4 3 G4 9 | C5 6 A4 6 | F#4 9 r 3", 86, 0, 1.0); trommel(s, "gran", t + 24, L, 2, 1, "x..o........", 38, 84)
    t = 288; f = takte("C | D | B", L); galopp(t, f, 84, False); figur(s, "bratschen", t + 12, f[1:] and [(a - 12, d, q) for a, d, q in f[1:]], "0", 1, 52, 80, .55, (0, 3, 6, 9)); huf(t, 2, 88, False); trommel(s, "taiko", t + 24, L, 1, 1, "X.XX.XXXXXXX", 50, 100); wirbel(s, "schlag", t + 12, t + 36, 38, 16, 108, .5); s.melodie("hoerner", t, "G4 6 E4 6 | A4 6 F#4 6 | B4 6 D#5 5 r 1", 96); s.melodie("trompeten", t + 24, "r 6 B4 2 B4 1 B4 2 B4 1", 100)
    for q in (324, 420):
        s.ton("schlag", q, 4, 57, 112); s.melodie(["trompeten", "geigen"], q, T, 112, 1); s.melodie(["hoerner", "trompeten"], q, T, 108); s.melodie("posaunen", q, T, 104, -1); flaeche(s, "chor", q, k, 59, 76, 96, .8); galopp(q, k, 100); huf(q, 8, 106); grund(s, "tuba", q, k, 28, 98, .7); trommel(s, "pauken", q, L, 8, 1, "X.....x..x..", 40, 92)
        figur(s, "geigen2", q, k, "2-10-12-10-1", 1, 64, 84, .6, (0, 3, 6, 9))
    t = 516; s.ton("schlag", t + 6, 6, 57, 116)
    for z, d in ((0, 1.5), (3, 1.5), (6, 6)):
        s.ton("gran", t + z, 3, 38, 122); s.ton("taiko", t + z, 2, 45, 120)
        for w, n in (("blech", (52, 59, 64, 67)), ("posaunen", (40, 47)), ("streicher", (52, 59, 64, 67, 76)), ("tuba", (28,))):
            for m in n: s.ton(w, t + z, d, m, 116)
    return s, "Schlacht C – Ritt in die Schlacht"


if __name__ == "__main__":
    for kurz in sys.argv[2:] or ["ta", "tb", "tc", "sa", "sb", "sc"]:
        s, name = globals()[kurz]()
        s.gain = {"streicher": -5, "blech": -3} | ({"celli": 3, "bratschen": 4, "geigen2": 3, "schlag": 2} if kurz[0] == "s" else {"taiko": -5, "gran": -5, "pauken": -5, "baesse": -5, "tuba": -5, "celli": -2})
        x = s.mischen(-15.5 if kurz[0] == "s" else -17)
        np.save(f"{sys.argv[1]}/{kurz}.npy", x.astype("f4"))
        mp3(x, f"{sys.argv[1]}/{name.replace(' – ', '_').replace(' ', '_')}.mp3", name)
        print(kurz, round(x.shape[1] / 44100, 1), "s Spitze %.2f" % abs(x).max(), dict(sorted(s.pegel.items(), key=lambda p: -p[1])), flush=True)
