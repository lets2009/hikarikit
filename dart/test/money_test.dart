import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'vectors.dart';

/// 成功なら結果の文字列、HikariKitMoneyException なら "!INVALID"
String run(Object Function() f) {
  try {
    return f().toString();
  } on HikariKitMoneyException {
    return '!INVALID';
  }
}

void main() {
  test('端数処理', () {
    final f = Failures();
    for (final r in readTsv('money_round.tsv')) {
      for (var m = 0; m < 4; m++) {
        final mode = Rounding.ofCode(m);
        f.check(r[2 + m], run(() => Tax.round(int.parse(r[0]), int.parse(r[1]), mode)),
            'round ${r[0]}/${r[1]} $mode');
      }
    }
    f.verify();
  });

  test('外税', () {
    final f = Failures();
    for (final r in readTsv('money_tax.tsv')) {
      for (var m = 0; m < 4; m++) {
        final mode = Rounding.ofCode(m);
        final net = int.parse(r[0]);
        final rate = int.parse(r[1]);
        f.check(r[2 + m], run(() => Tax.taxOfNet(net, rate, mode)), 'tax $net $rate% $mode');
        if (!r[2 + m].startsWith('!')) {
          f.check('${net + int.parse(r[2 + m])}', run(() => Tax.grossOfNet(net, rate, mode)), 'gross $net');
        }
      }
    }
    f.verify();
  });

  test('内税', () {
    final f = Failures();
    for (final r in readTsv('money_tax_included.tsv')) {
      for (var m = 0; m < 4; m++) {
        final mode = Rounding.ofCode(m);
        final gross = int.parse(r[0]);
        final rate = int.parse(r[1]);
        f.check(r[2 + m], run(() => Tax.taxInGross(gross, rate, mode)), 'taxIn $gross $rate% $mode');
        if (!r[2 + m].startsWith('!')) {
          f.check('${gross - int.parse(r[2 + m])}', run(() => Tax.netOfGross(gross, rate, mode)), 'net $gross');
        }
      }
    }
    f.verify();
  });

  test('インボイス', () {
    final f = Failures();
    for (final r in readTsv('money_invoice.tsv')) {
      final lines = <InvoiceLine>[];
      for (final p in r[0].split(';')) {
        if (p.isNotEmpty) {
          final x = p.split(':');
          lines.add(InvoiceLine(int.parse(x[0]), int.parse(x[1])));
        }
      }
      final inclusive = r[1] == '1';
      final mode = Rounding.ofCode(int.parse(r[2]));
      f.check(r[3], run(() {
        return Tax.invoice(lines, inclusive, mode)
            .map((t) => '${t.rate}:${t.net}:${t.tax}:${t.gross}')
            .join(';');
      }), 'invoice [${r[0]}] inclusive=${r[1]} mode=${r[2]}');
    }
    f.verify();
  });

  test('漢数字と大字', () {
    final f = Failures();
    for (final r in readTsv('money_kanji.tsv')) {
      final n = int.parse(r[0]);
      f.check(r[1], run(() => KanjiNumbers.toKanji(n)), 'kanji $n');
      f.check(r[2], run(() => KanjiNumbers.toDaiji(n)), 'daiji $n');
      f.check(r[3], run(() => KanjiNumbers.receiptAmount(n)), 'receipt $n');
      // BigInt 版も同じ結果
      final b = BigInt.parse(r[0]);
      f.check(r[1], run(() => KanjiNumbers.toKanjiBig(b)), 'kanjiBig $n');
      f.check(r[3], run(() => KanjiNumbers.receiptAmountBig(b)), 'receiptBig $n');
    }
    for (final r in readTsv('money_commas.tsv')) {
      f.check(r[1], run(() => KanjiNumbers.withCommas(int.parse(r[0]))), 'commas ${r[0]}');
      if (r[1] != '!INVALID') {
        f.check(r[1], KanjiNumbers.withCommasBig(BigInt.parse(r[0])), 'commasBig ${r[0]}');
      }
    }
    f.verify();
  });

  test('その他', () {
    expect(() => Rounding.ofCode(4), throwsA(isA<HikariKitMoneyException>()));
    expect(() => Tax.round(1, 0, Rounding.down), throwsA(isA<HikariKitMoneyException>()));
    expect(Tax.round(-3, 2, Rounding.halfUp), -2);
    // 明細の合計が 2^53 を超えても、BigInt で足すので 1,000 兆円以上として正しく弾かれる
    final huge = List.generate(11, (_) => const InvoiceLine(10, 999999999999999));
    expect(() => Tax.invoice(huge, false, Rounding.down), throwsA(isA<HikariKitMoneyException>()));
    final many = List.generate(9, (_) => const InvoiceLine(10, 99999999999999));
    final t = Tax.invoice(many, false, Rounding.down).single;
    expect(t.net, 899999999999991);
    expect(t.tax, 89999999999999);
  });
}
