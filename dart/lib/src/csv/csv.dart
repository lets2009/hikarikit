// CSV・TSV・Excel のセル番地（説明書_CSVモジュール.md）。標準ライブラリの CSV 部品も浮動小数点も使わない。
// 表は「行 × 文字列の列」のリスト。区切り delim: 0 `,`・1 タブ・2 `;`・3 `|`。
// エラーは bizcore の [HikariKitError]。
import '../bizcore/errors.dart';
import '../bizcore/table.dart';
import '../com_error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const Map<int, String> _delims = {0: ',', 1: '\t', 2: ';', 3: '|'};

/// Excel の列の数（XFD）
const int maxCol = 16384;

/// Excel の行の数
const int maxRow = 1048576;
const int maxRecords = 1000000;
const Map<int, String> _newlines = {0: '\r\n', 1: '\n', 2: '\r'};
const String _bom = '﻿';

String _delim(int d) {
  final v = _delims[d];
  if (v == null) throw invalid(null, '区切りの番号が不正です', ComErrorCodes.badEnum);
  return v;
}

bool _digits(String t) => t.isNotEmpty && t.codeUnits.every((c) => c >= 0x30 && c <= 0x39);

bool _isPlainNumber(String s) {
  final t = s.startsWith('-') ? s.substring(1) : s;
  if (t == '') return false;
  final dot = t.indexOf('.');
  if (dot >= 0) return _digits(t.substring(0, dot)) && _digits(t.substring(dot + 1));
  return _digits(t);
}

String _quote(String s, String d, int mode) {
  if (mode < 0 || mode > 2) throw invalid(null, '引用の番号が不正です', ComErrorCodes.badEnum);
  var need = s.contains(d) || s.contains('"') || s.contains('\r') || s.contains('\n');
  if (mode == 1) {
    need = true;
  } else if (mode == 2) {
    need = need || !(s == '' || _isPlainNumber(s));
  }
  return need ? '"${s.replaceAll('"', '""')}"' : s;
}

/// text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字。
List<List<String>> _parseRecords(String textStr, String dStr) {
  final text = textStr.runes.toList();
  final d = dStr.runes.first;
  final recs = <List<String>>[];
  var i = 0;
  final n = text.length;
  while (i < n) {
    final row = <String>[];
    while (true) {
      if (i < n && text[i] == 0x22) {
        i += 1;
        final buf = <int>[];
        while (true) {
          if (i >= n) throw parseError('引用符が閉じていません', null, CsvErrorCodes.unclosedQuote);
          final c = text[i];
          if (c == 0x22) {
            if (i + 1 < n && text[i + 1] == 0x22) {
              buf.add(0x22);
              i += 2;
              continue;
            }
            i += 1;
            break;
          }
          buf.add(c);
          i += 1;
        }
        row.add(fromCps(buf));
        if (i < n && text[i] != d && text[i] != 0x0D && text[i] != 0x0A) {
          throw parseError('閉じ引用符のあとに余計な文字があります', null, CsvErrorCodes.textAfterQuote);
        }
      } else {
        var j = i;
        while (j < n && text[j] != d && text[j] != 0x0D && text[j] != 0x0A) {
          j++;
        }
        row.add(fromCps(text.sublist(i, j)));
        i = j;
      }
      if (i < n && text[i] == d) {
        i += 1;
        if (i >= n) {
          row.add('');
          break;
        }
        continue;
      }
      break;
    }
    recs.add(row);
    if (recs.length > maxRecords) throw rangeError('行が多すぎます', CsvErrorCodes.tooManyRecords);
    if (i < n) {
      if (text[i] == 0x0D) {
        i += (i + 1 < n && text[i + 1] == 0x0A) ? 2 : 1;
      } else {
        i += 1;
      }
    }
  }
  return recs;
}

List<List<String>> _sheetParse(String text, int delim, bool bom) {
  final d = _delim(delim);
  var t = text;
  if (bom && t.startsWith(_bom)) t = t.substring(1);
  return _parseRecords(t, d);
}

/// 項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む。
abstract final class CsvLine {
  /// 項目を書く（区切り・`"`・CR・LF を含むときは `"` で囲み、中の `"` は 2 つにする）。
  static String quoteField(String s, int delim, int mode) {
    try {
      return _origQuoteField(s, delim, mode);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.lineQuoteField, [null, delim, mode]);
      rethrow;
    }
  }

  static String _origQuoteField(String s, int delim, int mode) => _quote(s, _delim(delim), mode);

  /// 表計算で式として実行されうる先頭（`= + - @` タブ CR）の前に `'` を付ける。[allowNumbers] なら `-12.5` のような数はそのまま。
  static String neutralizeFormula(String s, bool allowNumbers) {
    if (s != '' && '=+-@\t\r'.contains(s[0])) {
      if (allowNumbers && _isPlainNumber(s)) return s;
      return "'$s";
    }
    return s;
  }

  /// 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE。
  static List<List<String>> parseRecord(String text, int delim) {
    try {
      return _origParseRecord(text, delim);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.lineParseRecord, [text, delim]);
      rethrow;
    }
  }

  static List<List<String>> _origParseRecord(String text, int delim) {
    final d = _delim(delim);
    final recs = _parseRecords(text, d);
    if (recs.length != 1) throw parseError('1 件ではありません', null, CsvErrorCodes.notOneRecord);
    return recs;
  }

  /// 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）。
  static String formatRecord(List<List<String>> table, int delim, int mode) {
    try {
      return _origFormatRecord(table, delim, mode);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.lineFormatRecord, [table, delim, mode]);
      rethrow;
    }
  }

  static String _origFormatRecord(List<List<String>> table, int delim, int mode) {
    final d = _delim(delim);
    if (table.length != 1) throw invalid(null, '1 行ではありません', CsvErrorCodes.notOneRow);
    return table[0].map((c) => _quote(c, d, mode)).join(d);
  }
}

/// CSV 全体の読み書き。
abstract final class CsvSheet {
  /// CSV 全体 → 表。[bom] が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE。
  static List<List<String>> parse(String text, int delim, bool bom) {
    try {
      return _origParse(text, delim, bom);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.sheetParse, [null, delim]);
      rethrow;
    }
  }

  static List<List<String>> _origParse(String text, int delim, bool bom) => _sheetParse(text, delim, bom);

  /// 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）。
  static String format(List<List<String>> table, int delim, int newline, int mode, int flags) {
    try {
      return _origFormat(table, delim, newline, mode, flags);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.sheetFormat, [null, delim, newline, mode, flags]);
      rethrow;
    }
  }

  static String _origFormat(List<List<String>> table, int delim, int newline, int mode, int flags) {
    final d = _delim(delim);
    final nl = _newlines[newline];
    if (nl == null) throw invalid(null, '改行の番号が不正です', ComErrorCodes.badEnum);
    if (flags < 0 || flags > 3) throw invalid(null, 'flags が不正です', CsvErrorCodes.badFlags);
    var body = table.map((row) => row.map((c) => _quote(c, d, mode)).join(d)).join(nl);
    if (flags & 2 != 0 && table.isNotEmpty) body += nl;
    return (flags & 1 != 0 ? _bom : '') + body;
  }

  /// 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）。
  static int detectDelimiter(String textStr) {
    var t = textStr;
    if (t.startsWith(_bom)) t = t.substring(1);
    final text = t.runes.toList();
    final counts = {0: 0, 1: 0, 2: 0, 3: 0};
    var inq = false;
    var i = 0;
    while (i < text.length) {
      final c = text[i];
      if (c == 0x22) {
        if (inq && i + 1 < text.length && text[i + 1] == 0x22) {
          i += 2;
          continue;
        }
        inq = !inq;
      } else if (!inq) {
        if (c == 0x0D || c == 0x0A) {
          if (counts.values.any((v) => v != 0)) break;
        } else {
          for (final e in _delims.entries) {
            if (c == e.value.runes.first) counts[e.key] = counts[e.key]! + 1;
          }
        }
      }
      i += 1;
    }
    var best = 0, bc = counts[0]!;
    for (final k in const [1, 2, 3]) {
      if (counts[k]! > bc) {
        best = k;
        bc = counts[k]!;
      }
    }
    return best;
  }

  /// 件数（BOM は読み飛ばす）。
  static int recordCount(String text, int delim) {
    try {
      return _origRecordCount(text, delim);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.sheetRecordCount, [text, delim]);
      rethrow;
    }
  }

  static int _origRecordCount(String text, int delim) => _sheetParse(text, delim, true).length;

  /// 各行の項目の数。
  static List<int> columnCounts(String text, int delim) {
    try {
      return _origColumnCounts(text, delim);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.sheetColumnCounts, [null, delim]);
      rethrow;
    }
  }

  static List<int> _origColumnCounts(String text, int delim) => [for (final r in _sheetParse(text, delim, true)) r.length];

  /// 項目の数が違う最初の行（1 始まり）。全部同じなら 0。[expected] 0 は 1 行目に合わせる。負は !INVALID。
  static int checkColumns(String text, int delim, int expected) {
    try {
      return _origCheckColumns(text, delim, expected);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.sheetCheckColumns, [null, delim, expected]);
      rethrow;
    }
  }

  static int _origCheckColumns(String text, int delim, int expected) {
    if (expected < 0) throw invalid(null, '項目の数が負です', CsvErrorCodes.negativeColumnCount);
    final counts = columnCounts(text, delim);
    if (counts.isEmpty) return 0;
    final want = expected == 0 ? counts[0] : expected;
    for (var i = 1; i <= counts.length; i++) {
      if (counts[i - 1] != want) return i;
    }
    return 0;
  }

  /// [row] 行目（1 始まり）・[col] 列目の項目。範囲の外は null。row・col が 1 未満は !INVALID。
  static String? getCell(String text, int delim, int row, int col) {
    try {
      return _origGetCell(text, delim, row, col);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.sheetGetCell, [null, delim, row, col]);
      rethrow;
    }
  }

  static String? _origGetCell(String text, int delim, int row, int col) {
    if (row < 1 || col < 1) throw invalid(null, '行・列は 1 以上です', CsvErrorCodes.rowColTooSmall);
    final recs = _sheetParse(text, delim, true);
    if (row > recs.length || col > recs[row - 1].length) return null;
    return recs[row - 1][col - 1];
  }
}

// ---------------------------------------------------------------- Excel の列名・セル番地
int _colNum(List<int> letters) {
  var v = 0;
  for (final c in letters) {
    final u = (c >= 0x61 && c <= 0x7A) ? c - 0x20 : c;
    v = v * 26 + (u - 64);
    if (v > maxCol) throw rangeError('列が XFD を超えています', CsvErrorCodes.columnBeyondXfd);
  }
  return v;
}

bool _isAlpha(int c) => (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A);

bool _isLetters(List<int> s) => s.isNotEmpty && s.every(_isAlpha);

String _colName(int n0) {
  var n = n0;
  if (n < 1) throw invalid(null, '列番号は 1 以上です', CsvErrorCodes.columnNumberTooSmall);
  if (n > maxCol) throw rangeError('列番号が 16384 を超えています', CsvErrorCodes.columnBeyondXfd);
  final out = <int>[];
  while (n > 0) {
    final r = (n - 1) % 26;
    n = (n - 1) ~/ 26;
    out.add(65 + r);
  }
  return String.fromCharCodes(out.reversed);
}

(int, int) _parseRef(String text) {
  final s = text.runes.toList();
  var i = 0;
  if (s.isNotEmpty && s[0] == 0x24) i = 1;
  var j = i;
  while (j < s.length && _isAlpha(s[j])) {
    j++;
  }
  final letters = s.sublist(i, j);
  if (letters.isEmpty) throw invalid(null, '列の英字がありません', CsvErrorCodes.badColumnName);
  if (j < s.length && s[j] == 0x24) j += 1;
  final digits = s.sublist(j);
  if (digits.isEmpty || !digits.every((c) => c >= 0x30 && c <= 0x39) || digits[0] == 0x30) {
    throw invalid(null, '行番号が不正です', CsvErrorCodes.badRowNumber);
  }
  final col = _colNum(letters);
  if (digits.length > 7 || int.parse(fromCps(digits)) > maxRow) throw rangeError('行が 1048576 を超えています', CsvErrorCodes.rowBeyondLimit);
  return (col, int.parse(fromCps(digits)));
}

/// Excel の列名（A〜XFD）・セル番地（`B2`・`$B$2`）・範囲（`A1:C3`）。
abstract final class CsvCell {
  /// 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE。
  static int columnToNumber(String letters) {
    try {
      return _origColumnToNumber(letters);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.cellColumnToNumber, [letters]);
      rethrow;
    }
  }

  static int _origColumnToNumber(String letters) {
    final r = letters.runes.toList();
    if (!_isLetters(r)) throw invalid(null, '列名ではありません', CsvErrorCodes.badColumnName);
    return _colNum(r);
  }

  /// 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE。
  static String numberToColumn(int n) {
    try {
      return _origNumberToColumn(n);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.cellNumberToColumn, [n]);
      rethrow;
    }
  }

  static String _origNumberToColumn(int n) => _colName(n);

  /// セル番地（`B2`・`$B$2`・`$B2`・`B$2`）→ [列番号, 行番号]。
  static List<int> parseRef(String ref) {
    try {
      return _origParseRef(ref);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.cellParseRef, [ref]);
      rethrow;
    }
  }

  static List<int> _origParseRef(String ref) {
    final (c, r) = _parseRef(ref);
    return [c, r];
  }

  /// 列番号・行番号 → セル番地。absolute 0 `B2`・1 `$B$2`・2 `$B2`・3 `B$2`。
  static String formatRef(int col, int row, int absolute) {
    try {
      return _origFormatRef(col, row, absolute);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.cellFormatRef, [col, row, absolute]);
      rethrow;
    }
  }

  static String _origFormatRef(int col, int row, int absolute) {
    if (absolute < 0 || absolute > 3) throw invalid(null, '絶対参照の番号が不正です', ComErrorCodes.badEnum);
    final name = _colName(col);
    if (row < 1) throw invalid(null, '行番号は 1 以上です', CsvErrorCodes.badRowNumber);
    if (row > maxRow) throw rangeError('行が 1048576 を超えています', CsvErrorCodes.rowBeyondLimit);
    final ca = (absolute == 1 || absolute == 2) ? r'$' : '';
    final ra = (absolute == 1 || absolute == 3) ? r'$' : '';
    return '$ca$name$ra$row';
  }

  /// 範囲（`A1:C3`・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]。
  static List<int> parseRange(String ref) {
    try {
      return _origParseRange(ref);
    } catch (lookErr) {
      lookAt(lookErr, CsvErrorLook.cellParseRange, [ref]);
      rethrow;
    }
  }

  static List<int> _origParseRange(String ref) {
    if (':'.allMatches(ref).length > 1 || ref.split(':').length > 2) throw invalid(null, '範囲の書き方が不正です', CsvErrorCodes.badRange);
    String a, b;
    if (ref.contains(':')) {
      final p = ref.split(':');
      a = p[0];
      b = p[1];
    } else {
      a = b = ref;
    }
    final (c1, r1) = _parseRef(a);
    final (c2, r2) = _parseRef(b);
    return [c1 < c2 ? c1 : c2, r1 < r2 ? r1 : r2, c1 > c2 ? c1 : c2, r1 > r2 ? r1 : r2];
  }
}
