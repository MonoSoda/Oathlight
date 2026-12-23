import sys
from PIL import Image,ImageDraw,ImageFilter,ImageChops
S='/tmp/claude-0/s/473829525900/scratchpad/'
import re
lead=dict(re.findall(r'(\w+) = "([0-9a-f]{6})"',open(S+'art_scene/romulus3d/style/k_troops.gd').read()))
K='guard dwarf archer hare wolf cat rider captain healer engineer frost wolf_beast'.split()
sheet=Image.new('RGBA',(170*6,340),(52,60,72,255))
for n,k in enumerate(K):
    N=480;c=tuple(int(lead[k][i:i+2],16) for i in(0,2,4))
    bg=Image.new('RGBA',(N,N),(0,0,0,0));d=ImageDraw.Draw(bg)
    mix=lambda a,b,t:tuple(int(x+(y-x)*t) for x,y in zip(a,b))
    d.ellipse((4,4,N-5,N-5),fill=(250,240,214,255))
    for i in range(60):
        t=i/59;r=(N/2-22)*(1-t);cc=mix(mix(c,(0,0,0),.28),mix(c,(255,255,255),.38),t)
        d.ellipse((N/2-r,N/2-r*1.0,N/2+r,N/2+r),fill=cc+(255,))
    f=Image.open(S+f'art_tmp/icon_{k}.png').convert('RGBA')
    a=f.split()[3];o=a.filter(ImageFilter.MaxFilter(13))
    ol=Image.new('RGBA',(N,N),(28,24,38,255));ol.putalpha(o)
    fig=Image.alpha_composite(ol,f)
    m=Image.new('L',(N,N),0);ImageDraw.Draw(m).ellipse((20,20,N-21,N-21),fill=255)
    fig.putalpha(ImageChops.multiply(fig.split()[3],m))
    im=Image.alpha_composite(bg,fig).resize((160,160),Image.LANCZOS)
    im.save(S+f'art_out/icons/{k}.png');sheet.alpha_composite(im,(170*(n%6)+5,170*(n//6)+5))
sheet.save(S+'art_tmp/icons_sheet.png')
