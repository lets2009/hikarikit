import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'vectors.dart';

/// 成功なら結果、HikariKitTextException なら "!INVALID@位置"
String run(String Function() f) {
  try {
    return f();
  } on HikariKitTextException catch (e) {
    return '!INVALID@${e.index}';
  }
}

String hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).toUpperCase().padLeft(2, '0')).join();

void main() {
  test('全角から半角', () {
    final f = Failures();
    for (final r in readTsv('text_hankaku.tsv')) {
      f.check(r[2], Kana.toHankaku(r[0], int.parse(r[1])), 'hankaku [${r[0]}] flags=${r[1]}');
    }
    f.verify();
  });

  test('半角から全角', () {
    final f = Failures();
    for (final r in readTsv('text_zenkaku.tsv')) {
      f.check(r[2], Kana.toZenkaku(r[0], int.parse(r[1])), 'zenkaku [${r[0]}] flags=${r[1]}');
    }
    f.verify();
  });

  test('ひらがなとカタカナ', () {
    final f = Failures();
    for (final r in readTsv('text_kana.tsv')) {
      f.check(r[1], Kana.hiraganaToKatakana(r[0]), 'hira→kata [${r[0]}]');
      f.check(r[2], Kana.katakanaToHiragana(r[0]), 'kata→hira [${r[0]}]');
    }
    f.verify();
  });

  test('全銀カナ', () {
    final f = Failures();
    for (final r in readTsv('text_zengin.tsv')) {
      final ext = r[1] == '1';
      f.check(r[2], run(() => Zengin.toZengin(r[0], ext: ext)), 'zengin [${r[0]}] ext=${r[1]}');
      f.check(r[3], run(() => hex(Zengin.toZenginBytes(r[0], ext: ext))), 'zenginBytes [${r[0]}]');
    }
    f.verify();
  });

  test('口座名義の略語', () {
    final f = Failures();
    for (final r in readTsv('text_zengin_name.tsv')) {
      final ext = r[1] == '1';
      f.check(r[2], run(() => Zengin.accountName(r[0], ext: ext)), 'accountName [${r[0]}] ext=${r[1]}');
    }
    f.verify();
  });

  test('CP932', () {
    final f = Failures();
    for (final r in readTsv('text_cp932.tsv')) {
      f.check(r[1], '${Cp932.findNonCp932(r[0])}', 'find [${r[0]}]');
      f.check(r[2], Cp932.toCp932Safe(r[0]), 'safe [${r[0]}]');
      f.check(r[3], '${Cp932.findNonCp932(Cp932.toCp932Safe(r[0]))}', 'safe→find [${r[0]}]');
      f.check('${r[1] == '-1'}', '${Cp932.isCp932(r[0])}', 'is [${r[0]}]');
    }
    f.verify();
  });

  test('CP932 の表の見本（Java 版の MS932 照合で確かめた値）', () {
    expect(Cp932.isCp932Char(0x3042), isTrue); // あ
    expect(Cp932.isCp932Char(0x9AD9), isTrue); // 髙
    expect(Cp932.isCp932Char(0x301C), isFalse); // 〜
    expect(Cp932.isCp932Char(0x2212), isFalse); // −
    expect(Cp932.isCp932Char(0xFF5E), isTrue); // ～
    expect(Cp932.isCp932Char(0xD800), isFalse);
    expect(Cp932.isCp932Char(0x10000), isFalse);
    expect(Cp932.isCp932Char(-1), isFalse);
  });

  test('その他', () {
    // タブは TSV に書けないのでここで
    expect(
        () => Zengin.toZengin('ﾔﾏﾀﾞ \tﾀﾛｳ'),
        throwsA(isA<HikariKitTextException>().having((e) => e.index, 'index', 5)));
    // サロゲートペアを壊さない・位置はコードポイントで数える
    expect(Kana.toHankaku('𠮷ＡＢＣ', Kana.all), '𠮷ABC');
    expect(
        () => Zengin.toZengin('ヤマ𠮷'),
        throwsA(isA<HikariKitTextException>().having((e) => e.index, 'index', 2)));
    expect(Cp932.findNonCp932('あい𠮷う'), 2);
    // 略語表
    expect(Zengin.findAbbreviation('株式会社')!.kana, 'ｶ');
    expect(Zengin.findAbbreviation('生命保険')!.category, ZenginCategory.business);
    expect(Zengin.findAbbreviation('株式'), isNull);
    expect(Zengin.abbreviations.length, 64);
    // 全銀の結果は必ず 1 バイト文字（0x20〜0x7E か 0xA1〜0xDF）
    final b = Zengin.toZenginBytes('ヤマダ￥タロウ', ext: true);
    expect(b.every((x) => (x >= 0x20 && x < 0x7F) || (x >= 0xA1 && x <= 0xDF)), isTrue);
    expect(Kana.toZenkaku('', Kana.all), '');
  });
}
