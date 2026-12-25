"""Titelmusik "Schwur im Dunkeln" als Orchester: gleiche Melodie, Akkorde und Laenge wie titel5, aber wenige leise Trommeln,
schlanker Bass, singende Streicher und Holzblaeser und in der Mitte ein Klaviersolo. Kein Klangteppich:
Begleitung nur aus gezupften und angestrichenen Einzeltoenen. Aufruf: titel_orchester.py <Ausgabe>"""
import epos, titel5, klang
from epos import *
from titel5 import M1, C1, P1, grow, drum, oarp, bass
from kapitel import ton as leiter

def gesang(stoff,schweb,an,ab,hell=1.):
    """gestrichene oder geblasene Gruppe, die auf jedem Ton neu ansetzt und danach zuruecksinkt"""
    def g(f,on,v):
        on=min(on,2.2); n=int((on+.22)*SR); t=np.arange(n)/SR; e=np.clip(t/an,0,1)*(.32+.68*np.exp(-np.clip(t-an,0,None)/ab))*np.clip((on+.2-t)/.2,0,1)
        x=sum(osc(stoff,np.full(n,f*c)*(1+schweb*np.clip(t/.4-.3,0,1)*np.sin(2*np.pi*5.3*t+i*1.7)),i*.29) for i,c in enumerate((.9965,.999,1.0015,1.004)))*e
        return lp(x,min(9000,f*9*hell+900))*.6
    return g
klang.INST.update(geigen=gesang("string",.0045,.07,.8,1.2),celli=gesang("string",.004,.08,.8,.9))
def orch(intro=False):
    k=Song(168,72)
    if intro: # leiser Puls: ein Fell, tiefe Zupftoene, Harfe
        drum(k,"dumpf","x-------o-------",0,2,.15,.17,0,.7)
        for i in range(2):
            for j,m in enumerate("C3 G3 Eb3 G3".split()): k.note("pizz",midi(m),i*4+j,.6,.3,-.2,.5)
            for j,m in enumerate(("G4 C5","G4 D5")[i].split()): k.note("harp",midi(m),i*4+2+j,1,.16,.35,.7)
        return k
    def akk(a,b,inst,muster,g0,g1,lo,step=.5,pan=.45,send=.4,dauer=.3):
        for i in range(a,b):
            L=leiter(P1[i],lo); g=g0+(g1-g0)*(i-a)/max(b-a-1,1)
            for j,c in enumerate(muster):
                if c!="-": k.note(inst,L[int(c)],i*4+j*step,dauer,g*(1.15 if j==0 else 1),pan*(-1 if j%2 else 1),send)
    # Trommeln nur als ferner Herzschlag, im Schluss Pauken mit den Akkorden
    drum(k,"dumpf","x-------o-------",3,12,.13,.18,0,.65); drum(k,"dumpf","x-------x-------",12,14,.22,.24,0,.5)
    drum(k,"dumpf","x-------o-------",21,23,.16,.2,0,.5); drum(k,"dumpf","x-------x---o---",23,27,.26,.3,0,.45); drum(k,"dumpf","x---------------",27,30,.15,.12,0,.7)
    drum(k,"snare","--------------..",23,27,.1,.14,-.2,.5)
    for t0 in(11.5,22.5): k.beat("dumpft","....oooo",t0*4,.25,.16,.2,.5)
    for i in(12,23): k.beat("swell","x",i*4-1.8,4,.28,.2,.5); k.beat("crash","x",i*4,4,.18 if i==12 else .3,-.3,.6)
    # Melodie wandert durch das Orchester
    grow(k,"celli",M1,3,9,.3,.36,-.25,.5,leg=.85); grow(k,"flute",M1,6,9,.07,.09,.3,.7,12,.75)
    grow(k,"hrn",M1,9,12,.3,.34,-.2,.55,leg=.8); grow(k,"celli",M1,9,15,.24,.3,.3,.45,leg=.85); grow(k,"geigen",M1,10,15,.2,.3,-.4,.5,12,.85); grow(k,"trp",M1,12,14,.24,.28,.15,.5,leg=.7)
    # Klaviersolo, Takte 15 bis 20: nur Klavier, spaeter ein Cello
    grow(k,"klavier",M1,16,21,.6,.62,.1,.55,12,1); grow(k,"klavier",M1,18,21,.26,.3,.2,.55,24,1)
    akk(15,20,"klavier","02343234",.22,.27,43,pan=.25,send=.5,dauer=1); akk(20,21,"klavier","0234----",.25,.2,43,pan=.25,dauer=1)
    for i in range(15,21): k.note("klavier",leiter(P1[i],31)[0],i*4,1,.3,-.3,.5)
    for j,m in enumerate("G5 C6 Bb5 G5".split()): k.note("klavier",midi(m),60+j*.75,1,.34,.2,.6)
    grow(k,"celli",C1,18,21,.14,.2,-.35,.55,leg=.8)
    # Das Orchester kommt zurueck
    grow(k,"geigen",M1,20,27,.26,.42,-.35,.5,12,.88); grow(k,"celli",M1,21,27,.24,.34,.3,.45,leg=.85); grow(k,"hrn",C1,20,27,.22,.36,.35,.5,leg=.8); grow(k,"flute",M1,20,24,.08,.1,.4,.6,12,.8)
    grow(k,"trp",M1,23,27,.38,.46,.1,.5,leg=.75); grow(k,"pos",M1,23,27,.2,.26,-.35,.4,-12,.7); grow(k,"geigen",M1,24,27,.16,.22,.5,.5,24,.85)
    # Ausklang: Klavier und Cello
    grow(k,"klavier",M1,27,30,.6,.45,.1,.6,0,1); grow(k,"celli",M1,27,29,.24,.16,-.3,.6,leg=.8); akk(27,30,"harp","0234----",.2,.12,48,send=.7,dauer=1)
    # Begleitung: Harfe, Zupfbaesse, kurze Streicher
    akk(3,9,"harp","0-4-2-3-",.13,.18,48,send=.6,dauer=1); akk(9,14,"harp","02432342",.16,.16,55,send=.5,dauer=1); akk(20,27,"harp","0234543202345432",.12,.17,55,.25,send=.5,dauer=.6)
    akk(6,12,"pizz","0---2---",.24,.3,36,pan=.1); akk(12,14,"spicc","0-020-02",.24,.27,43); akk(9,12,"spicc","--2--3-2",.1,.14,55)
    akk(20,23,"spicc","0-020-02",.18,.24,43); akk(23,27,"spicc","0020020200200232",.24,.3,43,.25); akk(23,27,"spicc","2342234223422342",.12,.17,67,.25,.55)
    akk(12,14,"pizz","0---0---",.34,.36,36,pan=.1); akk(20,23,"pizz","0---2---",.28,.32,36,pan=.1); akk(23,27,"tuba","0---0-0-",.15,.19,36,pan=.0,dauer=.4); akk(23,27,"hrn","2-----3-",.13,.17,55,dauer=.45)
    return k
klang.INST["tuba"]=stoss("brass_d","brass_b",.95,3); titel5.orch1=orch
fertig=klang.Song.done
def done(s,sec=1.4,wet=1.,echo=0,etime=.75):
    x=fertig(s,2.2,.8); fr=np.fft.rfftfreq(x.shape[1],1/SR); return np.fft.irfft(np.fft.rfft(x)*(.62+.38/(1+(130/np.maximum(fr,1))**4))*(1+.35/(1+(1800/np.maximum(fr,1))**2)),x.shape[1]) # Bass zuruecknehmen
klang.Song.done=done
if __name__=="__main__":
    x=titel5.render("a"); np.save(ARG[1]+"/titel_orchester.npy",x.astype("f4")); fr=np.fft.rfftfreq(x.shape[1],1/SR); P=np.abs(np.fft.rfft(x.mean(0)))**2; z=lambda a,b:round(float(10*np.log10(P[(fr>=a)&(fr<b)].sum()/P.sum())),1)
    print(x.shape[1]/SR,round(float(lufs(x)),1),"je 5 s",[int(lufs(x[:,i*5*SR:(i+1)*5*SR])) for i in range(22)],"unter 150 Hz",z(20,150),"150-1500",z(150,1500),"hoch",z(1500,9000))
