# Schriftzug als Bild: spitze Umrisse, gemeisselte Flaechen, Flamme im O. python3 logo.py
import numpy as np, math, sys
from concurrent.futures import ProcessPoolExecutor
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen
from shapely.geometry import Polygon, LineString, Point, box
from shapely.ops import unary_union
from shapely import affinity as af
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur
from PIL import Image, ImageDraw
def glyphs(path,word,track=0):
    t=TTFont(path); gs=t.getGlyphSet(); cm=t.getBestCmap(); x=0; out=[]
    for ch in word:
        g=cm[ord(ch)]; pen=DecomposingRecordingPen(gs); gs[g].draw(pen); rings=[]; cur=[]
        for op,a in pen.value:
            if op=='moveTo': cur=[a[0]]
            elif op=='lineTo': cur.append(a[0])
            elif op=='curveTo':
                p0=cur[-1]; 
                for i in range(1,11):
                    k=i/10; cur.append(tuple((1-k)**3*p0[j]+3*(1-k)**2*k*a[0][j]+3*(1-k)*k*k*a[1][j]+k**3*a[2][j] for j in(0,1)))
            elif op=='qCurveTo':
                pts=list(a); p0=cur[-1]
                for i in range(len(pts)-1):
                    c=pts[i]; e=pts[i+1] if i==len(pts)-2 else tuple((pts[i][j]+pts[i+1][j])/2 for j in(0,1))
                    for s in range(1,9):
                        k=s/8; cur.append(tuple((1-k)**2*p0[j]+2*(1-k)*k*c[j]+k*k*e[j] for j in(0,1)))
                    p0=e
            elif op in('closePath','endPath') and len(cur)>2: rings.append(cur)
        shape=Polygon()
        for r in rings: shape=shape.symmetric_difference(Polygon(r).buffer(0)) if not overlap(rings) else shape.union(Polygon(r).buffer(0)) if area(r)*area(rings[0])>0 else shape.difference(Polygon(r).buffer(0))
        out.append(af.translate(shape,x,0)); x+=gs[g].width+track
    return [af.scale(o,1,-1,origin=(0,0)) for o in out]
def area(r): return sum(r[i-1][0]*r[i][1]-r[i][0]*r[i-1][1] for i in range(len(r)))
def overlap(r): return len(r)>1
def runes():
    W=1.95
    def st(p,w=W,close=False): 
        l=LineString(p+[p[0],p[1]] if close else p); return l.buffer(w/2,cap_style=2,join_style=2,mitre_limit=6)
    def cut(x,y0,y1,w=W,up=.55,dn=.55): # Stab mit schraegen Enden
        return Polygon([(x-w/2,y0+up),(x+w/2,y0-up),(x+w/2,y1-dn),(x-w/2,y1+dn)])
    def O(w,h=10,t=0): return st([(w/2,t),(w,t+h*.3),(w,t+h*.7),(w/2,t+h),(0,t+h*.7),(0,t+h*.3)],close=True)
    def A(w): return unary_union([Polygon([(w/2-1.05,-.9),(w/2+1.05,-.9),(w+1.1,10.6),(w-1.25,10.0),(w/2,2.6),(1.05,10.6),(-1.3,10.0)]),st([(w*.17,6.6),(w/2,8.0),(w*.83,6.6)],1.35)])
    def T(w,long=0): return unary_union([Polygon([(-.9,.1),(-.2,-.9),(w+1.0,-.9),(w+.5,1.1),(w-.7,2.1),(w-1.3,.95),(1.1,.95),(.3,2.1),(-.5,1.5)]),Polygon([(w/2-W/2,0),(w/2+W/2,0),(w/2+W/2,9.4+long),(w/2,11+long*1.6),(w/2-W/2,9.4+long)])])
    def H(w): return unary_union([cut(0,-.4,10.2),cut(w,-.4,10.2),st([(0,4.0),(w,6.2)],1.6)])
    def L(w): return unary_union([cut(0,-.4,9.9,dn=0),Polygon([(-W/2,8.7),(w-.4,8.7),(w+.5,9.8),(w-.4,10.9),(-W/2,10.9)])])
    def I(): return unary_union([cut(0,-.4,10.2)])
    def G(w): return st([(w+.15,3.1),(w/2,0),(0,3),(0,7),(w/2,10),(w,7.2),(w,5.2),(w*.42,5.2)],W)
    seq=[(O(7.4,14,-2),7.4),(A(6.6),6.6),(T(6),6),(H(5.4),5.4),(L(3.6),3.6),(I(),0),(G(6.2),6.2),(H(5.4),5.4),(T(6,3.2),6)]
    gap=[2.3,1.9,2.5,3.2,2.9,3.2,3.2,2.4,0]; x=0; out=[]
    for (s,w),g in zip(seq,gap): out.append(af.translate(s,x,0)); x+=w+g
    return out
def flame(cx,cy,h,k=1.0):
    pts=[]
    for i in range(60):
        a=i/60*math.tau; y=math.cos(a); x=math.sin(a)*(.36 if y<0 else .36*(1-y)**.75)
        if y>0: x+=.1*math.sin(y*3)*y
        pts.append((cx+x*h*k,cy-y*(.62 if y>0 else .36)*h*k+h*.1*(1-k)))
    return Polygon(pts)
def sharp_flame(cx,cy,h,k=1.0):
    p=[(0,-.72),(.13,-.42),(.10,-.24),(.24,-.38),(.34,.05),(.18,.33),(0,.42),(-.18,.33),(-.33,.06),(-.22,-.20),(-.12,-.10),(-.10,-.40)]
    return Polygon([(cx+x*h*k,cy+y*h*k+h*.1*(1-k)) for x,y in p])
C=lambda s: np.array([int(s[i:i+2],16) for i in(0,2,4)])/255
def bau(a):
    name,src,opt=a; parts=runes() if src=='runen' else glyphs(f'ttf/{src}.ttf',opt.get('word','Oathlight'),opt.get('track',0))
    allp=unary_union(parts); b=allp.bounds; SS=2; WID=1320*SS; pad=70*SS
    k=(WID-2*pad)/(b[2]-b[0]); mh=opt.get('maxh',300)*SS; k=min(k,mh/(b[3]-b[1]))
    HGT=int((b[3]-b[1])*k+2*pad); ox=(WID-(b[2]-b[0])*k)/2
    tr=lambda s: af.translate(af.scale(af.translate(s,-b[0],-b[1]),k,k,origin=(0,0)),ox,pad)
    word=tr(allp); O=tr(parts[0])
    def mask(sh):
        im=Image.new('L',(WID,HGT)); d=ImageDraw.Draw(im)
        for g in getattr(sh,'geoms',[sh]):
            if g.is_empty: continue
            d.polygon([tuple(map(float,p)) for p in g.exterior.coords],fill=255)
            for r in g.interiors: d.polygon([tuple(map(float,p)) for p in r.coords],fill=0)
        return np.asarray(im)/255.
    rgb=np.zeros((HGT,WID,3)); al=np.zeros((HGT,WID))
    def lay(m,c):
        nonlocal rgb,al
        c=np.asarray(c); c=c if c.ndim==3 else c[None,None]; rgb=rgb*(1-m[...,None])+c*m[...,None]; al=al*(1-m)+m
    buf=lambda r:word.buffer(r*SS,join_style=2,mitre_limit=2.6)
    lay(blur(np.roll(mask(buf(24)),16*SS,0),7*SS)*.45,C('000000')); lay(np.roll(mask(buf(24)),7*SS,0),C('170a20')); lay(mask(buf(24)),C('2a1030')); lay(mask(buf(15)),C('8a2c30')); lay(mask(buf(9)),C('220c28'))
    m=mask(word); d=edt(m>.5); cap=opt.get('cap',13)*SS; h=np.minimum(d,cap); h=blur(h,.8*SS)
    gy,gx=np.gradient(h); n=np.dstack([-gx,-gy,np.full_like(gx,.75)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
    L=np.array([-.45,-.72,.53]); L/=np.linalg.norm(L); li=(n@L)
    y0,y1=word.bounds[1],word.bounds[3]; t=np.clip((np.arange(HGT)-y0)/(y1-y0),0,1)[:,None,None]
    base=C('fff0b0')*(1-t)+C('f0a838')*t; base=np.where(t>.55,base*(1-(t-.55)*.55),base)
    s=np.clip(.38+.80*li,0.15,1.25)[...,None]; c=base*s+np.clip(li-.86,0,1)[...,None]*2.2*C('fffbe0'); c=c*np.array([1,.97+.0,.92])
    lay(m,np.clip(c,0,1)); 
    # Flamme im O
    hole=[r for g in getattr(O,'geoms',[O]) for r in g.interiors]; 
    if hole and opt.get('flame',True):
        q=max((Polygon(r) for r in hole),key=lambda p:p.area); cx,cy=q.centroid.coords[0]; hh=q.bounds[3]-q.bounds[1]; ww=q.bounds[2]-q.bounds[0]; fh=min(hh*.78,ww*1.25)
        for kk,col in((1.18,'2a1030'),(1,'ff9a2a'),(.62,'fff2b0')): lay(mask(sharp_flame(cx,cy+fh*.10,fh,kk)),C(col))
    im=Image.fromarray((np.dstack([np.clip(rgb/np.maximum(al,1e-4)[...,None],0,1) if False else np.clip(rgb,0,1),np.clip(al,0,1)])*255).astype('uint8'),'RGBA').resize((WID//SS,HGT//SS),Image.LANCZOS)
    im.save(f'logo_{name}.png'); return name,im.size
V=[]
if __name__=='__main__':
    with ProcessPoolExecutor(4) as e:
        for r in e.map(bau,V): print(r)
    o=Image.new('RGB',(1340,4*330),(70,84,120))
    for i,v in enumerate(V):
        a=Image.open(f'logo_{v[0]}.png'); a.thumbnail((650,310)); o.paste(a,(i%2*670+10,i//2*330+10),a)
    o.save('../c.png')
