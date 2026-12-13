// 共通部品（bizcore）のテスト: 端数処理・muldiv・整数と小数の読み取り・spec・表の形。
import 'package:hikarikit/src/bizcore/bizcore.dart';
import 'package:test/test.dart';

String code(void Function() f) {
  try {
    f();
  } on HikariKitError catch (e) {
    return e.code;
  }
  return 'OK';
}

void main() {
  test('端数処理は 0 を中心に対称', () {
    // (n, d) → 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型・4 五捨六入
    final cases = <(int, int), List<int>>{
      (5, 2): [2, 3, 3, 2, 2],
      (7, 2): [3, 4, 4, 4, 3],
      (-5, 2): [-2, -3, -3, -2, -2],
      (-7, 3): [-2, -2, -3, -2, -2],
      (6, 3): [2, 2, 2, 2, 2],
      (0, 7): [0, 0, 0, 0, 0],
    };
    cases.forEach((k, want) {
      expect([for (var m = 0; m < 5; m++) roundDiv(k.$1, k.$2, m)], want, reason: '$k');
    });
  });

  test('番号の誤りと割る数', () {
    expect(code(() => roundDiv(1, 2, 5)), '!INVALID');
    expect(code(() => roundDiv(1, 0, 0)), '!INVALID');
  });

  test('muldiv は答えが入れば返す', () {
    final big = tenPow(18);
    expect(muldiv(big, big, big, 0), big); // 途中は 10^36
    expect(muldiv(int64Max, 3, 3, 0), int64Max);
    expect(code(() => muldiv(int64Max ~/ 2 + 1, 4, 2, 0)), '!RANGE');
    expect(muldiv(-5, 3, 5, 1), -3);
    expect(muldiv(1000, 1, 3, 2), 334);
  });

  test('整数は ASCII だけ', () {
    expect(parseAsciiInt('-12'), -12);
    for (final bad in ['+1', ' 1', '１', '1_0', '', '-', '1' * 19]) {
      expect(code(() => parseAsciiInt(bad, where: 'x')), '!INVALID@x', reason: bad);
    }
    expect(code(() => parseAsciiInt('11', hi: 10, where: 'x', rangeIsError: true)), '!RANGE');
  });

  test('小数', () {
    expect(parseDecimal('1.5', 3), 1500);
    expect(parseDecimal('-0.05', 3, allowNeg: true), -50);
    for (final bad in ['.5', '5.', '1e3', '１.5', '-1']) {
      expect(code(() => parseDecimal(bad, 3)), '!INVALID', reason: bad);
    }
    expect(code(() => parseDecimal('1.2345', 3)), '!INVALID');
    expect(formatDecimal(-150, 2), '-1.50');
    expect(formatDecimal(150, 2, true), '1.5');
    expect(formatDecimal(200, 2, true), '2');
    expect(formatDecimal(0, 2), '0.00');
  });

  test('spec', () {
    expect(parseSpec('a=1;;b=;', {'a', 'b'}), {'a': '1', 'b': ''});
    expect(code(() => parseSpec('a', {'a'})), '!INVALID@spec');
    expect(code(() => parseSpec('=1', {'a'})), '!INVALID@spec');
    expect(code(() => parseSpec('c=1', {'a'})), '!INVALID@c');
    expect(code(() => parseSpec('a=1;a=2', {'a'})), '!INVALID@a');
    expect(code(() => parseSpec('', {'a'}, ['a'])), '!INVALID@a');
    expect(code(() => specInt({'a': ' 1'}, 'a')), '!INVALID@a');
    expect(specInt({}, 'a', defaultValue: 5), 5);
  });

  test('表の形と全角', () {
    expect(needColumns([['1', '2']], 2), [['1', '2']]);
    try {
      needColumns([['1']], 2);
      fail('例外が出ませんでした');
    } on HikariKitError catch (e) {
      expect(e.kind, ErrorKind.protocol);
    }
    expect(fullwidthAsciiToHalf('ＡＢ　１２'), 'AB 12');
  });
}
