"""Titelmusik "Schwur im Dunkeln" als Endlosschleife, Orchester (a) und Chip (b). Frei erfunden.
Aufbau: 2 Takte Trommeln, 27 Takte Stueck, dann nochmals die ersten 4 Takte des Stuecks mit dem Ausklang des Endes.
Ruecksprung vom Dateiende (110 s) auf 20 s. Aufruf: titel5.py <Ausgabe>"""
import sys
from klang import *
OUT=sys.argv[1]; NR=sys.argv[2:]; sys.argv=["x",OUT,"keins"]
from musik import bars,pads,bassline,arp,low
import musik2,klang
def d_dumpf(v=1,f=57,hard=0.):
    """grosses Fell, weicher Schlaegel: tiefer Grund, kurze Teiltoene bis 700 Hz, damit es am Handy nicht verschwindet"""
    n=int(1.6*SR); t=np.arange(n)/SR; b=1+.35*np.exp(-t/.05); x=sum(a*np.sin(2*np.pi*np.cumsum(f*q*b)/SR+i)*dec(n,d) for i,(a,q,d) in enumerate(((.9,1,.34),(.6,1.59,.24),(.5,2.14,.2),(.55,2.92,.18),(.72,3.9,.17),(.66,5.1,.14),(.42+.1*hard,6.9,.09),(.2+.2*hard,9.3,.05))))
    x+=nz(n,120,900+900*hard)*dec(n,.03)*(.22+.3*hard); return fade(np.tanh(1.3*x*np.clip(t/(.009-.006*hard),0,1))*.62,.001,.3)
def d_chip(v=1):
    n=int(.42*SR); t=np.arange(n)/SR; f=np.repeat((62+120*np.exp(-t/.035))[::SR//60],SR//60)[:n]; f=np.pad(f,(0,n-len(f)),mode="edge"); p=np.cumsum(f)/SR%1; x=np.round((2*np.abs(2*p-1)-1)*7.5)/7.5
    x=x+.55*np.sign(np.sin(2*np.pi*np.cumsum(f*2)/SR))*dec(n,.05); return fade(lp(x+lp(np.repeat(RNG.choice([-1.,1.],n//24+1),24)[:n],1400)*dec(n,.035)*.6,1900)*np.round(dec(n,.13)*15)/15,.002,.03)*.55
klang.DRUM.update(dumpf=d_dumpf,dumpfh=lambda v=1:d_dumpf(1,64,.8),dumpft=lambda v=1:d_dumpf(1,78,.4),chipd=d_chip)
def grow(k,inst,mel,a,b,g0,g1,pan=0,send=.5,shift=0,leg=.98,v=.7):
    """Takte a bis b der Melodie, Lautstaerke waechst von g0 nach g1"""
    for i in range(a,b):
        if mel[i].strip("-/0123456789. "): k.tune(inst,mel[i],i*4,g0+(g1-g0)*(i-a)/max(b-a-1,1),pan,send,shift,leg=leg,v=v)
def pad(k,pr,a,b,inst,g0,g1,oct=0,pan=.6,send=.65):
    # Stimmfuehrung ueber die ganze Strecke, Lautstaerke in drei Teilen
    A=bars(" ".join(pr[a:b])); n=b-a; last=0
    for j in range(3):
        c=round((j+1)*n/3)
        if c>last: pads(k,A[last:c],(a+last)*4,inst,g0+(g1-g0)*j/2,oct=oct,pan=pan,send=send); last=c
def drum(k,name,pat,a,b,g0,g1,pan=0,send=.5,step=.25):
    m=1.5 if name.startswith('dumpf') else 1.2 if name=='war' else 1
    for i in range(a,b): k.beat(name,pat,i*4,step,m*(g0+(g1-g0)*(i-a)/max(b-a-1,1)),pan,send)
def bass(k,pr,a,b,pat,g0,g1,inst="bass",floor=36):
    A=bars(" ".join(pr))
    for i in range(a,b): bassline(k,A[i:i+1],i*4,pat,(1.45 if inst=='bass' else 1.)*(g0+(g1-g0)*(i-a)/max(b-a-1,1)),inst,4,floor,.15)
def oarp(k,pr,a,b,inst,pat,step,g0,g1,floor=48,pan=.5,send=.4):
    A=bars(" ".join(pr))
    for i in range(a,b): arp(k,A[i:i+1],i*4,inst,pat,step,g0+(g1-g0)*(i-a)/max(b-a-1,1),floor=floor,pan=pan,send=send)
# --- 1: Schwur im Dunkeln, 72 Schlaege, 30 Takte = 100 s
P1="Cm Cm Cm Cm Cm Fm Ab Gm Cm Fm Ab Bb Cm Db G Cm Cm Cm Ab Fm Gm Eb Bb Cm Ab Fm G Cm Fm Gm".split()
M1=("-/4|-/4|-/4|C3/3 D3/1|Eb3/2 D3/1 Bb2/1|C3/4|Eb3/3 F3/1|G3/2 F3/1 D3/1|Eb3/3 G3/1|Ab3/2 G3/1 F3/1|C4/3 Bb3/1|D4/2 F4/2|Eb4/3 D4/1|F4/2 Eb4/1 Db4/1|D4/4|"
 "-/4|G3/2 C4/2|C4/3 D4/1|Eb4/2 D4/1 C4/1|F4/3 Eb4/1|D4/2 G4/2|Bb4/3 Ab4/1|F4/2 D4/1 F4/1|G4/2 C5/2|Eb5/3 D5/1|C5/2 Ab4/1 F4/1|G4/2 B4/1 D5/1|C5/2 G4/2|Eb4/2 C4/2|Bb3/2 G3/1 D3/1").split("|")
# Gegenstimme ab dem zweiten Bogen
C1=["-/4"]*17+"Eb3/2 G3/2|C4/2 Ab3/2|Ab3/2 C4/2|Bb3/2 D4/2|Eb4/2 G4/2|D4/2 Bb3/2|Eb4/3 G4/1|C4/2 Ab4/2|Ab4/2 C4/2|D4/2 F4/2|Eb4/4|Ab3/4|G3/4".split("|")
# --- 2: Das einsame Horn, 60 Schlaege, 26 Takte = 104 s
P2="Em Em Em Em Em C Am Bm C D Em C Bm Em Em C G Am D Em C Am F B Em Em".split()
M2=("-/4|-/4|E4/1.5 G4/.5 F#4/2|D4/1 E4/3|E4/1.5 G4/.5 B4/2|A4/1 G4/3|A4/1.5 C5/.5 B4/1 A4/1|F#4/1 B4/3|G4/1.5 C5/.5 E5/2|D5/1 A4/3|B4/1.5 E5/.5 G5/2|F#5/1 E5/3|D5/2 B4/2|"
 "-/4|E4/1.5 G4/.5 F#4/2|E4/1.5 G4/.5 C5/2|B4/1 D5/3|C5/1.5 E5/.5 D5/1 C5/1|A4/1 D5/3|E5/1.5 G5/.5 F#5/2|E5/1 G5/3|A5/1.5 G5/.5 E5/2|C5/1 F5/1 A5/2|F#5/2 D#5/2|E5/1 B4/3|E4/4").split("|")
C2=["-/4"]*8+"E4/4|F#4/4|G4/2 B4/2|G4/2 C5/2|F#4/4|-/4|G4/4|G4/2 E4/2|G4/2 B4/2|E4/2 A4/2|F#4/2 A4/2|G4/2 B4/2|C5/2 G4/2|C5/2 E5/2|A4/2 C5/2|D#5/2 B4/2|G4/4|-/4".split("|")
Q="o---o---o---o---"; Q8="x---o-.-x---o-.."; Q16="x--.o-.-x-..o-oo"
def orch1(intro=False):
    k=Song(168,72)
    if intro: drum(k,"dumpf","x---o---o---o---",0,2,.29,.32,0,.7); return k
    drum(k,"dumpf","x---o---o---o---",3,9,.32,.38,0,.6); drum(k,"dumpf","x---o---x---o---",9,14,.40,.5,0,.5); drum(k,"dumpf","x---o---.---.---",14,15,.36,.36,0,.6)
    drum(k,"dumpft","------.-------.-",6,9,.22,.28,.4,.6); drum(k,"dumpft","--.---.-..o---oo",9,12,.24,.3,.4,.5); drum(k,"dumpfh","x-.-..o-x-.-oooo",12,14,.22,.26,-.35,.45)
    drum(k,"dumpf","x---o---x---o---",15,20,.36,.42,0,.6); drum(k,"dumpf","x---x---x---x---",20,27,.44,.52,0,.45); drum(k,"dumpf","x---o---o---o---",27,30,.36,.32,0,.65)
    drum(k,"dumpft","---.--o----.--o.",15,20,.24,.3,.4,.55); drum(k,"dumpfh","x-..o-..x-..o-oo",20,23,.2,.26,-.35,.45); drum(k,"war","x-..x-oox-..x-oo",23,27,.18,.24,0,.45); drum(k,"dumpft","------.---------",27,28,.2,.2,.4,.6)
    for t in(11.5,22.5): k.beat("dumpfh","....oooo",t*4,.25,.22,.2,.5)
    for i in(12,23): k.beat("swell","x",i*4-1.8,4,.35,.2,.5); k.beat("crash","x",i*4,4,.28 if i==12 else .4,-.3,.6)
    # Melodie: tief und leise, dann Schicht um Schicht
    grow(k,"low",M1,3,9,.13,.2,-.2,.6); grow(k,"oh",M1,6,9,.08,.12,.25,.8)
    grow(k,"horn",M1,9,15,.15,.25,-.25,.6,v=.8); grow(k,"low",M1,9,15,.12,.16,.3,.5,-12); grow(k,"strings",M1,12,15,.12,.1,.3,.6,12)
    grow(k,"oh",M1,16,20,.13,.15,0,.8); grow(k,"strings",M1,17,23,.11,.15,-.4,.6); grow(k,"low",C1,17,27,.13,.17,.35,.5); grow(k,"horn",M1,20,28,.18,.27,-.2,.55,v=.9); grow(k,"horn",C1,20,27,.11,.15,.4,.6)
    grow(k,"trumpet",M1,23,27,.13,.17,.15,.6); grow(k,"ah",M1,23,28,.13,.13,0,.8); grow(k,"bone",M1,23,27,.08,.11,-.4,.5,-12); grow(k,"strings",M1,23,27,.13,.15,.45,.6,12); grow(k,"low",M1,27,30,.17,.09,-.1,.7,0); grow(k,"oh",M1,27,29,.12,.07,.2,.9)
    pad(k,P1,3,6,"low",.035,.05); pad(k,P1,6,12,"oh",.05,.075); pad(k,P1,9,15,"strings",.045,.075); pad(k,P1,15,20,"oh",.055,.07); pad(k,P1,18,27,"strings",.05,.085); pad(k,P1,20,27,"ah",.05,.09); pad(k,P1,27,30,"oh",.07,.03)
    bass(k,P1,6,9,[(0,3.9,0)],.1,.13); bass(k,P1,9,14,[(0,1.9,0),(2,1.9,0)],.14,.19); bass(k,P1,14,15,[(0,3.9,0)],.14,.14); bass(k,P1,17,20,[(0,3.9,0)],.13,.15); bass(k,P1,20,27,[(0,1.9,0),(2,.9,5),(3,.9,0)],.16,.21); bass(k,P1,27,28,[(0,3.9,0)],.14,.14)
    oarp(k,P1,12,14,"spicc","00100020",.5,.13,.15,43); oarp(k,P1,20,23,"spicc","00100020",.5,.13,.16,43); oarp(k,P1,23,27,"spicc","0010002000100032",.25,.14,.17,43); oarp(k,P1,18,27,"harp","0213",1,.08,.1,48,send=.7)
    return k
def orch2():
    k=Song(104,60)
    drum(k,"dumpf","x---o---o---o---",0,2,.27,.32,0,.75); drum(k,"dumpf","x---o---o---o---",2,8,.32,.38,0,.65); drum(k,"dumpf","x---o---x---o---",8,12,.4,.5,0,.5); drum(k,"dumpf","x---o---.---.---",12,13,.38,.38,0,.65)
    drum(k,"dumpft","---------------.",4,6,.24,.24,.4,.65); drum(k,"dumpft","------o-------o-",6,8,.24,.28,.4,.6); drum(k,"dumpft","-.o---o.-.o---oo",8,12,.24,.32,.4,.5); drum(k,"dumpfh","x-.o..o-x-.oo-oo",10,12,.2,.24,-.35,.45)
    drum(k,"dumpf","x---o---x---o---",13,19,.36,.44,0,.6); drum(k,"dumpf","x---x---x---x---",19,24,.46,.54,0,.45); drum(k,"dumpf","x---o---o---o---",24,26,.38,.28,0,.75)
    drum(k,"dumpft","---o--.----o--o.",13,17,.24,.3,.4,.55); drum(k,"dumpfh","x..o..o.x..o..oo",17,19,.2,.26,-.35,.45); drum(k,"war","x..x..o.x..x..oo",19,24,.18,.25,0,.45)
    for t in(9.5,18.5,23.5): k.beat("dumpfh","....oooo",t*4,.25,.2,.2,.5)
    for i in(10,19): k.beat("swell","x",i*4-1.5,4,.35,.2,.5); k.beat("crash","x",i*4,4,.28 if i==10 else .4,-.3,.6)
    grow(k,"horn",M2,2,8,.2,.23,-.1,.8,-12,v=.55); grow(k,"horn",M2,8,13,.22,.2,-.2,.6,-12,v=.9); grow(k,"reed",M2,6,8,.06,.08,.4,.8); grow(k,"strings",M2,8,13,.12,.13,.35,.6); grow(k,"trumpet",M2,10,12,.13,.13,.1,.6); grow(k,"ah",M2,10,13,.11,.09,0,.8)
    grow(k,"low",M2,14,17,.17,.19,-.1,.6,-12); grow(k,"horn",M2,15,24,.17,.26,-.2,.55,-12,v=.9); grow(k,"strings",M2,17,24,.12,.16,.4,.6); grow(k,"trumpet",M2,19,24,.15,.18,.1,.55); grow(k,"ah",M2,19,24,.12,.13,0,.8); grow(k,"bone",M2,19,24,.09,.11,-.4,.5,-24); grow(k,"horn",M2,24,26,.17,.12,-.1,.9,-12,v=.5)
    grow(k,"low",C2,8,13,.12,.14,.4,.6,-12); grow(k,"strings",C2,14,19,.09,.11,-.45,.7); grow(k,"horn",C2,19,24,.12,.15,.4,.6,0)
    pad(k,P2,4,8,"low",.045,.055); pad(k,P2,6,13,"oh",.05,.08); pad(k,P2,8,13,"strings",.045,.065); pad(k,P2,14,19,"oh",.05,.07); pad(k,P2,17,24,"strings",.055,.085); pad(k,P2,17,24,"ah",.05,.09); pad(k,P2,24,26,"oh",.06,.03)
    bass(k,P2,4,8,[(0,3.9,0)],.11,.13,floor=28); bass(k,P2,8,12,[(0,1.9,0),(2,1.9,5)],.15,.19,floor=28); bass(k,P2,12,13,[(0,3.9,0)],.14,.14,floor=28); bass(k,P2,15,19,[(0,2.9,0),(3,.9,5)],.14,.17,floor=28); bass(k,P2,19,24,[(0,1.4,0),(1.5,1.4,0),(3,.9,5)],.19,.22,floor=28); bass(k,P2,24,25,[(0,3.9,0)],.13,.13,floor=28)
    oarp(k,P2,6,13,"harp","0213243-",.5,.08,.11,48,send=.7); oarp(k,P2,10,12,"spicc","00200010",.5,.13,.15,40); oarp(k,P2,17,19,"spicc","00200010",.5,.13,.16,40); oarp(k,P2,19,24,"spicc","0020001000200312",.25,.13,.17,40); oarp(k,P2,15,24,"harp","0213243-",.5,.08,.1,48,send=.6)
    return k
def chips(nr,intro=False):
    M,C,P,bpm,drop,st=(M1,C1,P1,72,0,(3,6,9,12,15,17,20,23,27,30)) if nr==1 else (M2,C2,P2,60,-12,(2,4,6,10,13,15,17,19,24,26)); k=Song(168,bpm); a,b,c,d,e,f,g,h,z,end=st; back=12 if nr==1 else 0
    if intro: drum(k,"chipd","x---o---o---o---",0,2,.36,.38,0,.25); return k
    drum(k,"chipd","x---o---o---o---",a,c,.38,.42,0,.2); drum(k,"chipd","x---o-.-x---o-.-",c,d,.42,.46,0,.15); drum(k,"chipd","x-.-o-.-x-.-o-oo",d,e-1,.46,.48,0,.12); drum(k,"chipd","x---o---o---o---",e-1,e,.42,.38,0,.2)
    drum(k,"chipd","x---o--.x---o-.-",e,g,.4,.44,0,.15); drum(k,"chipd","x-.-o-..x-.-o-oo",g,h,.44,.48,0,.12); drum(k,"chipd","x-..x-.ox-..x-oo",h,z,.48,.52,0,.1); drum(k,"chipd","x---o---o---o---",z,end,.42,.38,0,.22)
    drum(k,"nsnare","--------------..",c,d,.14,.18,.2,.3); drum(k,"nsnare","----o-------o-..",d,e-1,.2,.24,.2,.3); drum(k,"nsnare","----o-----.-o-..",g,h,.18,.22,.2,.3); drum(k,"nsnare","..o.x-..o.o.x.oo",h,z,.24,.28,.2,.3); drum(k,"nhat","--.---.---.---.-",g,z,.3,.45,.4,.1)
    lo=drop
    grow(k,"soft",M,a,c,.2,.24,-.05,.35,lo+back,.94); grow(k,"ctri",M,a,b,.1,.12,0,.3,lo) 
    grow(k,"p50",M,c,e,.17,.22,-.1,.3,lo+back,.94); grow(k,"p25",M,d,e,.1,.1,.25,.3,lo+12+(back and 0),.9)
    grow(k,"soft",M,e,f+1,.2,.22,0,.35,lo,.94); grow(k,"p50",M,f+1,z,.17,.2,-.15,.3,lo,.94); grow(k,"p25",M,g,z,.1,.17,.15,.3,lo+12 if nr==2 else 0,.92); grow(k,"p12",M,h,z,.07,.09,.4,.3,12 if nr==1 else 0,.9); grow(k,"soft",M,z,end,.2,.18,0,.4,lo,.94)
    grow(k,"p50",C,c,z,.07,.11,.4,.3,0,.92)
    # Klangteppich als langsam gebrochene Akkorde
    oarp(k,P,b,c,"soft","0123",1,.05,.06,55,.5,.4); oarp(k,P,c,e,"parp","01232123",.5,.07,.1,55,.5,.35); oarp(k,P,f,g,"parp","01232123",.5,.07,.09,55,.5,.35); oarp(k,P,g,z,"parp","0123212301232143",.25,.07,.1,55,.5,.3)
    bass(k,P,b,c,[(0,3.8,0)],.1,.11,"ctri",33); bass(k,P,c,e,[(0,1.8,0),(2,1.8,0)],.11,.13,"ctri",33); bass(k,P,f,g,[(0,1.8,0),(2,1.8,0)],.11,.12,"ctri",33); bass(k,P,g,z,[(i*.5,.45,0) for i in range(6)]+[(3,.45,5),(3.5,.45,5)],.12,.14,"ctri",33); bass(k,P,z,end-1,[(0,3.8,0)],.11,.08,"ctri",33)
    return k
BAR=SR*10/3; L=27*32000*10//3; OFF=20*SR; END=110*SR
def voice(v,intro):
    k=orch1(intro) if v=="a" else chips(1,intro); x=k.done(3.0,1.15) if v=="a" else k.done(1.4,.7,.2,1.5)
    fr=np.fft.rfftfreq(x.shape[1],1/SR); w=1/(1+(34/np.maximum(fr,1))**6)/(1+(fr/10000)**6)
    w=w*(1+(-.25 if v=="a" else -.2)*np.exp(-(np.log2(np.maximum(fr,1)/70)/.7)**2)+.25*np.exp(-(np.log2(np.maximum(fr,1)/600)/1.2)**2))
    x=np.fft.irfft(np.fft.rfft(x)*w,x.shape[1]); m=(x[0]+x[1])/2; s=(x[0]-x[1])/2; s=np.fft.irfft(np.fft.rfft(s)*(1+.35*(fr>180)),len(s)); return np.stack([m+s,m-s])
def render(v):
    from scipy.ndimage import gaussian_filter1d
    a=voice(v,True); b=voice(v,False); pre=3200; b=b[:,10*SR-pre:]; o=np.zeros((2,END)); s0=int(BAR*2)
    n=int(BAR*12); o[:,:n]+=a[:,:n]
    for p in (s0-pre,s0-pre+L): m=min(b.shape[1],END-p); o[:,p:p+m]+=b[:,:m]
    # Regler: ein Umlauf ab 20 s ist die Schleife, Anfang und Wiedereinstieg bekommen daraus dieselbe Kurve
    x=o*10**((-17.5-lufs(o))/20); u=x[:,OFF:]; h=SR//2; k=L//h; y=kweight(np.concatenate([u,u],1))[:,L:]; p=(y**2).sum(0)[:k*h].reshape(k,h).mean(1); D=-.691+10*np.log10(gaussian_filter1d(p,5,mode="wrap")+1e-9)
    t=(np.arange(k)*h+h/2+OFF)/SR; q=((t-20/3)%90+10)/100; goal=np.interp(q,[.1,.2,.3,.4,.465,.5,.6,.7,.8,.88,.93,.965,1],[-22.5,-21.5,-20,-17.5,-17,-21.5,-20.5,-18.5,-15.5,-14.5,-16.5,-20.5,-22.5])
    g=gaussian_filter1d(np.clip(goal-D,-7,9),3,mode="wrap"); T=np.arange(END)/SR; G=np.interp((T-20)%90,np.concatenate([[t[-1]-110],t-20,[t[0]+70]]),np.concatenate([[g[-1]],g,[g[0]]]))
    e=kweight(x[:,:s0]); z=-22.8-(-.691+10*np.log10((e**2).sum(0).mean())); G0=G[s0+SR]; c=np.clip((T-(s0/SR-1))/2,0,1); G=np.where(T<s0/SR+1,z+(G0-z)*(3*c*c-2*c**3),G)
    return level(x*10**(G/20),-17.5,.80,False)
if __name__=="__main__":
    f=np.fft.rfftfreq(int(SR*6.6),1/SR); X=lambda y:np.abs(np.fft.rfft(y))**2
    for v in "ab":
        x=render(v); np.save(f"{OUT}/titel_{v}.npy",x.astype("f4")); ogg(f"{OUT}/titel_{v}.ogg",x,1.0); w=SR
        e=X(x[:,:len(f)*2-2].sum(0)[:int(SR*6.6)]); d=np.abs(x[:,OFF-SR//2:OFF]-x[:,END-SR//2:]).max()
        print(v,x.shape[1]/SR,"LUFS",round(lufs(x),1),"Spitze",round(float(np.abs(x).max()),2),"Trommeln 200-800 Hz %d%%, <200 %d%%, >1500 %.1f%%"%tuple(100*e[(f>=l)&(f<h)].sum()/e.sum() for l,h in((200,800),(0,200),(1500,16000))),"Abweichung vor Naht %.5f"%d,os.path.getsize(f"{OUT}/titel_{v}.ogg")//1000,"kB")
        cyc=np.concatenate([x,x[:,OFF:]],1); print("  je 3,33 s LUFS:",[float(round(lufs(cyc[:,int(i*BAR):int((i+1)*BAR)]),1)) for i in range(0,60)][:46])
