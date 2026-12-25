"""Kampfmusik zu "Glut": dasselbe Zupfmotiv im doppelten Tempo (104), dazu Trommeln, tiefe Streicher, Hoerner. Frei erfunden.
24 Takte = 55,385 s, genau die Haelfte der ruhigen Fassung. Aufruf: glut_kampf.py <Ausgabe>   Staerke 1 dunkel, 2 wuchtig"""
import sys
import klang, still9
from klang import *
OUT=sys.argv[1]
klang.INST.update(tief=lambda f,on,v:i_strings(f,on,v))
#        Takte 1-8 anschleichen, 9-12 Melodie, 13-16 Luft holen, 17-24 Hoehepunkt
BASS="G G Eb Eb G G Ab D  C C Eb D  G G Ab Ab  G Eb C D  G Eb Ab D".split()
CH={"G":"G2 G3 D4 Bb4 D5","Eb":"Eb2 G3 Eb4 Bb4 D5","Ab":"Ab2 Ab3 Eb4 C5 D5","D":"D2 A3 D4 C5 F#5","C":"C2 G3 Eb4 C5 D5"}
MOT=(0,2,3,1,4,2,3,1)
def wucht(f,on,v):
    """Tiefer Bass: Grundton fuer Kopfhoerer, Obertoene bei 100 bis 300 Hz fuer den Handylautsprecher"""
    e=adsr(on,.012,.5,.6,.16); n=len(e); t=np.arange(n)/SR; x=np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)
    return (.6*x+.55*lp(np.tanh(3.2*x*e),420))*e*.7
def d_gross(v=1):
    """grosse Trommel mit langem, tiefem Nachklang"""
    n=int(1.2*SR); t=np.arange(n)/SR; fr=49*(1+1.4*np.exp(-t/.028)); p=2*np.pi*np.cumsum(fr)/SR
    return fade(np.tanh(2*(np.sin(p)*dec(n,.3)+.5*np.sin(2*p)*dec(n,.14))+nz(n,150,900)*dec(n,.02)*.3),.001,.15)*.8
klang.INST["wucht"]=wucht; klang.DRUM["gross"]=d_gross
def make(st,chip):
    klang.RNG=np.random.default_rng(11); k=Song(96,104); heavy=st==2
    for t in range(24):
        b=t*4; c=[midi(x) for x in CH[BASS[t]].split()]; part=0 if t<4 else 1 if t<8 else 2 if t<12 else 3 if t<16 else 4
        soft=part==3; last=t in(7,15,23)
        # Zupfmotiv aus Glut, eine Oktave tiefer und kurz
        for i in range(8):
            if last and i>5: break
            m=c[MOT[i]]-(12 if i in(0,) and c[0]>40 else 0)
            k.note("parp" if chip else "zupf",m,b+i*.5,.4,((.24 if heavy else .15) if chip else .21)*(1.2 if i in(0,3,6) else .85)*(.8 if part in(2,4) else 1),(-.4,.4,-.2,.2)[i%4],.3)
        # tiefe Streicher: kurze Stoesse 3+3+2, dazwischen Luft
        if part in(1,2,4) or (heavy and part==0):
            for q in((0,.75,1.5,2,2.75,3.5) if heavy and part in(2,4) else (0,1.5,3)):
                if last and q>2.5: continue
                k.note("ctri" if chip else "spicc",c[0]+(0 if chip else 12),b+q,.4,(.26 if chip else .3)*(1.15 if q==0 else .85),0,.18)
                if heavy and not chip: k.note("spicc",c[0],b+q,.4,.24,0,.1)
        k.note("ctri" if chip else "bass",c[0],b,1.2 if soft else .9,.26,0,.1)
        # Mehr Tiefe in der wuchtigen Fassung
        if heavy:
            for q,l in(((0,1.3),(1.5,.45),(2,.7),(3,.8)) if part in(1,2,4) else ((0,2.4),)):
                if last and q>2.5: continue
                k.note("wucht",c[0],b+q,l,(.3 if part in(2,4) else .24)*(.45 if chip else 1),0,.03)
            if part in(2,4): k.beat("gross","x---o---" if not last else "x---x-x-",b,.5,.18 if chip else .5,0,.1)
            elif part==1: k.beat("gross","x-------",b,.5,.15 if chip else .4,0,.1)
        # Trommeln
        g=(.34 if heavy else .27)*(.6 if part==0 else .5 if soft else 1)
        lo,mi=("nkick","nsnare") if chip else ("taikolo","taiko")
        pat="x--o--o-" if not last else "x--x--xx"
        if soft: pat="x-----o-"
        k.beat(lo,pat,b,.5,g*((1. if heavy else 1.7) if chip else 1.25),0,.15)
        if part in(1,2,4): k.beat(mi,"----x---" if not heavy else "--.-x-.o",b,.5,g*(.85 if chip else .8),.2,.25)
        if part in(2,4): k.beat("nhat" if chip else "frame",".-o-.-o-.-o-.-oo" if heavy else "--.---.---.---.-",b,.25,.16,-.3,.2)
        if last and heavy: k.beat(mi,"-.oxxx",b+2.5,.25,g*.9,-.1,.25)
    # Hoerner: die Melodie aus Glut, tief und gedehnt
    ho=("p25","p12") if chip else ("horn","trumpet"); gh=(.24 if heavy else .13) if chip else .2
    k.tune(ho[0],"Bb3/1.5 G3/1.5 D4/1 | D4/3 -/1 | Bb3/1.5 C4/1.5 D4/1 | C4/2 A3/1 -/1",32,gh)
    k.tune(ho[0],"D4/2 F4/1 G4/1 | G4/1.5 Bb4/1.5 -/1 | Eb4/1.5 D4/1.5 C4/1 | D4/2 F#4/1 -/1 | G4/1.5 F4/.5 D4/2 | Bb4/1.5 G4/1.5 -/1 | Ab4/2 G4/1 Eb4/1 | D4/2 -/2",64,gh*1.1)
    if heavy: k.tune(ho[0] if chip else "low","G3/2 Bb3/1 D4/1 | Eb4/3 -/1 | C4/3 G3/1 | A3/2 C4/1 -/1 | G3/3 Bb3/1 | Eb4/3 -/1 | C4/3 Ab3/1 | A3/2 -/2",64,.17 if chip else .17,-.35)
    # Unruhe: halber Ton ueber dem Grundton, nur kurz angetippt
    for b in(14,30,54,62): k.note("p12" if chip else "pizz",midi("Ab4"),b,.5,.1,.5,.7); k.note("p12" if chip else "pizz",midi("G4"),b+.75,.5,.1,.5,.7)
    if heavy and not chip:
        k.beat("swell","x",61.2,1,.4); [k.beat("crash","x",b,1,.35) for b in(32,64,80)]
    x=k.done(1.5,.8,.12,.75); x=x*10**((-18-lufs(x))/20); return limit(x,.8)
for st in(2,):
    for v in"ab":
        x=make(st,v=="b"); np.save(f"{OUT}/kampf_{st}{v}.npy",x.astype("f4"))
        L=[int(lufs(x[:,int(i*4*2.3077*SR):int((i+1)*4*2.3077*SR)])) for i in range(6)]
        print(st,v,x.shape[1]/SR,"LUFS",round(float(lufs(x)),1),"Spitze",round(float(np.abs(x).max()),2),"je 4 Takte",L,"Naht",float(np.abs(x[:,0]-x[:,-1]).max()).__round__(3))
