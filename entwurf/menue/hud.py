S='/tmp/claude-0/s/473829525900/scratchpad/'
exec(open(S+'mock.py').read().split('def m1():')[0])
IC.update(all='''
.kkkkkkkk.
kwwkwwkwwk
kwwkwwkwwk
kbbkbbkbbk
kbbkbbkbbk
kwwkwwkwwk
kwwkwwkwwk
.kkkkkkkk.''',multi='''
kkkkkkk...
kwwkwwk...
kwwkwwk...
kbbkbbkkk.
kbbkbkkyk.
kwwkkkkykk
kwwkkyyyyk
.kkkkkkykk
.....kkyk.
......kkk.''',eye='''
...kkkk...
.kkwwwwkk.
kwwwkkwwwk
kwwkbbkwwk
kwwkbbkwwk
kwwwkkwwwk
.kkwwwwkk.
...kkkk...''',crown='''
k...kk...k
kk.kyyk.kk
kykkyykkyk
kyykyykyyk
kyyyyyyyyk
kyryyyyryk
kyyyyyyyyk
kkkkkkkkkk''',star='''
....kk....
...kyyk...
...kyyk...
kkkkyykkkk
kyyyyyyyyk
.kyyyyyyk.
..kyyyyk..
.kyyyyyyk.
.kyykkyyk.
.kkk..kkk.''',arrow='''
..kk......
..kyk.....
..kyyk....
..kyyyk...
..kyyyyk..
..kyyyyk..
..kyyyk...
..kyyk....
..kyk.....
..kk......''',pause='''
kkkk..kkkk
kwwk..kwwk
kwwk..kwwk
kwwk..kwwk
kwwk..kwwk
kwwk..kwwk
kwwk..kwwk
kkkk..kkkk''',volley='''
kkk...kkk.
kwwk.kwwk.
kwwwkwwwk.
.kwnkkwnk.
..knnkknnk
...knnkkkk
....knk...
.....k....''')
import json
rein=Image.open(S+'pf/rein_2376.png').convert('RGB'); X0=620; Y0=252; K=3
k0=2376/X0; rein=rein.crop((0,0,2376,int(Y0*k0))).resize((X0,Y0),Image.BOX)
CMD=[('all','Alle'),('multi','Mehrere'),('eye','Lauern'),('crown','Hauptmann'),('star','Fähigkeiten'),('arrow','Einklappen')]
def wood(d,r,on=False):
    x,y,u,v=r; box(d,r,'#b8742c' if on else '#8a5228','#ffd45c' if on else '#5c3218','#c88848')
    for g in range(y+8,v-4,8): d.line((x+4,g,u-4,g),fill='#a86424' if on else '#7a4520')
    for a,b in ((x+4,y+4),(u-5,y+4),(x+4,v-5),(u-5,v-5)): d.rectangle((a,b,a+1,b+1),fill='#d8d0c0')
def rpg(d,r,on=False): box(d,r,'#3454c0' if on else '#1c2c78','#f4f0ff' if on else '#a8b0dc','#ffffff')
def stone(d,r,on=False):
    x,y,u,v=r; box(d,r,'#6c7088' if on else '#4c5068','#ffd45c' if on else '#8c90a8','#c4c8d8')
    d.line((x+3,v-3,u-3,v-3),fill='#30344a'); d.line((x+3,v-4,u-3,v-4),fill='#30344a')
def shield(d,r,on=False,c='#3464b8'):
    x,y,u,v=r; m=(x+u)//2
    for g,cc in ((0,'#141020'),(1,'#ffd45c' if on else '#c8964a'),(3,c)):
        d.polygon([(x+g,y+g),(u-g,y+g),(u-g,v-14-g//2),(m,v-g),(x+g,v-14-g//2)],fill=cc)
    d.line((x+4,y+4,u-4,y+4),fill='#ffffff')
COL=['#3464b8','#38805c','#7a3ca8','#c08020','#c03838','#5c5468']
def panel(d,k,r,on=False): dict(A=wood,B=rpg,C=wood,D=stone)[k](d,r,on)
def minimap(im,x,y,s):
    m=Image.open(S+'shots9/fold_2376.png').convert('RGB').crop((2235,14,2362,142)).resize((s,s),Image.LANCZOS); im.paste(m,(x,y))
def game(k):
    im=rein.copy(); d=draw(im)
    if k=='D':
        stone(d,(0,184,619,251)); d.rectangle((0,181,619,184),fill='#141020'); d.line((0,185,619,185),fill='#ffd45c')
        stone(d,(5,189,67,247)); minimap(im,9,192,54)
        stone(d,(72,189,190,247)); q=Image.open('/home/user/Romulus/oathlight/icons/captain.png').convert('RGBA').resize((38,38),Image.LANCZOS); im.paste(q,(78,199),q)
        text(d,(120,200),'Hauptmann',F(12),'#ffd45c'); d.rectangle((120,220,182,226),fill='#141020'); d.rectangle((121,221,170,225),fill='#5cd050'); text(d,(120,231),'Schwert 24',F(10),'#ffffff')
        for i in range(3): stone(d,(196,190+i*19,216,207+i*19)); text(d,(206,199+i*19),str(i+1),F(12),'#ffffff',a='mm')
        for i,(ic,t) in enumerate(CMD): 
            x=222+i*66; stone(d,(x,190,x+62,246),i==4); icon(im,ic,x+21,196); text(d,(x+31,237),t,F(11),'#fff0c8',a='mm')
        stone(d,(586,6,614,34)); icon(im,'pause',590,12)
        stone(d,(6,6,186,40)); a,b=12,14
    else:
        panel(d,k,(6,6,186,40)); a,b=12,14
        panel(d,k,(558,6,614,62)); minimap(im,561,9,50)
        for i in range(3):
            r=(486+i*23,44,506+i*23,64)
            (shield(d,(r[0],r[1],r[2],r[3]+4),False,'#5c5468') if k=='C' else panel(d,k,r)); text(d,(r[0]+10,r[1]+10),str(i+1),F(12),'#ffffff',a='mm')
        r=(522,6,554,40); shield(d,(522,6,554,42),False,'#5c5468') if k=='C' else panel(d,k,(524,8,553,37)); icon(im,'pause',528,14)
        for i,(ic,t) in enumerate(CMD):
            x=302+i*53; on=i==4
            if k=='C': shield(d,(x+6,192,x+44,236),on,COL[i])
            else: panel(d,k,(x+6,194,x+44,232),on)
            icon(im,ic,x+15,203); text(d,(x+25,242),t,F(10),'#fff0c8',a='mm')
        for i,(ic,t) in enumerate((('shield','Schildwall'),('volley','Pfeilhagel'))):
            x=461+i*53
            if k=='C': shield(d,(x+6,136,x+44,180),False,'#c03838')
            else: panel(d,k,(x+6,138,x+44,176))
            icon(im,ic,x+15,146); text(d,(x+25,185),t,F(10),'#ffd45c',a='mm')
    text(d,(a,b-2),'Das Tal am Grauen Fluss',F(12),'#ffd45c'); text(d,(a,b+12),'Erobere die Schartenburg',F(11),'#ffffff')
    return im
def menu(k):
    im=bg('a'); d=draw(im); logo(im,132,6,46)
    for i,(ic,t) in enumerate((('camp','Kampagne'),('book','Tutorial'),('shield','Wellenmodus'),('gear','Optionen'),('door','Beenden'))):
        y=60+i*39; r=(22,y,242,y+31); on=i==0
        if k=='C':
            for g,cc in ((0,'#141020'),(1,'#ffd45c' if on else '#c8964a'),(3,COL[(4,0,2,1,5)[i]])): d.polygon([(22+g,y+g),(242-g*2,y+g),(228-g,y+15),(242-g*2,y+31-g),(22+g,y+31-g)],fill=cc)
        else: panel(d,k,r,on)
        icon(im,ic,32,y+5); text(d,(64,y+16),t,F(20),'#fff0c8',a='lm')
    return im
def full(im):
    w,h=im.size[0]*K,im.size[1]*K; q=im.resize((w,h),Image.NEAREST); e=ImageDraw.Draw(q)
    for (tx,ty),t,z,c,oc,a in Q.get(id(im),[]):
        f=J(max(30,round(z*K*1.12/7.5)*7.5)); X,Y=tx*K,ty*K
        for dx in (-3,0,3):
            for dy in (-3,0,3,5): e.text((X+dx,Y+dy),t,font=f,fill=oc,anchor=a)
        e.text((X,Y),t,font=f,fill=c,anchor=a)
    return q
N=dict(A='Holz',B='Blaue Spielfenster',C='Wappen und Banner',D='Kommandoleiste aus Stein')
for k in 'ABCD':
    g,m=full(game(k)),full(menu(k)); m=m.resize((1860,round(m.size[1]*1860/m.size[0])),Image.LANCZOS)
    o=Image.new('RGB',(1892,56+g.size[1]+16+m.size[1]+16),'#1a1626'); d=ImageDraw.Draw(o); d.text((20,28),f'{k}  {N[k]}: im Spiel und im Hauptmenü',font=J(45),fill='#ffd45c',anchor='lm')
    o.paste(g,(16,56)); o.paste(m,(16,56+g.size[1]+16)); o.save(S+f'zeigen/Knoepfe_{k}.png')
o=Image.new('RGB',(1900,1640))
for i,k in enumerate('ABCD'):
    a=Image.open(S+f'zeigen/Knoepfe_{k}.png'); a.thumbnail((945,1000)); o.paste(a,(i%2*950,i//2*820))
o.save(S+'d.png')
