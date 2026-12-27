#!/usr/bin/env python3
"""Zeichnet die Planungskarten fuer Kapitel 1 und 2 als SVG. Einheiten wie in levels.gd, Norden ist oben."""
import math, random, sys
from pathlib import Path

class Karte:
    def __init__(k, grund, rand):
        k.o = []; k.oben = []
        k.o.append(f'<rect x="-125" y="-125" width="250" height="250" rx="6" fill="{grund}" stroke="{rand}" stroke-width="2"/>')
    def add(k, t): k.o.append(t)
    def pfad(k, p, farbe, breite, strich="", glatt=True):
        d = f'M{p[0][0]},{p[0][1]}'
        if glatt and len(p) > 2:
            for i in range(1, len(p) - 1):
                mx, my = (p[i][0] + p[i+1][0]) / 2, (p[i][1] + p[i+1][1]) / 2
                d += f' Q{p[i][0]},{p[i][1]} {mx},{my}'
            d += f' L{p[-1][0]},{p[-1][1]}'
        else:
            d += ''.join(f' L{x},{y}' for x, y in p[1:])
        k.add(f'<path d="{d}" fill="none" stroke="{farbe}" stroke-width="{breite}" stroke-linecap="round" stroke-linejoin="round" {f"stroke-dasharray={chr(34)}{strich}{chr(34)}" if strich else ""}/>')
    def fleck(k, x, y, r, farbe, saat=1, op=1.0, ry=None):
        z = random.Random(saat); n = 11; ry = ry or r
        p = [(x + math.cos(i/n*6.283)*r*z.uniform(.85, 1.12), y + math.sin(i/n*6.283)*ry*z.uniform(.85, 1.12)) for i in range(n)]
        m = [((p[i][0]+p[(i+1)%n][0])/2, (p[i][1]+p[(i+1)%n][1])/2) for i in range(n)]
        d = f'M{m[-1][0]:.1f},{m[-1][1]:.1f}' + ''.join(f' Q{p[i][0]:.1f},{p[i][1]:.1f} {m[i][0]:.1f},{m[i][1]:.1f}' for i in range(n))
        k.add(f'<path d="{d}Z" fill="{farbe}" opacity="{op}"/>')
    def wald(k, x, y, r, a="#3f7a3c", b="#2f6232", saat=1):
        z = random.Random(saat)
        for i in range(int(r*1.7)):
            w = z.uniform(0, 6.283); d = r*math.sqrt(z.random())
            k.add(f'<circle cx="{x+math.cos(w)*d:.1f}" cy="{y+math.sin(w)*d:.1f}" r="{z.uniform(2,3.2):.1f}" fill="{a if i%2 else b}"/>')
    def huegel(k, x, y, r, farbe="#a9b46a"):
        for q, f in ((r, .55), (r*.72, .8), (r*.45, 1)):
            k.add(f'<ellipse cx="{x}" cy="{y}" rx="{q}" ry="{q*.8}" fill="{farbe}" opacity="{f}" stroke="#6b6a3f" stroke-width=".6"/>')
    def schild(k, x, y, t, farbe="#fff", gross=6.2, anker="middle"):
        k.oben.append(f'<text x="{x}" y="{y}" text-anchor="{anker}" font-size="{gross}" font-weight="700" fill="{farbe}" stroke="#1b1524" stroke-width="1.5" paint-order="stroke">{t}</text>')
    def dorf(k, x, y, name, farbe, dy=17):
        k.add(f'<circle cx="{x}" cy="{y}" r="10.5" fill="#cdb487" stroke="{farbe}" stroke-width="2"/>')
        for a, b in ((-4, -3), (4, -2), (0, 4)):
            k.add(f'<path d="M{x+a-3},{y+b+1.5} v-3 l3,-2.6 l3,2.6 v3z" fill="#8a4b2c" stroke="#3b2417" stroke-width=".6"/>')
        k.schild(x, y + dy, name)
    def feind(k, x, y, art):
        """art: F Front, S Schuetzen, R Schnelle, K Schwere"""
        k.oben.append(f'<circle cx="{x}" cy="{y}" r="4.3" fill="#c22f2f" stroke="#fff" stroke-width=".9"/><text x="{x}" y="{y+2.1}" text-anchor="middle" font-size="5.8" font-weight="700" fill="#fff">{art}</text>')
    def nummer(k, x, y, n):
        k.oben.append(f'<circle cx="{x}" cy="{y}" r="5.6" fill="#ffd45c" stroke="#1b1524" stroke-width="1.1"/><text x="{x}" y="{y+2.6}" text-anchor="middle" font-size="7.4" font-weight="700" fill="#1b1524">{n}</text>')
    def pfeil(k, p, farbe="#ff4a3d", breite=2.4):
        k.pfad(p, farbe, breite, "5 3")
        (x0, y0), (x, y) = p[-2], p[-1]; w = math.atan2(y-y0, x-x0)
        q = [(x+math.cos(w+a)*b, y+math.sin(w+a)*b) for a, b in ((0, 6), (2.4, 4.5), (-2.4, 4.5))]
        k.add('<polygon points="' + ' '.join(f'{a:.1f},{b:.1f}' for a, b in q) + f'" fill="{farbe}"/>')
    def start(k, x, y, dy=14):
        k.oben.append(f'<path d="M{x-6},{y-6} h12 v7 q0,5 -6,8 q-6,-3 -6,-8z" fill="#2b62c9" stroke="#fff" stroke-width="1.2"/>')
        k.schild(x, y + dy, "Start", "#bcd6ff")
    def turm(k, x, y, farbe="#ffb52e"):
        k.oben.append(f'<path d="M{x-3},{y+6} l1,-10 h4 l1,10z" fill="#8f8fa3" stroke="#1b1524" stroke-width=".8"/><path d="M{x},{y-13} q5,6 0,9 q-5,-3 0,-9z" fill="{farbe}" stroke="#1b1524" stroke-width=".6"/>')
    def svg(k):
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-127 -127 254 254" font-family="DejaVu Sans, sans-serif">' + ''.join(k.o + k.oben) + '</svg>'

def kapitel1():
    k = Karte("#8fb562", "#4c6b34"); weg = "#d8c08a"
    k.pfad([(6,-124),(18,-92),(10,-60),(2,-20),(14,14),(24,44),(10,84),(16,124)], "#3f86c4", 15)
    k.pfad([(6,-124),(18,-92),(10,-60),(2,-20),(14,14),(24,44),(10,84),(16,124)], "#5fa6dd", 9)
    for p in ([(-98,92),(-80,74),(-64,58),(-30,38),(0,34),(22,33),(45,42),(62,52)], [(62,52),(74,22),(72,-8),(72,-36)],
              [(-64,58),(-68,20),(-60,-10),(-58,-36)], [(-58,-10),(-32,-30),(-16,-56),(-2,-70),(20,-70),(46,-66)]):
        k.pfad(p, weg, 5)
    k.pfad([(22,-72),(30,-94),(50,-110),(78,-110),(80,-92)], "#f3e6b5", 2.2, "1 5")
    k.pfad([(-30,38),(-26,4),(-32,-30)], "#f3e6b5", 2.2, "1 5")
    for x,y,r,s in ((-34,62,10,1),(-38,16,11,2),(38,66,9,3),(34,-40,12,4),(-30,-60,11,5),(98,2,12,6),(-90,24,12,7),(-100,-60,15,8),(52,-114,8,9),(100,86,13,10),(-14,96,11,11),(-70,-100,14,12)):
        k.wald(x,y,r,saat=s)
    k.huegel(46,12,12); k.huegel(-58,-48,17)
    # Furt und Bruecke
    k.pfad([(9,34),(31,35)], "#cfe6f2", 6, "2 3", False)
    k.add('<path d="M2,-73 h7 v6 h-7z M14,-73 h7 v6 h-7z" fill="#7a4d28" stroke="#3b2417" stroke-width=".8"/>')
    k.schild(20,24,"Furt","#e6f4ff",5.4); k.schild(-10,-80,"kaputte Brücke","#e6f4ff",5.4)
    # Schartenburg
    k.add('<path d="M50,-88 L66,-96 L92,-92 L100,-74 L98,-48 L82,-38 L60,-40 L48,-54Z" fill="#b59b6c" stroke="#5a3a1e" stroke-width="3.4"/>')
    k.add('<path d="M50,-88 L66,-96 L92,-92 L100,-74 L98,-48 L82,-38 L60,-40 L48,-54Z" fill="none" stroke="#d9b06a" stroke-width="1.1" stroke-dasharray="1.4 1.6"/>')
    for x,y,w,h in ((66,-42,12,5),(45.5,-71,5,12)):
        k.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#f0c25a" stroke="#1b1524" stroke-width="1"/>')
    for x,y in ((60,-78),(88,-80),(88,-56)): k.add(f'<path d="M{x-5},{y+4} l5,-8 l5,8z" fill="#a33c34" stroke="#3b1512" stroke-width=".7"/>')
    k.add('<rect x="58" y="-62" width="14" height="8" fill="#7a4d28" stroke="#3b2417" stroke-width=".8"/>')
    k.turm(76,-66); k.schild(74,-101,"Schartenburg","#ffd98a")
    k.dorf(-64,58,"Eichenhof","#f2f2f2"); k.dorf(-58,-48,"Steinkuppe","#f2f2f2"); k.dorf(62,52,"Bachweiler","#c22f2f")
    k.start(-100,96)
    for x,y,a in ((32,29,"F"),(34,41,"F"),(46,10,"S"),(38,60,"F"),(28,-42,"R"),(72,14,"R"),(30,-66,"F"),(46,-112,"F"),(-62,4,"F"),(-54,-18,"S"),(66,-18,"F"),(78,-24,"S"),
                  (52,54,"F"),(70,44,"S"),(58,-48,"S"),(94,-66,"S"),(82,-74,"K"),(66,-70,"F")): k.feind(x,y,a)
    k.pfeil([(118,-26),(104,-22),(86,-20),(76,-30)]); k.pfeil([(24,-118),(34,-104),(38,-86),(43,-74)])
    for x,y,n in ((-80,48,1),(8,46,2),(50,30,3),(84,-32,4),(38,-74,5),(112,-84,6),(110,-58,7)): k.nummer(x,y,n)
    return k.svg()

def kapitel2():
    k = Karte("#6f7040", "#3c3b20"); weg = "#b79a62"; steg = "#8a5a2e"; z = random.Random(5)
    for i in range(46): k.fleck(z.uniform(-116,116), z.uniform(-34,116), z.uniform(4,10), "#5f6236", i, .55)
    fl = [(-124,-74),(-90,-66),(-50,-58),(-10,-66),(34,-60),(74,-70),(124,-64)]
    k.pfad(fl, "#40655f", 25); k.pfad(fl, "#54827a", 18)
    for x,y,r,ry,s in ((-88,2,20,14,1),(-22,2,15,11,2),(98,-8,18,12,3),(-96,78,20,24,4),(92,100,20,14,5),(-30,104,22,11,6)): k.fleck(x,y,r,"#4b766e",s,1,ry)
    k.fleck(8,58,45,"#4b766e",20,1,34); k.fleck(8,58,27,"#8d8a4e",21,1,20)
    for p in ([(-6,-122),(-4,-96),(-4,-82)], [(-2,-48),(2,-30),(10,-10),(10,22)], [(-4,-44),(-34,-34),(-58,-18),(-62,18)], [(-62,34),(-50,50),(-36,58)],
              [(4,-24),(34,-26),(62,-10),(76,14)], [(74,32),(66,48),(52,56)], [(-4,-100),(34,-104),(74,-96),(78,-84)], [(78,-54),(72,-34),(56,-16)]):
        k.pfad(p, weg, 4.6)
    for p in ([(10,18),(10,42)], [(-42,58),(-16,58)], [(56,56),(32,58)]):
        k.pfad(p, "#3b2417", 6.4, "", False); k.pfad(p, "#c08a4a", 4.6, "2 1", False)
    k.pfad([(-8,-77),(-4,-52)], "#b9d6cc", 7, "2 3", False)
    k.add('<path d="M74,-82 h7 v8 h-7z M74,-62 h7 v8 h-7z" fill="#c08a4a" stroke="#3b2417" stroke-width=".8"/>')
    k.schild(-26,-70,"Furt","#e6f4ff",5.4); k.schild(98,-81,"kaputter Steg","#e6f4ff",5.4)
    # Schilf
    for x,y,r in ((-28,-20,9),(34,2,10),(-84,36,10),(84,-32,8),(-40,82,9),(66,82,10),(40,-42,7)):
        for i in range(int(r*4)):
            w=z.uniform(0,6.28); d=r*math.sqrt(z.random()); a,b=x+math.cos(w)*d*1.2,y+math.sin(w)*d
            k.add(f'<path d="M{a:.1f},{b+3:.1f} v-6" stroke="{z.choice(["#c2b35c","#9da04c"])}" stroke-width="1.1"/>')
    for x,y,r,s in ((-104,-104,13,1),(50,-116,8,2),(108,-110,12,3),(-108,-30,9,4),(110,44,10,5),(-70,106,10,6),(20,110,9,7),(30,-84,6,8)): k.wald(x,y,r,"#5d6b35","#4a5629",s)
    k.huegel(-34,-42,10,"#99935a"); k.huegel(112,14,8,"#99935a")
    k.dorf(-62,26,"Schilfgrund","#c22f2f"); k.dorf(8,56,"Krummbach","#6fd06a",18)
    k.add('<circle cx="78" cy="24" r="10.5" fill="#9b8058" stroke="#c22f2f" stroke-width="2"/>')
    for a,b in ((-4,1),(4,0),(0,7)): k.add(f'<path d="M{78+a-4},{22+b} l4,-7 l4,7z" fill="#a33c34" stroke="#3b1512" stroke-width=".7"/>')
    k.schild(82,42,"Hordenlager"); k.turm(26,84); k.schild(40,98,"Moddas Turm","#ffd98a",5.6)
    k.start(-6,-110)
    for x,y,a in ((-34,-44,"S"),(-14,-45,"F"),(8,-46,"F"),(78,-48,"F"),(8,-2,"F"),(16,6,"K"),(-28,-20,"R"),(36,3,"F"),(48,-20,"R"),(112,13,"S"),
                  (-70,18,"F"),(-54,36,"S"),(70,18,"F"),(86,16,"S"),(80,33,"R")): k.feind(x,y,a)
    k.oben.append('<circle cx="1" cy="6" r="3" fill="#6fd06a" stroke="#1b1524"/><circle cx="7" cy="9" r="3" fill="#6fd06a" stroke="#1b1524"/>')
    k.pfeil([(-120,52),(-92,46),(-70,52),(-50,59)]); k.pfeil([(118,66),(96,62),(78,58),(64,57)]); k.pfeil([(24,-26),(20,-10),(16,14)])
    for x,y,n in ((-22,-88,1),(62,-88,2),(20,-32,3),(26,12,4),(-84,22,5),(96,30,6),(-14,38,7),(44,82,8)): k.nummer(x,y,n)
    return k.svg()

if __name__ == "__main__":
    ziel = Path(sys.argv[1]); (ziel/"karte_1.svg").write_text(kapitel1()); (ziel/"karte_2.svg").write_text(kapitel2())
