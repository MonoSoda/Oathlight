"""Musik je Kapitel: ruhige Fassung und Kampf, beide gleich lang, mit derselben Melodie im selben Takt.
So kann das Spiel jederzeit ueberblenden. Der Kampf zaehlt in halben Schlaegen und wirkt doppelt so schnell.
Ueberall steckt das Motiv des Eids: Stufe 1 5 4 2 3. Frei erfunden.   Aufruf: kapitel.py <Ausgabe> [Nummern]"""
import sys
import klang, still9, glut_kampf_teile as gk
from klang import *

# --- eigene Klaenge
def amboss(v=1):
    """Hammer auf Eisen, auf D gestimmt, mit langem Nachklang"""
    n=int(1.5*SR); t=np.arange(n)/SR
    return fade(sum(a*np.sin(2*np.pi*f*t+f)*dec(n,d) for a,f,d in((.8,1174.7,.3),(.6,1760,.22),(.5,2794,.13),(.35,4310,.07),(.2,6120,.03)))+nz(n,2500,9000)*dec(n,.006)*.25,.0006,.2)*.24
def leier(f,on,v):
    """Alte Spieluhr, deren Feder nachlaesst: Die Tonhoehe schwankt langsam"""
    n=int(3.*SR); t=np.arange(n)/SR; p=2*np.pi*np.cumsum(f*(1+.0065*np.sin(2*np.pi*.55*t+f)-.006*t/3))/SR
    return fade(sum(a*np.sin(p*r)*np.exp(-t/d) for a,r,d in((1,1,.95),(.5,1.009,.8),(.25,3.93,.2),(.12,9.2,.05)))*np.clip(t/.004,0,1)*.36,.002,.3)
def drehleier(f,on,v):
    e=adsr(on,.05,.3,.85,.12); n=len(e); fr=vib(f,n,.007,4.1,.1); return (osc("reed",fr)*.7+osc("string",fr*1.004)*.45)*e*(1+.15*np.sin(2*np.pi*8*np.arange(n)/SR))
def chor(f,on,v):
    """Tiefer Maennerchor: fuenf Stimmen, jede etwas daneben"""
    e=adsr(on,.22,.6,.85,.6); n=len(e); r=np.random.default_rng(int(f*10)); x=np.zeros(n)
    for i in range(5): x+=osc("oh" if i%2 else "ah",vib(f*(1+r.normal(0,.0035)),n,.005,4.3+.5*i,.3),r.random())
    return (x*.42+nz(n,400,1800)*.012)*e
def wind(f,on,v):
    n=int(on*SR); t=np.arange(n)/n; return nz(n,f*.85,f*1.18)*np.sin(np.pi*t)**2*.14
klang.INST.update(leier=leier,drehleier=drehleier,chor=chor,wind=wind)
klang.DRUM.update(amboss=amboss,gross=gk.d_gross)
klang.INST["wucht"]=gk.wucht

T3={"":(0,4,7),"m":(0,3,7),"7":(0,4,7)}
def ton(c,lo):
    """Akkordtoene als aufsteigende Leiter ab der Tonhoehe lo"""
    m=re.fullmatch(r"([A-G][#b]?)(.*)",c); g=midi(m[1]+"1"); steps=[g+q+12*o for o in range(7) for q in T3[m[2]]]
    out=[s for s in steps if s>=lo]; return out
def grund(c,lo):
    g=midi(re.match(r"[A-G][#b]?",c)[0]+"0")
    while g<lo: g+=12
    return g
class Stueck:
    def __init__(s,chords,bar,bpm,seed):
        s.c=chords.split(); s.bar=bar; s.k=Song(len(s.c)*bar,bpm); s.r=np.random.default_rng(seed); klang.RNG=np.random.default_rng(seed)
    def n(s,inst,m,b,d,g,pan=0,send=.4,vel=.5,frei=0.):
        s.k.note(inst,m,b+s.r.normal(0,frei),d,g*s.r.uniform(.9,1.05),pan,send,vel)
    def mel(s,text,inst,g,takt=0,pan=0,send=.45,sh=0,leg=1.,frei=.0,ab=0,bis=999):
        """Melodie taktweise mit |, prueft die Taktlaenge"""
        for i,t in enumerate(text.split("|")):
            c=0
            for q in t.split():
                a,d=q.split("/"); d=float(d)
                if a!="-" and ab<=i<bis: s.n(inst,midi(a)+sh,(takt+i)*s.bar+c,d*leg,g*(1.05 if c==0 else .95),pan,send,.55,frei)
                c+=d
            assert abs(c-s.bar)<1e-6,(i+1,t,c)

# --- Kapitel 1, Das Tal am Grauen Fluss: Lauten im Dreiertakt, warm
C1="G C G D Em C F D  C G Am Em C G F D  G C G D Em C D G  Em D C G Am Em F D  G C F D"
M1=("G4/1 D5/2 | C5/1.5 A4/.5 B4/1 | B4/2 G4/1 | A4/3 | B4/1 G5/2 | E5/1.5 D5/.5 C5/1 | A4/1 C5/1 A4/1 | A4/2 -/1 |"
    "E5/2 D5/1 | B4/2 D5/1 | C5/1.5 B4/.5 A4/1 | G4/3 | E5/1 G5/2 | D5/2 B4/1 | C5/1 A4/1 F4/1 | F#4/1 A4/2 |"
    "G4/1 D5/2 | C5/1.5 A4/.5 B4/1 | B4/2 G4/1 | A4/3 | B4/1 G5/2 | E5/1.5 D5/.5 C5/1 | D5/1 C5/1 A4/1 | G4/3 |"
    "E5/1 B5/2 | A5/1.5 F#5/.5 G5/1 | E5/2 G5/1 | D5/3 | C5/1 E5/2 | B4/2 G4/1 | A4/1 C5/1 F5/1 | E5/1 D5/2 | -/3 | -/3 | -/3 | -/3")
def k1(kampf):
    s=Stueck(C1,3,69,3); k=s.k
    for t,c in enumerate(s.c):
        b=t*3; part=t//8; L=ton(c,50); g=grund(c,38)
        if not kampf:
            for i,q in enumerate((0,2,3,4,3,2) if part!=1 else (0,1,3,2,4,3)):
                if part==4 and i in(1,3): continue
                s.n("lute",L[q],b+i*.5,1,(.13 if i==0 else .085)*(.8 if part==3 else 1),(-.35,.3,-.1,.35,.0,-.3)[i],.45,.5,.012)
            s.n("pizz",g,b,1,.2,0,.3); 
            if t%2: s.n("pizz",g+7,b+2,1,.1,.1,.3)
            if part in(1,3): [s.n("atem",m,b,3.6,.032,p,.5) for m,p in((L[2],-.5),(L[4],.5))]
            if t%8==7: s.n("uhr",L[6]+12,b+1.5,1,.035,.4,.7)
        else:
            stop=t in(7,15,23,31)
            for i in range(12): # Sechzehntel aus Laute und kurzen Streichern
                if stop and i>9: break
                q=(0,2,1,3,2,4,0,2,1,3,4,2)[i]
                s.n("lute",L[q],b+i*.25,.3,.115*(1.25 if i%3==0 else .8),(-.45,.45)[i%2],.2)
                if i%3==0 or (part in(1,3) and i%3==2): s.n("spicc",g+12,b+i*.25,.2,.27 if i%6==0 else .19,.1,.15)
            for q in(0,1.5): s.n("wucht",g,b+q,1.1,.2,0,.04); s.n("bass",g,b+q,1.1,.2,0,.05)
            k.beat("frame","x-oo.o x-ooxo" if not stop else "x-oo.o xxxxxx",b,.25,.34,-.2,.2,bar=3)
            k.beat("taikolo","x--o--" if part!=3 else "x-ox-o",b,.5,.3,0,.15,bar=3)
            k.beat("shake",".-o"*4,b,.25,.35,.4,.1,bar=3)
            if part in(1,2,3): k.beat("taiko","---x--",b,.5,.18,.25,.2,bar=3)
            if part==4: # letzte vier Takte: Hornruf mit dem Motiv, treibt zurueck an den Anfang
                s.n("horn",L[2]+12 if L[2]<60 else L[2],b,2.6,.16,0,.4)
    if not kampf:
        s.mel(M1,"lute",.25,0,.05,.5,0,1.4,.008,0,24); s.mel(M1,"flute",.1,0,.15,.7,0,1.,.01,24,32); s.mel(M1,"flute",.05,0,-.25,.75,0,1.,.01,8,16)
        return s,(1.8,.75,.1,1.5),-22
    s.mel(M1,"horn",.29,0,-.1,.35,-12,.95,0,0,24); s.mel(M1,"horn",.2,0,-.1,.35,-12,.95,0,24,32); s.mel(M1,"drehleier",.15,0,.3,.3,0,.95,0,0,32); s.mel(M1,"strings",.12,0,.1,.4,0,.98,0,16,32)
    for t in(0,8,16,24): k.beat("crash","x",t*3,1,.22)
    # schnelle Fiedel: das Motiv als kurzer Ruf in den langen Toenen
    for b,l in((9,"D5 A5 G5 E5 F#5"),(21,"A5 D5 A5 C6 A5"),(33,"E5 B5 A5 F#5 G5"),(45,"D5 A5 G5 E5 F#5"),(57,"D5 A5 G5 E5 F#5"),(69,"G5 D6 C6 A5 B5"),(81,"G5 D6 C6 A5 B5"),(99,"C5 G5 F5 D5 E5"),(105,"D5 A5 G5 E5 F#5")):
        for i,m in enumerate(l.split()): s.n("drehleier",midi(m),b+1+(0,.25,.75,1,1.25)[i],(.25,.5,.25,.25,.7)[i],.11,.35,.3)
    return s,(1.2,.7,.08,.75),-18

# --- Kapitel 6, Die kalte Esse: Amboss, Maennerchor, tiefe Glut
C6="Dm Eb Dm C Bb Gm Eb A  Gm Dm Bb F Gm Eb C A  Dm Eb Dm Gm Bb C Dm Dm"
M6=("D3/2 A3/2 | G3/1.5 Eb3/.5 F3/2 | D3/4 | E3/1 G3/1 C4/2 | D4/3 C4/1 | Bb3/2 G3/2 | G3/1 Bb3/1 G3/2 | A3/3 -/1 |"
    "Bb3/2 D4/2 | A3/3 F3/1 | D4/2 F4/2 | C4/3 A3/1 | Bb3/1 D4/1 G4/2 | G4/1.5 F4/.5 Eb4/2 | E4/2 C4/2 | C#4/3 -/1 |"
    "D3/2 A3/2 | G3/1.5 Eb3/.5 F3/2 | D3/2 F3/2 | G3/2 Bb3/2 | D4/2 Bb3/2 | C4/2 G3/1 E3/1 | D3/4 | -/4")
def k6(kampf):
    s=Stueck(C6,4,56,6); k=s.k
    for t,c in enumerate(s.c):
        b=t*4; part=t//8; L=ton(c,50); g=grund(c,33)
        if not kampf:
            s.n("filz",g+12,b,4,.16,-.1,.5,.35,.01); s.n("filz",L[1],b+.08,3.5,.08,.15,.5,.3,.01)
            if t%2==0: [s.n("atem",m,b,7.4,.034,p,.5) for m,p in((g+12,-.4),(g+19,.4))]
            if t%2==1: k.beat("amboss","x" if t%4==1 else ".",b+2,1,.2,.45,.9) # irgendwo schlaegt noch einer
            if t%8==5: k.beat("amboss","o.",b+3,.5,.15,-.5,.9)
            for i,q in enumerate((4,3,5,4)): # Funken
                if (t+i)%3: s.n("zupf",L[q],b+.5+i,.6,.065,(-.5,.5,-.2,.3)[i],.6,.5,.015)
        else:
            stop=t in(7,15,23)
            for i in range(16):
                if stop and i>12: break
                w=(1,0,0,1,0,0,1,0,1,0,0,1,0,1,1,0)[i]
                s.n("spicc",(g+12) if w else (g+19 if i%4==2 else g+12),b+i*.25,.2,.32 if w else .13,(-.2,.2)[i%2],.12)
            for q,l in((0,.7),(.75,.7),(1.5,.45),(2,.7),(2.75,.45),(3.25,.6)):
                if stop and q>2.9: continue
                s.n("wucht",g,b+q,l,.27,0,.04)
            k.beat("amboss","--x-..x---x-..x-" if not stop else "--x-..x---x-xxxx",b,.25,.34,.3,.3)
            k.beat("amboss","-------.--------",b,.25,.28,-.5,.4)
            k.beat("gross","x---x-o-" if not stop else "x---x---",b,.5,.42,0,.1)
            k.beat("taikolo","x--o--o-x--o-o--",b,.25,.3,-.1,.15)
            k.beat("taiko","----x-------x---" if not stop else "----x---x-xxxxxx",b,.25,.27,.15,.2)
            if part==1: [s.n("low",m,b,3.8,.09,p,.3) for m,p in((L[1],-.4),(L[2],.4))]
    if not kampf:
        s.mel(M6,"chor",.17,0,0,.75,0,1.,.0,0,8); s.mel(M6,"horn",.1,0,.15,.8,0,1.,0,8,16); s.mel(M6,"chor",.17,0,0,.75,0,1.,0,16,24)
        s.mel(M6,"chor",.07,0,-.3,.8,-12,1.,0,12,16)
        return s,(3.4,.95,.12,1.5),-22
    s.mel(M6,"chor",.3,0,-.1,.4,0,.97); s.mel(M6,"horn",.22,0,.2,.35,0,.95,0,8,24); s.mel(M6,"trumpet",.13,0,.3,.35,12,.92,0,16,24); s.mel(M6,"strings",.13,0,-.3,.4,12,.97,0,8,16)
    for t in(0,8,16): k.beat("crash","x",t*4,1,.25)
    for t in(3,7,11,15,19,22): # Antwort der Blaeser: das Motiv gehaemmert
        for i,m in enumerate({"A":"A3 E4 D4 Bb3 C#4","C":"C4 G4 F4 D4 E4","F":"F4 C5 Bb4 G4 A4","Gm":"G4 D5 C5 A4 Bb4","Dm":"D4 A4 G4 Eb4 F4"}[s.c[t]].split()): s.n("trumpet",midi(m),t*4+2+(0,.25,.75,1.,1.25)[i],(.2,.45,.2,.2,.6)[i],.17,.3,.3)
    return s,(1.6,.75,.08,.75),-18

# --- Kapitel 8, Der vergessene Turm: Fuenfertakt, eine Spieluhr, die nicht mehr richtig geht
C8="Bm C Bm F Em C Gm F#  Bm G Em C Gm Bm C F#  Bm C Bm Bm"
M8=("B4/1 F#5/1.5 E5/.5 C5/1 -/1 | D5/3 -/2 | F#5/1 G5/1 F#5/1 D5/2 | C5/2 A4/3 | B4/1 E5/1.5 D5/.5 B4/2 | G4/2 -/1 E5/2 | D5/1 Bb4/1 G4/3 | A#4/3 -/2 |"
    "-/5 | D5/1 B4/1 G4/3 | E5/1 G5/1 F#5/1 E5/2 | C5/3 -/2 | Bb4/1 D5/1.5 C5/.5 Bb4/2 | F#4/3 -/2 | E5/1 C5/1 G4/3 | F#4/1 A#4/1 C#5/3 |"
    "B4/1 F#5/1.5 E5/.5 C5/1 -/1 | D5/3 -/2 | B4/5 | -/5")
def k8(kampf):
    s=Stueck(C8,5,60,8); k=s.k
    for t,c in enumerate(s.c):
        b=t*5; part=t//8; L=ton(c,47); g=grund(c,35)
        if not kampf:
            s.n("filz",g,b,4.5,.17,-.1,.6,.3,.01)
            if t%3!=1: s.n("filz",L[2],b+3,2,.075,.2,.6,.25,.02)
            if t%4==0: s.n("wind",(75,71,78,73,76)[t//4],b,17,.3,(-.6,.6)[t//4%2],.5)
            if t%2: [s.n("atem",m,b,5.5,.03,p,.6) for m,p in((L[1],-.5),(L[3],.5))]
            if t%4==2: s.n("uhr",L[5]+13,b+4.3,1,.025,.7,.9) # ein Ton, der nicht dazugehoert
            k.beat("tick","x----" if t%2 else "--.--",b,1,.045,-.5,.8,bar=5)
        else:
            stop=t in(7,15,19)
            for i in range(20): # 3+3+2+2, doppelt so schnell gezaehlt
                if stop and i>=14: break
                a=i in(0,3,6,8,10,13,16,18)
                s.n("spicc",(L[0] if a else L[(1,2)[i%2]]),b+i*.25,.2,.27 if a else .12,(-.35,.35)[i%2],.15)
            for q,l in((0,.7),(1.5,.45),(2.5,.7),(4,.45)):
                if stop and q>3: continue
                s.n("wucht",g,b+q,l,.25,0,.04)
            k.beat("tick","x..x..x.x.x..x..x.x." if not stop else "x..x..x.x.x..x------",b,.25,.4,.5,.25,bar=5)
            k.beat("timpg" if t%2 else "timp","x-----o---x-----oo--" if not stop else "x-----o---x---------",b,.25,.3,0,.2,bar=5)
            k.beat("taikolo","x--o--x-o-x--o--x-o-" if not stop else "x--o--x-o-x--o------",b,.25,.27,-.1,.12,bar=5)
            if part and not stop: k.beat("snare","----------------..oo",b,.25,.2,.2,.2,bar=5)
            if t%4==3: k.beat("swell","x",b+(3.5 if stop else 3.4),1,.35)
            if part!=0: [s.n("oh",m,b,4.6,.07,p,.5) for m,p in((L[1],-.5),(L[2]+0,.5))]
    if not kampf:
        s.mel(M8,"leier",.17,0,.2,.8,12,1.,.015); s.mel(M8,"filz",.09,0,-.2,.6,0,1.,.02,8,16)
        return s,(4.2,1.05,.15,1.5),-23
    s.mel(M8,"drehleier",.2,0,.1,.3,0,.95); s.mel(M8,"leier",.13,0,-.3,.5,12); s.mel(M8,"low",.2,0,-.2,.3,-12,.95,0,8,20); s.mel(M8,"trumpet",.1,0,.2,.35,0,.9,0,8,16)
    for t in(8,1,12,17): # in den Pausen lacht jemand leise: Motiv rueckwaerts und zu schnell
        for i,m in enumerate("D6 C6 E6 F#6 B5".split()): s.n("pizz",midi(m),t*5+3+i*.25,.2,.16,.5-.25*i,.4)
    return s,(2.,.8,.1,.75),-18

def klangbild(x,kampf):
    """Kampf: weniger Bass, mehr Glanz, damit die Melodie auch aus dem Handylautsprecher kommt"""
    fr=np.fft.rfftfreq(x.shape[1],1/SR); h=1/(1+(36/np.maximum(fr,1))**6)/(1+(fr/(9500 if kampf else 7500))**4)
    if kampf: h=h*(.5+.5/(1+(130/np.maximum(fr,1))**4))*(1+.9/(1+(1300/np.maximum(fr,1))**2))
    return np.fft.irfft(np.fft.rfft(x)*h,x.shape[1])

ALLE={"1":k1,"6":k6,"8":k8}
if __name__=="__main__":
    out=sys.argv[1]
    for nr in sys.argv[2:] or ALLE:
        for kampf in(0,1):
            s,d,ziel=ALLE[nr](kampf); x=s.k.done(*d)
            x=klangbild(x,kampf); fr=np.fft.rfftfreq(x.shape[1],1/SR)
            x=level(x,ziel,.8); np.save(f"{out}/k{nr}{'b' if kampf else 'a'}.npy",x.astype("f4"))
            m=s.bar*4*s.k.spb; P=np.abs(np.fft.rfft(x.mean(0)))**2; band=lambda a,b:round(10*np.log10(P[(fr>=a)&(fr<b)].sum()/P.sum()),1)
            print(nr,"Kampf" if kampf else "ruhig",round(x.shape[1]/SR,1),"s LUFS",round(float(lufs(x)),1),"Spitze",round(float(np.abs(x).max()),2),"je 4 Takte",[int(lufs(x[:,int(i*m):int((i+1)*m)])) for i in range(len(s.c)//4)],"Tief/Mitte/Hoch",band(30,150),band(150,1500),band(1500,9000),"Naht",round(float(np.abs(x[:,0]-x[:,-1]).max()),3),flush=True)
