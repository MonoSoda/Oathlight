import json
from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/473829525900/scratchpad/'; W,H=640,264
FP=S+'font/package/files/pixelify-sans-latin-%d-normal.woff'
F=lambda s,w=600: ImageFont.truetype(FP%w,s)
J=lambda s: ImageFont.truetype(S+'font/jersey-15/package/files/jersey-15-latin-400-normal.woff',s)
Q={}; KEEP=[]
def bg(n,top=50): return Image.open(S+f'tp/t_{n}.png').convert('RGB')
def text(d,xy,t,f,c,o='#141020',a='lt',r=1):
    if r==1: Q.setdefault(id(d._image),[]).append((xy,t,f.size,c,o,a)); return
    x,y=xy
    for i in range(-r,r+1):
        for j in range(-r,r+2): d.text((x+i,y+j),t,font=f,fill=o,anchor=a)
    d.text((x,y),t,font=f,fill=c,anchor=a)
def draw(im): d=ImageDraw.Draw(im); d.fontmode='1'; d._image=im; KEEP.append(im); return d
def logo(im,cx,y,s=52,a='mt'):
    f=F(s,700); d=draw(im); text(d,(cx,y),'Oathlight',f,'#ffd45c','#2a1430',a,2)
    m=Image.new('1',im.size); e=ImageDraw.Draw(m); e.fontmode='1'; e.text((cx,y),'Oathlight',font=f,fill=1,anchor=a)
    b=m.getbbox(); g=Image.new('RGB',im.size)
    for yy in range(b[1],b[3]):
        k=(yy-b[1])/(b[3]-b[1]); ImageDraw.Draw(g).line((0,yy,W,yy),fill='#fff6c8' if k<.3 else '#ffd45c' if k<.6 else '#f09a34' if k<.85 else '#c86428')
    im.paste(g,(0,0),m); return b
IC=dict(camp='''
....r.....
...roo....
..rooyo...
..royyo...
.kkkkkkk..
.kwwwwwk..
..kwwwk...
..kwwwk...
..kwwwk...
.kwwwwwk..
.kkkkkkk..''',book='''
..........
.kkkk.kkkk
kwwwwkwwwk
kwbbwkwbbk
kwwwwkwwwk
kwbbwkwbbk
kwwwwkwwwk
kwbbwkwbbk
kwwwwkwwwk
.kkkkkkkk.
..........''',shield='''
kkkkkkkkk.
kbbbwbbbk.
kbbbwbbbk.
kbbbwbbbk.
kwwwywwwk.
kbbbwbbbk.
kbbbwbbbk.
.kbbwbbk..
..kbwbk...
...kwk....
....k.....''',gear='''
....kk....
.kkkggkkk.
.kggggggk.
.kggkkggk.
kkgk..kgkk
kggk..kggk
kkgk..kgkk
.kggkkggk.
.kggggggk.
.kkkggkkk.
....kk....''',door='''
.kkkkkkk..
.knnnnnk..
.knnnnnk..
.knnnnnk..
.knnnnnk..
.knnnynk..
.knnnnnk..
.knnnnnk..
.knnnnnk..
.knnnnnk..
.kkkkkkk..''')
PC=dict(k='#181424',r='#e84010',o='#fc9020',y='#fce070',w='#f8ecd0',b='#3c6cc8',g='#b8bccc',n='#a0602c')
def icon(im,n,x,y,k=2):
    d=ImageDraw.Draw(im)
    for j,l in enumerate(IC[n].strip('\n').split('\n')):
        for i,c in enumerate(l):
            if c!='.': d.rectangle((x+i*k,y+j*k,x+i*k+k-1,y+j*k+k-1),fill=PC[c])
M=[('camp','Kampagne'),('book','Tutorial'),('shield','Wellenmodus'),('gear','Optionen'),('door','Beenden')]
def box(d,r,fill,edge,hi):
    x,y,u,v=r; d.rectangle((x+1,y,u-1,v),fill='#141020'); d.rectangle((x,y+1,u,v-1),fill='#141020')
    d.rectangle((x+1,y+1,u-1,v-1),fill=edge); d.rectangle((x+3,y+3,u-3,v-3),fill=fill); d.line((x+2,y+1,u-2,y+1),fill=hi)
def m1():
    im=bg('a'); d=draw(im); logo(im,132,6,46)
    for i,(k,t) in enumerate(M):
        y=60+i*39; s=i==0
        for x in (42,220): d.rectangle((x,y-8,x+2,y),fill='#6a6478')
        box(d,(22,y,242,y+31),'#8a5228' if not s else '#b8742c','#5c3218' if not s else '#ffd45c','#c88848')
        for g in (9,16,24): d.line((26,y+g,238,y+g),fill='#7a4520' if not s else '#a86424')
        icon(im,k,32,y+5); text(d,(64,y+16),t,F(20),'#fff0c8',a='lm')
    return im
def m2():
    im=bg('s3',44); d=draw(im); logo(im,290,12,60)
    w=122
    for i,(k,t) in enumerate(M):
        x=9+i*(w+3); s=i==0
        box(d,(x,196,x+w-1,254),'#1c2c78' if not s else '#3454c0','#f4f0ff' if s else '#a8b0dc','#ffffff')
        icon(im,k,x+w//2-10,201); text(d,(x+w//2,240),t,F(17),'#ffffff' if not s else '#ffe070',a='mm')
    return im
def m3():
    im=bg('c',56); d=draw(im); logo(im,320,8,46)
    cs=['#c03838','#3464b8','#7a3ca8','#38805c','#5c5468']
    d.rectangle((14,66,626,71),fill='#3c2418'); d.rectangle((14,67,626,68),fill='#a86c38')
    for i,(k,t) in enumerate(M):
        x=22+i*122; b=208 if i else 226; c=cs[i]
        p=[(x,70),(x+107,70),(x+107,b),(x+80,b-14),(x+53,b),(x+26,b-14),(x,b)]
        d.polygon(p,fill=c); d.line(p+[p[0]],fill='#141020',width=2); d.line((x+5,73,x+5,b-10),fill='#ffd45c'); d.line((x+102,73,x+102,b-10),fill='#ffd45c')
        icon(im,k,x+39,88,3); text(d,(x+54,150),t,F(16),'#fff4d8',a='mm')
        if i==0: text(d,(x+54,176),'Mission 3',F(13),'#ffd45c',a='mm')
    return im
def titel(n,top,cx,y,s,tx):
    im=bg(n,top); logo(im,cx,y,s); d=draw(im); text(d,(tx,250),'Tippen zum Starten',F(16),'#ffffff',a='mm'); return im
def karte(n,nodes,st):
    im=Image.open(S+f'tp/t_{n}.png').convert('RGB'); w,h=im.size; d=draw(im)
    P=[(x*w,y*h) for x,y in json.load(open(S+'tp/'+nodes))]
    for i,(x,y) in enumerate(P):
        if i==8: continue
        yy=int(min(y+(15 if 'raw' in nodes else 16),h-9)); c='#ffd45c' if i<2 else '#ffffff' if i==2 else '#b8b4c8'
        text(d,(int(x),yy),str(i+1),F(13),c,a='mm')
    fill,edge,hi,ink,sub,o=st; x0=432; box(d,(x0,14,w-10,h-14),fill,edge,hi)
    text(d,(x0+12,26),'Mission 3',F(14),sub,o); text(d,(x0+12,44),'Die Kristall-',F(19),ink,o); text(d,(x0+12,64),'straße',F(19),ink,o)
    for k,l in enumerate(('Wetter: Nebel','Ziel: Wagen','beschützen','','Türme: 2 von 9')): text(d,(x0+12,96+k*17),l,F(14,500),ink,o)
    box(d,(x0+12,190,w-22,218),'#c83c30','#ffd45c','#ffe8a0'); text(d,((x0+w-10)//2,204),'Aufbrechen',F(17),'#ffffff',a='mm')
    return im
def sheet(ims,labels,out,cols=1,k=3):
    w,h=ims[0].size; w*=k; h*=k; g=16; b=56; rows=-(-len(ims)//cols)
    o=Image.new('RGB',(cols*(w+g)+g,rows*(h+b+g)+g),'#1a1626'); d=ImageDraw.Draw(o)
    for i,(im,l) in enumerate(zip(ims,labels)):
        x=g+i%cols*(w+g); y=g+i//cols*(h+b+g); d.text((x+4,y+b//2),l,font=J(45),fill='#ffd45c',anchor='lm'); q=im.resize((w,h),Image.NEAREST); e=ImageDraw.Draw(q)
        for (tx,ty),t,z,c,oc,a in Q.get(id(im),[]):
            f=J(round(z*k*1.12/7.5)*7.5 if z>14 else z*k*1.1); X,Y=tx*k,ty*k
            for dx in (-k,0,k):
                for dy in (-k,0,k,int(k*1.7)): e.text((X+dx,Y+dy),t,font=f,fill=oc,anchor=a)
            e.text((X,Y),t,font=f,fill=c,anchor=a)
        o.paste(q,(x,y+b))
    o.save(S+'zeigen/'+out)
sheet([titel('a',44,160,24,56,160),titel('b',10,210,20,60,540),titel('c',40,320,12,56,140)],['1A  Abendrot am Lagerfeuer','1B  Nacht am großen Leuchtturm','1C  Morgen über dem Dorf'],'1_titelbild.png')
sheet([m1(),m2(),m3()],['2A  Holztafeln','2B  Klassische Spielfenster','2C  Banner'],'2_menue.png')
sheet([karte('map','raw_map.png.json',('#24385c','#c8964a','#f0cf86','#ffffff','#ffd45c','#141020')),karte('map8','nodes2d.json',('#1c2c78','#f4f0ff','#ffffff','#ffffff','#ffe070','#141020')),karte('perg','nodes2d.json',('#ecd2a0','#7a4a24','#fff0cc','#4a2810','#a02c18','#ecd2a0'))],['3A  Modell-Landschaft in 3D','3B  Bunte Weltkarte','3C  Alte Pergamentkarte'],'3_kampagne.png')
P=[bg('s%d'%i,38) for i in range(6)]
sheet(P,['Start: noch kein General besiegt','1. General besiegt','2. General besiegt','3. General besiegt','4. General besiegt: kurz vor dem Endboss','Vharoth bezwungen'],'4_fortschritt.png',2,2)
