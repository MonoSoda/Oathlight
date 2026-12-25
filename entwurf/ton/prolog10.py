"""Prologmusik in einem Bogen, 68 s, drei Fassungen, je Orchester (a) und Chip (b). Frei erfunden.
Ein Takt = 3,625 s, zwei Takte je Szene: Die Bildwechsel (9,5 17 24 31 38,5 46 53 s) fallen fast genau auf Taktanfaenge.
Flaechen blenden ineinander, die Staerke jeder Stimme folgt einer Kurve ueber das ganze Stueck, nichts setzt ploetzlich ein.
Aufruf: prolog10.py <Ausgabe> <1|2|3>   1 Glut im Wind, 2 Herzschlag, 3 Spieluhr"""
import sys
from klang import *
OUT=sys.argv[1]; NR=int(sys.argv[2]); sys.argv=["x",OUT,"keins"]
import musik2, titel5, klang
END=68; BAR=3.625; CUT=[0,9.5,17,24,31,38.5,46,53]
def at(i): return 9.5+(i-3)*BAR
#        Takt 0 beginnt vor dem Anfang. Bass, Akkord
CH=[("C2","C4 Eb4 G4"),("C2","C4 Eb4 G4"),("Ab1","C4 Eb4 Ab4"), ("Eb2","Bb3 Eb4 G4"),("Bb1","Bb3 D4 F4"), ("C2","C4 Eb4 G4"),("Ab1","C4 Eb4 Ab4"), ("F2","C4 F4 Ab4"),("G2","C4 D4 G4"),
    ("C2","C4 Eb4 G4"),("Ab1","C4 Eb4 Ab4"), ("C2","C4 Eb4 G4"),("Db2","Db4 F4 Ab4"), ("F2","C4 F4 Ab4"),("G2","B3 D4 G4"), ("C2","C4 E4 G4"),("F2","C4 F4 A4"),("C2","C4 E4 G4"),("C2","C4 E4 G4")]
def weich(kind):
    base=klang.INST[kind]
    def g(f,on,v):
        x=base(f,on+1.2,v); n=x.shape[-1]; t=np.arange(n)/SR
        return x*np.clip(t/1.1,0,1)**1.5*np.clip((on+1.9-t)/1.9,0,1)
    return g
for n in("strings","low","oh","ah","p25","p12","ctri","soft"): klang.INST["w_"+n]=weich(n)
CHIP=dict(w_strings=("w_p25",.5),w_low=("w_soft",.8),w_oh=("w_soft",.8),w_ah=("w_p12",.45),harp=("parp",.8),bell=("p12",.5),flute=("soft",1.),horn=("p50",.75),strings=("p25",.5),bass=("ctri",.8),bone=("p50",.7),pizz=("parp",.8))
DR=dict(dumpf=("chipd",1.2),dumpft=("chipd",.7),swell=("swell",.8),crash=("crash",.7))
def curve(*p): # Zeit, Staerke, Zeit, Staerke ...
    return lambda t: float(np.interp(t,p[::2],p[1::2]))
# Das Eid-Motiv, jede Szene fuehrt es weiter. Zaehlzeiten im Takt (4 je Takt)
MEL={1:"G4/3 C5/1",2:"C5/2 D5/1 Eb5/1",3:"Eb5/3 D5/1",4:"D5/2 Bb4/1 F5/1",5:"Eb5/3 D5/1",6:"C5/4",7:"C5/2 -/1 D5/1",8:"C5/2 D5/2",9:"G4/4",10:"Ab4/2 G4/2",11:"C4/2 D4/1 Eb4/1",12:"F4/2 Eb4/1 Db4/1",13:"C5/2 Db5/1 C5/1",14:"B4/2 D5/1 G5/1",15:"E5/3 D5/1",16:"C5/1 F5/1 A5/2",17:"G5/4"}
def score(nr,chip):
    k=Song(76,60)
    def N(inst,m,t,d,g,pan=0,send=.55,vel=.65):
        if t<0: d+=t; t=0
        if d<=0 or g<.004 or t>67: return
        if chip: i,q=CHIP[inst]; g*=q; send*=.6; inst=i
        k.note(inst,midi(m) if isinstance(m,str) else m,t,d,g,pan,send,vel)
    def D(n,t,g,pan=0,send=.5):
        if g<.02 or t<0: return
        if chip: n,q=DR[n]; g*=q; send*=.4
        k.beat(n,"x",t,1,g,pan,send)
    def tune(inst,c,sh=0,pan=0,first=1,last=17,leg=1.04,send=.6):
        for b in range(first,last+1):
            t=at(b)
            for q in MEL[b].split():
                n,d=q.split("/"); d=float(d)*BAR/4
                if n!="-": N(inst,midi(n)+sh,t,d*leg,c(t),pan,send)
                t+=d
    # Ruecken: Flaeche, ueberlappend
    P=[dict(s=curve(0,.05,20,.045,30,.035,44,.06,52,.075,60,.08),o=curve(0,.0,8,.045,30,.02,46,.05,60,.07),b=curve(0,.05,12,.10,30,.07,45,.17,60,.17)),
       dict(s=curve(0,.035,20,.04,30,.03,45,.065,60,.065),o=curve(0,.02,30,.03,46,.055,60,.06),b=curve(0,.12,30,.12,46,.2,60,.18)),
       dict(s=curve(0,.0,14,.03,30,.022,46,.045,60,.055),o=curve(0,.035,30,.035,46,.06,60,.06),b=curve(0,.0,14,.06,30,.05,46,.11,60,.12))][nr-1]
    for i,(b,c) in enumerate(CH):
        t=at(i)-.35; d=BAR+.1 if i<17 else 4.2
        if i==18: continue
        for j,n in enumerate(c.split()):
            pan=(j-1)*.6
            N("w_strings",n,t,d,P["s"](t+1),pan,.75); N("w_oh",n,t,d,P["o"](t+1),-pan,.85)
        N("w_low",midi(b)+12,t,d,P["b"](t+1)*.7,0,.5); N("bass",b if midi(b)>=33 else midi(b)+12,t+.35,d-.1,P["b"](t+1),0,.2)
    # Fliessende Achtel, die nie abreissen, nur leiser und lauter werden
    a={1:curve(0,.10,14,.10,24,.055,34,.035,42,.07,50,.09,56,.10,62,.05,64,0),2:curve(0,0,8,.03,24,.045,34,.02,44,.05,54,.08,62,.04,64,0),3:curve(0,.12,14,.11,24,.075,34,.05,44,.07,54,.10,62,.06,64,0)}[nr]
    for i,(b,c) in enumerate(CH[:18]):
        m=[midi(x) for x in c.split()]; seq=[m[0],m[2],m[0]+12,m[1]+12,m[2],m[0]+12,m[1],m[2]]
        for q in range(8):
            t=at(i)+q*BAR/8
            if t<0: continue
            N("harp" if nr!=3 or q%2 else "bell",seq[q]+(0 if nr!=3 else 12*(q%2==0)),t,.9,a(t)*(1.15 if q==0 else .9 if q%2 else 1)*(.5 if nr==3 and q%2==0 else 1),(-.35,.35)[q%2],.7)
    # Melodie wandert unmerklich von Stimme zu Stimme
    if nr==1:
        tune("harp",curve(0,.24,12,.2,18,.08,22,0,66,0)); tune("strings",curve(6,0,12,.13,17,.12,22,.03,30,.05,44,.10,54,.17,60,.16),0,-.2); tune("flute",curve(12,0,18,.17,27,.15,36,.07,42,0,66,0),0,.2,1,12); tune("horn",curve(34,0,42,.13,50,.18,56,.20,60,.17),-12,.2,8)
    elif nr==2:
        tune("horn",curve(0,.13,16,.15,26,.10,34,.08,44,.16,56,.21,60,.17),-12,-.1); tune("strings",curve(20,0,30,.06,44,.09,56,.16,60,.13),0,.25,5)
    else:
        tune("bell",curve(0,.15,20,.12,34,.07,46,.05,56,.11,60,.10),12); tune("flute",curve(8,0,16,.12,30,.11,42,.08,54,.13,60,.10),0,.2,2); tune("strings",curve(36,0,48,.08,56,.13,60,.11),0,-.2,9)
    # Trommeln: wachsen aus dem Nichts und gehen mit dem Licht wieder
    beat=BAR/4; c={1:curve(33,0,40,.18,46,.42,52,.5,56,.38,60,.45),2:curve(0,.16,10,.2,24,.14,32,.12,40,.3,48,.5,54,.42,60,.45),3:curve(38,0,46,.16,53,.2,60,.22)}[nr]
    for i in range(0,17):
        for q in range(8):
            t=at(i)+q*beat/2; g=c(t)
            if nr==2 and q in(0,1): D("dumpf",t if q==0 else at(i)+.42,g*(1 if q==0 else .6)) # Herzschlag
            elif nr==2 and q in(4,) and t>36: D("dumpf",t,g*.7); D("dumpft",t+.42,g*.45,.3)
            elif nr!=2 and q in(0,4): D("dumpf",t,g*(1 if q==0 else .6))
            if nr!=3 and 42<t<52.5 and q%2: D("dumpft",t,g*curve(42,0,47,.55,52.5,.45)(t),(-.4,.4)[q//2%2])
    # Schatten unter der Horde: tiefe Terz, blendet ein und aus
    if nr!=3:
        for t0,m in((38.2,"C3"),(41.8,"Db3"),(45.4,"F3")): N("w_low",m,t0,3.6,.10,-.2,.5); N("w_ah",midi(m)+12,t0,3.6,.035,.3,.8)
    if nr==1: D("swell",51.6,.22); D("crash",at(17),.18,-.2,.9)
    D("dumpf",at(17),c(60)*1.,0,.8)
    for i,n in enumerate(("C5","E5","G5","C6")): N("harp",n,at(17)+.16*i,2.5,.12,(i-1.5)*.25,.85)
    return k
def render(nr,v):
    klang.RNG=np.random.default_rng(5); k=score(nr,v=="b"); x=(k.done(3.4,1.2) if v=="a" else k.done(2.,.8))[:,:END*SR]; N=x.shape[1]; t=np.arange(N)/SR
    fr=np.fft.rfftfreq(N,1/SR); X=np.fft.rfft(x)/(1+(34/np.maximum(fr,1))**6)/(1+(fr/10500)**6); x=np.fft.irfft(X,N)
    # Platz fuer den Textton: dieses Band bleibt durchgehend etwas leiser, ohne Pumpen
    x=x-.22*np.fft.irfft(X/(1+(90/np.maximum(fr,1))**4)/(1+(fr/480)**4),N)
    # Zielbogen der Lautheit, weit geglaettet
    goal=np.interp(t,[0,9,20,31,40,49,57,68],[-22,-20,-21.5,-22,-19.5,-15.5,-15.5,-17]); w=int(5*SR)
    from scipy.ndimage import uniform_filter1d
    y=kweight(x); p=uniform_filter1d((y**2).sum(0),w,mode="nearest"); now=-.691+10*np.log10(p+1e-9); gain=np.clip(goal-now,-14,30); gain=uniform_filter1d(gain,w,mode="nearest")
    x=x*10**(gain/20)*np.clip((67.5-t)/4.5,0,1)**1.3*np.clip(t/.8,0,1); return level(x,-18,.80,False)
for v in"ab":
    x=render(NR,v); np.save(f"{OUT}/prolog_{NR}{v}.npy",x.astype("f4")); ogg(f"{OUT}/prolog_{NR}{v}.ogg",x,1.0)
    y=kweight(x); L=[-.691+10*np.log10((y[:,i*SR:(i+1)*SR]**2).mean(1).sum()+1e-9) for i in range(66)]
    print(NR,v,"LUFS",round(float(lufs(x)),1),"Spitze",round(float(np.abs(x).max()),2),"groesster Sprung je s %.1f dB"%max(abs(a-b) for a,b in zip(L[2:59],L[3:60])),"um die Bildwechsel",[round(float(L[int(c)+1]-L[int(c)-1]),1) for c in CUT[1:]],[round(l) for l in L[::4]])
