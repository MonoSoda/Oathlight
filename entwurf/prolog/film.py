# Bewegte Prolog-Bilder: gleiche Szenen wie im Entwurf, Feuer/Rauch/Sterne/Horde je Bild anders
import re,math,random,sys
from PIL import Image,ImageDraw
src=open('szenen.py').read().split('if __name__')[0]
# Schnee und Funken zeichnet das Spiel selbst
src=src.replace('def snow(d,n,seed,c="e8eeff"):','def snow(d,n,seed,c="e8eeff"):\n    return').replace('    for _ in range(70): d.point','    for _ in range(0): d.point')
src=src.replace('def fire(d,x,y,s,','''F=0; N8=8
def wob(a,b=0): return math.sin(2*math.pi*(F/N8*a+b))
def fire(d,x,y,s,''')
src=src.replace("k=1-i*.24; w=s*.55*k; h=s*1.5*k","k=1-i*.24; q=(x*.37+y*.11+i*.13)%1; w=s*.55*k*(1+.08*wob(2,q)); h=s*1.5*k*(1+.13*wob(1,q)+.09*wob(3,q*2)); u=w*.28*wob(1,q+.3); v=h*.1*wob(2,q+.6)")
src=src.replace("(x-w*.75,y-h*.55),(x-w*.25,y-h*.45),(x-w*.05,y-h),(x+w*.35,y-h*.5),(x+w*.8,y-h*.65)","(x-w*.75+u*.5,y-h*.55-v),(x-w*.25+u*.3,y-h*.45),(x-w*.05+u,y-h),(x+w*.35+u*.3,y-h*.5),(x+w*.8+u*.5,y-h*.65+v)")
src=src.replace("def glow(im,x,y,r,col,k=.6):\n","def glow(im,x,y,r,col,k=.6):\n    r=r*(1+.035*wob(1,x*.01)+.025*wob(3,x*.03))\n")
src=src.replace("for _ in range(n): d.point((r.randrange(W),r.randrange(hh)),fill=hx(r.choice([c,\"8a93d0\",\"ffffff\"])))","""for j in range(n):
        p=(r.randrange(W),r.randrange(hh)); c2=r.choice([c,"8a93d0","ffffff"])
        if j%4==0 and wob(1,j*.137)<-.35: c2="4a4f86"
        d.point(p,fill=hx(c2))""")
# Horde stampft, Augen blinzeln
src=src.replace('man(d,x,at(p,min(x,W-1))+3,1.9 if','man(d,x,at(p,min(x,W-1))+3-(1 if wob(1,(i%4)*.25)>.3 else 0),1.9 if')
src=src.replace('d.polygon([(x,y-46),(x+20,y-43),(x+15,y-36),(x+20,y-29),(x,y-31)]','z=2*wob(1,x*.01); d.polygon([(x,y-46),(x+10,y-45+z),(x+20,y-43-z),(x+15,y-36-z),(x+20,y-29-z),(x+10,y-30+z),(x,y-31)]')
src=src.replace('for i in range(26): x,y=r.randrange(W),r.randrange(160,178); d','for i in range(26):\n        x,y=r.randrange(W),r.randrange(160,178)\n        if (F+i*3)%8==0: continue\n        d')
# Krieg: Reihen wiegen sich
src=src.replace('man(d,20+i*19,170+i%2*3,4.4','man(d,20+i*19+round(1.3*wob(1,i*.3)),170+i%2*3-(1 if wob(2,i*.21)>.5 else 0),4.4').replace('man(d,302-i*19,170+i%2*3,4.6','man(d,302-i*19-round(1.3*wob(1,i*.27+.4)),170+i%2*3-(1 if wob(2,i*.33)>.5 else 0),4.6').replace('x=26+i*19\n','x=26+i*19+round(1.3*wob(1,i*.3))\n')
# Aufbruch: Truppe zieht, Hauptmann neu
src=src.replace('man(d,x,176-r.randrange(4),1.9','man(d,x,176-r.randrange(4)-(1 if wob(2,i*.25)>.3 else 0),1.9')
src=src.replace('man(d,84,140,7.2,"2a2148","ffd9a0","mensch",1,"fackel","b3303c"); return im','tarin(d,84,140,7.2); return im')
exec(src)
def tarin(d,x,y,s):
    f=lambda a,b:(x+a*s,y-b*s); P=lambda pts,c:d.polygon([f(*p) for p in pts],fill=hx(c)); z=wob(1); z2=wob(1,.2)
    P([(-1.5,6.7),(.3,6.7),(-.2,.9),(-2.6-.5*z,.4+.15*z2),(-3.4-.6*z,1.0+.2*z)],"b3303c"); P([(-2.6-.5*z,.4+.15*z2),(-3.4-.6*z,1.0+.2*z),(-3.2-.55*z,1.5+.2*z),(-2.3-.4*z,1.0)],"e0a040")
    P([(-1.1,3),(-.1,3),(-.25,0),(-1.3,0)],"2b3670"); P([(.1,3),(1.1,3),(1.45,0),(.4,0)],"2b3670")
    P([(-1.2,1.5),(-.2,1.5),(-.2,0),(-1.35,0)],"8a90b0"); P([(.3,1.5),(1.3,1.5),(1.7,0),(.4,0)],"c9cde0")
    P([(-1.4,3.9),(1.4,3.9),(1.7,2.1),(-1.7,2.1)],"b3303c"); P([(-1.7,2.4),(1.7,2.4),(1.75,2.1),(-1.75,2.1)],"e0a040")
    P([(-1.3,6.6),(1.4,6.6),(1.15,3.8),(-1.15,3.8)],"9aa0c4"); P([(.5,6.5),(1.4,6.5),(1.1,3.9),(.6,3.9)],"f4e6c8"); P([(-1.2,4.2),(1.2,4.2),(1.2,3.8),(-1.2,3.8)],"e0a040")
    P([(1.0,6.3),(1.9,5.9),(2.3,4.9),(1.7,4.6),(1.1,5.4)],"2b3670"); P([(1.6,5.1),(2.4,5.2),(2.4,4.5),(1.7,4.5)],"5a3b2a")
    P([(.5,7.1),(1.7,6.9),(2.1,6.0),(1.3,5.7),(.5,6.2)],"d8dcec"); P([(1.3,5.9),(2.1,6.2),(2.15,5.9),(1.35,5.6)],"e0a040")
    # Pferdeschwanz weht, Kopf im Profil nach rechts
    P([(-.7,8.9),(-1.9,8.6+.2*z),(-3.0,7.4+.4*z),(-3.5,5.9+.6*z2),(-2.4,6.6+.4*z),(-1.4,7.6)],"4b3a78")
    r=1.15*s; a,b=f(.1,8.0); d.ellipse([a-r,b-r,a+r,b+r],fill=hx("c98f68")); P([(.9,8.5),(1.45,7.7),(.9,7.2)],"e6b080")
    P([(-1.15,7.2),(-1.25,8.8),(-1.5,9.7),(-.7,9.3),(-.5,10.3),(.1,9.5),(.6,10.1),(.8,9.3),(1.5,9.5),(1.2,8.6),(.4,8.5),(-.1,8.0),(-.3,7.0)],"5d4a92")
    P([(-1.1,8.75),(1.25,8.6),(1.25,8.25),(-1.1,8.35)],"e2303c"); P([(-1.0,8.7),(-2.0,8.9+.2*z2),(-1.9,8.4+.2*z2),(-1.0,8.35)],"e2303c")
    d.line([f(1.9,4.4),f(2.8,9.5)],fill=hx("6b4a34"),width=3); fire(d,*f(2.9,9.6),s*2.2)
def s5b(k):
    """k: so viele Feuer sind schon aus"""
    order=[0,2,5,1,6,3,7,8,4]; global F
    im=sky(["05060f","0b0c20","171433","2a1d4a"],130); d=ImageDraw.Draw(im); stars(d,30,1,50,"6a6fa0"); n=0
    G=[]
    for base,amp,c,l,sd,xs,w,h in [(112,14,"231a40","33285a",3,[28,92,160,222,290],2,10),(134,14,"171230","2a2150",8,[60,190,262],3,18),(160,10,"0a0818","1c1638",5,[122],7,48)]:
        p=ridge(d,base,amp,c,sd)
        for x in xs: y=at(p,x); tower(d,x,int(y),w,h,c,l); G.append((x,y,w,h)); n+=1
    for i,(x,y,w,h) in enumerate(G):
        o=order.index(i)
        if o>=k: glow(im,x,y-h-3-w*2,w*7+8,"ffb648"); d=ImageDraw.Draw(im); fire(d,x,y-h-3,w*1.9+1.5)
        else:
            for j in range(int(6+w*3)):
                yy=y-h-7-j*1.6; xx=x+math.sin(j*.7+i-2*math.pi*F/N8)*(1+j*.18); d.rectangle([xx,yy,xx+(1 if w<4 else 2),yy+1],fill=hx("4b4178" if j<8 else "322a58"))
    return im
def sheet(frames,cols,name):
    rows=-(-len(frames)//cols); o=Image.new('RGB',(W*cols,H*rows))
    for i,f in enumerate(frames): o.paste(f,(i%cols*W,i//cols*H))
    o=o.quantize(256,dither=Image.Dither.NONE); o.save(Z+name+'.png',optimize=True); return o
import pathlib; Z=str(pathlib.Path(__file__).resolve().parents[2]/'oathlight/art/prolog')+'/'
import os; os.makedirs(Z,exist_ok=True)
from concurrent.futures import ProcessPoolExecutor
def mach(n):
    global F; fr=[]
    if n==5:
        for i in range(32): F=i%8; fr.append(s5b(min(i//3,8)))
        sheet(fr,8,'szene_5')
    else:
        g={1:s1,2:s2,3:s3,4:lambda:s3(True),6:s6,7:s7,8:s8}[n]
        for i in range(8): F=i; fr.append(g())
        sheet(fr,4,f'szene_{n}')
    return n
if __name__=='__main__':
    with ProcessPoolExecutor(4) as e: list(e.map(mach,range(1,9)))
