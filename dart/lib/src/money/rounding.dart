import 'hikarikit_money_exception.dart';
import '../com_error_codes.dart';

/// 端数処理の方法。[code] は C 版・COBOL 版などと同じ数値
enum Rounding {
  /// 切り捨て（0 に近いほうへ。-1.5 → -1）
  down,

  /// 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
  halfUp,

  /// 切り上げ（0 から遠いほうへ。-1.2 → -2）
  up,

  /// 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
  halfEven;

  /// 数値の番号（0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型）
  int get code => index;

  /// 番号から端数処理を得る。範囲外は [HikariKitMoneyException]
  static Rounding ofCode(int code) {
    if (code < 0 || code >= Rounding.values.length) {
      throw HikariKitMoneyException('端数処理の番号が不正です: $code', ComErrorCodes.badEnum);
    }
    return Rounding.values[code];
  }
}
