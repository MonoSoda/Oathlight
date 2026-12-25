"""Grundbausteine: Wellen, Huellkurven, Instrumente, Schlagwerk, Hall. Alles selbst berechnet."""
import numpy as np, re, subprocess, os, wave
from functools import lru_cache
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
SR = 32000
RNG = np.random.default_rng(7)
NAMES = {"C":0,"D":2,"E":4,"F":5,"G":7,"A":9,"B":11}

def midi(n):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", n)
    return NAMES[m[1]] + {"#":1,"b":-1,"":0}[m[2]] + 12*(int(m[3])+1)
def hz(m): return 440.0*2**((m-69)/12)
def nz(n, lo=None, hi=None, sr=SR, order=2):
    x = RNG.standard_normal(n+400)
    hi = None if hi is None or hi >= sr*.49 else hi
    if lo and hi: s = butter(order,[lo,hi],"band",fs=sr,output="sos")
    elif lo: s = butter(order,lo,"high",fs=sr,output="sos")
    elif hi: s = butter(order,hi,"low",fs=sr,output="sos")
    else: return x[400:]
    x = sosfilt(s,x)[400:]
    return x/(np.std(x)+1e-9)
def lp(x,f,sr=SR,o=2): return sosfilt(butter(o,min(f,sr*.48),"low",fs=sr,output="sos"),x,axis=-1)
def hp(x,f,sr=SR,o=2): return sosfilt(butter(o,f,"high",fs=sr,output="sos"),x,axis=-1)
def T(d,sr=SR): return np.arange(int(d*sr))/sr
def dec(n,tau,sr=SR): return np.exp(-np.arange(n)/sr/tau)
def adsr(on,a,d,s,r,sr=SR):
    n=int(on*sr); t=np.arange(n)/sr
    e=np.where(t<a, t/max(a,1e-4), s+(1-s)*np.exp(-(t-a)/max(d,1e-4)))
    rel=np.arange(int(r*sr))/sr
    last=e[-1] if n else 1
    return np.concatenate([e, last*np.exp(-rel/(r/5))*(1-rel/r)])
def fade(x,a=.002,b=.01,sr=SR):
    x=x.copy(); i=int(a*sr); j=int(b*sr)
    if i: x[...,:i]*=np.linspace(0,1,i)
    if j: x[...,-j:]*=np.linspace(1,0,j)
    return x

@lru_cache(None)
def table(kind,f):
    """Bandbegrenzte Einzelwelle"""
    N=2048; top=int(min(N//2-1, SR*.45/f)); h=np.arange(1,top+1); fh=h*f
    if kind=="saw": a=1/h
    elif kind=="tri": a=np.where(h%2==1,1/h**2.,0)*np.where((h//2)%2,-1,1)
    elif kind.startswith("pulse"):
        d=float(kind[5:])/100; a=2*np.sin(np.pi*h*d)/(np.pi*h)
        sp=np.zeros(N//2+1,complex); sp[1:top+1]=a; w=np.fft.irfft(sp); return w/np.max(np.abs(w))
    elif kind=="flute": a=np.array([1,.28,.12,.04,.02])[:top]; a=np.pad(a,(0,top-len(a)))
    elif kind=="brass_d": a=np.exp(-h/2.2)/(1+(fh/1200)**2)
    elif kind=="brass_b": a=np.exp(-h/7.)/(1+(fh/3200)**2)
    elif kind=="string": a=1/h/(1+(fh/2600)**2)*(1+.8*np.exp(-((fh-1000)/400)**2))
    elif kind=="low": a=1/h**1.15/(1+(fh/1100)**2)*(1+1.2*np.exp(-((fh-500)/250)**2))
    elif kind=="ah": a=1/h*(np.exp(-((fh-700)/160)**2)+.6*np.exp(-((fh-1150)/200)**2)+.25*np.exp(-((fh-2600)/300)**2)+.03)
    elif kind=="oh": a=1/h*(np.exp(-((fh-420)/140)**2)+.35*np.exp(-((fh-850)/160)**2)+.03)
    elif kind=="reed": a=np.where(h%2==1,1/h,.35/h)/(1+(fh/2200)**2)
    sp=np.zeros(N//2+1,complex); sp[1:top+1]=a*-1j
    if kind in("string","ah","oh"): sp[1:top+1]*=np.exp(1j*np.random.default_rng(top).uniform(0,2*np.pi,top))
    w=np.fft.irfft(sp); return w/np.sqrt(np.mean(w**2))*.35
def osc(kind,freq,phase=0.):
    """freq: Feld in Hz"""
    w=table(kind, round(float(np.max(freq)),0)); p=(np.cumsum(freq)/SR+phase)%1*2048
    i=p.astype(int); r=p-i; return w[i%2048]*(1-r)+w[(i+1)%2048]*r
def vib(f,n,depth,rate=5.3,delay=.25):
    t=np.arange(n)/SR; return f*(1+depth*np.clip((t-delay)/.3,0,1)*np.sin(2*np.pi*rate*t))

def i_flute(f,on,v):
    e=adsr(on,.05,.3,.8,.18); n=len(e); x=osc("flute",vib(f,n,.006))*e
    return x*.9+nz(n,f*.9,f*3)*e*.018*(1+3*dec(n,.05))
def i_horn(f,on,v,bright=.55):
    e=adsr(on,.07,.35,.75,.22); n=len(e); fr=vib(f,n,.003,4.8,.4)*(1-.012*dec(n,.03))
    b=np.clip(e*bright*(.6+.6*v),0,1); return (osc("brass_d",fr)*(1-b)+osc("brass_b",fr)*b)*e
def i_trumpet(f,on,v):
    e=adsr(on,.03,.18,.72,.14); n=len(e); fr=vib(f,n,.005,5.5,.3)*(1-.01*dec(n,.02))
    b=np.clip(e*.95,0,1); return (osc("brass_d",fr)*(1-b)+osc("brass_b",fr)*b)*e*.9
def pluck(f,on,v,tau,bright,k=16,pos=.23,ring=1.4):
    n=int((on*.0+ring)*SR); t=np.arange(n)/SR; x=np.zeros(n)
    for h in range(1,k+1):
        if h*f>SR*.42: break
        x+=np.sin(2*np.pi*h*f*t*(1+.0001*h*h))*np.sin(np.pi*h*pos)/h**bright*np.exp(-t*(1+.45*(h-1))/tau)
    return fade(x,.002,.08)*.5
def i_lute(f,on,v): 
    x=pluck(f,on,v,.55,.75); n=len(x); return x+nz(n,1500,4000)*dec(n,.006)*.06
def i_harp(f,on,v): return pluck(f,on,v,.9,1.25,10,.4,1.9)
def i_pizz(f,on,v): return pluck(f,on,v,.16,1.0,12,.3,.5)*1.4
def i_bell(f,on,v):
    n=int(2.2*SR); t=np.arange(n)/SR
    return fade(np.sin(2*np.pi*f*t+1.6*dec(n,.25)*np.sin(2*np.pi*3.5*f*t))*dec(n,.6)+.25*np.sin(2*np.pi*4*f*t)*dec(n,.12),.002,.2)*.5
def _str(kind,a,r):
    def g(f,on,v):
        e=adsr(on,a,.5,.85,r); n=len(e)
        return sum(osc(kind,vib(f*c,n,.004,5+.4*i,.2),i*.37) for i,c in enumerate((.9965,1.,1.0038)))*e*.6
    return g
i_strings=_str("string",.12,.35); i_spicc=lambda f,on,v:_spicc(f,on,v)
def _spicc(f,on,v):
    e=adsr(min(on,.09),.006,.05,.35,.12); n=len(e); return (osc("string",np.full(n,f*.998))+osc("string",np.full(n,f*1.003),.3))*e*1.1
i_low=_str("low",.05,.25); i_ah=_str("ah",.16,.4); i_oh=_str("oh",.22,.5)
def i_bass(f,on,v):
    e=adsr(on,.01,.35,.6,.12); n=len(e); x=osc("tri",np.full(n,f))*e
    return np.tanh(1.6*(x+.35*osc("low",np.full(n,f))*e))*.55
def i_reed(f,on,v):
    e=adsr(on,.035,.2,.8,.12); n=len(e); return osc("reed",vib(f,n,.005,5.6,.2))*e*.8
def chip(duty,a=.004,d=.12,s=.55,r=.05,vb=.004):
    def g(f,on,v):
        e=adsr(on*.94,a,d,s,r); e=np.round(e*15)/15; e=lp(e,300); n=len(e)
        return osc("pulse%g"%duty,vib(f,n,vb,6,.18))*e*.42
    return g
def i_ctri(f,on,v):
    e=adsr(on*.92,.004,1,.9,.03); n=len(e); x=osc("tri",np.full(n,f))*e
    return (x*.7+.3*np.round(x*8)/8)*1.3
INST=dict(flute=i_flute,horn=i_horn,trumpet=i_trumpet,lute=i_lute,harp=i_harp,pizz=i_pizz,bell=i_bell,strings=i_strings,spicc=_spicc,low=i_low,ah=i_ah,oh=i_oh,bass=i_bass,reed=i_reed,
  p12=chip(12.5),p25=chip(25),p50=chip(50),parp=chip(25,.002,.05,.2,.03,0),soft=chip(50,.02,.4,.6,.12),ctri=i_ctri)

# --- Schlagwerk
def d_taiko(v=1,f=74):
    n=int(.9*SR); t=np.arange(n)/SR; fr=f*(1+1.1*np.exp(-t/.03)); x=np.sin(2*np.pi*np.cumsum(fr)/SR)*dec(n,.2)
    x+=.65*np.sin(2*np.pi*np.cumsum(fr*2.3)/SR)*dec(n,.07)+nz(n,200,1500)*dec(n,.018)*.35
    return fade(np.tanh(1.7*x),.001,.1)*.8
def d_frame(v=1): 
    n=int(.4*SR); t=np.arange(n)/SR; return fade(np.sin(2*np.pi*(115+60*np.exp(-t/.02))*t)*dec(n,.09)+nz(n,500,2500)*dec(n,.02)*.18,.001,.05)*.7
def d_tick(v=1): n=int(.09*SR); t=np.arange(n)/SR; return fade((np.sin(2*np.pi*1150*t)+.6*np.sin(2*np.pi*1730*t))*dec(n,.012),.0005,.02)*.4
def d_snare(v=1): n=int(.28*SR); t=np.arange(n)/SR; return fade(np.sin(2*np.pi*(185+60*np.exp(-t/.01))*t)*dec(n,.05)*.6+nz(n,900,7000)*dec(n,.06)*.3,.001,.04)
def d_shake(v=1): n=int(.09*SR); return fade(nz(n,4500,10000)*adsr(.02,.012,.03,.3,.07)[:n]*.16,.001,.01)
def d_crash(v=1): n=int(1.8*SR); return fade(nz(n,2500,12000)*dec(n,.4)*.22+nz(n,900,4000)*dec(n,.12)*.12,.002,.3)
def d_swell(v=1): n=int(1.5*SR); return fade(nz(n,1800,9000)*np.linspace(0,1,n)**2.5*.2,.01,.03)
def d_timp(v=1,f=73.4): n=int(1.3*SR); t=np.arange(n)/SR; return fade(sum(a*np.sin(2*np.pi*f*r*t)*dec(n,d) for a,r,d in((1,1,.4),(.5,1.5,.25),(.3,1.98,.16)))+nz(n,150,900)*dec(n,.015)*.3,.001,.2)*.65
def d_anvil(v=1): n=int(.7*SR); t=np.arange(n)/SR; return fade(sum(a*np.sin(2*np.pi*f*t)*dec(n,d) for a,f,d in((1,1240,.13),(.7,2090,.1),(.5,3310,.06),(.35,5120,.03))),.0008,.1)*.25
def d_nkick(v=1): n=int(.14*SR); t=np.arange(n)/SR; return fade(np.sin(2*np.pi*np.cumsum(45+190*np.exp(-t/.022))/SR)*dec(n,.06),.001,.02)
def _nh(n,step): return np.repeat(RNG.choice([-1.,1.],n//step+1),step)[:n]
def d_nsnare(v=1): n=int(.13*SR); return fade(lp(_nh(n,3),7000)*dec(n,.035),.001,.02)*.42
def d_nhat(v=1): n=int(.04*SR); return fade(hp(_nh(n,1),5000)*dec(n,.01),.0005,.01)*.22
DRUM=dict(taiko=d_taiko,taikolo=lambda v=1:d_taiko(v,58),frame=d_frame,tick=d_tick,snare=d_snare,shake=d_shake,crash=d_crash,swell=d_swell,timp=d_timp,timpa=lambda v=1:d_timp(v,55),timpg=lambda v=1:d_timp(v,49),timpc=lambda v=1:d_timp(v,65.4),anvil=d_anvil,nkick=d_nkick,nsnare=d_nsnare,nhat=d_nhat)

@lru_cache(None)
def room(sec,sr=SR,seed=3):
    r=np.random.default_rng(seed); n=int(sec*2.2*sr); x=r.standard_normal((2,n))*np.exp(-np.arange(n)/sr/(sec/3))
    x[:,:int(.012*sr)]*=.15; x=lp(x,5200,sr); x=hp(x,180,sr); return x/np.sqrt((x**2).sum(1,keepdims=True))
def reverb(x,sec,wet):
    """kreisfoermig, damit die Schleife nahtlos bleibt"""
    N=x.shape[1]; ir=room(sec); h=np.zeros_like(x); 
    for i in range(0,ir.shape[1],N): c=ir[:,i:i+N]; h[:,:c.shape[1]]+=c
    return x+wet*np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(h),N)

class Song:
    def __init__(s,beats,bpm): s.beats=beats; s.bpm=bpm; s.N=int(round(beats*60/bpm*SR)); s.spb=s.N/beats; s.dry=np.zeros((2,s.N)); s.send=np.zeros((2,s.N))
    def put(s,x,beat,g,pan,send):
        i=int(round(beat*s.spb))%s.N; l=np.cos((pan+1)*np.pi/4)*g*1.2; r=np.sin((pan+1)*np.pi/4)*g*1.2
        while len(x):
            c=x[:s.N-i]
            for ch,k in((0,l),(1,r)): s.dry[ch,i:i+len(c)]+=c*k; s.send[ch,i:i+len(c)]+=c*k*send
            x=x[len(c):]; i=0
    def note(s,inst,m,beat,dur,g=.2,pan=0,send=.3,v=.7):
        s.put(INST[inst](hz(m),dur*60/s.bpm,v),beat,g,pan,send)
    def tune(s,inst,text,start,g=.2,pan=0,send=.35,shift=0,bar=4,leg=.96,harm=None,v=.7):
        """Takte mit |, Noten Name/Laenge; prueft die Taktlaenge"""
        b=start
        for k,t in enumerate(x for x in text.split("|") if x.strip()):
            c=0
            for tok in t.split():
                n,d=tok.split("/"); d=float(d)
                if n!="-":
                    m=midi(n)+shift; acc=1.08 if c==0 else (1. if c%1==0 else .92)
                    s.note(inst,m,b+c,d*leg,g*acc,pan,send,v)
                c+=d
            assert abs(c-bar)<1e-6,(k+1,t,c); b+=bar
        return b
    def beat(s,drum,pat,start,step,g=.3,pan=0,send=.2,bars=1,bar=4):
        """Zeichen: x laut, o mittel, . leise, - nichts"""
        for r in range(bars):
            for i,c in enumerate(pat.replace(" ","")):
                if c in "xo.": s.put(DRUM[drum](),start+r*bar+i*step,g*{"x":1,"o":.62,".":.34}[c]*RNG.uniform(.94,1.04),pan,send)
    def done(s,sec=1.4,wet=1.,echo=0,etime=.75):
        x=s.dry.copy(); snd=s.send
        if echo:
            d=int(round(etime*s.spb)); e=lp(np.tile(snd,2),3500)[:,s.N:]
            for k in range(1,4): x+=np.roll(e if k%2 else e[::-1],d*k,axis=1)*echo**k
        return x+reverb(snd,sec,wet)-snd

QUAL={"":(0,4,7),"m":(0,3,7),"7":(0,4,10),"sus":(0,5,7),"m7":(0,3,10),"9":(0,4,14),"m9":(0,3,14)}
def chord(c):
    m=re.fullmatch(r"([A-G][#b]?)(.*)",c); return midi(m[1]+"3"),QUAL[m[2]]

# --- Pegel
def kweight(x,sr=SR):
    from scipy.signal import bilinear,lfilter
    def shelf(f0,G,Q):
        A=10**(G/40); w=2*np.pi*f0/sr; a=np.sin(w)/2/Q; c=np.cos(w); q=2*np.sqrt(A)*a
        b=[A*((A+1)+(A-1)*c+q),-2*A*((A-1)+(A+1)*c),A*((A+1)+(A-1)*c-q)]; d=[(A+1)-(A-1)*c+q,2*((A-1)-(A+1)*c),(A+1)-(A-1)*c-q]; return np.array(b)/d[0],np.array(d)/d[0]
    b,a=shelf(1500,4,.707); y=lfilter(b,a,x,axis=-1); return hp(y,38,sr)
def lufs(x,sr=SR):
    y=kweight(np.atleast_2d(x),sr); y=np.vstack([y,y]) if len(y)==1 else y
    w=int(.4*sr); h=int(.1*sr); p=np.array([(y[:,i:i+w]**2).mean(1).sum() for i in range(0,max(1,y.shape[1]-w+1),h)])
    L=-.691+10*np.log10(p+1e-12); g=p[L>-70]; 
    if not len(g): return -99
    th=-.691+10*np.log10(g.mean())-10; g=p[L>max(th,-70)]; return -.691+10*np.log10(g.mean())
def limit(x,ceil=.8,loop=True,sr=SR):
    """weicher Spitzenbegrenzer, bei Schleifen kreisfoermig"""
    from scipy.ndimage import minimum_filter1d,uniform_filter1d
    x=np.atleast_2d(x); mode="wrap" if loop else "nearest"; w=int(.006*sr)|1
    g=np.minimum(1,ceil/(np.abs(x).max(0)+1e-9)); g=minimum_filter1d(g,2*w+1,mode=mode); g=uniform_filter1d(g,w,mode=mode)
    g=uniform_filter1d(minimum_filter1d(g,int(.05*sr)|1,mode=mode),int(.05*sr)|1,mode=mode) if False else g
    return x*g
def level(x,target,ceil=.8,loop=True,sr=SR):
    for _ in range(4): x=limit(x*10**((target-lufs(x,sr))/20),ceil,loop,sr)
    return x
def wav(path,x,sr=SR):
    x=np.atleast_2d(x); d=(np.clip(x,-1,1)*32767).round().astype("<i2").T.tobytes(); os.makedirs(os.path.dirname(path) or ".",exist_ok=True)
    with wave.open(path,"wb") as w: w.setnchannels(x.shape[0]); w.setsampwidth(2); w.setframerate(sr); w.writeframes(d)
def ogg(path,x,q=3,sr=SR):
    wav(path+".wav",x,sr); subprocess.run(["ffmpeg","-v","error","-y","-i",path+".wav","-c:a","libvorbis","-q:a",str(q),"-map_metadata","-1","-fflags","+bitexact",path],check=True); os.remove(path+".wav")
