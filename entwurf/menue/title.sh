S=/tmp/claude-0/s/473829525900/scratchpad; G=$S/godot/Godot_v4.8-stable_linux.x86_64; cd $S/tp
timeout 40 $G --headless --path . --import 2>&1 | grep -A3 "rror"
r(){ timeout 60 xvfb-run -a -s "-screen 0 800x400x24" $G --path . --rendering-driver opengl3 --audio-driver Dummy "$@" 2>&1 | grep -A3 ERROR; }
for v in a b c; do r p.tscn --resolution 640x264 -- $S/tp/raw_$v.png $v & done; for v in s0 s1 s2; do r p.tscn --resolution 640x264 -- $S/tp/raw_$v.png $v & done; wait; for v in s3 s4 s5; do r p.tscn --resolution 640x264 -- $S/tp/raw_$v.png $v & done; r map.tscn --resolution 594x242 -- $S/tp/raw_map.png x & wait
python3 -I - $S <<'P'
import sys,numpy as np
from PIL import Image
S=sys.argv[1]; b=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16-.47
for n in ('a','b','c','s0','s1','s2','s3','s4','s5','map'):
    a=np.asarray(Image.open(S+f'/tp/raw_{n}.png').convert('RGB')).astype(np.float32)/255; H,W=a.shape[:2]
    l=(a*[.3,.59,.11]).sum(-1,keepdims=True); a=np.clip(l+(a-l)*1.12,0,1)
    a=np.clip(a+np.tile(b,(H//4+1,W//4+1))[:H,:W,None]*.045,0,1)
    Image.fromarray((a*255).astype(np.uint8)).quantize(80,method=Image.MEDIANCUT,kmeans=4,dither=Image.NONE).save(S+f'/tp/t_{n}.png')
o=Image.new('RGB',(1600,1990))
for i in range(6): o.paste(Image.open(S+f'/tp/t_s{i}.png').convert('RGB').resize((800,330),Image.LANCZOS),(i%2*800,i//2*330))
for i,n in enumerate('abc'): o.paste(Image.open(S+f'/tp/t_{n}.png').convert('RGB').resize((800,330),Image.LANCZOS),(i%2*800,990+i//2*330))
o.save(S+'/c.png')
P
