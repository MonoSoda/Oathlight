"""Drei Profilbilder im Pixelstil, 1024 x 1024, auch rund zugeschnitten gut lesbar. Aufruf: profil.py <Bilder> <Ausgabe>"""
import sys, numpy as np
from PIL import Image, ImageDraw
RAW,OUT=sys.argv[1:3]; N=128
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
def hexa(h): return np.array([int(h[i:i+2],16) for i in(0,2,4)])
def grad(cols,f):
    """Verlauf mit Punktraster, f je Pixel 0..1"""
    c=np.array([hexa(x) for x in cols]); v=np.clip(f,0,.999)*(len(cols)-1); i=(v+np.tile(B,(N//4,N//4))-.0).astype(int).clip(0,len(cols)-1)
    return Image.fromarray(c[i].astype('uint8'))
Y,X=np.mgrid[0:N,0:N]
def stars(im,n,seed,top=70):
    r=np.random.default_rng(seed)
    for _ in range(n): im.putpixel((int(r.integers(0,N)),int(r.integers(0,top))),[(255,236,190),(200,180,255),(255,255,255)][int(r.integers(0,3))])
def hills(d,base,amp,col,seed):
    r=np.random.default_rng(seed); p=r.uniform(0,6.28,3)
    for x in range(N): d.line((x,int(base+amp*(np.sin(x*.05+p[0])+.5*np.sin(x*.11+p[1])+.25*np.sin(x*.23+p[2]))),x,N),fill=col)
def flame(d,cx,y,s):
    for k,c in((1.,'#c8321e'),(.78,'#ff7a1e'),(.52,'#ffc23c'),(.28,'#fff3c0')):
        h=s*2.5*k; w=s*k
        for j in range(int(h)):
            f=j/h; ww=w*np.sin(np.pi*min(1,(.25+f*.75)))**.8*(1-f*.25); o=np.sin(f*5)*s*.16*f
            d.line((round(cx+o-ww),round(y-j),round(cx+o+ww),round(y-j)),fill=c)
def save(im,n): im.resize((1024,1024),0).save(f'{OUT}/profil_{n}.png')
# A Tarin
a=grad(['ffb347','f0652f','a12f5e','4b1f66','1a1036'],np.hypot(X-70,Y-60)/88); 
t=Image.open(f'{RAW}/tarin_kopf.png').convert('RGBA'); t=t.crop((16,20,236,240)).resize((N,N),Image.LANCZOS)
al=np.array(t)[...,3]>110; q=t.convert('RGB').quantize(40,dither=0).convert('RGB')
o=np.zeros_like(al); 
for dy,dx in((0,1),(0,-1),(1,0),(-1,0)): o|=np.roll(al,(dy,dx),(0,1))
arr=np.array(a); arr[o]=hexa('1a0f2e'); arr[al]=np.array(q)[al]; save(Image.fromarray(arr),'A')
# B Leuchtturm
b=grad(['140d30','2a1650','5a2468','a8385a','f0743a','ffb95a'],Y/100); stars(b,38,3,55); 
glow=np.hypot(X-64,(Y-36))/44; m=np.array(b).astype(float); g=np.floor(np.clip(1-glow,0,1)*5+np.tile(B,(32,32)))/5; m+=g[...,None]*np.array([150,80,20]); b=Image.fromarray(m.clip(0,255).astype('uint8')); d=ImageDraw.Draw(b)
hills(d,88,6,'#5a2a5e',1); hills(d,98,5,'#381a4a',5)
for y in range(56,N):
    w=11+(y-56)*.10; 
    for x in range(int(64-w),int(64+w)+1):
        f=(x-64)/w; row=(y-56)//6; j=(x+(row%2)*5)%10==0 or (y-56)%6==0
        c=['#f2a05a','#b8606a','#7a3f6e','#4b2a5c'][min(3,int((f+1)*2))]; 
        c=hexa(c[1:])*(.72 if j else 1); b.putpixel((x,y),tuple(int(v) for v in c))
d.rectangle((48,50,80,56),fill='#3a1f4c'); d.rectangle((48,50,80,51),fill='#ffc070')
for x in range(48,81,8): d.rectangle((x,45,x+4,50),fill='#6e3c66'); d.line((x,45,x+4,45),fill='#ffc070')
flame(d,64,49,12); d.rectangle((60,74,68,86),fill='#23123a'); d.rectangle((62,76,66,85),fill='#ffb648')
hills(d,117,3,'#1c0f30',9); save(b,'B')
# C Schwur-Zeichen: Schild mit Flamme
c=grad(['3a2a86','2a1c62','1a1040','0e0826'],np.hypot(X-64,Y-60)/84); stars(c,60,8,128); d=ImageDraw.Draw(c)
def shield(k,col):
    for y in range(-46,53):
        f=(y+46)/98; w=40*(1 if f<.45 else np.sqrt(max(0,1-((f-.45)/.55)**2))) ; w=w*k
        yy=round(62+(y+0)*k); d.line((round(64-w),yy,round(64+w),yy),fill=col)
shield(1.06,'#12081f'); shield(1.,'#8a5520'); shield(.97,'#ffd070'); shield(.90,'#c98a34'); shield(.84,'#12081f'); shield(.81,'#2b56b0')
im=np.array(c); mask=(im==hexa('2b56b0')).all(-1); im[mask&(X>64)]=hexa('1d3c88'); im[mask&((X-64)**2+(Y-66)**2<24**2)&((X+Y)%2==0)]=hexa('4a7ad8'); c=Image.fromarray(im); d=ImageDraw.Draw(c)
flame(d,64,86,17); d.rectangle((50,87,78,90),fill='#ffd070'); d.rectangle((54,91,74,93),fill='#8a5520'); save(c,'C')
S=Image.new('RGB',(1500,760),(13,17,23)); 
for i,n in enumerate('ABC'):
    p=Image.open(f'{OUT}/profil_{n}.png'); S.paste(p.resize((480,480),0),(10+i*497,10)); mk=Image.new('L',(960,960)); ImageDraw.Draw(mk).ellipse((0,0,959,959),fill=255)
    S.paste(p.resize((220,220),Image.LANCZOS),(60+i*497,515),mk.resize((220,220))); S.paste(p.resize((48,48),Image.LANCZOS),(330+i*497,600),mk.resize((48,48)))
S.save(f'{OUT}/profil_uebersicht.png')
