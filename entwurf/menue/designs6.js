const {chromium}=require('playwright'),fs=require('fs');const S='/tmp/claude-0/s/473829525900/scratchpad/';
const SH='M-46,-47 Q-22,-42 0,-52 Q22,-42 46,-47 C49,2 36,36 0,58 C-36,36 -49,2 -46,-47Z';
const g=(c,b)=>`fill="${c}"`+(b||'');
// Zeichen: helle Elfenbeinflaechen mit dunkler Kante
const I={
all:[-20,20,0].map((x,i)=>`<g transform="translate(${x},${i==2?4:-3}) scale(${i==2?1:.82})"><path d="M-11,24 Q-13,2 0,1 Q13,2 11,24Z"/><circle cy="-10" r="8.5"/><path d="M-10,-11 A10,10 0 0 1 10,-11 L10,-7 L-10,-7Z" class="d"/></g>`).join(''),
multi:[-15,11].map(x=>`<g transform="translate(${x},-2)"><path d="M-11,24 Q-13,2 0,1 Q13,2 11,24Z"/><circle cy="-10" r="8.5"/></g>`).join('')+'<path class="d" d="M15,6h8v9h9v8h-9v9h-8v-9h-9v-8h9z"/>',
eye:'<path d="M-31,0 Q0,-30 31,0 Q0,28 -31,0Z"/><circle r="11" class="k"/><circle r="6" class="d"/><circle cx="-3" cy="-4" r="2.5"/>',
crown:'<path class="d" d="M-28,18 L-31,-16 L-14,-1 L0,-24 L14,-1 L31,-16 L28,18Z"/><path d="M-28,18h56v8h-56z"/><circle cx="-31" cy="-18" r="4"/><circle cy="-27" r="4.5"/><circle cx="31" cy="-18" r="4"/><circle cy="10" r="4" fill="#d8343c"/>',
star:'<path class="d" d="M0,-32 L9,-10 L32,-9 L14,6 L20,29 L0,16 L-20,29 L-14,6 L-32,-9 L-9,-10Z"/>',
arrow:'<path d="M-12,-24 L2,-24 L22,0 L2,24 L-12,24 L8,0Z"/>',
pause:'<path d="M-17,-22h12v44h-12z M5,-22h12v44h-12z"/>',
wall:'<g transform="translate(-13,2) scale(.42)"><path d="'+SH+'"/></g><g transform="translate(13,2) scale(.42)"><path d="'+SH+'"/></g><g transform="translate(0,4) scale(.52)"><path class="d" d="'+SH+'"/><path d="M-7,-46h14v96l-7,6l-7,-6z M-46,-14h92v14h-92z" stroke="none"/></g>',
volley:[-16,0,16].map((x,i)=>`<g transform="translate(${x},${i==1?4:-4}) rotate(18)"><path class="d" d="M-1.8,-24h3.6v38h-3.6z"/><path d="M-7,12 L0,28 L7,12Z"/><path d="M-6,-30 L0,-22 L6,-30 L6,-20 L0,-13 L-6,-20Z" fill="#e0504a"/></g>`).join(''),
camp:'<path d="M-15,28 L-11,0 L11,0 L15,28Z"/><path d="M-18,-7h36v8h-36z"/><path d="M0,-38 Q14,-22 11,-8 L-11,-8 Q-14,-18 -5,-24 Q-3,-18 0,-38Z" fill="#ff9a2e"/><path d="M1,-24 Q7,-15 5,-8 L-5,-8 Q-6,-15 1,-24Z" fill="#ffe27a" stroke="none"/>',
book:'<path d="M0,-18 Q-16,-27 -32,-20 V20 Q-16,13 0,22 Q16,13 32,20 V-20 Q16,-27 0,-18Z"/><path d="M0,-18V22 M-25,-9q10,-3 18,1 M-25,1q10,-3 18,1 M25,-9q-10,-3 -18,1 M25,1q-10,-3 -18,1" fill="none"/>',
swords:[1,-1].map(k=>`<g transform="scale(${k},1) rotate(42)"><path d="M-4,12 L-4,-30 L0,-37 L4,-30 L4,12Z"/><path class="d" d="M-12,11h24v6h-24z M-3,17h6v13h-6z"/></g>`).join(''),
gear:'<path fill-rule="evenodd" d="'+(()=>{let p='';for(let i=0;i<32;i++){const a=i*Math.PI/16-Math.PI/32,r=(i>>1)%2?22:30;p+=(i?'L':'M')+(Math.cos(a)*r).toFixed(1)+','+(Math.sin(a)*r).toFixed(1)}return p+'Z M10,0 A10,10 0 1 0 -10,0 A10,10 0 1 0 10,0Z'})()+'"/>',
door:'<path d="M-20,28 V-10 Q-20,-30 0,-30 Q20,-30 20,-10 V28Z" class="d"/><path d="M-13,28 V-9 Q-13,-23 0,-23 Q13,-23 13,-9 V28Z" fill="#8a5228"/><circle cx="7" cy="6" r="3"/>'};
const C={blue:['#5b8ee8','#1f3f96'],green:['#4fb07c','#1d5c41'],violet:['#a067d6','#4c2284'],amber:['#eaa844','#96580f'],red:['#e8594c','#8c1a24'],grey:['#7f86a4','#363b55'],wood:['#a56a38','#5b3216']};
const HI={blue:'#a9d2ff',green:'#a4f2c4',violet:'#dcb4ff',amber:'#ffe09a',red:'#ffb0a0',grey:'#d4dcf4'};
const defs=Object.entries(C).map(([k,[a,b]])=>`<linearGradient id="${k}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient><linearGradient id="${k}f" x1="0" x2="1"><stop offset="0" stop-color="${b}"/><stop offset=".22" stop-color="${a}"/><stop offset=".45" stop-color="${b}"/><stop offset=".7" stop-color="${a}"/><stop offset="1" stop-color="${b}"/></linearGradient>`).join('')+`<linearGradient id="gold" x1="0" y1="0" x2=".6" y2="1"><stop offset="0" stop-color="#fff3bd"/><stop offset=".35" stop-color="#e6b04a"/><stop offset=".6" stop-color="#9a6420"/><stop offset="1" stop-color="#f3cf78"/></linearGradient><linearGradient id="ivory" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fffdf2"/><stop offset="1" stop-color="#d9c79c"/></linearGradient><linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a0"/><stop offset="1" stop-color="#d8952e"/></linearGradient><filter id="sh" x="-40%" y="-40%" width="180%" height="190%"><feDropShadow dx="0" dy="5" stdDeviation="4" flood-color="#0a0818" flood-opacity=".65"/></filter><filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feDropShadow dx="0" dy="0" stdDeviation="8" flood-color="#ffe27a"/></filter><radialGradient id="glass" cx=".35" cy=".25" r=".95"><stop offset="0" stop-color="#4a4f9e"/><stop offset=".55" stop-color="#1d1f52"/><stop offset="1" stop-color="#0c0d2a"/></radialGradient><linearGradient id="night" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3a3f66"/><stop offset="1" stop-color="#161830"/></linearGradient><linearGradient id="stone" x1="0" y1="0" x2=".5" y2="1"><stop offset="0" stop-color="#8f93a6"/><stop offset=".5" stop-color="#5f6377"/><stop offset="1" stop-color="#3a3d50"/></linearGradient><linearGradient id="paper" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f9ebc6"/><stop offset="1" stop-color="#d9bb84"/></linearGradient><filter id="rough" x="-5%" y="-10%" width="110%" height="120%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="3" seed="4" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="7"/></filter><filter id="grain" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".09" numOctaves="4" seed="8"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 .05  0 0 0 1.5 -.62"/><feComposite in2="SourceGraphic" operator="in"/></filter>${Object.entries(HI).map(([k,c])=>`<filter id="g${k}" x="-60%" y="-60%" width="220%" height="220%"><feDropShadow dx="0" dy="0" stdDeviation="3.5" flood-color="${c}"/><feDropShadow dx="0" dy="0" stdDeviation="8" flood-color="${c}" flood-opacity=".7"/></filter>`).join('')}`;

const DK='#171022';
const txt=(x,y,t,s,c='#fff3d2',a='middle',o=1)=>`<text x="${x}" y="${y}" font-size="${s}" fill="${c}" text-anchor="${a}" ${o?`stroke="${DK}" stroke-width="${s*.2}" paint-order="stroke" stroke-linejoin="round"`:''}>${t}</text>`;
const NAMES={1:'6A  Mit Goldrand',2:'6B  Dunkel mit Leuchtkante',3:'6C  Rund und glänzend',4:'6D  In Stein gefasst',5:'6E  In Holz gefasst',6:'6F  Matt und klar'};
const HEX='M0,-54 L44,-28 L44,28 L0,54 L-44,28 L-44,-28Z';
const ROCK='M-34,-48 L18,-52 L46,-30 L50,18 L30,48 L-22,52 L-48,30 L-50,-20Z';
const blob=(()=>{let p='';for(let i=0;i<40;i++){const a=i*Math.PI/20,r=49+3.5*Math.sin(a*5+1)+2.5*Math.sin(a*8);p+=(i?'L':'M')+(Math.cos(a)*r).toFixed(1)+','+(Math.sin(a)*r).toFixed(1)}return p+'Z'})();

// Grundform: dicker Knopf mit Sockel. rr zeichnet ein Rechteck mit Rundung
const rr=(x,y,w,h,r,f,e='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${f}" ${e}/>`;
function slab(v,x,y,w,h,c,big){const [A,B]=C[c],H=HI[c],q=big?1:.9,D=9*q,r=(v==3?h/2:22*q);
 const f=`url(#${c})`,k=`stroke="${DK}" stroke-width="3"`;
 if(v==1) return rr(x-4,y-4,w+8,h+D+8,r+4,DK)+rr(x,y+D,w,h,r,'#7a4a14')+rr(x,y,w,h,r,'url(#gold)')+rr(x+7,y+7,w-14,h-14,r-6,f,k)+rr(x+12,y+11,w-24,h*.27,r*.55,'#fff','opacity=".25"');
 if(v==2) return rr(x-4,y-4,w+8,h+D+8,r+4,DK)+rr(x,y+D,w,h,r,B)+rr(x,y,w,h,r,'url(#night)',`stroke="${A}" stroke-width="4"`)+rr(x+8,y+7,w-16,h*.25,r*.55,'#fff','opacity=".12"')+rr(x+14,y+h-10,w-28,4,2,H,'opacity=".9"');
 if(v==3) return rr(x-4,y-4,w+8,h+D+8,r+4,'#fff8e2',`stroke="${DK}" stroke-width="3"`)+rr(x,y+D,w,h,r,B)+rr(x,y,w,h,r,f)+rr(x+r*.42,y+6,w-r*.84,h*.34,h*.17,'#fff','opacity=".42"')+rr(x+r*.8,y+h-10,w-r*1.6,5,2.5,'#fff','opacity=".22"');
 if(v==4){const m=w>200?18:11;return rr(x-4,y-4,w+8,h+D+8,r*.55+4,DK)+rr(x,y+D,w,h,r*.55,'#2c2f42')+rr(x,y,w,h,r*.55,'url(#stone)')+rr(x,y,w,h,r*.55,'#000','filter="url(#grain)" opacity=".5"')+rr(x+3,y+3,w-6,5,2.5,'#fff','opacity=".4"')+rr(x+m*.8,y+9,w-m*1.6,h-18,r*.35,f,k)+rr(x+m*.8+4,y+13,w-m*1.6-8,h*.22,5,'#fff','opacity=".22"')}
 if(v==5){let g='';for(let i=1;i<4;i++)g+=`<path d="M${x+6},${y+h*i/4} q${w*.25},${i%2?4:-4} ${w*.5},0 t${w*.5-12},0" stroke="#4a2810" stroke-width="1.6" fill="none" opacity=".55"/>`;
  const n=[[x+7,y+7],[x+w-7,y+7],[x+7,y+h-7],[x+w-7,y+h-7]].map(p=>`<circle cx="${p[0]}" cy="${p[1]}" r="3.4" fill="#e9d9a8" stroke="${DK}" stroke-width="1.4"/>`).join('');
  return rr(x-4,y-4,w+8,h+D+8,r*.7+4,DK)+rr(x,y+D,w,h,r*.7,'#45250f')+rr(x,y,w,h,r*.7,'url(#wood)')+g+rr(x+11,y+11,w-22,h-22,r*.5,f,k)+rr(x+15,y+14,w-30,h*.2,6,'#fff','opacity=".22"')+n}
 const id='c'+Math.round(x*10)+'_'+Math.round(y*10)+c+Math.round(w);
 let st='';for(let i=-1;i<w/22+4;i++)st+=`<path d="M${x+i*22},${y+h} l${h},${-h} h9 l${-h},${h}Z" fill="#fff" opacity=".07"/>`;
 return rr(x-4,y-4,w+8,h+D+8,r+4,DK)+rr(x,y+D,w,h,r,B)+`<clipPath id="${id}">${rr(x,y,w,h,r,'#fff')}</clipPath>`+rr(x,y,w,h,r,A)+`<g clip-path="url(#${id})">${st}<rect x="${x}" y="${y+h*.55}" width="${w}" height="${h}" fill="${B}" opacity=".35"/></g>`+rr(x+3.5,y+3.5,w-7,h-7,r-3,'none',`stroke="${H}" stroke-width="3" opacity=".9"`)}
function btn(v,x,y,s,c,ic,on){const gl=on?'filter="url(#glow)"':'filter="url(#sh)"';const z=[0,.88,.92,.92,.86,.8,.96][v];
 return `<g transform="translate(${x},${y}) scale(${s})" ${gl}>${slab(v,-46,-49,92,90,c,1)}<g class="i ${v==2?'t':'w'}" style="--h:${HI[c]}" transform="translate(0,-4) scale(${z})">${I[ic]}</g></g>`}
function bar(v,x,y,w,h,c,on){return `<g ${on?'filter="url(#glow)"':'filter="url(#sh)"'}>${slab(v,x,y,w,h-4,c,0)}</g>`}
function game(v){let o='';const ink='#ffd873',ink2='#fff3d2',ou=1;
 const pl=(x,y,w,h)=>'<g filter="url(#sh)">'+({1:rr(x-3,y-3,w+6,h+10,20,DK)+rr(x,y,w,h,18,'url(#gold)')+rr(x+6,y+6,w-12,h-12,13,'#1d2350'),2:rr(x-3,y-3,w+6,h+10,20,DK)+rr(x,y,w,h,18,'url(#night)','stroke="#7f86c8" stroke-width="4"'),3:rr(x-3,y-3,w+6,h+10,26,'#fff8e2')+rr(x+2,y+2,w-4,h-1,22,'#2f3c86'),4:rr(x-3,y-3,w+6,h+10,13,DK)+rr(x,y,w,h,10,'url(#stone)')+rr(x,y,w,h,10,'#000','filter="url(#grain)" opacity=".5"')+rr(x+8,y+8,w-16,h-16,6,'#23263e'),5:rr(x-3,y-3,w+6,h+10,17,DK)+rr(x,y,w,h,14,'url(#wood)')+rr(x+8,y+8,w-16,h-16,9,'#2b1d28'),6:rr(x-3,y-3,w+6,h+10,20,DK)+rr(x,y,w,h,18,'#39457e')+rr(x+4,y+4,w-8,h-8,14,'none','stroke="#a9b6f0" stroke-width="2.5"')})[v]+'</g>';
 o+=pl(20,20,520,100)+txt(48,62,'Das Tal am Grauen Fluss',34,ink,'start',ou)+txt(48,100,'Erobere die Schartenburg',30,ink2,'start',ou);
 o+=pl(1672,18,170,170)+`<image href="karte.png" x="1684" y="30" width="146" height="146"/>`;
 o+=btn(v,1610,70,.76,'grey','pause');
 [1,2,3].forEach((n,i)=>{const x=1470+i*72;o+=btn(v,x,162,.52,'blue','none')+txt(x,173,n,33)});
 [['all','Alle','blue'],['multi','Mehrere','green'],['eye','Lauern','violet'],['crown','Hauptmann','amber'],['star','Fähigkeiten','red'],['arrow','Einklappen','grey']].forEach(([i,t,c],k)=>{const x=960+k*164;o+=btn(v,x,648,1.05,c,i,k==4)+txt(x,743,t,29)});
 [['wall','Schildwall'],['volley','Pfeilhagel']].forEach(([i,t],k)=>{const x=1452+k*164;o+=btn(v,x,462,1.05,'red',i)+txt(x,558,t,29,'#ffd873')});
 return o}
function menu(v){let o=`<g filter="url(#sh)"><text x="70" y="150" font-size="168" font-weight="700" fill="url(#gl)" stroke="#2a1430" stroke-width="12" paint-order="stroke" stroke-linejoin="round">Oathlight</text></g>`;
 [['camp','Kampagne','red'],['book','Tutorial','blue'],['swords','Wellenmodus','violet'],['gear','Optionen','green'],['door','Beenden','grey']].forEach(([i,t,c],k)=>{const y=196+k*111;o+=bar(v,96,y,620,84,c,k==0)+btn(v,118,y+42,.86,c,i)+txt(196,y+59,t,50,'#fff3d2','start',1)});
 return o}
I.none='';
(async()=>{const b=await chromium.launch();await Promise.all([1,2,3,4,5,6].map(async v=>{const p=await b.newPage({viewport:{width:1892,height:1604}});
 const f=`${S}web/m${v}.html`;fs.writeFileSync(f,`<style>@font-face{font-family:G;src:url(Grenze.ttf);font-weight:100 900}*{font-family:G;font-weight:600}body{margin:0;background:#1a1626}h1{color:#ffd873;font-size:44px;margin:0;padding:2px 20px 0;height:56px;line-height:56px}svg{display:block;margin:0 16px 14px}
 .i *{stroke:#1c1220;stroke-width:2.2;stroke-linejoin:round}.i :is(path,circle):not([fill]){fill:url(#ivory)}.i .d{fill:url(#gl)!important}.i .k{fill:#1c1220!important}
 .w :is(path,circle):not([fill]){fill:#fff}.w *{stroke:#171022;stroke-width:3}
 .t :is(path,circle):not([fill]){fill:var(--h)}.t *{stroke:#0e0f20;stroke-width:2.6}
 .r :is(path,circle){fill:var(--h)!important;stroke:#fff;stroke-width:.8}.r .k{fill:#33364a!important}.r .d{fill:#fff!important}
 .x :is(path,circle){fill:var(--h)!important;stroke:var(--b);stroke-width:2.4}.x .k{fill:var(--b)!important}
 .s :is(path,circle):not([fill]){fill:#fffbe8}.s *{stroke:#0c0d2a;stroke-width:2}</style><h1>${NAMES[v]}</h1>`+[['spiel',game],['titel',menu]].map(([n,q])=>`<svg width="1860" height="756" viewBox="0 0 1860 756"><defs>${defs}</defs><image href="${n}.png" width="1860" height="756"/>${q(v)}</svg>`).join(''));
 await p.goto('file://'+f);await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:`${S}zeigen/Design_6${'_ABCDEF'[v]}.png`})}));await b.close()})();
