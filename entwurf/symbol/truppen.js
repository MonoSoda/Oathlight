// Truppenzeichen im Stil von icons/ui: Weiss und Gold mit dunklem Rand. node truppen.js <Zielordner>
const { chromium } = require('playwright');
const out = process.argv[2];
const W = 'fill="#fff"', G = 'fill="url(#g)"', D = 'fill="#171022" stroke="none"';
const S = {
  slinger: {
    A: `<path d="M20 84 L50 42" stroke="#171022" stroke-width="17"/><path d="M20 84 L50 42" stroke="#fff" stroke-width="8"/><path d="M50 42 Q46 14 70 12 M50 42 Q78 48 82 28" fill="none" stroke="#171022" stroke-width="12"/><path d="M50 42 Q46 14 70 12 M50 42 Q78 48 82 28" fill="none" stroke="#e9a93c" stroke-width="5"/><circle cx="76" cy="19" r="13" ${W}/>`,
    B: `<path d="M12 20 Q48 92 84 20" fill="none" stroke="#171022" stroke-width="13"/><path d="M12 20 Q48 92 84 20" fill="none" stroke="#e9a93c" stroke-width="6"/><path d="M24 50 Q48 92 72 50 Z" ${G}/><circle cx="48" cy="42" r="19" ${W}/>`,
    C: `<path d="M4 34 L26 44 Q30 32 48 32 Q66 32 70 44 L92 34 L76 62 Q70 90 48 90 Q26 90 20 62 Z" ${W}/><path d="M33 58 l12 6 -10 6z M63 58 l-12 6 10 6z M40 78h16v3h-16z" ${D}/><circle cx="24" cy="16" r="9" ${G}/><circle cx="48" cy="12" r="9" ${G}/><circle cx="72" cy="16" r="9" ${G}/>`,
  },
  toad: {
    A: `<path d="M8 58 Q8 36 24 34 Q22 14 36 14 Q48 14 47 30 L49 30 Q48 14 60 14 Q74 14 72 34 Q88 36 88 58 Q86 84 48 84 Q10 84 8 58Z" ${W}/><path d="M12 56 Q48 72 84 56" fill="none"/><circle cx="35" cy="27" r="6" ${D}/><circle cx="61" cy="27" r="6" ${D}/>`,
    B: `<path d="M10 78 Q6 60 26 46 Q40 34 56 32 Q58 16 70 18 Q80 20 80 32 Q92 36 90 46 Q86 54 70 54 Q70 66 78 78 L64 78 Q58 70 54 64 Q50 72 54 78Z" ${W}/><path d="M18 74 Q20 56 36 58 Q48 62 40 78 L16 78Z" ${G}/><circle cx="70" cy="29" r="5" ${D}/>`,
    C: `<path d="M8 66 Q8 46 24 44 Q22 28 36 28 Q47 28 47 42 L49 42 Q49 28 60 28 Q74 28 72 44 Q88 46 88 66 Q84 88 48 88 Q12 88 8 66Z" ${W}/><path d="M13 64 Q48 78 83 64" fill="none"/><circle cx="35" cy="40" r="5.5" ${D}/><circle cx="61" cy="40" r="5.5" ${D}/><path d="M20 24 Q48 32 76 24 L64 20 Q62 4 48 4 Q34 4 32 20Z" ${G}/>`,
  },
  herald: {
    A: `<path d="M8 40 L20 34 Q54 36 80 12 L88 70 Q58 46 24 54 L10 54Z" ${W}/><path d="M77 10 L88 8 L94 72 L84 74Z" ${G}/><path d="M28 54 L46 50 L50 84 L39 76 L30 84Z" ${G}/>`,
    B: `<path d="M14 24 H82 V74 H14Z" ${W}/><path d="M14 24 L48 54 L82 24" fill="none"/><circle cx="48" cy="58" r="13" ${G}/>`,
  },
  ram: {
    A: `<path d="M8 34 H56 V60 H8Z" ${G}/><path d="M54 26 H68 Q90 32 90 47 Q90 62 68 68 H54Z" ${W}/><path d="M22 34 V12 M44 34 V12" stroke-width="6"/><path d="M12 8 H54" stroke-width="10"/><path d="M20 60 V74 M44 60 V74"/><circle cx="20" cy="78" r="10" ${W}/><circle cx="46" cy="78" r="10" ${W}/>`,
    B: `<path d="M34 26 Q48 16 62 26 L60 66 Q56 86 48 86 Q40 86 36 66Z" ${W}/><path d="M36 28 Q12 10 8 36 Q8 58 26 56 Q32 50 26 45 Q18 46 20 37 Q24 30 35 42Z M60 28 Q84 10 88 36 Q88 58 70 56 Q64 50 70 45 Q78 46 76 37 Q72 30 61 42Z" ${G}/><circle cx="42" cy="50" r="3.5" ${D}/><circle cx="54" cy="50" r="3.5" ${D}/>`,
    C: `<path d="M6 40 L48 12 L90 40 L80 48 L48 28 L16 48Z" ${G}/><path d="M10 52 H64 V68 H10Z" ${W}/><path d="M62 44 H76 L92 60 L76 76 H62Z" ${G}/><circle cx="26" cy="80" r="10" ${W}/><circle cx="54" cy="80" r="10" ${W}/>`,
  },
  catapult: {
    A: `<path d="M34 66 L66 24" stroke-width="17"/><path d="M34 66 L66 24" stroke="#fff" stroke-width="8"/><path d="M56 12 Q58 36 84 34 Q84 20 74 12Z" ${W}/><circle cx="74" cy="17" r="12" ${G}/><path d="M8 62 H84 V74 H8Z" ${G}/><circle cx="22" cy="78" r="11" ${W}/><circle cx="68" cy="78" r="11" ${W}/>`,
    B: `<path d="M16 76 L38 30 L60 76Z" fill="none" stroke-width="15"/><path d="M16 76 L38 30 L60 76Z" fill="none" stroke="#e9a93c" stroke-width="7"/><path d="M14 52 L74 16" stroke-width="15"/><path d="M14 52 L74 16" stroke="#fff" stroke-width="7"/><path d="M4 48 H26 V68 H4Z" ${W}/><circle cx="78" cy="18" r="13" ${W}/>`,
    C: `<circle cx="66" cy="32" r="22" ${W}/><path d="M58 24 l8 6 -3 8" fill="none" stroke-width="4"/><path d="M40 46 Q22 58 12 84 M52 58 Q38 68 32 88 M34 30 Q16 38 6 56" fill="none" stroke="#171022" stroke-width="13"/><path d="M40 46 Q22 58 12 84 M52 58 Q38 68 32 88 M34 30 Q16 38 6 56" fill="none" stroke="#e9a93c" stroke-width="6"/>`,
  },
  belfry: {
    A: `<path d="M26 28 H66 L72 78 H20Z" ${W}/><path d="M18 30 L46 6 L74 30Z" ${G}/><path d="M64 40 L92 34 V44 L66 52Z" ${G}/><path d="M38 44 H54 V60 H38Z" ${D}/><circle cx="30" cy="82" r="10" ${G}/><circle cx="62" cy="82" r="10" ${G}/>`,
    B: `<path d="M26 20 H36 V28 H42 V20 H52 V28 H58 V20 H68 V76 H26Z" ${W}/><path d="M26 40 H68 M26 58 H68" stroke-width="4"/><circle cx="34" cy="82" r="10" ${G}/><circle cx="60" cy="82" r="10" ${G}/>`,
    C: `<path d="M14 10 H54 V76 H14Z" ${G}/><path d="M26 70 V20 M42 70 V20 M26 30 H42 M26 44 H42 M26 58 H42" stroke-width="5"/><path d="M52 16 L90 30 V42 L52 30Z" ${W}/><circle cx="22" cy="82" r="10" ${W}/><circle cx="48" cy="82" r="10" ${W}/>`,
  },
  hunter: {
    A: `<path d="M16 80 L66 30" stroke-width="16"/><path d="M16 80 L66 30" stroke="#e9a93c" stroke-width="7"/><path d="M88 8 L82 46 L50 14Z" ${W}/><path d="M10 64 L24 62 L34 72 L32 86 L20 76Z" ${W}/>`,
    B: `<path d="M6 62 Q30 74 90 54 Q78 48 68 50 Q62 24 46 22 Q28 22 24 54Z" ${W}/><path d="M24 54 Q46 60 68 50 L67 42 Q46 50 26 45Z" ${G}/><path d="M54 40 Q60 12 86 6 Q86 30 62 44Z" ${G}/>`,
    C: `<path d="M34 34 L22 8 M48 34 V6 M62 34 L74 8" stroke-width="13"/><path d="M34 34 L22 8 M48 34 V6 M62 34 L74 8" stroke="#fff" stroke-width="6"/><path d="M28 34 H68 L62 90 H34Z" ${G}/><path d="M30 46 H66 L65 56 H31Z" ${W}/>`,
  },
};
(async () => {
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 96, height: 96 } });
  for (const n in S) for (const v in S[n]) {
    await p.setContent(`<style>*{margin:0;background:transparent}</style><svg width="96" height="96" viewBox="0 0 96 96" stroke="#171022" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffe08a"/><stop offset="1" stop-color="#dd8f2c"/></linearGradient></defs>${S[n][v]}</svg>`);
    await p.screenshot({ path: `${out}/${n}_${v}.png`, omitBackground: true });
  }
  await b.close();
})();
