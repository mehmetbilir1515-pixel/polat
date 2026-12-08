import json
s=json.load(open('scenarios.json'))
def q(t):
    if t is None: return 'null'
    return "'" + t.replace('\\','\\\\').replace("'", "\\'").replace('$','\\$').replace('\n','\\n') + "'"
def ql(l): return '[' + ', '.join(q(x) for x in l) + ']'
o=["// ÜRETİLMİŞ DOSYA: kullanıcının Tolerans Zinciri HTML sayfasının KENDİ kodu (DOM taklidiyle, Node) çalıştırılarak çıkarılmıştır.",
"// Koddan türetilmemiştir. Metinlerde: **kalın**, __vurgulu__, _{alt simge}. HTML değişirse yeniden üret.",
"",
"class ExpectedFit {",
"  const ExpectedFit({required this.d, required this.hole, required this.shaft, this.error, this.selHole = '', this.selShaft = '', this.rangeNote = '', this.systemTag = '', this.designation = '', this.kind = '', this.hero = '', this.heroUnit = '', this.heroLabel = '', this.summary = '', this.stats = const [], this.rows = const [], this.formulas = const []});",
"  final String d; // kullanıcının yazdığı metin",
"  final String hole; // 'H7' ya da 'num:alt;üst;birim'",
"  final String shaft;",
"  final String? error;",
"  final String selHole, selShaft; // seçili harf|kalite (sayısal modda da kalır)",
"  final String rangeNote, systemTag, designation, kind, hero, heroUnit, heroLabel, summary;",
"  final List<String> stats; // 'etiket|µm|mm|açık(1/0)'",
"  final List<String> rows; // 'ad|kod|alt|üst|en küçük|en büyük|tolerans'",
"  final List<String> formulas;",
"}",
"",
"class ExpectedLibrary {",
"  const ExpectedLibrary({required this.d, required this.system, required this.type, required this.query, required this.count, required this.empty, required this.items});",
"  final double d; final String system, type, query, count; final bool empty;",
"  final List<String> items; // 'grup|geçme|aralık'",
"}",
"",
"const expectedFits = <ExpectedFit>["]
for f in s['fits']:
    a=[f"d: {q(str(f['d']))}", f"hole: {q(f['hole'])}", f"shaft: {q(f['shaft'])}"]
    if f['error']: a.append(f"error: {q(f['error'])}")
    a.append(f"selHole: {q(f['selHole'])}"); a.append(f"selShaft: {q(f['selShaft'])}")
    a.append(f"rangeNote: {q(f['rangeNote'])}")
    if not f['error']:
        for k in ['systemTag','designation','kind','hero','heroUnit','heroLabel','summary']:
            a.append(f"{k}: {q(f[k])}")
        a.append(f"stats: {ql(f['stats'])}"); a.append(f"rows: {ql(f['rows'])}"); a.append(f"formulas: {ql(f['formulas'])}")
    o.append("  ExpectedFit(" + ", ".join(a) + "),")
o.append("];\n")
o.append("/// 'D|taraf|kod|üst(mm)|alt(mm)|IT(µm)' ya da 'D|taraf|kod|null' (HTML'de tanımsız).")
o.append("const expectedSpecs = <String>[")
for x in s['specs']: o.append(f"  {q(x)},")
o.append("];\n")
o.append("const expectedLibraries = <ExpectedLibrary>[")
for l in s['libs']:
    o.append(f"  ExpectedLibrary(d: {float(l['d'])!r}, system: {q(l['system'])}, type: {q(l['type'])}, query: {q(l['query'])}, count: {q(l['count'])}, empty: {str(l['empty']).lower()}, items: {ql(l['items'])}),")
o.append("];")
open('/home/claude/polat/test/tolerance_expected.dart','w',encoding='utf-8').write("\n".join(o)+"\n")
