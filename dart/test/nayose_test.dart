import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'vectors.dart';

/// 成功なら結果、HikariKitNayoseException なら "!INVALID"
String run(String Function() f) {
  try {
    return f();
  } on HikariKitNayoseException {
    return '!INVALID';
  }
}

/// 見出し・コメント以外の行を、末尾の空の列も残して読む（空行は除く）
List<List<String>> rows(String name) =>
    readTsv(name).where((r) => !(r.length == 1 && r[0].isEmpty)).toList();

void main() {
  test('定数', () {
    expect(Nayose.standard, 63);
    expect(Nayose.loose, 255);
    expect(
        Nayose.width |
            Nayose.compat |
            Nayose.kanji |
            Nayose.space |
            Nayose.letterCase |
            Nayose.hyphen,
        Nayose.standard);
    expect(Nayose.standard | Nayose.symbol | Nayose.kanaLoose, Nayose.loose);
  });

  test('テキストのそろえ（nayose_text・nayose_text_table）', () {
    final f = Failures();
    var n = 0;
    for (final file in ['nayose_text.tsv', 'nayose_text_table.tsv']) {
      for (final r in rows(file)) {
        n++;
        f.check(r[2], run(() => Nayose.normalizeText(r[0], int.parse(r[1]))),
            '$file [${r[0]}] flags=${r[1]}');
      }
    }
    expect(n, greaterThan(2000));
    f.verify();
  });

  test('標準の漢字', () {
    final f = Failures();
    final list = rows('nayose_kanji.tsv');
    for (final r in list) {
      f.check(r[1], Nayose.standardKanji(r[0]), 'kanji [${r[0]}]');
    }
    expect(list, isNotEmpty);
    f.verify();
  });

  test('会社名', () {
    final f = Failures();
    final list = rows('nayose_company.tsv');
    for (final r in list) {
      f.check(
          r[3],
          run(() =>
              Nayose.normalizeCompany(r[0], int.parse(r[1]), int.parse(r[2]))),
          'company [${r[0]}] flags=${r[1]} mode=${r[2]}');
    }
    expect(list, isNotEmpty);
    f.verify();
  });

  test('法人格の分解', () {
    final f = Failures();
    final list = rows('nayose_company_parts.tsv');
    for (final r in list) {
      final p = Nayose.companyParts(r[0]);
      f.check('${r[1]}\t${r[2]}\t${r[3]}',
          '${p.type}\t${p.position}\t${p.body}', 'parts [${r[0]}]');
    }
    expect(list, isNotEmpty);
    f.verify();
  });

  test('氏名', () {
    final f = Failures();
    final list = rows('nayose_person.tsv');
    for (final r in list) {
      f.check(r[2], run(() => Nayose.normalizePerson(r[0], int.parse(r[1]))),
          'person [${r[0]}] flags=${r[1]}');
    }
    expect(list, isNotEmpty);
    f.verify();
  });

  test('読みのカナ', () {
    final f = Failures();
    final list = rows('nayose_kana.tsv');
    for (final r in list) {
      f.check(r[2], run(() => Nayose.normalizeKana(r[0], int.parse(r[1]))),
          'kana [${r[0]}] flags=${r[1]}');
    }
    expect(list, isNotEmpty);
    f.verify();
  });

  test('住所', () {
    final f = Failures();
    final list = rows('nayose_address.tsv');
    for (final r in list) {
      f.check(r[2], run(() => Nayose.normalizeAddress(r[0], int.parse(r[1]))),
          'address [${r[0]}] flags=${r[1]}');
    }
    expect(list, isNotEmpty);
    f.verify();
  });

  test('範囲外は例外', () {
    expect(() => Nayose.normalizeText('a', 256),
        throwsA(isA<HikariKitNayoseException>()));
    expect(() => Nayose.normalizeText('a', -1),
        throwsA(isA<HikariKitNayoseException>()));
    expect(() => Nayose.normalizeCompany('a', 0, 3),
        throwsA(isA<HikariKitNayoseException>()));
    expect(() => Nayose.normalizePerson('a', 256),
        throwsA(isA<HikariKitNayoseException>()));
    expect(() => Nayose.normalizeKana('a', 256),
        throwsA(isA<HikariKitNayoseException>()));
    expect(() => Nayose.normalizeAddress('a', 256),
        throwsA(isA<HikariKitNayoseException>()));
  });

  test('サロゲートペアは 1 文字', () {
    expect(Nayose.normalizeText('𠮷野ｶﾞ家', Nayose.width), '𠮷野ガ家');
    expect(Nayose.normalizeText('𠮷野家', Nayose.standard), '吉野家');
    expect(Nayose.normalizeText('', Nayose.loose), '');
  });
}
