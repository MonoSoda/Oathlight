"""Baut die Bildtafeln fuer README und Entwicklungstagebuch im Stil des Spiels.
Aufruf: python3 seiten.py <Ordner mit Bildschirmfotos> <Arbeitsordner>
Eine lange Seite wird mit Chromium gerendert und an den Abschnitten (.cut) zerschnitten, so laeuft der Himmel durch."""
import sys, os, json, subprocess, random, math
from PIL import Image
RAW, TMP = [os.path.abspath(p) for p in sys.argv[1:3]]
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
W = 1000
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def sky(path, high, seed):
    """Pixelhimmel: oben tiefe Nacht mit Sternen, unten Daemmerung, Berge und Feuertuerme"""
    w, h = W // 4, high // 4
    stops = [(0, (13, 10, 30)), (.35, (24, 18, 56)), (.7, (44, 26, 78)), (.9, (92, 40, 100)), (1, (206, 98, 84))]
    img = Image.new('RGB', (w, h)); px = img.load(); rnd = random.Random(seed)
    long = max(1, h - 120) # die Daemmerung bleibt am unteren Rand
    for y in range(h):
        t = .7 * y / long if y < long else .7 + .3 * (y - long) / 120
        for x in range(w):
            q = t + (BAYER[y % 4][x % 4] / 16 - .5) * (.05 if y < long else .10)
            q = min(max(round(q * 24) / 24, 0), 1)
            for (a, c), (b, d) in zip(stops, stops[1:]):
                if q <= b:
                    k = (q - a) / (b - a); px[x, y] = tuple(int(c[i] + (d[i] - c[i]) * k) for i in range(3)); break
    for _ in range(w * h // 260):
        x, y = rnd.randrange(w), rnd.randrange(max(1, h - 70))
        c = rnd.choice([(120, 110, 170), (170, 165, 215), (240, 235, 255), (255, 220, 150)]); px[x, y] = c
        if c[0] > 200 and rnd.random() < .12 and 0 < x < w - 1 and 0 < y < h - 1:
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)): px[x + a, y + b] = (110, 100, 160)
    for layer, (base, amp, col) in enumerate([(46, 14, (74, 34, 92)), (30, 11, (48, 24, 70)), (13, 6, (23, 14, 40))]):
        for x in range(w):
            top = base + amp * (math.sin(x * .045 + layer * 2 + seed) * .6 + math.sin(x * .13 + layer) * .4)
            for y in range(int(h - top), h): px[x, y] = col
        if layer == 1:
            for x in (30, 88, 150, 214):
                for y in range(h - 58, h - 20):
                    for a in range(x, x + 7): px[a, y] = (33, 18, 52)
                for a, b, c in [(3, 60, (255, 160, 50)), (2, 60, (240, 110, 40)), (4, 60, (240, 110, 40)), (3, 62, (255, 220, 120)), (3, 64, (255, 160, 50)), (2, 61, (255, 190, 80)), (4, 62, (240, 110, 40))]:
                    for d in (0, 1): px[x + a, h - b - d] = c
    img.resize((w * 4, h * 4), 0).save(path)

CSS = """
@font-face{font-family:J;src:url('file://%s/oathlight/fonts/Jersey15.ttf')}
*{box-sizing:border-box;margin:0;padding:0}
body{width:1000px;font-family:J;color:#efe6ff;font-size:27px;line-height:1.28;background-color:#0d0a1e;background-image:url('%%s');background-repeat:no-repeat;-webkit-font-smoothing:none}
.cut{padding:20px 44px;overflow:hidden}
.slab{background:rgba(23,16,34,.90);padding:26px 34px 30px;position:relative;box-shadow:0 0 0 4px #171022,0 0 0 8px #c98a34,0 0 0 12px #171022;margin:12px}
.slab:before,.slab:after{content:'';position:absolute;width:16px;height:16px;background:#ffd98a;border:4px solid #171022;transform:rotate(45deg);top:-14px;left:calc(50%% - 8px)}
.slab:after{top:auto;bottom:-14px}
h1{font-weight:400;font-size:62px;line-height:1.05;color:#ffe2a0;text-shadow:4px 4px 0 #171022,0 0 24px #ff9a3a66;text-align:center}
h2{font-weight:400;font-size:42px;line-height:1.1;color:#ffd98a;text-shadow:3px 3px 0 #0a0614;margin-bottom:10px}
p+p{margin-top:12px}.mid{text-align:center}.dim{color:#b7a8dc;font-size:24px}
b{font-weight:400;color:#ffd98a}
.pic{display:block;width:100%%;border:4px solid #c98a34;outline:4px solid #171022;margin-top:18px}
.two{display:grid;grid-template-columns:1fr 1fr;gap:18px;margin-top:4px}.two .pic{margin-top:14px;height:226px;object-fit:cover}
.two p{margin-top:8px;text-align:center;font-size:24px;color:#cdbff0}
.list{display:grid;grid-template-columns:1fr 1fr;gap:16px 34px}.list div{padding-left:26px;position:relative}
.list div:before{content:'';position:absolute;left:2px;top:11px;width:10px;height:10px;background:#ff9a3a;transform:rotate(45deg)}
table{width:100%%;font-size:27px;border-collapse:collapse}td,th{font-weight:400;text-align:left;padding:7px 10px;border-bottom:3px solid #3a2858}th{color:#ffd98a}
.unit{display:grid;grid-template-columns:236px 1fr;gap:28px}.fig{height:236px;display:flex;align-items:flex-end;justify-content:center;background:radial-gradient(#4a2f78,#1d1236 72%%);border:4px solid #c98a34;outline:4px solid #171022;align-self:start;padding:10px}
.fig img{width:210px;height:210px;object-fit:contain}.tag{float:right;font-size:24px;color:#171022;padding:2px 14px;margin-top:6px}
.bar{display:grid;grid-template-columns:96px 1fr 62px;align-items:center;gap:12px;font-size:24px;color:#cdbff0;height:30px}.seg{display:grid;grid-template-columns:repeat(12,1fr);gap:4px;height:16px}.seg i{background:#35254f}
.skill{margin-top:16px;padding:10px 16px;background:#2b1b45;border-left:6px solid #ff9a3a}.foes{display:grid;grid-template-columns:repeat(3,1fr);gap:22px}.foes .fig{height:200px}.foes .fig img{width:170px;height:170px}.foes p{margin-top:12px;text-align:center;font-size:25px}
.btn{height:96px;display:flex;align-items:center;justify-content:center;font-size:34px;color:#fff6dc;text-shadow:3px 3px 0 #0a0614;margin:10px 14px;box-shadow:0 0 0 4px #171022,0 0 0 8px #e0a848,0 0 0 12px #171022;border-top:4px solid #ffffff44}
""" % ROOT.replace('%', '%%')

def shot(name, body, seed):
    os.makedirs(TMP, exist_ok=True); page = os.path.join(TMP, name + '.html'); bg = os.path.join(TMP, name + '_bg.png'); js = os.path.join(TMP, 'shot.js')
    open(js, 'w').write("""const {chromium}=require('playwright');(async()=>{const [,,f,o]=process.argv;const b=await chromium.launch();
const p=await b.newPage({viewport:{width:1000,height:900},deviceScaleFactor:1.6});await p.goto('file://'+f);await p.evaluate(()=>document.fonts.ready);
const r=await p.evaluate(()=>({h:document.body.scrollHeight,c:[...document.querySelectorAll('.cut')].map(e=>{const q=e.getBoundingClientRect();return [e.id,q.x,q.y+scrollY,q.width,q.height]})}));
if(o)await p.screenshot({path:o,fullPage:true});console.log(JSON.stringify(r));await b.close()})()""")
    def go(out=''):
        open(page, 'w').write('<meta charset=utf-8><style>' + CSS.replace('%s', 'file://' + bg) + '</style>' + body)
        return json.loads(subprocess.run(['node', js, page] + ([out] if out else []), check=True, capture_output=True, text=True).stdout)
    sky(bg, 400, seed); info = go(); sky(bg, math.ceil(info['h'] / 4) * 4, seed)
    out = os.path.join(TMP, name + '.png'); info = go(out)
    return Image.open(out).convert('RGB'), info['c']

def slices(name, body, seed, where):
    img, cuts = shot(name, body, seed); where = os.path.join(ROOT, where); os.makedirs(where, exist_ok=True)
    for i, x, y, w, h in cuts:
        a = [round(v * 1.6) for v in (x, y, x + w, y + h)]
        img.crop(a).save(os.path.join(where, i + '.webp'), quality=88, method=6)
    return img

def pic(f): return 'file://' + (f if f.startswith('/') else os.path.join(ROOT, f))
def raw(f): return pic(os.path.join(RAW, f))
def cut(i, inner, style=''): return f'<div class=cut id={i} style="{style}">{inner}</div>'
def slab(i, inner): return cut(i, '<div class=slab>' + inner + '</div>')
def two(*items): return '<div class=two>' + ''.join(f'<div><img class=pic src="{u}" style="{s}"><p>{t}</p></div>' for u, t, s in items) + '</div>'

LOGO = pic('oathlight/art/schriftzug.png')
def hero(i, src, head, line, tall):
    return cut(i, f'''<div style="position:relative;height:{tall}px;background:linear-gradient(#0d0a1e00 60%,#0d0a1ee0 80%,#0d0a1e 100%),url('{src}') center 30%/cover no-repeat #0d0a1e">
<div style="position:absolute;inset:auto 0 26px;text-align:center">{head}<p style="font-size:30px;margin-top:10px;text-shadow:3px 3px 0 #0a0614">{line}</p></div></div>''', 'padding:0')

readme = (
 hero('hero', raw('title_clean.png'), f'<img src="{LOGO}" style="width:560px;image-rendering:pixelated">', '<b>Nine fires. A broken oath. Your army.</b><br>Real-time tactics for Android and Windows, in English and German', 860)
 + '<div style="display:flex">'
 + ''.join(cut(i, f'<div class=btn style="background:{c}">{t}</div>', 'width:33.333%;padding:12px 4px') for i, t, c in [('android', 'Get it for Android', '#2f7d5a'), ('windows', 'Get it for Windows', '#2b5fa8'), ('diary', 'Read the dev diary', '#7a3fa0')]) + '</div>'
 + slab('story', f'''<h2>The oath is broken</h2><p>For two hundred years an oath held the peoples together, and nine fires protected the land. Then they went out in a single night, and out of the darkness came the horde.</p>
<p>As <b>Captain Tarin Wehrfeld</b> you lead humans, elves, dwarves and beastfolk from beacon to beacon and light the fires again.</p>
<p>You build no cities and chop no wood. What counts is terrain, hiding places and the right squad in the right spot.</p><img class=pic src="{raw('play.png')}">''')
 + slab('pictures', '<h2>From the game</h2>' + two(
   (pic('docs/bilder/dorf.jpg'), 'Take villages and train troops', ''), (pic('docs/bilder/burg.jpg'), 'Hold Oathwatch castle in wave mode', ''),
   (pic('docs/bilder/pfahldorf.jpg'), 'Brookfold, held by the horde', ''), (pic('docs/bilder/schnee.jpg'), 'Winter on Hoarfrost Hill', ''),
   (raw('somnar38.png'), 'The painted prologue: Somnar, god of nightmares', ''), (raw('map.png'), 'The campaign map, a world you can turn', '')))
 + slab('features', '<h2>What is in it</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Campaign:', 'a prologue and all nine chapters, with weather, day and night, narrated camera flights and choices that shape the ending'),
   ('Generals of the horde:', 'hunt Ysmeth through a dark forest, outwit Merrowin, duel Urshka and listen closely to Qarrith, who always says one word too many'),
   ('Tutorial:', 'Falk the messenger shows you the ropes in twenty short steps, from the first swipe to building, healing and giving orders'),
   ('Wave mode:', 'ten attacks on Oathwatch castle with breakable gates, siege engines, lasting upgrades and rewards built around the castle: tower guards, pit traps, oil barrels'),
   ('Pick your troops:', 'three kinds to start with, then one more slot and a new people for each chapter you win'),
   ('Twelve kinds of troops:', 'from shieldbearers and elf archers to wolf berserkers, cat stalkers and hare scouts, and no two soldiers in a squad look quite alike'),
   ('Their own formations:', 'armies stand in rows, wolves run as a pack, goblins come as a mob'),
   ('Living landscapes:', 'enchanted forest, mountains, wetland, golden woods, meadows and wasteland, with gusts of wind'),
   ('Pioneers', 'build archer towers, rams and catapults right where you want them, and raise fallen bridges, plank by plank. Or tear them down again'),
   ('An orchestra of its own:', 'calm on the march, heavy in battle, with 8-bit tunes as an option'),
   ('Two looks:', 'the bright original or the painted, dark Old Forest, for the whole game, title screen and map included'),
   ('Characters with character:', 'heroes and generals gesture, change their expression and each have a voice of their own'),
   ('Graphics your way:', 'four levels from Low to Ultra, a slider for pixel size and new or classic figures, previewed live on the title screen'),
   ('Three save slots,', 'plus autosave when you leave')]) + '</div>')
 + slab('play', '<h2>How it plays</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Take villages:', 'tear down the horde\u2019s flag tower, let pioneers build yours, then the captain moves in and trains troops'),
   ('More villages, more army:', 'you lead nine squads, and every village you hold makes room for three more'),
   ('Defend:', 'tap a squad, village, bridge or gate. Your troops stay where they are, rush over when danger is near and return afterwards'),
   ('Watch the bars:', 'green, yellow, red. Only in the red do soldiers fall, so pull a squad back in time'),
   ('Protect Tarin:', 'if he falls, the chapter is lost'),
   ('Use high ground:', 'you see and shoot farther from above'),
   ('Hide in forests:', 'attack from hiding and you catch the enemy off guard'),
   ('Find secret paths:', 'small stone towers off the road give them away, often with guards'),
   ('Heal and revive:', 'healers mend the wounded, only the elf reviver brings back the fallen'),
   ('Sprint:', 'double-tap a target and the squad runs until it is out of breath'),
   ('The horde thinks too:', 'under fire it storms your archers, and it never runs from a fight')]) + f'</div><img class=pic src="{pic("docs/bilder/kampf.jpg")}">')
 + slab('controls', '''<h2>Controls</h2><table><tr><th></th><th>Phone and tablet</th><th>PC</th></tr>
<tr><td>Pick a squad, give a target</td><td>tap</td><td>left click</td></tr><tr><td>Move the map</td><td>swipe</td><td>drag, WASD or arrow keys</td></tr>
<tr><td>Zoom</td><td>two fingers</td><td>mouse wheel</td></tr><tr><td>Pause, back</td><td>pause button, back gesture</td><td>Esc</td></tr><tr><td>Full screen</td><td></td><td>F11</td></tr></table>''')
 + slab('install', '''<h2>Install</h2><div class=two style="gap:34px;font-size:26px"><div><b>Android</b><br>1. Tap \u201cGet it for Android\u201d above, then \u201cDownload raw file\u201d.<br>2. Open the file and allow installing from this source.<br>3. Install new versions right over the old one. Your saves stay.<br><span class=dim>Made for landscape, and for foldables open or closed.</span></div>
<div><b>Windows</b><br>1. Click \u201cGet it for Windows\u201d above, download and unzip.<br>2. Start Oathlight.exe. No setup needed.<br>3. If Windows warns you: \u201cMore info\u201d, then \u201cRun anyway\u201d. The program is not signed.<br><span class=dim>New and not yet tried on a real PC.</span></div></div>''')
 + cut('end', '<p class=mid style="margin-top:20px;font-size:30px;text-shadow:3px 3px 0 #0a0614">Light the fires.</p>', 'height:380px'))

diary = (
 hero('01_start', raw('title_clean.png'), '<h1>How Oathlight came to be</h1>', 'Dev diary No. 1 &nbsp;·&nbsp; December 26, 2026 &nbsp;·&nbsp; Version 0.38', 760)
 + slab('02_playtest', '<h2>A small playtest</h2><p>It all began with one question: can an old-school tactics game feel good on a phone? Small armies, real terrain, ambushes in the woods, and all of it steered with a thumb.</p><p>The first playtest was tiny: a ford, a forest and a handful of squads. It ran smoothly, but the forest was only scenery. So it became a <b>hiding place</b>. Attack from it and you catch the enemy off guard. That is still one of the most important rules today.</p>' + f'<img class=pic src="{pic("docs/bilder/wald.jpg")}">')
 + slab('03_world', '<h2>A world of its own</h2><p>Then came the story. Humans, elves, dwarves and beastfolk swore each other an oath, and as long as it holds, nine fires burn above the land. One night they all go out. That gave the game its name: <b>Oathlight</b>, the light of the oath.</p>' + two((raw('p0.png'), 'Nine fires above the land', 'object-position:top'), (raw('p5.png'), 'Vharoth and the horde', 'object-position:top')))
 + slab('04_look', '<h2>Pixels, but in 3D</h2><p>After many drafts the choice fell on bold 3D figures in a pixel grid. You decide how fine the pixels are. High and Ultra add leafy trees, flowers, rocks and undergrowth, and Ultra lets the light play across it all.</p>' + f'<img class=pic src="{raw("ultra.png")}" style="height:470px;object-fit:cover">')
 + slab('05_villages', '<h2>Villages worth fighting for</h2><p>At first you simply walked into a village. Now a flag tower guards it. Tear down the one of the horde and let your pioneers build your own. Until it stands, the garrison may strike back. And no two villages look the same.</p>' + two((pic('docs/bilder/dorf.jpg'), 'Oakstead beneath the light tree', ''), (pic('docs/bilder/pfahldorf.jpg'), 'Brookfold on its stilts', '')))
 + slab('06_castle', '<h2>Oathwatch must not fall</h2><p>In wave mode you defend a castle with three gates. Gates can break, and pioneers patch them up again. After every wave you pick a reward, and the Oath Sparks you earn make the castle stronger for good.</p>' + f'<img class=pic src="{pic("docs/bilder/burg.jpg")}">')
 + slab('07_pioneers', '<h2>Pioneers build things up</h2><p>We dropped traps that you could place anywhere. They did not fit the game. Instead, pioneers raise fallen bridges and open new ways across the river. Everything they build grows before your eyes, plank by plank.</p>' + f'<img class=pic src="{pic("docs/bilder/bruecke.jpg")}" >')
 + slab('08_tarin', '<h2>Tarin</h2><p>For a long time the captain was just a figure with a crown. Now he has a face, a name and a burning sword: <b>Tarin Wehrfeld</b>. Squads near him hit harder, and his Oathflame sets the enemies around him on fire. Leaving him in camp is safe. Taking him along is worth it.</p>' + f'<img class=pic src="{raw("heer.png")}" style="background:radial-gradient(#5a3a8c,#1d1236 75%)">')
 + slab('09_formations', '<h2>Not everyone was in the army</h2><p>Shieldbearers, elves and dwarves learned to march and stand in neat rows. A wolf pack did not. So every people has its own formation: wolves follow their leader, cats hunt in a half circle, goblins run as a mob, orcs push forward as a wedge, and the undead shuffle along as they please.</p>' + f'<img class=pic src="{pic("docs/bilder/kampf.jpg")}">')
 + cut('09b_troops', '<div class=btn style="background:#7a3fa0">Meet the troops: open the skill sheets</div>')
 + slab('09a_new38', '<h2>New in 0.38: a painted prologue and a new ending</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Painted by the pixel:', 'the prologue is back in its old style, with nine new moving pictures and depth you can feel'),
   ('Why the fires matter:', 'beneath the land sleeps Somnar, god of nightmares. Nine fires keep him there, and each one that goes out lets him stir'),
   ('Weapons of the keepers:', 'only they can carry oath fire. Tarin took the last flame onto his sword, and Vharoth has a burning glaive of his own'),
   ('A new finale:', 'chapter nine now ends very differently. We will not spoil it'),
   ('Two closing pictures:', 'who stands beside Tarin at the end depends on the choices you made along the way'),
   ('New music at the close:', 'the last part of the prologue theme is rewritten, for orchestra and in 8 bit'),
   ('Fox and owl:', 'both see almost as far as a scout. Send the fox on from place to place while its strength lasts, the owl circles three times and flies home'),
   ('A story that adds up:', 'texts from chapter one to nine now fit the prologue and your choices')]) + '</div>' + f'<img class=pic src="{raw("tarin38.png")}"><p class="mid dim">Tarin sets out to light every tower anew</p>' + two((raw('sturm38.png'), 'The keeper stands alone', ''), (raw('flamme38.png'), 'The last flame', '')))
 + slab('09a_new37', '<h2>New in 0.37: a film, new faces and a repainted forest</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('A prologue like a film:', 'eight scenes in 3D tell of the oath, the keeper nobody relieved and the night all fires went out'),
   ('Vharoth has a past:', 'why does he raise a horde? Follow the hints and the last chapters will tell you'),
   ('Oath towers with presence:', 'claws of stone, golden rings and glowing runes. His castle has grown around one of them'),
   ('See the fire return:', 'after every victory Tarin lights the tower of that land in a short scene'),
   ('Maps with a real edge:', 'cliffs and trees close off the land, the corners are gently rounded and roads end at a barred gate'),
   ('Heroes worth a close look:', 'Tarin, his companions and all the generals are rebuilt with finer faces, hair, jewellery and armour'),
   ('They act now:', 'main characters breathe, shift their weight, turn to you and gesture when they speak'),
   ('Moods in the speech bubble:', 'happy, angry, sad, surprised or lost in thought. The portrait fits what is being said'),
   ('A voice for everyone:', 'a short real sound sets the mood, then a soft text blip runs along. You choose the text speed'),
   ('Old Forest, repainted:', 'painted trees and plants, new ground, new houses, its own icons and finer pixels. Plants fade when your troops walk behind them'),
   ('Rivers that matter:', 'chapters one to three have a single guarded ford. Far away lies a broken bridge to the weak flank. Both sides can tear bridges down'),
   ('Healers for everyone:', 'they are specialists like the scouts now, at your side everywhere, two at most, and take no troop slot'),
   ('A cleverer watch mode:', 'it runs faster if you like, builds bridges and towers and hunts down hidden enemies')]) + '</div>' + f'<img class=pic src="{raw("p4.png")}"><p class="mid dim">A tower turns into a fortress</p>' + two((raw('feuer37.png'), 'The fire returns', ''), (raw('rand37.png'), 'Cliffs at the edge of the map', '')) + f'<img class=pic src="{raw("helden37.png")}" style="background:radial-gradient(#5a3a8c,#1d1236 75%)">' + f'<img class=pic src="{raw("mienen37.jpg")}"><p class="mid dim">One face, many moods</p>' + two((raw('szene37.png'), 'Urshka makes her challenge', ''), (raw('wald37.png'), 'The Old Forest, repainted', '')))
 + slab('09a_new36', '<h2>New in 0.36: a second look for the whole game</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Old Forest:', 'a darker, earthier style with chunky pixels, slimmer figures, leafy crowns and copper-framed buttons. Switch it in the options whenever you like'),
   ('Everywhere at once:', 'the title screen, the campaign map and all chapters change with it'),
   ('A calmer original:', 'greens and turquoise are a little quieter, so your troops stand out more'),
   ('No more dotted trees:', 'when a squad walks behind a tree, its crown shrinks instead of turning into a pattern of dots'),
   ('Scouts for everyone:', 'the hare scout is a specialist now, at your side in every chapter, two at most, and takes no troop slot'),
   ('Steadier frame rate:', 'High and Ultra ease off by themselves when a battle gets too big')]) + '</div>' + f'<img class=pic src="{raw("wald_kapitel.png")}">' + two((raw('wald_titel.png'), 'Old Forest on the title screen', ''), (raw('wald_karte.png'), 'and on the campaign map', '')))
 + slab('09a_new351', '<h2>New in 0.35.1: Pikk, and a proper ending</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Meet Pikk:', 'the chieftain of Crookbrook finally has a figure of his own, with a horned staff, a patchwork cloak and a drum. He waits for you in the village in chapter two'),
   ('A new look for Tarin:', 'a grown-up face, long hair tied back with a red ribbon, and a golden wreath that carries the oath flame'),
   ('The story ends in style:', 'both endings are now full scenes, with their own music and closing credits. Which one you see is up to your choices. No spoilers here'),
   ('A real loading screen:', 'nine oath fires light up one by one while the map is built, with a tip below'),
   ('Watch mode in the pause menu:', 'a purple button lets the computer take over, or hands the army back to you'),
   ('Everyone on stage:', 'Sileth, Odrun and Rauna now stand with their troops in the opening of chapter nine'),
   ('No more see-through knights:', 'collars, helmets and cloaks have an inside now'),
   ('Kinder to your battery:', 'Ultra draws about a fifth less when zoomed out, and the pause screen rests')]) + '</div>' + two((raw('pikk_scene.png'), 'Pikk in Crookbrook', ''), (raw('tarin_neu.png'), 'Tarin, new look', '')))
 + slab('09a_new35', '<h2>New in 0.35: bug reports, answered</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Gang up on them:', 'your squads no longer push each other aside in a fight. Several can surround the same enemy'),
   ('Room for specialists:', 'lieutenants, healers and revivers have their own limits now, and you can always train one foot squad and one of pioneers if you have none left'),
   ('Sounds with character:', 'armour, heavy boots, light feet and paws all march differently. Swords, axes, spears and claws strike differently, and bows sound like bows'),
   ('8-bit, all new:', 'every orchestra piece now has its own 8-bit version, note for note'),
   ('A volcano that looks like one:', 'chapter six has a new crater, lava lake and rivers of fire. The crystal wagons, willows and the villages in snow and salt are new too'),
   ('Crawling fog:', 'the fog in the moor now creeps along like a caterpillar, and you see a little farther inside it'),
   ('Generals step forward:', 'they stand in the picture when they speak, and the hare scouts of chapter two stay and fight for you')]) + '</div>' + f'<img class=pic src="{raw("volcano_scene.png")}">' + two((raw('wagon_scene.png'), 'The new crystal wagon', ''), (raw('qarrith_scene.png'), 'Qarrith says hello', '')))
 + slab('09a_new34', '<h2>New in 0.34: after a phone playtest</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('A bigger tutorial:', 'five new steps with Falk. Build a tower, hold, defend, patrol and heal'),
   ('Defend, the calm way:', 'troops keep their place and only rush over when an enemy shows up, then walk back'),
   ('Clearer health bars:', 'the bar turns from green to yellow to red. Only in the red does it shrink, and only then do soldiers fall'),
   ('Feet on the ground:', 'squads on a cliff stay up there together, nobody slides down the edge any more'),
   ('Lighter when zoomed out:', 'far away, troops and grass get simpler, so there is up to a third less to draw on Ultra'),
   ('The road to the Dark Keep:', 'on the campaign map the camera now climbs with Tarin up to the last chapter')]) + '</div>' + f'<img class=pic src="{raw("bauen_scene.png")}">' + two((raw('ward_scene.png'), 'Falk explains Defend', ''), (raw('feste_karte.png'), 'The Dark Keep on the map', '')))
 + slab('09a_new33', '<h2>New in 0.33: every figure rebuilt</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('All troops, heroes and generals:', 'finer faces, armour and weapons, and small differences from man to man. Prefer the old ones? Switch to classic figures in the options'),
   ('Sharp portraits:', 'everyone who speaks now has a crisp new picture in the speech bubble'),
   ('Villages pay off:', 'you start with room for nine squads, and each village adds three'),
   ('Defend:', 'a new order. Your troops guard a squad, a village, a bridge or a gate, and come back after every fight'),
   ('Choose the building site:', 'a see-through preview shows where the pioneers will build. Green fits, red does not'),
   ('Two kinds of shots:', 'catapults fire one heavy stone at machines and towers, or a spray of small ones at troops'),
   ('A castle worth holding:', 'a stone armoury, market stalls and a green courtyard, plus new rewards made for the defence'),
   ('A prettier land:', 'furrowed fields, snowy roofs, and hills that fade into the haze beyond the map')]) + '</div>' + f'<img class=pic src="{raw("generaele.png")}" style="background:radial-gradient(#6a3060,#160e2c 75%)"><p class="mid dim">Ysmeth, Merrowin, Vharoth, Urshka and Qarrith</p>' + two((raw('gesichter.jpg'), 'New portraits', ''), (raw('burg_halle.jpg'), 'The armoury of Oathwatch', '')))
 + slab('09a_new32', '<h2>New in 0.32</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Watch mode for testers:', 'switch it on in the options and the computer plays for you. Switch it off at any time and take over yourself'),
   ('Cobbles you can see:', 'the stones in villages and on roads stay visible when you zoom out, on High and Ultra'),
   ('Smarter villages:', 'new squads step out towards the middle of the map, not behind the village'),
   ('Falk on his own:', 'the herald has his own portrait and may ride through forests'),
   ('Tidier options:', 'a switch for the FPS display, and the title screen now follows your graphics settings')]) + '</div>' + f'<img class=pic src="{raw("village_far.png")}">')
 + slab('09a_new31', '<h2>New in 0.31: the campaign is complete</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Chapter 7, The Salt Plain:', 'a thunderstorm over open ground. Lightning strikes the tallest pillar, so lure the horde there. Then Urshka Broadscar challenges Tarin to an honest duel'),
   ('Chapter 8, The Forgotten Tower:', 'banks of fog drift across the moor and hide everyone inside. Find the real Qarrith among four, he gives himself away'),
   ('Chapter 9, The Dark Keep:', 'the finale. Your companions hold three oath fires with their own troops and call for help when it gets tight'),
   ('Rauna Greywind joins:', 'a wolf who turns into a beast. Keep someone close to her, or she loses control'),
   ('A new orchestra:', 'title, map, marches and battles are all new. Battle music fades out gently once the fighting is over'),
   ('New fire, new title screen:', 'the logo appears in the sky, the camera sinks to the camp and later flies across the land')]) + '</div>' + f'<img class=pic src="{raw("duel_scene.png")}">' + two((raw('salt_scene.png'), 'The Salt Plain', ''), (raw('moor_scene.png'), 'The Forgotten Tower', '')))
 + slab('09b_lesson', '<h2>New in 0.30</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('A tutorial with Falk:', 'fifteen short steps in about five minutes, from the first swipe to defending a village'),
   ('You cannot lose it:', 'an arrow shows what to tap next, every step can be skipped, and the button sits in the main menu')]) + '</div>' + f'<img class=pic src="{raw("lesson_scene.png")}">')
 + slab('10_new', '<h2>New in 0.29</h2><div class=list>' + ''.join(f'<div><b>{a}</b> {b}</div>' for a, b in [
   ('Chapter 6, The Cold Forge:', 'a dwarven city by the volcano, and Merrowin the Tallier, who writes every fallen soul into his ledger'),
   ('Lava you can steer:', 'turn it at the sluices. One arm cools into a path, the other fills with fire. The horde can do it too'),
   ('Odrun joins the companions:', 'free her from her prison, and she makes the weapons of your army glow'),
   ('Clear targets:', 'whatever your squads attack now carries a red ring and crossed swords'),
   ('Your last decision matters:', 'what you did with the first general changes how this chapter begins')]) + '</div>' + f'<img class=pic src="{raw("lava_scene.png")}">' + two((raw('odrun_scene.png'), 'Odrun is free', ''), (raw('merrowin_scene.png'), 'Merrowin at the Great Forge', '')))
 + slab('11_next', '<h2>What comes next</h2><div class=list><div>Fine-tuning after more play on real phones</div><div>Stone slingers</div><div>Troops on the castle walls</div></div>')
 + cut('12_end', '<p class=mid style="margin-top:20px;font-size:30px;text-shadow:3px 3px 0 #0a0614">Thank you for reading. Light the fires.</p>', 'height:380px'))

import re
KINDS = {k: {a: float(b) for a, b in re.findall(r'"(men|hp|atk|speed|range|shot)": ([0-9.]+)', v)} for k, v in re.findall(r'^\t"(\w+)": \{"name"(.*)\},$', open(os.path.join(ROOT, 'oathlight/scripts/squad.gd')).read(), re.M) if '"men"' in v}
PEOPLE = {'Humans': '#5aa0ff', 'Elves': '#5fd07a', 'Dwarves': '#ff9f4a', 'Beastfolk': '#ffd24a'}
UNITS = [ # Truppe, Name, Volk, ab wann, wozu, Faehigkeit, was sie tut
 ('captain', 'Captain Tarin', 'Humans', 'Always with you', 'The hero of the story. Squads near him fight harder. If he falls, the chapter is lost.', 'Oathflame', 'Enemies around him catch fire. For 8 seconds he strikes twice as hard, and nearby squads move faster.'),
 ('sileth', 'Sileth', 'Elves', 'In chapters 5, 8 and 9', 'A lady of House Silverleaf who fights at Tarin\u2019s side. Archers and hunters near her hit harder.', 'Silver Light', 'For 12 seconds it is bright around her. Nothing stays hidden there, and the horde loses its strength in the dark.'),
 ('odrun', 'Odrun', 'Dwarves', 'In chapters 6, 8 and 9', 'A smith from Kettengrund, freed from the prison of the horde. Squads near her take less damage.', 'Glowing Weapons', 'For 10 seconds the weapons of every squad around her glow. They hit harder and set enemies on fire.'),
 ('rauna', 'Rauna', 'Beastfolk', 'In chapters 7 to 9', 'A wolf from the salt plain. Squads near her move faster.', 'Wolf Form', 'For 12 seconds she is very strong. With Tarin or a squad nearby she obeys. Alone she charges the nearest enemy.'),
 ('guard', 'Shieldbearers', 'Humans', 'From the start', 'They stand in front and can take a lot.', 'Shield wall', 'They stand firm and take far less damage, above all from arrows.'),
 ('spear', 'Spearmen', 'Humans', 'From the start', 'They hit ogres and other big single foes twice as hard.', 'Spear wall', 'They stand firm, hit much harder and take less damage.'),
 ('hunter', 'Hunters', 'Humans', 'From the start', 'Quick archers with a shorter range.', 'Fire arrows', 'For 8 seconds their arrows set enemies on fire.'),
 ('rider', 'Riders', 'Humans', 'From the start', 'The fastest troop. Two squads at most, and they cannot enter forests.', 'Charge', 'They surge forward. The first impact hits twice as hard.'),
 ('healer', 'Healers', 'Humans', 'Always with you', 'They mend wounded squads nearby. Two at most, and they take no troop slot.', 'Circle of light', 'The healer stands still and slowly heals everyone nearby, even in battle.'),
 ('engineer', 'Pioneers', 'Humans', 'Always with you', 'They build flag towers, catapults and rams, and raise fallen bridges.', 'Archer tower', 'They build a tower for archers in 12 seconds, unless the enemy attacks them.'),
 ('archer', 'Archers', 'Elves', 'After chapter 1', 'They shoot the farthest, but are weak up close.', 'Kneel', 'They hold their place and shoot a third farther.'),
 ('reviver', 'Reviver', 'Elves', 'After chapter 1', 'The only one who brings the fallen back to their squad. One at most, and never in the middle of a fight.', '', ''),
 ('dwarf', 'Axemen', 'Dwarves', 'After chapter 2', 'Tough and strong, but slow.', 'Anvil stance', 'They stand firm and take only half damage.'),
 ('wolf', 'Wolf berserkers', 'Beastfolk', 'After chapter 3', 'They hit very hard and run as a pack.', 'Frenzy', 'They transform and charge the nearest enemy. Until it is over they take no orders.'),
 ('cat', 'Cat stalkers', 'Beastfolk', 'After chapter 3', 'Fast and quiet.', 'Shadowpaw', 'They stay hidden even outside forests until they attack, but move more slowly.'),
 ('hare', 'Hare scouts', 'Beastfolk', 'Always with you', 'An animal whisperer who explores the map and sees farther than anyone. Fox and owl find hidden foes. Two at most, and they take no troop slot.', '', '')]
FOES = [('goblin', 'Goblins', 'come as a mob'), ('orc', 'Orcs', 'push forward as a wedge'), ('undead', 'Undead', 'slow, and in no hurry'), ('imp', 'Imps', 'many, small and fast'), ('darkelf', 'Dark elf archers', 'shoot from afar'), ('ogre', 'Ogre', 'alone, but huge. Send spearmen')]
def bars(k):
    s = KINDS[k]; out = ''
    for name, v, top, col in [('Health', s['men'] * s['hp'], 340, '#5fd07a'), ('Melee', s['men'] * s['atk'], 18, '#ff6a4a'), ('Speed', s['speed'], 8.4, '#5aa0ff'), ('Range', s['range'], 24, '#ffd24a')]:
        n = min(12, max(1, round(12 * v / top))) if v else 0
        out += f'<div class=bar>{name}<div class=seg>' + f'<i style="background:{col}"></i>' * n + '<i></i>' * (12 - n) + f'</div><span>{("%.1f" % v) if name == "Speed" else round(v) if v else "–"}</span></div>'
    return out
def unit(k, name, folk, when, text, skill, does):
    fig = raw('t_%s.png' % {'captain': 'hero'}.get(k, k)); men = int(KINDS[k]['men'])
    return slab('t_' + k, f'<div class=unit><div class=fig><img src="{fig}"></div><div><span class=tag style="background:{PEOPLE[folk]}">{folk}</span><h2>{name}</h2><p class=dim style="margin:-6px 0 8px">{when} · {"works alone" if men == 1 else "%d in a squad" % men}</p>{bars(k)}</div></div><p style="margin-top:16px">{text}</p>' + (f'<div class=skill><b>{skill}:</b> {does}</div>' if skill else ''))
troops = (cut('t_start', '<div style="padding-top:44px"><h1>Meet the troops</h1><p class=mid style="font-size:30px;margin-top:10px">Who marches with you, and who stands in your way</p><p class=mid style="margin-top:14px">The numbers are for a whole squad, straight from version 0.37.</p></div>')
 + ''.join(unit(*u) for u in UNITS)
 + slab('t_foes', '<h2>The horde</h2><div class=foes>' + ''.join(f'<div><div class=fig><img src="{raw("t_%s.png" % k)}"></div><p><b>{n}</b><br>{t}</p></div>' for k, n, t in FOES) + '</div>')
 + cut('t_end', '<p class=mid style="margin-top:20px;font-size:30px;text-shadow:3px 3px 0 #0a0614">Pick your squads and light the fires.</p>', 'height:380px'))
def troops_md():
    out = '<p align="center"><img src="troops/t_start.webp" width="100%" align="top" alt="Meet the troops">'
    for k, n, folk, when, text, skill, does in UNITS:
        out += f'<img src="troops/t_{k}.webp" width="100%" align="top" alt="{n} ({folk}). {when}. {text} {skill + ": " + does if skill else ""}">'
    out += '<img src="troops/t_foes.webp" width="100%" align="top" alt="The horde: ' + '. '.join(f'{n}, {t}' for _, n, t in FOES) + '."><img src="troops/t_end.webp" width="100%" align="top" alt="Pick your squads and light the fires."></p>\n\n<p align="center"><a href="README.md">Back to the dev diary</a> · <a href="../../README.md">Back to the game</a></p>\n'
    open(os.path.join(ROOT, 'docs/devlog/TROOPS.md'), 'w').write(out)

def alts(md, body):
    """Beschreibungstexte der Tafeln in README und Tagebuch aus dem Seitentext erneuern"""
    p = os.path.join(ROOT, md); t = open(p).read()
    for part in body.split('<div class=cut id=')[1:]:
        i, rest = part.split(' ', 1); words = re.sub(r'</(h1|h2|p|div)>', '. ', rest.split('>', 1)[1])
        words = re.sub(r'</t[hd]>', ', ', re.sub(r'</tr>', '. ', words)); words = re.sub(r'<br>|&nbsp;', ' ', words); words = re.sub(r'<[^>]+>', '', words); words = re.sub(r'\s+', ' ', words)
        words = re.sub(r'([.:?!])(?: ?\.)+', r'\1', words).replace(', .', '.').replace('"', "'").strip(' .')
        t = re.sub(r'(/%s\.webp"[^>]*? alt=")[^"]*"' % i, lambda m: m[1] + words + '."', t)
    open(p, 'w').write(t)

if __name__ == '__main__':
    slices('troops', troops, 5, 'docs/devlog/troops'); troops_md()
    slices('readme', readme, 3, 'docs/page'); slices('diary', diary, 8, 'docs/devlog/page')
    alts('README.md', readme); alts('docs/devlog/README.md', diary)
