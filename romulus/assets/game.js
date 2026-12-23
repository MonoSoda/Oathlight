'use strict';
/* Romulus - eigenstaendiges Echtzeit-Taktikspiel fuer Touchscreens */
const $ = id => document.getElementById(id);
const T = 40, TAU = Math.PI * 2;
const GRASS = 0, TALL = 1, WOOD = 2, HILL = 3, WATER = 4, FORD = 5, ROCK = 6, WALL = 7, GATE = 8, ROAD = 9;
const clamp = (v, a, b) => v < a ? a : v > b ? b : v;
const dist = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
const COL = [
  { main: '#a93228', dark: '#6e1d18', light: '#f0c9a0', name: 'Römer' },
  { main: '#44698c', dark: '#29435e', light: '#a9c6dc', name: 'Germanen' }
];
const UT = {
  wache:  { n: 'Legionäre', men: 24, hp: 13, atk: .55, spd: 46, vis: 240, cols: 8, info: 'Zäh im Nahkampf' },
  speer:  { n: 'Auxiliare', men: 20, hp: 10, atk: .5,  spd: 54, vis: 240, cols: 7, info: 'Speere, stark gegen Reiter' },
  bogner: { n: 'Bogenschützen',      men: 16, hp: 6,  atk: .2,  spd: 58, vis: 270, cols: 8, rng: 210, shot: .42, light: 1, info: 'Fernkampf, darf in den Wald' },
  reiter: { n: 'Equites',      men: 12, hp: 16, atk: .95, spd: 105, vis: 270, cols: 4, cav: 1, info: 'Schnell, stark gegen Schützen' },
  kund:   { n: 'Kundschafter', men: 4, hp: 9,  atk: .3,  spd: 88, vis: 380, cols: 2, light: 1, scout: 1, info: 'Sieht weit und findet Verstecke' },
  wagen:  { n: 'Tross',       men: 1,  hp: 190, atk: 0,  spd: 25, vis: 160, cols: 1, cav: 1, passive: 1 }
};
const RECRUIT = ['wache', 'speer', 'bogner', 'reiter', 'kund'];
const MAX_SQ = 10;

/* ---------- Ton ---------- */
let AC = null, muted = false, lastS = {};
function snd(kind) {
  if (muted || !G || G.sim) return;
  const now = performance.now();
  if (now - (lastS[kind] || 0) < 130) return;
  lastS[kind] = now;
  try {
    AC = AC || new (window.AudioContext || window.webkitAudioContext)();
    if (AC.state === 'suspended') AC.resume();
    const t = AC.currentTime, g = AC.createGain(); g.connect(AC.destination);
    const tone = (f, f2, d, v, type) => {
      const o = AC.createOscillator(); o.type = type || 'triangle';
      o.frequency.setValueAtTime(f, t); o.frequency.exponentialRampToValueAtTime(f2, t + d);
      g.gain.setValueAtTime(v, t); g.gain.exponentialRampToValueAtTime(.001, t + d);
      o.connect(g); o.start(t); o.stop(t + d);
    };
    const noise = (d, v, f) => {
      const b = AC.createBuffer(1, AC.sampleRate * d, AC.sampleRate), a = b.getChannelData(0);
      for (let i = 0; i < a.length; i++) a[i] = (Math.random() * 2 - 1) * (1 - i / a.length);
      const s = AC.createBufferSource(), q = AC.createBiquadFilter();
      q.type = 'bandpass'; q.frequency.value = f; q.Q.value = 2; s.buffer = b;
      g.gain.value = v; s.connect(q); q.connect(g); s.start(t);
    };
    if (kind === 'tap') tone(420, 300, .07, .08);
    else if (kind === 'sel') tone(520, 700, .08, .07);
    else if (kind === 'clash') noise(.12, .22, 1800 + Math.random() * 1600);
    else if (kind === 'bow') noise(.22, .16, 700);
    else if (kind === 'horn') tone(196, 247, .7, .12, 'sawtooth');
    else if (kind === 'ram') tone(90, 45, .25, .35, 'square');
  } catch (e) { /* Ton ist optional */ }
}

/* ---------- Karten ---------- */
let seed = 7;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
function mkMap(W, H, s) {
  seed = s;
  const m = { W, H, t: new Uint8Array(W * H) };
  m.at = (x, y) => x < 0 || y < 0 || x >= W || y >= H ? ROCK : m.t[y * W + x];
  m.set = (x, y, v) => { if (x >= 0 && y >= 0 && x < W && y < H) m.t[y * W + x] = v; };
  m.atP = (x, y) => m.at(Math.floor(x / T), Math.floor(y / T));
  m.blob = (v, cx, cy, rx, ry = rx) => {
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++)
      if (((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < .85 + rnd() * .3) m.set(x, y, v);
  };
  m.line = (v, pts, w) => {
    for (let i = 1; i < pts.length; i++) {
      const [ax, ay] = pts[i - 1], [bx, by] = pts[i], n = Math.ceil(Math.hypot(bx - ax, by - ay) * 2);
      for (let k = 0; k <= n; k++) {
        const x = ax + (bx - ax) * k / n, y = ay + (by - ay) * k / n;
        for (let yy = Math.floor(y - w); yy <= y + w; yy++) for (let xx = Math.floor(x - w); xx <= x + w; xx++)
          if (Math.hypot(xx - x, yy - y) <= w) m.set(xx, yy, v);
      }
    }
  };
  m.rect = (v, x, y, w, h) => { for (let j = y; j < y + h; j++) for (let i = x; i < x + w; i++) m.set(i, j, v); };
  return m;
}
function passT(t, light) { return !(t === WATER || t === ROCK || t === WALL || t === GATE || (t === WOOD && !light)); }

/* ---------- Missionen ---------- */
const MIS = [
  {
    id: 'furt', n: 'Furt an der Lippe', d: '11 v. Chr. Einstieg: Erobere beide Dörfer am Fluss.',
    goal: 'Nimm beide Dörfer ein',
    brief: 'Drusus rückt entlang der Lippe vor, doch germanische Krieger halten das Ostufer. Sichere zuerst das freie Dorf im Westen, hebe dort Truppen aus und überquere dann den Fluss an der Brücke oder an der Furt im Norden.',
    tips: ['Tippe auf eine deiner Truppen, um sie auszuwählen. „Alle“ wählt das ganze Heer.',
      'Tippe auf den Boden, um zu marschieren. Mit einem Finger verschiebst du die Karte, mit zweien zoomst du.',
      'Stell eine Truppe an das graue Dorf, um es einzunehmen. Tippe danach auf das Dorf, um Truppen auszuheben.',
      'Halte den Finger kurz auf der Karte und zieh dann, um mehrere Truppen mit einem Rahmen auszuwählen.',
      'Von Hügeln schießen Bogenschützen weiter. Angriffe in den Rücken richten mehr Schaden an.'],
    build() {
      const m = mkMap(46, 30, 11);
      m.line(ROAD, [[2, 22], [12, 19], [24, 20], [33, 17], [38, 11]], .8);
      m.line(ROAD, [[12, 19], [13, 10]], .7);
      m.blob(WOOD, 5, 6, 5, 4); m.blob(WOOD, 18, 27, 5, 2.4); m.blob(WOOD, 33, 26, 6, 3); m.blob(WOOD, 42, 3, 4, 3);
      m.blob(TALL, 18, 13, 3, 4); m.blob(TALL, 31, 8, 3, 3); m.blob(TALL, 40, 19, 4, 3);
      m.blob(HILL, 30, 13, 2.6, 2.2); m.blob(HILL, 9, 26, 3, 2);
      m.line(WATER, [[25, -1], [23, 6], [25, 13], [24, 20], [27, 31]], 1.5);
      m.rect(FORD, 21, 6, 6, 2); m.rect(FORD, 21, 19, 7, 3);
      m.villages = [{ x: 13, y: 9, pop: 70, o: -1 }, { x: 38, y: 9, pop: 60, o: 1 }];
      m.units = [[0, 'wache', 4, 21], [0, 'bogner', 3, 19], [0, 'speer', 5, 23],
        [1, 'speer', 30, 19, 'g'], [1, 'bogner', 30, 13, 'g'], [1, 'wache', 37, 11, 'g']];
      m.cam = [6, 20]; return m;
    },
    ai: { recruit: 45, max: 4 }, check: g => g.vil.every(v => v.o === 0) ? 1 : 0
  },
  {
    id: 'gras', n: 'Der Tross', d: '14 n. Chr. Hinterhalt: Fange den Nachschub der Germanen ab.',
    goal: 'Zerstöre den Tross, bevor zwei Wagen im Osten entkommen',
    brief: 'Germanicus will die Stämme vom Nachschub abschneiden. Drei Wagen rollen mit Eskorte über die Weststraße. Im hohen Gras und im Wald bleiben deine Truppen unsichtbar, bis der Feind ganz nah ist. „Lauern“ verhindert, dass sie zu früh angreifen. Reiter können sich im Gras nicht verstecken.',
    tips: ['Du hast rund 40 Sekunden, um deine Truppen zu verstecken.', 'Ein Angriff aus dem Versteck richtet anfangs doppelten Schaden an.'],
    build() {
      const m = mkMap(60, 28, 23);
      m.blob(TALL, 24, 9, 7, 3); m.blob(TALL, 33, 19, 8, 3); m.blob(TALL, 46, 10, 6, 3);
      m.blob(WOOD, 12, 21, 6, 4); m.blob(WOOD, 38, 5, 5, 3); m.blob(WOOD, 52, 21, 5, 4); m.blob(WOOD, 14, 5, 5, 3);
      m.blob(HILL, 29, 24, 3, 2); m.blob(HILL, 44, 18, 2.6, 2); m.blob(ROCK, 20, 24, 2, 1.6); m.blob(ROCK, 30, 3, 2.4, 1.5);
      m.line(ROAD, [[-1, 13], [14, 13], [24, 14], [36, 13], [48, 15], [61, 14]], 1.1);
      m.villages = [];
      m.units = [[0, 'wache', 32, 22], [0, 'speer', 35, 22], [0, 'bogner', 31, 24], [0, 'bogner', 35, 25], [0, 'reiter', 39, 23], [0, 'kund', 28, 21]];
      const c = [['speer', 5], ['wagen', 3.5], ['wache', 1.5], ['wagen', 0], ['bogner', -1.5], ['wagen', -3]];
      for (const [u, x] of c) m.units.push([1, u, Math.max(.6, x + 5), 13, 'c']);
      m.way = [[14, 13], [24, 14], [36, 13], [48, 15], [59, 14]]; m.wait = 40;
      m.cam = [33, 19]; return m;
    },
    check: g => {
      if (g.escaped >= 2) return -1;
      return g.sq.some(s => s.u === 'wagen') ? 0 : 1;
    }
  },
  {
    id: 'pali', n: 'Sturm auf Mattium', d: '15 n. Chr. Belagerung: Brich das Tor und nimm die Halle.',
    goal: 'Erobere die Halle hinter der Palisade',
    brief: 'Mattium, der Hauptort der Chatten, liegt hinter einer Palisade. Nur Legionäre können einen Rammbock bauen und das Tor aufbrechen. Bogenschützen hinter der Palisade werden sie beschießen: Die Testudo fängt Pfeile ab.',
    tips: ['Wähle Legionäre und tippe auf „Ramme bauen“. Danach tippst du auf das Tor.', 'Aus dem nördlichen Dorf bekommen die Chatten Nachschub. Nimm es ihnen ab.'],
    build() {
      const m = mkMap(52, 34, 31);
      m.line(ROAD, [[3, 27], [14, 24], [26, 20], [36, 18], [44, 18]], .9);
      m.line(ROAD, [[26, 20], [25, 7]], .7);
      m.blob(WOOD, 6, 6, 6, 5); m.blob(WOOD, 32, 30, 6, 3); m.blob(WOOD, 34, 4, 4, 3);
      m.blob(TALL, 19, 15, 4, 3); m.blob(TALL, 24, 26, 4, 2.6); m.blob(HILL, 30, 13, 2.6, 2.4); m.blob(HILL, 12, 17, 2.6, 2);
      m.blob(ROCK, 16, 31, 3, 2);
      m.rect(GRASS, 38, 10, 14, 17);
      m.rect(WALL, 37, 9, 15, 1); m.rect(WALL, 37, 27, 15, 1); m.rect(WALL, 37, 9, 1, 19);
      m.rect(ROAD, 38, 17, 8, 2); m.rect(GATE, 37, 17, 1, 2);
      m.villages = [{ x: 9, y: 24, pop: 80, o: 0 }, { x: 25, y: 6, pop: 70, o: 1 }, { x: 46, y: 17, pop: 60, o: 1, hall: 1 }];
      m.gate = { x: 37.5 * T, y: 18 * T, hp: 700, max: 700, tiles: [[37, 17], [37, 18]] };
      m.units = [[0, 'wache', 7, 27], [0, 'wache', 10, 27], [0, 'bogner', 6, 29], [0, 'reiter', 12, 29], [0, 'speer', 13, 27],
        [1, 'bogner', 39, 15, 'g'], [1, 'bogner', 39, 20, 'g'], [1, 'wache', 43, 18, 'g'], [1, 'speer', 45, 20, 'g'],
        [1, 'speer', 25, 9, 'g'], [1, 'bogner', 27, 7, 'g']];
      m.cam = [10, 25]; return m;
    },
    ai: { recruit: 38, max: 9, attack: 3, from: 100 }, check: g => g.vil[2].o === 0 ? 1 : 0
  },
  {
    id: 'frei', n: 'Freies Gefecht', d: 'Fünf Dörfer, zwei Heere. Wähle die Stärke des Gegners.',
    goal: 'Erobere alle Dörfer oder vernichte das feindliche Heer', free: 1,
    brief: 'Beide Seiten beginnen mit einem Dorf und drei Truppen. Wer mehr Dörfer hält, kann schneller neue Truppen ausheben.',
    tips: ['Verletzte Truppen erholen sich neben einem eigenen Dorf.'],
    build() {
      const m = mkMap(56, 36, 47);
      const both = f => { f((x) => x, y => y); f(x => 55 - x, y => 35 - y); };
      m.line(ROAD, [[6, 28], [15, 20], [28, 18], [40, 15], [49, 7]], .8);
      m.line(ROAD, [[6, 28], [24, 30], [44, 27], [49, 7]], .7); m.line(ROAD, [[6, 28], [11, 8], [31, 5], [49, 7]], .7);
      both((X, Y) => {
        m.blob(WOOD, X(4), Y(16), 3, 5); m.blob(WOOD, X(20), Y(24), 4, 2.6); m.blob(TALL, X(16), Y(14), 4, 3);
        m.blob(HILL, X(23), Y(12), 2.8, 2.2); m.blob(ROCK, X(17), Y(33), 3, 1.6); m.blob(TALL, X(32), Y(32), 3, 2);
        m.blob(WATER, X(33), Y(24), 2.6, 1.8);
      });
      m.villages = [{ x: 6, y: 28, pop: 90, o: 0 }, { x: 49, y: 7, pop: 90, o: 1 }, { x: 27, y: 18, pop: 80, o: -1 }, { x: 11, y: 7, pop: 60, o: -1 }, { x: 44, y: 28, pop: 60, o: -1 }];
      m.units = [[0, 'wache', 9, 27], [0, 'bogner', 7, 31], [0, 'kund', 10, 30], [1, 'wache', 46, 8], [1, 'bogner', 48, 4], [1, 'kund', 45, 5]];
      m.cam = [9, 27]; return m;
    },
    check: g => (g.vil.every(v => v.o === 0) || !g.sq.some(s => s.o === 1) && !g.vil.some(v => v.o === 1)) ? 1 : 0
  }
];
const DIFF = [{ n: 'Leicht', recruit: 34, max: 5, attack: 3, from: 240 }, { n: 'Mittel', recruit: 20, max: 8, attack: 4, from: 150 }, { n: 'Schwer', recruit: 11, max: 10, attack: 4, from: 75 }];

/* ---------- Spielzustand ---------- */
let G = null, cam = { x: 0, y: 0, z: 1 }, uid = 1;
function newGame(mi, diff) {
  const M = MIS[mi], map = M.build();
  G = {
    mi, diff, M, map, sq: [], vil: [], shots: [], dead: [], fx: [], eyes: [], gate: map.gate || null, t: 0, over: 0, paused: false,
    sel: new Set(), multi: false, aim: null, recV: null, escaped: 0, ai: M.free ? DIFF[diff] : (M.ai || null), aiT: 2, recT: 12, visT: 0, uiT: 0, sepT: 0, tip: 0, tipT: 1, sim: false, lost: 0, slain: 0
  };
  for (const v of map.villages) {
    const p = { x: (v.x + .5) * T, y: (v.y + .5) * T, pop: v.pop, max: v.pop, o: v.o, prog: 0, by: -1, q: [], hall: v.hall, vis: true };
    for (let y = -1; y <= 1; y++) for (let x = -1; x <= 1; x++) if (!passT(map.at(v.x + x, v.y + y), 0)) map.set(v.x + x, v.y + y, GRASS);
    G.vil.push(p);
  }
  for (const [o, u, x, y, role] of map.units) {
    const s = addSquad(o, u, (x + .5) * T, (y + .5) * T); s.role = role || null;
    if (role === 'c') { s.way = map.way.map(p => ({ x: (p[0] + .5) * T, y: (p[1] + .5) * T })); s.wait = map.wait; s.face = 0; }
  }
  drawTerrain();
  G.fog = document.createElement('canvas'); G.fog.width = map.W; G.fog.height = map.H;
  G.fogA = new Float32Array(map.W * map.H).fill(1); G.fogT = new Float32Array(map.W * map.H).fill(1);
  vision();
  cam.z = clamp(Math.min(innerWidth, innerHeight) / 640, .62, 1.3); cam.x = map.cam[0] * T; cam.y = map.cam[1] * T;
  $('hud').hidden = false; $('rec').hidden = true; $('toast').hidden = true;
  $('goal').textContent = M.goal; cardKey = actKey = ''; layoutMini(); ui();
}
function addSquad(o, u, x, y) {
  const d = UT[u];
  const s = { id: uid++, o, u, d, x, y, hx: x, hy: y, hp: d.men * d.hp, men: d.men, face: o ? Math.PI : 0, path: null, order: 'idle', tgt: null, near: null, cd: 0, volley: Math.random() * 2, cT: 0, flee: 0, hid: true, amb: 0, hold: false, wall: false, igel: false, ram: 0, charge: 0, seen: [false, false], arrowT: 0, wig: Math.random() * 9, sol: [], moving: false, melee: false };
  for (let i = 0; i < d.men; i++) { const p = slot(s, i); s.sol.push({ x: p.x, y: p.y, r: Math.random() * 9, f: o ? -1 : 1, mv: 0 }); }
  G.sq.push(s); return s;
}
function slot(s, i) {
  const n = s.men, c = Math.min(s.wall ? 6 : s.d.cols, n), sp = s.d.cav ? 21 : s.wall ? 9 : 12, rows = Math.ceil(n / c), r = Math.floor(i / c);
  const inRow = r === rows - 1 ? n - r * c : c;
  let a = -(r - (rows - 1) / 2) * sp * 1.15, b = (i % c - (inRow - 1) / 2) * sp;
  if (s.igel) { const k = i / n * TAU, R = i % 2 ? 26 : 15; a = Math.cos(k) * R; b = Math.sin(k) * R; }
  const cs = Math.cos(s.face), sn = Math.sin(s.face);
  return { x: s.x + a * cs - b * sn, y: s.y + (a * sn + b * cs) * .85 };
}

/* ---------- Wegfindung ---------- */
function findPath(sx, sy, tx, ty, light) {
  const m = G.map, W = m.W, H = m.H, N = W * H;
  const a = clamp(Math.floor(sx / T), 0, W - 1) + clamp(Math.floor(sy / T), 0, H - 1) * W;
  const gx = clamp(Math.floor(tx / T), 0, W - 1), gy = clamp(Math.floor(ty / T), 0, H - 1), goal = gx + gy * W;
  if (clearLine(sx, sy, tx, ty, light)) return [{ x: tx, y: ty }];
  const g = new Float32Array(N).fill(1e9), from = new Int32Array(N).fill(-1), done = new Uint8Array(N), heap = [];
  const h = i => { const dx = Math.abs(i % W - gx), dy = Math.abs((i / W | 0) - gy); return Math.max(dx, dy) + .414 * Math.min(dx, dy); };
  const push = (i, f) => { let k = heap.length; heap.push([f, i]); while (k) { const p = (k - 1) >> 1; if (heap[p][0] <= heap[k][0]) break; [heap[p], heap[k]] = [heap[k], heap[p]]; k = p; } };
  const pop = () => { const r = heap[0], l = heap.pop(); if (heap.length) { heap[0] = l; let k = 0; for (;;) { let c = 2 * k + 1; if (c >= heap.length) break; if (c + 1 < heap.length && heap[c + 1][0] < heap[c][0]) c++; if (heap[k][0] <= heap[c][0]) break; [heap[k], heap[c]] = [heap[c], heap[k]]; k = c; } } return r[1]; };
  g[a] = 0; push(a, h(a)); let best = a, bh = h(a);
  while (heap.length) {
    const i = pop(); if (done[i]) continue; done[i] = 1;
    if (h(i) < bh) { bh = h(i); best = i; }
    if (i === goal) break;
    const x = i % W, y = i / W | 0;
    for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) {
      if (!dx && !dy) continue;
      const t = m.at(x + dx, y + dy);
      if (!passT(t, light)) continue;
      if (dx && dy && (!passT(m.at(x + dx, y), light) || !passT(m.at(x, y + dy), light))) continue;
      const j = i + dx + dy * W, c = g[i] + (dx && dy ? 1.414 : 1) / spdT(t);
      if (c < g[j]) { g[j] = c; from[j] = i; push(j, c + h(j)); }
    }
  }
  const p = []; for (let i = best; i !== -1 && i !== a; i = from[i]) p.push({ x: (i % W + .5) * T, y: ((i / W | 0) + .5) * T });
  p.reverse();
  if (best === goal && p.length) p[p.length - 1] = { x: tx, y: ty };
  const out = []; let cx = sx, cy = sy;
  for (let i = 0; i < p.length;) {
    let k = i; while (k + 1 < p.length && k - i < 14 && clearLine(cx, cy, p[k + 1].x, p[k + 1].y, light)) k++;
    out.push(p[k]); cx = p[k].x; cy = p[k].y; i = k + 1;
  }
  return out;
}
function spdT(t) { return t === WOOD ? .7 : t === FORD ? .65 : t === TALL ? .85 : t === HILL ? .85 : t === ROAD ? 1.15 : 1; }
function clearLine(ax, ay, bx, by, light) {
  const d = Math.hypot(bx - ax, by - ay), n = Math.ceil(d / 10), nx = d ? -(by - ay) / d * 11 : 0, ny = d ? (bx - ax) / d * 11 : 0;
  for (let i = 0; i <= n; i++) {
    const x = ax + (bx - ax) * i / n, y = ay + (by - ay) * i / n;
    if (!passT(G.map.atP(x, y), light)) return false;
    if (i > 1 && (!passT(G.map.atP(x + nx, y + ny), light) || !passT(G.map.atP(x - nx, y - ny), light))) return false;
  }
  return true;
}

/* ---------- Befehle ---------- */
function goTo(s, x, y, order = 'move') {
  s.path = findPath(s.x, s.y, x, y, s.d.light); s.order = order;
  if (order === 'move') { s.tgt = null; const e = s.path[s.path.length - 1] || s; s.hx = e.x; s.hy = e.y; if (s.melee || s.cT > 0) s.flee = 4; s.igel = false; }
  if (!s.path.length) s.path = null;
}
function groupMove(list, x, y) {
  if (!list.length) return;
  const rank = { wache: 0, speer: 1, reiter: 2, bogner: 3, kund: 4, wagen: 5 };
  list = [...list].sort((a, b) => rank[a.u] - rank[b.u]);
  let cx = 0, cy = 0; for (const s of list) { cx += s.x / list.length; cy += s.y / list.length; }
  const f = Math.atan2(y - cy, x - cx), cols = Math.min(list.length, list.length > 6 ? 4 : 3);
  list.forEach((s, i) => {
    const r = Math.floor(i / cols), inRow = Math.min(cols, list.length - r * cols);
    const b = (i % cols - (inRow - 1) / 2) * 96, a = -r * 62;
    let px = x + Math.cos(f) * a - Math.sin(f) * b, py = y + Math.sin(f) * a + Math.cos(f) * b;
    if (!passT(G.map.atP(px, py), s.d.light)) { px = x + (px - x) * .3; py = y + (py - y) * .3; }
    goTo(s, px, py);
  });
}
function attack(s, t) { s.tgt = t; s.order = 'attack'; s.path = null; s.flee = 0; s.repath = 0; s.igel = false; }

/* ---------- Sicht ---------- */
function concealed(s) {
  const t = G.map.atP(s.x, s.y);
  return s.cT <= 0 && ((t === TALL && !s.d.cav) || (t === WOOD));
}
function vision() {
  for (const s of G.sq) { s.hid = concealed(s); s.seen[s.o] = true; s.seen[1 - s.o] = false; }
  for (const a of G.sq) {
    const hill = G.map.atP(a.x, a.y) === HILL ? 1.25 : 1;
    for (const b of G.sq) {
      if (a.o === b.o || b.seen[a.o]) continue;
      if (dist(a, b) < (b.hid ? (a.d.scout ? 230 : 85) : a.d.vis * hill)) b.seen[a.o] = true;
    }
  }
  for (const e of G.eyes) for (const b of G.sq) if (b.o !== e.o && dist(e, b) < e.r) b.seen[e.o] = true;
  const eyes = [];
  for (const s of G.sq) if (s.o === 0) eyes.push([s.x, s.y, s.d.vis * (G.map.atP(s.x, s.y) === HILL ? 1.25 : 1)]);
  for (const v of G.vil) if (v.o === 0) eyes.push([v.x, v.y, 220]);
  for (const e of G.eyes) if (e.o === 0) eyes.push([e.x, e.y, e.r]);
  const { W, H } = G.map; let i = 0;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++, i++) {
    let v = 1; const px = (x + .5) * T, py = (y + .5) * T;
    for (const e of eyes) { const d = Math.hypot(px - e[0], py - e[1]) / e[2]; if (d < 1.05) { v = Math.min(v, clamp((d - .85) * 5, 0, 1)); if (!v) break; } }
    G.fogT[i] = v;
  }
}

/* ---------- Simulation ---------- */
function hurt(t, dmg, src) {
  t.hp -= dmg; t.cT = 3; if (src) { src.cT = 3; t.hitBy = src; }
  t.hitT = .6;
}
function meleeMult(a, b) {
  let k = 1;
  if (a.u === 'speer' && b.d.cav) k *= a.igel ? 3.2 : 2.2;
  if (a.u === 'reiter' && b.u === 'bogner') k *= 1.7;
  if (a.u === 'reiter' && b.igel) k *= .35;
  if (a.wall) k *= .7;
  if (b.wall) k *= .8;
  if (a.ram >= 1) k *= .4;
  if (a.amb > 0) k *= 2;
  if (G.map.atP(a.x, a.y) === HILL && G.map.atP(b.x, b.y) !== HILL) k *= 1.2;
  if (!b.igel && b.near !== a) { let d = Math.abs(Math.atan2(a.y - b.y, a.x - b.x) - b.face) % TAU; if (d > Math.PI) d = TAU - d; if (d > 1.9) k *= 1.5; }
  return k;
}
function rangeOf(s) { return s.d.rng ? s.d.rng * (G.map.atP(s.x, s.y) === HILL ? 1.25 : 1) : 0; }
const CONTACT = 46, PACE = .7; // PACE: Tempo der Kaempfe
function turn(s, a, dt) { let d = (a - s.face) % TAU; if (d > Math.PI) d -= TAU; if (d < -Math.PI) d += TAU; s.face += clamp(d, -5 * dt, 5 * dt); }

function step(dt) {
  const g = G; g.t += dt;
  g.visT -= dt; if (g.visT <= 0) { g.visT = .25; vision(); }
  g.eyes = g.eyes.filter(e => (e.t -= dt) > 0);
  for (const s of g.sq) stepSquad(s, dt);
  separate(dt);
  for (const p of g.shots) {
    p.t += dt;
    if (p.t >= p.d && !p.hit) {
      p.hit = true;
      if (p.area) { for (const s of g.sq) if (s.o !== p.o && dist(s, p) < 85) { hurt(s, 75 * (s.wall ? .25 : 1), p.src); s.arrowT = 4; } }
      else if (p.tgt && p.tgt.hp > 0) { const b = p.tgt; hurt(b, p.dmg * (b.wall ? .25 : b.u === 'wache' ? .65 : 1) * (G.map.atP(b.x, b.y) === WOOD ? .6 : 1), p.src); b.arrowT = 4; }
    }
  }
  g.shots = g.shots.filter(p => p.t < p.d + .05);
  for (const d of g.dead) d.t -= dt;
  if (g.dead.length > 260) g.dead.splice(0, g.dead.length - 260);
  g.dead = g.dead.filter(d => d.t > 0);
  g.fx = g.fx.filter(f => (f.t -= dt) > 0);
  // Verluste
  for (const s of g.sq) {
    const n = Math.max(0, Math.ceil(s.hp / s.d.hp - 1e-6));
    while (s.men > n) {
      s.men--; if (s.o) g.slain++; else g.lost++;
      const q = s.sol.splice(Math.floor(Math.random() * s.sol.length), 1)[0];
      if (q) g.dead.push({ x: q.x, y: q.y, o: s.o, t: 25, a: Math.random() * TAU, big: s.d.cav });
    }
    if (s.men <= 0) { s.gone = true; g.sel.delete(s); if (s.o === 0) toast('Truppe verloren: ' + s.d.n); }
  }
  g.sq = g.sq.filter(s => !s.gone);
  if (g.gate && g.gate.hp <= 0) {
    for (const [x, y] of g.gate.tiles) g.map.set(x, y, ROAD);
    g.gate = null; drawTerrain(); snd('horn'); toast('Das Tor ist gebrochen!');
    for (const s of g.sq) if (s.ram) { s.ram = 0; if (s.order === 'attack') { s.order = 'idle'; s.tgt = null; } }
  }
  villages(dt); if (g.ai) aiStep(dt); aiSkills();
  if (!g.over) {
    let r = g.M.check(g);
    if (!r && !g.sq.some(s => s.o === 0) && !g.vil.some(v => v.o === 0)) r = -1;
    if (r) { g.over = r; g.endT = 1.6; }
  }
}
function stepSquad(s, dt) {
  const d = s.d;
  s.cd = Math.max(0, s.cd - dt); s.cT -= dt; s.flee -= dt; s.amb -= dt; s.arrowT -= dt; s.hitT = (s.hitT || 0) - dt; s.charge = Math.max(0, s.charge - dt);
  s.moving = false; s.melee = false;
  if (s.ram > 0 && s.ram < 1) { s.ram = Math.min(1, s.ram + dt / 9); if (s.ram >= 1 && !s.o) toast('Die Ramme ist fertig. Tippe auf das Tor.'); s.path = null; s.order = 'idle'; }
  if (s.way) {
    if (s.wait > 0) { s.wait -= dt; return; }
    if (!s.path && s.order !== 'attack' && s.way.length) { const w = s.way[0]; if (dist(s, w) < 60) s.way.shift(); else { goTo(s, w.x, w.y); s.flee = 0; } }
    if (!s.way.length) { s.gone = true; if (s.u === 'wagen') { G.escaped++; toast('Ein Wagen ist entkommen!'); } return; }
  }
  // Ziel bestimmen
  if (s.tgt && s.tgt.men !== undefined && (s.tgt.hp <= 0 || s.tgt.gone || !s.tgt.seen[s.o])) { s.tgt = null; if (s.order === 'attack') { s.order = 'idle'; s.path = null; } }
  if (s.tgt && s.tgt === G.gate && s.ram < 1 && s.order === 'attack') { s.tgt = null; s.order = 'idle'; }
  const rng = rangeOf(s);
  let near = null, nd = 1e9;
  if (!d.passive) for (const b of G.sq) if (b.o !== s.o && b.hp > 0 && b.seen[s.o]) { const q = dist(s, b); if (q < nd) { nd = q; near = b; } }
  s.near = nd < CONTACT + 14 ? near : null;
  let t = s.order === 'attack' ? s.tgt : null;
  if (!t && near && s.flee <= 0 && !d.passive) {
    const acq = s.hold ? 95 : s.igel ? CONTACT + 8 : rng ? rng : d.scout ? CONTACT : 135;
    if (nd < acq && !(s.ram > 0 && nd > CONTACT + 20) && (rng || reach(s, near))) t = near;
  }
  // Nahkampf schlaegt Fernziel
  if (t && t.men !== undefined && near && nd < CONTACT + 6 && dist(s, t) > CONTACT + 6) t = near;
  if (t) {
    const isGate = t === G.gate, q = dist(s, t), a = Math.atan2(t.y - s.y, t.x - s.x);
    if (isGate) {
      if (q < 66) { s.path = null; turn(s, a, dt); t.hp -= 34 * dt * (s.men / d.men * .5 + .5); s.cT = 3; s.ramming = 1; if (!((G.t * 1.2 | 0) === s.rk)) { s.rk = G.t * 1.2 | 0; snd('ram'); } return; }
    } else if (q < CONTACT + 6) {
      turn(s, a, dt); s.melee = true;
      if (s.hid) s.amb = 3;
      let dmg = s.men * d.atk * meleeMult(s, t) * dt * PACE;
      if (s.charge > 0) { dmg += s.men * 6 * (t.igel ? .1 : t.u === 'speer' ? .5 : 1); s.charge = 0; if (t.igel) s.hp -= 50; G.fx.push({ k: 'boom', x: t.x, y: t.y, t: .4 }); }
      hurt(t, dmg, s); if (Math.random() < dt * 3 && t.seen[0]) snd('clash');
      if (s.order === 'move') return; // im Marsch gestellt: kaempfen, Weg behalten
      return;
    } else if (rng && q < rng) {
      s.path = s.order === 'attack' ? null : s.path; turn(s, a, dt);
      s.volley -= dt;
      if (s.volley <= 0) {
        s.volley = 2;
        const k = (s.hid ? 2 : 1) * (G.map.atP(s.x, s.y) === HILL ? 1.2 : 1);
        G.shots.push({ o: s.o, src: s, tgt: t, dmg: s.men * d.shot * 2 * k * PACE, x0: s.x, y0: s.y, x: t.x, y: t.y, t: 0, d: .35 + q / 520, n: Math.ceil(s.men / 2), s: Math.random() * 99 });
        s.cT = 1.5; if (s.seen[0]) snd('bow');
      }
      return;
    }
    // annaehern
    s.repath = (s.repath || 0) - dt;
    if (!s.igel && (!s.path || s.repath <= 0)) { s.path = findPath(s.x, s.y, t.x, t.y, d.light); s.repath = .5; s.chase = true; }
  } else if (s.chase) {
    s.chase = false; s.path = null;
    if (dist(s, { x: s.hx, y: s.hy }) > 30 && !s.way) goTo(s, s.hx, s.hy);
  }
  if (s.path && !s.igel) {
    const w = s.path[0], q = dist(s, w);
    if (q < 5) { s.path.shift(); if (!s.path.length) { s.path = null; if (s.order === 'move') s.order = 'idle'; } }
    else {
      let v = d.spd * .88 * spdT(G.map.atP(s.x, s.y)) * (s.wall ? .45 : 1) * (s.ram > 0 ? .6 : 1) * (s.charge > 0 ? 1.7 : 1);
      if (s.way && s.u !== 'wagen' && s.order !== 'attack' && !t) v = Math.min(v, 22);
      const a = Math.atan2(w.y - s.y, w.x - s.x); turn(s, a, dt);
      const m = Math.min(q, v * dt), nx = s.x + Math.cos(a) * m, ny = s.y + Math.sin(a) * m;
      if (passT(G.map.atP(nx, ny), d.light) || !passT(G.map.atP(s.x, s.y), d.light)) { s.x = nx; s.y = ny; } else { s.path.shift(); if (!s.path.length) s.path = null; }
      s.moving = true;
    }
  } else if (s.order === 'move' && !t) s.order = 'idle';
  // Heilen am eigenen Dorf
  if (s.cT <= 0 && !s.moving && s.hp < s.d.men * s.d.hp) for (const v of G.vil) if (v.o === s.o && dist(v, s) < 130) {
    s.hp = Math.min(s.d.men * s.d.hp, s.hp + 3.5 * dt);
    const n = Math.ceil(s.hp / s.d.hp); while (s.men < n) { s.men++; s.sol.push({ x: v.x, y: v.y, r: Math.random() * 9, f: 1, mv: 0 }); }
    break;
  }
}
function reach(s, t) { return dist(s, t) < CONTACT + 10 || clearLine(s.x, s.y, t.x, t.y, s.d.light) || findPath(s.x, s.y, t.x, t.y, s.d.light).length > 0 && !G.gate; }
function separate(dt) {
  const q = G.sq;
  for (let i = 0; i < q.length; i++) for (let j = i + 1; j < q.length; j++) {
    const a = q[i], b = q[j]; if (a.way && b.way && a.wait > 0) continue;
    const min = a.o === b.o ? (a.moving || b.moving ? 34 : 60) : 36, dx = b.x - a.x, dy = b.y - a.y, d = Math.hypot(dx, dy) || 1;
    if (d < min) {
      const k = Math.min((min - d) * 2.2 * dt, 2), ux = dx / d || Math.random() - .5, uy = dy / d || Math.random() - .5;
      const mv = (s, x, y) => { if (!s.igel && passT(G.map.atP(s.x + x * 8, s.y + y * 8), s.d.light)) { s.x += x * k; s.y += y * k; } };
      mv(a, -ux, -uy); mv(b, ux, uy);
    }
  }
}
function villages(dt) {
  for (const v of G.vil) {
    v.pop = Math.min(v.max, v.pop + .45 * dt);
    const c = [0, 0]; for (const s of G.sq) if (dist(s, v) < 100 && !s.d.passive) c[s.o]++;
    const by = c[0] && !c[1] ? 0 : c[1] && !c[0] ? 1 : -1;
    if (by >= 0 && by !== v.o) {
      if (v.by !== by) { v.by = by; v.prog = 0; }
      v.prog += dt / 6;
      if (v.prog >= 1) { if (v.o === 0 && G.recV === v) closeRec(); v.o = by; v.prog = 0; v.q = []; snd('horn'); toast(by === 0 ? 'Dorf eingenommen. Tippe darauf, um Truppen auszuheben.' : 'Die Germanen haben ein Dorf eingenommen!'); }
    } else if (!(c[0] && c[1])) v.prog = Math.max(0, v.prog - dt / 4);
    if (v.q.length && (v.q[0].t -= dt) <= 0) {
      const u = v.q.shift().u; let x = v.x, y = v.y + 62;
      for (let k = 0; k < 8; k++) { const a = Math.PI / 2 + k * .8, px = v.x + Math.cos(a) * 66, py = v.y + Math.sin(a) * 66; if (passT(G.map.atP(px, py), 0) && !G.sq.some(s => Math.hypot(s.x - px, s.y - py) < 42)) { x = px; y = py; break; } }
      addSquad(v.o, u, x, y); if (v.o === 0) snd('horn');
    }
  }
}
function count(o) { return G.sq.filter(s => s.o === o).length + G.vil.reduce((n, v) => n + (v.o === o ? v.q.length : 0), 0); }
function recruit(v, u) {
  if (v.pop < UT[u].men || count(v.o) >= MAX_SQ || v.q.length >= 3) return false;
  v.pop -= UT[u].men; v.q.push({ u, t: 9 }); return true;
}

/* ---------- Gegner ---------- */
function aiStep(dt) {
  const g = G, A = g.ai; g.recT -= dt; g.aiT -= dt;
  if (g.recT <= 0) {
    g.recT = A.recruit;
    const v = g.vil.filter(v => v.o === 1 && !v.hall);
    if (v.length && count(1) < A.max) {
      const cav = g.sq.filter(s => s.o === 0 && s.d.cav).length, bow = g.sq.filter(s => s.o === 0 && s.d.rng).length;
      const pool = ['wache', 'wache', 'speer', 'bogner', 'bogner', 'reiter']; if (cav) pool.push('speer', 'speer'); if (bow > 1) pool.push('reiter', 'reiter');
      recruit(v[Math.random() * v.length | 0], pool[Math.random() * pool.length | 0]);
    }
  }
  if (g.aiT > 0) return; g.aiT = 2.5;
  const mine = g.sq.filter(s => s.o === 1), free = mine.filter(s => !s.role && s.order === 'idle' && s.cT <= 0);
  for (const s of mine) if (s.role === 'g' && !s.post) s.post = { x: s.x, y: s.y };
  if (!A.attack) return;
  // Dorf verteidigen
  for (const v of g.vil) if (v.o === 1 && !v.hall) {
    const e = g.sq.find(s => s.o === 0 && s.seen[1] && dist(s, v) < 260);
    if (e) for (const s of free) if (dist(s, v) < 700 && !s.busy) attack(s, e);
  }
  const idle = free.filter(s => s.order === 'idle');
  const neutral = g.vil.filter(v => v.o === -1);
  for (const v of neutral) {
    if (mine.some(s => s.goV === v && s.order === 'move')) continue;
    const s = idle.filter(s => s.order === 'idle').sort((a, b) => dist(a, v) - dist(b, v))[0];
    if (s) { s.goV = v; goTo(s, v.x, v.y + 50); }
  }
  const pack = idle.filter(s => s.order === 'idle' && !s.d.scout);
  if (pack.length >= A.attack && g.t > A.from) {
    const goals = g.vil.filter(v => v.o === 0).concat(g.sq.filter(s => s.o === 0 && s.seen[1]));
    if (goals.length) { const p = pack[0]; goals.sort((a, b) => dist(a, p) - dist(b, p)); groupMove(pack, goals[0].x, goals[0].y + 40); }
  }
}
function aiSkills() {
  for (const s of G.sq) if (s.o === 1) {
    if (s.u === 'wache') s.wall = s.arrowT > 0 && !s.near;
    if (s.u === 'speer') { const c = s.near && s.near.d.cav; if (c && !s.way) s.igel = true; else if (s.igel && s.cT <= 0) s.igel = false; }
    if (s.cd <= 0 && G.diff !== 0) {
      const e = s.tgt || G.sq.find(b => b.o === 0 && b.seen[1] && dist(s, b) < 190);
      if (e && e.men !== undefined) {
        if (s.u === 'reiter' && dist(s, e) < 170 && !e.igel && s.path) { s.charge = 4; s.cd = 24; }
        if (s.u === 'bogner' && !e.moving && dist(s, e) < 240 && G.t > 60) { rain(s, e.x, e.y); s.cd = 38; }
      }
    }
  }
}
function rain(s, x, y) {
  s.cT = 2; s.cd = 28;
  G.shots.push({ area: 1, o: s.o, src: s, x0: s.x, y0: s.y, x, y, t: 0, d: 1.3, n: 26, s: Math.random() * 99 });
  G.fx.push({ k: 'zone', x, y, t: 1.3, o: s.o }); snd('bow');
}

/* ---------- Grafik: Gelaende ---------- */
let ground, over; const RS = 1.5;
function drawTerrain() {
  const m = G.map, W = m.W, H = m.H; seed = 99;
  const mk = () => { const c = document.createElement('canvas'); c.width = W * T * RS; c.height = H * T * RS; const x = c.getContext('2d'); x.scale(RS, RS); return [c, x]; };
  const [gc, g] = mk(), [oc, o] = mk(); ground = gc; over = oc;
  g.fillStyle = '#8d9a55'; g.fillRect(0, 0, W * T, H * T);
  for (let i = 0; i < W * H * 1.2; i++) { g.fillStyle = ['#97a55c33', '#7f8e4c33', '#a8a96433'][rnd() * 3 | 0]; g.beginPath(); g.ellipse(rnd() * W * T, rnd() * H * T, 20 + rnd() * 60, 12 + rnd() * 30, rnd() * 3, 0, TAU); g.fill(); }
  for (let i = 0; i < W * H * 5; i++) { g.fillStyle = rnd() < .5 ? '#6f7f4055' : '#b5b87055'; g.fillRect(rnd() * W * T, rnd() * H * T, 1.5, 3 + rnd() * 3); }
  const each = (tt, f) => { for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) if (tt.includes(m.at(x, y))) f((x + .5) * T, (y + .5) * T, x, y); };
  // Kacheln einer Art zu weichen Flaechen verbinden: dicke Linien zu den Nachbarn
  const blobs = (tt, col, r, dx = 0, dy = 0) => {
    g.fillStyle = g.strokeStyle = col; g.lineCap = g.lineJoin = 'round'; g.lineWidth = r * 2;
    each(tt, (x, y, tx, ty) => {
      const is = (a, b) => tt.includes(m.at(tx + a, ty + b));
      g.beginPath(); g.arc(x + dx, y + dy, r, 0, TAU); g.fill();
      for (const [a, b] of [[1, 0], [0, 1], [1, 1], [-1, 1]]) if (is(a, b)) { g.beginPath(); g.moveTo(x + dx, y + dy); g.lineTo(x + dx + a * T, y + dy + b * T); g.stroke(); }
    });
  };
  blobs([ROAD, GATE], '#a5986a', 25); blobs([ROAD, GATE], '#b9aa79', 19);
  blobs([HILL], '#5f6c3a', 30, 5, 9); blobs([HILL], '#a3a863', 28); blobs([HILL], '#b7b873', 19, -3, -5);
  blobs([TALL], '#808a3e', 27); blobs([WOOD], '#5c6b3b', 29);
  blobs([WATER, FORD], '#6f6a45', 31); blobs([WATER, FORD], '#4c8791', 25); blobs([WATER], '#3b7280', 17);
  g.strokeStyle = '#9cc7c455'; g.lineWidth = 1.5; each([WATER], (x, y) => { if (rnd() < .5) { g.beginPath(); g.moveTo(x - 9, y + rnd() * 10); g.quadraticCurveTo(x, y - 4, x + 9, y + rnd() * 6); g.stroke(); } });
  each([FORD], (x, y) => { g.fillStyle = '#b3a57bcc'; g.fillRect(x - 21, y - 18, 42, 36); g.strokeStyle = '#7e724f88'; for (let k = -16; k < 20; k += 9) { g.beginPath(); g.moveTo(x + k, y - 18); g.lineTo(x + k, y + 18); g.stroke(); } });
  each([ROCK], (x, y) => { for (let k = 0; k < 3; k++) { const a = x + (rnd() - .5) * 22, b = y + (rnd() - .5) * 20, r = 12 + rnd() * 9; g.fillStyle = '#5b5c52'; g.beginPath(); g.moveTo(a - r, b + r * .6); g.lineTo(a - r * .6, b - r * .6); g.lineTo(a + r * .3, b - r); g.lineTo(a + r, b); g.lineTo(a + r * .7, b + r * .7); g.fill(); g.fillStyle = '#8b8b7c'; g.beginPath(); g.moveTo(a - r * .6, b - r * .6); g.lineTo(a + r * .3, b - r); g.lineTo(a + r * .2, b); g.lineTo(a - r * .5, b + r * .1); g.fill(); } });
  // Palisade und Tor
  const stake = (x, y, h, c) => { g.fillStyle = '#0003'; g.fillRect(x - 2, y, 9, 5); g.fillStyle = c; g.beginPath(); g.moveTo(x - 4, y + 3); g.lineTo(x - 4, y - h); g.lineTo(x, y - h - 6); g.lineTo(x + 4, y - h); g.lineTo(x + 4, y + 3); g.fill(); g.fillStyle = '#0003'; g.fillRect(x + 1.5, y - h, 2.5, h + 3); };
  each([WALL], (x, y, tx, ty) => { const v = m.at(tx, ty - 1) === WALL || m.at(tx, ty + 1) === WALL, h = m.at(tx - 1, ty) === WALL || m.at(tx + 1, ty) === WALL; if (h) for (let k = -16; k <= 20; k += 8) stake(x + k, y + 6, 26, k % 16 ? '#7c5c38' : '#6d4f30'); else if (v) for (let k = -16; k <= 20; k += 8) stake(x, y + k + 4, 22, k % 16 ? '#7c5c38' : '#6d4f30'); });
  each([GATE], (x, y) => { for (let k = -16; k <= 20; k += 7) stake(x, y + k + 2, 30, '#a07a48'); g.fillStyle = '#3a2c1e'; g.fillRect(x - 6, y - 18, 12, 4); });
  // Ueberlagerung: hohes Gras und Baumkronen
  each([TALL], (x, y) => { for (let k = 0; k < 13; k++) { const a = x + (rnd() - .5) * 48, b = y + (rnd() - .5) * 48 + 8; o.strokeStyle = ['#c4bb62', '#9aa04a', '#d6cb7a', '#7d873c'][rnd() * 4 | 0]; o.lineWidth = 1.6; for (let j = -1; j < 2; j++) { o.beginPath(); o.moveTo(a, b); o.quadraticCurveTo(a + j * 2, b - 9, a + j * 5 + 2, b - 14 - rnd() * 5); o.stroke(); } } });
  each([WOOD], (x, y) => { for (let k = 0; k < 2; k++) { const a = x + (rnd() - .5) * 26, b = y + (rnd() - .5) * 26, r = 14 + rnd() * 8; g.fillStyle = '#0003'; g.beginPath(); g.ellipse(a + 6, b + 12, r, r * .6, 0, 0, TAU); g.fill(); o.fillStyle = '#5d4630'; o.fillRect(a - 2, b, 4, 12); o.fillStyle = '#31502f'; o.beginPath(); o.arc(a, b - 4, r, 0, TAU); o.fill(); o.fillStyle = ['#47703d', '#557a3c', '#3f6b45'][rnd() * 3 | 0]; o.beginPath(); o.arc(a - 2, b - 7, r * .78, 0, TAU); o.fill(); o.fillStyle = '#8aa65366'; o.beginPath(); o.arc(a - 5, b - 11, r * .4, 0, TAU); o.fill(); } });
}

/* ---------- Grafik: Figuren ---------- */
const SPR = {};
function sprite(u, o, fr) {
  const k = u + o + fr; if (SPR[k]) return SPR[k];
  const c = document.createElement('canvas'); c.width = c.height = 132; const x = c.getContext('2d'); x.scale(3, 3); x.translate(22, 32);
  const C = COL[o], cav = u === 'reiter';
  const R = (col, a, b, w, h) => { x.fillStyle = col; x.fillRect(a, b, w, h); }, E = (col, a, b, r, r2 = r) => { x.fillStyle = col; x.beginPath(); x.ellipse(a, b, r, r2, 0, 0, TAU); x.fill(); };
  const L = (col, w, ...p) => { x.strokeStyle = col; x.lineWidth = w; x.lineCap = 'round'; x.beginPath(); x.moveTo(p[0], p[1]); for (let i = 2; i < p.length; i += 2) x.lineTo(p[i], p[i + 1]); x.stroke(); };
  E('#0003', 1, 1, cav || u === 'wagen' ? 12 : 6, cav || u === 'wagen' ? 4 : 2.6);
  if (u === 'wagen') {
    R('#6b4c2d', -14, -10, 24, 8); E(C.light, -2, -13, 12, 7); E(C.main, -2, -11, 12, 5); E('#3a2a1a', -9, -1, 4.5); E('#3a2a1a', 6, -1, 4.5); E('#a98a5a', -9, -1, 2); E('#a98a5a', 6, -1, 2); E('#8a6a48', 16, -6, 5, 4);
  } else {
    let by = 0;
    const l = fr === 1 ? 2 : fr === 2 ? -2 : 0, hit = fr === 3;
    if (cav) {
      by = -8; const h = o ? '#5a4030' : '#c9b79a', hd = o ? '#3d2a20' : '#9d8a6c';
      L(hd, 2, -5, -5, -6 - l, 1); L(hd, 2, 5, -5, 6 + l, 1); L(h, 2, -3, -5, -3 + l, 1); L(h, 2, 7, -5, 8 - l, 1);
      E(h, 1, -7, 8, 4); L(h, 4, 7, -9, 11, -15); E(h, 13, -16, 3.4, 2.2); L(hd, 2, 6, -11, 9, -17); L(hd, 2, -7, -8, -10, -2); R(C.main, -3, -10, 6, 5);
    } else { L('#4b3b2c', 2.2, -1.5, -4, -1.5 - l, 0); L('#4b3b2c', 2.2, 1.5, -4, 1.5 + l, 0); }
    x.translate(0, by);
    if (u === 'kund') { x.fillStyle = C.dark; x.beginPath(); x.moveTo(-5, -3); x.lineTo(0, -13); x.lineTo(5, -3); x.fill(); } else if (o) { R(u === 'wache' ? '#d9aa80' : '#8a6d4a', -3, -11, 6, 5); R(C.main, -3, -6, 6, 3.4); L('#6b5136', 1.4, -3, -11, 3, -6); } else { R(C.main, -3.2, -11, 6.4, 8.6); if (u !== 'bogner') { R('#aab0ae', -3.2, -11, 6.4, 5); R('#7f8785', -3.2, -8.8, 6.4, .8); } }
    R('#3a2c20', -3, -5.4, 6, 1.4);
    E('#d9aa80', 0, -13.4, 2.8);
    if (o) { const hair = u === 'reiter' ? '#a8643a' : u === 'bogner' ? '#6e4a2c' : '#c99a4e'; E(hair, -.8, -15, 3.1, 2.2); L(hair, 2.2, -2.4, -14.5, -3, -10.5); E(hair, 1, -11.4, 1.9, 1.5); if (u === 'wache') E(hair, -3, -16.4, 1.5); }
    else if (u === 'bogner' || u === 'kund') { x.fillStyle = C.dark; x.beginPath(); x.arc(0, -13.8, 3.2, Math.PI * .8, TAU); x.fill(); }
    else { E('#c9a34c', 0, -15, 3.2, 2.5); R('#c9a34c', -3.4, -15, 1.6, 3.4); if (u === 'reiter') L('#a93228', 2, -3, -17.5, 1.5, -18.5); }
    if (u === 'wache') { hit ? L('#e6e6dc', 1.6, 3, -8, 11, -10) : L('#e6e6dc', 1.6, 3, -8, 6, -15); if (o) { E('#7c5a34', 3, -7, 4.8); E(C.main, 3, -7, 3.6); } else { R('#d9b45a', -1.4, -13, 8.6, 12); R('#b5372c', -.7, -12.3, 7.2, 10.6); L('#d9b45a', .8, 1, -10.5, 5, -3.5); L('#d9b45a', .8, 5, -10.5, 1, -3.5); } E(o ? '#b9b3a2' : '#e9d08a', 3, -7, 1.6); }
    if (u === 'speer') { hit ? L('#7a5b38', 1.3, -5, -8, 16, -9) : L('#7a5b38', 1.3, 4, 0, 5, -23); hit ? L('#e6e6dc', 2, 14, -9, 17, -9) : L('#e6e6dc', 2, 5, -21, 5, -24); E(o ? '#7c5a34' : '#d9b45a', 1, -7, 3.4, 4.8); E(C.main, 1, -7, 2.6, 4); }
    if (u === 'reiter') { hit ? L('#7a5b38', 1.3, -3, -8, 17, -4) : L('#7a5b38', 1.3, 2, -4, 8, -20); E(C.dark, -1, -7, 3); }
    if (u === 'bogner') { x.strokeStyle = '#6a4726'; x.lineWidth = 1.4; x.beginPath(); x.arc(2, -8, 6, -1.2, 1.2); x.stroke(); L('#eee8', .6, 4.2, -13.6, hit ? 0 : 4.2, -8, 4.2, -2.4); }
    if (u === 'kund') L('#7a5b38', 1.4, 5, 0, 5, -17);
  }
  return SPR[k] = c;
}
function icon(cv, u) { cv.width = cv.height = 100; const x = cv.getContext('2d'), z = u === 'reiter' ? 100 : 128; x.drawImage(sprite(u, 0, 0), 66 - z / 2, 60 - z / 2 - (u === 'reiter' ? 0 : 2), z, z, 0, 0, 100, 100); }

/* ---------- Zeichnen ---------- */
const cv = $('c'), ctx = cv.getContext('2d'); let DPR = 1;
function resize() { DPR = Math.min(devicePixelRatio || 1, 2); cv.width = innerWidth * DPR; cv.height = innerHeight * DPR; layoutMini(); }
function s2w(x, y) { return { x: cam.x + (x - innerWidth / 2) / cam.z, y: cam.y + (y - innerHeight / 2) / cam.z }; }
function clampCam() {
  const W = G.map.W * T, H = G.map.H * T, hw = innerWidth / 2 / cam.z, hh = innerHeight / 2 / cam.z, p = 70 / cam.z;
  cam.x = W < 2 * hw ? W / 2 : clamp(cam.x, hw - p, W - hw + p); cam.y = H < 2 * hh ? H / 2 : clamp(cam.y, hh - p, H - hh + p);
}
function hut(x, y, o, hall) {
  const C = o < 0 ? { main: '#8c8776', dark: '#5f5b4e' } : COL[o], w = hall ? 24 : 15;
  ctx.fillStyle = '#0003'; ctx.beginPath(); ctx.ellipse(x + 4, y + 5, w * 1.2, w * .45, 0, 0, TAU); ctx.fill();
  ctx.fillStyle = '#c8b48a'; ctx.fillRect(x - w * .8, y - w * .6, w * 1.6, w * .95); ctx.fillStyle = '#4a3a28'; ctx.fillRect(x - 3, y - 5, 6, 10);
  ctx.fillStyle = '#b59654'; ctx.beginPath(); ctx.moveTo(x - w * 1.25, y - w * .35); ctx.lineTo(x - w * .6, y - w * 1.45); ctx.lineTo(x + w * .6, y - w * 1.45); ctx.lineTo(x + w * 1.25, y - w * .35); ctx.fill();
  ctx.strokeStyle = '#8a6f3b'; ctx.lineWidth = 1; for (let k = -.8; k < 1; k += .4) { ctx.beginPath(); ctx.moveTo(x + k * w * .6, y - w * 1.4); ctx.lineTo(x + k * w * 1.2, y - w * .4); ctx.stroke(); }
  ctx.fillStyle = '#4a3a28'; ctx.fillRect(x + w * .5, y - w * 2.3, 1.6, w); ctx.fillStyle = C.main; ctx.fillRect(x + w * .5 + 1.6, y - w * 2.3, w * .75, w * .5);
}
function render(dt) {
  const g = G, z = cam.z * DPR, x = ctx; clampCam();
  x.setTransform(1, 0, 0, 1, 0, 0); x.fillStyle = '#38422d'; x.fillRect(0, 0, cv.width, cv.height);
  x.setTransform(z, 0, 0, z, cv.width / 2 - cam.x * z, cv.height / 2 - cam.y * z);
  const W = g.map.W * T, H = g.map.H * T;
  x.drawImage(ground, 0, 0, W, H);
  for (const d of g.dead) { x.globalAlpha = Math.min(1, d.t / 6) * .75; x.save(); x.translate(d.x, d.y); x.rotate(d.a); x.fillStyle = COL[d.o].dark; x.fillRect(-5, -2, d.big ? 14 : 9, d.big ? 6 : 4); x.fillStyle = '#c79a74'; x.fillRect(4, -1.6, 3, 3); x.restore(); } x.globalAlpha = 1;
  for (const v of g.vil) {
    x.strokeStyle = v.o < 0 ? '#e8e0c866' : COL[v.o].light + '88'; x.lineWidth = 2; x.setLineDash([8, 7]); x.beginPath(); x.ellipse(v.x, v.y, 100, 86, 0, 0, TAU); x.stroke(); x.setLineDash([]);
    if (v.prog > 0) { x.strokeStyle = COL[v.by].main; x.lineWidth = 7; x.beginPath(); x.ellipse(v.x, v.y, 100, 86, 0, -Math.PI / 2, -Math.PI / 2 + TAU * v.prog); x.stroke(); }
  }
  // Auswahl und Wege
  for (const s of g.sq) if (s.o === 0 && g.sel.has(s)) {
    x.strokeStyle = '#f2c14e'; x.lineWidth = 2.5; x.beginPath(); x.ellipse(s.x, s.y, 46, 33, 0, 0, TAU); x.stroke();
    if (s.path && s.order === 'move') { x.setLineDash([5, 8]); x.globalAlpha = .6; x.beginPath(); x.moveTo(s.x, s.y); for (const p of s.path) x.lineTo(p.x, p.y); x.stroke(); x.setLineDash([]); x.globalAlpha = 1; const e = s.path[s.path.length - 1]; x.fillStyle = '#f2c14e'; x.beginPath(); x.arc(e.x, e.y, 4, 0, TAU); x.fill(); }
    if (s.d.rng) { x.strokeStyle = '#f2c14e44'; x.lineWidth = 1.5; x.beginPath(); x.arc(s.x, s.y, rangeOf(s), 0, TAU); x.stroke(); }
  }
  for (const f of g.fx) {
    if (f.k === 'mark') { x.strokeStyle = f.c; x.lineWidth = 3; x.globalAlpha = f.t * 2; x.beginPath(); x.ellipse(f.x, f.y, 10 + (.5 - f.t) * 40, 7 + (.5 - f.t) * 28, 0, 0, TAU); x.stroke(); }
    if (f.k === 'zone') { x.fillStyle = '#d2482d44'; x.strokeStyle = '#f0a184'; x.lineWidth = 2; x.beginPath(); x.arc(f.x, f.y, 85, 0, TAU); x.fill(); x.stroke(); }
    if (f.k === 'boom') { x.strokeStyle = '#fff3cf'; x.lineWidth = 4; x.globalAlpha = f.t * 2.5; x.beginPath(); x.arc(f.x, f.y, (.4 - f.t) * 130 + 10, 0, TAU); x.stroke(); } x.globalAlpha = 1;
  }
  // Figuren nach Tiefe sortiert
  const list = [];
  for (const s of g.sq) {
    if (s.gone) continue; const show = s.seen[0]; const k = Math.min(1, dt * 7);
    for (let i = 0; i < s.sol.length; i++) {
      const p = s.sol[i], q = slot(s, i); let tx = q.x, ty = q.y;
      if (s.melee) { tx += Math.cos(s.face) * 11 + Math.sin(g.t * 2.3 + p.r * 5) * 5; ty += Math.sin(s.face) * 9 + Math.cos(g.t * 2 + p.r * 7) * 4; }
      const dx = tx - p.x, dy = ty - p.y; p.x += dx * k; p.y += dy * k; p.mv = Math.abs(dx) + Math.abs(dy) > 2.5 || s.moving;
      if (Math.abs(Math.cos(s.face)) > .15) p.f = Math.cos(s.face) < 0 ? -1 : 1;
      if (show) list.push({ y: p.y, p, s });
    }
    if (show && s.ram > 0) list.push({ y: s.y + 4, ram: s });
  }
  for (const v of g.vil) { const o = v.o; if (v.hall) list.push({ y: v.y, h: [v.x, v.y, o, 1] }); else for (const [a, b] of [[-24, -12], [20, -18], [0, 14], [38, 12], [-40, 16]]) list.push({ y: v.y + b, h: [v.x + a, v.y + b, o] }); }
  list.sort((a, b) => a.y - b.y);
  const vw = innerWidth / 2 / cam.z + 40, vh = innerHeight / 2 / cam.z + 40;
  for (const e of list) {
    if (e.h) { hut(...e.h); continue; }
    if (e.ram) { const s = e.ram; x.save(); x.translate(s.x + (s.tgt === g.gate && g.gate && !s.path ? Math.sin(g.t * 7.5) * 6 : 0), s.y); x.globalAlpha = .35 + .65 * s.ram; x.rotate(Math.cos(s.face) < 0 ? Math.PI : 0); x.fillStyle = '#5a3f26'; x.fillRect(-28, -5, 56, 9); x.fillStyle = '#8b8b80'; x.fillRect(26, -6, 8, 11); x.restore(); x.globalAlpha = 1; continue; }
    const { p, s } = e; if (Math.abs(p.x - cam.x) > vw || Math.abs(p.y - cam.y) > vh) continue;
    let fr = 0; if (s.melee || s.igel) fr = Math.sin(g.t * 9 + p.r * 4) > 0 ? 3 : 0; else if (p.mv) fr = Math.sin(g.t * (s.d.cav ? 14 : 10) + p.r) > 0 ? 1 : 2; else if (s.d.rng && s.volley > 1.5 && s.cT > 0) fr = 3;
    if (s.u === 'wagen') fr = 0;
    x.globalAlpha = s.o === 0 && s.hid ? .72 : 1;
    if (p.f < 0) { x.save(); x.translate(p.x, 0); x.scale(-1, 1); x.drawImage(sprite(s.u, s.o, fr), -22, p.y - 32, 44, 44); x.restore(); } else x.drawImage(sprite(s.u, s.o, fr), p.x - 22, p.y - 32, 44, 44);
  }
  x.globalAlpha = .88; x.drawImage(over, 0, 0, W, H); x.globalAlpha = 1;
  // Pfeile
  x.strokeStyle = '#f7edd2'; x.lineWidth = 1.4; x.beginPath();
  for (const p of g.shots) { const k = clamp(p.t / p.d, 0, 1), sp = p.area ? 70 : 24, h = p.area ? 130 : 45; for (let i = 0; i < p.n; i++) { const a = Math.sin(p.s + i * 7.1), b = Math.cos(p.s * 2 + i * 4.3); const at = q => [p.x0 + a * 26 + (p.x + a * sp - p.x0 - a * 26) * q, p.y0 + b * 14 + (p.y + b * sp - p.y0 - b * 14) * q - Math.sin(q * Math.PI) * h - 8]; const q = clamp(k + a * .06, 0, 1), A = at(q), B = at(Math.max(0, q - .05)); x.moveTo(B[0], B[1]); x.lineTo(A[0], A[1]); } } x.stroke();
  // Nebel
  const fc = g.fog.getContext('2d'), im = fc.createImageData(g.map.W, g.map.H), f = Math.min(1, dt * 5);
  for (let i = 0; i < g.fogA.length; i++) { g.fogA[i] += (g.fogT[i] - g.fogA[i]) * f; im.data[i * 4] = 23; im.data[i * 4 + 1] = 32; im.data[i * 4 + 2] = 40; im.data[i * 4 + 3] = g.fogA[i] * 135; }
  fc.putImageData(im, 0, 0); x.imageSmoothingEnabled = true; x.drawImage(g.fog, 0, 0, W, H);
  // Balken und Zeichen
  for (const s of g.sq) if (s.seen[0]) {
    const w = 40, y = s.y - 44, q = clamp(s.hp / (s.d.men * s.d.hp), 0, 1); x.fillStyle = '#17201dcc'; x.fillRect(s.x - w / 2 - 1, y - 1, w + 2, 6); x.fillStyle = s.o ? '#7fb2e0' : '#e8604a'; x.fillRect(s.x - w / 2, y, w * q, 4);
    const st = s.wall ? (s.o ? 'Schildwall' : 'Testudo') : s.igel ? 'Igel' : s.hold && !s.o ? 'lauert' : s.hid && !s.o ? 'versteckt' : ''; if (st) label(st, s.x, y - 5, 11);
  }
  for (const v of g.vil) if (v.o === 0) label(Math.floor(v.pop) + ' Leute' + (v.q.length ? ' · bildet aus' : ''), v.x, v.y - 58, 13);
  if (g.gate) { const q = g.gate, y = q.y - 74; x.fillStyle = '#17201dcc'; x.fillRect(q.x - 31, y - 1, 62, 8); x.fillStyle = '#c69755'; x.fillRect(q.x - 30, y, 60 * q.hp / q.max, 6); label('Tor', q.x, y - 6, 12); }
  if (box) { x.setTransform(DPR, 0, 0, DPR, 0, 0); x.strokeStyle = '#f2c14e'; x.fillStyle = '#f2c14e22'; x.lineWidth = 2; x.fillRect(box.x0, box.y0, box.x1 - box.x0, box.y1 - box.y0); x.strokeRect(box.x0, box.y0, box.x1 - box.x0, box.y1 - box.y0); }
}
function label(t, x, y, s) { ctx.font = '600 ' + s + 'px Roboto,sans-serif'; ctx.textAlign = 'center'; ctx.lineWidth = 3; ctx.strokeStyle = '#17201dcc'; ctx.strokeText(t, x, y); ctx.fillStyle = '#f5eeda'; ctx.fillText(t, x, y); }

/* ---------- Minikarte ---------- */
const mini = $('mini'); let mz = 1;
function layoutMini() { if (!G) return; const w = clamp(innerWidth * .19, 110, 190); mz = w / (G.map.W * T); mini.style.width = w + 'px'; mini.style.height = G.map.H * T * mz + 'px'; mini.width = w * 2; mini.height = G.map.H * T * mz * 2; }
function drawMini() {
  const x = mini.getContext('2d'), k = mz * 2; x.drawImage(ground, 0, 0, mini.width, mini.height); x.globalAlpha = .8; x.drawImage(over, 0, 0, mini.width, mini.height); x.globalAlpha = 1; x.drawImage(G.fog, 0, 0, mini.width, mini.height);
  for (const v of G.vil) { x.fillStyle = v.o < 0 ? '#ddd6c0' : COL[v.o].main; x.strokeStyle = '#17201d'; x.lineWidth = 2; x.fillRect(v.x * k - 6, v.y * k - 6, 12, 12); x.strokeRect(v.x * k - 6, v.y * k - 6, 12, 12); }
  for (const s of G.sq) if (s.seen[0]) { x.fillStyle = s.o ? '#8cc4ff' : G.sel.has(s) ? '#f2c14e' : '#ff7a62'; x.beginPath(); x.arc(s.x * k, s.y * k, 4, 0, TAU); x.fill(); }
  x.strokeStyle = '#fff'; x.lineWidth = 2; const w = innerWidth / cam.z * k, h = innerHeight / cam.z * k; x.strokeRect(cam.x * k - w / 2, cam.y * k - h / 2, w, h);
}
const mj = e => { if (!G) return; const r = mini.getBoundingClientRect(); cam.x = (e.clientX - r.left) / mz; cam.y = (e.clientY - r.top) / mz; };
mini.addEventListener('pointerdown', e => { mini.setPointerCapture(e.pointerId); mj(e); }); mini.addEventListener('pointermove', e => { if (e.buttons || e.pressure) mj(e); });

/* ---------- Eingabe ---------- */
const ptr = new Map(); let box = null, press = null, lp = 0, lastTap = { t: 0, s: null }, pinch = null;
cv.addEventListener('pointerdown', e => {
  if (!G || G.over) return; try { cv.setPointerCapture(e.pointerId); } catch (_) { }
  ptr.set(e.pointerId, { x: e.clientX, y: e.clientY }); clearTimeout(lp);
  if (ptr.size === 1) {
    press = { x: e.clientX, y: e.clientY, moved: false };
    lp = setTimeout(() => { if (press && !press.moved && ptr.size === 1) { box = { x0: press.x, y0: press.y, x1: press.x, y1: press.y }; if (navigator.vibrate) try { navigator.vibrate(20); } catch (_) { } } }, 330);
  } else { press = null; box = null; const p = [...ptr.values()]; pinch = { d: Math.hypot(p[0].x - p[1].x, p[0].y - p[1].y), z: cam.z, w: s2w((p[0].x + p[1].x) / 2, (p[0].y + p[1].y) / 2) }; }
});
cv.addEventListener('pointermove', e => {
  const p = ptr.get(e.pointerId); if (!p || !G) return; const dx = e.clientX - p.x, dy = e.clientY - p.y; p.x = e.clientX; p.y = e.clientY;
  if (ptr.size >= 2 && pinch) { const q = [...ptr.values()]; zoomAt((q[0].x + q[1].x) / 2, (q[0].y + q[1].y) / 2, pinch.z * Math.hypot(q[0].x - q[1].x, q[0].y - q[1].y) / Math.max(20, pinch.d), pinch.w); return; }
  if (box) { box.x1 = e.clientX; box.y1 = e.clientY; return; }
  if (press) { if (!press.moved && Math.hypot(e.clientX - press.x, e.clientY - press.y) > 12) { press.moved = true; clearTimeout(lp); cam.x -= (e.clientX - press.x) / cam.z; cam.y -= (e.clientY - press.y) / cam.z; } else if (press.moved) { cam.x -= dx / cam.z; cam.y -= dy / cam.z; } }
});
const up = e => {
  if (!ptr.delete(e.pointerId)) return; clearTimeout(lp); if (!G) return;
  if (ptr.size) { pinch = null; press = null; return; }
  if (box) {
    const a = s2w(Math.min(box.x0, box.x1), Math.min(box.y0, box.y1)), b = s2w(Math.max(box.x0, box.x1), Math.max(box.y0, box.y1)); box = null; press = null;
    const hit = G.sq.filter(s => s.o === 0 && s.x > a.x - 20 && s.x < b.x + 20 && s.y > a.y - 20 && s.y < b.y + 20); if (hit.length) { if (!G.multi) G.sel.clear(); hit.forEach(s => G.sel.add(s)); snd('sel'); ui(); } return;
  }
  if (press && !press.moved && e.type === 'pointerup') { const w = s2w(press.x, press.y); tap(w.x, w.y); } press = null;
};
cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', up);
cv.addEventListener('wheel', e => { if (G) zoomAt(e.clientX, e.clientY, cam.z * (e.deltaY < 0 ? 1.12 : .89)); }, { passive: true });
document.addEventListener('contextmenu', e => e.preventDefault());
function zoomAt(sx, sy, z, w) { w = w || s2w(sx, sy); cam.z = clamp(z, .4, 2.2); cam.x = w.x - (sx - innerWidth / 2) / cam.z; cam.y = w.y - (sy - innerHeight / 2) / cam.z; }
function mark(x, y, c) { G.fx.push({ k: 'mark', x, y, t: .5, c }); }
function tap(x, y) {
  const g = G, p = { x, y }, tol = Math.max(40, 30 / cam.z), sel = [...g.sel];
  const pick = f => { let b = null, bd = tol; for (const s of g.sq) if (f(s)) { const d = dist(s, p); if (d < bd) { bd = d; b = s; } } return b; };
  if (g.aim) {
    const { s, k } = g.aim; g.aim = null;
    if (!s.gone) {
      if (k === 'rain') { if (dist(s, p) < rangeOf(s) * 1.35) { rain(s, x, y); } else toast('Zu weit entfernt. Bring die Bogenschützen näher heran.'); }
      if (k === 'eye') { g.eyes.push({ o: 0, x, y, r: 210, t: 12 }); s.cd = 25; mark(x, y, '#8ff0ea'); g.visT = 0; }
    } ui(); return;
  }
  const foe = pick(s => s.o === 1 && s.seen[0]);
  if (foe && sel.length) { sel.forEach(s => attack(s, foe)); mark(foe.x, foe.y, '#ff6a4a'); snd('tap'); return; }
  const own = pick(s => s.o === 0);
  if (own) {
    const now = performance.now();
    if (lastTap.s === own && now - lastTap.t < 380) { const a = s2w(0, 0), b = s2w(innerWidth, innerHeight); g.sq.forEach(s => { if (s.o === 0 && s.u === own.u && s.x > a.x && s.x < b.x && s.y > a.y && s.y < b.y) g.sel.add(s); }); }
    else if (g.multi) g.sel.has(own) ? g.sel.delete(own) : g.sel.add(own);
    else { g.sel.clear(); g.sel.add(own); }
    lastTap = { t: now, s: own }; closeRec(); snd('sel'); ui(); return;
  }
  if (g.gate && sel.length && dist(g.gate, p) < 60) {
    const r = sel.filter(s => s.ram >= 1); if (r.length) { r.forEach(s => attack(s, g.gate)); mark(g.gate.x, g.gate.y, '#ff6a4a'); } else toast('Dafür brauchst du Legionäre mit fertiger Ramme.'); return;
  }
  const v = g.vil.find(v => dist(v, p) < 55);
  if (v && v.o === 0) { openRec(v); snd('tap'); return; }
  closeRec();
  if (sel.length) { groupMove(sel, x, y); mark(x, y, '#f2c14e'); snd('tap'); }
}

/* ---------- Oberflaeche ---------- */
let toastT = 0, cardKey = '', actKey = '';
function toast(t) { if (!G || G.sim) return; const e = $('toast'); e.textContent = t; e.hidden = false; clearTimeout(toastT); toastT = setTimeout(() => e.hidden = true, 5200); }
function closeRec() { if (G) G.recV = null; $('rec').hidden = true; }
function openRec(v) {
  G.recV = v; const r = $('rec'); r.hidden = false; r.innerHTML = '<header><span id="rh"></span><button aria-label="Schließen">✕</button></header><div class="r"></div>';
  r.querySelector('button').onclick = closeRec;
  for (const u of RECRUIT) { const b = document.createElement('button'), c = document.createElement('canvas'); icon(c, u); b.dataset.u = u; b.append(c, UT[u].n, document.createElement('br'), UT[u].men + ' Leute'); b.title = UT[u].info; b.onclick = () => { if (recruit(v, u)) { snd('tap'); toast('Ausbildung begonnen: ' + UT[u].n + '. ' + UT[u].info + '.'); ui(); } }; r.querySelector('.r').append(b); } ui();
}
function skillsOf(sel) {
  const out = [], by = u => sel.filter(s => s.u === u), g = G; let q;
  if ((q = by('wache')).length) {
    const on = q.every(s => s.wall); out.push({ k: 'wall', n: 'Testudo', on, f: () => q.forEach(s => s.wall = !on) });
    if (g.gate) { const r = q.find(s => s.ram > 0); out.push(r ? { k: 'drop', n: r.ram < 1 ? 'Baut Ramme' : 'Ramme ablegen', f: () => q.forEach(s => { s.ram = 0; }) } : { k: 'ram', n: 'Ramme bauen', f: () => { q[0].ram = .01; q[0].path = null; toast('Die Legionäre bauen eine Ramme. Das dauert 9 Sekunden.'); } }); }
  }
  if ((q = by('speer')).length) { const on = q.every(s => s.igel); out.push({ k: 'igel', n: 'Speerigel', on, f: () => q.forEach(s => { s.igel = !on; if (s.igel) { s.path = null; s.order = 'idle'; s.hx = s.x; s.hy = s.y; } }) }); }
  const cdBtn = (u, k, n, f) => { const a = by(u); if (!a.length) return; const r = a.find(s => s.cd <= 0), c = Math.ceil(Math.min(...a.map(s => s.cd))); out.push({ k, n: r ? n : n + ' ' + c, off: !r, on: g.aim && g.aim.k === k, f: () => f(a.filter(s => s.cd <= 0)) }); };
  cdBtn('bogner', 'rain', 'Pfeilhagel', a => { g.aim = g.aim ? null : { k: 'rain', s: a[0] }; if (g.aim) toast('Tippe auf das Zielgebiet.'); });
  cdBtn('reiter', 'sturm', 'Sturmritt', a => a.forEach(s => { s.charge = 5; s.cd = 20; snd('horn'); }));
  cdBtn('kund', 'eye', 'Fernblick', a => { g.aim = g.aim ? null : { k: 'eye', s: a[0] }; if (g.aim) toast('Tippe auf das Gebiet, das du aufdecken willst.'); });
  return out;
}
function ui() {
  if (!G) return; const g = G, own = g.sq.filter(s => s.o === 0), sel = [...g.sel];
  const ck = own.map(s => s.id).join();
  if (ck !== cardKey) {
    cardKey = ck; const c = $('cards'); c.innerHTML = '';
    for (const s of own) { const b = document.createElement('button'), i = document.createElement('canvas'); b.className = 'card'; b.setAttribute('aria-label', s.d.n); icon(i, s.u); b.append(i); b.insertAdjacentHTML('beforeend', '<span></span><i><b></b></i>'); b.onclick = () => { if (G.sel.has(s) && !G.multi && G.sel.size === 1) { cam.x = s.x; cam.y = s.y; } else if (G.multi) G.sel.has(s) ? G.sel.delete(s) : G.sel.add(s); else { G.sel.clear(); G.sel.add(s); } snd('sel'); ui(); }; b.sq = s; c.append(b); }
  }
  for (const b of $('cards').children) { const s = b.sq; b.className = 'card' + (g.sel.has(s) ? ' on' : '') + (s.hitT > 0 ? ' hit' : ''); b.querySelector('span').textContent = s.men; b.querySelector('b').style.width = s.hp / (s.d.men * s.d.hp) * 100 + '%'; }
  const acts = skillsOf(sel).map(a => ({ ...a, sp: 1 }));
  if (sel.length) { const h = sel.every(s => s.hold); acts.push({ k: 'hold', n: 'Lauern', on: h, f: () => sel.forEach(s => s.hold = !h) }, { k: 'stop', n: 'Halt', f: () => sel.forEach(s => { s.path = null; s.order = 'idle'; s.tgt = null; s.hx = s.x; s.hy = s.y; }) }); }
  acts.push({ k: 'multi', n: 'Mehrere', on: g.multi, f: () => g.multi = !g.multi }, { k: 'all', n: 'Alle', f: () => own.forEach(s => g.sel.add(s)) });
  if (sel.length) acts.push({ k: 'x', n: '✕', f: () => { g.sel.clear(); g.aim = null; } });
  const ak = acts.map(a => a.k + a.n + (a.on ? 1 : 0) + (a.off ? 1 : 0)).join() + sel.map(s => s.id).join();
  if (ak !== actKey) { actKey = ak; const c = $('acts'); c.innerHTML = ''; for (const a of acts) { const b = document.createElement('button'); b.textContent = a.n; b.className = a.on ? 'on' : a.sp ? 'sp' : ''; b.disabled = !!a.off; b.dataset.k = a.k; b.onclick = () => { a.f(); snd('tap'); ui(); }; c.append(b); } }
  if (g.recV) { const v = g.recV, n = count(0); $('rh').textContent = Math.floor(v.pop) + ' Leute im Dorf · ' + n + ' von ' + MAX_SQ + ' Truppen' + (v.q.length ? ' · ' + v.q.length + ' in Ausbildung' : ''); $('rec').querySelectorAll('.r button').forEach(b => b.disabled = v.pop < UT[b.dataset.u].men || n >= MAX_SQ || v.q.length >= 3); }
  let gt = g.M.goal; if (g.map.wait) { const w = g.sq.find(s => s.way); if (w && w.wait > 0) gt += ' · Ankunft in ' + Math.ceil(w.wait) + ' s'; else gt += ' · Entkommen: ' + g.escaped; } if ($('goal').textContent !== gt) $('goal').textContent = gt;
}

/* ---------- Menues ---------- */
const store = { get(k, d) { try { return JSON.parse(localStorage.getItem('romulus_' + k)) ?? d; } catch (_) { return d; } }, set(k, v) { try { localStorage.setItem('romulus_' + k, JSON.stringify(v)); } catch (_) { } } };
muted = store.get('mute', false); let state = 'menu';
function screen(html, st) { state = st; const s = $('scr'); s.hidden = false; s.innerHTML = '<div class="in">' + html + '</div>'; s.scrollTop = 0; s.querySelectorAll('[data-a]').forEach(b => b.onclick = () => ACT[b.dataset.a](b.dataset.v)); }
const soundBtn = () => '<button data-a="mute">Ton: ' + (muted ? 'aus' : 'an') + '</button>';
const ACT = {
  menu() { G = null; $('hud').hidden = true; const done = store.get('done', []); screen('<h1>Romulus</h1><p>Führe römische Truppen gegen die Stämme Germaniens. Nutze Gras, Wald und Hügel für deinen Vorteil. Die Schlachten sind frei erfunden und an die Feldzüge von Drusus und Germanicus angelehnt.</p><div class="ms">' + MIS.map((m, i) => '<button data-a="brief" data-v="' + i + '"><strong>' + m.n + (done.includes(m.id) ? ' ✓' : '') + '</strong><small>' + m.d + '</small></button>').join('') + '</div><div class="row"><button data-a="help">Anleitung</button>' + soundBtn() + '</div>', 'menu'); },
  brief(i) { const m = MIS[i]; screen('<h2>' + m.n + '</h2><p>' + m.brief + '</p><div class="row">' + (m.free ? DIFF.map((d, k) => '<button class="pri" data-a="go" data-v="' + i + ',' + k + '">' + d.n + '</button>').join('') : '<button class="pri" data-a="go" data-v="' + i + ',1">Mission starten</button>') + '<button data-a="menu">Zurück</button></div>', 'brief'); },
  go(v) { const [i, d] = v.split(',').map(Number); newGame(i, d); $('scr').hidden = true; state = 'play'; snd('horn'); },
  resume() { G.paused = false; $('scr').hidden = true; state = 'play'; },
  again() { ACT.go(G.mi + ',' + G.diff); },
  mute() { muted = !muted; store.set('mute', muted); state === 'pause' ? pause() : ACT.menu(); },
  help() { screen('<h2>Anleitung</h2><dl><dt>Tippen</dt><dd>Truppe auswählen, Marschziel setzen oder Feind angreifen</dd><dt>Doppelt tippen</dt><dd>Alle sichtbaren Truppen derselben Art auswählen</dd><dt>Halten und ziehen</dt><dd>Auswahlrahmen aufziehen</dd><dt>Ziehen</dt><dd>Karte verschieben, mit zwei Fingern zoomen</dd><dt>Legionäre</dt><dd>Halten im Nahkampf stand. Die Testudo schützt vor Pfeilen, macht aber langsam.</dd><dt>Auxiliare</dt><dd>Schlagen Reiter. Der Speerigel deckt alle Seiten, steht aber still.</dd><dt>Bogenschützen</dt><dd>Schießen von Hügeln weiter und dürfen in den Wald.</dd><dt>Equites</dt><dd>Der Sturmritt trifft beim Aufprall hart. Meide Speere.</dd><dt>Kundschafter</dt><dd>Entdecken versteckte Feinde und decken Gebiete auf.</dd><dt>Gelände</dt><dd>Hohes Gras und Wald verbergen Truppen. Angriffe aus dem Versteck und in den Rücken wirken stärker.</dd></dl><button data-a="menu">Zurück</button>', 'help'); }
};
function pause() { if (!G || G.over) return; G.paused = true; screen('<h2>Pause</h2><p>' + G.M.goal + '</p><div class="row"><button class="pri" data-a="resume">Weiterspielen</button><button data-a="again">Neu starten</button>' + soundBtn() + '<button data-a="menu">Hauptmenü</button></div>', 'pause'); }
function finish() {
  const w = G.over > 0; if (w) { const d = store.get('done', []); if (!d.includes(G.M.id)) store.set('done', [...d, G.M.id]); }
  const nx = w && !G.M.free ? G.mi + 1 : -1;
  screen('<h1>' + (w ? 'Sieg' : 'Niederlage') + '</h1><p>Dauer: ' + Math.floor(G.t / 60) + ' Min. ' + Math.floor(G.t % 60) + ' Sek. Eigene Verluste: ' + G.lost + '. Besiegte Gegner: ' + G.slain + '.</p><div class="row">' + (nx > 0 ? '<button class="pri" data-a="brief" data-v="' + nx + '">Nächste Mission</button>' : '') + '<button data-a="again">Noch einmal</button><button data-a="menu">Hauptmenü</button></div>', 'end');
}
// Zurueck-Taste von Android; false = App darf schliessen
window.onBack = () => { if (state === 'play') pause(); else if (state === 'pause') ACT.resume(); else if (state === 'menu') return false; else ACT.menu(); return true; };
$('bPause').onclick = pause;
document.addEventListener('visibilitychange', () => { if (document.hidden && state === 'play') pause(); });
addEventListener('resize', resize);

/* ---------- Hauptschleife ---------- */
let last = 0;
function frame(t) {
  requestAnimationFrame(frame); const dt = Math.min(.05, (t - last) / 1000 || 0); last = t; if (!G) return;
  if (!G.paused && state === 'play') {
    step(dt);
    if (G.tip < G.M.tips.length && (G.tipT -= dt) <= 0) { toast(G.M.tips[G.tip++]); G.tipT = 9; }
    if (G.over && (G.endT -= dt) <= 0) finish();
  }
  render(G.paused ? 0 : dt); G.uiT -= dt; if (G.uiT <= 0) { G.uiT = .2; ui(); drawMini(); }
}
resize(); ACT.menu(); requestAnimationFrame(frame);
