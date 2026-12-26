"""Stimmvorlagen: jede Figur bekommt eine eigene Kunststimme, trocken und in ihrer Stimmung. Keine echten Personen.
Aufruf: vorlagen.py <Modellordner Supertonic> <Zielordner>"""
import os, sys
os.environ['SPRACH'] = sys.argv[1]; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import sprecher as s, soundfile as sf
RUHIG = ("Come in, sit down by the fire. I will tell you how it was, back then, when the towers were still burning. It was a long winter, and none of us slept much.",
         "Kommt herein, setzt euch ans Feuer. Ich erzähle euch, wie es war, damals, als die Türme noch brannten. Es war ein langer Winter, und keiner von uns schlief viel.")
FEST = ("Hold the line! They are coming through the trees, and I will not lose another man tonight. Do you hear me? We stand here, together, until the very end.",
        "Haltet die Linie! Sie kommen durch die Bäume, und ich verliere heute Nacht keinen einzigen mehr. Hört ihr mich? Wir stehen hier, zusammen, bis zum Schluss.")
FEIN = ("Oh, how very kind of you to visit. Do take your time, nobody is in a hurry here. I have been waiting for quite a while, you know. Such a lovely evening.",
        "Oh, wie überaus freundlich, dass ihr mich besucht. Lasst euch nur Zeit, hier hat es niemand eilig. Ich warte schon eine ganze Weile, wisst ihr. Ein so schöner Abend.")
WAS = {  # Grundstimme, Koerper, Ton in Halbtoenen, Tempo, Text
    'tarin': (8, -1.2, -1.2, 1.0, FEST), 'soldat': (9, -1.4, -.8, 1.08, FEST), 'bote': (7, -1.2, -.6, 1.05, FEST), 'tier': (7, .3, -.6, 1.05, RUHIG),
    'chronik': (6, -1.8, -1.0, .92, RUHIG), 'vharoth': (9, -3.2, -2.0, .88, RUHIG), 'waechter': (9, -2.2, -1.4, .84, RUHIG), 'merrowin': (6, -.4, -.8, .86, FEIN),
    'qarrith': (8, .2, -1.0, .96, FEIN), 'pikk': (5, -.8, .2, 1.02, RUHIG),
    'schmied': (9, -2.6, -.6, .98, FEST),
    'elf': (7, -.4, -1.0, .94, RUHIG),
    'sileth': (3, -.4, -.8, .96, RUHIG), 'ysmeth': (4, -1.2, -1.0, .88, FEIN), 'odrun': (3, -1.6, -.4, 1.04, FEST), 'rauna': (4, -.6, -.4, 1.0, FEST),
    'urshka': (4, -3.0, -1.4, .94, FEST), 'zwerg': (0, -2.0, -.8, .98, RUHIG),
}
for w, (sid, body, tone, tempo, text) in WAS.items():
    if len(sys.argv) > 3 and w not in sys.argv[3:]: continue
    for i, l in enumerate(('en', 'de')):
        x = s.say(text[i], sid, tempo, l); x = s.bend(x / abs(x).max(), body, tone)
        sf.write(f'{sys.argv[2]}/{w}_{l}.wav', x * .8 / abs(x).max(), 44100)
