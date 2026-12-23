S=/tmp/claude-0/s/473829525900/scratchpad; G=$S/godot/Godot_v4.8-stable_linux.x86_64; cd $S/tp
r(){ timeout 60 xvfb-run -a -s "-screen 0 800x700x24" $G --path . --rendering-driver opengl3 --audio-driver Dummy p.tscn --resolution $2 -- $S/tp/raw_$3$1.png s$1 2>&1 | grep -A3 ERROR; }
export -f r; export S G
for i in 0 1 2 3 4 5; do echo "$i 640x264 w"; echo "$i 480x412 h"; done | xargs -P4 -L1 bash -c 'r $0 $1 $2'
python3 -I - $S <<'P'
import sys,numpy as np
from PIL import Image
S=sys.argv[1]; b=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
o=Image.new('RGB',(6*300,124+258))
for k in 'wh':
  for i in range(6):
    a=np.asarray(Image.open(S+f'/tp/raw_{k}{i}.png').convert('RGB')).astype(np.float32)/255; H,W=a.shape[:2]
    l=(a*[.3,.59,.11]).sum(-1,keepdims=True); a=np.clip(l+(a-l)*1.12,0,1)
    a=np.clip(a+np.tile(b,(H//4+1,W//4+1))[:H,:W,None]*.045,0,1)
    q=Image.fromarray((a*255).astype(np.uint8)).quantize(80,method=Image.MEDIANCUT,kmeans=4,dither=Image.NONE)
    q.save(f'/home/user/Romulus/oathlight/art/title_{k}{i}.png')
    o.paste(q.convert('RGB').resize((300,124 if k=='w' else 257)),(i*300,0 if k=='w' else 124))
o.save(S+'/c.png')
P
