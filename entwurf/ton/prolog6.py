"""Musik zum Prolog, 68 s, szenengenau, Orchester (a) und Chip (b). Frei erfunden.
Das Eid-Motiv (C D Es D B C) ist der Anfang der Titelmelodie "Schwur im Dunkeln". Ein Schlag = eine Sekunde.
Aufruf: prolog6.py <Ausgabe>"""
import sys
from klang import *
OUT=sys.argv[1]; sys.argv=["x",OUT,"keins"]
import musik2,titel5
END=68*SR; CUT=[0,9.5,17,24,31,38.5,46,53]
#            Orchesterstimme -> Chipstimme, Staerke
CH=dict(harp=("parp",.8),bell=("p12",.55),flute=("soft",1.),horn=("p50",.85),strings=("p25",.55),trumpet=("p25",.85),low=("soft",.6),ah=("p25",.45),oh=("soft",.5),bass=("ctri",.8),bone=("p50",.8),spicc=("parp",.8),chug=("ctri",.9),growl=("p12",.6),pizz=("parp",.8))
DR=dict(dumpf=("chipd",1.3),dumpfh=("nsnare",.7),dumpft=("chipd",.7),war=("nsnare",1.),braam=("nkick",1.),crash=("crash",.8),swell=("swell",.8),snare=("nsnare",.8))
def score(v):
    k=Song(76,60); chip=v=="b"
    def N(inst,m,t,d,g,pan=0,send=.5,vel=.7):
        if chip: i,q=CH[inst]; g*=q; send*=.6; inst=i
        k.note(inst,midi(m) if isinstance(m,str) else m,t,d,g,pan,send,vel)
    def D(n,t,g,pan=0,send=.5):
        if chip: n,q=DR[n]; g*=q; send*=.4
        k.beat(n,"x",t,1,g,pan,send)
    def tune(inst,text,t,u,g,pan=0,send=.5,sh=0,leg=.98,vel=.7):
        for q in text.split():
            n,d=q.split("/"); d=float(d)
            if n!="-": N(inst,midi(n)+sh,t,d*u*leg,g,pan,send,vel)
            t+=d*u
        return t
    def pad(inst,notes,t,d,g,send=.7):
        q=notes.split()
        for i,n in enumerate(q): N(inst,n,t,d,g,(i/(len(q)-1)-.5)*1.3 if len(q)>1 else 0,send)
    def arp(inst,notes,t,end,st,g,send=.6):
        q=notes.split(); i=0
        while t<end-.01: N(inst,q[i%len(q)],t,st*1.8,g*(1.12 if i%len(q)==0 else 1),(-.4,.4)[i%2],send); t+=st; i+=1
    # 1 Der alte Eid: Harfe und Spieluhr, die Flaeche bleibt ueber der Stimme des Erzaehlers
    u=.56; t=.35; tune("harp","C5/3 D5/1 Eb5/2 D5/1 Bb4/1 C5/2 Eb5/1 F5/1 G5/3 F5/1",t,u,.34,-.1,.7); tune("bell","C6/3 D6/1 Eb6/2 D6/1 Bb5/1 C6/2 Eb6/1 F6/1 G6/3 F6/1",t,u,.1,.3,.8)
    for c,a,b in(("C4 G4 C5 Eb5",.35,2.59),("Bb3 F4 Bb4 D5",2.59,4.83),("Ab3 Eb4 Ab4 C5",4.83,7.07),("G3 D4 G4 Bb4",7.07,9.4)): arp("harp",c,a,b,u/2,.085)
    for c,a,b,g in(("G5 C6",.2,2.6,.022),("F5 Bb5",2.5,2.4,.026),("Eb5 C6",4.8,2.4,.03),("D5 G5 Bb5",7.,2.6,.034)): pad("strings",c,a,b,g,.9); pad("oh",c,a,b,g*.8,.9)
    for x in(0,2.24,4.48,6.72): D("dumpf",.35+x,.16,0,.7)
    # 2 Alle am Feuer: volles, warmes Motiv in As/Es
    u=.47; t=9.5; M="C5/3 D5/1 Eb5/2 F5/1 G5/1 Ab5/2 G5/1 F5/1 G5/4"; tune("strings",M,t,u,.2,-.2,.6); tune("horn",M,t,u,.17,.2,.6,-12,vel=.75); tune("flute",M,t+8*u,u,0,0); tune("oh",M,t,u,.1,0,.8); tune("low","Eb4/4 G4/4 F4/2 D4/2 Eb4/4",t,u,.1,.4,.6)
    for i,(b,c) in enumerate((("Ab2","C4 Eb4 Ab4"),("Eb2","Bb3 Eb4 G4"),("Bb2","D4 F4 Bb4"),("Eb2","Bb3 Eb4 G4"))):
        a=t+i*4*u; pad("low",c,a,4*u*1.02,.055); N("bass",b,a,3.6*u,.17,0,.2); arp("harp",c+" "+c.split()[1],a,a+4*u,u/2,.1); D("dumpf",a,.3,0,.6); D("dumpf",a+2*u,.2,0,.6)
    # 3 Der Waechter im Schnee: eine einzelne Floete
    tune("flute","C5/3 D5/1 Eb5/2.5 D5/1 Bb4/2",17.35,.68,.24,.1,1.); 
    for x,n in((19.9,"G6"),(22.2,"F6")): N("bell",n,x,1.5,.035,.5,1.)
    # 4 Niemand kommt: dasselbe Motiv stockt und bricht ab
    for n,x,d in(("C5",24.2,1.),("D5",25.35,.35),("C5",26.5,.9),("D5",27.5,.4),("Eb5",28.0,.9),("D5",29.45,.75)): N("strings",n,x,d,.2,-.1,.8); N("flute",n,x,d,.07,.2,.9)
    pad("low","F4 Ab4",24.2,2.1,.035,.8); pad("low","G4 Bb4",26.5,2.1,.035,.8); N("harp","F3",24.2,1,.12); N("harp","G3",26.5,1,.12)
    # 5 Neun Stimmen, acht erloeschen im Takt der Feuer, die letzte bleibt
    V=["C3","G3","D4","Bb3","F4","Ab4","Eb4","G4","C5"]
    for i,n in enumerate(V):
        e=31.5+.55*i if i<8 else 38.0; a=30.85
        N("low" if i<3 else "ah" if i%2 else "strings",n,a,e-a,.13 if i<8 else .06,(i/4-1)*.7,.18)
        if i<8: N("harp",midi(n)+(24 if i<4 else 12),e,.3,.05,(i/4-1)*.6,.3); D("dumpft",e,.07,0,.4)
    N("bell","C6",36.3,1.5,.05,.2,1.)
    # 6 Die Horde: Trommeln wachsen, das Motiv verkehrt sich nach unten
    for i in range(15):
        x=38.5+i*.5; g=i/14; D("dumpf",x,.34+.32*g,0,.45)
        if i>=4 : D("dumpft",x+.25,.16+.26*g,.4,.4)
        if i>=8: D("war",x+(.375 if i%2 else .25),.12+.2*g,-.3,.4)
        if i>=6: N("chug","C2" if i%4<3 else "Db2",x,.4,.12+.14*g,0,.15); 
    pad("growl","C2",39.5,6.4,.05,.3); tune("bone","C3/3 Db3/1 Eb3/2 Db3/1 B2/1",41.5,.55,.24,0,.6); tune("low","C4/3 Db4/1 Eb4/2 Db4/1 B3/1",41.5,.55,.13,.3,.6); pad("strings","C5 Db5",43.7,2.3,.05,.6); D("swell",44.5,.4)
    # 7 Krieg
    D("crash",46,.5,-.3); D("braam",46,.4); D("braam",49.5,.4); D("crash",49.5,.4,.3)
    for i in range(27):
        x=46+i*.25; D("dumpf" if i%4==0 or i%8==3 else "war",x,.55 if i%4==0 else .3,(-.3,.3)[i%2],.35)
        N("spicc",("C4","Db4","C4","Gb4","C4","G4","Ab4","Gb4")[i%8],x,.2,.16,-.3,.3); N("chug",("C2","C2","Db2","C2","Gb2","C2","Db2","B1")[i//2%8],x,.2,.17,.1,.15)
    W="C5/1.5 Db5/.5 E5/1 Db5/.5 B4/.5 C5/1 Gb5/2"; tune("trumpet",W,46,.5,.26,.1,.5); tune("bone",W,46,.5,.2,-.3,.4,-24); tune("trumpet",W,46,.5,.13,.4,.5,-1); tune("trumpet","G5/1.5 Ab5/.5 Gb5/1 F5/.5 Db5/.5 E5/1 F5/.5 Gb5/1.3",49.5,.5,.27,.1,.5); tune("bone","G5/1.5 Ab5/.5 Gb5/1 F5/.5 Db5/.5 E5/1 F5/.5 Gb5/1.3",49.5,.5,.2,-.3,.4,-24)
    pad("ah","C4 Gb4 Db5",46,3.4,.08); pad("ah","Db4 G4 Eb5",49.5,3.1,.09)
    # 8 Die Fackel: das Motiv in Dur, Schluss auf 60 s
    u=.5; M="C5/3 D5/1 E5/2 D5/1 Bb4/1 F5/2 G5/1 A5/1 B5/2"
    D("dumpf",53,.45,0,.7); tune("horn",M,53,u,.27,-.15,.6,-12,vel=.8); tune("strings",M,53,u,.15,.2,.6); tune("trumpet",M[M.index("F5"):],57,u,.18,.3,.6); tune("ah",M,53,u,.1,0,.8); tune("low","E4/3 F4/1 G4/2 F4/1 D4/1 A4/2 C5/2 D5/2",53,u,.12,.5,.6)
    for b,c,a,d in(("C2","C4 E4 G4",53,2),("A1","C4 E4 A4",55,1),("Bb1","D4 F4 Bb4",56,1),("F2","C4 F4 A4",57,2),("G2","D4 G4 B4",59,1)):
        g=.7+.3*(a-53)/6; pad("strings",c,a,d*1.03,.06*g); pad("oh",c,a,d*1.03,.06*g); N("bass",b if midi(b)>35 else midi(b)+12,a,d*.95,.2*g,0,.2); arp("harp",c+" "+c.split()[1],a,a+d,.25,.11*g); 
    for x,g in((55,.32),(56,.3),(57,.4),(58,.4),(58.5,.3),(59,.42),(59.5,.42),(59.75,.35)): D("dumpf",x,g,0,.5)
    D("swell",58.5,.45); D("crash",60,.45,-.3); D("dumpf",60,.62,0,.7); D("dumpf",61.5,.28,0,.8); D("dumpf",63,.16,0,.9)
    for i,n in enumerate(("C5","E5","G5","C6","E6")): N("harp",n,60+.12*i,2,.16,(i-2)*.25,.8)
    for d,g in((1.5,.17),(2.6,.14),(3.8,.12),(5.2,.1)): # Schlussakkord klingt in Stufen aus
        pad("strings","C4 G4 C5 E5",60,d,.075*g/.3,.8); pad("horn","C3 G3 E4 C5",60,d,.055*g/.3,.8); pad("oh","G4 C5 E5",60,d,.05*g/.3,.9); N("bass","C2",60,d,.16*g/.3,0,.3)
    return k
def render(v):
    k=score(v); x=(k.done(3.2,1.15) if v=="a" else k.done(1.8,.7))[:,:END]
    fr=np.fft.rfftfreq(END,1/SR); q=1/(1+(34/np.maximum(fr,1))**6)/(1+(fr/10500)**6); X=np.fft.rfft(x)*q; x=np.fft.irfft(X,END)
    # Platz fuer den Textton: 80 bis 500 Hz leiser in den ersten 6 s jeder Szene
    band=np.fft.irfft(X/(1+(90/np.maximum(fr,1))**4)/(1+(fr/480)**4),END); T=np.arange(END)/SR; cut=np.zeros(END)
    for i,c in enumerate(CUT): d=(.4,.3,.35,.35,.2,.25,.25,.25)[i]; cut=np.maximum(cut,d*np.clip((T-c)/.3,0,1)*np.clip((c+6.4-T)/.8,0,1))
    x=x-band*cut
    # Lautheit je Szene
    goal=[-20.5,-17.5,-22,-23,-22,-17.5,-14.5,-14.5]; g=[]
    for i,c in enumerate(CUT): e=[*CUT[1:],61][i] if i!=4 else 34; g.append(10**((goal[i]-lufs(x[:,int(c*SR):int(e*SR)]))/20))
    pts=[0]; val=[g[0]]
    for i in range(1,8): pts+=[CUT[i]-.15,CUT[i]]; val+=[g[i-1],g[i]]
    print(v,"Szenenregler dB",[float(round(20*np.log10(a/g[0]),1)) for a in g]); x=x*np.interp(T,pts,val)*np.clip((67.6-T)/2.,0,1); x[:,:64]*=np.linspace(0,1,64); return level(x,-17.5,.80,False)
for v in "ab":
    x=render(v); np.save(f"{OUT}/prolog_{v}.npy",x.astype("f4")); ogg(f"{OUT}/prolog_{v}.ogg",x,1.0); f=np.fft.rfftfreq(SR,1/SR)
    print(x.shape[1],"LUFS",round(lufs(x),1),"Spitze",round(float(np.abs(x).max()),2),os.path.getsize(f"{OUT}/prolog_{v}.ogg")//1000,"kB")
    L=[float(round(lufs(x[:,i*SR:(i+1)*SR]))) for i in range(68)]
    for i,c in enumerate(CUT):
        e=[*CUT[1:],68][i]; y=x[:,int(c*SR):int(e*SR)].sum(0); Y=np.abs(np.fft.rfft(y))**2; f=np.fft.rfftfreq(len(y),1/SR); print("  Szene",i+1,"LUFS",round(lufs(x[:,int(c*SR):int(e*SR)]),1),"80-500 Hz %d%%"%(100*Y[(f>80)&(f<500)].sum()/Y.sum()),">1500 %d%%"%(100*Y[f>1500].sum()/Y.sum()),"je s",L[int(np.ceil(c)):int(e)])
