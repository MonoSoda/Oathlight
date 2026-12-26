#!/bin/bash
# Eine Hauptfigur schnell ansehen, ohne etwas im Spiel zu aendern.
# kopf.sh NAME [NETZ]  -> $S/kopf/NAME.jpg: Gespraechsbild mit allen Mienen, dazu ganze Figur vorn und hinten
. "$(dirname "$0")/umgebung.sh"
N=$1; K=${2:-$1}; D="$S/kopf"; mkdir -p "$D"
timeout 60 "$G" --headless --path werkzeug/figuren -s res://style/k_bake.gd -- "$K" 2>&1 | grep -A3 "STAT\|SCRIPT" | cut -c1-140
X() { mkdir -p "$D/$1/bilder"; S="$D/$1" timeout 110 xvfb-run -a -s "-screen 0 1100x1100x24" "$G" --path werkzeug/figuren --rendering-driver opengl3 --audio-driver Dummy "res://style/$2.tscn" >/dev/null 2>&1; }
NUR=$N X "$N" gesichter & NUR=$K DREH=0 X "$N"0 ganz & wait
NUR=$K DREH=3.0 X "$N"3 ganz
python3 - "$D" "$N" "$K" <<'P'
import sys
from PIL import Image
D, n, k = sys.argv[1:]
o = Image.new('RGB', (2000, 1000), (58, 72, 84))
def put(p, box):
    a = Image.open(p).convert('RGBA'); a = a.crop(a.getbbox()) if box[2] < 0 else a
    w, h = abs(box[2]), box[3]; f = min(w / a.width, h / a.height); a = a.resize((int(a.width * f), int(a.height * f)), 1); o.paste(a, (box[0], box[1]), a)
g = f'{D}/{n}/bilder/gross_{n}'
put(g + '.png', (0, 0, 800, 800))
for i, m in enumerate(['froh', 'zorn', 'trauer', 'staunt']): put(f'{g}_{m}.png', (800 + 400 * (i % 2), 400 * (i // 2), 400, 400))
for i, d in enumerate('03'): put(f'{D}/{n}{d}/bilder/ganz_{k}.png', (1610, 500 * i, -390, 495))
o.save(f'{D}/{n}.jpg', quality=92)
P
echo "$D/$N.jpg"
