import sys,math,numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as nd
S='/tmp/claude-0/s/473829525900/scratchpad'; O=S+'/st2/out/'; Z=S+'/zeigen/stile/'
rng=np.random.default_rng(5)
def rd(n,i): return np.asarray(Image.open(f'{O}{n}_{i}.png').convert('RGB')).astype(np.float32)/255
class B:
    def __init__(s,n):
        s.alb=rd(n,1); k=np.round(rd(n,2)*255); s.cat=np.round((k[...,0]-50)/25).astype(int); s.id=(np.round((k[...,1]-50)/25)*200+k[...,2]-50).astype(int); s.sky=k[...,0]<20; s.cat[s.sky]=0
        s.n=rd(n,3)*2-1; d=np.round(rd(n,4)*255); s.d=d[...,0]-100+(d[...,1]-60)/190; s.d[s.sky]=200
        l=rd(n,5).mean(-1); s.L=np.clip(l/0.6,0,1); s.H,s.W=s.d.shape; s.row=n.endswith('_row')
        s.troop=(s.cat==4)|(s.cat==5); s.obj=s.troop|(s.cat==2)|(s.cat==3)|(s.cat==6)
def lum(c): return c@np.array([.3,.59,.11],np.float32)
def sat(c,f): g=lum(c)[...,None]; return np.clip(g+(c-g)*f,0,1)
def blur(a,r): return nd.gaussian_filter(a,(r,r,0) if a.ndim==3 else r)
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a+(b-a)*(t[...,None] if np.ndim(t)==2 else t)
def noise(H,W,f,seed=0):
    r=np.random.default_rng(seed); return np.asarray(Image.fromarray(r.random((max(2,int(H/f)+3),max(2,int(W/f)+3))).astype(np.float32)).resize((W,H),Image.BICUBIC))
def save(c,n,up=1,size=None):
    im=Image.fromarray((np.clip(c,0,1)*255+.5).astype(np.uint8))
    if up>1: im=im.resize((im.width*up,im.height*up),Image.NEAREST)
    if size: im=im.resize(size,Image.LANCZOS)
    im.save(Z+n+'.png'); return im
def ao(b,rad=14,st=1.0):
    acc=np.zeros_like(b.d)
    for r in (rad*.3,rad*.6,rad):
        for k in range(8):
            a=k*math.pi/4+r; dx,dy=int(round(math.cos(a)*r)),int(round(math.sin(a)*r))
            q=np.roll(b.d,(dy,dx),(0,1)); q2=np.roll(b.d,(-dy,-dx),(0,1)); df=b.d-q
            sl=np.clip(q2-b.d,-.6,.6) # Neigung der Flaeche herausrechnen
            df=df-sl; acc+=np.clip(df*2.2,0,1)*(1-smooth(1.2,3.5,df))
    return np.clip(1-blur(acc/24,1.2)*1.5*st,0.25,1)
def edges(b,dt=.5):
    """Innenrand: Bildpunkt gehoert zum naeheren Gegenstand"""
    e=np.zeros(b.d.shape,bool)
    for ax,sg in ((0,1),(0,-1),(1,1),(1,-1)):
        o=np.roll(b.id,sg,ax); od=np.roll(b.d,sg,ax)
        e|=(o!=b.id)&(b.d<=od+.02)&b.obj
        e|=(od-b.d>dt)&b.obj
    return e
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.
def bayer(H,W): return np.tile(BAY,(H//4+1,W//4+1))[:H,:W]
def kmeans(px,k,it=14):
    px=px[rng.choice(len(px),min(len(px),9000),False)]; c=px[rng.choice(len(px),k,False)]
    for _ in range(it):
        i=((px[:,None]-c[None])**2).sum(-1).argmin(1)
        for j in range(k):
            m=i==j
            c[j]=px[m].mean(0) if m.any() else px[rng.integers(len(px))]
    return c
def snapc(c,pal):
    f=c.reshape(-1,3); out=np.empty_like(f)
    for i in range(0,len(f),20000): out[i:i+20000]=pal[((f[i:i+20000,None]-pal[None])**2).sum(-1).argmin(1)]
    return out.reshape(c.shape)
PAL={}
def pixel(n):
    b=B(n); H,W=b.d.shape; t=np.where(b.L>.62,2,np.where(b.L>.2,1,0)); by=bayer(H,W)
    alb=sat(b.alb,1.12).copy()
    if True:
        g=b.cat==0; y,x=np.mgrid[:H,:W]
        q=((x//8*7349+y//6*9151)%97)/97.; green=(alb[...,1]>alb[...,0]*1.08)&g
        lp=lum(alb); med=np.median(lp[green]) if green.any() else 0
        # zwei Grastoene mit gerastertem Uebergang
        v=(lp-med)*14+.5; dark=green&(v<by); alb[green]=hexc('74b84a'); alb[dark]=hexc('5ca244')
        tuft=green&(q<.16)&(((x%8==3)&(y%6>2))|((x%8==1)&(y%6>3))|((x%8==5)&(y%6>3))); alb[tuft]=hexc('3f8240')
        fl=green&(q>.965)&(x%8>2)&(x%8<5)&(y%6>1)&(y%6<4); alb[fl]=hexc('fff2a8')
        w=b.cat==1; alb[w]=hexc('3a86d6'); alb[w&(((x+((y//5)*7))%19)<6)&(y%5==2)]=hexc('8fd0ff'); alb[w&(((x+((y//5)*11))%23)<4)&(y%5==4)]=hexc('2a6cba')
    c=alb.copy(); s=t==0; hi=(t==2)&b.obj
    c[s]=c[s]*np.array([.56,.52,.72]); c[hi]=np.clip(c[hi]*1.16+.04,0,1)
    if 'p' not in PAL:
        base=B('pixel') if b.row else b
        PAL['p']=kmeans(c.reshape(-1,3),44)
    c=snapc(c,np.vstack([PAL['p'],kmeans(c[b.troop],26)]))
    e=edges(b,.35); inner=e&~(b.cat==3); c[e]=c[e]*np.array([.42,.34,.46]); c[e&b.troop]=c[e&b.troop]*.0+np.array([.10,.07,.16])
    up=1600//W+(1 if 1600%W else 0); im=save(c,n,4 if not b.row else 8)
def hd2d(n):
    b=B(n); H,W=b.d.shape; k=4 if not b.row else 8
    sunc=hexc('ffd9a0')*1.3; amb=hexc('8f98e0')*.85
    c=sat(b.alb,1.08)*(amb+b.L[...,None]*sunc); a=ao(b,16,.9); c*=np.where(b.troop,1,a)[...,None]
    # Truppen auf grobes Pixelraster
    h,w=H//k,W//k; ys=np.arange(h)*k+k//2; xs=np.arange(w)*k+k//2; ix=np.ix_(ys,xs)
    m=b.troop[ix]; idl=b.id[ix]; dl=b.d[ix]; cl=b.alb[ix]; Ll=b.L[ix]
    lv=np.where(Ll>.55,1.18,np.where(Ll>.2,.92,.58))[...,None]; cl=np.clip(sat(cl,1.15)*lv+np.where(Ll>.55,.03,0)[...,None],0,1)
    cl=np.round(cl*9)/9
    e=np.zeros(m.shape,bool)
    for ax,sg in ((0,1),(0,-1),(1,1),(1,-1)):
        o=np.roll(idl,sg,ax); od=np.roll(dl,sg,ax); e|=m&(o!=idl)&(dl<=od+.05)
    cl[e]=cl[e]*.12+np.array([.05,.03,.09]); up=lambda q:np.repeat(np.repeat(q,k,0),k,1)
    M=up(m); C=up(cl); mm=np.zeros((H,W),bool); mm[:h*k,:w*k]=M; full=np.zeros_like(c); full[:h*k,:w*k]=C
    bg=c.copy(); hole=b.troop&~mm
    if hole.any():
        i=nd.distance_transform_edt(b.troop,return_distances=False,return_indices=True); bg=bg[i[0],i[1]]
    c=np.where(mm[...,None],full*np.array([1.06,1.0,.94]),np.where(b.troop[...,None],bg,c))
    w1=b.cat==1
    y,x=np.mgrid[:H,:W]; gl=noise(H,W,7,3)*noise(H,W,3,4); c[w1]+= (smooth(.52,.72,gl)[w1])[:,None]*np.array([1.,.85,.6])*.9
    win=(np.abs(b.alb-hexc('ffd879')).sum(-1)<.12)&(b.cat==2); c[win]=np.array([1.5,1.1,.55])
    br=np.clip(c-.82,0,2); bl=blur(br,6)*.8+blur(br,22)*1.1; c=c+bl
    if not b.row:
        foc=46.; z=np.abs(np.linspace(-1,1,H)-.12)[:,None]*np.ones((1,W)); z=np.clip(z-.42,0,1)/.58
        b1=blur(c,3); b2=blur(c,7); c=mix(c,b1,smooth(0,.45,z)); c=mix(c,b2,smooth(.4,1,z))
        ray=smooth(.5,.9,noise(H,W*2,150,9)[:, :W]); sh=nd.affine_transform(ray,np.array([[1,0],[-.55,1]]),order=1,mode='nearest'); c+=sh[...,None]*np.linspace(.26,0,H)[:,None,None]*np.array([1,.78,.45])
        for _ in range(110):
            px,py,r=rng.integers(8,W-8),rng.integers(8,H-8),rng.integers(1,3); c[py-r:py+r,px-r:px+r]+=np.array([.5,.4,.18])
        v=1-((x/W-.5)**2*1.5+(y/H-.5)**2*1.3); c*=v[...,None]
    c=c*1.12; c=c/(1+np.clip(c-.7,0,9)*.55); save(c,n)
MOOD={
 'winter':dict(sun='ffc79a',se=.6,amb='8c9ee0',ae=.62,lamp=.5,haze='c9d4f4',hz=.62,ray=0,snow=1,vig=.6,ex=1.22),
 'night':dict(sun='7f9cff',se=.6,amb='5a58c8',ae=.62,lamp=.85,haze='4a3f9a',hz=.6,ray=0,snow=0,vig=.9,ex=1.3,sky=1),
 'forest':dict(sun='ffcf86',se=1.0,amb='9a86d0',ae=.62,lamp=0,haze='f2c48a',hz=.55,ray=1,snow=0,vig=1.,ex=1.0),
}
def scene(n):
    o=MOOD[n[3:]]; b=B(n); H,W=b.d.shape; k=4; b.obj|=b.cat==8
    lamp=rd(n,6)*o['lamp']; y,x=np.mgrid[:H,:W]
    def lit(al,L,La): return al*(hexc(o['amb'])*o['ae']+L[...,None]*hexc(o['sun'])*o['se']+La)
    a=ao(b,16,.85); c=lit(sat(b.alb,1.08),b.L,lamp)*np.where(b.troop,1,a)[...,None]
    h,w=H//k,W//k; ix=np.ix_(np.arange(h)*k+k//2,np.arange(w)*k+k//2)
    m=b.troop[ix]; idl=b.id[ix]; dl=b.d[ix]; al=np.round(sat(b.alb[ix],1.18)*9)/9
    Ll=b.L[ix]; Lq=np.where(Ll>.55,1.,np.where(Ll>.2,.55,.12)); la=np.round(lamp[ix]*5)/5
    cl=lit(al,Lq,la)*1.08+al*.17  # Figuren etwas anheben, damit sie sich abheben
    e=np.zeros(m.shape,bool); rim=np.zeros(m.shape,bool)
    for ax,sg in ((0,1),(0,-1),(1,1),(1,-1)):
        q=np.roll(idl,sg,ax); od=np.roll(dl,sg,ax); e|=m&(q!=idl)&(dl<=od+.05)
    cl[e]=cl[e]*.14+np.array([.05,.03,.10]); up=lambda q:np.repeat(np.repeat(q,k,0),k,1)
    mm=np.zeros((H,W),bool); full=np.zeros_like(c); mm[:h*k,:w*k]=up(m); full[:h*k,:w*k]=up(cl)
    i=nd.distance_transform_edt(b.troop,return_distances=False,return_indices=True); c=np.where(b.troop[...,None],c[i[0],i[1]],c); c=np.where(mm[...,None],full,c)
    w1=b.cat==1
    if w1.any():
        gl=noise(H,W,7,3)*noise(H,W,3,4); c[w1]+=smooth(.5,.72,gl)[w1][:,None]*(hexc(o['sun'])*.5+lamp[w1]*.5)
    win=(np.abs(b.alb-hexc('ffd879')).sum(-1)<.12)&(b.cat==2); c[win]=np.array([1.55,1.1,.5]); g=(b.cat==8)&~mm; c[g]=b.alb[g]*(.8+.35*b.L[g][:,None])
    c=mix(c,hexc(o['haze']),smooth(56,88,b.d)*o['hz'])
    c*=o['ex']; br=np.clip(c-.9,0,2); c=c+blur(br,6)*.6+blur(br,24)*.7
    if g.any():
        gg=np.zeros_like(c); gg[g]=b.alb[g]; c=c+blur(gg,8)*.3+blur(gg,34)*.45
    z=np.abs(np.linspace(-1,1,H)-.1)[:,None]*np.ones((1,W)); z=np.clip(z-.55,0,1)/.45
    c=mix(c,blur(c,2.4),smooth(0,.5,z)); c=mix(c,blur(c,5.5),smooth(.45,1,z))
    if o['ray']:
        ray=smooth(.5,.85,noise(H,W*2,130,9)[:,:W]); sh=nd.affine_transform(ray,np.array([[1,0],[.6,1]]),order=1,mode='nearest'); c+=sh[...,None]*np.linspace(.42,.03,H)[:,None,None]*np.array([1,.78,.42])
        r=np.random.default_rng(8)
        for _ in range(90):
            px,py=r.integers(8,W-12),r.integers(8,H-12); s=r.integers(3,6); c[py:py+s,px:px+s+2]=hexc(['e87a2c','f0b83c','c8482a'][r.integers(3)])*1.05
    if o['snow']:
        r=np.random.default_rng(8)
        for s,num,q in ((2,520,.75),(4,190,.9),(7,38,.6)):
            la2=np.zeros((H,W),np.float32)
            for _ in range(num): px,py=r.integers(0,W-8),r.integers(0,H-8); la2[py:py+s,px:px+s]=1
            la2=blur(la2,1.6) if s==7 else la2; c=mix(c,np.array([1.,1.,1.05]),la2*q)
    if o.get('sky'):
        r=np.random.default_rng(8)
        for _ in range(130):
            px,py=r.integers(8,W-8),r.integers(8,H-8); q=hexc(['8affea','ffd0f4','fff0a0'][r.integers(3)]); s=r.integers(1,3); c[py-s:py+s,px-s:px+s]+=q*.9; c[py-7:py+7,px-7:px+7]+=q*.07
    v=1-((x/W-.5)**2*1.1+(y/H-.5)**2)*o['vig']; c*=v[...,None]; c=c/(1+np.clip(c-.72,0,9)*.5); save(c,n)
def ps1(n):
    b=B(n); H,W=b.d.shape; c=b.alb*(hexc('8f98c0')*.66+b.L[...,None]*hexc('ffe8c4')*.72); c=sat(c,1.05)
    if not b.row:
        f=smooth(49,74,b.d)*.85; c=mix(c,hexc('6d7f9c'),f)
    c=np.floor(np.clip(c,0,1)*31+bayer(H,W)[...,None]*.98)/31
    im=save(c,n,4)
    if not b.row: im.crop((52,30,1652,930)).save(Z+n+'.png')
def voxel(n):
    b=B(n); a=ao(b,18,.72); c=sat(b.alb,1.1)*(hexc('9fb0ea')*.62+b.L[...,None]*hexc('fff0cf')*.66)*a[...,None]*1.12
    w=b.cat==1; c[w]=c[w]*.5+hexc('5cc4ee')*.55*(.75+.4*a[w][:,None])
    e=edges(b,.4)&b.troop; c[e]*=.72
    if not b.row: c=mix(c,hexc('cfe6f5'),smooth(48,70,b.d)*.4)
    save(c,n)
def real(n):
    b=B(n); H,W=b.d.shape; a=ao(b,20,1.15)*ao(b,7,.6)
    c=b.alb*(hexc('a2b6d8')*.68*a[...,None]+b.L[...,None]*hexc('ffdca4')*1.12*(.45+.55*a[...,None]))
    w=b.cat==1
    if w.any():
        y,x=np.mgrid[:H,:W]; r=noise(H*1,W,9,1)*.5+np.asarray(Image.fromarray(rng.random((H//3,W//14)).astype(np.float32)).resize((W,H),Image.BICUBIC))*.6
        sky=mix(np.broadcast_to(hexc('9fb6c4'),c.shape),hexc('4f7078'),y/H); wa=mix(np.broadcast_to(hexc('24403f'),c.shape),sky,np.clip(.25+r*.45,0,1)); wa*=(.62+.38*b.L)[...,None]
        shore=nd.distance_transform_edt(w); wa+= (smooth(7,0,shore+r*5)*.25)[...,None]; c[w]=wa[w]; gl=w&(r>.93); c[gl]+=.35
    rim=b.troop&(b.L>.55); c[rim]*=1.08; t=b.troop; c[t]=np.clip(sat(c[t][None],1.28)[0]*1.16,0,2)
    if not b.row:
        c=mix(c,hexc('c9c4ae')*.95,smooth(44,86,b.d)*.62)
        z=smooth(56,72,b.d); c=mix(c,blur(c,2.2),z)
        y,x=np.mgrid[:H,:W]; c*=(1.05-((x/W-.5)**2+(y/H-.5)**2)*.8)[...,None]
    c=np.clip(c*1.2,0,None); c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14)*.35+np.clip(c,0,1)*.65
    c=c+(c-blur(c,1.1))*.55; c+=rng.normal(0,.012,(H,W,1)); save(c,n)
def anime(n):
    b=B(n); H,W=b.d.shape; f=2
    t=(blur(b.L,1.0)>.3).astype(np.float32); t=blur(t,.8); alb=sat(b.alb,1.12)
    if not b.row:
        pass
    g=(b.cat==0); sm=blur(alb,1); alb=np.where(g[...,None],np.round(sm*14)/14*.5+sm*.5,alb)
    c=alb*mix(np.broadcast_to(hexc('9a8ee0'),alb.shape)*.92,np.array([1.03,1.01,.97]),t)
    hi=b.troop&(b.L>.88)&(b.n[...,1]>.35); c[hi]=np.clip(c[hi]*1.12+.10,0,1)
    w=b.cat==1
    if w.any():
        dist=nd.distance_transform_edt(w)+noise(H,W,40,2)*16; c[w]=mix(np.broadcast_to(hexc('46c8f5'),c.shape),hexc('2ba2e6'),smooth(40,150,dist))[w]
        c[w&(dist<14)]=1; c[w&(dist>24)&(dist<29)]=hexc('b9f1ff')
        ns=np.abs(noise(H,W*1,46,6)-.5); c[w&(ns<.018)&(dist>60)]=hexc('a9ecff')
    # Grasbueschel als kleine Pinselbogen
    im=Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)); dr=ImageDraw.Draw(im); green=g&(b.alb[...,1]>b.alb[...,0]*1.12)
    for _ in range(900 if not b.row else 260):
        x,y=rng.integers(20,W-20),rng.integers(20,H-20)
        if green[y,x] and green[y-10,x]:
            s=rng.integers(8,15)
            for k in(-1,0,1): dr.line([(x+k*5,y),(x+k*9,y-s+abs(k)*3)],fill=(66,150,88),width=4)
    c=np.asarray(im).astype(np.float32)/255
    e=edges(b,.55); e1=nd.binary_dilation(e,iterations=1); et=nd.binary_dilation(e&b.troop,iterations=2 if not b.row else 4)
    # Knicke in der Oberflaeche
    nx=np.abs(np.gradient(b.n[...,0],axis=1))+np.abs(np.gradient(b.n[...,1],axis=0)); cr=(nx>.42)&((b.cat==2)|b.troop)
    A=blur((e1).astype(np.float32),.7)[...,None]; c=c*(1-A)+A*hexc('3b2a55'); A=blur(cr.astype(np.float32),.7)[...,None]*.7; c=c*(1-A)+A*hexc('4a3560')
    A=blur(et.astype(np.float32),.7)[...,None]; c=c*(1-A)+A*hexc('24163c')
    save(c,n,1,(W//2,H//2))
def oil(n):
    b=B(n); H,W=b.d.shape; a=ao(b,20,1.0)
    c=sat(b.alb,1.2)*(hexc('6a70c0')*.62+b.L[...,None]*hexc('ffd590')*1.02)*a[...,None]
    w=b.cat==1; r=np.asarray(Image.fromarray(np.random.default_rng(3).random((H//9,W//70)).astype(np.float32)).resize((W,H),Image.BICUBIC)); c[w]=mix(mix(np.broadcast_to(hexc('2a6595'),c.shape),hexc('4f93bd'),smooth(.3,.7,r)),hexc('f3cf9c'),smooth(.8,1.0,r)*.8)[w]*(.6+.4*b.L[w][:,None])
    if not b.row: c=mix(c,hexc('d8b8a0'),smooth(46,80,b.d)*.6)
    src=(np.clip(c*1.12,0,1)*255); canvas=Image.fromarray((np.clip(blur(c,14)*.85,0,1)*255).astype(np.uint8)); hgt=np.zeros((H,W),np.float32)
    # Pinselabdruecke mit Borstenspur
    def brush(L,B_):
        y,x=np.mgrid[-1:1:B_*1j,-1:1:L*1j]; br=np.random.default_rng(L).random((B_,1))*.6+.4; m=np.clip((1-np.abs(y)**3)*(1-np.abs(x)**4)*1.6,0,1)*np.clip(br+.25*np.random.default_rng(L+1).random((B_,L)),0,1); return m.astype(np.float32)
    g=blur(lum(c),2.5); gy,gx=np.gradient(g); J=[blur(q,5) for q in (gx*gx,gx*gy,gy*gy)]; ang=.5*np.arctan2(2*J[1],J[0]-J[2])+math.pi/2; mag=np.sqrt(J[0]+J[2])
    can=np.asarray(canvas).astype(np.float32)
    k0=1 if not b.row else 1.0
    for ln,wd,num,sig,only in ((74,22,5200,7,0),(40,12,13000,3.2,0),(24,7,17000,1.6,1),(14,5,26000,.9,2),(9,4,15000,.6,3)):
        sb=np.stack([nd.gaussian_filter(src[...,i],sig) for i in range(3)],-1)
        if only==0: p=np.ones((H,W))
        elif only==1: p=.12+smooth(.002,.02,mag)+b.obj*.5
        elif only==2: p=.01+b.troop*1.+((b.cat==2)|(b.cat==6))*.45+(b.cat==3)*.1
        else: p=b.troop*1.+(b.cat==6)*.8+1e-9
        p=np.cumsum(p.ravel()); idx=np.searchsorted(p,rng.random(num)*p[-1]); ys,xs=np.divmod(idx,W)
        if only>=1:
            o=np.argsort(-b.d[ys,xs]); ys,xs=ys[o],xs[o]
        base=[np.asarray(Image.fromarray(brush(ln,wd)).rotate(-q*180/24,Image.BILINEAR,expand=True)) for q in range(24)]
        for y,x in zip(ys,xs):
            an=ang[y,x] if mag[y,x]>.0025 else .35+.8*math.sin(x*.006+y*.011)
            m=base[int(round(an/math.pi*24))%24]; mh,mw=m.shape; y0,x0=y-mh//2,x-mw//2; ya,xa=max(0,y0),max(0,x0); yb,xb=min(H,y0+mh),min(W,x0+mw)
            if yb<=ya or xb<=xa: continue
            mm=m[ya-y0:yb-y0,xa-x0:xb-x0]; col=sb[y,x]*(1+rng.uniform(-.07,.07))+rng.uniform(-5,5,3); al=mm[...,None]*.92
            can[ya:yb,xa:xb]=can[ya:yb,xa:xb]*(1-al)+col*al; hgt[ya:yb,xa:xb]=hgt[ya:yb,xa:xb]*(1-mm)+mm*(mm*.8+rng.uniform(0,.35))
    gy,gx=np.gradient(blur(hgt,.7)); li=np.clip(1+(-gx-gy)*1.1,.72,1.35); weave=1+.03*np.sin(np.arange(W)*1.6)[None]*np.sin(np.arange(H)*1.6)[:,None]
    out=can/255*(li*weave)[...,None]; save(sat(out,1.12),n)
def shadow(n):
    b=B(n); H,W=b.d.shape; f=2
    y,x=np.mgrid[:H,:W]; g=np.zeros((H,W,3),np.float32)
    z=smooth(38,64,b.d) if not b.row else y/H*0+.35
    top,mid,low=hexc('ffcf7a'),hexc('f08a5a'),hexc('7a3f78')
    ground=mix(mix(np.broadcast_to(hexc('eba884'),g.shape),hexc('f8cf98'),smooth(0,.5,z)),hexc('fff0c8'),smooth(.4,1,z))
    gl=np.exp(-(((x/W-.5)/.42)**2+((y/H-.42)/.5)**2)); ground=ground*(.72+.42*gl[...,None])
    sh=blur((b.L<.25).astype(np.float32),3); ground=mix(ground,hexc('a04a68'),sh*.32*(b.cat==0))
    # Weg heller, Fels und Hochebene dunkler
    way=(b.cat==0)&(b.alb[...,0]>b.alb[...,1]*1.08); ground=np.where(way[...,None],ground*1.08+.05,ground); st=(b.cat==0)&(np.abs(b.n[...,1])<.35)&(~way); ground=mix(ground,hexc('8a3a63'),blur((st).astype(np.float32),2)*0.0)
    c=ground
    w=b.cat==1; st=np.asarray(Image.fromarray(np.random.default_rng(4).random((H//16,W//160)).astype(np.float32)).resize((W,H),Image.BICUBIC)); c[w]=mix(np.broadcast_to(hexc('b98ab0'),c.shape),hexc('fff4d0'),smooth(.35,.8,st))[w]
    # Bauten und Baeume als gestaffelte Schattenrisse, ferne heller
    o=(b.cat==2)|(b.cat==3)|(b.cat==6); sil=mix(np.broadcast_to(hexc('3a1b4a'),g.shape),hexc('d98368'),smooth(40,68,b.d)*.92 if not b.row else z*0); c[o]=sil[o]
    win=(np.abs(b.alb-hexc('ffd879')).sum(-1)<.12)&(b.cat==2); c[win]=hexc('fff2b0')
    mist=smooth(.45,.8,noise(H,W*1,170,5))*smooth(42,60,b.d)*.45 if not b.row else z*0; c=mix(c,hexc('ffe0a8'),mist)
    t=b.troop; good=b.cat==4; c[t]=hexc('160c24')
    # Leuchtende Kennfarbe: nur die kraeftigen Farben der Figur
    mx=b.alb.max(-1); mn=b.alb.min(-1); sa=(mx-mn)/(mx+1e-4); skin=(b.alb[...,0]>.55)&(b.alb[...,1]>.4)&(b.alb[...,2]>.28)&(b.alb[...,0]>b.alb[...,1])&(sa<.55)&good
    brown=(b.alb[...,0]<.6)&(b.alb[...,0]>b.alb[...,1])&(b.alb[...,1]>b.alb[...,2])&(b.alb[...,0]<.56)
    acc=t&(sa>.6)&(mx>.42)&~skin&~brown; white=t&(sa<.2)&(mx>.8)
    ac=b.alb/(mx[...,None]+1e-4); ac=ac*(.42+.58*b.L[...,None])*(.75+.25*np.clip(b.n[...,1:2]+.5,0,1)); c[acc]=ac[acc]
    c[white]=(hexc('8f9cc8')*(.3+.7*b.L[...,None]))[white]
    fl=(b.cat==6)&(sa>.5)&(mx>.4)&~brown; c[fl]=(b.alb/mx[...,None])[fl]
    rim=np.clip(b.n[...,1]*1.2-.25,0,1)*t*~acc*~white; c+= (rim*.34)[...,None]*np.where(good[...,None],hexc('9fd0ff'),hexc('ff8a7a'))
    e=t&(np.roll(b.id,3,0)!=b.id)&(np.roll(b.d,3,0)>b.d); c[e]=np.where(good[e][:,None],hexc('e8f6ff'),hexc('ffb0a0'))
    gw=np.zeros_like(c); m=acc|fl; gw[m]=c[m]; c=c+blur(gw,7)*.55+blur(gw,24)*.35
    save(c,n,1,(W//2,H//2))
def stitch(n):
    b=B(n); H,W=b.d.shape; r2=np.random.default_rng(2)
    t=np.where(blur(b.L,.8)>.3,1.,.72); alb=sat(b.alb,1.0)*np.where(b.cat==0,.5+.5*t,t)[...,None]
    ink=['e9dcc0','2b2438','2f5fb0','6f9bd8','b8382f','e07a35','e8b93c','3f7a3c','7aa84a','a9c46a','6b4a30','a9794a','d8b98a','5c2f7a','9a5fc0','e58aa8','c9c6cf','8a8794','57b0a8','f7f0dc','7fb8d8','4c86b8','a8364f','cf9a6a']
    pal=np.stack([hexc(h) for h in ink]); c=snapc(alb,pal)
    gnd=(b.cat==0); lin=hexc('e4d3ae'); 
    # Boden: Leinen bleibt sichtbar, nur Wege, Ufer und Buesche sind gestickt
    green=gnd&(b.alb[...,1]>b.alb[...,0]*1.06)
    y,x=np.mgrid[:H,:W].astype(np.float32)
    ang=np.full((H,W),.12,np.float32); ang[b.cat==1]=.0; ang[b.cat==3]=1.25; ang[b.cat==2]=1.57
    idn=(b.id*137%19)/19.; ang=np.where(b.troop,1.1+idn*.5,ang)
    # Farbe steuert die Fadenrichtung, dadurch trennen sich Flaechen
    ci=(c*np.array([3,5,7])).sum(-1); ang=ang+np.where(b.obj,((ci*2.3)%1-.5)*1.3,0)
    wd=np.where(b.troop,2.3,3.6) if not b.row else np.full((H,W),3.4); ln=np.where(b.troop,8.,19.) if not b.row else np.full((H,W),13.)
    u=x*np.cos(ang)+y*np.sin(ang); v=-x*np.sin(ang)+y*np.cos(ang); vi=np.floor(v/wd); off=(vi*7.31%1)*ln; ui=np.floor((u+off)/ln); fu=(u+off)/ln-ui; fv=v/wd-vi
    uc=(ui+.5)*ln-off; vc=(vi+.5)*wd; sx=np.clip(uc*np.cos(ang)-vc*np.sin(ang),0,W-1).astype(int); sy=np.clip(uc*np.sin(ang)+vc*np.cos(ang),0,H-1).astype(int)
    same=(b.id[sy,sx]==b.id); sc=np.where(same[...,None],c[sy,sx],c)
    prof=np.sin(np.clip(fv,0,1)*math.pi)**.6; end=smooth(0,.14,fu)*smooth(1,.86,fu); jit=((ui*12.9898+vi*78.233)%1); tw=.5+.5*np.sin((u*1.9+v*2.4))
    sh=(.50+.52*prof)*(.72+.28*end)*(.93+.12*np.abs(jit))*(.93+.09*tw)
    st=sc*sh[...,None]*1.12+(prof*end)[...,None]**6*.05
    # Leinen
    wv=.90+.07*np.sin(x*math.pi/2.5)*np.sign(np.sin(y*math.pi/2.5))+.05*r2.random((H,W)); cloth=lin*wv[...,None]
    fill=~green&~b.sky; patch=green&(np.asarray(Image.fromarray(np.random.default_rng(3).random((H//34,W//120)).astype(np.float32)).resize((W,H),Image.BICUBIC))>.68); sparse=green&~patch&(((ui*5+vi*3)%23)<1)&(np.abs(fv-.5)<.38)
    out=np.where((fill|patch|sparse)[...,None],st,cloth)
    near=blur((b.obj).astype(np.float32),4)*(~b.obj); out*=(1-.28*near)[...,None]
    # Umriss als dunkle Kordel
    e=edges(b,.7); er=nd.binary_dilation(e&(b.troop|(b.cat==2)|(b.cat==6)|(b.cat==3)),iterations=1); cord=.75+.35*np.sin((x+y)*1.1); d=np.where(er[...,None],hexc('2b2034')*cord[...,None]*1.15,out)
    A=blur(er.astype(np.float32),.6)[...,None]; out=out*(1-A)+d*A
    if not b.row:
        # Zierborte
        m=34; bd=np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y)); k=bd<m; al=np.where((x<m)|(x>W-m),y,x); q=np.abs(((al/34)%1)-.5)*2; dia=np.abs(bd/m-.5)*2+q<.95
        bc=np.where(dia[...,None],hexc('e8b93c'),hexc('8f2f3a')); th=.62+.45*np.abs(np.sin((x+y)*.9)); out=np.where(k[...,None],bc*th[...,None],out); out=np.where(((bd>=m)&(bd<m+4))[...,None],hexc('2b2034'),out)
    save(out,n)
if __name__=='__main__':
    import os; os.makedirs(Z,exist_ok=True); f=sys.argv[1]
    if f.startswith('hd_'): scene(f)
    else:
        for n in (f,f+'_row'): globals()[f](n)
