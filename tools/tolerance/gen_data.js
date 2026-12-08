// HTML'deki isoData JSON'unu okuyup Dart veri dosyası üretir (elle yazma yok).
const fs = require('fs');
const html = fs.readFileSync(process.argv[2], 'utf8');
const m = html.match(/<script type="application\/json" id="isoData">([\s\S]*?)<\/script>/);
const ISO = JSON.parse(m[1]);
const num = (v) => v === null ? 'null' : (Number.isInteger(v) ? v.toFixed(1) : String(v));
const q = (s) => "'" + String(s).replace(/'/g, "\\'") + "'";
let out = `// ÜRETİLMİŞ DOSYA — elle düzenleme. Kaynak: kullanıcının "Tolerans Zinciri" HTML sayfasındaki isoData
// (Tolerans Tablosu.xlsx: ISO 286-1/286-2, IT1–IT18, 1–3150 mm, A–ZC temel sapmalar, 131 standart geçme).
// Sapmalar µm cinsindendir. HTML veya Excel değişirse tools betiğiyle yeniden üret.

/// Çap aralığı (o < D ≤ u, mm) için IT1…IT18 toleransları (µm).
class ItRow {
  const ItRow(this.o, this.u, this.v);
  final double o;
  final double u;
  final List<double?> v;
}

/// Çap aralığı için temel sapmalar (µm); anahtarlar HTML'deki gibidir (a…zc / A…ZC, j56, j7, j8, k47, kOther, J6, J7, J8).
class DevRow {
  const DevRow(this.o, this.u, this.v);
  final double o;
  final double u;
  final Map<String, double?> v;
}

/// Excel kitaplığındaki standart geçme. [system]: 'hole' (delik esaslı) veya 'shaft' (mil esaslı).
class LibraryEntry {
  const LibraryEntry(this.hole, this.shaft, this.system, this.label);
  final String hole;
  final String shaft;
  final String system;

  /// Excel'deki yazılış (ör. H6/g5).
  final String label;
}

`;
out += 'const List<ItRow> isoItRows = [\n';
for (const r of ISO.it) out += `  ItRow(${num(r.o)}, ${num(r.u)}, [${r.v.map(num).join(', ')}]),\n`;
out += '];\n\n';
const dev = (name, rows) => {
  let s = `const List<DevRow> ${name} = [\n`;
  for (const r of rows) {
    s += `  DevRow(${num(r.o)}, ${num(r.u)}, {${Object.entries(r.v).map(([k, v]) => `${q(k)}: ${num(v)}`).join(', ')}}),\n`;
  }
  return s + '];\n\n';
};
out += dev('isoShaftRows', ISO.shaft) + dev('isoHoleRows', ISO.hole);
out += 'const List<LibraryEntry> isoLibrary = [\n';
for (const f of ISO.fits) out += `  LibraryEntry(${q(f.h)}, ${q(f.s)}, ${q(f.y)}, ${q(f.x)}),\n`;
out += '];\n';
process.stdout.write(out);
