"""Schnelle Kampfmusik zu "Glut": das Zupfmotiv treibt durch, dazu galoppierende Trommeln, Streicher und Hoerner. Frei erfunden.
55,385 s, genau die Haelfte der ruhigen Fassung. Aufruf: glut_schnell.py <Ausgabe> <156|182>"""
import sys
import klang, still9
from klang import *
OUT=sys.argv[1]; BPM=int(sys.argv[2])
def zack(f,on,v): x=still9.zupf(f,on,v); return x*np.exp(-np.arange(len(x))/SR*5)*1.25
klang.INST["zack"]=zack
CH={"G":"G2 G3 Bb3 D4 G4","Eb":"Eb2 G3 Bb3 Eb4 G4","Ab":"Ab2 Ab3 C4 Eb4 Ab4","D":"D2 A3 C4 D4 F#4","C":"C2 G3 C4 Eb4 G4","Bb":"Bb2 F3 Bb3 D4 F4","F":"F2 A3 C4 F4 A4"}
# Teile: a Antrieb, b Melodie, c Luft holen, d Hoehepunkt. Je Teil: Akkorde pro Takt und Melodie
A=("G G Eb D","")
B=("G Eb C D G Bb Ab D","G4/1 Bb4/.5 G4/.5 D5/1.5 C5/.5 | Bb4/1 G4/1 Eb4/1 G4/1 | C5/1.5 Bb4/.5 G4/1 Eb4/1 | F#4/1 A4/1 D4/1 -/1 | G4/1 Bb4/.5 C5/.5 D5/1.5 G5/.5 | F5/1 D5/1 Bb4/1 D5/1 | C5/1.5 Ab4/.5 Eb5/1 C5/1 | D5/1.5 C5/.5 A4/1 -/1")
C=("G Ab G Ab","")
D=("Eb F G G Eb F D D","G5/1.5 F5/.5 Eb5/1 Bb4/1 | A4/1 C5/1 F5/1.5 Eb5/.5 | D5/2 Bb4/1 G4/1 | G4/.5 A4/.5 Bb4/.5 C5/.5 D5/1 -/1 | G5/1.5 F5/.5 Eb5/1 G5/1 | A5/1 F5/1 C5/1 F5/1 | F#5/2 D5/1 A4/1 | D5/1 C5/.5 A4/.5 F#4/1 -/1")
FORM={156:[("a",A),("b",B),("c",C),("d",D),("a2",A),("d",D)],182:[("a",A),("b",B),("c",C),("d",D),("a2",(A[0]+" G Eb",A[1])),("b2",(B[0][:0]+"G Eb C D",B[1].split(" | G4/1 Bb4/.5 C5")[0])),("d",D)]}[BPM]
def make(chip):
    klang.RNG=np.random.default_rng(11); beats=round(55.384615*BPM/60); k=Song(beats,BPM); start=0
    for name,(chords,mel) in FORM:
        p=name[0]; ch=chords.split(); air=p=="c"; top=p=="d"
        for t,cn in enumerate(ch):
            b=start+4*t; c=[midi(x) for x in CH[cn].split()]; last=t==len(ch)-1
            for i in range(8): # Glut-Motiv in Achteln, im Hoehepunkt mit Sechzehnteln dazwischen
                m=c[(0,2,3,1,4,2,3,1)[i]]
                k.note("parp" if chip else "zack",m,b+i*.5,.35,(.13 if chip else .22)*(1.25 if i in(0,3,6) else .85),(-.4,.4,-.2,.2)[i%4],.18)
                if (top or p=="b") and i%2: k.note("parp" if chip else "zack",m+12,b+i*.5+.25,.2,.06 if chip else .1,.3,.18)
            # Bass galoppiert: lang-kurz-kurz
            if not air or t%2==0:
                for q in range(4):
                    for o,g in((0,1),(.5,.7),(.75,.8)):
                        if last and q==3: continue
                        k.note("ctri" if chip else "spicc",c[0]+(12 if not chip and c[0]<41 else 0),b+q+o,.22,(.2 if chip else .24)*g,0,.08)
            k.note("ctri" if chip else "bass",c[0],b,.8,.22,0,.06)
            # Trommeln
            lo,mi,hh=("nkick","nsnare","nhat") if chip else ("taikolo","snare","shake")
            if air: k.beat(lo,"x-----x-",b,.5,.4 if chip else .26,0,.12); k.beat(hh,"x-o-x-o-x-o-x-o-",b,.25,.16,-.3,.1)
            else:
                k.beat(lo,"x--x--x-" if t%2==0 else "x--x-xx-",b,.5,.55 if chip else .32,0,.08)
                k.beat(mi,"--x---x-",b,.5,.34 if chip else .3,.1,.15)
                k.beat(hh,"o.x.o.x.o.x.o.x.",b,.25,.18 if chip else .3,-.3,.05)
                if not chip: k.beat("taiko","-----..x.-..--x-" if top else "----------..--x-",b,.25,.22,.25,.12)
            if last: k.beat(mi if chip else "taiko","..oooxxx" if not air else ".ooxxxxx",b+2,.25,.34,-.1,.15)
            if top and not chip and t%2==0: k.note("low",c[0]+12,b,1.4,.13,-.3,.2)
        b=start
        if mel:
            k.tune("p25" if chip else "horn",mel,b,.13 if chip else .2,.05,.25,-12)
            if top: k.tune("p12" if chip else "trumpet",mel,b,.055 if chip else .085,.3,.25)
        if not chip and p in "bd": k.beat("crash","x",b,1,.3)
        start+=4*len(ch)
    assert start==beats,(start,beats)
    x=k.done(1.0,.6,.08,.5); x=x*10**((-17-lufs(x))/20); return limit(x,.8)
for v in"ab":
    x=make(v=="b"); np.save(f"{OUT}/schnell_{BPM}{v}.npy",x.astype("f4")); print(BPM,v,round(x.shape[1]/SR,3),"LUFS",round(float(lufs(x)),1),"Spitze",round(float(np.abs(x).max()),2),"je 9 s",[int(lufs(x[:,int(i*9.23*SR):int((i+1)*9.23*SR)])) for i in range(6)])
