"""Alle Stuecke: eigene Themen, Begleitung, Bass, Schlagwerk."""
import sys
from klang import *
OUT=sys.argv[1]; ONLY=sys.argv[2:]
def bars(prog): return [chord(c) for c in prog.split()]
def pads(s,prog,start,inst,g,bar=4,oct=0,pan=.3,send=.5):
    """dreistimmig mit enger Stimmfuehrung"""
    last=None
    for i,(r,q) in enumerate(prog):
        base=[r+x for x in q]; best=None
        for inv in range(-2,3):
            v=sorted((n+12*((inv+k)//3) for k,n in enumerate(base)))
            for o in(-12,0,12):
                w=[n+o for n in v]; cst=abs(np.mean(w)-58)*.6+(sum(abs(a-b) for a,b in zip(w,last)) if last else 0)
                if best is None or cst<best[0]: best=(cst,w)
        last=best[1]
        for k,n in enumerate(last): s.note(inst,n+12*oct,start+i*bar,bar*.98,g,(-pan,0,pan)[k],send)
def low(r,floor=36):
    while r>=floor+12: r-=12
    while r<floor: r+=12
    return r
def bassline(s,prog,start,pat,g,inst="bass",bar=4,floor=36,send=.05):
    """pat: Liste (Schlag, Laenge, Stufe 0/5/8)"""
    for i,(r,q) in enumerate(prog):
        nxt=low(prog[(i+1)%len(prog)][0],floor)
        for b,d,k in pat:
            n=low(r,floor)
            if k==5: n+=7
            if k==8: n+=12
            if k=="n":
                if (prog[(i+1)%len(prog)][0]-r)%12==5 and 4 in q: n=nxt-1
                else: n=nxt-(2 if nxt>n else -2) if abs(nxt-n)>2 else n+7
            s.note(inst,n,start+i*bar+b,d,g,0,send)
def arp(s,prog,start,inst,pat,step,g,bar=4,oct=0,pan=.35,send=.35,floor=48,leg=1.):
    for i,(r,q) in enumerate(prog):
        b=low(r,floor); t=[b+x for x in q]; t=t+[x+12 for x in t]+[b+24]
        for k,c in enumerate(pat):
            if c!="-": s.note(inst,t[int(c)]+12*oct,start+i*bar+k*step,step*leg,g*(1.1 if k==0 else .9),pan*(-1 if k%2 else 1),send)

def titel():
    s=Song(96,80); A=bars("Dm Bb F C Gm Dm Bb A"); B=bars("F C Dm Am Bb F Gm A7"); C=bars("Dm Bb F C Gm Bb C D")
    a="D4/1.5 E4/.5 A4/2|G4/1 F4/.5 E4/.5 F4/2|A4/1.5 G4/.5 C5/2|Bb4/.5 A4/.5 G4/1 E4/2|G4/1.5 A4/.5 Bb4/1 D5/1|A4/1.5 G4/.5 F4/1 A4/1|F4/1 G4/.5 F4/.5 D4/1 F4/1|E4/3 C#4/1"
    b="C5/1 F5/1.5 E5/.5 C5/1|D5/1 E5/.5 D5/.5 G4/2|A4/1 D5/1.5 E5/.5 F5/1|E5/1.5 D5/.5 C5/2|Bb4/1 D5/1 F5/1.5 G5/.5|A5/2 F5/1 C5/1|G5/1.5 F5/.5 D5/1 Bb4/1|A4/1 C#5/1 E5/1 G5/1"
    c=a.split("|")[:5]; c="|".join(c)+"|D5/1.5 C5/.5 Bb4/1 F5/1|E5/1.5 D5/.5 C5/1 E5/1|D5/3 A4/1"
    s.tune("horn",a,0,.26,-.15,.5); s.tune("low",a,0,.07,.1,.4,-12)
    s.tune("flute",b,32,.2,.15,.5); s.tune("strings",b,32,.1,-.2,.5,-12)
    s.tune("trumpet",c,64,.2,.1,.5); s.tune("horn",c,64,.2,-.2,.5,-12); s.tune("strings",c,64,.09,.3,.5,12)
    # Gegenstimme der Hoerner im B-Teil und Celli im Schluss
    s.tune("horn","-/4|E4/2 D4/2|F4/3 -/1|A4/1.5 G4/.5 E4/2|D4/3 -/1|C4/2 F4/2|D4/2 G4/2|E4/2 A4/2",32,.1,-.3,.5)
    s.tune("low","D3/1 F3/1 A3/2|Bb3/2 F3/2|C4/1 A3/1 F3/2|G3/2 C3/2|Bb3/1 A3/1 G3/2|F3/2 Bb3/2|C4/2 G3/2|F#3/4",64,.11,.25,.4)
    pads(s,A,0,"strings",.05); pads(s,B,32,"oh",.06); pads(s,C,64,"ah",.085); pads(s,C,64,"strings",.06)
    arp(s,A,0,"harp","01324321",.5,.11); arp(s,B,32,"harp","0132543201325432",.25*1,.08,floor=50); arp(s,C,64,"harp","01324354",.5,.12)
    bassline(s,A,0,[(0,3.8,0)],.2); bassline(s,B,32,[(0,2.8,0),(3,.9,5)],.2); bassline(s,C,64,[(0,1.8,0),(2,1,5),(3,.9,8)],.24)
    for i,(r,q) in enumerate(A+B+C):
        d={2:"timp",9:"timpa",7:"timpg",5:"timpg",0:"timpc",10:"timp"}[r%12]
        if i>=16: s.beat(d,"x--ox-oo",i*4,.5,.3,0,.35)
        elif i%4==0 or i%8==7: s.beat(d,"x---",i*4,1,.24,0,.4)
    s.beat("timpa","....oooo",60,.25,.28,0,.4,1); s.beat("timpa","ooooxxxx",62,.25,.2,0,.4)
    s.beat("swell","x",61.95-.0,4,.7,.2,.4); s.beat("crash","x",64,4,.7,-.2,.5); s.beat("crash","x",80,4,.45,.2,.5)
    return dict(titel=(s.done(1.9,1),-17))
def karte():
    s=Song(84,84); A=bars("Em A Em C G D Am Bsus"); B=bars("C D Em Em C D G B Am Em F B"); C=bars("Em A Em C Am D F Em9")
    a="B4/2 E5/1|C#5/2 A4/1|B4/1 G4/1 F#4/1|G4/3|B4/2 D5/1|A4/2 F#4/1|E4/1 A4/1 C5/1|B4/3"
    b="E5/1.5 D5/.5 C5/1|D5/1 F#5/1 A5/1|G5/2 F#5/1|E5/3|E5/1.5 G5/.5 E5/1|F#5/1 E5/1 D5/1|B4/2 D5/1|D#5/2 F#5/1|E5/1 C5/1 A4/1|B4/2 G4/1|A4/1 C5/1 F5/1|D#5/2 B4/1"
    c="|".join(a.split("|")[:4])+"|C5/1 B4/1 A4/1|F#4/1 A4/1 D5/1|C5/2 A4/1|B4/3"
    s.tune("flute",a,0,.2,-.1,.7,bar=3); s.tune("low",b,24,.17,.15,.5,-12,bar=3); s.tune("flute",b,48-0*3,0,bar=3) if False else None
    s.tune("flute","-/3|-/3|B5/1 A5/1 F#5/1|G5/3|-/3|-/3|D5/1 E5/1 G5/1|F#5/3|C6/1 B5/1 A5/1|G5/3|-/3|F#5/3",24,.12,-.3,.8,bar=3)
    s.tune("flute",c,60,.18,-.1,.7,bar=3); s.tune("bell",c,60,.09,.3,.8,12,bar=3)
    for P,t in((A,0),(B,24),(C,60)):
        arp(s,P,t,"harp","024542" ,.5,.13,bar=3,floor=45,send=.6); pads(s,P,t,"oh" if t!=24 else "strings",.045,bar=3)
        bassline(s,P,t,[(0,2.9,0)],.17,bar=3)
    for i in range(28):
        if i%2==0: s.beat("frame","o--.--" if i<8 else "o-..-.",i*3,.5,.2,0,.5,bar=3)
        if i%4==3: s.beat("bell" if 0 else "tick","--.-..",i*3,.5,.25,.5,.9,bar=3)
        if i%4==1: s.note("bell",[88,83,86,81,88,90,84][i//4],i*3+1.5,1,.045,-.5,1.1)
    return dict(karte=(s.done(2.4,1,.35,.75),-19))
def mission_a():
    P1=bars("Gm F C Gm Bb F C D"); P2=bars("Eb F Gm Gm Eb F Bb D"); P3=bars("Gm F C Gm Bb F D Gm")
    a="G4/1 Bb4/.5 C5/.5 D5/2|C5/.5 D5/.5 C5/.5 A4/.5 F4/2|E4/.5 G4/.5 C5/1 E5/1 D5/.5 C5/.5|D5/1 Bb4/1 G4/2|F5/1.5 D5/.5 Bb4/1 D5/1|C5/1.5 A4/.5 F4/1 A4/1|G4/.5 A4/.5 Bb4/.5 C5/.5 E5/1 C5/1|D5/2 F#4/1 A4/1"
    b="G5/1.5 F5/.5 Eb5/1 Bb4/1|A5/1.5 G5/.5 F5/1 C5/1|Bb5/1 A5/.5 G5/.5 D5/2|G5/.5 F5/.5 D5/.5 C5/.5 Bb4/1 -/1|Eb5/1 G5/1 F5/.5 Eb5/.5 D5/1|C5/1 F5/1 Eb5/.5 C5/.5 A4/1|D5/1.5 C5/.5 Bb4/1 F4/1|A4/1 F#4/1 A4/1 C5/1"
    c="G4/.5 A4/.5 Bb4/.5 C5/.5 D5/2|C5/.5 D5/.5 C5/.5 A4/.5 F4/1 A4/1|E4/.5 G4/.5 C5/1 E5/1 G5/1|D5/.5 C5/.5 Bb4/1 G4/2|F5/1.5 D5/.5 Bb4/1 D5/1|C5/1.5 A4/.5 F4/1 A4/1|A4/1 Bb4/.5 C5/.5 D5/1 F#5/1|G5/2 D5/1 Bb4/1"
    s=Song(96,104)
    s.tune("flute",a,0,.2,-.15,.55); s.tune("reed",b,32,.13,.15,.5); s.tune("flute",c,64,.18,-.15,.55); s.tune("reed",c,64,.07,.25,.5,-12)
    s.tune("low","Bb3/2 D4/2|A3/3 C4/1|G3/2 E4/2|Bb3/4|D4/2 F4/2|C4/2 A3/2|E4/2 G3/2|F#3/4",0,.07,.3,.5)
    s.tune("flute","-/4|-/4|D5/3 -/1|-/3 D5/.5 F5/.5|-/4|-/4|F5/2 D5/1 Bb4/1|C5/1 A4/1 C5/1 D5/1",32,.08,-.4,.6)
    s.tune("low","G3/2 D3/2|F3/2 C4/2|E3/2 G3/2|G3/2 Bb3/2|Bb3/2 F3/2|A3/2 C4/2|F#3/2 A3/2|G3/3 D3/1",64,.09,.3,.5)
    for P,t in((P1,0),(P2,32),(P3,64)):
        arp(s,P,t,"lute","0-132-31" if t!=32 else "01321321",.5,.15,floor=43,send=.3); pads(s,P,t,"strings",.03,send=.6)
        bassline(s,P,t,[(0,1.8,0),(2,1.4,5),(3.5,.45,"n")],.2)
    s.beat("frame","x--.o-..",0,.5,.17,0,.3,24); s.beat("shake","-.o.-.o.",0,.5,.4,.4,.2,8); s.beat("shake",".-o-.-o.",32,.5,.4,.4,.2,16); s.beat("tick","------o-",32,.5,.3,-.5,.5,8)
    calm=s.done(1.6,1,.25,.75)
    k=Song(96,104)
    a="G4/.75 G4/.25 Bb4/.5 C5/.5 D5/1 G4/1|F4/.75 F4/.25 A4/.5 C5/.5 F5/.5 Eb5/.5 C5/1|E5/.75 D5/.25 C5/.5 G4/.5 C5/1 E5/1|D5/.5 C5/.5 Bb4/.5 A4/.5 G4/2|F5/.75 F5/.25 D5/.5 F5/.5 Bb5/1 F5/1|A5/.5 G5/.5 F5/.5 C5/.5 A4/1 C5/1|C5/.5 D5/.5 E5/.5 G5/.5 E5/1 C5/1|D5/1.5 D5/.5 F#5/1 A5/1"
    b="Eb5/2 G5/1 F5/1|F5/2 A5/1 G5/1|Bb5/2 A5/1 G5/1|D5/3 D5/1|G5/1.5 F5/.5 Eb5/1 G5/1|F5/1.5 Eb5/.5 C5/1 F5/1|D5/1 F5/1 Bb5/1 D5/1|A5/2 F#5/1 D5/1"
    c="|".join(a.split("|")[:6])+"|D5/.5 F#5/.5 A5/.5 F#5/.5 D5/.5 F#5/.5 A5/1|Bb5/1 A5/.5 F5/.5 G5/2"
    k.tune("horn",a,0,.24,-.2,.4,-12,v=1); k.tune("trumpet",a,0,.13,.15,.4,leg=.85); k.tune("horn",b,32,.24,-.2,.45,-12,v=1); k.tune("ah",b,32,.12,.2,.6); k.tune("horn",c,64,.22,-.2,.4,-12,v=1); k.tune("trumpet",c,64,.17,.15,.4,leg=.85)
    k.tune("strings",b,32,.07,.4,.5,0)
    # Gegenlinie tiefer Streicher
    k.tune("low","G2/1.5 D3/.5 G3/1 F3/1|F3/1.5 C3/.5 A2/2|C3/1.5 G3/.5 E3/1 D3/1|G3/1 F3/1 D3/2|Bb2/1.5 F3/.5 D3/2|F3/1 G3/1 C3/2|C3/1 D3/1 E3/1 G3/1|F#3/2 D3/2",0,.12,.1,.3)
    k.tune("low","G2/1.5 D3/.5 G3/1 F3/1|F3/1.5 C3/.5 A2/2|C3/1.5 G3/.5 E3/1 D3/1|G3/1 F3/1 D3/2|Bb2/1.5 F3/.5 D3/2|F3/1 G3/1 C3/2|D3/1 F#3/1 A3/1 F#3/1|G3/1 D3/1 G2/2",64,.12,.1,.3)
    for P,t in((P1,0),(P2,32),(P3,64)):
        arp(k,P,t,"spicc","3013301330133013" if t!=32 else "0213021302130213",.25,.14,floor=43,pan=.45,send=.25)
        bassline(k,P,t,[(0,.45,0),(.5,.45,0),(1,.45,8),(1.5,.45,0),(2,.45,0),(2.5,.45,5),(3,.45,8),(3.5,.45,"n")],.18); pads(k,P,t,"strings",.035)
    k.beat("taiko","x--x--o-x--xo-oo",0,.25,.25,0,.25,24); k.beat("snare","----o--.----o-..",0,.25,.22,.1,.25,8); k.beat("snare","..o...o...o..ooo",32,.25,.2,.1,.25,8); k.beat("snare","----x--.--.-x.oo",64,.25,.24,.1,.25,8)
    k.beat("taikolo","x-------x-------",32,.25,.2,-.2,.3,8); k.beat("shake","-.o.-.o.",0,.5,.7,.4,.2,24)
    for t in(0,32,64): k.beat("crash","x",t,4,.45,.3,.4)
    k.beat("anvil","----x-----x-----",64,.25,.25,-.4,.4,8)
    return dict(mission_a=(calm,-19),mission_a_kampf=(k.done(1.2,.9),-16.5))
def mission_b():
    # 6/8, eine Zaehleinheit = Achtel
    N=240; P=[bars(x) for x in("Em Em D D C D Em B","Em Em D D C D B Em","G D Em Bm C G Am B","C D G Em Am D B B","Em Em D D C D B Em")]
    a14="E5/2 B4/1 E5/1 F#5/1 G5/1|F#5/2 E5/1 B4/3|D5/2 A4/1 D5/1 E5/1 F#5/1|E5/2 D5/1 A4/3|C5/2 G4/1 C5/1 D5/1 E5/1|F#5/2 E5/1 D5/2 F#5/1"
    M=[a14+"|G5/1 F#5/1 E5/1 B4/2 E5/1|D#5/3 F#5/2 -/1",a14+"|D#5/1 E5/1 F#5/1 A5/2 F#5/1|E5/3 E5/2 -/1",
     "G5/3 D5/2 G5/1|A5/3 F#5/2 D5/1|B5/3 G5/2 E5/1|F#5/3 D5/3|E5/2 G5/1 E5/2 C5/1|D5/2 G5/1 D5/2 B4/1|C5/1 D5/1 E5/1 A5/2 E5/1|F#5/3 D#5/3",
     "E5/3 G5/3|F#5/3 A5/3|B5/4 A5/1 G5/1|E5/6|A5/2 G5/1 E5/2 C5/1|F#5/2 E5/1 D5/2 A4/1|B4/2 D#5/1 F#5/2 D#5/1|B5/3 A5/1 G5/1 F#5/1",None]; M[4]=M[1]
    def calmer(t):
        o=[]
        for b in t.split("|"):
            c=0; hit={}
            for tok in b.split():
                n,d=tok.split("/"); 
                if n!="-": hit[c]=n
                c+=float(d)
            ks=sorted(hit); first=hit[ks[0]]; sec=[hit[k] for k in ks if k>=3]
            o.append(f"{first}/3 {sec[0]}/3" if sec and sec[0]!=first else f"{first}/6")
        return "|".join(o)
    s=Song(N,300); k=Song(N,300)
    for i in range(5):
        t=i*48
        s.tune("soft",calmer(M[i]),t,.2,-.1,.5,-12 if i in(0,1,4) else 0,bar=6)
        if i in(1,3,4): s.tune("p12",M[i],t,.07,.35,.6,0,bar=6,leg=.8)
        arp(s,P[i],t,"parp","012321" if i!=2 else "024542",1,.1,bar=6,floor=52,send=.4); bassline(s,P[i],t,[(0,2.7,0),(3,2.6,5)],.17,"ctri",6,40)
        s.beat("nhat","..o..o",t,1,.45,.3,.1,8,6); s.beat("frame","x--o-.",t,1,.2,0,.3,8,6)
        k.tune("p25",M[i],t,.19,-.12,.35,0,bar=6,leg=.88)
        k.tune("p25",M[i],t,.09,.3,.35,-12,bar=6,leg=.88)
        for j,(r,q) in enumerate(P[i]): # laufende Quintbewegung
            for c,h in((0,0),(2,0),(3,2),(5,1)): k.note("p50",low(r,52)+q[h],t+j*6+c,.7,.085,.45,.2)
        arp(k,P[i],t,"parp","031425031425",.5,.085,bar=6,oct=1,floor=52,pan=.6,send=.25)
        bassline(k,P[i],t,[(0,.9,0),(1,.9,0),(2,.9,8),(3,.9,0),(4,.9,5),(5,.9,8)],.15,"ctri",6,40)
        k.beat("nkick","x--x-o",t,1,.32,0,.05,8,6); k.beat("nsnare","---x--" if i!=2 else "--ox-o",t,1,.4,0,.15,7,6); k.beat("nsnare","-.oxxx",t+42,1,.4,0,.15,1,6); k.beat("nhat",".o.o.o.o.o.o",t,.5,.5,.3,.05,8,6)
        k.beat("taiko","x--o--",t,1,.15,0,.2,8,6)
    k.tune("p25","B4/6|A4/6|G4/6|F#4/3 A4/3|G4/3 E4/3|B4/3 G4/3|A4/3 C5/3|D#5/3 B4/3",96,.09,.25,.4,bar=6)
    k.tune("horn","G4/3 E4/3|A4/3 F#4/3|D5/6|B4/3 G4/3|C5/3 E4/3|A4/3 D4/3|D#4/3 F#4/3|B4/6",144,.12,.2,.4,bar=6)
    return dict(mission_b=(s.done(1.1,.7,.4,1.5),-19),mission_b_kampf=(k.done(.8,.5,.25,1.5),-16.5))
def burg():
    A=bars("Cm Ab Eb Bb Fm Cm Ab G"); B=bars("Ab Bb Cm Eb Fm G"); C=bars("Cm Ab Eb Bb G Cm"); L=((A,0),(B,32),(C,56))
    a="C4/1.5 D4/.5 G4/2|F4/1 Eb4/.5 D4/.5 Eb4/2|G4/1.5 F4/.5 Bb4/2|Ab4/.5 G4/.5 F4/1 D4/2|F4/1.5 G4/.5 Ab4/1 C5/1|G4/1.5 F4/.5 Eb4/1 G4/1|Eb4/1 F4/.5 Eb4/.5 C4/1 Eb4/1|D4/3 B3/1"
    b="C5/1.5 Bb4/.5 Ab4/1 Eb4/1|D5/1.5 C5/.5 Bb4/1 F4/1|Eb5/2 D5/1 C5/1|Bb4/2 G4/2|Ab4/1 C5/1 F5/1 Ab4/1|G4/1 B4/1 D5/1 F5/1"
    c="|".join(a.split("|")[:4])+"|G4/1 F4/.5 D4/.5 B3/1 D4/1|C4/3 G3/1"
    s=Song(80,88); s.tune("low",a,0,.2,-.1,.4,-0); s.tune("horn",b,32,.19,-.1,.5,-0); s.tune("low",c,56,.17,-.1,.4); s.tune("horn",c,56,.12,.2,.5)
    s.tune("flute","-/4|C5/2 Ab4/2|-/4|D5/2 F5/2|-/4|Eb5/2 C5/2|-/4|D5/2 B4/2",0,.09,.3,.7)
    for P,t in L:
        arp(s,P,t,"pizz","0-2-1-2-" if t!=32 else "0-213-21",.5,.24,floor=48,send=.35); pads(s,P,t,"strings",.045); bassline(s,P,t,[(0,.9,0),(2,.9,5),(3.5,.4,"n")],.23)
    s.beat("snare","x--.x-..x--.x.o.",0,.25,.075,.2,.5,20); s.beat("frame","x---o---",0,.5,.2,0,.4,20)
    k=Song(80,88); up=12
    k.tune("trumpet",a,0,.19,.1,.4,up,leg=.9); k.tune("horn",a,0,.2,-.25,.4,0,v=1); k.tune("ah",b,32,.14,.1,.6); k.tune("trumpet",b,32,.14,.2,.4); k.tune("horn",b,32,.2,-.25,.4,-12,v=1); k.tune("trumpet",c,56,.2,.1,.4,up,leg=.9); k.tune("horn",c,56,.2,-.25,.4,0,v=1)
    k.tune("strings","G5/4|Ab5/2 Eb5/2|Bb5/4|F5/2 Ab5/2|Ab5/4|G5/2 Eb5/2|C6/2 Ab5/2|G5/2 D5/2",0,.075,.4,.5)
    for P,t in L:
        arp(k,P,t,"spicc","0003000300020003" if t!=32 else "0102031302010203",.25,.19,floor=43,pan=.35,send=.25); pads(k,P,t,"ah",.05,send=.6)
        bassline(k,P,t,[(0,.4,0),(.75,.2,0),(1,.4,0),(2,.4,0),(2.75,.2,0),(3,.4,5),(3.5,.4,"n")],.19)
    k.beat("taiko","x--ox---x--oxoxo",0,.25,.25,0,.25,20); k.beat("taikolo","x---------------",0,.25,.2,0,.3,20); k.beat("snare","x-..x-..x-..xooo",0,.25,.15,.2,.3,20); k.beat("anvil","------o-------x-",32,.25,.2,-.4,.4,12)
    for t in(0,32,56): k.beat("crash","x",t,4,.45,.3,.4)
    return dict(burg=(s.done(1.8,1,.2,.75),-19),burg_kampf=(k.done(1.5,.9),-16.5))
def ends():
    s=Song(16,132); 
    for i,(p,g) in enumerate(((0,.24),(-12,.16),(12,.05))): s.tune(("trumpet","horn","strings")[i],"D5/.66 D5/.34 D5/.5 F#5/.5 A5/1 G5/.5 A5/.5|B5/1 A5/.5 G5/.5 A5/1 C#5/1|D5/3 -/5" if 0 else "D5/.75 D5/.25 D5/.5 F#5/.5 A5/2|B5/1 G5/.5 B5/.5 A5/1 E5/1|F#5/4|-/4",0,g,(.1,-.2,.3)[i],.6,p)
    pads(s,bars("D G D"),0,"ah",.08); s.note("horn",62,8,3.6,.12,-.3,.5); s.note("trumpet",74,8,3.6,.12,.3,.5)
    bassline(s,bars("D G D"),0,[(0,1.9,0),(2,1.9,5)],.22); s.beat("timp","x-ooxx--x---oooox-------",0,.5,.3,0,.4); s.beat("crash","x---x---x---",0,1,.4,.2,.5); arp(s,bars("D"),8,"harp","01234567"[:8].replace("7","6"),.25,.14,send=.6)
    w=s.done(1.8,1)[:,:]
    d=Song(20,80); d.tune("horn","A4/1.5 G4/.5 F4/2|E4/1 F4/.5 E4/.5 C4/1 -/1|D4/4|-/4|-/4",0,.22,-.1,.7,-0); d.tune("low","F3/2 D3/2|Bb2/2 A2/2|D3/4|-/4|-/4",0,.18,.1,.6)
    pads(d,bars("Dm Bb Dm"),0,"oh",.07); d.beat("timp","x---o---x-------",0,.75,.28,0,.6); d.note("bell",50,8,3,.16,.1,.9); d.note("bell",62,0,3,.06,.1,.9)
    return dict(sieg=(fade(w[:,:int(6.4*SR)],0,1.2),-16,False),niederlage=(fade(d.done(2.2,1)[:,:int(9.0*SR)],0,1.6),-18,False))
for f in(titel,karte,mission_a,mission_b,burg,ends):
    if ONLY and f.__name__ not in ONLY: continue
    for n,v in f().items():
        x=lp(hp(v[0],32) if len(v)>2 else np.fft.irfft(np.fft.rfft(v[0])*(np.fft.rfftfreq(v[0].shape[1],1/SR)>30),v[0].shape[1]),12000) if len(v)>2 else np.fft.irfft(np.fft.rfft(v[0])*(np.fft.rfftfreq(v[0].shape[1],1/SR)>30)*(1/(1+(np.fft.rfftfreq(v[0].shape[1],1/SR)/11000)**6)),v[0].shape[1])
        x=level(x,v[1],.78,len(v)==2); np.save(f"{OUT}/{n}.npy",x.astype("f4")); ogg(f"{OUT}/{n}.ogg",x,2.5)
        print(n,round(x.shape[1]/SR,2),"s LUFS",round(lufs(x),1),"Spitze",round(float(np.abs(x).max()),2),os.path.getsize(f"{OUT}/{n}.ogg")//1000,"kB",flush=True)
