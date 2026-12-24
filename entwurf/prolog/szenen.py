import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont
W,H=320,180
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0
def hx(c): return tuple(int(c[i:i+2],16) for i in (0,2,4))
def sky(cols,h=H):
    a=np.zeros((H,W,3),np.uint8); c=[hx(x) for x in cols]; n=len(c)-1
    for y in range(H):
        t=min(y/h,0.999)*n; i=int(t); f=t-i
        for x in range(W): a[y,x]=c[i+1] if f>B[y%4,x%4] else c[i]
    return Image.fromarray(a)
def ridge(d,base,amp,col,seed,step=6,rough=.5):
    r=random.Random(seed); ph=[r.random()*6 for _ in range(5)]
    pts=[]
    for x in range(0,W+step,step):
        y=base-amp*(.5*math.sin(x*.013+ph[0])+.3*math.sin(x*.031+ph[1])+.2*math.sin(x*.07+ph[2]))-r.random()*amp*rough
        pts.append((x,int(y)))
    d.polygon([(0,H)]+pts+[(W,H)],fill=hx(col)); return pts
def at(pts,x):
    for (a,b),(c,e) in zip(pts,pts[1:]):
        if a<=x<=c: return b+(e-b)*(x-a)/max(c-a,1)
    return pts[-1][1]
def glow(im,x,y,r,col,k=.6):
    p=im.load(); c=hx(col)
    for j in range(int(y-r),int(y+r)):
        for i in range(int(x-r),int(x+r)):
            if 0<=i<W and 0<=j<H:
                q=1-math.hypot(i-x,j-y)/r
                if q>0:
                    v=q*k*1.6; lv=int(v*4+B[j%4,i%4])/4.0*.7
                    o=p[i,j]; p[i,j]=tuple(int(o[n]+(c[n]-o[n])*min(lv,.8)) for n in range(3))
def fire(d,x,y,s,cols=("d8412a","f58a2c","ffd34f","fff6c8")):
    for i,c in enumerate(cols):
        k=1-i*.24; w=s*.55*k; h=s*1.5*k
        d.polygon([(x-w,y-h*.2),(x-w*.75,y-h*.55),(x-w*.25,y-h*.45),(x-w*.05,y-h),(x+w*.35,y-h*.5),(x+w*.8,y-h*.65),(x+w,y-h*.2),(x+w*.6,y),(x-w*.6,y)],fill=hx(c))
def tower(d,x,y,w,h,c,l,win=None):
    d.rectangle([x-w,y-h,x+w,y+6],fill=hx(c)); d.rectangle([x+w-max(1,w//3),y-h,x+w,y+6],fill=hx(l))
    d.rectangle([x-w-2,y-h-3,x+w+2,y-h],fill=hx(c)); d.line([x+w+1,y-h-3,x+w+2,y-h],fill=hx(l))
    for i in range(-w-2,w+3,4): d.rectangle([x+i,y-h-6,x+i+1,y-h-3],fill=hx(c))
    if win:
        d.rectangle([x-1,y-h*.6,x+1,y-h*.6+4],fill=hx(win))
def stars(d,n,seed,hh=90,c="cfd6ff"):
    r=random.Random(seed)
    for _ in range(n): d.point((r.randrange(W),r.randrange(hh)),fill=hx(r.choice([c,"8a93d0","ffffff"])))
def man(d,x,y,s,body,rim,kind="mensch",face=1,weapon="speer",cape=None):
    f=lambda a,b:(x+a*s*face,y-b*s)
    P=lambda pts,c:d.polygon([f(*p) for p in pts],fill=hx(c))
    if cape: P([(-1.6,6.6),(1.0,6.6),(1.2,.6),(-3.2,0)],cape)
    wide=1.35 if kind in("zwerg","ork") else 1.0; tall=.72 if kind=="zwerg" else (.7 if kind=="goblin" else 1)
    g=lambda p:[(a*wide,b*tall) for a,b in p]
    P(g([(-1.1,3),(-.2,3),(-.2,0),(-1.2,0)]),body); P(g([(.2,3),(1.1,3),(1.3,0),(.3,0)]),body)
    P(g([(-1.5,6.6),(1.5,6.6),(1.1,2.8),(-1.1,2.8)]),body); P(g([(1.1,6.5),(1.6,6.5),(1.2,2.9),(.8,2.9)]),rim)
    hy=8*tall; r=1.15*s*(1.1 if kind=="ork" else 1)
    hx0,hy0=f(0,hy); d.ellipse([hx0-r,hy0-r,hx0+r,hy0+r],fill=hx(body)); d.arc([hx0-r,hy0-r,hx0+r,hy0+r],-70 if face>0 else 130,50 if face>0 else 250,fill=hx(rim))
    if kind=="elf": P([(-.7,hy+.2),(-2.6,hy+1.6),(-.6,hy+.9)],body); P([(.7,hy+.2),(2.4,hy+1.4),(.6,hy+.9)],body)
    if kind=="wolf": P([(-1.1,hy+.5),(-1.2,hy+2.6),(-.1,hy+1)],body); P([(1.1,hy+.5),(1.2,hy+2.6),(.1,hy+1)],body); P([(.6,hy+.3),(2.3,hy-.3),(.7,hy-.8)],body)
    if kind=="zwerg": P([(-1.2,hy),(1.2,hy),(.3,hy-3)],rim)
    if kind=="ork": P([(-.9,hy+.6),(-2.1,hy+2.4),(-.3,hy+1.1)],body); P([(.9,hy+.6),(2.1,hy+2.4),(.3,hy+1.1)],body)
    if kind=="goblin": P([(-.8,hy+.2),(-3.2,hy+1.2),(-.7,hy+.9)],body); P([(.8,hy+.2),(3.2,hy+1.2),(.7,hy+.9)],body)
    if weapon=="speer": d.line([f(2.2,0),f(2.2,11)],fill=hx(rim),width=max(1,int(s*.35))); P([(1.7,11),(2.7,11),(2.2,12.8)],rim)
    if weapon=="axt": d.line([f(2.2,1),f(2.2,8)],fill=hx(rim),width=max(1,int(s*.35))); P([(2.2,8.3),(4.1,8.8),(4.1,6.2),(2.2,6.7)],rim)
    if weapon=="bogen": d.arc([min(f(1,9)[0],f(3.4,2)[0]),f(1,9)[1],max(f(1,9)[0],f(3.4,2)[0]),f(1,2)[1]],-80 if face>0 else 100,80 if face>0 else 260,fill=hx(rim))
    if weapon=="schwert": d.line([f(1.8,4.5),f(4.4,9.8)],fill=hx(rim),width=max(1,int(s*.45)))
    if weapon=="fackel":
        d.line([f(1.8,5),f(2.8,9.5)],fill=hx("6b4a34"),width=max(1,int(s*.5))); fire(d,*f(2.9,9.6),s*2.2)
def snow(d,n,seed,c="e8eeff"):
    r=random.Random(seed)
    for _ in range(n): d.point((r.randrange(W),r.randrange(H)),fill=hx(c))
def s1():
    im=sky(["141a45","2a2c6e","5b3d8a","b0567f","f0905c","ffd07a"],125); d=ImageDraw.Draw(im); stars(d,50,1,50)
    T=[]
    for base,amp,c,l,sd,xs,w,h in [(112,14,"6d4a86","9a6a94",3,[28,92,160,222,290],2,10),(134,14,"43356f","74559a",8,[60,190,262],3,18),(160,10,"221d48","4b3d7d",5,[122],7,48)]:
        p=ridge(d,base,amp,c,sd)
        for x in xs:
            y=at(p,x); tower(d,x,int(y),w,h,c,l,"ffd34f" if w>2 else None); T.append((x,y-h-3,w))
    for x,y,w in T: glow(im,x,y-w*2,w*7+8,"ffb648"); d=ImageDraw.Draw(im); fire(d,x,y,w*1.9+1.5)
    return im
def s2():
    im=sky(["0d1130","1a1c4a","2c2b63"],150); d=ImageDraw.Draw(im); stars(d,90,2,100); ridge(d,120,22,"1c1c46",4); ridge(d,146,5,"141434",6)
    d.rectangle([0,146,W,H],fill=hx("191735")); glow(im,160,120,105,"f58a2c",.55); d=ImageDraw.Draw(im)
    d.polygon([(136,150),(184,150),(176,164),(144,164)],fill=hx("4a4470")); d.polygon([(130,143),(190,143),(184,151),(136,151)],fill=hx("6d649b")); fire(d,160,146,30)
    for x,k,f,w in [(48,"mensch",1,"speer"),(96,"elf",1,"bogen"),(226,"zwerg",-1,"axt"),(274,"wolf",-1,"axt")]: man(d,x,170,6.6,"241c3f","ffb35c",k,f,w)
    return im
def s3(old=False):
    im=sky(["0b1a3c","17325f","3a6690","86b1c6"] if not old else ["0a0f22","141c38","24304f","3b4866"],150); d=ImageDraw.Draw(im); stars(d,40,3,60)
    ridge(d,128,34,"4d7698" if not old else "222c49",12,9,.9); ridge(d,146,20,"2f5273" if not old else "18203a",14,8,.8)
    p=ridge(d,164,8,"dfeaf5" if not old else "7f8db0",21)
    tower(d,214,158,15,92,"20304f" if not old else "10172c","4b6a92" if not old else "2b3857","ffd34f" if not old else "5a4f7a")
    if not old:
        glow(im,214,52,46,"ffb648",.7); d=ImageDraw.Draw(im); fire(d,214,60,16); man(d,150,168,4,"1a2545","ffcf8a","mensch",-1,"speer","33466f")
        for i in range(9): d.point((166+i*6,170-i%2),fill=hx("9db4cc"))
    else:
        glow(im,214,54,20,"8a5ac8",.5); d=ImageDraw.Draw(im); fire(d,214,60,6,("4a2f86","7a4fc4","b48af0","e6d4ff"))
        d.polygon([(118,172),(142,172),(140,140),(130,134),(121,142)],fill=hx("0e1428")); d.ellipse([124,126,137,139],fill=hx("0e1428")); d.line([134,142,146,152],fill=hx("0e1428"),width=4)
        d.line([139,139,142,171],fill=hx("5a6a94")); d.arc([124,126,137,139],-60,60,fill=hx("8a96bd"))
        r=random.Random(2)
        for i in range(13):
            x=62+i%7*8+r.randrange(3); y=172-(i//7)*4; d.rectangle([x,y,x+6,y+3],fill=hx("d9cfb8")); d.point((x+3,y+1),fill=hx("b3423c"))
        for i in range(24): x=176+(i%12)*3; d.line([x-(2 if i%5==4 else 0),104+(i//12)*8,x,110+(i//12)*8],fill=hx("4a5a80")) if 200<x<228 else None
    snow(d,120 if not old else 210,7 if not old else 9,"e8eeff" if not old else "a9b6d6"); return im
def s5():
    im=sky(["05060f","0b0c20","171433","2a1d4a"],130); d=ImageDraw.Draw(im); stars(d,30,1,50,"6a6fa0")
    n=0
    for base,amp,c,l,sd,xs,w,h in [(112,14,"231a40","33285a",3,[28,92,160,222,290],2,10),(134,14,"171230","2a2150",8,[60,190,262],3,18),(160,10,"0a0818","1c1638",5,[122],7,48)]:
        p=ridge(d,base,amp,c,sd)
        for x in xs:
            y=at(p,x); tower(d,x,int(y),w,h,c,l); n+=1
            if n==5: glow(im,x,y-h-6,18,"ffb648"); d=ImageDraw.Draw(im); fire(d,x,y-h-3,5)
            else:
                for i in range(int(6+w*3)):
                    yy=y-h-7-i*1.6; xx=x+math.sin(i*.7+n)*(1+i*.18); d.rectangle([xx,yy,xx+(1 if w<4 else 2),yy+1],fill=hx("4b4178" if i<8 else "322a58"))
    return im
def s6():
    im=sky(["12061f","2e0f3c","6a1f56","b83a55","f0704a"],135); d=ImageDraw.Draw(im)
    # Schatten des Fuersten am Himmel
    sh="230b33"; d.polygon([(118,130),(96,96),(112,74),(134,66),(146,50),(174,50),(186,66),(208,74),(224,96),(202,130)],fill=hx(sh)); d.ellipse([143,26,177,62],fill=hx(sh))
    for q in (-1,1): d.polygon([(160+q*9,34),(160+q*30,22),(160+q*34,2),(160+q*22,16),(160+q*13,27)],fill=hx(sh))
    for q in (-1,1): d.polygon([(160+q*4,45),(160+q*11,41),(160+q*10,46)],fill=hx("ffd9ff"))
    glow(im,160,44,15,"d06af0",.35); d=ImageDraw.Draw(im)
    p=ridge(d,138,10,"1b0a26",31); r=random.Random(4)
    for i in range(46):
        x=i*7+r.randrange(4); k=r.choice(["goblin","ork","ork","mensch","goblin"]); man(d,x,at(p,min(x,W-1))+3,1.9 if k!="ork" else 2.4,"1b0a26","f0704a",k,-1,r.choice(["speer","axt","speer"]))
    for x in (52,128,214,282):
        y=at(p,x); d.line([x,y,x,y-46],fill=hx("1b0a26"),width=2); d.polygon([(x,y-46),(x+20,y-43),(x+15,y-36),(x+20,y-29),(x,y-31)],fill=hx("7a1f5a")); d.ellipse([x+4,y-42,x+10,y-36],fill=hx("f0d0c0")); d.point((x+5,y-39),fill=hx("1b0a26")); d.point((x+8,y-39),fill=hx("1b0a26"))
    d.rectangle([0,162,W,H],fill=hx("0d0514"))
    for i in range(26): x,y=r.randrange(W),r.randrange(160,178); d.rectangle([x,y,x+1,y],fill=hx("ffb040")); d.rectangle([x+4,y,x+5,y],fill=hx("ffb040"))
    return im
def s7():
    im=sky(["1a0f2c","43203f","8c3a3e","e07a3c"],140); d=ImageDraw.Draw(im); ridge(d,118,12,"3a1c38",9)
    for x,s in [(40,1.1),(262,1.2),(160,.8)]:
        y=136; d.rectangle([x-16*s,y-16*s,x+16*s,y+6],fill=hx("2a1430")); d.polygon([(x-22*s,y-15*s),(x,y-36*s),(x+22*s,y-15*s)],fill=hx("1e0e25")); d.rectangle([x-4,y-9*s,x+3,y-1],fill=hx("ffb040"))
        glow(im,x,y-40*s,38,"ff8a30",.6); d=ImageDraw.Draw(im); fire(d,x-7*s,y-24*s,15*s); fire(d,x+8*s,y-22*s,12*s); fire(d,x,y-32*s,13*s)
    d.rectangle([0,142,W,H],fill=hx("1c0e22"))
    for i in range(7): man(d,20+i*19,170+i%2*3,4.4,"1f3f86","9ad0ff",["mensch","mensch","zwerg","elf","mensch","wolf","mensch"][i],1,["speer","speer","axt","bogen","schwert","axt","speer"][i])
    for i in range(6):
        x=26+i*19
        if i not in(2,3,5): d.ellipse([x+1,142+i%2*3,x+13,160+i%2*3],fill=hx("2f69c8")); d.ellipse([x+5,149+i%2*3,x+9,154+i%2*3],fill=hx("ffd34f"))
    for i in range(7): man(d,302-i*19,170+i%2*3,4.6,"6a1c3c" if i%3 else "4d7a2c","ffb060",["ork","goblin","ork","elf","ork","goblin","ork"][i],-1,["axt","speer","axt","bogen","axt","speer","schwert"][i])
    r=random.Random(3)
    for _ in range(70): d.point((r.randrange(W),r.randrange(150)),fill=hx(r.choice(["ffb040","ffe08a","ff7030"])))
    return im
def s8():
    im=sky(["1d2358","45408c","a0588f","f08a66","ffd27a","fff0b8"],128); d=ImageDraw.Draw(im); stars(d,16,6,30)
    glow(im,214,112,70,"fff0b8",.7); d=ImageDraw.Draw(im); d.ellipse([200,98,228,126],fill=hx("fffbe0"))
    ridge(d,118,12,"a5628c",3); p=ridge(d,134,12,"6a4585",8); tower(d,268,int(at(p,268)),4,26,"4b3372","8a63a0")
    d.polygon([(0,H),(0,150),(50,140),(104,138),(134,146),(170,H)],fill=hx("2a1d4c")); d.line([50,140,104,138],fill=hx("8a5a86")); d.line([104,138,134,146],fill=hx("8a5a86"))
    r=random.Random(8)
    for i in range(26): x=168+i*6; man(d,x,176-r.randrange(4),1.9,"33255a","ffc98a",r.choice(["mensch","elf","zwerg","wolf"]),1,"speer")
    glow(im,106,80,34,"ffb648",.7); d=ImageDraw.Draw(im); man(d,84,140,7.2,"2a2148","ffd9a0","mensch",1,"fackel","b3303c"); return im
N=[("1","Der Schwur",s1,"Vor zweihundert Jahren schworen die Völker einander einen Eid. Neun Feuer sollten das Land beschützen."),
("2","Die Gemeinschaft",s2,"Wer im Turm wacht, wird abgelöst. Von diesem Versprechen lebte jede Flamme."),
("3","Der letzte Turm",s3,"Am Rand der Welt hielt einer die Wache, treuer als alle anderen."),
("4","Niemand kommt",lambda:s3(True),"Er schrieb Briefe. Er zählte die Winter. Niemand kam."),
("5","Die Feuer erlöschen",s5,"Dann erlosch sein Feuer. Und in einer einzigen Nacht auch alle anderen."),
("6","Die Horde",s6,"Aus der Dunkelheit kam die Horde. Und mit ihr einer, den sie Vharoth nennen."),
("7","Der Krieg",s7,"Nachbarn wurden zu Feinden. Dorf um Dorf ging in Flammen auf."),
("8","Der Aufbruch",s8,"Doch ein Hauptmann hob eine Fackel auf. Und mit ihr den alten Eid.")]
if __name__=="__main__":
    F='../../oathlight/fonts/Grenze.ttf'; big=ImageFont.truetype(F,46); mid=ImageFont.truetype(F,34)
    o=Image.new('RGB',(1960,4*790+20),(20,17,32)); d=ImageDraw.Draw(o)
    for i,(n,t,f,x) in enumerate(N):
        im=f(); im.save(f'szene_{n}.png'); a,b=20+(i%2)*970,20+(i//2)*790
        o.paste(im.resize((960-10,534),Image.NEAREST),(a,b+58)); d.text((a+4,b-4),f'{n}  {t}',font=big,fill=(255,214,102))
        line='';y=b+606
        for w in x.split():
            if d.textlength(line+' '+w,font=mid)>930: d.text((a+4,y),line,font=mid,fill=(240,236,250)); y+=44; line=w
            else: line=(line+' '+w).strip()
        d.text((a+4,y),line,font=mid,fill=(240,236,250))
    o.save('Prolog_Entwurf.png')
