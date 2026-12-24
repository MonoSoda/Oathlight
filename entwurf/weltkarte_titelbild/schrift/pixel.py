# Schriftzug als echte Pixelkunst auf 165 Kaestchen Breite
import numpy as np,glob,os,sys
from fontTools.ttLib import TTFont
from PIL import Image,ImageDraw,ImageFont
from scipy.ndimage import binary_dilation as dil, label
from shapely.ops import unary_union
from shapely import affinity as af
import logo
for f in glob.glob('dl/*/package/files/*-latin-*-normal.woff2'):
    n=f.split('/')[1]
    if os.path.exists(f'ttf/{n}.ttf') or '-latin-ext-' in f: continue
    if ('-600-' if n=='handjet' else '-400-') not in f: continue
    t=TTFont(f); t.flavor=None; t.save(f'ttf/{n}.ttf')
W=165; Q=12
def schrift(src,breit=143,hoch=44,track=0,word='Oathlight',dick=0):
    """Maske im Raster; echte Pixelschriften werden auf ganze Kaestchen gesetzt"""
    f=ImageFont.truetype(f'ttf/{src}.ttf',400); xs=0; im=Image.new('L',(6000,900)); d=ImageDraw.Draw(im)
    for ch in word: d.text((xs+40,100),ch,font=f,fill=255); xs+=f.getlength(ch)+track*4
    b=im.getbbox(); im=im.crop(b); k=min(breit/im.width,hoch/im.height); w,h=round(im.width*k),round(im.height*k)
    a=np.asarray(im.resize((w*Q,h*Q),Image.LANCZOS)).reshape(h,Q,w,Q).mean((1,3))/255
    return a>(.5-dick)
def raster(src,mal=1,word='Oathlight',track=0):
    """Pixelschrift 1:1, Kaestchengroesse aus den Umrissen"""
    t=TTFont(f'ttf/{src}.ttf'); g=t['glyf']; vals=set()
    for ch in word:
        c=g[t.getBestCmap()[ord(ch)]].getCoordinates(g)[0]
        for x,y in c: vals|={abs(x),abs(y)}
    vals=sorted(v for v in vals if v); q=int(np.gcd.reduce(vals)); u=t['head'].unitsPerEm; px=u//q
    f=ImageFont.truetype(f'ttf/{src}.ttf',px*8); im=Image.new('L',(8*(px*len(word)+40),8*px*3)); ImageDraw.Draw(im).text((8*8,8*px),word,font=f,fill=255)
    a=np.asarray(im)[4::8,4::8]>127; ys,xs=np.where(a); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]; print(src,'Raster',px,a.shape)
    return np.kron(a,np.ones((mal,mal)))>0
def runen(breit=143,hoch=50):
    p=unary_union(logo.runes()); b=p.bounds; k=min(breit/(b[2]-b[0]),hoch/(b[3]-b[1])); w,h=round((b[2]-b[0])*k),round((b[3]-b[1])*k)
    im=Image.new('L',(w*Q,h*Q)); d=ImageDraw.Draw(im)
    for g in getattr(p,'geoms',[p]):
        g=af.scale(af.translate(g,-b[0],-b[1]),k*Q,k*Q,origin=(0,0)); d.polygon([tuple(q) for q in g.exterior.coords],fill=255)
        for r in g.interiors: d.polygon([tuple(q) for q in r.coords],fill=0)
    return np.asarray(im).reshape(h,Q,w,Q).mean((1,3))/255>.5
H=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],float)
PAL=[H(c) for c in('fffbe0','ffe58a','ffc848','f09a2c','c8661e','8f3d1a')]
FL=['...a....','...aa...','..aba...','..abba..','.abbbaa.','.abccba.','abbccbba','abcccbba','.abccba.','..aaaa..']
def malen(m,name,flamme=True,leiste=True):
    h,w=m.shape; P=8; oh=h+2*P+(9 if leiste else 0); ow=max(W,w+2*P); x0=(ow-w)//2
    M=np.zeros((oh,ow),bool); M[P:P+h,x0:x0+w]=m
    kreuz=np.array([[0,1,0],[1,1,1],[0,1,0]],bool); voll=np.ones((3,3),bool)
    a1=dil(M,voll); a2=dil(a1,kreuz); a3=dil(a2,kreuz)
    o=np.zeros((oh,ow,4)); 
    def put(mm,c,al=255): o[mm]=list(c)+[al]
    put(np.roll(a3,3,0),H('0c0612'),110); put(np.roll(a3,1,0),H('1a0c24')); put(a3,H('2a1030')); put(a2,H('9a3230')); put(a1,H('240e2c'))
    up=~np.roll(M,1,0); dn=~np.roll(M,-1,0); le=~np.roll(M,1,1); ri=~np.roll(M,-1,1)
    for y in range(oh):
        for x in range(ow):
            if not M[y,x]: continue
            t=(y-P)/max(1,h-1)*3.0+.75; i=int(t)+(1 if (t%1)>.5+(.25 if (x+y)%2 else -.25) else 0)
            if up[y,x]: i=0
            elif dn[y,x]: i=5
            elif le[y,x]: i=max(0,i-1)
            elif ri[y,x]: i=min(5,i+1)
            o[y,x]=list(PAL[min(i,5)])+[255]
    if flamme:
        lab,n=label(~M); aussen=lab[0,0]; best=None
        for i in range(1,n+1):
            if i==aussen: continue
            ys,xs=np.where(lab==i)
            if xs.mean()<x0+w*.2 and (best is None or len(ys)>len(best[0])): best=(ys,xs)
        if best is not None:
            ys,xs=best; hh,ww=np.ptp(ys)+1,np.ptp(xs)+1; z=max(1,min(int(hh*.8/len(FL)*2)/2,int(ww*.98/8*2)/2)); cy,cx=(ys.min()+ys.max()+1)/2,(xs.min()+xs.max()+1)/2
            fh,fw=round(len(FL)*min(hh*.86/len(FL),ww*.92/8)),round(8*min(hh*.86/len(FL),ww*.92/8))
            for j in range(fh):
                for i in range(fw):
                    c=FL[int((j+.5)*len(FL)/fh)][int((i+.5)*8/fw)]; yy,xx=int(cy-fh/2)+j,int(round(cx-fw/2))+i
                    if c!='.' and not M[yy,xx]: o[yy,xx]=list(H({'a':'ff7a1e','b':'ffc23a','c':'fffbe0'}[c]))+[255]
    if leiste:
        y=P+h+P+1; mid=ow//2
        for dy in(-1,0,1): o[y+dy,mid-46:mid+47]=list(H('2a1030'))+[255]
        o[y,mid-45:mid-6]=o[y,mid+7:mid+46]=list(PAL[2])+[255]
        for r,c in((5,H('2a1030')),(4,PAL[3]),(2,PAL[0])):
            for dy in range(-r,r+1):
                yy=y+dy
                if 0<=yy<oh: o[yy,mid-(r-abs(dy)):mid+(r-abs(dy))+1]=list(c)+[255]
    im=Image.fromarray(o.astype('uint8'),'RGBA'); im.save(f'px_{name}.png'); return im
V={'1':lambda:runen(),'2':lambda:schrift('new-rocker',track=6),'3':lambda:schrift('pirata-one',hoch=52,track=10),'4':lambda:raster('jacquard-24',1),'5':lambda:raster('jersey-10',2),'6':lambda:schrift('pixelify-sans',track=0),'7':lambda:schrift('germania-one',hoch=50,track=8)}
if __name__=='__main__':
    os.system('rm -f px_*.png'); o=Image.new('RGB',(1400,4*300),(70,84,120))
    for i,(n,f) in enumerate(V.items()):
        im=malen(f(),n); print(n,im.size); k=min(4,680//im.width) or 1; a=im.resize((im.width*k,im.height*k),0); o.paste(a,(i%2*700+10,i//2*300+5),a)
    fs=['jersey-10','jersey-15','jersey-20','jersey-25','pixelify-sans','silkscreen','vt323','press-start-2p','handjet','tiny5','dotgothic16','jacquard-12']
    s=Image.new('RGB',(1400,len(fs)//2*92+8),(30,24,48)); d=ImageDraw.Draw(s); lab=ImageFont.truetype('/home/user/Romulus/oathlight/fonts/Grenze.ttf',18)
    for i,n in enumerate(fs):
        x,y=i%2*700+10,i//2*92; mm=TTFont(f'ttf/{n}.ttf').getBestCmap(); f=ImageFont.truetype(f'ttf/{n}.ttf',200); z=int(200*13/abs(f.getbbox('x')[3]-f.getbbox('x')[1])) if 1 else 30
        d.text((x,y+2),n+' fehlt:'+''.join(c for c in 'äöüÄÖÜß„“–…·' if ord(c) not in mm),font=lab,fill=(160,150,190))
        d.text((x,y+22),'Führe den Bund, stürme die Burg! 2/3',font=ImageFont.truetype(f'ttf/{n}.ttf',z),fill='white'); d.text((x,y+56),'Wellenmodus: Größe „Hoch“ – Tarin (Hauptmann)',font=ImageFont.truetype(f'ttf/{n}.ttf',int(z*.75)),fill='white')
    t=Image.new('RGB',(1400,o.height+s.height)); t.paste(o,(0,0)); t.paste(s,(0,o.height)); t.save('../c.png')
