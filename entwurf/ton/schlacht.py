"""Kampfmusik je Kapitel, dritte Fassung: duestere Schlachtmusik. Frei erfunden.
Kein Dur, keine Fanfaren: Alles kreist eng um den Grundton (Moll mit kleiner Sekunde und Tritonus), Bewegungen fallen,
Trompeten bleiben tief und stossen in leeren Quinten, darunter ein stampfender Schritt aus Trommeln, tiefen Streichern und Blech.
32 Takte: 0-4 Trommeln und tiefe Klavierschlaege, 4-8 tiefe Streicher, 8-12 Hoerner und Posaunen rufen, 12-18 volles Heer,
18-21 Klaviersolo, 21 Wirbel, 22-32 Hoehepunkt. Danach springt die Schleife auf Takt 4.
Aufruf: schlacht.py <Ausgabe> [Nummern]"""
import epos
from epos import *
klang.INST.update(tromp=stoss("brass_d","brass_b",.8,4),tuba=stoss("brass_d","brass_b",.95,3))
klang.DRUM.update(kessel=kurz(klang.DRUM["dumpf"],.32,.5),rollen=kurz(klang.DRUM["dumpft"],.05,.5))
# Toene als Halbtonschritte ueber dem Grundton: 1 kleine Sekunde, 3 kleine Terz, 6 Tritonus, 8 kleine Sexte
S={
"1":dict(name="Das Tal",tonic="E",bpm=92,bar=4, # schwerer Heermarsch
 w="0 0 0 0  0 0 0 1  0 0 1 0  0 -4 0 1 -2 6  0 0 1 6  0 -4 0 1 0 -4 5 6 1 0",
 A="0/1.5 0/.5 7/1 -/1|3/1 1/1 0/1 -/1|1/1.5 1/.5 8/1 -/1|7/1 6/1 3/1 -/1",
 B="12/1.5 10/.5 7/1 -/1|8/1 7/1 3/1 -/1|7/.5 7/.5 7/1 6/1 3/1|1/1 1/.5 1/.5 5/1 -/1|10/1 8/1 5/1 -/1|6/.5 6/.5 6/.5 6/.5 6/1 -/1",
 C="12/1.5 12/.5 10/1 7/1|8/1 7/1 3/1 -/1|7/.5 7/.5 7/1 6/1 3/1|1/.5 1/.5 5/1 8/1 -/1|12/1 10/1 7/1 3/1|8/.5 8/.5 8/1 3/1 -/1|8/1 5/1 12/1 8/1|6/.5 6/.5 12/1 6/1 -/1|13/1 8/1 5/1 1/1|0/.5 0/.5 0/1 -/2",
 schritt="x--xx---x--xx-x-",figur=(0,0,1,0,0,3,1),kessel="x-------x-------",tief="x-----x-x-----x-",roll="----o-o-----o-oo",akz=(0,1.5,2,3.5),
 solo="7/1 6/1 3/1 -/1|8/1.5 7/.5 3/1 -/1|1/1 0/1 -/2"),
"6":dict(name="Die kalte Esse",tonic="D",bpm=84,bar=4, # Hammerwerk: jeder Schlag gleich schwer
 w="0 0 0 0  0 0 0 0  0 1 0 6  0 0 1 1 -4 6  0 1 0 6  0 0 1 0 -4 -4 -2 1 6 0",
 A="0/1 0/1 0/1 1/1|1/1 -/1 5/1 1/1|0/1 0/1 3/1 0/1|6/1 -/1 6/.5 6/.5 1/1",
 B="7/1 7/1 7/1 8/1|7/1 -/1 3/1 0/1|8/1 8/1 5/1 1/1|1/1 -/1 5/.5 5/.5 1/1|8/1 8/1 3/1 -4/1|6/1 6/1 1/1 -/1",
 C="12/1 12/1 12/1 13/1|12/1 -/1 7/1 3/1|13/1 13/1 8/1 5/1|7/1 -/1 3/.5 3/.5 0/1|8/1 8/1 8/1 7/1|3/1 -/1 8/1 3/1|10/1 10/1 5/1 1/1|8/1 -/1 5/1 1/1|6/1 6/1 12/1 6/1|0/1 0/1 0/1 -/1",
 schritt="x-x-x-x-x-x-xxx-",figur=(0,0,0,1,0,0,6,3),kessel="x---x---x---x---",tief="x---x---x---x-x-",roll="--o---o---o---oo",akz=(0,1,2,3),
 solo="0/1 7/1 6/1 -/1|1/1 8/1 7/1 -/1|3/1 1/1 -/2"),
"8":dict(name="Der vergessene Turm",tonic="B",bpm=100,bar=5, # hinkender Fuenfer, Tritonus
 w="0 0 0 0  0 0 1 0  0 1 0 6  0 0 1 6 -4 1  0 1 0 6  0 1 0 6 -4 -4 3 1 6 0",
 A="0/1.5 6/.5 3/1 -/2|1/1 -/2 8/1 1/1|0/1.5 6/.5 3/1 -/2|6/1 -/2 0/1 6/1",
 B="7/1.5 6/.5 3/1 -/1 0/1|6/1 3/1 0/1 -/2|8/1.5 5/.5 1/1 -/1 1/1|6/.5 6/.5 6/1 0/1 -/2|8/1.5 7/.5 3/1 -/2|1/.5 1/.5 1/1 8/1 -/2",
 C="12/1.5 10/.5 6/1 -/1 3/1|8/1 5/1 1/1 -/2|12/1.5 7/.5 6/1 -/1 3/1|6/.5 6/.5 12/1 6/1 -/2|11/1.5 8/.5 3/1 -/1 -1/1|8/1 3/1 3/1 -/2|10/1.5 6/.5 3/1 -/1 6/1|13/1 8/1 5/1 1/1 -/1|12/.5 12/.5 12/1 6/1 0/1 -/1|0/.5 0/.5 0/1 -/3",
 schritt="x--x--x---x--x--x-x-",figur=(0,6,0,1,0,3),kessel="x-----------x-------",tief="x-----x-----x---x---",roll="---o--o--o----o-o-oo",akz=(0,1.5,3,4),
 solo="0/1.5 6/1.5 -/2|7/1.5 6/.5 3/1 -/2|1/1 0/1 -/3"),
}
def bau(nr):
    q=S[nr]; W=[int(z) for z in q["w"].split()]; B=q["bar"]; k=Song(32*B,q["bpm"]); klang.RNG=np.random.default_rng(int(nr)); r=np.random.default_rng(int(nr)); assert len(W)==32
    T0=midi(q["tonic"]+"0")
    while T0<35: T0+=12                                     # tiefer Grundton 35-46
    if T0>42: T0-=0
    def n(inst,m,b,d,g,pan=0,send=.25): k.note(inst,m,b,d,g*r.uniform(.94,1.05),pan,send)
    def t(dr,pat,b,g,pan=0,send=.3): assert len(pat)==4*B,(pat,B); k.beat(dr,pat,b,.25,g,pan,send,bar=B)
    def ruf(text,start,lagen,luft=.6):
        for i,x in enumerate(text.split("|")):
            z=0
            for tok in x.split():
                a,d=tok.split("/"); d=float(d)
                if a!="-":
                    for inst,sh,g,pan in lagen: n(inst,T0+int(a)+sh,(start+i)*B+z,min(d*luft,.8),g*(1.12 if z==0 else 1),pan,.35)
                z+=d
            assert abs(z-B)<1e-6,(nr,start,i+1,x,z)
    wirbel="."*(4*B-8)+"..ooooxx"; f=0
    for i,w in enumerate(W):
        b=i*B; g=T0+w; g=g if g>=35 else g+12; st=0 if i<4 else 1 if i<8 else 2 if i<12 else 3 if i<18 else 4 if i<21 else 5 if i==21 else 6
        ende=i in(11,17,31)
        # Trommeln: schwer auf den Zaehlzeiten, Wirbel nur als Drohung am Taktende
        if st!=4: t("kessel",q["kessel"] if st in(0,1) else q["tief"],b,{0:.6,1:.6,2:.66,3:.8,5:.5,6:.95}[st],0,.35)
        if st in(3,6): t("dumpfh",q["kessel"],b,.4 if st==3 else .5,-.25,.3); t("taikolo",q["kessel"],b,.45 if st==3 else .6,.15,.25)
        if st not in(4,5) and i>0: t("rollen",q["roll"],b,{0:.22,1:.26,2:.32,3:.42,6:.52}[st],(.4,-.4)[i%2],.35)
        if st==5 or ende: t("rollen",wirbel,b,.6,-.2,.35); t("hart",wirbel,b,.5,.25,.3)
        if nr=="6" and st!=4: t("amboss","----x-------x---" if st>1 else "------------x---",b,{0:.3,1:.3,2:.35,3:.45,5:.3,6:.55}[st],.4,.5)
        if nr=="8" and st in(1,2,3,6): t("tick","x-----x-----x---x---",b,.5,.5,.6)
        # Der Schritt: tiefe Streicher kurz und hart, kreisen halbtonweise um den Grundton
        if st in(1,2,3,5,6):
            for j,c in enumerate(q["schritt"]):
                if c=="-": continue
                a=q["figur"][f%len(q["figur"])]; f+=1; v={1:.3,2:.3,3:.34,5:.24,6:.4}[st]
                n("spicc",g+12+a,b+j*.25,.2,v,-.35,.15); n("spicc",g+a,b+j*.25,.2,v*.9,.3,.1)
                if st>=3: n("spicc",g+24+a,b+j*.25,.18,v*.55,.45,.2)
        # Tiefes Blech in leeren Quinten
        if st in(2,3,6):
            for j,a in enumerate(q["akz"]):
                if ende and a>B-2.1 or st==2 and j%2: continue
                v={2:.3,3:.32,6:.42}[st]*(1.15 if j==0 else 1)
                n("tuba",g,b+a,.6,v,0,.25); n("pos",g+12,b+a,.55,v*.8,-.3,.25); n("pos",g+19,b+a,.5,v*.5,.3,.25); n("wucht",g,b+a,.4,.22,0,.03)
        # Hohe Streicher: Reibung aus zwei Halbtoenen, abwaerts rutschend, nur am Taktende
        if st in(2,3,6) and i%2 and not ende:
            for j in range(6):
                m=T0+36+(8,7,7,6,6,3)[j]; v={2:.1,3:.14,6:.2}[st]; n("geige",m,b+B-1.5+j*.25,.12,v,-.5,.35); n("geige",m-1,b+B-1.5+j*.25,.12,v*.8,.5,.35)
        # Klavier: dumpfe Oktaven wie eine Glocke
        if st in(0,1) and i%2==0: [n("klavier",T0+o+w,b,1,v,-.2,.6) for o,v in((0,.55),(12,.4),(13,.16))]
        if st==0 and i%2: n("klavier",T0+36+(1 if i==1 else 6),b+2,1,.2,.3,.8)
        if st==6 and i%2==0: n("klavier",T0+w+(12 if T0+w<30 else 0),b,1,.5,-.2,.3)
        # Maennerrufe auf die Eins
        if st==6 and not ende: n("ruf",g+12,b,.2,.36,0,.5); n("ruf",g+19,b,.2,.18,.2,.5)
        if st==6 and i>=28: n("ruf",g+12,b+B/2 if B==4 else b+3,.2,.34,0,.5)
        if i in(12,22,26,30): k.beat("crash","x",b,1,.3 if i==12 else .4,-.3,.4)
    ruf(q["A"],8,[("hrn",12,.36,-.2),("pos",12,.24,.25)])
    ruf(q["B"],12,[("tromp",12,.3,-.15),("tromp",19 if nr!="8" else 18,.15,.3),("pos",0,.24,.1)])
    ruf(q["C"],22,[("tromp",12,.38,-.15),("tromp",7,.22,.3),("hrn",12,.3,.1),("pos",0,.34,0)])
    # Solo: langsam, tief, viel Stille; linke Hand nur leere Quinten
    ruf(q["solo"],18,[("klavier",24,.5,.1),("klavier",12,.3,-.1)],1)
    for i in(18,19,20):
        for o,v in((0,.42),(7,.2),(12,.24)): n("klavier",T0+(0,-4 if T0>38 else 0,1)[i-18]+o,i*B,1,v,-.3,.5)
        t("kessel","x"+"-"*(4*B-1),i*B,.2,0,.6)
    x=klangbild(k.done(1.5,.5),True); x=x-.35*hp(x,2600)      # dunkler als bisher
    N=x.shape[1]; T=np.arange(N)/k.spb/B; e=lambda a,b:float(lufs(x[:,int(a*B*k.spb):int(b*B*k.spb)])); xs=[];ys=[]
    for a,b,z in((0,4,-23),(4,8,-20.5),(8,12,-18.5),(12,18,-16.3),(18,21,-22),(21,22,-18.5),(22,32,-14.3)): xs+=[a+.3,b-.3]; ys+=[z-e(a,b)]*2
    x=x*10**(np.interp(T,xs,ys)/20); return limit(x*10**((-16.5-lufs(x))/20),.85),k,B
if __name__=="__main__":
    out=ARG[1]
    for nr in ARG[2:] or S:
        x,k,B=bau(nr); np.save(f"{out}/e{nr}.npy",x.astype("f4")); m=B*k.spb*2; fr=np.fft.rfftfreq(x.shape[1],1/SR); P=np.abs(np.fft.rfft(x.mean(0)))**2
        # Tongeschlecht: Kraft der kleinen gegen die grosse Terz, kleine gegen grosse Sekunde (dB, positiv = duester)
        T0=midi(S[nr]["tonic"]+"0"); pc=np.zeros(12); ok=(fr>150)&(fr<2000); np.add.at(pc,(np.round(12*np.log2(fr[ok]/440)+69).astype(int)-T0)%12,P[ok]); d=lambda a,b:round(10*np.log10(pc[a]/pc[b]),1)
        z=lambda a,b:round(float(10*np.log10(P[(fr>=a)&(fr<b)].sum()/P.sum())),1)
        print(nr,round(x.shape[1]/SR,1),"s je 2 Takte",[int(lufs(x[:,int(i*m):int((i+1)*m)])) for i in range(16)],"Tief/Mitte/Hoch",z(30,150),z(150,1500),z(1500,9000),"Terz",d(3,4),"Sekunde",d(1,2),"Schwerpunkt",int((P*fr).sum()/P.sum()),flush=True)
