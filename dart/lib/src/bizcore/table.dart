// 表（行 × 文字列の列）・一覧の引数の確かめと、文字の小さな部品。
import 'errors.dart';

/// 表の各行の列の数が [ncols]（受ける数の集まり）でなければ、表の形の誤り（実行役では !PROTOCOL）。
/// 行を上から順に確かめる。rows を返す。
List<List<String>> needColumns(List<List<String>> rows, Object ncols) {
  final ok = ncols is int ? <int>[ncols] : (ncols as Iterable<int>).toList();
  for (final r in rows) {
    if (!ok.contains(r.length)) {
      throw shapeError('表の列の数が ${ok.join('・')} ではありません');
    }
  }
  return rows;
}

/// 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（Unicode の正規化 NFKC は使わない）。
String fullwidthAsciiToHalf(String s) {
  final out = StringBuffer();
  for (final o in s.runes) {
    if (o >= 0xFF01 && o <= 0xFF5E) {
      out.writeCharCode(o - 0xFEE0);
    } else if (o == 0x3000) {
      out.write(' ');
    } else {
      out.writeCharCode(o);
    }
  }
  return out.toString();
}

/// 文字列をコードポイントの並びにする（Python の str の添え字・長さと同じ数え方）
List<int> cps(String s) => s.runes.toList();

/// コードポイントの並びを文字列にする
String fromCps(Iterable<int> r) => String.fromCharCodes(r);
