// Zeichen fuer Truppenbanner und Befehle. Aufruf: node banner.js Zielordner
const {chromium}=require('playwright');const O=process.argv[2];
const I={
heal:'<path class="d" d="M-10 -32H10V-10H32V10H10V32H-10V10H-32V-10H-10Z"/>',
horse:'<path d="M-6 -34L2 -26C20 -22 30 -4 26 34H-14C-14 20 -4 14 0 4L-16 12C-22 14 -30 8 -28 2L-14 -20Z"/><path class="d" d="M2 -26C20 -22 30 -4 26 34L16 34C20 8 14 -10 -2 -18Z"/><circle class="k" cx="-8" cy="-10" r="2.5"/>',
hammer:'<g transform="rotate(40)"><path class="d" d="M-5 -10H5V38H-5Z"/><path d="M-24 -32H20L28 -21L20 -10H-24Z"/></g>',
axe:'<g transform="rotate(32)"><path class="d" d="M-4 -36H4V38H-4Z"/><path d="M4 -30C20 -38 30 -30 32 -12C30 2 20 8 4 0Z"/><path d="M-4 -30C-20 -38 -30 -30 -32 -12C-30 2 -20 8 -4 0Z"/></g>',
goblin:'<path d="M-18 -14L-44 -24L-24 8C-20 26 -8 32 0 32C8 32 20 26 24 8L44 -24L18 -14C10 -26 -10 -26 -18 -14Z"/><path class="k" d="M-15 -4L-4 2L-13 6ZM15 -4L4 2L13 6Z"/><path d="M-9 18L9 18" fill="none"/>',
orc:'<path d="M-26 -10C-26 -34 26 -34 26 -10L28 12C24 30 12 32 0 32C-12 32 -24 30 -28 12Z"/><path class="k" d="M-18 -8L-5 -2L-16 2ZM18 -8L5 -2L16 2Z"/><path class="d" d="M-20 26L-15 11L-9 26ZM20 26L15 11L9 26Z"/>',
skull:'<path d="M-28 -6C-28 -40 28 -40 28 -6C28 6 22 12 16 14V30H-16V14C-22 12 -28 6 -28 -6Z"/><circle class="k" cx="-11" cy="-4" r="7"/><circle class="k" cx="11" cy="-4" r="7"/><path class="k" d="M0 5L4 13H-4Z"/><path d="M-6 20V30M6 20V30" fill="none"/>',
imp:'<path class="d" d="M-14 -14L-30 -38L-26 -4ZM14 -14L30 -38L26 -4Z"/><path d="M-26 -4C-20 -24 20 -24 26 -4C24 18 10 30 0 36C-10 30 -24 18 -26 -4Z"/><path class="k" d="M-16 -4L-4 4L-14 8ZM16 -4L4 4L14 8Z"/>',
club:'<g transform="rotate(38)"><path class="d" d="M-5 6H5L4 40H-4Z"/><path d="M-14 -30C-10 -42 10 -42 14 -30L9 10H-9Z"/><path class="k" d="M-13 -20L-24 -24L-13 -11ZM13 -20L24 -24L13 -11ZM-10 -2L-20 -4L-9 6ZM10 -2L20 -4L9 6Z"/></g>',
wheel:'<path class="d" fill-rule="evenodd" d="M0 -34A34 34 0 1 1 -.1 -34ZM0 -23A23 23 0 1 0 .1 -23Z"/><path d="M-3.5 -26H3.5V26H-3.5Z"/><path d="M-26 -3.5V3.5H26V-3.5Z"/><circle cx="0" cy="0" r="8"/>',
life:'<path d="M-3 36C-4 18 -2 8 0 0L6 2C4 12 3 22 5 36Z"/><path class="d" d="M1 4C-6 -18 -22 -24 -36 -20C-34 -4 -20 8 1 4Z"/><path class="d" d="M3 -2C4 -24 18 -36 34 -34C36 -16 22 0 3 -2Z"/>',
halt:'<path d="M-20 4V-20C-20 -27 -11 -27 -11 -20V-28C-11 -36 -1 -36 -1 -28V-30C-1 -37 9 -37 9 -29V-24C9 -31 19 -31 19 -23V12C19 28 10 36 -2 36C-14 36 -20 30 -26 20L-35 4C-37 -3 -29 -6 -25 -1Z"/><path d="M-11 -20V0M-1 -28V-2M9 -26V0" fill="none"/>',
patrol:'<path class="d" d="M-34 -6V-20H8V-34L36 -13L8 8V-6Z"/><path d="M34 6V20H-8V34L-36 13L-8 -8V6Z"/>',
};
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:96,height:96}});
for(const k in I){await p.setContent(`<style>body{margin:0}.w :is(path,circle):not([fill]){fill:#fff}.w *{stroke:#171022;stroke-width:3;stroke-linejoin:round}.w .d{fill:url(#gl)!important}.w .k{fill:#171022!important}</style><svg width="96" height="96" viewBox="-46 -46 92 92"><defs><linearGradient id="gl" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe9a0"/><stop offset="1" stop-color="#d8952e"/></linearGradient></defs><g class="w">${I[k]}</g></svg>`);
await p.screenshot({path:`${O}/${k}.png`,omitBackground:true})}
await b.close()})();
