// Dart'taki trFmt algoritmasının JS portu; Intl.NumberFormat ile karşılaştırılır.
function roundHalfExpand(absValue, decimals) {
  const s = String(absValue);
  const parts = s.toLowerCase().split('e');
  const exp = parts.length > 1 ? parseInt(parts[1], 10) : 0;
  const mant = parts[0];
  const dot = mant.indexOf('.');
  const intLen = dot < 0 ? mant.length : dot;
  let digits = mant.replace('.', '');
  let pointPos = intLen + exp;
  while (digits.length > 1 && digits.startsWith('0')) { digits = digits.slice(1); pointPos -= 1; }
  const keep = pointPos + decimals;
  let kept;
  if (keep < 0) kept = 0n;
  else {
    const padded = digits.length >= keep ? digits : digits.padEnd(keep, '0');
    kept = keep === 0 ? 0n : BigInt(padded.slice(0, keep));
    const next = padded.length > keep ? parseInt(padded[keep], 10) : 0;
    if (next >= 5) kept += 1n;
  }
  let out = kept.toString();
  if (decimals > 0) { out = out.padStart(decimals + 1, '0'); return out.slice(0, out.length - decimals) + '.' + out.slice(out.length - decimals); }
  return out;
}
function trFmt(value, min, max) {
  if (!Number.isFinite(value)) return '—';
  const v = Math.abs(value) < 5e-12 ? 0 : value;
  const rounded = roundHalfExpand(Math.abs(v), max);
  const pieces = rounded.split('.');
  let frac = pieces.length > 1 ? pieces[1] : '';
  while (frac.length > min && frac.endsWith('0')) frac = frac.slice(0, -1);
  let g = '';
  const ip = pieces[0];
  for (let i = 0; i < ip.length; i++) { if (i > 0 && (ip.length - i) % 3 === 0) g += '.'; g += ip[i]; }
  return (v < 0 ? '−' : '') + g + (frac ? ',' + frac : '');
}
const ref = (v, min, max) => new Intl.NumberFormat('tr-TR', { minimumFractionDigits: min, maximumFractionDigits: max }).format(Math.abs(v) < 5e-12 ? 0 : v).replace(/-/g, '−');
let bad = 0, n = 0;
const cfgs = [[0, 3], [3, 3], [0, 1]];
const gen = [];
for (let i = 0; i < 60000; i++) {
  const mag = [1, 10, 100, 1000, 3200][i % 5];
  gen.push((Math.random() - 0.4) * mag, Math.round((Math.random() - 0.4) * mag * 1000) / 1000, Math.round((Math.random() - 0.4) * mag * 20) / 20, (Math.random() - 0.5) * 1e-3);
}
gen.push(0, -0.0004, 0.0005, -0.0005, 1.25, 0.75, 0.35, 0.15, 2.5, 0.5, 1e-7, 1.005, 3150, 25 - 0.02 - 25, 25.021 - 24.98, (25.021 - 24.98) * 1000);
for (const v of gen) for (const [mi, ma] of cfgs) { n++; const a = trFmt(v, mi, ma), b = ref(v, mi, ma); if (a !== b) { if (bad++ < 12) console.log('FARK', v, mi, ma, a, b); } }
console.log('karşılaştırılan', n, 'fark', bad);
