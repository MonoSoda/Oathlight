"""Sammelt alle gesprochenen Zeilen aus dem Spiel: Figur, Gefuehl, deutscher und englischer Text. Ausgabe: zeilen.json"""
import re, json, os, sys
S = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../oathlight/scripts/')
STR = r'"((?:[^"\\]|\\.)*)"'
def unq(s): return s.replace('\\"', '"').replace('\\n', '\n')
lang = open(S + 'lang.gd').read()
EN = {unq(a): unq(b) for a, b in re.findall(r'^\s*' + STR + r':\s*' + STR, lang, re.M)}
out = []
def add(who, mood, de, ort):
    de = unq(de)
    if (who, de) in [(z['who'], z['de']) for z in out]: return
    out.append({'nr': len(out), 'who': who, 'mood': mood, 'ort': ort, 'de': de, 'en': EN.get(de)})
for z in re.findall(r'"text": ' + STR, open(S + 'prologue.gd').read()): add('chronik', '', z, 'prolog')
src = open(S + 'story.gd').read()
ort = ''
var = {}
for m in re.finditer(r'var (way|tip|lock) := ' + STR + r'|\b(way|tip|lock) = ' + STR, src):
    var.setdefault(m[1] or m[3], []).append(m[2] or m[4])
mates = re.findall(r'"(sileth|odrun|rauna)": ' + STR + r',\n', src[src.index('var word: String'):])[:3]
for m in re.finditer(r'if id == "(\w+)"|^\t\t(\d+):$|^(\treturn) \[|(?:"who": (?:"(\w+)"|(mate)), "mood": "(\w+)",\s*)?"text": ([^\n]*)', src, re.M):
    if m[1] or m[2] or m[3]: ort = m[1] or ('karte%s' % m[2] if m[2] else 'wellen'); continue
    t = m[7]
    if m[5]:
        for w, x in mates: add(w, m[6], x, ort)
        continue
    v = re.match(r'(way|tip|lock)\b', t)
    if v:
        for x in var[v[1]]: add('chronik', '', x, ort)
        continue
    a = re.match(STR + r'(?: if [^\n]*? else ' + STR + ')?', t)
    for x in (a[1], a[2]):
        if x: add(m[4] or 'chronik', m[6] or '', x, ort)
main = open(S + 'main.gd').read()
for m in re.finditer(r'(?:story|offer)\.open\("(\w+)", ' + STR + ', ' + STR, main): 
    n = main.find('Sound.voice("', m.end()); k = re.match(r'Sound\.voice\("(\w+)".*?"(\w+)"\)', main[n:n+90])
    add(k[1] if m[1] != 'falk' else 'bote', k[2] if m[1] != 'falk' else 'entschlossen', m[3], 'gespraech_' + m[1])
json.dump(out, open(sys.argv[1], 'w'), ensure_ascii=False, indent=1)
from collections import Counter
print(len(out), Counter(z['who'] for z in out), 'ohne Englisch:', [z['de'][:40] for z in out if not z['en']])
print('Zeichen', sum(len(z['de']) for z in out), sum(len(z['en'] or '') for z in out))
