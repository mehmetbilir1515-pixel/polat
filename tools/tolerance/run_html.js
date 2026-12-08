// Kullanıcının HTML'ini DOM taklidiyle KENDİ koduyla çalıştırır; ekrana yazdığı metinleri okur.
const fs = require('fs'), vm = require('vm');
const html = fs.readFileSync(process.argv[2], 'utf8');
let script = html.match(/<script>\s*\(\(\) => \{([\s\S]*)\}\)\(\);\s*<\/script>/)[1];
script = script + `\n globalThis.__T = { recalc, applyDesignation, state, setMode, setUnit, syncModeButtons, holeSpec, shaftSpec, metrics, renderLibrary, currentD, refreshGrades, itAt, HOLE_LETTERS, SHAFT_LETTERS, gradeRange };\n`;

const els = {};
function mkEl(id) {
  const classes = new Set();
  const e = {
    id, _html: '', textContent: '', value: '', title: '', dataset: {}, options: [], open: false, scrollTop: 0,
    classList: { add: c => classes.add(c), remove: c => classes.delete(c), toggle: (c, f) => (f ? classes.add(c) : classes.delete(c)), contains: c => classes.has(c) },
    setAttribute() {}, appendChild(o) { this.options.push(o); }, addEventListener() {},
    querySelectorAll() { return []; }, querySelector() { return null; },
  };
  Object.defineProperty(e, 'innerHTML', {
    get() { return this._html; },
    set(v) { this._html = v; if (v === '') this.options.length = 0; },
  });
  return e;
}
const el = (id) => els[id] || (els[id] = mkEl(id));
const doc = { getElementById: el, createElement: () => mkEl('_o'), querySelectorAll: () => [] };
const win = { matchMedia: () => ({ matches: false, addEventListener() {}, addListener() {} }) };
const ctx = vm.createContext({ document: doc, window: win, console, Intl, Math, Number, String, Array, JSON, parseInt });
// JSON.parse(document.getElementById('isoData').textContent) için veri öğesi:
const jsonText = html.match(/<script type="application\/json" id="isoData">([\s\S]*?)<\/script>/)[1];
el('isoData').textContent = jsonText;
vm.runInContext(script, ctx);
const T = ctx.__T;

const mk = (h) => h.replace(/<sub>(.*?)<\/sub>/g, '_{$1}').replace(/<b>(.*?)<\/b>/g, '**$1**').replace(/<em>(.*?)<\/em>/g, '__$1__')
  .replace(/&nbsp;/g, ' ').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&amp;/g, '&');
const strip = (h) => h.replace(/<[^>]*>/g, '');

function setFit(D, hole, shaft) {
  el('nominal').value = String(D);
  T.state.modes.hole = 'iso'; T.state.modes.shaft = 'iso';
  T.state.units.hole = 'mm'; T.state.units.shaft = 'mm';
  T.applyDesignation('hole', hole); T.applyDesignation('shaft', shaft);
  T.syncModeButtons();
}
function capture(desc) {
  T.recalc();
  const err = !el('errorBox').classList.contains('hidden');
  const out = { ...desc, selHole: el('holeLetter').value + '|' + el('holeGrade').value, selShaft: el('shaftLetter').value + '|' + el('shaftGrade').value, error: err ? el('errorText').textContent : null, rangeNote: el('rangeNote').textContent };
  if (err) return out;
  out.systemTag = el('systemTag').textContent;
  out.designation = el('fitDesignation').textContent;
  out.kind = el('fitKind').textContent;
  out.hero = el('heroNumber').textContent; out.heroUnit = el('heroUnit').textContent; out.heroLabel = el('heroLabel').textContent;
  out.summary = mk(el('summary').innerHTML);
  out.stats = [...el('stats').innerHTML.matchAll(/<div class="stat( is-off)?">([\s\S]*?)<\/div>/g)].map(m => {
    const spans = [...m[2].matchAll(/<span class="([^"]+)">([\s\S]*?)<\/span>(?=\s*<span|\s*$)/g)];
    const label = m[2].match(/stat-label">([^<]*)</)[1];
    const value = m[2].match(/stat-value">([^<]*)/)[1];
    const mmv = m[2].match(/stat-mm">([^<]*)</)[1];
    return [label, value, mmv, m[1] ? 0 : 1].join('|');
  });
  out.rows = [...el('tableBody').innerHTML.matchAll(/<tr>([\s\S]*?)<\/tr>/g)].map(r => {
    const name = r[1].match(/<\/i>([^<]*)<\/span>/)[1];
    const des = r[1].match(/row-desig">([^<]*)</)[1];
    const tds = [...r[1].matchAll(/<td data-label="[^"]*"><span class="sr-only">[^<]*<\/span>([^<]*)<\/td>/g)].map(x => x[1]);
    return [name, des, ...tds].join('|');
  });
  out.formulas = [...el('formulas').innerHTML.matchAll(/<div class="formula">([\s\S]*?)<\/div>/g)].map(m => mk(m[1]));
  return out;
}

const fits = [];
const DS_FULL = [1, 18, 25, 100, 500, 3150];
const PAIRS = [['H7','g6'],['H7','h6'],['H7','k6'],['H7','n6'],['H7','p6'],['H11','c11'],['F8','h6'],['JS7','h6'],['K7','h6'],['H8','f7'],['H7','s6'],['E9','h9']];
for (const D of DS_FULL) for (const [h, s] of PAIRS) { setFit(D, h, s); fits.push(capture({ d: D, hole: h, shaft: s })); }
// çap ve tolerans sınır durumları
for (const [D, h, s] of [[3, 'H7', 'g6'], [3.5, 'H7', 'g6'], [24.9, 'H7', 'g6'], [30, 'H7', 'g6'], [30.0001, 'H7', 'g6'], [1, 'H5', 'js5'], [3150, 'H11', 'h11'], [25, 'J7', 'h6'], [25, 'M7', 'h6'], [25, 'N7', 'h6'], [25, 'P7', 'h6'], [25, 'H7', 'j6'], [25, 'H7', 'js6'], [25, 'H7', 'm6'], [25, 'H7', 'r6'], [25, 'H7', 'u6'], [1, 'H7', 'zc6'], [2, 'H8', 'za8']]) {
  setFit(D, h, s); fits.push(capture({ d: D, hole: h, shaft: s }));
}
// geçersiz çap
for (const D of ['0.5', '3151', 'abc', '']) {
  el('nominal').value = D; T.state.modes.hole = 'iso'; T.state.modes.shaft = 'iso';
  fits.push(capture({ d: D, hole: 'H7', shaft: 'g6' }));
}
// sayısal giriş (mm ve µm)
function setNum(D, hl, hu, sl, su, hunit, sunit) {
  el('nominal').value = String(D);
  T.state.modes.hole = 'num'; T.state.modes.shaft = 'num'; T.state.units.hole = hunit; T.state.units.shaft = sunit;
  el('holeLow').value = hl; el('holeUp').value = hu; el('shaftLow').value = sl; el('shaftUp').value = su;
}
const nums = [
  [25, '0', '0.021', '-0.020', '-0.007', 'mm', 'mm'],
  [25, '0', '21', '-20', '-7', 'um', 'um'],
  [25, '0', '0,021', '0.015', '0.028', 'mm', 'mm'],
  [25, '-5', '10', '-12', '4', 'um', 'um'],
  [10, '0', '15', '30', '40', 'um', 'um'],
  [25, '0.021', '0', '-0.020', '-0.007', 'mm', 'mm'],
  [25, '', '0.021', '0', '0', 'mm', 'mm'],
  [25, '0', '0.021', '-0.020', '-0.007', 'mm', 'um'],
];
for (const n of nums) { setNum(...n); fits.push(capture({ d: n[0], hole: `num:${n[1]};${n[2]};${n[5]}`, shaft: `num:${n[3]};${n[4]};${n[6]}` })); }
// karışık: delik ISO, mil sayısal ve tersi
el('nominal').value = '25'; T.state.units.hole = 'mm'; T.state.units.shaft = 'mm';
T.applyDesignation('hole', 'H7'); T.state.modes.hole = 'iso'; T.state.modes.shaft = 'num'; el('shaftLow').value = '-0.02'; el('shaftUp').value = '-0.007';
fits.push(capture({ d: 25, hole: 'H7', shaft: 'num:-0.02;-0.007;mm' }));
T.applyDesignation('shaft', 'h6'); T.state.modes.shaft = 'iso'; T.state.modes.hole = 'num'; el('holeLow').value = '0'; el('holeUp').value = '0.021';
fits.push(capture({ d: 25, hole: 'num:0;0.021;mm', shaft: 'h6' }));

// spec ızgarası: tüm harf + kalite (HTML'deki seçilebilir aralıklarda) × çaplar
const specs = [];
for (const D of [1, 25, 120, 400, 1000, 3150]) {
  for (const side of ['hole', 'shaft']) {
    for (const L of side === 'hole' ? T.HOLE_LETTERS : T.SHAFT_LETTERS) {
      const [lo, hi] = T.gradeRange(side, L);
      for (let g = lo; g <= hi; g++) {
        const sp = (side === 'hole' ? T.holeSpec : T.shaftSpec)(L, g, D);
        specs.push(sp ? `${D}|${side}|${L}${g}|${sp.upper}|${sp.lower}|${sp.itUm}` : `${D}|${side}|${L}${g}|null`);
      }
    }
  }
}

// kitaplık
function libCapture(D, system, type, query) {
  el('nominal').value = String(D);
  T.state.modes.hole = 'iso'; T.state.modes.shaft = 'iso';
  T.applyDesignation('hole', 'H7'); T.applyDesignation('shaft', 'g6');
  T.state.librarySystem = system; T.state.libraryType = type; T.state.query = query;
  T.renderLibrary(D);
  const list = el('libraryList').innerHTML;
  const items = [];
  for (const g of list.matchAll(/<section class="fit-group">([\s\S]*?)<\/section>/g)) {
    const head = g[1].match(/<span>([^<]*)<\/span><span class="group-count">(\d+)<\/span>/);
    for (const b of g[1].matchAll(/<span class="fit-name">([^<]*)<\/span>\s*<span class="fit-range"[^>]*>([^<]*)<\/span>/g)) items.push(`${head[1]}|${b[1]}|${b[2]}`);
  }
  return { d: D, system, type, query, count: el('libraryCount').textContent, empty: /class="empty"/.test(list), items };
}
const libs = [];
for (const D of [25, 120, 1200]) for (const system of ['hole', 'shaft']) {
  libs.push(libCapture(D, system, 'all', ''));
  for (const type of ['clearance', 'transition', 'interference']) { const r = libCapture(D, system, type, ''); r.items = [r.items[0] || '', r.items[r.items.length - 1] || '']; libs.push(r); }
}
for (const q of ['h7', 'G6', ' h 7 ', 'zz']) { const r = libCapture(25, 'hole', 'all', q); libs.push(r); }

fs.writeFileSync(process.argv[3], JSON.stringify({ fits, specs, libs }, null, 0));
console.log('fits', fits.length, 'specs', specs.length, 'libs', libs.length, 'minus0:', JSON.stringify(fits).includes('−0'));
