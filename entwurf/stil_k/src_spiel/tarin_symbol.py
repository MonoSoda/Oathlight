"""Tarins rundes Knopfsymbol aus dem grossen Gespraechsbild (vorher werkzeug/gesichter.sh tarin).
Aufruf: tarin_symbol.py <gross_tarin.png> <Ziel captain.png>"""
import sys
import numpy as np
from PIL import Image,ImageEnhance,ImageFilter
N=64 # etwas feiner als die anderen, damit die Augen klar bleiben
DARK=np.array([23,16,34]); L=np.array([0xb8,0x2a,0x3a],float)
yy,xx=np.mgrid[0:N,0:N]; R=np.hypot(xx-(N-1)/2,yy-(N-1)/2)*48/N
im=Image.open(sys.argv[1]).convert("RGBA"); w=im.width/1024
im=im.crop([int(v*w) for v in(150,215,874,939)]).resize((N*8,N*8),Image.LANCZOS)
a=np.asarray(im).astype(float).reshape(N,8,N,8,4); al=a[...,3:]/255; s=al.sum((1,3)); c=(a[...,:3]*al).sum((1,3))/np.maximum(s,1e-6); m=s[...,0]/64>.45
c=Image.fromarray(c.clip(0,255).astype("u1")); c=ImageEnhance.Brightness(c).enhance(1.12); c=ImageEnhance.Contrast(c).enhance(1.1)
c=c.filter(ImageFilter.UnsharpMask(1,70,0)); c=np.asarray(c.quantize(64,method=Image.Quantize.MEDIANCUT,dither=0).convert("RGB")).astype(float)
t=np.hypot(xx-21,yy-17)/41+((xx+yy)%2)*.07; lvl=np.digitize(t,[.42,.78]); bg=np.stack([L*.72+255*.28,L*.95,L*.62+np.array([20,10,60])*.3])[lvl]
p=np.pad(m,1); o=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~m; bg[o]=DARK; bg[m]=c[m]
bg[R>20.8]=[246,226,170]; hi=(R>20.8)&(xx+yy>N+4); bg[hi]=[201,138,52]; bg[(R>20.8)&(R<21.7)&~hi]=[255,246,214]; bg[R>22.6]=DARK
Image.fromarray(np.dstack([bg.clip(0,255),(R<23.9)*255.]).astype("u1"),"RGBA").resize((192,192),Image.NEAREST).save(sys.argv[2])
