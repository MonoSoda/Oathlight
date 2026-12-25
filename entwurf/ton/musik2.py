"""Zweite Runde: bedrohliche Kampfmusik und fuenf Stufen der Feldzugkarte. Laengen genau wie die ruhigen Fassungen."""
import sys
from klang import *
import klang
QUAL.update({"dim":(0,3,6),"5":(0,7,12),"b9":(0,4,13)})
A_=sys.argv; OUT=A_[1]; ONLY=A_[2:]; sys.argv=[A_[0],OUT,"keins"]
from musik import bars,pads,bassline,arp,low
def i_bone(f,on,v):
    """tiefes, angerautes Blech"""
    e=adsr(on,.025,.16,.7,.12); n=len(e); fr=np.full(n,f)*(1-.02*dec(n,.025)); x=(osc("brass_b",fr)+.8*osc("brass_b",fr*1.006,.4))*e
    return np.tanh(2.6*x)*.5
def i_chug(f,on,v):
    e=adsr(min(on,.11),.004,.05,.45,.07); n=len(e); x=osc("low",np.full(n,f))+osc("string",np.full(n,f*1.004),.3)+.7*osc("string",np.full(n,f*.996),.6)
    return np.tanh(1.5*x*e)*.75+nz(n,500,2200)*dec(n,.012)*.06
def i_growl(f,on,v):
    e=adsr(on*.92,.004,.2,.7,.04); n=len(e); t=np.arange(n)/SR; x=osc("pulse25",np.full(n,f))+osc("pulse50",np.full(n,f*1.007),.2); return lp(x,1500)*e*.34*(1+.25*np.sin(2*np.pi*24*t))
INST.update(bone=i_bone,chug=i_chug,growl=i_growl)
def d_war(v=1):
    """grosse Trommel mit Fellknall und Raum, auch auf kleinen Lautsprechern mit Koerper"""
    n=int(1.1*SR); t=np.arange(n)/SR; x=sum(a*np.sin(2*np.pi*np.cumsum(f*(1+1.3*np.exp(-t/.025)))/SR)*dec(n,d) for a,f,d in((1,66,.22),(.7,148,.11),(.5,231,.07),(.3,340,.04)))
    return fade(np.tanh(2.1*(x+nz(n,300,2600)*dec(n,.02)*.5+nz(n,150,700)*dec(n,.09)*.18))*.75,.0008,.15)
def d_clack(v=1): n=int(.16*SR); return fade(nz(n,900,4200)*dec(n,.018)*.35+np.sin(2*np.pi*410*np.arange(n)/SR)*dec(n,.03)*.4,.0006,.02)
def d_braam(v=1):
    n=int(1.9*SR); t=np.arange(n)/SR; x=sum(osc("brass_b",np.full(n,f)*(1-.03*np.exp(-t/.08)),.17*i) for i,f in enumerate((49,49.4,73.4,103.8,98))); return fade(np.tanh(2.2*x*np.clip(t/.05,0,1)*np.exp(-t/.75))*.55,.004,.3)
DRUM.update(war=d_war,clack=d_clack,braam=d_braam)
def ost(s,prog,t,sem,acc,g,inst="chug",step=.25,bar=4,floor=31,pan=0.,send=.15):
    """treibende Figur: Halbtoene ueber dem Grundton, Betonungen als x"""
    for i,(r,q) in enumerate(prog):
        b=low(r,floor)
        for k,x in enumerate(sem):
            if x is None: continue
            if x in(3,4): x=q[1]
            if x in(6,7): x=q[2]
            s.note(inst,b+x,t+i*bar+k*step,step*.9,g*(1.25 if acc[k]=="x" else .72),pan*(1 if k%2 else -1),send)
def stabs(s,prog,t,pat,g,bar=4,floor=43,inst="bone",step=.25):
    for i,(r,q) in enumerate(prog):
        b=low(r,floor)
        for k,c in enumerate(pat):
            if c in "xo": 
                for j,x in enumerate((-12,0,q[2])): s.note(inst,b+x,t+i*bar+k*step,step*(2.4 if c=="x" else 1.6),g*(1 if c=="x" else .6)*(1,.8,.7)[j],(0,-.35,.35)[j],.45)
def kampf_a():
    P1=bars("Gm Gm Ab Ab Gm Eb F#dim D"); P2=bars("Cm Ab F#dim Gm Cm C#dim D Db9".replace("Db9","Db9") if 0 else "Cm Ab F#dim Gm Cm C#dim D D"); P3=bars("Gm Gm Ab Ab Gm Eb D Gm")
    a="G3/1.5 Ab3/.5 G3/2|Bb3/1 Ab3/.5 G3/.5 F#3/2|Ab3/1.5 C4/.5 Eb4/2|Eb4/.5 D4/.5 C4/1 Ab3/2|G3/1.5 Ab3/.5 Bb3/1 D4/1|Eb4/1.5 D4/.5 Bb3/1 G3/1|F#3/1 A3/1 C4/1 Eb4/1|D4/2 Eb4/.5 D4/.5 F#3/1"
    b="Eb4/2 D4/1 C4/1|Ab4/2 G4/1 Eb4/1|F#4/1.5 Eb4/.5 C4/1 A3/1|G4/3 -/1|C4/.5 D4/.5 Eb4/1 G4/1 C5/1|C#5/2 Bb4/1 G4/1|D5/1 C5/.5 Bb4/.5 A4/1 F#4/1|D4/1 Eb4/1 F#4/1 A4/1"
    c="|".join(a.split("|")[:6])+"|F#4/.5 A4/.5 C5/1 A4/.5 F#4/.5 Eb4/1|G4/2 Ab4/.5 G4/.5 D4/1"
    k=Song(96,104); k.tune("bone",a,0,.2,-.15,.4,leg=.93); k.tune("low",a,0,.12,.2,.4); k.tune("bone",b,32,.17,-.2,.45,-12,leg=.95); k.tune("horn",b,32,.2,.15,.5,v=1); k.tune("ah",b,32,.13,.1,.6)
    k.tune("bone",c,64,.19,-.2,.4); k.tune("trumpet",c,64,.17,.2,.45,12,leg=.9); k.tune("ah",c,64,.1,0,.6,12)
    # klagende Halbtoene darueber
    k.tune("strings","G5/4|F#5/2 G5/2|Ab5/4|G5/2 Ab5/2|G5/2 Bb5/2|Bb5/4|C6/2 A5/2|D6/2 C6/2",64,.06,.4,.6); k.tune("strings","-/4|-/4|Ab4/3 G4/1|C5/4|-/4|G4/2 Bb4/2|A4/2 C5/2|C5/2 Eb5/2",0,.09,.35,.6)
    f=[0,0,0,3,0,0,1,0,0,0,0,3,0,0,1,0]; ac="x--x--x-x--x--x-"; g2=[0,0,7,0,0,3,0,0,0,0,7,0,1,0,0,-1]
    for P,t in((P1,0),(P2,32),(P3,64)):
        ost(k,P,t,f if t!=32 else g2,ac,.2); ost(k,P,t,f if t!=32 else g2,ac,.085,"spicc",floor=43,pan=.5); pads(k,P,t,"oh",.055,send=.6)
        bassline(k,P,t,[(i*.5,.42,0) for i in range(8)],.13); stabs(k,P,t,"x-----o-----x---" if t!=32 else "x-----x-----x-o-",.085 if t==0 else .1)
    k.beat("war","x-----x---x-x---",0,.25,.27,0,.35,8); k.beat("war","x---x-----x-x-oo",32,.25,.27,0,.35,8); k.beat("war","x--x--x-x--x--xx",64,.25,.28,0,.35,8)
    k.beat("clack",".-..x-....-.x-..",0,.25,.3,.35,.3,24); k.beat("snare","....o...",32,.5,.0001) ; k.beat("snare","----o-------o-..",0,.25,.2,-.2,.3,16); k.beat("snare","..o...o...o..ooo",64,.25,.2,-.2,.3,8)
    for t in(0,16,32,48,64,80): k.beat("braam","x",t,4,.2 if t%32==0 else .13,0,.4)
    for t in(28,60,92): k.beat("war","....ooooxxxxxxxx",t,.25,.15,.2,.3); k.beat("swell","x",t+.4,4,.55,.2,.4)
    for t in(0,32,64): k.beat("crash","x",t,4,.5,.3,.4)
    k.beat("anvil","--------x-------",64,.25,.2,-.4,.5,8)
    return dict(mission_a_kampf=(k.done(1.5,1),-15.8,.80))
def kampf_b():
    P=[bars(x) for x in("Em Em F Em C F D#dim B","Em Em F Em C F B Em","Am Em F D#dim C Bb B B","Em Gm Em Gm C C#dim B B","Em Em F Em C F B Em")]
    s="E4/3 F4/1 E4/2|B4/3 Bb4/3|A4/2 C5/1 F4/3|E4/3 B3/3|C5/2 B4/1 G4/2 E4/1|A4/2 C5/1 F5/3"
    M=[s+"|D#5/2 C5/1 A4/2 F#4/1|B4/3 F#4/2 -/1",s+"|D#5/1 E5/1 F#5/1 D#5/2 B4/1|E5/3 E4/2 -/1",
     "C5/3 E5/3|B4/3 G4/3|A4/1 C5/1 F5/1 E5/2 C5/1|D#5/3 A4/3|G4/2 C5/1 E5/3|D5/2 F5/1 Bb5/3|B4/1 C5/1 B4/1 D#5/2 B4/1|F#5/3 D#5/3",
     "E5/4 D#5/1 E5/1|D5/4 Bb4/2|E5/3 G5/3|Bb5/3 G5/3|G5/2 E5/1 C5/3|G5/2 E5/1 C#5/3|B4/1 D#5/1 F#5/1 B5/3|A5/3 F#5/3",None]; M[4]=M[1]
    k=Song(240,300)
    for i in range(5):
        t=i*48; k.tune("p25",M[i],t,.17,-.12,.35,bar=6,leg=.88); k.tune("growl",M[i],t,.2,.15,.3,-12,bar=6,leg=.9)
        ost(k,P[i],t,[0,0,12,0,1,0] if i!=3 else [0,12,0,0,12,1],"x--x--",.24,"growl",1,6,40,send=.05); bassline(k,P[i],t,[(j,.85,0) for j in range(6)],.12,"ctri",6,28)
        # kreisende Sechzehntel, tief und eng statt froehlich hoch
        arp(k,P[i],t,"parp","012102012102",.5,.06,bar=6,oct=0,floor=52,pan=.6,send=.25)
        # Beat der ersten Fassung, darunter die grosse Trommel
        k.beat("nkick","x--x-o",t,1,.36,0,.05,8,6); k.beat("nsnare","---x--" if i!=2 else "--ox-o",t,1,.42,0,.18,7,6); k.beat("nsnare","-.oxxx",t+42,1,.42,0,.18,1,6); k.beat("nhat",".o.o.o.o.o.o",t,.5,.5,.3,.05,8,6)
        k.beat("war","x--o--" if i<2 else "x--x-o",t,1,.2,0,.3,8,6); k.beat("war","xx",t+42+4,1,.2,0,.3,1,6)
        if i in(0,2,3): k.beat("braam","x",t,6,.17,0,.35); k.beat("braam","x",t+24,6,.12,0,.35)
    k.tune("p50","E5/6|D#5/6|D5/6|C#5/6|C5/6|A#4/6|B4/6|A4/6",96,.055,.35,.5,bar=6); k.tune("bone","E3/3 E3/2 F3/1|G3/3 D3/3|E3/3 E3/2 F3/1|G3/3 Bb3/3|C4/3 G3/3|C#4/3 G3/3|B3/6|B3/3 D#4/3",144,.13,.1,.4,bar=6)
    k.tune("p50","B4/6|Bb4/6|A4/6|G4/6|G4/6|F4/6|F#4/6|E4/6",192,.05,.35,.5,bar=6)
    return dict(mission_b_kampf=(k.done(.9,.55,.2,1.5),-15.8,.80))
def kampf_burg():
    A=bars("Cm Cm Db Cm Fm Cm Ab G"); B=bars("Ab F#dim Cm Eb Fm G"); C=bars("Cm Cm Db Cm G Cm")
    a="C4/1.5 D4/.5 G4/2|F4/1 Eb4/.5 D4/.5 Eb4/2|Ab4/1.5 F4/.5 Db4/2|G4/.5 F4/.5 Eb4/1 C4/2|F4/1.5 G4/.5 Ab4/1 C5/1|G4/1.5 F#4/.5 G4/1 Eb4/1|Eb4/1 F4/.5 Eb4/.5 C4/1 Ab3/1|D4/3 B3/1"
    b="C5/1.5 Bb4/.5 Ab4/1 Eb4/1|C5/1.5 A4/.5 F#4/1 Eb4/1|Eb5/2 D5/1 C5/1|Bb4/2 G4/2|Ab4/1 C5/1 F5/1 Ab4/1|G4/1 B4/1 D5/1 F5/1"; c="|".join(a.split("|")[:4])+"|G4/1 F4/.5 D4/.5 B3/1 Ab4/1|G4/3 C4/1"
    k=Song(80,88)
    k.tune("bone",a,0,.19,-.15,.4,-12); k.tune("horn",a,0,.2,.15,.45,v=1); k.tune("ah",b,32,.13,0,.6); k.tune("bone",b,32,.17,-.2,.4,-12); k.tune("trumpet",b,32,.13,.2,.45); k.tune("bone",c,56,.18,-.2,.4,-12); k.tune("trumpet",c,56,.17,.2,.45,12,leg=.92); k.tune("ah",c,56,.1,0,.6)
    for P,t in((A,0),(B,32),(C,56)):
        ost(k,P,t,[0,None,0,0,0,None,0,1,0,None,0,0,3,None,1,0],"x-xxx-xxx-xxx-xx",.21,floor=36); ost(k,P,t,[0,None,0,0,0,None,0,1,0,None,0,0,3,None,1,0],"x-xxx-xxx-xxx-xx",.08,"spicc",floor=48,pan=.45); pads(k,P,t,"oh",.055,send=.6); bassline(k,P,t,[(i*.5,.42,0) for i in range(8)],.12); stabs(k,P,t,"x-----x---------",.085,floor=41)
    k.beat("war","x--xx---x--xx-xx",0,.25,.27,0,.35,20); k.beat("snare","x-..x-..x-..xooo",0,.25,.16,.2,.3,20); k.beat("anvil","------o-------x-",32,.25,.18,-.4,.4,6); k.beat("clack","----x-------x---",0,.25,.28,.3,.3,20)
    for t in(0,32,56): k.beat("crash","x",t,4,.5,.3,.4); k.beat("braam","x",t,4,.19,0,.4)
    for t in(28,52,76): k.beat("war","....ooooxxxxxxxx",t,.25,.14,.2,.3)
    return dict(burg_kampf=(k.done(1.7,1),-15.8,.80))
def karte():
    A=bars("Em A Em C G D Am Bsus"); B=bars("C D Em Em C D G B Am Em F B"); C=bars("Em A Em C Am D F Em9"); L=((A,0),(B,24),(C,60))
    a="B4/2 E5/1|C#5/2 A4/1|B4/1 G4/1 F#4/1|G4/3|B4/2 D5/1|A4/2 F#4/1|E4/1 A4/1 C5/1|B4/3"
    b="E5/1.5 D5/.5 C5/1|D5/1 F#5/1 A5/1|G5/2 F#5/1|E5/3|E5/1.5 G5/.5 E5/1|F#5/1 E5/1 D5/1|B4/2 D5/1|D#5/2 F#5/1|E5/1 C5/1 A4/1|B4/2 G4/1|A4/1 C5/1 F5/1|D#5/2 B4/1"
    c="|".join(a.split("|")[:4])+"|C5/1 B4/1 A4/1|F#4/1 A4/1 D5/1|C5/2 A4/1|B4/3"
    d="-/3|-/3|B5/1 A5/1 F#5/1|G5/3|-/3|-/3|D5/1 E5/1 G5/1|F#5/3|C6/1 B5/1 A5/1|G5/3|-/3|F#5/3"
    # Gegenstimme der Hoerner fuer die ganze Form
    h="G3/3|A3/3|G3/1 B3/2|E4/2 D4/1|D4/3|D4/2 A3/1|C4/3|F#4/2 E4/1|E4/3|F#4/3|E4/2 G4/1|G4/3|C4/2 E4/1|D4/2 F#4/1|G4/3|F#4/3|E4/3|E4/2 D4/1|F4/3|D#4/2 F#4/1|G4/3|E4/2 C#4/1|E4/1 G4/1 B4/1|G4/3|E4/2 C4/1|D4/3|F4/2 C4/1|B3/3"
    out={}
    for g in range(5):
        s=Song(84,84)
        for P,t in L if g<2 else ((A,0),(B,24),(C[:-1]+bars('Em'),60)):
            if g==0: arp(s,P,t,"harp","0-2-4-",.5,.13,bar=3,floor=45,send=.7)
            else: arp(s,P,t,"harp","024542",.5,.13 if g<4 else .09,bar=3,floor=45,send=.6)
            bassline(s,P,t,[(0,2.9,0)] if g<3 else [(0,1.4,0),(1.5,.4,0),(2,.9,5)],(.10,.17,.18,.2,.21)[g],bar=3)
            if g>=1: pads(s,P,t,"oh",.035 if g<4 else .03,bar=3)
            if g>=2: pads(s,P,t,"strings",(0,0,.05,.055,.06)[g],bar=3)
            if g>=3: pads(s,P,t,"ah",(0,0,0,.06,.095)[g],bar=3,oct=0)
            if g>=3: arp(s,P,t,"spicc","001020" if g==3 else "000102000102",.5 if g==3 else .25,.13 if g==3 else .15,bar=3,floor=40,pan=.4,send=.25)
        if g==0: s.tune("bell",a,0,.11,0,.9,bar=3); s.tune("flute",b,24,.15,-.1,.8,bar=3); s.tune("bell",c,60,.11,0,.9,bar=3)
        else:
            s.tune("flute",a,0,.2 if g<3 else .12,-.1,.7,12 if g>2 else 0,bar=3); s.tune("low",b,24,.17,.15,.5,-12,bar=3); s.tune("flute",d,24,.12,-.3,.8,bar=3); s.tune("flute",c,60,.18 if g<3 else .1,-.1,.7,12 if g>2 else 0,bar=3); s.tune("bell",c,60,.08,.3,.8,12,bar=3)
        if g>=2: s.tune("horn",h,0,(0,0,.13,.14,.17)[g],-.25,.6,bar=3,v=.6+.1*g)
        if g==2: s.tune("strings",b,24,.1,.2,.6,bar=3)
        if g>=3: # Thema im Blech
            for tx,t in((a,0),(b,24),(c,60)): s.tune("horn",tx,t,.2,.15,.5,-12 if t!=24 else -12,bar=3,v=1); s.tune("strings",tx,t,.1 if g==3 else .12,.3,.6,bar=3)
        if g==4:
            s.tune("trumpet",b,24,.17,.1,.5,bar=3); s.tune("trumpet",c,60,.17,.1,.5,bar=3); s.tune("bone",a,0,.1,-.2,.45,-24,bar=3); s.tune("ah",c,60,.13,0,.7,bar=3); s.tune("ah",b,24,.09,0,.7,bar=3)
        # Schlagwerk waechst mit
        if g==1:
            s.beat("frame","o--.--",0,.5,.16,0,.5,28,3)
        if g==2: s.beat("frame","x-.o-.",0,.5,.22,0,.4,28,3); s.beat("timp","x-----|".replace("|",""),0,.5,.2,0,.4,28,3)
        if g==3:
            s.beat("taiko","x--o-o",0,.5,.24,0,.4,28,3); s.beat("snare","..o...o...oo",0,.25,.1,.2,.5,28,3); s.beat("timp","x---o-",0,.5,.17,0,.4,28,3)
        if g==4:
            s.beat("war","x--x-ox-----",0,.25,.22,0,.4,28,3); s.beat("snare","x-ooo-ooo-oo",0,.25,.13,.2,.45,28,3); s.beat("timp","x---o-",0,.5,.2,0,.4,28,3); s.beat("shake","-o-o-o",0,.5,.5,.4,.2,28,3)
        if g>=2:
            for t in(24,60,0) if g>2 else(24,): s.beat("crash","x",t,3,(0,0,.2,.35,.5)[g],.3,.5); s.beat("swell","x",(t-1.9)%84,3,(0,0,.3,.45,.6)[g],.2,.5)
            for t in(21,57,81): s.beat("timpa" if g<4 else "war","....ooooxxxx",t,.25,.12,.1,.4,1,3)
        out[f"karte_{g}"]=(s.done(2.4 if g<3 else 2.,1,.35 if g<2 else 0,.75),(-20,-19,-18,-17,-16)[g],.80)
    return out
if __name__=="__main__":
    for f in(kampf_a,kampf_b,kampf_burg,karte):
        if ONLY and f.__name__ not in ONLY: continue
        for n,(x,goal,ceil) in f().items():
            fr=np.fft.rfftfreq(x.shape[1],1/SR); X=np.fft.rfft(x)*(1/(1+(38/np.maximum(fr,1))**6))/(1+(fr/11000)**6); x=np.fft.irfft(X,x.shape[1])
            x=level(x,goal,ceil); np.save(f"{OUT}/{n}.npy",x.astype("f4")); ogg(f"{OUT}/{n}.ogg",x,2)
            print(n,x.shape[1],round(x.shape[1]/SR,2),"s LUFS",round(lufs(x),1),"Spitze",round(float(np.abs(x).max()),2),os.path.getsize(f"{OUT}/{n}.ogg")//1000,"kB",flush=True)
