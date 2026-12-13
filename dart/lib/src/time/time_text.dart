// 時刻モジュールの読み取りの関数が使う小さな部品（内部用）。
import '../bizcore/table.dart';

/// 人が書いた文字を読む前の整形：全角英数を半角にして、前後の空白（半角の空白・タブ・CR・LF）を取る（NFKC は使わない）。
String readText(String text) {
  final s = fullwidthAsciiToHalf(text);
  var a = 0, b = s.length;
  bool ws(int c) => c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A;
  while (a < b && ws(s.codeUnitAt(a))) {
    a++;
  }
  while (b > a && ws(s.codeUnitAt(b - 1))) {
    b--;
  }
  return s.substring(a, b);
}

/// 0 埋めの 2 桁
String z2(int v) => v.toString().padLeft(2, '0');
