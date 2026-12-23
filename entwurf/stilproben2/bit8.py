import numpy as np
from PIL import Image
Z='/tmp/claude-0/s/473829525900/scratchpad/zeigen/stile/'
P=dict(w='fcfcfc',b='2038ec',B='0070ec',c='3cbcfc',s='fcbcb0',k='101018',y='f0bc3c',n='8a5a18',g='00a800',G='80d010',o='e45c10',r='d82800',p='8300f3',P='4a0a86',m='fc74b4',a='bcbcbc',d='747474',t='3cf0dc',h='fce0a8',R='7c0800',f='c8785c')
SP={
'guard':'''
.......bb.......
.....wwwww....w.
....wwwwwww..www
....waaaaaa..www
....waksks....n.
.....sssss....n.
...bbbbbb.....n.
..bbbbb.bbbbbbn.
..bbbbb.bwwwwbs.
..sbbbb.bwyywbn.
..sybyb.byyyybn.
...bbbb.bwyywbn.
...bbbb.bwyywbn.
...aa.a..bwwbn..
...aa.aa..bb..n.
..kkk.kkk.....n.''',
'archer':'''
....g...g.......
....ggggg...n...
...gggggGG...n..
..yyyyyyGG....n.
..yyskskG...w.n.
.yyyssss....w..n
.yy.sss.....w..n
.y.ggggg....w..n
..nggggggsssswwn
..nnggggg...w..n
..ngggGg....w..n
..n.gggg....w..n
....gggg....w.n.
....n..n....w.n.
....n..n.....n..
...nn..nn...n...''',
'dwarf':'''
..........aaa...
....yyyy.aaaaw..
...yyyyyyaaaaaw.
..wyyyyyywaaaaw.
..wnksksnw.naaw.
...osssso..n.w..
..oooooooo.n....
.nooooooonsn....
.nnoooooonsn....
nnnooooonnn.....
nnnnooonnnn.....
.nnnyynnnn......
..nnnnnnn.......
..nnn.nnn.......
..nn...nn.......
.kkk...kkk......''',
'healer':'''
....mmmm....yyy.
...mmmmmm..yttty
..mmmmmmm..ytwty
..mmhskks..yttty
..mmsssss...yyy.
..mmmsss.....n..
.mmmwwwwm....n..
.mwwwwwwwww..n..
..wwwwwwwwsssn..
..wwmmmmw....n..
..wwwwww.....n..
..wwwwwww....n..
.wwwwwwww....n..
.wwwwwwwww...n..
.mmmmmmmmm...n..
..kk...kk....n..''',
'captain':'''
..bcbcbc........
.bcbcbcbcb....w.
.bcyyyyybc....w.
...yyyyyy....ww.
...yskskk....ww.
...ysssss...ww..
..wwyyyyy...ww..
.wwwyyyyyy.ww...
.wwwyywwyyyyw...
.wwwyyyyy.ssy...
wwwwyyyy.....y..
wwwwbybyb.......
wwwwbybyb.......
wwwwyy.yy.......
owwoyy.yy.......
oooonn.nnn......''',
'rider':'''
......ww........
.....wwww......w
.....wsks.....w.
.....ssss....n..
....bbbbb...n...
...bbbybb..n.nn.
...bbyyysssn.nnn
...bbbybb.n.nnkn
n..bbbbbbn.nnnnn
nnwwbbwwbbnnn.nn
nnwwbbwwbbnnn...
nnwwbbwwbbnn....
.nwwbbwwbbnn....
.nn.nn..nn.nn...
.n...n..n...n...
.kk..kk.kk..kk..''',
'goblin':'''
................
................
......p.p.......
.....ppppp......
GG..GGGGGG..GG..
GGGGGGGGGGGGGG..
.fGGykGGykGGf...
..GGGGGGGGGG..a.
....GGwGwG...aa.
....PPPPPP..aa..
...PPPpPPPGaa...
..GG.PPPP..n....
.GG..PPPP.......
.....pppp.......
.....G..G.......
....GG..GG......''',
'orc':'''
.....k.k.k......
.....kkkkk...a..
....rrrrrrr.aaa.
....rrrrrrraaaaa
....rykryrraaaaa
.w..rrrrrrr.aaa.
wdd.rwrrwrddwn..
.dddrrrrrddddn..
.rrrrrrrrrrrrn..
rrrkrrrrrkrrrr..
rrr.kkykk..rrn..
rr..ppppp...n...
....ppppp.......
...ppp.ppp......
...rrr.rrr......
..kkkk.kkkk.....''',
'undead':'''
......cc........
.....cccc.....w.
....cccccc...ww.
....wwwwww...w..
....wkwwkw..ww..
....wwkkww..w...
.....wwww..ww...
......ww...w....
..wwwwwwwwwn....
..w.wdwdw..n....
..w.wwwww.......
..w.wdwdw.......
.www.www........
....w...w.......
....w...w.......
...ww...ww......''',
'darkelf':'''
....www.....p...
...wwwwww....p..
.dwwwddddd....p.
..wwwdrdrd..w.p.
..www.ddd...w..p
.ppww.PP....w..p
.pppPPPPP...w..p
.pppPPPPPdddddwp
.pppPPPPP...w..p
.ppppPPPP...w..p
.pppPPPP....w.p.
.pppPPPP....w.p.
pppp.d.d.....p..
pppp.d.d........
pp...d.d........
....kk.kk.......''',
'ogre':'''
................nnnn....
......w.....w..nnnnnn...
......wffffw...nnynnnn..
......ffffff...nnnnynn..
.....ffffffff..nnnnnnn..
.....ffkffkff...nynnn...
.....ffffffff...nnnnn...
.....fwffffwf....nnn....
..ddddffkkffdddd.nnn....
.dddddfffffffddddnn.....
.fffffffffffffffffff....
ffffnfffffffffffffff....
ffffnnffffffffff.fnn....
fffffnnffffffffff.......
ffffffnnfffffffff.......
.fff.ffnnffffffff.......
.ddd.fffnnfffffff.......
.fff.nnnnwwnnnnnn.......
.ff..ppppwwpppppp.......
.....pppppppppppp.......
....ppppppppppppp.......
.....fff....fff.........
.....fff....fff.........
....kkkk....kkkk........''',
}
hx=lambda h:np.array([int(h[i:i+2],16) for i in (0,2,4)],np.uint8)
def spr(k,flip=False):
    r=[l for l in SP[k].strip('\n').split('\n')]; w=max(map(len,r)); r=[l.ljust(w,'.') for l in r]
    a=np.zeros((len(r),w,4),np.uint8)
    for y,l in enumerate(r):
        for x,ch in enumerate(l):
            if ch!='.': a[y,x]=[*hx(P[ch]),255]
    # schwarzer Rand
    b=np.zeros((a.shape[0]+2,a.shape[1]+2,4),np.uint8); m=np.zeros(b.shape[:2],bool); s=a[...,3]>0
    for dy,dx in((0,1),(2,1),(1,0),(1,2)): m[dy:dy+s.shape[0],dx:dx+s.shape[1]]|=s
    b[m]=[16,16,24,255]; b[1:-1,1:-1][s]=a[s]
    return b[:,::-1] if flip else b
W,H=320,180
def put(c,s,x,y):
    x,y=int(x),int(y); h,w=s.shape[:2]
    for j in range(h):
        for i in range(w):
            if s[j,i,3] and 0<=y+j<c.shape[0] and 0<=x+i<c.shape[1]: c[y+j,x+i]=s[j,i,:3]
def tile(txt,pal):
    r=txt.split(); return np.array([[hx(P.get(pal[ch],pal[ch])) for ch in l] for l in r])
gr='48a820'; g2='2c8010'
T={'g':tile('........ ........ ........ ........ ........ ........ ........ ........',{'.':gr}),
'u':tile('........ ........ .x...... .x.x.... ..xx.... ........ ........ ........',{'.':gr,'x':g2}),
'f':tile('........ ...y.... ..ywy... ...y.... ...x.... ........ ........ ........',{'.':gr,'x':g2,'y':'y','w':'w'}),
'p':tile('........ .x...... ........ .....x.. ........ ..x..... ........ ......x.',{'.':'e0a860','x':'b87830'}),
'~':tile('........ ........ .xxx.... x...x... ........ .....xx. ....x..x ........',{'.':'2860e0','x':'80b8fc'}),
'#':tile('xxxxxxxx x..xx..x x..xx..x ...x...x x.xx.... kkkkkkkk ..xx..xx kkkkkkkk',{'.':'a08060','x':'c8a880','k':'503020'}),
'e':tile('xxxxxxxx yyyyyyyy ........ ........ ........ ........ ........ ........',{'.':gr,'x':'70d038','y':'58bc28'}),
'=':tile('kkkkkkkk xxxxxxxx xxxxxxxx kkkkkkkk xxxxxxxx xxxxxxxx kkkkkkkk xxxxxxxx',{'x':'b87830','k':'704010'})}
TREE=['''
......kkkk......
....kkGGggkk....
...kGGGgggggk...
..kGGGgggggggk..
..kGGgggggGggk..
.kGgggGggggggxk.
.kgggggggggggxk.
.kggGgggggggxxk.
.kgggggggGgxxxk.
..kgggggggxxxk..
..kxgggggxxxxk..
...kxxxxxxxxk...
....kkknnkkk....
......knnk......
......knnk......
.....knnnnk.....''','''
.......kk.......
......kGgk......
......kggk......
.....kGggxk.....
.....kggxxk.....
....kGggggxk....
...kkgggxxxkk...
....kGgggxxk....
...kGgggggxxk...
..kkgggggxxxkk..
...kGggggggxk...
..kGggggggxxxk..
.kkkkkkkkkkkkkk.
......knnk......
......knnk......
......kkkk......''']
def raw(txt,extra={}):
    q={**P,'x':'005800','g':'008a20','G':'50c830',**extra}; r=[l.ljust(16,'.') for l in txt.strip('\n').split('\n')]; a=np.zeros((len(r),max(map(len,r)),4),np.uint8)
    for y,l in enumerate(r):
        for x,ch in enumerate(l):
            if ch!='.': a[y,x]=[*hx(q[ch]),255]
    return a
def house(col,dk):
    a=np.zeros((30,34,4),np.uint8); a[...,3]=0
    for y in range(16):
        x0=max(0,6-y//2); a[y,x0:34-x0]=[*hx(col),255]
        if y%4==3: a[y,x0:34-x0]=[*hx(dk),255]
        a[y,x0]=a[y,33-x0]=[16,16,24,255]
    a[0,6:28]=[16,16,24,255]; a[16]=[16,16,24,255]
    a[17:30,3:31]=[*hx('fce0a8'),255]; a[17:30,3]=a[17:30,30]=[112,64,16,255]; a[29,3:31]=[112,64,16,255]; a[22,3:31]=[112,64,16,255]
    a[19:29,14:20]=[112,64,16,255]; a[20:29,15:19]=[60,30,10,255]
    for x in (7,24): a[19:22,x:x+4]=[252,216,60,255]
    return a
def tower():
    a=np.zeros((52,26,4),np.uint8)
    for y in range(18):
        w=1+int(y*.66); a[y,13-w:13+w]=[*hx('2038ec'),255]; a[y,13-w:13-w+2]=[*hx('3cbcfc'),255]; a[y,13-w]=a[y,12+w]=[16,16,24,255]
    a[18:24,1:25]=[*hx('bcbcbc'),255]; a[24,1:25]=[16,16,24,255]
    for x in range(1,25,6): a[18:20,x:x+3]=[16,16,24,255]
    a[25:52,4:22]=[*hx('bcbcbc'),255]; a[25:52,18:22]=[*hx('747474'),255]; a[25:52,4]=a[25:52,21]=[16,16,24,255]
    for y in range(28,52,5):
        a[y,5:21]=[*hx('747474'),255]
        for x in range(6+(y%2)*3,20,6): a[y:y+5,x]=[*hx('747474'),255]
    a[30:36,11:15]=[252,216,60,255]; return a
def tent():
    a=np.zeros((20,24,4),np.uint8)
    for y in range(20):
        w=1+int(y*.56)
        for x in range(12-w,12+w): a[y,x]=[*hx('a01038' if (x+20)//4%2 else '4a0a86'),255]
        a[y,12-w]=a[y,11+w]=[16,16,24,255]
    a[11:20,10:14]=[16,16,24,255]; return a
def flag(col,mark):
    a=np.zeros((22,13,4),np.uint8); a[:,0]=[112,64,16,255]; a[1:10,1:13]=[*hx(col),255]; a[1,1:13]=a[9,1:13]=[16,16,24,255]; a[1:10,12]=[16,16,24,255]
    if mark=='l': a[3:8,6]=[252,216,60,255]; a[5,4:9]=[252,216,60,255]
    else: a[3:6,4:9]=[252,252,252,255]; a[6:8,5:8]=[252,252,252,255]; a[4,5]=a[4,7]=[16,16,24,255]
    return a
r=np.random.default_rng(3); m=[['g']*40 for _ in range(23)]
for y in range(23):
    for x in range(40):
        rx=4+int(round(1.6*np.sin(y*.33)+y*.06)); q=r.random()
        if q<.1: m[y][x]='u'
        elif q<.12: m[y][x]='f'
        if y in(14,15) or (x in(27,28) and 9<=y<=15): m[y][x]='p'
        if rx-3<=x<=rx: m[y][x]='~' if y not in(14,15) else '='
        if 9<=x<=20 and 1<=y<=5: m[y][x]='e' if y==1 else ('u' if q<.12 else 'g')
        if 9<=x<=20 and y in(6,7) and x not in(18,19): m[y][x]='#'
        if x in(18,19) and y in(6,7): m[y][x]='p'
c=np.zeros((184,320,3),np.uint8)
for y in range(23):
    for x in range(40): c[y*8:y*8+8,x*8:x*8+8]=T[m[y][x]]
O=[]
tr=[raw(TREE[0]),raw(TREE[1]),raw(TREE[0],{'g':'e07020','G':'fcb040','x':'a03c00'})]
for x,y,k in [(66,-6,1),(166,-6,0),(180,-2,1),(196,-7,0),(212,-4,2),(300,-4,0),(306,14,1),(300,34,2),(306,52,0),(0,0,0),(2,18,1),(178,44,1),(166,40,0),(44,158,0),(120,176,1),(300,160,1),(284,164,0),(0,150,0),(192,18,0)]: O.append((y+16,tr[k],x,y))
for s,x,y in[(tower(),262,0),(house('d82800','7c0800'),224,14),(house('f0bc3c','a87010'),268,44),(house('d82800','7c0800'),226,50)]: O.append((y+s.shape[0],s,x,y))
post=raw('''
..k.
.knk
.nhk
.nnk
.nnk
.nnk
.nnk
.nnk
.nnk
.kkk''')[:, :4]
for x in range(212,306,4):
    O.append((14,post,x,2))
    if not 214<x<232: O.append((92,post,x,82))
for y in range(8,84,7): O.append((y+10,post,212,y)); O.append((y+10,post,304,y))
O+=[(98,tent(),288,96),(122,tent(),296,112),(100,flag('8300f3','d'),276,88),(88,flag('2038ec','l'),92,70)]
def sq(k,x,y,cols,rows,dx=17,dy=17,fl=False):
    s=spr(k,fl)
    for j in range(rows):
        for i in range(cols): O.append((y+j*dy+17,s,x+i*dx,y+j*dy))
sq('archer',82,14,4,2); sq('captain',74,84,1,1); sq('dwarf',104,70,2,2); sq('guard',104,106,2,4,17,17); sq('healer',50,96,1,2); sq('healer',66,104,1,2); sq('rider',62,140,2,2,20,18)
sq('orc',150,70,2,2,18,18,True); sq('goblin',150,106,2,4,17,17,True); sq('ogre',188,82,1,1,1,1,True); sq('undead',204,118,2,3,17,17,True); sq('darkelf',250,104,2,2,17,17,True)
for _,s,x,y in sorted(O,key=lambda t:t[0]): put(c,s,x,y)
for x,y in[(142,82),(143,118),(142,150)]:
    for d in((0,0),(-2,-2),(2,2),(-2,2),(2,-2),(3,0),(-3,0)): c[y+d[1],x+d[0]]=[252,252,252] if d!=(0,0) else [252,216,60]
Image.fromarray(c[:180]).resize((1600,900),Image.NEAREST).save(Z+'bit8.png')
row=np.zeros((53,200,3),np.uint8); 
for y in range(7):
    for x in range(25): row[max(0,y*8-3):y*8+5,x*8:x*8+8]=T['guf'[0 if r.random()>.14 else 1]][:53-max(0,y*8-3)][-(min(53,y*8+5)-max(0,y*8-3)):]
x=3
for k in ['guard','archer','dwarf','healer','rider','captain','goblin','orc','undead','ogre']:
    s=spr(k,k in('goblin','orc','undead','ogre')); put(row,s,x,43-s.shape[0]); x+=s.shape[1]+1
Image.fromarray(row).resize((1600,424),Image.NEAREST).save(Z+'bit8_row.png')
