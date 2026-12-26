"""Symbole der Hauptfiguren aus den grossen Gespraechsbildern: helden_symbol.py <oathlight/faces> <oathlight/icons>"""
import sys
from PIL import Image,ImageEnhance,ImageFilter
CUT=dict(sileth=(.2,.27,.66),odrun=(.12,.18,.72),rauna=(.12,.12,.72),ysmeth=(.1,.2,.72),merrowin=(.14,.08,.72),urshka=(.2,.1,.72),qarrith=(.18,.06,.74),vharoth=(.08,.06,.84)) # links, oben, Kante
for n,(x,y,s) in CUT.items():
    im=Image.open(f"{sys.argv[1]}/{n}.webp").convert("RGB"); w=im.width
    im=im.crop([int(v*w) for v in(x,y,min(x+s,1),min(y+s,1))]).resize((80,80),Image.BOX)
    im=ImageEnhance.Contrast(im.filter(ImageFilter.UnsharpMask(1,60,0))).enhance(1.08).quantize(64,method=1,dither=0).convert("RGB")
    im.resize((160,160),Image.NEAREST).save(f"{sys.argv[2]}/{n}.png")
