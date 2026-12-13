// CP932（Windows の Shift_JIS）の表と 1 文字の変換（内部用）。表は tables.dart（tools/embed_encoding.py の生成物）から読む。
//
// 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
// 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
// IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。
import 'tables.dart';

int _rank(int code) {
  final a = code >> 8;
  if (a == 0x87) return 1;
  if (a >= 0xFA && a <= 0xFC) return 2;
  if (a == 0xED || a == 0xEE) return 3;
  return 0;
}

Map<int, int>? _dec;
Map<int, int>? _enc;

void _load() {
  if (_dec != null) return;
  final dec = <int, int>{};
  for (final line in cp932Text.split('\n')) {
    if (line.isEmpty || line.startsWith('#')) continue;
    final p = line.split(' ');
    final code = int.parse(p[0], radix: 16), uni = int.parse(p[1], radix: 16), n = int.parse(p[2]);
    for (var k = 0; k < n; k++) {
      dec[code + k] = uni + k;
    }
  }
  // 順位の大きい・コードの大きいものから代入するので、最後に残るのは「順位が小さい・コードが小さい」もの
  final keys = dec.keys.toList()
    ..sort((a, b) {
      final ra = _rank(a), rb = _rank(b);
      if (ra != rb) return rb.compareTo(ra);
      return b.compareTo(a);
    });
  final enc = <int, int>{};
  for (final c in keys) {
    enc[dec[c]!] = c;
  }
  _dec = dec;
  _enc = enc;
}

/// 2 バイトのコード → Unicode の 1 文字（BMP）
Map<int, int> get cp932Dec {
  _load();
  return _dec!;
}

/// Unicode → 2 バイトのコード（同じ字は上の順で最初のもの）
Map<int, int> get cp932Enc {
  _load();
  return _enc!;
}

/// 1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）。
List<int>? cp932EncodeChar(int o) {
  if (o < 0x80) return [o];
  if (o >= 0xFF61 && o <= 0xFF9F) return [o - 0xFF61 + 0xA1];
  final code = cp932Enc[o];
  if (code == null) return null;
  return [code >> 8, code & 0xFF];
}

/// CP932 のバイト数（1 か 2）。表せない文字は null。
int? cp932Width(int o) {
  if (o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)) return 1;
  return cp932Enc.containsKey(o) ? 2 : null;
}

bool cp932IsLead(int b) => (b >= 0x81 && b <= 0x9F) || (b >= 0xE0 && b <= 0xFC);

bool cp932IsTrail(int b) => (b >= 0x40 && b <= 0x7E) || (b >= 0x80 && b <= 0xFC);

/// data[i:] の先頭の 1 文字を読む。戻りは (文字のコードポイント か null, 使うバイト数)。null は読めない（使うバイト数は読み飛ばす長さ）。
(int?, int) cp932DecodeAt(List<int> data, int i) {
  final b = data[i];
  if (b < 0x80) return (b, 1);
  if (b >= 0xA1 && b <= 0xDF) return (b - 0xA1 + 0xFF61, 1);
  if (cp932IsLead(b)) {
    if (i + 1 >= data.length) return (null, 1);
    final t = data[i + 1];
    if (!cp932IsTrail(t)) return (null, 1);
    final u = cp932Dec[(b << 8) | t];
    if (u == null) return (null, 2);
    return (u, 2);
  }
  return (null, 1);
}
