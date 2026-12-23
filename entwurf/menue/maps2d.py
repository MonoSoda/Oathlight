import numpy as np, json, scipy.ndimage as nd, sys
sys.argv=['x']; exec(open('/tmp/claude-0/s/473829525900/scratchpad/bit8.py').read().split("W,H=320,180")[0])
from PIL import Image,ImageDraw
S='/tmp/claude-0/s/473829525900/scratchpad/'; W,H=594,242
SP2=[(.09,.80),(.23,.62),(.17,.30),(.36,.22),(.45,.50),(.43,.84),(.62,.80),(.70,.50),(.86,.27)]
N=[(int(14+x*400),int(16+y*200)) for x,y in SP2]
json.dump([[x/W,y/H] for x,y in N],open(S+'tp/nodes2d.json','w'))
def fb(s,seed,oc=3):
    o=0
    for k in range(oc):
        r=np.random.default_rng(seed+k).random((H//max(2,s>>k)+3,W//max(2,s>>k)+3)).astype(np.float32)
        o=o+np.asarray(Image.fromarray(r).resize((W,H),Image.BICUBIC))*.5**k
    return o/sum(.5**k for k in range(oc))
y,x=np.mgrid[:H,:W]; dn=np.full((H,W),1e9); 
for a,b in N: dn=np.minimum(dn,np.hypot(x-a,y-b))
e=np.maximum(abs(x-212)/222,abs(y-120)/118)+(fb(60,1)-.5)*.42; land=(e<.93)|(dn<13)
rv=abs(x-(130+16*np.sin(y*.045)+(fb(40,5)-.5)*20))
path=[]
for i in range(8):
    a,b=np.array(N[i],float),np.array(N[i+1],float); d=b-a; L=np.hypot(*d); q=np.array([-d[1],d[0]])/L*(9 if i%2 else -9)
    n=int(L/8); path.append([tuple((a+d*k/n+q*np.sin(np.pi*k/n)).astype(int)) for k in range(2,n-1)])
def raw(t,q):
    r=[l for l in t.strip('\n').split('\n')]; w=max(map(len,r)); a=np.zeros((len(r),w,4),np.uint8)
    for j,l in enumerate(r):
        for i,c in enumerate(l):
            if c!='.': a[j,i]=[*hx(q[c]),255]
    return a
def putc(c,s,px,py):
    h,w=s.shape[:2]; px-=w//2; py-=h
    for j in range(h):
        for i in range(w):
            if s[j,i,3] and 0<=py+j<H and 0<=px+i<W: c[py+j,px+i]=s[j,i,:3]
TOW='''
kk..kk..kk
kskkskkskk
kssssssddk
.kkkkkkkk.
..kssddk..
..ksssdk..
..kskddk..
..kssddk..
..ksssdk..
..kssddk..
.kssssddk.
.kssssddk.
kkkkkkkkkk'''
FIRE='''
....r.....
...rr..r..
..rror.r..
..rooorr..
.rrooyor..
.rooyyoor.
.royyyyor.
..oyyyyo..'''
CAS='''
......p.......p......
.....kpk.....kpk.....
.....kdk..p..kdk.....
..p..kdk.kpk.kdk..p..
.kpk.kddkkpkkddk.kpk.
.kdk.kdmkkdkkmdk.kdk.
.kdkkkddkdddkddkkkdk.
.kdkdkdddddddddkdkdk.
.kdddddddmdddddddddk.
.kdmddddddddddddddmk.
.kddddddkkkkkddddddk.
.kddddddkmmmkddddddk.
.kddddddkmmmkddddddk.
.kkkkkkkkkkkkkkkkkkk.'''
def stamp(t,q,k=1): a=raw(t,q); return np.repeat(np.repeat(a,k,0),k,1)
# 1: Weltkarte
q=x+(fb(30,7)-.5)*60; u=y+(fb(30,9)-.5)*50
z=np.zeros((H,W),int); z[(u>172)&(q>160)]=1; z[(u<85)&(q>118)]=2; z[q>240]=3; z[q>335]=4
G=[('5cb83c','48a030','76cc4c'),('4c8c5c','3c7850','60a068'),('e8f0fc','c8d8f0','fcfcfc'),('d0a040','b88830','e0b850'),('583878','482c68','684890')]
c=np.zeros((H,W,3),np.uint8); c[:]=hx('2860c0'); deep=nd.distance_transform_edt(~land)
c[deep>9]=hx('1c4ca8'); wv=((x//2+3*(y//6))%22<4)&(y%6==0)&(deep>3); c[wv]=hx('5090e0'); c[(deep>0)&(deep<=2)]=hx('a0dcf8')
f=fb(14,20,2); r=np.random.default_rng(2).random((H,W))
for k in range(5):
    m=land&(z==k); c[m]=hx(G[k][0]); c[m&(f+(((x+y)%2)*.05)>.6)]=hx(G[k][1]); c[m&(r>.975)]=hx(G[k][2]); c[m&(r<.012)]=hx(G[k][1])
bank=land&(nd.distance_transform_edt(land)<=2); c[bank]=np.where(z[bank][:,None]==4,hx('7a6890'),hx('f0dc98'))
rm=land&(rv<5); c[land&(rv<7)&(rv>=5)]=hx('e8d088'); c[rm]=hx('3878d8'); c[rm&((y+x//2)%9==0)]=hx('88c0f8')
T0='''
....kk....
...kGGk...
..kGGggk..
..kGgggk..
.kGgggxxk.
.kggggxxk.
kggggxxxxk
kkkkxxkkkk
...knnk...
...kkkk...'''
F0='''
....kk....
...kGgk...
...kggk...
..kGggxk..
..kgggxk..
.kGgggxxk.
.kkgggxkk.
.kGggxxxk.
kkkkkkkkkk
...knnk...'''
M0='''
........kk........
.......kwwk.......
......kwwwak......
.....kwwwaaak.....
.....kwmwmaak.....
....kmmmmdddak....
...kmmmmmddddk....
...kmmmmmdddddk...
..kmmmmmmmddddk...
.kmmmmmmmmdddddk..
.kmmmmmmmmddddddk.
kkkkkkkkkkkkkkkkkk'''
B=dict(k='181828',n='7a4a20',w='fcfcfc',a='c0c8e0')
TR=[[(T0,'50c838','30982c','1c6c28'),(F0,'50b050','208040','105c38')],[(T0,'509868','306c50','1c4c40'),(F0,'488868','285c50','183c3c')],[(F0,'fcfcfc','68a8a8','387080')]*2,[(T0,'f8a840','e07020','a04010'),(T0,'f8d850','e0a828','a06818')],[(T0,'a058c0','703090','481860'),(F0,'8848b0','582880','381458')]]
Mt=[('b09878','806850'),('88a090','607868'),('b8c8e8','8098c8'),('c89868','987048'),('705090','483068')]
g=np.random.default_rng(11); O=[]; mg=fb(46,31,2)
bad=lambda a,b,d: not(12<b<H-2) or not land[b,a] or not land[min(b+3,H-1),a] or rv[b,a]<13 or dn[b,a]<d or min(np.hypot(a-p[0],b-p[1]) for s in path for p in s)<11
for _ in range(5200):
    a,b=int(g.integers(4,430)),int(g.integers(8,H-3)); hi=mg[b,a]>.585
    if bad(a,b,24 if hi else 17): continue
    if any(abs(a-o[2])<(13 if hi else 8) and abs(b-o[0])<(8 if hi else 6) for o in O): continue
    k=z[b,a]
    if hi: s=raw(M0,dict(B,m=Mt[k][0],d=Mt[k][1],**({'w':'d8a0f0','a':'9060b0'} if k==4 else {})) )
    elif mg[b,a]<.53: t=TR[k][g.integers(2)]; s=raw(t[0],dict(B,G=t[1],g=t[2],x=t[3]))
    else: continue
    O.append((b,s,a))
def finish(c,O,stone,dark,firec,cas,dots):
    for i,s in enumerate(path):
        for a,b in s:
            cc,ed=dots[0] if i<2 else dots[1]
            c[b-2:b+2,a-2:a+3]=hx(ed); c[b-1:b+1,a-1:a+2]=hx(cc)
    for i,(a,b) in enumerate(N):
        if i==8: O.append((b+10,stamp(CAS,cas,2),a)); continue
        t=stamp(TOW,stone if i<=2 else dark,2)
        if i<2: ff=stamp(FIRE,firec,2); t2=np.zeros((t.shape[0]+14,t.shape[1],4),np.uint8); t2[14:]=t; m=ff[...,3]>0; t2[:16][m]=ff[m]; t=t2
        O.append((b+8,t,a))
    cap=spr('captain'); O.append((N[2][1]+11,cap,N[2][0]+19))
    for b,s,a in sorted(O,key=lambda o:o[0]): putc(c,s,a,b)
st=dict(k='181828',s='f0e0b8',d='c0a070'); dk=dict(k='181828',s='9890b0',d='686088'); fr=dict(r='e84010',o='fc9020',y='fcf080')
finish(c,O,st,dk,fr,dict(k='100818',d='382050',p='e060a0',m='f070fc'),(('fcd840','804000'),('fcfcfc','404060')))
Image.fromarray(c).save(S+'tp/t_map8.png')
# 2: Pergament
f=fb(80,50,5); p=np.zeros((H,W,3)); p[:]=hx('e2c48e'); p*=(.86+.26*f)[...,None]; p+=(np.random.default_rng(1).random((H,W,1))-.5)*9
dl=nd.distance_transform_edt(~land); di=nd.distance_transform_edt(land); ink=np.array(hx('5a3418'),float)
p[~land]*=np.array([.86,.92,.95])
for lo in (4,8,13): m=(dl>lo-1)&(dl<=lo)&((x+y)%(3 if lo>4 else 9)!=0); p[m]=p[m]*.6+ink*.4
p[(dl>0)&(dl<=1.5)]=ink
p[land&(rv<5)]*=np.array([.62,.78,.86]); p[land&(rv>=4.5)&(rv<5.6)]=ink
for k,cc in ((1,(.86,.95,.84)),(2,(1.07,1.1,1.22)),(3,(1.03,.88,.68)),(4,(.66,.54,.70))): p[land&(z==k)&~(rv<5)]*=np.array(cc)
O=[]; iq=dict(k='5a3418',w='f4e0b4',a='cfa970',n='5a3418')
for _ in range(5200):
    a,b=int(g.integers(4,430)),int(g.integers(8,H-3)); hi=mg[b,a]>.575
    if bad(a,b,24 if hi else 17): continue
    if any(abs(a-o[2])<(15 if hi else 10) and abs(b-o[0])<(9 if hi else 8) for o in O): continue
    k=z[b,a]
    if hi: O.append((b,raw(M0,dict(iq,m='ecd09a' if k!=4 else 'a4809a',d='b98a52' if k!=4 else '6e4a68')),a))
    elif mg[b,a]<.50: t=(T0,F0)[g.integers(2)] if k!=2 else F0; cl=[('d8c07c','b89c58','8c7440'),('b8b880','90945c','68703c'),('fcf4dc','d8ccb0','a89c84'),('eca860','cc7c38','9c5420'),('9c6c98','744870','4c2c50')][k]; O.append((b,raw(t,dict(iq,G=cl[0],g=cl[1],x=cl[2])),a))
p=np.clip(p,0,255).astype(np.uint8)
finish(p,O,dict(k='4a2810',s='fcecc4',d='d8b078'),dict(k='4a2810',s='c0a07c',d='947450'),dict(r='b82810',o='e87020',y='fcd860'),dict(k='28101c',d='5c3450',p='b83050',m='f08cd0'),(('c82c18','c82c18'),('8a5a30','8a5a30')))
# Rand verbrannt, Kompass
ed=np.minimum(np.minimum(x,W-1-x),np.minimum(y,H-1-y))+(fb(20,70)-.5)*14
pp=p.astype(float); pp[ed<9]*=.62; pp[ed<5]*=.55; p=np.clip(pp,0,255).astype(np.uint8); p[ed<1.5]=hx('1c1020')
Image.fromarray(p).save(S+'tp/t_perg.png')
o=Image.new('RGB',(W*2,H*4)); 
for i,n in enumerate(('map8','perg')): o.paste(Image.open(S+f'tp/t_{n}.png').resize((W*2,H*2),Image.NEAREST),(0,i*H*2))
o.save(S+'d.png')
