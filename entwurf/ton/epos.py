"""Kampfmusik je Kapitel, zweite Fassung: grosse Trommeln und kurze Trompetenstoesse, die sich Stufe um Stufe steigern.
Keine liegenden Toene: Jede Note ist kurz, dazwischen ist Luft. Frei erfunden.
40 Takte: 0-4 Trommeln allein, 4-8 tiefes Blech, 8-16 erste Trompeten, 16-24 volles Heer, 24-28 Klaviersolo und Wirbel, 28-40 Hoehepunkt.
Danach springt die Schleife auf Takt 4.   Aufruf: epos.py <Ausgabe> [Nummern]"""
import sys
ARG=sys.argv[:]; sys.argv=["x",ARG[1] if len(ARG)>1 else "/tmp","keins"]
import klang, titel5, kapitel
from klang import *
from kapitel import ton, grund, amboss, klangbild
sys.argv=ARG

def stoss(kind_a,kind_b,hell,stimmen=3):
    """Blaesergruppe, hart angestossen: platzt auf und faellt sofort ab"""
    def g(f,on,v):
        on=min(on,.5); e=adsr(on,.01,.13,.3,.08); n=len(e); t=np.arange(n)/SR; b=np.clip(hell*(.35+.9*np.exp(-t/.13)),0,1); x=np.zeros(n)
        for i in range(stimmen):
            c=1+(i-(stimmen-1)/2)*.0045; fr=np.full(n,f*c)*(1-.022*np.exp(-t/.016)); x+=(osc(kind_a,fr,i*.31)*(1-b)+osc(kind_b,fr,i*.31)*b)
        return np.tanh(1.25*x/stimmen**.6*e)*.8+nz(n,900,5000)*np.exp(-t/.012)*.03
    return g
klang.INST.update(trp=stoss("brass_d","brass_b",1.,3),hrn=stoss("brass_d","brass_b",.5,4),pos=stoss("brass_d","brass_b",.75,3),
    ruf=lambda f,on,v:_ruf(f,on))
def _ruf(f,on):
    """kurzer Schrei vieler Maenner"""
    e=adsr(.16,.015,.1,.5,.2); n=len(e); r=np.random.default_rng(int(f)); x=sum(osc("ah",np.full(n,f*(1+r.normal(0,.012)))*(1+.06*np.exp(-np.arange(n)/SR/.05)),r.random()) for _ in range(6))
    return (x*.35+nz(n,500,2600)*.1)*e
def klavier(f,on,v):
    """heller Fluegel, einzelne Toene mit klarem Anschlag"""
    tau=1.5*(262/f)**.5; n=int(min(2.4,tau*3)*SR); t=np.arange(n)/SR; x=np.zeros(n)
    for h in range(1,15):
        fh=f*h*np.sqrt(1+.0004*h*h)
        if fh>11000: break
        for d in(-.3,.35): x+=.5/h**1.15*(.3 if h==7 else 1)*np.sin(2*np.pi*(fh+d*h**.3)*t+h)*(.65*np.exp(-t*(1+.4*(h-1))/tau)+.35*np.exp(-t/(.18*tau)))
    return fade(x*np.clip(t/.002,0,1)+nz(n,300,2500)*np.exp(-t/.008)*.05,.0008,.2)*.8
def geige(f,on,v):
    """hohe Streicher, kurzer kraeftiger Bogenstrich"""
    e=adsr(min(on,.3),.012,.06,.3,.07); n=len(e); return sum(osc("string",np.full(n,f*c)*(1+.004*np.sin(2*np.pi*6*np.arange(n)/SR+i)),i*.27) for i,c in enumerate((.996,.999,1.002,1.005)))*e*.62
klang.INST.update(klavier=klavier,geige=geige)
# Schnelle Schlaege auf abgedaempften Fellen, sonst verschmilzt ihr Nachklang zu einem Brummen
def kurz(d,tau,heller=1.):
    def g(v=1):
        x=d(); n=len(x); y=x*np.exp(-np.arange(n)/SR/tau); return y+heller*hp(x,500)*np.exp(-np.arange(n)/SR/.03)
    return g
klang.DRUM.update(gr=kurz(klang.DRUM["dumpf"],.2,.6),fell=kurz(klang.DRUM["dumpft"],.045,.9),hart=kurz(klang.DRUM["dumpfh"],.065,1.),kriegs=kurz(klang.DRUM["war"],.05,.8))
S={}
S["1"]=dict(name="Das Tal",bpm=106,bar=4,
 c="G G G G  G G F G  G G F C Em Em C D  G F C G Em C F D  G G G G  Em C G D Em C F D C D Eb F",
 t1="G4/.75 G4/.25 D5/1 -/1 C5/.5 A4/.5|B4/1 -/3|A4/.75 A4/.25 C5/1 -/1 F5/.5 E5/.5|E5/.5 -/.5 G4/.5 C5/.5 E5/1 -/1|B4/.75 B4/.25 E5/1 -/1 D5/.5 B4/.5|G4/1 -/3|E5/.75 E5/.25 G5/1 -/.5 E5/.5 C5/1|D5/.5 D5/.5 D5/.5 -/.5 F#5/1 -/1",
 t2="G4/.5 D5/1 C5/.5 A4/.5 B4/1 -/.5|F5/.75 E5/.25 C5/1 -/.5 A4/.5 C5/1|E5/.5 G5/1 E5/.5 C5/1 -/1|D5/.5 D5/.25 D5/.25 D5/1 B4/1 -/1|E5/.5 B5/1 A5/.5 F#5/.5 G5/1 -/.5|G5/.75 E5/.25 C5/1 -/1 E5/1|F5/.5 F5/.25 F5/.25 A5/1 F5/1 -/1|F#5/.5 F#5/.25 F#5/.25 A5/1.5 -/1.5",
 t3="E5/.5 B5/1 A5/.5 F#5/.5 G5/1 -/.5|G5/.5 G5/.25 G5/.25 E5/1 G5/1 -/1|D5/.5 G5/1 D5/.5 B5/1 -/1|A5/.5 A5/.25 A5/.25 F#5/1 A5/1 -/1|B5/.75 B5/.25 G5/1 E5/1 -/1|C6/.75 B5/.25 G5/1 E5/1 -/1|C6/.5 C6/.25 C6/.25 A5/1 F5/1 -/1|A5/.5 F#5/.5 A5/.5 D6/1 -/1.5|C6/1 -/.5 G5/.5 C6/1 -/1|D6/1 -/.5 A5/.5 D6/1 -/1|Eb6/1 -/.5 Bb5/.5 Eb6/1 -/1|F5/.5 A5/.5 C6/.5 F6/1 -/1.5",
 gross=["x---------------","x-------x-------","x-----x-x-------","x-----x-x---x-xx"],voll="x-----x-x--x--x-",hart="x--x--x---x-x-xx",klein="x.o.x.oox.o.xoxo",farbe=("frame","--x---x---x--xx-",.3),akz=(0,1.5,2.5,3),nach="war")
S["6"]=dict(name="Die kalte Esse",bpm=96,bar=4,
 c="Dm Dm Dm Dm  Dm Dm Eb Dm  Dm Dm Eb Dm Bb Gm Eb A  Dm Eb Dm C Bb Gm Eb A  Dm Dm Dm Dm  Gm Dm Bb F Gm Eb C A Dm Eb Gm A",
 t1="D4/.5 -/.5 A4/1 -/.5 G4/.5 Eb4/.5 -/.5|F4/1 -/3|G4/.5 G4/.5 Bb4/1 -/2|A4/.5 F4/.5 D4/1 -/2|D4/.5 -/.5 F4/.5 Bb4/1 -/1.5|Bb4/.5 A4/.5 G4/1 -/2|G4/.5 G4/.25 G4/.25 Eb4/1 G4/1 -/1|A4/.5 A4/.25 A4/.25 C#5/1 -/2",
 t2="D5/.5 A5/1 G5/.5 Eb5/.5 F5/1 -/.5|G5/.5 G5/.25 G5/.25 Eb5/1 Bb4/1 -/1|F5/.5 D5/.5 A5/1 -/2|G5/.75 E5/.25 C5/1 E5/1 -/1|D5/.5 F5/1 D5/.5 Bb4/1 -/1|G4/.5 Bb4/.5 D5/.5 G5/1 -/1.5|G5/.5 G5/.25 G5/.25 F5/.5 Eb5/.5 G5/1 -/1|A5/.5 A5/.25 A5/.25 E5/.5 C#5/.5 A5/1 -/1",
 t3="Bb5/.75 A5/.25 G5/1 D5/1 -/1|A5/.5 A5/.25 A5/.25 F5/1 D5/1 -/1|F5/.5 Bb5/1 F5/.5 D5/1 -/1|C6/.5 C6/.25 C6/.25 A5/1 F5/1 -/1|G5/.5 D6/1 C6/.5 A5/.5 Bb5/1 -/.5|Bb5/.5 Bb5/.25 Bb5/.25 G5/1 Eb5/1 -/1|E5/.5 G5/.5 C6/1 G5/1 -/1|A5/.5 C#6/.5 E6/1 -/2|D6/1 -/.5 A5/.5 D6/1 -/1|Eb6/1 -/.5 Bb5/.5 Eb6/1 -/1|D6/.5 Bb5/.5 G5/.5 D6/1 -/1.5|C#6/.5 C#6/.25 C#6/.25 E6/1.5 -/1.5",
 gross=["x---------------","x-------x-------","x---x---x-------","x---x---x---x-x-"],voll="x---x---x-x-x---",hart="x-x-x---x-x-x-xx",klein="x-oox-oox-ooxxoo",farbe=("amboss","----x-------x---",.5),akz=(0,1,2,3.5),nach="war")
S["8"]=dict(name="Der vergessene Turm",bpm=118,bar=5,
 c="Bm Bm Bm Bm  Bm C Bm F  Bm Bm C Bm Em C Gm F#  Bm C Bm F Em C Gm F#  Bm Bm Bm Bm  Em Bm C G Em Gm C F# Bm C Gm F#",
 t1="B4/.5 F#5/1 E5/.5 C5/.5 D5/1 -/1.5|-/3 F#4/.5 F#4/.5 B4/.5 -/.5|E5/.5 E5/.25 E5/.25 C5/1 -/1 G4/.5 C5/.5 -/1|D5/1 B4/1 -/3|E5/.5 G5/1 E5/.5 B4/1 -/2|G5/.5 G5/.25 G5/.25 E5/1 -/3|D5/.5 Bb4/.5 G4/1 -/1 Bb4/.5 D5/.5 -/1|C#5/.5 C#5/.25 C#5/.25 F#5/1 A#4/1 -/2",
 t2="B4/.5 F#5/1 E5/.5 C5/.5 D5/1 -/.5 F#5/.5 F#5/.5|G5/1 E5/.5 C5/.5 E5/1 -/1 E5/.5 G5/.5|F#5/1 D5/.5 B4/.5 F#5/1 -/2|F5/.5 F5/.25 F5/.25 A5/1 C5/1 -/2|B5/.5 G5/.5 E5/1 G5/1 -/1 E5/.5 G5/.5|E5/.5 G5/1 E5/.5 C5/1 -/2|Bb5/.5 G5/.5 D5/1 Bb4/1 -/2|A#4/.5 C#5/.5 F#5/1 A#5/1 -/2",
 t3="B5/.75 B5/.25 G5/1 E5/1 -/.5 E5/.5 G5/.5 B5/.5|F#5/.5 B5/1 F#5/.5 D5/1 -/2|C6/.5 C6/.25 C6/.25 G5/1 E5/1 -/2|D6/.5 B5/.5 G5/1 B5/1 -/2|E5/.5 B5/1 A5/.5 F#5/.5 G5/1 -/1.5|Bb5/.5 Bb5/.25 Bb5/.25 D6/1 G5/1 -/2|E6/.5 C6/.5 G5/1 C6/1 -/2|C#6/.5 C#6/.25 C#6/.25 A#5/1 C#6/1 -/2|D6/1 -/.5 F#5/.5 B5/1 -/2|E6/1 -/.5 G5/.5 C6/1 -/2|D6/1 -/.5 Bb5/.5 D6/1 -/2|C#6/.5 A#5/.5 F#5/.5 C#6/1.5 -/2",
 gross=["x-------------------","x-----------x-------","x-----x-----x-------","x-----x-----x---x-x-"],voll="x-----x-----x---x---",hart="x--x--x--x--x-x-x-xx",klein="x..o..x..o..x.o.x.oo",farbe=("tick","x..x..x..x..x.x.x.x.",.6),akz=(0,1.5,3,4),nach="war")

SOLO={
 "1":("Em C G D","G5/.5 D6/1 C6/.5 A5/.5 B5/1 G5/.5|E5/.5 G5/.5 C6/1 B5/.5 G5/.5 E5/1|D5/.5 G5/.5 B5/.5 D6/1 B5/.5 G5/1|F#5/.5 A5/.5 D6/1.5 -/1.5"),
 "6":("Dm Eb Gm A","D5/.5 A5/1 G5/.5 Eb5/.5 F5/1 D5/.5|G5/.5 Bb5/.5 Eb6/1 D6/.5 Bb5/.5 G5/1|Bb5/.5 A5/.5 G5/.5 D6/1 Bb5/.5 G5/1|C#5/.5 E5/.5 A5/1.5 -/1.5"),
 "8":("Bm C Gm F#","B5/.5 F#6/1 E6/.5 C6/.5 D6/1 B5/.5 -/1|E6/.5 C6/.5 G5/1 C6/.5 E6/.5 G5/1 -/1|D6/.5 Bb5/.5 G5/1 Bb5/.5 D6/.5 G6/1 -/1|F#5/.5 A#5/.5 C#6/.5 F#6/1.5 -/2")}
def bau(nr):
    q=S[nr]; c=q["c"].split(); c[24:28]=SOLO[nr][0].split(); B=q["bar"]; k=Song(len(c)*B,q["bpm"]); klang.RNG=np.random.default_rng(int(nr)); r=np.random.default_rng(int(nr))
    assert len(c)==40
    def n(inst,m,b,d,g,pan=0,send=.3): k.note(inst,m,b,d,g*r.uniform(.93,1.05),pan,send)
    def t(dr,pat,b,g,pan=0,send=.3): k.beat(dr,pat,b,.25,g,pan,send,bar=B)
    def fan(text,start,inst,g,pan,sh=0,send=.35):
        for i,x in enumerate(text.split("|")):
            z=0
            for tok in x.split():
                a,d=tok.split("/"); d=float(d)
                if a!="-": n(inst,midi(a)+sh,(start+i)*B+z,min(d*.62,.62),g*(1.1 if z==0 else 1),pan,send)
                z+=d
            assert abs(z-B)<1e-6,(nr,start,i+1,x,z)
    roll="."*(4*B-8)+"..oooxxx"
    for i,ch in enumerate(c):
        b=i*B; g=grund(ch,33); L=ton(ch,45); st=0 if i<4 else 1 if i<8 else 2 if i<16 else 3 if i<24 else 4 if i<28 else 5
        ende=i in(7,15,23,27,39)
        # Trommeln: von einem einzelnen Fell bis zum ganzen Heer
        if st==4:
            if i==26: t("dumpf","x",b,.3,0,.6) # ein einzelner ferner Schlag
        elif st==0: t("dumpf",q["gross"][i%4],b,.5+.06*(i%4),0,.5)
        else: t("gr",q["voll"],b,{1:.66,2:.7,3:.82,5:.92}[st],0,.35)
        if st==0 and i>=2: t("fell",("-"*(4*B-6)+"o-.o-o")[:4*B],b,.32,.4,.5)
        if st in(1,2): t("fell",(q["klein"].replace("x","o").replace("o",".",1)),b,.26 if st==1 else .32,.4,.4)
        if st in(3,5): t("hart",q["hart"],b,.4 if st==3 else .5,-.3,.3); t("fell",q["klein"],b,.34 if st==3 else .4,.4,.3)
        if st==5: t("taikolo",q["hart"],b,.4,.1,.2); t("kriegs",q["klein"],b,.3,-.15,.3)
        if ende: t("hart",roll,b,.42,.2,.35); t("snare",roll,b,.24,-.2,.3)
        if st in(2,3) and i%2 and not ende: t("snare","-"*(4*B-4)+".-oo",b,.2,-.2,.3)
        f,pat,fg=q["farbe"]
        if st in(1,2): t(f,pat,b,fg*.6,.45,.45)
        if st in(3,5): t(f,pat,b,fg,.45,.4)
        if nr=="6" and st==0 and i%2: t(f,"-"*(4*B-4)+"x---",b,.3,.5,.8)
        # tiefes Blech: kurze Schlaege auf den Betonungen
        if st in(1,2,3,5):
            for j,a in enumerate(q["akz"]):
                if st==1 and i%2 and j in(1,): continue
                if ende and a>B-2.1: continue
                w={1:.3,2:.26,3:.3,5:.34}[st]
                n("pos",g+12,b+a,.45,w,-.3,.25); n("wucht",g,b+a,.4,.24 if st<5 else .28,0,.03)
                if st>=3: n("pos",g+19,b+a,.4,w*.6,.3,.25)
                if st==5: n("pos",g,b+a,.5,w*.7,-.1,.2)
        # Streicher nur als kurzer Antrieb im vollen Heer
        if st in(3,5) or (st==2 and i>=12):
            for j in range(4*B):
                if ende and j>=4*B-8: break
                a=q["hart"][j]!="-"
                if not a: continue
                n("spicc",(L[0] if a else L[1]),b+j*.25,.16,(.2 if a else .09)*(1 if st>2 else .7),(-.4,.4)[j%2],.15)
        # Hoerner antworten, wo die Trompeten Luft holen
        if st==2 and i%2: [n("hrn",m,b+B-(1.5-.5*j),.35,.2,.35-.2*j,.4) for j,m in enumerate((L[1]+0,L[2],L[3]))] if not ende else None
        if st in(3,5):
            for a in(q["akz"][1],q["akz"][-1]):
                if ende and a>B-2.1: continue
                for z,m in enumerate(L[2:5]): n("hrn",m,b+a,.4,.13 if st==3 else .17,(-.45,.1,.45)[z],.35)
        if st==5 and not ende: n("ruf",midi("D3")+(g%12-2)%12-(12 if (g%12-2)%12>7 else 0),b,.2,.34,0,.5); 
        if st==5 and i>=36: n("ruf",midi("D3")+(g%12-2)%12-(12 if (g%12-2)%12>7 else 0),b+B-2,.2,.3,0,.5)
        if i in(8,16,28,32,36): k.beat("crash","x",b,1,.26 if i==8 else .4,-.3,.45)
        if i in(15,27): k.beat("swell","x",b+B-2.2,1,.4,.2,.4)
    # Klavier: das Motiv des Eids in einzelnen Toenen, ueber den ersten Trommeln und in der Pause vor dem Hoehepunkt
    eid={"1":"G5 D6 C6 A5 B5","6":"D5 A5 G5 Eb5 F5","8":"B5 F#6 E6 C6 D6"}[nr].split()
    for i,x in enumerate(SOLO[nr][1].split("|")):
        z=0; L=ton(c[24+i],43)
        for tok in x.split():
            a,d=tok.split("/"); d=float(d)
            if a!="-": n("klavier",midi(a),(24+i)*B+z,1,.42*(1.12 if z==0 else 1),.1,.45)
            z+=d
        assert abs(z-B)<1e-6,(nr,"Solo",i+1,z)
        for j in range(int(B)*2-(4 if i==3 else 0)): n("klavier",L[(0,2,3,4,3,2,3,4,3,2)[j]],(24+i)*B+j*.5,1,.2 if j else .3,-.3,.4)
    for t0,g0 in((1,.2),(3,.24)):
        for j,m in enumerate(eid):
            b=t0*B+(0,1,2,2.5,B-1 if t0!=26 else 3.)[j]; n("klavier",midi(m),b,1,g0,-.15+.08*j,.6)
            if j in(0,4): n("klavier",midi(m)-24,b,1,g0*.8,-.3,.5)
    for i in list(range(4,16))+list(range(28,40)): # spaeter nur noch ein Tupfer je Takt
        L=ton(c[i],74); n("klavier",L[0],i*B+B-1.5,1,.13 if i<16 else .2,.35,.5); n("klavier",L[2],i*B+B-1,1,.12 if i<16 else .19,.4,.5)
    # Hohe Streicher: schnelle Striche, die sich Takt fuer Takt hocharbeiten
    for i in list(range(12,24))+list(range(26,40)):
        L=ton(c[i],67 if i<28 else 71); w={0:.1,1:.15,2:.16,3:.2}[0 if i<16 else 1 if i<24 else 2 if i<28 else 3]
        for j in range(4*B):
            if i==26: continue
            lauf=i%4==3
            # Nur auf den Trommelschlaegen und mit Pausen: jeder zweite Takt eine Figur, die Laeufe nur in der zweiten Takthaelfte
            if lauf and j<2*B or not lauf and (i%2 or q["hart"][j]=="-" or j>=4*B-4): continue
            up=j//4 if i%4==3 or i in(26,27) else 0 # vor jedem neuen Abschnitt ein Lauf nach oben
            n("geige",L[up+(0,1,2,1)[j%4]],i*B+j*.25,.1,w*1.25*(1.25 if q["hart"][j]!="-" else .8),(.5,-.5)[j%2],.35)
    fan(q["t1"],8,"hrn" if nr=="6" else "trp",.3 if nr=="6" else .27,-.1)
    if nr=="6": fan(q["t1"],8,"pos",.17,.2)
    fan(q["t2"],16,"trp",.3,-.15); fan(q["t2"],16,"hrn",.2,.25,-12)
    fan(q["t3"],28,"trp",.33,-.15); fan(q["t3"],28,"geige",.24,.35,0); fan(q["t3"],28,"trp",.2,.3,-12); fan(q["t3"],28,"hrn",.24,.1,-12)
    # leise Vorahnung der Trompete schon beim tiefen Blech
    fan(q["t1"].split("|")[0],7-1,"hrn",.2,.4,-12 if nr!="6" else 0,.7)
    x=klangbild(k.done(1.2,.42),True)
    # Steigerung absichern: Zielpegel je Abschnitt, weich verbunden
    N=x.shape[1]; T=np.arange(N)/k.spb/B; e=lambda a,b:float(lufs(x[:,int(a*B*k.spb):int(b*B*k.spb)]))
    mitte=[(0,4,-23.5),(4,8,-21),(8,16,-19),(16,24,-16.8),(24,27,-22),(27,28,-19),(28,40,-14.8)]; xs=[];ys=[]
    for a,b,z in mitte: xs+= [a+.4,b-.4]; ys+=[z-e(a,b)]*2
    x=x*10**(np.interp(T,xs,ys)/20); return limit(x*10**((-16.5-lufs(x))/20),.85),k,B
if __name__=="__main__":
    out=ARG[1]
    for nr in ARG[2:] or S:
        x,k,B=bau(nr); np.save(f"{out}/e{nr}.npy",x.astype("f4")); m=B*k.spb*4; fr=np.fft.rfftfreq(x.shape[1],1/SR); P=np.abs(np.fft.rfft(x.mean(0)))**2
        # Dauerton: leisester Zehntelwert gegen Mittel in 50-ms-Fenstern ab 300 Hz; je tiefer, desto mehr Luft
        y=hp(x.mean(0),300); w=int(.05*SR); E=10*np.log10((y[:len(y)//w*w].reshape(-1,w)**2).mean(1)+1e-12); 
        print(nr,round(x.shape[1]/SR,1),"s LUFS",round(float(lufs(x)),1),"je 4 Takte",[int(lufs(x[:,int(i*m):int((i+1)*m)])) for i in range(10)],"Tief/Mitte/Hoch",[round(10*np.log10(P[(fr>=a)&(fr<b)].sum()/P.sum()),1) for a,b in((30,150),(150,1500),(1500,9000))],"Luft",round(float(np.percentile(E,15)-np.percentile(E,85)),1),flush=True)
