// 実行役（runner/runner.dart）が呼ぶ「金額」モジュールの関数の表。公開 API の一部ではない。
import 'kanji_numbers.dart';
import 'rounding.dart';
import 'tax.dart';
import 'hikarikit_money_exception.dart';
import 'error_codes.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitMoneyException catch (e) {
          throw ('!INVALID', e.message);
        }
      }
    );

int _i(Object? o) => o as int;

Rounding _m(Object? o) => Rounding.ofCode(o as int);

final RegExp _cellRe = RegExp(r'^-?[0-9]+$');

/// 表の欄の整数: 引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ !INVALID
int _cell(String v) {
  final n = _cellRe.hasMatch(v) ? int.tryParse(v) : null;
  if (n == null) throw ('!INVALID', '[${MoneyErrorCodes.cellNotInteger}] 税率・金額が整数ではありません: $v');
  return n;
}

List<List<Object>> _invoice(List<Object?> a) {
  final md = _m(a[2]); // 列挙の番号が先
  final lines = <InvoiceLine>[];
  for (final r in a[0] as List<List<String>>) {
    // 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
    if (r.length != 2) throw ('!PROTOCOL', '行は 税率|金額 の 2 列です');
    lines.add(InvoiceLine(_cell(r[0]), _cell(r[1])));
  }
  return [
    for (final t in Tax.invoice(lines, a[1] as bool, md)) [t.rate, t.net, t.tax, t.gross]
  ];
}

Map<String, _F> moneyFunctions() => {
      'money.tax.round': _f('long long enum', 'long', (a) => Tax.round(_i(a[0]), _i(a[1]), _m(a[2]))),
      'money.tax.tax_of_net': _f('long int enum', 'long', (a) => Tax.taxOfNet(_i(a[0]), _i(a[1]), _m(a[2]))),
      'money.tax.gross_of_net': _f('long int enum', 'long', (a) => Tax.grossOfNet(_i(a[0]), _i(a[1]), _m(a[2]))),
      'money.tax.tax_in_gross': _f('long int enum', 'long', (a) => Tax.taxInGross(_i(a[0]), _i(a[1]), _m(a[2]))),
      'money.tax.net_of_gross': _f('long int enum', 'long', (a) => Tax.netOfGross(_i(a[0]), _i(a[1]), _m(a[2]))),
      'money.tax.invoice': _f('table bool enum', 'table', _invoice),
      'money.kanji_numbers.to_kanji': _f('long', 'string', (a) => KanjiNumbers.toKanji(_i(a[0]))),
      'money.kanji_numbers.to_daiji': _f('long', 'string', (a) => KanjiNumbers.toDaiji(_i(a[0]))),
      'money.kanji_numbers.receipt_amount': _f('long', 'string', (a) => KanjiNumbers.receiptAmount(_i(a[0]))),
      'money.kanji_numbers.with_commas': _f('long', 'string', (a) => KanjiNumbers.withCommas(_i(a[0]))),
    };
