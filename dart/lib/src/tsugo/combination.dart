import 'hikarikit_tsugo_exception.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

/// 合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。
///
/// 金額は 10^15 以下なので 53 ビットに収まる。合計は、目標＋許容を大きく超えたら打ち切りの値にそろえて、
/// 件数が多くても 53 ビットを超えないようにしている（結果は変わらない）。
class Combination {
  Combination._(); // インスタンスを作らせないための private コンストラクタ // coverage:ignore-line

  static const int _amountMax = 1000000000000000;
  static const int _cap = 4000000000000000;
  static final RegExp _max = RegExp(r'^[1-9][0-9]{0,2}$');
  static final RegExp _tol = RegExp(r'^(0|[1-9][0-9]{0,14})$');
  static final RegExp _limit = RegExp(r'^[1-9][0-9]{0,11}$');

  /// [amounts]（金額の並び）から、合計が [target]（± 許容）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
  /// 見つからなければ空。spec が不正、金額が 0〜10^15 の外のときは [HikariKitTsugoException]。
  static List<int> find(List<int> amounts, int target, [String spec = '']) {
    try {
      return _origFind(amounts, target, spec);
    } catch (lookErr) {
      lookAt(lookErr, TsugoErrorLook.combinationFind, [amounts, target, spec]);
      rethrow;
    }
  }

  static List<int> _origFind(List<int> amounts, int target, [String spec = '']) {
    var mx = 5;
    var tol = 0;
    var limit = 1000000;
    if (spec.isNotEmpty) {
      var seenMax = false, seenTol = false, seenLimit = false;
      for (final part in spec.split(';')) {
        final i = part.indexOf('=');
        if (i < 0) throw HikariKitTsugoException('spec は 名前=値 を ; でつなぐ', TsugoErrorCodes.specSyntax);
        final name = part.substring(0, i);
        final v = part.substring(i + 1);
        if (name == 'max' && !seenMax && _max.hasMatch(v)) {
          seenMax = true;
          mx = int.parse(v);
        } else if (name == 'tol' && !seenTol && _tol.hasMatch(v)) {
          seenTol = true;
          tol = int.parse(v);
        } else if (name == 'limit' && !seenLimit && _limit.hasMatch(v)) {
          seenLimit = true;
          limit = int.parse(v);
        } else {
          throw HikariKitTsugoException('spec が不正です: $part', TsugoErrorCodes.badFindSpec);
        }
      }
      if (mx > 100) throw HikariKitTsugoException('max は 1〜100', TsugoErrorCodes.maxTooLarge);
    }
    if (target < 0 || target > _amountMax) throw HikariKitTsugoException('金額は 0〜10^15', TsugoErrorCodes.amountOutOfRange);
    for (final a in amounts) {
      if (a < 0 || a > _amountMax) throw HikariKitTsugoException('金額は 0〜10^15', TsugoErrorCodes.amountOutOfRange);
    }
    final n = amounts.length;
    var examined = 0;
    final upper = mx < n ? mx : n;
    for (var k = 1; k <= upper; k++) {
      final idx = List<int>.generate(k, (i) => i);
      while (true) {
        examined++;
        var total = 0;
        for (final i in idx) {
          total += amounts[i];
          if (total > _cap) total = _cap;
        }
        if ((total - target).abs() <= tol) return [for (final i in idx) i + 1];
        if (examined >= limit) return <int>[];
        var p = k - 1;
        while (p >= 0 && idx[p] == n - k + p) {
          p--;
        }
        if (p < 0) break;
        idx[p]++;
        for (var q = p + 1; q < k; q++) {
          idx[q] = idx[q - 1] + 1;
        }
      }
    }
    return <int>[];
  }
}
