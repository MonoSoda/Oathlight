import json,subprocess,sys
S='/tmp/claude-0/s/473829525900/scratchpad/'
src=open(S+'mock.py').read().split('def m1():')[0]; exec(src)
from concurrent.futures import ProcessPoolExecutor
K=3; WW,HH=594,242
INFO={3:('Die Kristall-','straße',['Geschafft!']),4:('Die Wacht am','Raureifhügel',['Wetter: Schnee','Ziel: Halten']),5:('Noch','verborgen',['Erst Mission 4','gewinnen']),6:('Noch','verborgen',['Erst Mission 5','gewinnen'])}
NAME=dict(a='A  Kamerafahrt',b='B  Aufstieg von unten nach oben',c='C  Inselwelten',d='D  Drehbare Welt')
HOW=dict(a='Wischen: Kamera fliegt zum nächsten Turm',b='Nach unten ziehen: weiter hinauf zur Festung',c='Wischen: nächste Insel. Tippen: Turm wählen',d='Ziehen: Welt drehen, vorne liegt die Mission')
def T(d,x,y,t,s,c,a='lt',o='#141020'):
    f=J(s)
    for dx in (-3,0,3):
        for dy in (-3,0,3,5): d.text((x*K+dx,y*K+dy),t,font=f,fill=o,anchor=a)
    d.text((x*K,y*K),t,font=f,fill=c,anchor=a)
def frame(m,f,nodes):
    t=f/15; seq=[3,4,6] if m=='c' else [3,4,5]
    im=Image.open(f'{S}pf/{m}/{f:04d}.png').convert('RGB'); d=ImageDraw.Draw(im)
    cur=seq[0] if t<2.4 else seq[1] if t<5.9 else seq[2]
    box(d,(440,40,585,214),'#24385c','#c8964a','#f0cf86')
    lock=cur>4
    if t>1.4 and not(1.4<t<3.6): box(d,(450,182,575,206),'#5c5468' if lock else '#c83c30','#8c86a0' if lock else '#ffd45c','#c8c4d4' if lock else '#ffe8a0')
    if m=='c':
        isl=0 if t<2.5 else 1 if t<5.9 else 2
        for i in range(5):
            x=190+i*16; d.rectangle((x,226,x+8,234),fill='#141020'); d.rectangle((x+1,227,x+7,233),fill='#ffd45c' if i==isl else '#7c8cb0')
    if m in 'ac':
        for x,s in ((14,1),(424,-1)):
            for i in range(9): d.line((x+s*i,121-i,x+s*i,121+i),fill='#141020'); 
            for i in range(2,8): d.line((x+s*i+s,121-i+2,x+s*i+s,121+i-2),fill='#ffd45c')
    if 4.6<t<6.9:
        u=min(max((t-5)/1.5,0),1); fx,fy=(310-u*150,190) if m!='b' else (250,90+u*90)
        d.ellipse((fx-11,fy-11,fx+11,fy+11),outline='#141020',width=2); d.ellipse((fx-9,fy-9,fx+9,fy+9),fill='#ffffff',outline='#ffd45c',width=2)
    q=im.resize((WW*K,HH*K),Image.NEAREST); d=ImageDraw.Draw(q)
    for i,(x,y) in enumerate(nodes[f]):
        if i<8 and 8<x<425 and 20<y<232: T(d,x,y+(9 if m=='a' else 6),str(i+1),37.5 if m!='d' else 30,'#ffd45c' if i<3 else '#ffffff','mt')
    a,b,l=INFO[cur]; T(d,450,50,f'Mission {cur}',37.5,'#ffd45c'); T(d,450,68,a,45,'#ffffff'); T(d,450,85,b,45,'#ffffff')
    for i,x in enumerate(l): T(d,450,112+i*15,x,37.5,'#ffffff')
    if t>1.4 and not(1.4<t<3.6): T(d,512,194,'Verschlossen' if lock else 'Aufbrechen',45,'#ffffff','mm')
    T(d,10,7,NAME[m],60,'#ffd45c'); T(d,585,10,HOW[m],37.5,'#ffffff','rt')
    return q
def make(m):
    nodes=json.load(open(f'{S}pf/{m}/n.json'))
    p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{WW*K}x{HH*K}','-r','15','-i','-','-c:v','libx264','-threads','1','-crf','21','-pix_fmt','yuv420p','-movflags','+faststart',f'{S}pf/{m}.mp4'],stdin=subprocess.PIPE)
    for f in range(120):
        q=frame(m,f,nodes); p.stdin.write(q.tobytes())
        if f in (10,40,63,88): q.save(f'{S}pf/{m}_{f}.png')
    p.stdin.close(); p.wait()
if __name__=='__main__':
    with ProcessPoolExecutor(4) as e: list(e.map(make,'abcd'))
    open(S+'pf/l.txt','w').write(''.join(f"file '{S}pf/{m}.mp4'\n" for m in 'abcd'))
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','concat','-safe','0','-i',S+'pf/l.txt','-c','copy','-movflags','+faststart',S+'zeigen/Kampagnenpfad.mp4'])
    o=Image.new('RGB',(WW*K+20,4*(HH*K+10)))
    for i,m in enumerate('abcd'): o.paste(Image.open(f'{S}pf/{m}_63.png'),(10,i*(HH*K+10)+5))
    o.save(S+'zeigen/Kampagnenpfad_Uebersicht.png')
