"""Leise Hintergrundmusik fuer die Missionen: Filzklavier, Spieluhr, kurze Atemzuege von Flaechen, viel Stille.
Kein Dauerton: Jeder Klang schwillt an und verklingt wieder. Frei erfunden. 110,77 s wie zwei Runden mission_a_kampf.
Aufruf: still9.py <Ausgabe> [Nummern]"""
import sys
import klang
from klang import *
OUT=sys.argv[1]; ONLY=sys.argv[2:]; H=np.random.default_rng(5)
def filz(f,on,v):
    """Klavier mit Filz: dunkler Anschlag, lange, natuerlich abklingend"""
    tau=2.6*(220/f)**.45; n=int(min(on+1.6,tau*3.2)*SR); t=np.arange(n)/SR; x=np.zeros(n)
    for h in range(1,14):
        fh=f*h*np.sqrt(1+.00035*h*h)
        if fh>7000: break
        a=np.exp(-h*(1.05-.55*v))/(1+(fh/1700)**2)*(1. if h!=7 else .3)
        for d,g in((-.35,.5),(.4,.5)): x+=a*g*np.sin(2*np.pi*(fh+d*h**.3)*t+h*1.3)*(.72*np.exp(-t/(tau/(1+.42*(h-1))))+.28*np.exp(-t/(tau*.28/h**.3)))
    x*=np.clip(t/.006,0,1); rel=np.clip(1-(t-on-.25)/1.3,0,1)**2; k=lp(nz(n,60,420),400)*np.exp(-t/.022)*.05
    return fade((x*np.where(t>on+.25,rel,1)+k)*1.5,.002,.08)
def uhr(f,on,v):
    n=int(2.6*SR); t=np.arange(n)/SR; return fade(sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t/d) for a,r,d in((1,1,.9),(.28,3.93,.22),(.1,9.2,.06)))*np.clip(t/.004,0,1)*.5,.002,.2)
def atem(f,on,v):
    """Flaeche, die langsam kommt und ganz verschwindet"""
    n=int(on*SR); t=np.arange(n)/n; e=np.sin(np.pi*t**.8)**2; tt=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*c*h*tt+i*1.7+h)*a for i,c in enumerate((.997,1,1.0032)) for h,a in((1,1),(2,.22),(3,.09)))
    return fade(x*e*.3,.01,.05)
def zupf(f,on,v):
    n=int(1.5*SR); t=np.arange(n)/SR; x=sum(np.sin(2*np.pi*f*h*t)*np.exp(-t*(2.4+1.9*h))*a for h,a in((1,1),(2,.42),(3,.2),(4,.1),(5,.05))); return fade(x*np.clip(t/.005,0,1)*.7,.002,.1)
def dreieck(f,on,v):
    """weicher Chipton: Dreieck in 32 Stufen, klingt aus wie gezupft"""
    n=int(min(on+1.2,3.4)*SR); t=np.arange(n)/SR; x=osc("tri",np.full(n,f)); e=np.exp(-t/(1.15*(220/f)**.35)); return fade(lp(np.round(x*16)/16*np.round(e*28)/28,3600)*np.clip(t/.008,0,1)*.62,.002,.06)
def rechteck(f,on,v):
    n=int(1.2*SR); t=np.arange(n)/SR; e=np.round(np.exp(-t/.34)*24)/24; return fade(lp(osc("pulse25",np.full(n,f))*lp(e,60),2200)*np.clip(t/.01,0,1)*.3,.002,.05)
def hauch(f,on,v):
    n=int(on*SR); t=np.arange(n)/n; return fade(lp(osc("tri",np.full(n,f)),1500)*np.round(np.sin(np.pi*t**.8)**2*24)/24*.34,.01,.05)
klang.INST.update(filz=filz,uhr=uhr,atem=atem,zupf=zupf,dreieck=dreieck,rechteck=rechteck,hauch=hauch)
CH=dict(filz=("dreieck",.95),uhr=("rechteck",.7),atem=("hauch",.8),zupf=("rechteck",.95))
def make(nr,v):
    chip=v=="b"; beats=96; k=Song(beats,52)
    def N(inst,n,b,d,g=.2,pan=0.,vel=.5,send=.55):
        if chip: inst,q=CH[inst]; g*=q; send*=.7
        k.note(inst,midi(n) if isinstance(n,str) else n,b+H.normal(0,.012),d,g*H.uniform(.88,1.06),pan,send,vel)
    def mel(b,text,g=.2,inst="filz",pan=.08,sh=0,vel=.5):
        """Note/Abstand zur naechsten; - ist Stille"""
        for q in text.split():
            n,d=q.split("/"); d=float(d)
            if n!="-": N(inst,midi(n)+sh,b,min(d*1.6,4),g,pan,vel)
            b+=d
        return b
    def chord(b,notes,g=.12,roll=.07,d=4,inst="filz",pan=-.15):
        for i,n in enumerate(notes.split()): N(inst,n,b+i*roll,d,g*(1.15 if i==0 else .85),pan+.1*i,.35)
    def br(b,notes,d,g=.05):
        for i,n in enumerate(notes.split()): N("atem",n,b,d,g,(-.6,.5,-.1,.3)[i%4],.5,.8)
    if nr==1: # Erste Spuren: nur ein Klavier, das nachdenkt
        for b,c in((0,"G2 D3 Bb3"),(4,"Eb2 Bb2 G3"),(8,"C3 G3 Eb4"),(12,"D3 A3"),(22,"G2 D3 Bb3"),(26,"Bb2 F3 D4"),(30,"Eb3 G3 D4"),(34,"F3 C4"),
                   (45,"C3 G3 Bb3"),(49,"Eb2 Bb2 G3"),(53,"Bb2 F3 A3"),(57,"D3 F#3 C4"),(68,"G2 D3 Bb3"),(72,"Eb2 Bb2 G3"),(76,"C3 Eb3 G3"),(82,"G2 D3")): chord(b,c)
        mel(1,"D5/1.5 Bb4/1.5 -/1 G4/1 A4/1 Bb4/2 -/1 G5/1.5 F5/.5 Eb5/2 A4/3"); mel(23,"D5/1 G5/2 -/1 F5/1 D5/2 -/1 Bb4/1 C5/1 D5/2 A5/1 G5/3")
        mel(46,"Eb5/1.5 D5/1.5 -/1 Bb4/1 G4/2 -/1 C5/1 D5/1 F5/2 F#5/1.5 A5/2.5",.18); mel(69,"D5/1.5 Bb4/2.5 G4/1 A4/3 Eb4/1.5 F4/1.5 G4/4",.18); mel(84,"D5/2 G5/4",.11)
        for b,n in((16.5,"G6"),(38.5,"D6"),(63,"A5"),(89,"Bb5")): N("uhr",n,b,2,.035,.5)
        br(8,"G4 C5",7,.028); br(30,"D4 G4",8,.03); br(53,"F4 A4",8,.028)
    if nr==2: # Weites Grasland: Klavier und Flaechen, die wie Wolken vorbeiziehen
        P=[(0,"Eb3 Bb3 F4","G4 Bb4 D5"),(8,"Bb2 F3 D4","F4 A4 C5"),(16,"C3 G3 Eb4","G4 Bb4 D5"),(28,"G2 D3 Bb3","F4 Bb4 D5"),(36,"Eb3 Bb3 G4","G4 D5"),(44,"F2 C3 A3","E4 A4 C5"),(58,"C3 G3 Eb4","G4 D5"),(66,"Eb3 Bb3 F4","G4 Bb4 D5"),(74,"Bb2 F3 D4","F4 C5"),(82,"G2 D3 A3","G4 Bb4 D5")]
        for b,c,a in P: chord(b,c,.115,.12); br(b+.5,a,6.2,.034)
        mel(2,"Bb4/1 D5/1 F5/3 -/1 E5/.5 F5/.5 C5/3 A4/2 -/2 D5/1 Eb5/1 G5/4",.17); mel(30,"D5/2 C5/1 Bb4/3 -/2 G4/1 Bb4/1 F5/3 -/1 E5/2 C5/1 A4/4",.17)
        mel(59.5,"G5/1.5 F5/.5 D5/4 -/2 Bb4/1 D5/1 G5/3 -/1 F5/1 D5/1 A4/4",.16); mel(84,"D5/1.5 Bb4/1.5 G4/5",.15)
        for b in(12,24.5,51,54,79.5): N("uhr",("F5","G5","C6","A5","D6")[int(b)%5],b,2,.032,-.4)
    if nr==3: # Glut: ein leises Zupfmuster mit Nachhall, das kommt und wieder geht
        A=[("G3 D4 A4 Bb4 D5",0),("Eb3 Bb3 F4 G4 D5",8),("C3 G3 D4 Eb4 Bb4",16),("D3 A3 E4 F4 C5",24),("G3 D4 A4 Bb4 F5",40),("Bb2 F3 C4 D4 A4",48),("Eb3 Bb3 F4 G4 D5",56),("F3 C4 G4 A4 C5",64),("G3 D4 A4 Bb4 D5",76)]
        for c,b in A:
            n=c.split()
            for i in range(16):
                q=(0,2,3,1,4,2,3,-1,0,2,4,1,3,-1,2,-1)[i]
                if q>=0: N("zupf",n[q],b+i*.5,.6,.105*np.sin(np.pi*(i+2.5)/20)*(1.1 if i%8==0 else .85),(-.45,.45,-.15,.2)[i%4],.5,.8)
            N("filz",midi(n[0])-(12 if midi(n[0])>50 else 0),b,4,.13,0,.3)
        mel(9,"D5/2 F5/1 G5/3",.15); mel(18,"Bb4/1.5 G4/1.5 D5/3",.15); mel(42,"A5/2 F5/1 D5/3 -/2 C5/1 D5/3",.15); mel(57,"G5/1.5 F5/1.5 D5/4 -/1 C5/2 A4/4",.14); mel(78,"Bb4/2 A4/1 D4/6",.15)
        br(16,"G4 Bb4",7,.03); br(48,"F4 A4",8,.03); br(64,"C4 A4",8,.028)
    if nr==4: # Allein im Nebel: tiefe einzelne Toene, Spieluhr, etwas stimmt hier nicht
        for b,c in((0,"G2 D3"),(9,"Eb2 Bb2"),(18,"Ab2 Eb3"),(33,"G2 D3 Bb3"),(42,"C3 G3"),(50,"Ab2 Eb3 C4"),(65,"Eb2 Bb2 G3"),(73,"D2 A2"),(81,"G2 D3")): chord(b,c,.14,.1,5)
        mel(2,"D5/1.5 G5/1.5 Bb5/3",.075,"uhr",.35); mel(11,"G5/1 F5/1 D5/4",.075,"uhr",.35); mel(20,"C5/1.5 Eb5/1.5 G5/4",.075,"uhr",.35); mel(35,"D5/1.5 G5/1 A5/.5 Bb5/4",.07,"uhr",-.3); mel(52,"Eb5/2 C5/1 Ab4/4",.075,"uhr",.35); mel(83,"D5/2 Bb4/2 G4/4",.07,"uhr",.2)
        mel(5,"A4/1 Bb4/3",.13); mel(22.5,"G4/1.5 Ab4/3",.12); mel(43.5,"Eb4/1.5 D4/1 G4/4",.14); mel(66.5,"D4/1.5 G4/1.5 Bb4/3 -/2 A4/1.5 F#4/4",.14)
        br(9,"G4 D5",7,.028); br(33,"Bb3 F4",8,.03); br(50,"C4 G4",7,.03); br(65,"D4 Bb4",7,.028)
    x=k.done(4.2,1.05,.16,1.5) if not chip else k.done(3.0,.7,.22,1.5)
    fr=np.fft.rfftfreq(x.shape[1],1/SR); x=np.fft.irfft(np.fft.rfft(x)/(1+(38/np.maximum(fr,1))**6)/(1+(fr/7500)**4),x.shape[1])
    return level(x,-23,.7)
if __name__=="__main__":
    for nr in ONLY or "1234":
        for v in "ab":
            H=np.random.default_rng(5); x=make(int(nr),v); np.save(f"{OUT}/still_{nr}{v}.npy",x.astype("f4"))
            L=np.array([lufs(x[:,int(i*SR):int((i+1)*SR)]) for i in range(110)]); print(nr,v,"LUFS",round(float(lufs(x)),1),"Spitze",round(float(np.abs(x).max()),2),"je 5 s",[int(L[i:i+5].mean()) for i in range(0,110,5)],"sehr leise Sekunden",int((L<-38).sum()),flush=True)
