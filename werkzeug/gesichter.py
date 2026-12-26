"""Bilder fuer die Gespraeche. Aufruf: gesichter.py <Ordner mit gross_*.png> <Zielordner>"""
import os,sys,zlib
import numpy as np
from PIL import Image,ImageDraw,ImageFilter,ImageEnhance
SRC,OUT=sys.argv[1:3]; N=1024
# Name -> Ort, Himmel oben, Himmel unten, Schatten der Landschaft, Funken
LOOK=dict(tarin=("feuer",(38,26,66),(236,120,62),(44,24,48),(255,196,96)),falk=("huegel",(58,120,190),(250,214,150),(40,72,92),(255,244,200)),
soldat=("burg",(50,96,170),(236,206,170),(36,52,92),(255,240,200)),fennik=("wald",(60,140,130),(250,220,130),(34,74,52),(255,240,150)),
dagna=("hoehle",(38,18,24),(220,96,40),(40,20,24),(255,170,70)),pikk=("wald",(40,60,90),(150,180,110),(26,44,46),(200,255,130)),
sileth=("wald",(20,66,70),(150,214,150),(14,48,46),(220,255,170)),odrun=("hoehle",(44,18,26),(236,110,40),(44,20,24),(255,190,80)),
rauna=("berge",(30,60,100),(170,214,232),(38,62,88),(230,250,255)),rauna_beast=("berge",(16,22,54),(92,120,190),(18,26,52),(200,226,255)),
ysmeth=("wald",(18,14,50),(110,74,176),(20,14,46),(214,190,255)),merrowin=("hoehle",(12,22,34),(30,130,124),(12,26,36),(90,255,232)),
urshka=("berge",(54,34,66),(236,150,110),(66,40,58),(255,220,190)),qarrith=("feuer",(40,10,44),(196,50,84),(42,10,40),(255,190,80)),
vharoth=("burg",(16,10,36),(120,56,150),(18,12,36),(216,180,255)),vharoth_frei=("burg",(60,84,150),(250,190,120),(62,60,96),(255,236,180)))
yy,xx=np.mgrid[0:N,0:N]/N
def veil(img,col,mask):
    img[:]=img*(1-mask[...,None])+np.array(col,float)*mask[...,None]
def drawn(fn,blur):
    m=Image.new("L",(N,N),0); fn(ImageDraw.Draw(m)); return np.asarray(m.filter(ImageFilter.GaussianBlur(blur))).astype(float)/255
def tree(d,x,y,h):
    d.rectangle((x-h*.03,y-h*.2,x+h*.03,y+40),fill=255)
    for i in range(4): t=y-h*.15-i*h*.21; w=h*(.27-.052*i); d.polygon([(x-w,t),(x+w,t),(x,t-h*.36)],fill=255)
def ground(place,r,z):
    """eine Ebene der Landschaft, z 0 = fern, 1 = nah"""
    base=N*(.56+.2*z)
    def f(d):
        if place in("wald","huegel"):
            for x in np.arange(-40,N+80,(70 if place=="wald" else 190)+50*z): tree(d,x+r.uniform(-30,30),base+r.uniform(0,40),r.uniform(260,420)*((.75 if place=="wald" else .45)+.6*z))
            pts=[(x,base+30*np.sin(x/170+5*z)) for x in range(0,N+1,64)]
        elif place in("berge","feuer"):
            pts=[]; x=-60
            while x<N+200: pts+=[(x,base+r.uniform(0,60)),(x+r.uniform(70,120),base-r.uniform(150,300)*(1.15-.5*z)*(1 if place=="berge" else .7))]; x+=r.uniform(170,260)
            pts=[(0,base)]+pts+[(N,base)]
        elif place=="burg":
            for x in np.arange(-20,N,240-60*z):
                w=r.uniform(60,96); t=base-r.uniform(180,420)*(1-.35*z); x+=r.uniform(0,60)
                d.rectangle((x,t,x+w,N),fill=255); d.polygon([(x-14,t),(x+w+14,t),(x+w/2,t-w*1.7)],fill=255)
            pts=[]
            for x in range(0,N,48): pts+=[(x,base),(x,base-26),(x+26,base-26),(x+26,base)]
            pts.append((N,base))
        else: # Hoehle: Zapfen von oben, Felsen unten
            for x in np.arange(-20,N+40,90): h=r.uniform(120,420)*(1-.3*z); w=r.uniform(46,90); d.polygon([(x-w,0),(x+w,0),(x+r.uniform(-20,20),h)],fill=255)
            pts=[]
            for x in range(0,N+60,60): pts.append((x,base+r.uniform(-90,70)))
        d.polygon([(0,N)]+pts+[(N,N)],fill=255)
    return drawn(f,9-7*z)
for name,(place,top,low,land,spark) in LOOK.items():
    if len(sys.argv)>3 and name not in sys.argv[3].split(","): continue
    r=np.random.default_rng(zlib.crc32(name.encode())); t=np.clip(yy*1.35,0,1)**1.2
    b=np.array(top,float)*(1-t[...,None])+np.array(low,float)*t[...,None]
    glow=np.exp(-((xx-.56)**2+(yy-.44)**2)/.085); veil(b,np.minimum(255,np.array(low)*.6+np.array(spark)*.5),glow*.62)
    for z in(0,.5,1): veil(b,np.array(land)*(.55+.45*z)+np.array(low)*(.45-.45*z)*.9,ground(place,r,z)*.94)
    veil(b,low,np.clip(yy-.62,0,1)*.7) # Dunst am Boden
    back,seed=b,r.bit_generator.state
    for mien in("","_froh","_zorn","_trauer","_staunt","_denkt"):
        if not os.path.exists(f"{SRC}/gross_{name}{mien}.png"): continue
        b=back.copy(); r.bit_generator.state=seed # gleicher Hintergrund, gleiche Funken
        im=Image.open(f"{SRC}/gross_{name}{mien}.png").convert("RGBA"); a=np.asarray(im).astype(float); m=a[...,3:]/255; c=a[...,:3]
        al=Image.fromarray(a[...,3].astype("u1"))
        soft=np.asarray(al.filter(ImageFilter.GaussianBlur(26))).astype(float)/255; veil(b,np.array(land)*.4,np.vstack([np.repeat(soft[:1],14,0),soft[:-14]])*.5)
        line=np.asarray(al.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.2))).astype(float)/255; veil(b,(22,14,32),line)
        # sanfter Verlauf auf der Figur: unten ruhiger, damit das Gesicht fuehrt
        c=c*(1.04-.34*np.clip(yy-.55,0,1)[...,None]*1.6)
        b=b*(1-m)+c*m
        d=Image.new("L",(N,N),0); q=ImageDraw.Draw(d)
        for _ in range(34):
            x,y,s=r.uniform(0,N),r.uniform(0,N*.95),r.uniform(2.5,8); q.polygon([(x,y-s*1.5),(x+s,y),(x,y+s*1.5),(x-s,y)],fill=int(r.uniform(120,255)))
        d=np.asarray(d).astype(float)/255; d=np.clip(d+np.asarray(Image.fromarray((d*255).astype("u1")).filter(ImageFilter.GaussianBlur(9))).astype(float)/255*1.6,0,1); veil(b,spark,d*(1-m[...,0]*.85))
        b*=(1-.42*np.clip(np.hypot(xx-.5,yy-.48)-.42,0,1)*2)[...,None]
        im=Image.fromarray(b.clip(0,255).astype("u1")); im=ImageEnhance.Contrast(im).enhance(1.05).resize((512,512),Image.LANCZOS)
        im.save(f"{OUT}/{name}{mien}.webp",quality=93,method=6)
