"""Titelmusik ohne Klangteppich: gleiche Melodie und Trommeln wie titel5, aber statt liegender Streicher und Choere
kurze Stoesse, kuerzere Noten und weniger Hall. Der Ausklang besteht aus Trommeln und einzelnen Klaviertoenen.
Aufruf: titel_klar.py <Ausgabe>"""
import sys
import epos, titel5, klang
from klang import *
alt=titel5.grow
def grow(k,inst,mel,a,b,g0,g1,pan=0,send=.5,shift=0,leg=.98,v=.7):
    if inst in("oh","ah"): return                                   # keine gehaltenen Choere
    if a>=27 and inst in("low","horn"):                             # Ausklang: Klavier statt liegender Hoerner
        if inst=="low": alt(k,"klavier",mel,a,b,.3,.2,-.1,.6,12,.6)
        return
    neu={"horn":"hrn","trumpet":"trp","bone":"pos","strings":"geige","low":"klavier" if b<=9 else "pos"}.get(inst,inst)
    alt(k,neu,mel,a,b,g0*(1.5 if neu!="klavier" else 1.7),g1*(1.5 if neu!="klavier" else 1.7),pan,send*.7,shift,.7,v)
def pad(k,pr,a,b,inst,g0,g1,oct=0,pan=.6,send=.65):
    if inst!="strings" and not(inst=="ah" and a>=20): return
    A=titel5.bars(" ".join(pr[a:b]))
    for i,c in enumerate(A):
        g=(g0+(g1-g0)*i/max(b-a-1,1))*1.7; L=kapitel_ton(pr[a+i],55)
        for q in((0,2.5) if a<20 else (0,1.5,2.5)):
            for z in range(3): k.note("hrn" if inst=="ah" else "spicc",L[z],(a+i)*4+q,.35,g,(-.5,.5,.0)[z],.3)
from kapitel import ton as kapitel_ton
def bass(k,pr,a,b,pat,g0,g1,inst="bass",floor=36):
    A=titel5.bars(" ".join(pr))
    for i in range(a,b): titel5.bassline(k,A[i:i+1],i*4,[(o,min(l,.6),t) for o,l,t in pat],1.45*(g0+(g1-g0)*(i-a)/max(b-a-1,1)),inst,4,floor,.1)
titel5.grow=grow; titel5.pad=pad; titel5.bass=bass
done=klang.Song.done; klang.Song.done=lambda s,sec=1.4,wet=1.,echo=0,etime=.75: done(s,1.8 if sec>2 else sec,.65 if sec>2 else wet,echo,etime)
if __name__=="__main__":
    x=titel5.render("a"); np.save(epos.ARG[1]+"/titel_klar.npy",x.astype("f4")); print(x.shape[1]/SR,round(float(lufs(x)),1),[int(lufs(x[:,i*5*SR:(i+1)*5*SR])) for i in range(22)])
