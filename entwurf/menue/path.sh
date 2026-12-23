S=/tmp/claude-0/s/473829525900/scratchpad; G=$S/godot/Godot_v4.8-stable_linux.x86_64; cd $S/tp
timeout 40 $G --headless --path . --import 2>&1 | grep -A3 "rror"
for m in ${@:-a b c d}; do mkdir -p $S/pf/$m; timeout 75 xvfb-run -a -s "-screen 0 800x400x24" $G --path . --rendering-driver opengl3 --audio-driver Dummy path.tscn --resolution 594x242 -- $S/pf/$m $m 2>&1 | grep -A3 ERROR & done; wait
python3 -I - $S <<'P'
import sys
from PIL import Image
S=sys.argv[1]; o=Image.new('RGB',(1788,968))
for j,m in enumerate('abcd'):
    for i,f in enumerate((15,38,60)): o.paste(Image.open(f'{S}/pf/{m}/{f:04d}.png').convert('RGB'),(i*597,j*242))
o.save(S+'/c.png')
P
