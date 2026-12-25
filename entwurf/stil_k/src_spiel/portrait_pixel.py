"""Pixel-Portraets fuer Gespraeche und Erzaehlleiste. Aufruf: portrait_pixel.py <Ordner mit px_*.png> <art> <icons>"""
import sys
import numpy as np
from PIL import Image,ImageEnhance
SRC,ART,ICONS=sys.argv[1:4]; N=80; rng=np.random.default_rng(4)
yy,xx=np.mgrid[0:N,0:N]
for name,src,top,low,rim in (("ysmeth","ysmeth",(22,20,58),(70,52,128),(191,228,255)),("sileth","sileth",(18,40,52),(58,110,92),(255,214,120)),("odrun","odrun",(44,18,26),(150,54,30),(255,190,70)),("merrowin","merrowin",(22,18,32),(66,60,84),(24,232,208)),("urshka","urshka",(28,34,56),(120,128,150),(240,244,255)),("rauna","rauna",(26,44,66),(92,122,146),(200,240,255)),("rauna_beast","rauna_beast",(20,26,48),(74,92,130),(170,220,255)),("qarrith","qarrith",(40,14,44),(130,40,74),(255,196,60)),("vharoth","vharoth",(20,14,40),(96,48,120),(214,190,255)),("vharoth_frei","vharoth_frei",(40,52,92),(236,160,96),(255,226,150))):
    if len(sys.argv)>4 and name not in sys.argv[4:]: continue
    im=Image.open(f"{SRC}/px_{src}.png").convert("RGBA").resize((N,N),Image.BOX); a=np.asarray(im).astype(float)
    m=a[...,3]>120
    t=np.clip(yy/N+((xx+yy)%2)*.06,0,1); band=np.digitize(t,[.2,.4,.6,.8])/4
    bg=np.array(top)*(1-band[...,None])+np.array(low)*band[...,None]
    for x in range(-2,N,9): # Staemme des Riesenwalds
        w=int(rng.integers(3,6)); x+=int(rng.integers(0,4)); sel=(xx>=x)&(xx<x+w); bg[sel]=bg[sel]*.62
    d=np.hypot(xx-60,yy-15); 
    if name=="ysmeth": bg[(d<8)&(np.hypot(xx-63,yy-12)>7)]=rim
    else:
        for _ in range(16): bg[rng.integers(4,N-14),rng.integers(3,N-3)]=rim
    c=np.asarray(ImageEnhance.Contrast(Image.fromarray(a[...,:3].astype("u1"))).enhance(1.12)).astype(float)
    p=np.pad(m,1); out=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m
    bg[m]=c[m]; bg[out]=(23,16,34)
    pic=Image.fromarray(bg.clip(0,255).astype("u1")).quantize(64,method=1,dither=0).convert("RGB")
    pic.resize((400,400),Image.NEAREST).save(f"{ART}/{name}.png")
    pic.resize((160,160),Image.NEAREST).save(f"{ICONS}/{name}.png")
