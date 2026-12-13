import 'ymd.dart';

/// 元号
enum Era {
  /// 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）
  meiji('明治', 'M', 1868, 1, 25),

  /// 大正
  taisho('大正', 'T', 1912, 7, 30),

  /// 昭和
  showa('昭和', 'S', 1926, 12, 25),

  /// 平成
  heisei('平成', 'H', 1989, 1, 8),

  /// 令和
  reiwa('令和', 'R', 2019, 5, 1);

  /// "令和"
  final String kanji;

  /// "R"（英字 1 文字）
  final String letter;

  final int _y;
  final int _m;
  final int _d;

  const Era(this.kanji, this.letter, this._y, this._m, this._d);

  /// 元号の始まりの日
  Ymd get start => Ymd(_y, _m, _d);

  /// 元号の始まりの年（西暦）
  int get startYear => _y;

  /// 元号番号（明治=1 … 令和=5）
  int get code => index + 1;
}
