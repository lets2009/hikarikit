import 'package:hikarikit/hikarikit.dart';
import 'package:test/test.dart';

import 'vectors.dart';

bool valid(String kind, String s) {
  switch (kind) {
    case 'mynumber':
      return CheckDigits.isValidMyNumber(s);
    case 'corporate':
      return CheckDigits.isValidCorporateNumber(s);
    case 'invoice':
      return CheckDigits.isValidInvoiceNumber(s);
    case 'gtin':
      return CheckDigits.isValidGtin(s);
    case 'luhn':
      return CheckDigits.isValidLuhn(s);
  }
  throw ArgumentError(kind);
}

/// 成功なら結果、HikariKitNumberException なら "!INVALID"
String run(Object Function() f) {
  try {
    return '${f()}';
  } on HikariKitNumberException {
    return '!INVALID';
  }
}

String b(bool v) => v ? '1' : '0';

void main() {
  test('番号の検査', () {
    final f = Failures();
    for (final r in readTsv('number_valid.tsv')) {
      f.check(r[2], b(valid(r[0], r[1])), '${r[0]} [${r[1]}]');
    }
    f.verify();
  });

  test('検査用数字の計算', () {
    final f = Failures();
    for (final r in readTsv('number_check.tsv')) {
      final got = run(() {
        switch (r[0]) {
          case 'mynumber':
            return CheckDigits.myNumberCheckDigit(r[1]);
          case 'corporate':
            return CheckDigits.corporateNumberCheckDigit(r[1]);
          case 'gtin':
            return CheckDigits.gtinCheckDigit(r[1]);
          case 'luhn':
            return CheckDigits.luhnCheckDigit(r[1]);
        }
        throw ArgumentError(r[0]);
      });
      f.check(r[2], got, '${r[0]} [${r[1]}]');
    }
    f.verify();
  });

  test('正規化', () {
    final f = Failures();
    for (final r in readTsv('number_normalize.tsv')) {
      f.check(r[1], CheckDigits.normalize(r[0])!, '[${r[0]}]');
    }
    f.verify();
  });

  test('電話番号', () {
    final f = Failures();
    var n = 0;
    for (final r in readTsv('number_phone.tsv')) {
      f.check(r[1], run(() => PhoneNumbers.formatPhone(r[0])), '[${r[0]}]');
      if (PhoneNumbers.isValidPhone(r[0]) == r[1].startsWith('!')) {
        f.list.add('isValidPhone [${r[0]}]');
      }
      n++;
    }
    expect(n > 400, isTrue);
    f.verify();
  });

  test('郵便番号', () {
    final f = Failures();
    for (final r in readTsv('number_postal.tsv')) {
      f.check(r[1], run(() => PhoneNumbers.formatPostalCode(r[0])), '[${r[0]}]');
    }
    f.verify();
  });

  test('null は偽', () {
    expect(
        CheckDigits.isValidMyNumber(null) ||
            CheckDigits.isValidCorporateNumber(null) ||
            CheckDigits.isValidInvoiceNumber(null) ||
            CheckDigits.isValidGtin(null) ||
            CheckDigits.isValidLuhn(null),
        isFalse);
    expect(CheckDigits.normalize(null), isNull);
    expect(PhoneNumbers.isValidPhone(null), isFalse);
    expect(CheckDigits.isValidInvoiceNumber(CheckDigits.normalize('Ｔ７０００－０１２０－５０００２')), isTrue);
  });

  group('PublicCodes', () {
    test('地方公共団体コード', () {
      final f = Failures();
      var n = 0;
      for (final r in readTsv('code_lg.tsv')) {
        f.check(r[1], b(PublicCodes.isValidLocalGovernmentCode(r[0])), 'lg [${r[0]}]');
        n++;
      }
      for (final r in readTsv('code_lg_check.tsv')) {
        f.check(r[1], run(() => PublicCodes.localGovernmentCodeCheckDigit(r[0])), 'lg cd [${r[0]}]');
      }
      expect(n > 1900, isTrue);
      f.verify();
    });

    test('学校コード', () {
      final f = Failures();
      for (final r in readTsv('code_school.tsv')) {
        f.check(r[1], b(PublicCodes.isValidSchoolCode(r[0])), 'school strict [${r[0]}]');
        f.check(r[2], b(PublicCodes.isValidSchoolCode(r[0], lenient: true)), 'school lenient [${r[0]}]');
      }
      for (final r in readTsv('code_school_check.tsv')) {
        f.check(r[1], run(() => PublicCodes.schoolCodeCheckDigit(r[0])), 'school cd [${r[0]}]');
      }
      f.verify();
    });

    test('保険者番号と都道府県', () {
      final f = Failures();
      for (final r in readTsv('code_insurer.tsv')) {
        f.check(r[1], b(PublicCodes.isValidInsurerNumber(r[0])), 'insurer [${r[0]}]');
      }
      for (final r in readTsv('code_prefecture.tsv')) {
        f.check(r[1], PublicCodes.prefectureName(r[0]) ?? '!INVALID', 'pref [${r[0]}]');
      }
      f.check('!INVALID', run(() => PublicCodes.insurerNumberCheckDigit('011300')), 'insurer cd 6');
      f.check('2', run(() => PublicCodes.insurerNumberCheckDigit('0113001')), 'insurer cd');
      f.verify();
    });
  });
}
