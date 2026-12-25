"""Ruhige Missionsmusik, fuenf Entwuerfe, je Orchester (a) und Chip (b). Frei erfunden, alle in g-Moll und
doppelt so lang wie mission_a_kampf (110,77 s), damit der Kampf darueberblenden kann.
Aufruf: welt8.py <Ausgabe> [Nummern]"""
import sys
from klang import *
OUT=sys.argv[1]; ONLY=sys.argv[2:]; sys.argv=["x",OUT,"keins"]
import musik2,titel5
from musik import bars,low
CH=dict(harp=("parp",.75),bell=("p12",.5),flute=("soft",.95),horn=("p50",.7),strings=("p25",.45),low=("soft",.75),ah=("p25",.4),oh=("soft",.45),bass=("ctri",.85),pizz=("parp",.8),lute=("parp",.8),reed=("p25",.7),growl=("p12",.5))
DR=dict(dumpf=("chipd",1.1),dumpft=("chipd",.6),frame=("nkick",.6),shake=("nhat",.7),tick=("nhat",.9))
def make(nr,v):
    chip=v=="b"; bar=3 if nr==3 else 4; bpm=52 if nr in(1,4) else 78; beats=96 if bpm==52 else 144; k=Song(beats,bpm)
    def I(n): return CH[n] if chip else (n,1.)
    def tune(inst,text,b0,g,pan=0,send=.6,sh=0,leg=.98):
        i,q=I(inst); k.tune(i,text,b0*bar,g*q,pan,send*(.6 if chip else 1),sh,bar,leg)
    def N(inst,m,b,d,g,pan=0,send=.6):
        i,q=I(inst); k.note(i,midi(m) if isinstance(m,str) else m,b,d,g*q,pan,send*(.6 if chip else 1))
    def D(n,pat,b0,n_,step,g,pan=0,send=.6):
        q=1.
        if chip: n,q=DR[n]
        k.beat(n,pat,b0*bar,step,g*q,pan,send*(.5 if chip else 1),n_,bar)
    def pads(inst,pr,b0,g,oc=0):
        last=None
        for i,(r,q) in enumerate(bars(pr)):
            best=min((sorted(r+x+12*((inv+j)//3) + o for j,x in enumerate(q)) for inv in range(-2,3) for o in(-12,0,12)),key=lambda w:abs(np.mean(w)-57)*.6+(sum(abs(a-b) for a,b in zip(w,last)) if last else 0)); last=best
            for j,n in enumerate(best): N(inst,n+oc,(b0+i)*bar,bar*1.04,g,(-.5,0,.5)[j],.8)
    def arp(inst,pr,b0,pat,step,g,floor=43,send=.5):
        for i,(r,q) in enumerate(bars(pr)):
            b=low(r,floor); t=[b+x for x in q]; t+= [x+12 for x in t]+[b+24]
            for j,c in enumerate(pat):
                if c!="-": N(inst,t[int(c)],(b0+i)*bar+j*step,step*2.2,g*(1.12 if j==0 else .88),.35*(-1)**j,send)
    def bass(pr,b0,pat,g):
        for i,(r,q) in enumerate(bars(pr)):
            for b,d,s in pat: N("bass",low(r,36)+s,(b0+i)*bar+b,d,g,0,.2)
    if nr==1: # Fremdes Land: einsame Floete ueber weitem, leerem Land
        A="Gm Gm Eb Bb Cm Gm D D"; B="Eb F Gm Gm Cm Eb Am7 D"; C="Gm Eb Cm D Gm Eb Gm Gm"
        a="-/2 G4/1 Bb4/1|D5/2.5 C5/.5 Bb4/1|G4/3 F4/1|D4/3 -/1|Eb4/1 G4/1 C5/2|Bb4/1.5 A4/.5 G4/2|F#4/2 A4/2|D4/3 -/1"
        b="Bb4/2 Eb5/2|D5/1.5 C5/.5 A4/2|Bb4/1 D5/1 G5/2|F5/1 D5/3|Eb5/1.5 D5/.5 C5/2|Bb4/1 G4/3|A4/1 C5/1 G4/2|F#4/3 -/1"
        c="G4/1 Bb4/1 D5/2|C5/1 Bb4/1 G4/2|Eb4/1 G4/1 F4/1 Eb4/1|D4/4|-/4|G4/2 Bb4/2|D4/4|-/4"
        tune("flute",a,0,.21,-.1,.9); tune("strings",b,8,.13,-.25,.8); tune("flute",b,8,.11,.2,.9); tune("low",b,8,.1,.3,.6,-12); tune("flute",c,16,.19,-.1,.9)
        tune("horn","-/4|-/4|-/4|-/2 F3/1 Bb3/1|-/4|-/4|-/4|-/2 A3/1 D4/1",0,.1,.5,1.); tune("horn","-/4|-/4|-/4|-/4|Bb3/2 G3/2|Eb3/4|D3/2 G3/2|G3/4",16,.12,.4,1.)
        for p,s in((A,0),(B,8),(C,16)): pads("strings",p,s,.03 if s!=8 else .04); arp("harp",p,s,"0-2-3-1-" if s!=8 else "02132432",.5,.1); bass(p,s,[(0,3.8,0)],.16)
        pads("oh",B,8,.035); D("dumpf","o-------",0,24,.5,.2,0,.8); D("dumpft","-----.--",8,8,.5,.16,.4,.8)
        for i,n in enumerate(("D6","Bb5","G5","A5","D6","F6")): N("bell",n,i*16+14.5,2,.03,(-.6,.6)[i%2],1.1)
    if nr==2: # Ruhe vor dem Sturm: leiser Herzschlag, tiefe Streicher, fernes Horn
        A="Gm Gm Gm Gm Eb Eb D D"; B="Gm Bb F Cm Eb Gm D D"; C="Cm Gm Ab Eb Cm Gm D D"; E="Gm Gm Eb Cm Gm Eb D Gm Gm Gm Gm Gm"
        o="G3/1 D3/1 G3/1 A3/1|Bb3/2 A3/1 G3/1|G3/1 D3/1 G3/1 A3/1|Bb3/1 C4/1 A3/2|Eb3/1 G3/1 Bb3/1 G3/1|Eb3/2 G3/2|D3/1 F#3/1 A3/1 F#3/1|D3/4"
        h="-/4|D4/3 C4/1|Bb3/4|-/2 G3/1 Bb3/1|C4/2 Bb3/2|G3/4|A3/2 F#3/2|D3/4"
        b="G4/3 A4/1|Bb4/2 D5/2|C5/3 A4/1|G4/4|Eb4/2 G4/2|Bb4/2 A4/1 G4/1|F#4/3 G4/1|A4/4"
        c="Eb5/2 D5/1 C5/1|D5/2 Bb4/2|C5/2 Ab4/2|G4/4|Eb5/2 D5/1 C5/1|Bb4/2 G4/2|A4/2 Bb4/1 A4/1|F#4/4"
        e="G4/3 A4/1|Bb4/4|G4/3 F4/1|Eb4/4|D4/2 G4/2|Bb4/2 G4/2|A4/2 F#4/2|G4/4|-/4|-/4|-/4|-/4"
        tune("low",o,0,.16,-.1,.4); tune("horn",h,0,.17,.35,1.); tune("strings",b,8,.13,-.25,.7); tune("low",o,8,.0001); tune("low",b,8,.11,.2,.5,-12)
        tune("strings",c,16,.15,-.25,.7); tune("oh",c,16,.1,.2,.9); tune("horn",c,16,.09,.4,.8,-12); tune("flute",e,24,.16,-.1,.9); tune("low",o.split("|")[0]+"|"+"|".join(o.split("|")[1:4]),32,.13,-.1,.4)
        for p,s in((A,0),(B,8),(C,16),(E,24)): pads("strings",p,s,.026 if s!=16 else .04); bass(p,s,[(0,1.7,0),(2,1.7,0)] if s in(8,16) else [(0,3.6,0)],.17)
        arp("harp",B,8,"0-1-2-1-",.5,.085); arp("harp",C,16,"01232123",.5,.085); arp("harp",E,24,"0---2---",.5,.08)
        D("dumpf","x.------",0,36,.5,.26,0,.6); D("dumpft","------..",16,8,.5,.2,.4,.6)
    if nr==3: # Kaltes Lagerfeuer: Laute und Cello im Dreiertakt
        A="Gm Gm Cm Gm Eb Bb D D"; B="Bb F Gm Dm Eb Bb Cm D"; prog=A+" "+A+" "+B+" "+A+" "+B+" "+"Gm Gm Cm Gm Eb D Gm Gm"
        a="G3/2 Bb3/1|D4/3|Eb4/1 D4/1 C4/1|Bb3/3|G3/1 Bb3/1 Eb4/1|D4/2 C4/1|A3/2 Bb3/1|A3/3"
        a2="D4/2 G4/1|F4/1 D4/2|Eb4/1.5 D4/.5 C4/1|D4/3|Bb3/1 Eb4/1 G4/1|F4/2 D4/1|F#4/2 G4/1|A4/3"
        b="D5/2 Bb4/1|C5/1.5 Bb4/.5 A4/1|Bb4/2 G4/1|A4/3|G4/1 Bb4/1 Eb5/1|D5/2 Bb4/1|C5/1 Bb4/1 G4/1|A4/3"
        z="G4/2 D4/1|Bb3/3|Eb4/1 D4/1 C4/1|Bb3/3|G3/2 Bb3/1|A3/2 F#3/1|G3/3|-/3"
        tune("low",a,0,.2,-.1,.5); tune("low",a2,8,.2,-.1,.5); tune("reed" if chip else "flute",b,16,.15,.15,.8); tune("low",a,24,.18,-.1,.5); tune("flute",a2,24,.09,.3,.9); tune("strings",b,32,.13,-.3,.7); tune("low",b,32,.13,.2,.5,-12); tune("low",z,40,.19,-.1,.5)
        for i in range(0,48,8):
            p=" ".join(prog.split()[i:i+8]); arp("lute",p,i,"013231" if i%16==0 else "021312",.5,.17,43,.35); bass(p,i,[(0,2.6,0)],.14)
            if i>=16: pads("strings",p,i,.026)
        pads("oh"," ".join(prog.split()[32:40]),32,.035); D("frame","o---.-",16,24,.5,.14,0,.6); D("dumpf","o-----",32,8,.5,.17,0,.7)
    if nr==4: # Nebel ueber dem Tal: fast stehende Klaenge, Glocken, ein falscher Ton
        A="Gm Gm Ab Gm Gm Eb Ab D"; B="Cm Gm Ab Eb Cm Gm Ab D"; C="Gm Ab Gm Cm Eb Ab Gm Gm"
        a="-/4|D5/3 Eb5/1|C5/4|-/2 Bb4/2|D5/3 G4/1|Bb4/4|Ab4/2 C5/2|A4/4"
        b="Eb4/2 G4/2|D4/4|C4/2 Eb4/2|Bb3/4|Eb4/2 G4/2|Bb4/2 A4/2|Ab4/2 G4/2|F#4/4"
        c="-/4|C5/2 Ab4/2|G4/4|Eb4/2 D4/2|G4/4|Ab4/2 F4/2|D4/4|-/4"
        tune("bell",a,0,.13,.2,1.2); tune("oh",a,0,.07,-.2,1.,-12); tune("horn",b,8,.15,-.2,1.); tune("ah",b,8,.08,.25,1.); tune("bell",c,16,.13,.2,1.2); tune("low",c,16,.11,-.2,.8,-12)
        for p,s in((A,0),(B,8),(C,16)): pads("strings",p,s,.036); pads("oh",p,s,.032); 
        for i in range(24): N("bass","G1" if i%8!=7 else "D2",i*4,4,.15,0,.3)
        arp("harp",B,8,"0---1-2-",.5,.09,43,.9); D("dumpf","o-----.-",0,24,.5,.19,0,.9)
        for i,n in enumerate(("Ab5","G5","Ab5","D6","Eb6","D6","Ab5","G5")): N("bell",n,i*12+6.5,2,.028,(-.7,.7)[i%2],1.3)
    if nr==5: # Auf leisen Sohlen: Vorruecken durch Feindesland
        A="Gm Gm Ab Gm Gm Eb Cm D"; B="Cm Cm Gm Gm Eb Ab D D"; prog=A+" "+B+" "+A+" "+"Gm Eb Cm D Gm Ab Gm Gm Gm Gm D Gm"
        a="G4/1.5 A4/.5 Bb4/1 A4/1|G4/3 -/1|Ab4/1.5 G4/.5 F4/1 Eb4/1|D4/3 -/1|G4/1.5 A4/.5 Bb4/1 D5/1|C5/1 Bb4/1 G4/2|Eb4/1 F4/1 G4/1 C5/1|A4/3 -/1"
        b="C5/2 Eb5/1 D5/1|C5/3 G4/1|Bb4/2 D5/1 C5/1|Bb4/3 -/1|G4/1 Bb4/1 Eb5/2|C5/1 Bb4/1 Ab4/2|A4/2 C5/1 Bb4/1|A4/4"
        z="G4/1.5 A4/.5 Bb4/1 D5/1|G4/4|C5/1.5 Bb4/.5 G4/2|A4/2 F#4/2|Bb4/2 G4/2|Ab4/2 F4/2|G4/4|-/4|-/4|-/4|F#4/2 A4/2|G4/4"
        tune("reed",a,0,.12,-.15,.7); tune("strings",b,8,.13,-.25,.6); tune("horn",b,8,.09,.3,.7,-12); tune("reed",a,16,.11,-.15,.7); tune("low",a,16,.12,.25,.5,-12); tune("flute",z,24,.17,-.1,.9)
        for i,n in((0,8),(8,8),(16,8),(24,12)):
            p=" ".join(prog.split()[i:i+n]); arp("pizz",p,i,"0-2-1-2-" if i!=8 else "0-132-31",.5,.17,43,.45); pads("strings",p,i,.024); bass(p,i,[(0,.8,0),(2,.8,7)],.19)
        D("frame","o--.o---",0,34,.5,.15,0,.5); D("shake","--.---.-",8,24,.5,.35,.4,.4); D("dumpf","o-------",16,16,.5,.17,0,.7)
    x=k.done(3.0,1.1) if not chip else k.done(1.8,.6,.12,1.5)
    fr=np.fft.rfftfreq(x.shape[1],1/SR); x=np.fft.irfft(np.fft.rfft(x)/(1+(32/np.maximum(fr,1))**6)/(1+(fr/10000)**6),x.shape[1])
    return level(x,-20,.8)
if __name__=="__main__":
    for nr in ONLY or "12345":
        for v in "ab":
            x=make(int(nr),v); np.save(f"{OUT}/welt_{nr}{v}.npy",x.astype("f4")); L=[round(float(lufs(x[:,i*10*SR:(i+1)*10*SR])),1) for i in range(11)]
            print(nr,v,round(x.shape[1]/SR,2),"LUFS",round(float(lufs(x)),1),"Spitze",round(float(np.abs(x).max()),2),L,flush=True)
