"""Bringt fertige Aufnahmen ins Spiel: wav -> audio/sprache/<Sprache>_<Zeile>.ogg und scripts/spoken.gd.
Die Zeile heisst nach dem deutschen Text, geaenderte Texte verlieren so ihre alte Aufnahme. Aufruf: einbau.py <zeilen.json> <Aufnahmen>"""
import json, sys, os, hashlib, subprocess
W = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../oathlight/'); Z = json.load(open(sys.argv[1])); A = sys.argv[2]
h = lambda t: hashlib.md5(t.encode()).hexdigest()[:8]
os.makedirs(W + 'audio/sprache', exist_ok=True); of, marks, da = {}, {}, set()
for z in Z:
    k = h(z['de'])
    for l in ('en', 'de'):
        f = f"{A}/{l}_{z['nr']:03d}"
        if not os.path.exists(f + '.json'): continue
        n = f"{l}_{z.get('name', k)}"; da.add(n + '.ogg')
        if 'name' not in z: of[h(z['de'])] = of[h(z['en'])] = k; marks[n] = [x for m in json.load(open(f + '.json'))['marken'] for x in m]; ziel = W + f'audio/sprache/{n}.ogg'
        if not os.path.exists(ziel) or os.path.getmtime(ziel) < os.path.getmtime(f + '.wav'):
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f + '.wav', '-c:a', 'libvorbis', '-q:a', '4', ziel], check=True)
for f in os.listdir(W + 'audio/sprache'):
    if f.replace('.import', '') not in da: os.remove(W + 'audio/sprache/' + f)
with open(W + 'scripts/spoken.gd', 'w') as o:
    o.write('class_name Spoken\nextends RefCounted\n## Gesprochene Zeilen, geschrieben von entwurf/ton/sprache/einbau.py. Nicht von Hand aendern.\n\n## Pruefsumme des Textes, deutsch oder englisch -> Zeile\nconst OF := {\n')
    o.writelines(f'\t"{a}": "{b}",\n' for a, b in of.items()); o.write('}\n## Aufnahme -> Anteil des Textes und Zeitpunkt in Sekunden im Wechsel\nconst MARKS := {\n')
    o.writelines(f'\t"{a}": {json.dumps(b)},\n' for a, b in marks.items()); o.write('}\n')
print(len(marks), 'Aufnahmen')
