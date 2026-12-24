import numpy as np, sys
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt, binary_dilation
S='./' # Ausgabeordner
N=54; C=27  # Raster der ganzen Flaeche, sichtbar sind je nach Handy rund 36 Kaestchen
hx=lambda s: tuple(int(s[i:i+2],16) for i in (0,2,4))
BAY=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
yy,xx=np.mgrid[0:N,0:N]
def tongue(m,a,b,c,r0,r1):
    for t in np.linspace(0,1,60):
        x=(1-t)**2*a[0]+2*t*(1-t)*b[0]+t*t*c[0]; y=(1-t)**2*a[1]+2*t*(1-t)*b[1]+t*t*c[1]
        r=r0+(r1-r0)*t**.8
        m|=(xx+.5-x)**2+(yy+.5-y)**2<r*r
def flames():
    L=np.zeros((N,N),bool); R=L.copy()
    f=lambda x: C-x; g=lambda x: C+x
    for m,X,k in ((L,f,0),(R,g,1)):
        m|=((xx+.5-C)/10.6)**2+((yy+.5-31)/7.6)**2<1
        tongue(m,(X(6.5),29),(X(12.5),21),(X(7.6+k*.6),12.5+k),5.4,.6)
        tongue(m,(X(8.5),31),(X(16.5),28),(X(14.2-k*.6),18.5+k*1.5),4.2,.6)
        tongue(m,(X(9),34),(X(14.5),34),(X(16),27.5-k),3.2,.5)
    m=L.copy(); m[:,C:]=R[:,C:]
    return m
FIRE=[hx(c) for c in ('c22c2a','e8502a','f8842c','fdb63c','ffe47c','fff8d2')]
VIO=[hx(c) for c in ('5a2bb0','7436d0','9550ea','b67cf8','d8b0ff','f6eaff')]
front=np.zeros((N,N,4),np.uint8)
m=flames(); d=edt(np.pad(m,1))[1:-1,1:-1]
ink=hx('180d26')
def put(x,y,c): front[y,x]=(*c,255)
for y in range(N):
    for x in range(N):
        if not m[y,x]: continue
        # innen heller, unten heisser
        v=d[y,x]*.6+ (y-24)*.045 +.75 + (BAY[y%4,x%4]-.5)*.8
        put(x,y,(FIRE if x<C else VIO)[int(np.clip(v,0,5))])
# Schwert
sw=np.zeros((N,N),bool); col={}
def p(x,y,c): sw[y,x]=True; col[(x,y)]=hx(c)
top,guard=12,33
for y in range(top,guard):
    w=min(3,(y-top)//2+1)
    for i in range(w):
        p(C-1-i,y,('ffffff','e4ecfa','b9c8e6')[i]); p(C+i,y,('8f7fd8','6d58c4','4a3a9a')[i])
for y in (16,17,23,24,25): p(C-2,y,'ffffff'); 
for y in range(20,32): p(C-1,y,'cfd9ee'); p(C,y,'5a48ae')
for i in range(9):                       # Parierstange, an den Enden hochgezogen
    up=2 if i>7 else (1 if i>5 else 0)
    for k,(a,b) in enumerate((('ffe58a','c99bff'),('f3b53c','8c50e0'),('b86f22','5b2ba6'))):
        p(C-1-i,guard-up+k,a); p(C+i,guard-up+k,b)
for y in range(guard+3,guard+6):
    e=(y%2==0)
    p(C-2,y,'a85f34' if e else '7a3f22'); p(C-1,y,'8d4c2a' if e else '6a3420'); p(C,y,'6a3420' if e else '4e2517'); p(C+1,y,'4e2517' if e else '3a1a12')
for y in range(guard+6,guard+10):
    for x in range(C-2,C+2):
        if y in (guard+6,guard+9) and x in (C-2,C+1): continue
        p(x,y,('ffe58a' if y<guard+8 else 'e0982e') if x<C else ('c99bff' if y<guard+8 else '6d35c0'))
p(C-1,guard+7,'ffffff')
def rim(a): return binary_dilation(a,np.ones((3,3)))
def rim4(a): return binary_dilation(a)
for y,x in zip(*np.where(rim4(m)&~m)): put(x,y,ink)
for y,x in zip(*np.where(rim(sw)&~sw)): put(x,y,ink)
for (x,y),c in col.items(): put(x,y,c)
# Funken
for x,y,c in ((14,15,'fbb03b'),(22,12,'ffe27a'),(39,14,'d3aaff'),(31,11,'ab74f4'),(10,22,'f47a2c'),(43,22,'b67cf8'),(12,37,'fbb03b'),(41,37,'b67cf8')): put(x,y,hx(c))
# Hintergrund: Nachthimmel mit Schein, in wenigen Farben gerastert
B=[hx(c) for c in ('120828','1a0d3a','251452','33206c','452a80','5c3690')]
back=np.zeros((N,N,3),np.uint8)
for y in range(N):
    for x in range(N):
        r=np.hypot(x+.5-C,(y+.5-29)*1.0)
        v=4.4-r/5.6+(N-y)*.018+(BAY[y%4,x%4]-.5)*1.0
        back[y,x]=B[int(np.clip(round(v),0,5))]
for x,y in ((13,13),(40,20),(36,42),(14,40),(22,6),(45,34),(8,30),(30,48),(43,8),(5,9)): back[y,x]=hx('efe6ff')
for x,y in ((13,13),(40,42)):
    for a,b in ((0,0),(1,0),(-1,0),(0,1),(0,-1)): back[y+b,x+a]=hx('ffffff') if a==b==0 else hx('9d86d8')
F=Image.fromarray(front,'RGBA'); K=Image.fromarray(back,'RGB').convert('RGBA')
F.resize((432,432),0).save(S+'icon_front.png'); K.convert('RGB').resize((432,432),0).save(S+'icon_back.png')
A=K.copy(); A.alpha_composite(F)
for px,out,n in ((14,512,'icon.png'),(5,192,'icon_192.png')):
    a=A.resize((N*px,N*px),0); o=(N*px-out)//2; a.crop((o,o,o+out,o+out)).convert('RGB').save(S+n)
# Vorschau wie auf dem Handy
from PIL import ImageDraw
W=Image.new('RGB',(1180,560),'#2b2b2b')
big=Image.open(S+'icon.png')
def sq(im,s,q=.3):
    im=im.resize((s,s),0 if s>=512 else 1); k=Image.new('L',(s*4,s*4)); ImageDraw.Draw(k).rounded_rectangle((0,0,s*4-1,s*4-1),int(s*4*q),fill=255); return im,k.resize((s,s))
for s,x,y in ((512,24,24),(172,580,24),(96,790,60)):
    i,k=sq(big,s); W.paste(i,(x,y),k)
# runde Maske
i,k=sq(big,172,.5); W.paste(i,(930,24),k)
W.save(S+'vorschau.png')
