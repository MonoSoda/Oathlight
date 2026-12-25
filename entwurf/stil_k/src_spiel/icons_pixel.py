"""Truppen- und Bau-Symbole als Pixel-Bilder aus den gerenderten Spielfiguren.
Aufruf: icons_pixel.py <Ordner mit px_*.png> <Ordner icons> <Ordner alte Bau-Symbole>"""
import sys,colorsys
import numpy as np
from PIL import Image,ImageFilter,ImageEnhance
SRC,OUT,OLD=sys.argv[1:4]; N=48
LEAD=dict(guard="2456e0",spear="2fa8e6",hunter="8f9a2a",archer="1f9a48",dwarf="e07018",hare="d8a818",wolf="7f8ca8",cat="0f8f96",rider="3f7fe8",healer="d8588a",reviver="22a070",engineer="8a5226",captain="b82a3a",officer="c08a1c")
FROM=dict(captain="hero",officer="captain",reviver="healer")
BUILD="ballista barricade catapult pit ram spikes tent tower".split()
DARK=np.array([23,16,34])
yy,xx=np.mgrid[0:N,0:N]; R=np.hypot(xx-(N-1)/2,yy-(N-1)/2)
def small(im,n,top=24):
    a=np.asarray(im.convert("RGBA")).astype(float); s=a.shape[0]//n; a=a[:s*n,:s*n].reshape(n,s,n,s,4)
    al=a[...,3:]/255; w=al.sum((1,3)); c=(a[...,:3]*al).sum((1,3))/np.maximum(w,1e-6); al=w[...,0]/s/s
    im=Image.fromarray(c.clip(0,255).astype("u1")); im=ImageEnhance.Color(im).enhance(1.15); im=ImageEnhance.Contrast(im).enhance(1.12)
    # wenige feste Farben wie bei echten Pixel-Bildern
    m=al>.45; px=np.asarray(im)[m]; pal=Image.fromarray(px[None]).quantize(top,method=Image.Quantize.MAXCOVERAGE,dither=0)
    c=np.asarray(im).copy(); c[m]=np.asarray(pal.convert("RGB"))[0]
    return c.astype(float),m
def rim(m):
    p=np.pad(m,1); return (p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m
def save(c,a,name):
    im=Image.fromarray(np.dstack([c.clip(0,255),a*255]).astype("u1"),"RGBA"); im.resize((192,192),Image.NEAREST).save(f"{OUT}/{name}.png")
for k,lead in LEAD.items():
    im=Image.open(f"{SRC}/px_{FROM.get(k,k)}.png").convert("RGBA")
    if k=="reviver": # Rosa wird Gruen
        a=np.asarray(im).astype(float); r,g,b=a[...,0],a[...,1],a[...,2]; m=(r>g+30)&(b>g+10); l=(.3*r+.59*g+.11*b)/255*1.15; t=np.clip(l,0,1)[...,None]
        a[...,:3]=np.where(m[...,None],np.array([14,107,74])*(1-t)+np.array([141,240,176])*t,a[...,:3]); im=Image.fromarray(a.clip(0,255).astype("u1"),"RGBA")
    c,m=small(im,N); L=np.array([int(lead[i:i+2],16) for i in(0,2,4)],float)
    # Hintergrund in drei Stufen, dazwischen im Schachbrett gemischt
    t=np.hypot(xx-16,yy-13)/31+((xx+yy)%2)*.07; lvl=np.digitize(t,[.42,.78]); shade=np.stack([L*.72+255*.28,L*.95,L*.62+np.array([20,10,60])*.3])
    bg=shade[lvl]; o=rim(m); bg[o]=DARK; bg[m]=c[m]
    bg[R>20.8]=[246,226,170]; hi=(R>20.8)&(xx+yy>N+4); bg[hi]=[201,138,52]; bg[(R>20.8)&(R<21.7)&~hi]=[255,246,214]; bg[R>22.6]=DARK
    save(bg,(R<23.9).astype(float),k)
for k in BUILD:
    im=Image.open(f"{OLD}/{k}.png").convert("RGBA").resize((N*4,N*4),Image.LANCZOS); c,m=small(im,N,20); save(c,m.astype(float),k)
