"""Die uebrige Musik im Stil von Titel A/B und Schlacht A: friedlich (fa, fb, fc), Weltkarte (k0 bis k4), Prolog, Burg, Sieg,
Niederlage, Ausklang der Schlacht. Alles selbst erfunden. Gemeinsam ist das Motiv des Eids (Stufen 1 5 4 2 3).
Aufruf: stuecke.py <Ordner> <Kuerzel ...>. Schreibt <Kuerzel>.npy und .mp3"""
import sys
import numpy as np
from orchester import SR, Stueck, akkord, mp3, nr
from varianten import figur, flaeche, grund, stoss, ta, tb, sa, takte, trommel, wirbel


def rund(x, schlaege, spb):
    """Nachklang hinter dem Ende an den Anfang legen: laeuft ohne Naht im Kreis"""
    n = int(round(schlaege * spb * SR)); y = x[:, :n].copy(); rest = x[:, n:n * 2]
    if y.shape[1] < n: y = np.pad(y, ((0, 0), (0, n - y.shape[1])))
    y[:, :rest.shape[1]] += rest
    return y


def fa():
    """Am Lagerfeuer: Harfe, Oboe, Cello. Warm, kleine Pausen"""
    s = Stueck(76, 21)
    A = "D4 1 A4 1.5 r .5 G4 .5 E4 .5 | F4 2.5 r 1.5 | G4 1 Bb4 1.5 r .5 A4 .5 G4 .5 | A4 2.5 r 1.5 | D5 1 C5 .5 A4 1 r .5 F4 .5 G4 .5 | A4 1 G4 1 r .5 F4 .5 E4 1 | F4 1 G4 .5 A4 .5 E4 1.5 r .5 | D4 2.5 r 1.5"
    B = "F4 1 A4 1 C5 1.5 r .5 | Bb4 .5 A4 .5 G4 2 r 1 | E4 1 G4 1 Bb4 1.5 r .5 | A4 .5 G4 .5 F4 2 r 1 | Bb4 1 A4 .5 G4 .5 F4 1.5 r .5 | C5 1 Bb4 .5 A4 .5 G4 1.5 r .5 | F4 1 E4 .5 F4 .5 G4 1 E4 1 | D4 2.5 r 1.5"
    a = takte("Dm | F:2 Bb:2 | Gm | F:2 A:2 | Dm:2 Bb:2 | F:2 C:2 | Bb:2 A:2 | Dm", 4); b = takte("F | Gm | C | F | Bb | C | Dm:2 A:2 | Dm", 4)
    m = "0-2-4-3-"
    figur(s, "harfe", 0, takte("Dm | Bb", 4), m, .5, 45, 58, 1.6)
    t = 8; s.melodie("oboe", t, A, 74); figur(s, "harfe", t, a, m, .5, 45, 56, 1.6); grund(s, "zupfen", t, a, 38, 62, .4)
    t = 40; s.melodie("cello", t, B, 82, 0); figur(s, "harfe", t, b, m, .5, 45, 54, 1.6); s.melodie("floete", t + 4, "r 3 D5 .5 C5 .5 | r 8 | r 2 A5 .5 G5 .5 F5 1", 52); grund(s, "zupfen", t, b, 38, 60, .4)
    t = 72; s.melodie("geige", t, A, 72, 1); s.melodie("floete", t + 4, "r 2.5 A5 .5 G5 .5 F5 .5 | r 6.5 C6 .5 A5 1 | r 14 A5 .5 F5 .5 D5 1", 50); figur(s, "harfe", t, a, m, .5, 45, 58, 1.6); stoss(s, "bratschen", t, a, (1, 3), 55, 67, 46, .7); grund(s, "zupfen", t, a, 38, 66, .4)
    trommel(s, "gran", t, 4, 8, 1, "o...", 40, 84)
    figur(s, "harfe", 104, takte("Bb | A", 4), m, .5, 45, 54, 1.6); s.melodie("hoerner", 104, "D4 1.5 r .5 F4 1.5 r .5 | E4 1.5 r .5 C#4 1 r 1", 46)
    return s, "Friedlich 1 – Am Lagerfeuer", 112


def fb():
    """Weites Land: wiegender Dreier, Floete und Zupfstreicher, etwas Fernweh"""
    s = Stueck(132, 22); L = 3
    A = "D5 1 A5 1.5 r .5 | G5 1 E5 .5 F5 1 r .5 | A5 1 G5 .5 F5 1 r .5 | E5 2 r 1 | F5 1 C5 1.5 r .5 | D5 1 Bb4 .5 C5 1 r .5 | A4 1 Bb4 .5 G4 1 r .5 | A4 2 r 1"
    A2 = "D5 1 A5 1.5 r .5 | G5 1 E5 .5 F5 1 r .5 | Bb5 1 A5 .5 G5 1 r .5 | A5 2 r 1 | Bb5 1 A5 .5 F5 1 r .5 | G5 1 F5 .5 D5 1 r .5 | E5 1 F5 .5 C#5 1 r .5 | D5 2 r 1"
    a = takte("Dm | Gm:1 F:2 | Dm | C | F | Bb | Gm | A", L); a2 = takte("Dm | C:1 F:2 | Gm | F | Bb | Gm | A | Dm", L)
    c = takte("Bb | F | C | Dm | Bb | F | Gm | A", L); C = "D4 1.5 F4 1 r .5 | A4 2 r 1 | G4 1.5 E4 1 r .5 | F4 2 r 1 | Bb4 1.5 A4 .5 G4 1 | A4 2 r 1 | G4 1.5 F4 .5 D4 1 | E4 2 r 1"
    def wiege(t, f, v):
        grund(s, "zupfen", t, f, 38, v + 8, .4); stoss(s, "zupfen", t, f, (1, 2), 57, 67, v - 8, .4)
    wiege(0, takte("Dm | Dm | Bb | A", L), 58)
    t = 12; s.melodie("floete", t, A, 76); wiege(t, a, 60)
    t = 36; s.melodie("floete", t, A2, 80); s.melodie("cello", t, "D4 2 r 1 | C4 2 r 1 | Bb3 2 r 1 | C4 2 r 1 | D4 2 r 1 | Bb3 2 r 1 | A3 2 r 1 | D4 2 r 1", 60); wiege(t, a2, 62)
    t = 60; s.melodie("hoerner", t, C, 62); figur(s, "harfe", t, c, "024", .5, 45, 56, 1.4); grund(s, "zupfen", t, c, 38, 66, .4)
    t = 84; s.melodie("geigen", t, A, 74); s.melodie("floete", t, A, 62, 0); wiege(t, a, 64); figur(s, "harfe", t, a, "0-4-2-", .5, 57, 50, 1.4); trommel(s, "taiko", t, L, 8, 1, "x.o", 52, 62)
    t = 108; s.melodie("geigen", t, A2, 78); s.melodie("oboe", t, A2, 60, 0); s.melodie("hoerner", t, "r 3 | F4 2 r 1 | r 3 | F4 2 r 1 | D4 2 r 1 | D4 2 r 1 | C#4 2 r 1 | D4 2 r 1".replace("r 3 |", "r 3"), 58); wiege(t, a2, 66); trommel(s, "taiko", t, L, 8, 1, "x.o", 52, 64)
    t = 132; s.melodie("harfe", t, "D5 1 A4 1 F4 1 | D4 2 r 1", 58); wiege(t + 6, takte("Bb | A", L), 54)
    return s, "Friedlich 2 – Weites Land", 144


def fc():
    """Stille Wacht: fast nur Klavier, dann eine einzelne Geige"""
    s = Stueck(66, 23)
    A = "D4 1 A4 2 r 1 | G4 1 E4 .5 F4 1.5 r 1 | F4 .5 G4 .5 A4 1 D5 1 r 1 | C5 1.5 A4 1.5 r 1 | Bb4 1 A4 .5 F4 1.5 r 1 | G4 1 F4 .5 D4 1.5 r 1 | E4 .5 F4 .5 G4 1 E4 1 r 1 | D4 2.5 r 1.5"
    a = takte("Dm | C:2 F:2 | Bb | F | Bb | Gm | A | Dm", 4); m = "0-2-3---"
    def links(t, f, v): figur(s, "klavier", t, f, m, .5, 38, v, 2.0)
    links(0, takte("Dm", 4), 48)
    t = 4; s.melodie("klavier", t, A, 66, 0, 1.2); links(t, a, 48)
    t = 36; s.melodie("geige", t, A, 74, 1); links(t, a, 52); s.melodie("klavier", t + 12, "r 3 A5 .5 F5 .5 | r 12 | r 2 A5 1 D5 1".replace("|", " "), 44); s.melodie("cello", t + 16, "D4 2 r 2 | Bb3 2 r 2 | A3 2 r 2 | D4 2.5 r 1.5", 62)
    t = 68; b = takte("F | C | Gm | Dm | Bb | F | Gm:2 A:2 | Dm", 4); s.melodie("klavier", t, "C5 1 A4 1 r 2 | G4 1 E4 1 r 2 | Bb4 1 G4 .5 A4 1 r 1.5 | F4 2 r 2 | D5 1 Bb4 1 r 2 | C5 1 A4 1 r 2 | Bb4 1 G4 1 A4 1 C#5 1 | D5 2 r 2", 62); links(t, b, 48); s.melodie("floete", t, "r 2 A5 .5 G5 .5 F5 1 | r 6 D5 .5 E5 .5 F5 1 | r 6 F5 .5 G5 .5 A5 1".replace("|", " "), 48)
    trommel(s, "gran", 36, 4, 8, 1, "o...", 40, 78)
    return s, "Friedlich 3 – Stille Wacht", 100


def karte(stufe):
    """Weltkarte: ein Reiselied. Mit jedem Abschnitt des Feldzugs kommen Stimmen dazu"""
    s = Stueck(192, 30); L = 6
    A = "A4 3 E5 3 | D5 2 B4 1 C5 2 r 1 | C5 2 D5 1 E5 2 G5 1 | E5 4 r 2 | A5 3 G5 2 E5 1 | F5 2 E5 1 D5 2 r 1 | C5 2 D5 1 B4 2 r 1 | A4 4 r 2"
    B = "C5 2 D5 1 E5 2 r 1 | F5 2 E5 1 D5 2 r 1 | E5 2 D5 1 C5 2 B4 1 | A4 4 r 2 | D5 2 E5 1 F5 2 A5 1 | G5 2 E5 1 C5 2 r 1 | D5 2 C5 1 B4 2 G#4 1 | A4 4 r 2"
    a = takte("Am | G:3 C:3 | F:3 C:3 | Am:3 Em:3 | F:3 C:3 | Dm | Dm:3 E:3 | Am", L); b = takte("C | Dm | Em | Am | Dm | C | Dm:3 E:3 | Am", L)
    v = 1 + .05 * stufe
    for i, (t, m, f) in enumerate(((0, A, a), (48, B, b), (96, A, a))):
        figur(s, "zupfen", t, f, "021", 1, 45, 66 * v, .55, (0,)); figur(s, "harfe", t, f, "024", 1, 57, 46 * v, 1.4)
        s.melodie(("floete", "oboe", "floete")[i], t, m, 74); trommel(s, "taiko", t, L, 8, 1, "x..o..", 52, 58 + 5 * stufe)
        if stufe > 0 and i > 0: s.melodie("geige", t, m, 66, 0 if i == 1 else 0)
        if stufe > 1: figur(s, "celli", t, f, "0-1", 1, 41, 74, .5, (0,)); trommel(s, "schlag", t, L, 8, .5, "o.....o...oo", 38, 58)
        if stufe > 2 and i != 0: s.melodie("hoerner", t, m, 74, -1); figur(s, "bratschen", t, f, "010212", 1, 50, 62, .5, (0, 3))
        if stufe > 3: trommel(s, "gran", t, L, 8, 1, "X.....", 40, 82); grund(s, "baesse", t, f, 28, 78, .5)
        if stufe > 3 and i == 2: s.melodie("trompeten", t, m, 84); s.melodie("geigen", t, m, 80)
    return s, f"Weltkarte {stufe + 1} – Unterwegs", 144


def prolog():
    """Laenge und Wechsel nach prologue.gd: Frieden, Dunkelheit, Eid"""
    s = Stueck(72, 40)
    f = takte("Dm | F | Gm | Dm:2 A:2 | Dm", 4); figur(s, "harfe", 0, f, "0-2-4-3-", .5, 45, 58, 1.6); s.melodie("oboe", 2, "D4 1 A4 1.5 r .5 G4 .5 E4 .5 F4 2 r 1 | Bb4 1 A4 .5 G4 .5 D4 1 r 1 | F4 1 E4 2 D4 2 r 1", 70) # bis 16,7 s
    t = 20; g = takte("Dm | Bb | Gm | A", 4); s.melodie("cello", t, "D4 2 F4 1.5 r .5 | D4 1 E4 .5 F4 .5 Bb3 1.5 r .5 | G4 1.5 F4 .5 D4 1.5 r .5 | E4 1 C#4 2 r 1", 84); figur(s, "celli", t, g, "0", .5, 38, 64, .5, ()); trommel(s, "gran", t, 4, 4, .5, "x.o.....", 38, 84); flaeche(s, "zittern", t + 8, takte("Gm | A", 4), 55, 67, 58)
    s.ton("gran", 37.0, 3, 38, 84); s.melodie("cello", 37.2, "F4 1 E4 .5 D4 1.2", 78); s.melodie("harfe", 37.2, "D3 .5 A3 .5 D4 .5 F4 1.2", 52) # 31 s: sein Gesicht, die Trauer
    E = 40.08; s.ton("gran", E, 4, 38, 116); s.ton("schlag", E, 4, 57, 74); flaeche(s, "zittern", E + .8, takte("Dm | A", 4), 50, 64, 60); s.melodie("klavier", E + 1.8, "D5 1 A4 1.5 r .5 G4 1 E4 1.5", 60) # 31 s: das Feuer erlischt
    t = 48.88; h = takte("Bb | Gm | A | A", 4); figur(s, "celli", t, h, "0010", .5, 38, 84, .55, (0,)); s.melodie(["posaunen", "tuba"], t, "Bb2 3 r 1 | G2 3 r 1 | A2 3 r 1 | A2 3 r 1", 84); s.melodie("hoerner", t, "D4 1.5 F4 .5 D4 1 r 1 | G4 1.5 Bb4 .5 G4 1 r 1 | A4 1 C#5 1 E5 1 r 1 | E5 3 r 1", 88); trommel(s, "taiko", t, 4, 4, .5, "X..x..x.", 45, 84); wirbel(s, "schlag", t + 12, t + 16, 38, 14, 96); wirbel(s, "pauken", t + 13, t + 16, 45, 24, 104)
    wirbel(s, "schlag", 64.88, 66.4, 38, 80, 104)
    # 55,4 s: die letzte Glut. Klavier allein, darunter ein Herzschlag
    t = 66.48; s.ton("gran", t, 4, 38, 96); s.melodie("klavier", t + .8, "D5 1 A5 1.4 G5 .5 E5 .5 F5 1.6 E5 .5 D5 1.3", 66); s.melodie("klavier", t + .8, "D3 .5 A3 .5 D4 1.4 Bb2 .5 F3 .5 Bb3 1.2 A2 .5 E3 .5 A3 1.2", 48)
    for z, v in ((2.4, 60), (2.75, 48), (4.8, 66), (5.15, 54), (6.6, 74), (6.95, 60)): s.ton("gran", t + z, 1, 38, v)
    # 61,9 s: seine Augen. Horn allein, dann faengt die Klinge Feuer, und alles laeuft hinauf
    t = 74.28; s.melodie("hoerner", t, "D4 .8 A4 1.3", 76); s.melodie("harfe", t, "D3 .4 A3 .4 D4 .4 F4 .4 A4 .6", 60)
    z = t + 2.3; s.ton("gran", z, 3, 38, 112); s.ton("schlag", z, 3, 57, 78); wirbel(s, "schlag", z, t + 5, 38, 34, 96)
    for i, n in enumerate((50, 53, 55, 57, 58, 60, 61, 64)): s.ton("celli", z + i * .34, .32, n, 78 + 4 * i); s.ton("geigen", z + i * .34, .32, n + 12, 74 + 4 * i); s.ton("bratschen", z + i * .34, .32, n + 7 if n + 7 < 70 else n, 60 + 4 * i)
    s.melodie("trompeten", t + 4.3, "A4 .24 A4 .24 A4 .24", 92)
    # 66,1 s: das Heldenbild. Das Motiv des Eids mit vollem Orchester. 70,3 s: auf dem Gipfel. 72,1 s: der Name, in Dur
    t = 79.32; T = "D4 1 A4 1.5 G4 .5 E4 .5 F4 .5 A4 1.04 | Bb4 1 C5 1.16"
    k = [(0, 2.5, "Dm"), (2.5, 1, "C"), (3.5, 1.54, "F"), (5.04, 1, "Bb"), (6.04, 1.16, "C")]
    s.melodie(["hoerner", "trompeten"], t, T, 104); s.melodie("geigen", t, T, 98, 1); s.melodie("posaunen", t, T, 88, -1); flaeche(s, "chor", t, k, 57, 74, 88, .92); flaeche(s, "bratschen", t, k, 50, 62, 78, .9)
    for z, d, a in k:
        n = akkord(a)[0]; s.ton("baesse", t + z, d * .92, n + 24 + (12 if n < 4 else 0), 96); s.ton("tuba", t + z, d * .9, n + 24 + (12 if n < 4 else 0), 84); s.ton("gran", t + z, 2, 38, 112)
    s.ton("schlag", t, 4, 57, 104); s.ton("schlag", t + 5.04, 4, 57, 92); figur(s, "celli", t, k, "00100010", .25, 38, 84, .6, (0, 4)); trommel(s, "taiko", t, 1, 7, .5, "Xx", 45, 88); wirbel(s, "schlag", t + 6.04, t + 7.2, 38, 56, 104)
    t = 86.52; s.ton("schlag", t, 5, 57, 112); s.ton("schlag", t, 5, 49, 100); s.ton("gran", t, 4, 38, 118)
    def dur(z, d, v):
        for w, n in (("hoerner", (50, 57, 66)), ("posaunen", (38, 45, 50)), ("trompeten", (62, 69)), ("geigen", (74, 78, 81)), ("bratschen", (57, 62)), ("chor", (57, 62, 66, 69)), ("baesse", (26, 38)), ("tuba", (38,))):
            for q in n: s.ton(w, z, d, q, v)
    dur(t, 2.3, 100); s.melodie("harfe", t + .5, "D4 .25 F#4 .25 A4 .25 D5 .25 F#5 .25 A5 .8", 70); s.melodie("trompeten", t + 1, "D5 .5 A5 1 G5 .33 E5 .33", 90); trommel(s, "taiko", t + 1, 1, 1, .5, "xx", 45, 78)
    s.ton("gran", t + 2.6, 3, 38, 112); s.ton("schlag", t + 2.6, 5, 57, 90); dur(t + 2.6, 1.7, 94); s.melodie("harfe", t + 4.2, "F#4 .4 A4 .4 D5 1.2", 58)
    return s, "Prolog", 0


def burg():
    """Zwischen den Wellen: wachsam, gezupfte Baesse, gedaempfte Trommel"""
    s = Stueck(92, 50)
    A = "G4 1 D5 1.5 r .5 C5 .5 A4 .5 | Bb4 2 r 2 | Eb5 1 D5 .5 C5 .5 Bb4 1 r 1 | A4 2 r 2 | G4 1 Bb4 1 D5 1.5 r .5 | F5 1 Eb5 .5 D5 .5 C5 1 r 1 | Bb4 1 A4 .5 Bb4 .5 F#4 1 r 1 | G4 2.5 r 1.5"
    a = takte("Gm | Gm | Cm | D | Gm | Bb:2 F:2 | Gm:2 D:2 | Gm", 4)
    for t, wer, o in ((8, "hoerner", 0), (40, "klavier", 0), (72, "geige", 0)):
        s.melodie(wer, t, A, 72, o); figur(s, "zupfen", t, a, "0-2-1-2-", .5, 43, 66, .5, (0,)); grund(s, "zupfen", t, a, 31, 74, .4); trommel(s, "gran", t, 4, 8, .5, "x.....o.", 40, 76); trommel(s, "schlag", t, 4, 8, .25, "o...........oo.o", 38, 56)
    figur(s, "zupfen", 0, takte("Gm | Gm", 4), "0-2-1-2-", .5, 43, 62, .5, (0,)); s.melodie("oboe", 72 + 4, "r 2 D5 .5 C5 .5 Bb4 1 | r 6 F#4 .5 G4 .5 A4 1", 58); figur(s, "harfe", 72, a, "0-2-4-2-", .5, 55, 46, 1.4)
    return s, "Wellenmodus – Auf der Mauer", 104


def burgk():
    """Belagerung: wie der Sturmangriff, aber eigene Melodie und schwerere Schlaege"""
    s = Stueck(138, 51)
    T = "G4 1.5 D5 .5 C5 1 A4 1 | Bb4 3 r 1 | C5 1.5 Eb5 .5 D5 1 C5 1 | D5 3 r 1 | G4 1.5 Bb4 .5 D5 2 | F5 1.5 Eb5 .5 C5 2 | Bb4 1 A4 1 G4 1 F#4 1 | G4 3 r 1"
    k = takte("Gm | Gm | Cm | D | Gm | F | Gm:2 D:2 | Gm", 4); d = takte("Gm | Gm | Eb | D", 4)
    def jagd(t, f, v):
        figur(s, "celli", t, f, "0010012101001210", .5, 38, v, .5, (0, 3, 6, 8, 11, 14)); figur(s, "baesse", t, f, "0--0--0-", .5, 26, v + 4, .6, (0,)); figur(s, "bratschen", t, f, "0000100020001010", .25, 50, v - 12, .6, (0, 4, 8, 12))
    def pauk(t, n, v): trommel(s, "taiko", t, 4, n, .5, "X.xXX.xx", 45, v); trommel(s, "gran", t, 4, n, .5, "X...X.x.", 38, v + 4); trommel(s, "schlag", t, 4, n, .25, "x.oox.oox.oox.xx", 38, v - 34)
    jagd(0, d, 84); pauk(0, 4, 88); stoss(s, "posaunen", 8, d[2:] and [(a - 8, x, y) for a, x, y in d[2:]], (0, 1.5), 38, 50, 94, .35); wirbel(s, "schlag", 14, 16, 38, 28, 88)
    t = 16; s.ton("schlag", t, 4, 57, 96); s.melodie(["hoerner", "posaunen"], t, T, 102, -1); s.melodie("hoerner", t, T, 98); jagd(t, k, 90); pauk(t, 8, 94); s.melodie("trompeten", t + 4, "r 2 D5 .5 D5 .5 G5 1", 90); s.melodie("trompeten", t + 12, "r 2 A4 .33 A4 .33 A4 .34 D5 1", 92)
    t = 48; s.ton("gran", t, 4, 38, 116); s.melodie("klavier", t, "G4 1 D5 1 r 2 | C5 1 A4 .5 Bb4 1 r 1.5 | Eb5 1 D5 1 r 2 | A4 1 F#4 1 r 2", 78); trommel(s, "gran", t, 4, 4, .5, "x.o.....", 38, 84); figur(s, "celli", t + 8, takte("Cm | D", 4), "0", .5, 38, 76, .5, ()); wirbel(s, "schlag", t + 8, t + 16, 38, 14, 104); wirbel(s, "pauken", t + 12, t + 16, 38, 26, 106)
    t = 64; s.ton("schlag", t, 4, 57, 108); s.melodie(["trompeten", "geigen"], t, T, 110); s.melodie("geigen", t, T, 100, 1); s.melodie(["hoerner", "posaunen"], t, T, 104, -1); flaeche(s, "chor", t, k, 55, 75, 96, .8); jagd(t, k, 98); pauk(t, 8, 104); grund(s, "tuba", t, k, 26, 96, .7); trommel(s, "pauken", t, 4, 8, .5, "X..x..x.", 38, 90)
    return s, "Wellenmodus – Belagerung", 96


def vharoth():
    """Der letzte Waechter: das Motiv des Eids gross und traurig, schwerer Marsch, Chor, in der Mitte eine einsame Geige"""
    s = Stueck(128, 90)
    T = "C4 2 G4 2 | F4 1.5 D4 .5 Eb4 2 | Ab4 2 G4 1 F4 1 | G4 3 r 1 | C5 2 Bb4 1 Ab4 1 | G4 1.5 F4 .5 Eb4 2 | F4 1 Eb4 1 D4 1 B3 1 | C4 3 r 1"
    U = "Eb4 2 C4 2 | D4 1.5 Bb3 .5 C4 2 | F4 2 Eb4 1 C4 1 | B3 3 r 1 | Eb4 2 G4 1 Eb4 1 | Bb4 1.5 Bb4 .5 G4 2 | Ab4 1 G4 1 G4 1 F4 1 | Eb4 3 r 1" # zweite Stimme
    k = takte("Cm | Bb:2 Cm:2 | Fm:2 Cm:1 Fm:1 | G | Cm:2 Eb:1 Ab:1 | Eb:2 Cm:2 | Fm:1 Cm:1 G:2 | Cm", 4); d = takte("Cm | Ab | Fm | G", 4)
    def marsch(t, f, v, voll=False):
        figur(s, "celli", t, f, "00100010", .5, 36, v, .55, (0, 4)); figur(s, "baesse", t, f, "0---0-0-", .5, 24, v + 4, .7, (0,))
        if voll: figur(s, "bratschen", t, f, "0121012101210121", .25, 48, v - 12, .6, (0, 8)); figur(s, "geigen2", t, f, "2-1-2-0-", .25, 63, v - 22, .6, (0,))
    def pauk(t, n, v, dicht=False):
        trommel(s, "gran", t, 4, n, .5, "X...X.x.", 36, v + 4); trommel(s, "taiko", t, 4, n, .5, "X..xX.xx" if dicht else "X...X..x", 43, v)
        if dicht: trommel(s, "schlag", t, 4, n, .25, "x...x.xxx...x.oo", 38, v - 32); trommel(s, "pauken", t, 4, n, .5, "X...X...", 36, v - 10)
    # Drei Schlaege wie an ein Tor, der Chor antwortet
    for z in (0, 4, 8): s.ton("gran", z, 3, 36, 116); s.ton("taiko", z, 2, 41, 108); s.ton("tuba", z, 1.5, 24, 100); s.ton("klavier", z, 2.5, 24, 92); s.ton("klavier", z, 2.5, 36, 88)
    s.ton("schlag", 0, 4, 57, 92); flaeche(s, "chor", 1, [(0, 2.4, "Cm"), (4, 2.4, "Ab"), (8, 2.4, "G")], 55, 72, 84); figur(s, "celli", 4, takte("Ab | G | G", 4), "0", .5, 36, 72, .5, ()); wirbel(s, "schlag", 12, 16, 38, 20, 96); s.melodie(["hoerner", "posaunen"], 12, "G3 1 B3 1 D4 1.5 r .5", 92)
    t = 16; s.ton("schlag", t, 4, 57, 102); s.melodie(["hoerner", "posaunen"], t, T, 102); s.melodie("posaunen", t, T, 92, -1); marsch(t, k, 88); pauk(t, 8, 92); s.melodie("geigen", t + 12, "r 1 G5 1 F5 .5 D5 .5 r 1", 78); s.melodie("geigen", t + 28, "r 1 Eb5 1 D5 .5 C5 .5 r 1", 78)
    t = 48; s.ton("schlag", t, 4, 57, 106); s.melodie(["trompeten", "hoerner"], t, T, 104); s.melodie("geigen", t, T, 98, 1); s.melodie("hoerner", t, U, 88); flaeche(s, "chor", t, k, 55, 73, 88, .8); marsch(t, k, 92, True); pauk(t, 8, 98, True); grund(s, "tuba", t, k, 24, 90, .7)
    # Der Mensch hinter dem Helm: Geige allein, Harfe, ein muedes Herz
    t = 80; s.ton("gran", t, 4, 36, 118); s.ton("schlag", t, 4, 57, 90); f = takte("Ab | Eb | Fm | Cm | Ab | Fm | G | G", 4)
    s.melodie("geige", t, "r 1 C5 1.5 Eb5 1 r .5 | Bb4 1 G4 2 r 1 | r 1 Ab4 1 C5 1.5 r .5 | G4 1 Eb4 2 r 1 | C5 1 Eb5 1 G5 1.5 r .5 | F5 1 C5 .5 Ab4 1.5 r 1 | G4 1 B4 1 D5 1.5 r .5 | F5 1 D5 1 B4 1 r 1", 92); figur(s, "harfe", t, f, "0-2-4-2-", .5, 44, 56, 1.5); trommel(s, "gran", t + 4, 4, 7, .5, "x.o.....", 36, 80); s.melodie("cello", t + 16, "Ab3 2 r 2 | F3 2 r 2 | G3 2 r 2 | G3 2 r 2", 76)
    figur(s, "celli", t + 24, takte("G | G", 4), "0", .5, 36, 78, .5, ()); wirbel(s, "schlag", t + 24, t + 32, 38, 12, 108); wirbel(s, "pauken", t + 28, t + 32, 43, 24, 104); trommel(s, "taiko", t + 28, 4, 1, .25, "X.X.X.X.XXXXXXXX", 45, 96)
    for rep in (0, 32):
        t = 112 + rep; s.ton("schlag", t, 4, 57, 112); s.melodie(["trompeten", "geigen"], t, T, 112, 1 if rep else 0); s.melodie(["trompeten", "hoerner"], t, T, 106); s.melodie("posaunen", t, T, 104, -1); s.melodie("hoerner", t, U, 98); flaeche(s, "chor", t, k, 55, 76, 102, .84); marsch(t, k, 98, True); pauk(t, 8, 104, True); grund(s, "tuba", t, k, 24, 98, .7)
        if rep: s.melodie("geigen", t, U, 92, 1)
    return s, "Vharoth – Der letzte Wächter", 176


def sieg():
    s = Stueck(96, 60); s.melodie(["trompeten", "hoerner"], 0, "D4 .5 D4 .25 D4 .25 A4 1 G4 .5 A4 .5 B4 1", 104); wirbel(s, "schlag", 3, 4, 38, 30, 96); s.ton("schlag", 0, 3, 57, 100); s.ton("schlag", 4, 4, 57, 108); s.melodie("geigen", 4, "D5 2 C#5 .5 D5 .5 E5 1 F#5 3 r 1", 100); s.melodie(["trompeten", "hoerner"], 4, "D5 2 C#5 .5 D5 .5 E5 1 F#5 3 r 1", 104, -0)
    k = takte("D:2 G:1 A:1 | D", 4); flaeche(s, "chor", 4, k, 57, 76, 94); flaeche(s, "posaunen", 4, k, 45, 60, 92); grund(s, ["baesse", "tuba"], 4, k, 28, 94); trommel(s, "gran", 0, 4, 3, 1, "X...", 40, 104); trommel(s, "pauken", 4, 4, 1, .5, "X.x.X.xx", 38, 92); s.melodie("harfe", 10, "D5 .25 F#5 .25 A5 .25 D6 2", 74)
    return s, "Sieg", 0


def niederlage():
    s = Stueck(60, 61); s.ton("gran", 0, 3, 38, 100); s.melodie("hoerner", 0, "D4 1 A4 1.5 r .5 G4 .5 E4 .5 F4 2 r 1", 74); s.melodie("cello", 7, "D4 1 C4 1 Bb3 1.5 r .5 A3 1 C#4 1 D4 3", 84); figur(s, "harfe", 7, takte("Bb:2 Gm:2 | A:2 Dm:3", 4), "0123", .5, 45, 52, 1.5); s.ton("gran", 11, 3, 38, 74); s.melodie("klavier", 13, "A4 .5 F4 .5 D4 3", 52)
    return s, "Niederlage", 0


def ende():
    """Die Abloesung: Klavier allein, das Cello antwortet, dann geht die Sonne auf und alle spielen. Moll wird Dur, zuletzt wieder das Klavier"""
    s = Stueck(72, 91); m = "0-2-4-3-"
    A = "D4 1 A4 1.5 r .5 G4 1 | E4 .5 F4 1.5 r 2 | F4 1 A4 1.5 r .5 G4 1 | E4 2.5 r 1.5 | D4 1 A4 1.5 r .5 C5 1 | Bb4 .5 A4 1.5 r 2 | G4 1 F4 .5 E4 1 r .5 C#4 1 | D4 2.5 r 1.5"
    B = "F4 1 C5 1.5 r .5 Bb4 1 | A4 .5 G4 1.5 r 2 | G4 1 D5 1.5 r .5 C5 1 | A4 2.5 r 1.5 | Bb4 1 F5 1 r .5 D5 .5 C5 1 | A4 1 F4 1.5 r 1.5 | G4 .5 A4 .5 Bb4 1 A4 1 G4 .5 r .5 | A4 2.5 r 1.5"
    H = "D4 1 A4 1.5 r .5 G4 1 | E4 .5 F#4 1.5 r 1 A4 1 | B4 1 A4 1 r .5 F#4 .5 D4 1 | E4 2.5 r 1.5 | D4 1 A4 1.5 r .5 D5 1 | C#5 .5 B4 1.5 r .5 A4 .5 G4 1 | F#4 1 G4 .5 A4 1 r .5 E4 1 | D4 2.5 r 1.5"
    a = takte("Dm | F | Dm:2 Bb:2 | A | Dm | Gm | Gm:2 A:2 | Dm", 4); b = takte("F | C | Gm | F | Bb | F | Gm | A", 4); h = takte("D | D | G:2 D:2 | A | D | G | D:2 A:2 | D", 4)
    t = 0; s.melodie("klavier", t, A, 66, 0, 1.1); grund(s, "klavier", t, a, 38, 46, .6)
    t = 32; s.melodie("cello", t, A, 80, 0); figur(s, "harfe", t, a, m, .5, 45, 52, 1.5); s.melodie("klavier", t + 5, "r 1 D5 .5 C5 .5 | r 8 | r 5 D5 .5 E5 .5 | r 8 | r 3 A5 .5 F5 .5", 50)
    t = 64; s.melodie("geige", t, B, 78, 0); s.melodie("cello", t, "F3 1.5 r 2.5 | E3 1.5 r 2.5 | D3 1.5 r 2.5 | C3 1.5 r 2.5 | D3 1.5 r 2.5 | C3 1.5 r 2.5 | Bb2 1.5 r 2.5 | A2 1.5 C#3 1.5 r 1", 68); figur(s, "harfe", t, b, m, .5, 45, 56, 1.5); grund(s, "zupfen", t, b, 38, 62, .4)
    wirbel(s, "pauken", 94, 96, 45, 24, 74); trommel(s, "gran", 96, 4, 8, 1, "o...", 38, 78)
    t = 96; s.melodie("hoerner", t, H, 84); s.melodie("geigen", t, H, 82, 1); stoss(s, "bratschen", t, h, (0, 1, 2, 3), 55, 72, 58, .55); grund(s, "baesse", t, h, 28, 74, .8); figur(s, "harfe", t, h, "0-2-4-2-", .5, 50, 62, 1.4)
    t = 128; s.melodie("trompeten", t, H, 74); s.melodie("geigen", t, H, 86, 1); s.melodie("floete", t, H, 62, 1); s.melodie("hoerner", t, "F#4 1.5 r 2.5 | A4 1.5 r 2.5 | G4 1.5 r .5 F#4 1.5 r .5 | E4 1.5 r 2.5 | F#4 1.5 r 2.5 | G4 1.5 r 2.5 | A4 1.5 r .5 G4 1.5 r .5 | F#4 2.5 r 1.5", 76)
    stoss(s, "bratschen", t, h, (0, 1, 2, 3), 55, 72, 62, .55); grund(s, "baesse", t, h, 28, 80, .8); grund(s, "celli", t, h, 40, 70, .7); figur(s, "harfe", t, h, "0-2-4-2-", .5, 50, 64, 1.4); trommel(s, "gran", t, 4, 8, 1, "o.o.", 38, 80)
    t = 160; s.melodie("klavier", t, H, 62, 0, 1.1); grund(s, "klavier", t, h, 38, 46, .6); s.melodie("oboe", t + 16, "r 2 F#4 1.5 r .5 | r 1 D5 1.5 r 1.5 | r 8", 48)
    return s, "Die Ablösung", 192


def aus():
    """Ausklang der Schlacht: letzter Schlag, das Horn atmet aus, die Harfe fuehrt in die friedliche Musik"""
    s = Stueck(76, 70); s.ton("gran", 0, 3, 38, 104); s.ton("pauken", 0, 2, 38, 84); s.ton("schlag", 0, 4, 57, 62)
    for z, v in ((1, 70), (1.5, 62), (3, 54), (3.5, 46), (5, 36), (7, 28)): s.ton("gran", z, 1.5, 40, v + 6)
    s.melodie("hoerner", 1, "D4 1 A4 2 r .5 G4 .5 E4 .5 F4 2", 66); s.melodie("cello", 5, "D4 1 C4 .5 Bb3 1.5 r .5 A3 1 D4 2", 66); figur(s, "harfe", 4, takte("Dm:2 Bb:2 | F:2 Dm:2", 4), "0-2-4-3-", .5, 45, 50, 1.6)
    return s, "Ausklang der Schlacht", 0


STUECKE = dict(vharoth=vharoth, fa=fa, fb=fb, fc=fc, prolog=prolog, burg=burg, burgk=burgk, sieg=sieg, niederlage=niederlage, ende=ende, aus=aus, **{f"k{i}": (lambda i=i: karte(i)) for i in range(5)})
RUHIG = {"celli": -2, "zupfen": 3, "taiko": -5, "gran": -4, "baesse": -4, "hoerner": -1, "geige": -1, "schlag": 1}
WILD = {"streicher": -5, "blech": -3, "celli": 3, "bratschen": 4, "geigen2": 3, "schlag": 2}


def titel():
    """Beide Titel als ein Stueck: Der Schwur geht in den Aufbruch ueber, der Aufbruch wieder in den Schwur"""
    teile = []
    for f in (ta, tb):
        s, _ = f(); s.gain = {"streicher": -5, "blech": -3, "taiko": -5, "gran": -5, "pauken": -5, "baesse": -5, "tuba": -5, "celli": -2}
        teile.append(s.mischen(-17))
    a, b = teile; an = int(3.4 * SR); bn = int(1.6 * SR) # so weit greifen die Teile ineinander
    y = np.zeros((2, a.shape[1] + b.shape[1] - an)); y[:, :a.shape[1]] += a; y[:, a.shape[1] - an:] += b
    n = y.shape[1] - bn; y[:, :bn] += y[:, n:]
    return y[:, :n]


if __name__ == "__main__":
    for kurz in sys.argv[2:]:
        if kurz == "titel":
            x, name = titel(), "Titel – Der Schwur und der Aufbruch"
        elif kurz[:2] == "sa":
            s, name = sa(int(kurz[2])); s.gain = WILD; x = s.mischen(-15.5)
        else:
            s, name, ende = STUECKE[kurz](); s.gain = WILD if kurz in ("burgk", "sieg", "vharoth") else RUHIG
            x = s.mischen(-15.5 if kurz in ("burgk", "vharoth") else -17 if kurz in ("sieg", "prolog", "ende") else -21)
            if ende: x = rund(x, ende, s.spb)
        np.save(f"{sys.argv[1]}/{kurz}.npy", x.astype("f4")); mp3(x, f"{sys.argv[1]}/{kurz}.mp3", name)
        n = SR * 8; print(kurz, name, round(x.shape[1] / SR, 1), "s", round(float(abs(x).max()), 2), [int(20 * np.log10(np.sqrt((x[:, i:i + n] ** 2).mean()) + 1e-9)) for i in range(0, x.shape[1] - n // 2, n)], flush=True)
