const fs=require('fs'),{chromium}=require('playwright');const S=process.argv[2];
let src=fs.readFileSync(S+'/web/gen3.js','utf8');
const a=src.indexOf('const I={');const head=src.slice(0,a);const sh=(head.match(/const SH=.*?;/s)||[''])[0];
const body=src.slice(a,src.indexOf('const C={'));
const I=new Function(sh+body+';return I')();
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:96,height:96}});
for(const k of Object.keys(I)){if(k=='none')continue;
await p.setContent(`<style>body{margin:0}.w :is(path,circle):not([fill]){fill:#fff}.w *{stroke:#171022;stroke-width:3;stroke-linejoin:round}.w .d{fill:url(#gl)!important}.w .k{fill:#171022!important}</style><svg width="96" height="96" viewBox="-46 -46 92 92"><defs><linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a0"/><stop offset="1" stop-color="#d8952e"/></linearGradient></defs><g class="w">${I[k]}</g></svg>`);
await p.screenshot({path:`${S}/ic/${k}.png`,omitBackground:true})}
await b.close()})();
