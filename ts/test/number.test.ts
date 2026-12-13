import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CheckDigits, PhoneNumbers, PublicCodes, HikariKitNumberError } from 'hikarikit/number';
import { Mismatches, readVectors } from './vectors.js';

function valid(kind: string, s: string): boolean {
  switch (kind) {
    case 'mynumber': return CheckDigits.isValidMyNumber(s);
    case 'corporate': return CheckDigits.isValidCorporateNumber(s);
    case 'invoice': return CheckDigits.isValidInvoiceNumber(s);
    case 'gtin': return CheckDigits.isValidGtin(s);
    case 'luhn': return CheckDigits.isValidLuhn(s);
    default: throw new Error(kind);
  }
}

/** 成功なら結果の文字列、HikariKitNumberError なら "!INVALID" */
function run(f: () => unknown): string {
  try {
    return String(f());
  } catch (e) {
    if (e instanceof HikariKitNumberError) {
      return '!INVALID';
    }
    throw e;
  }
}

function check(kind: string, body: string): string {
  switch (kind) {
    case 'mynumber': return run(() => CheckDigits.myNumberCheckDigit(body));
    case 'corporate': return run(() => CheckDigits.corporateNumberCheckDigit(body));
    case 'gtin': return run(() => CheckDigits.gtinCheckDigit(body));
    case 'luhn': return run(() => CheckDigits.luhnCheckDigit(body));
    default: throw new Error(kind);
  }
}

const b = (v: boolean): string => (v ? '1' : '0');

test('番号の検査', () => {
  const ng = new Mismatches();
  for (const r of readVectors('number_valid.tsv')) {
    ng.check(r[2]!, b(valid(r[0]!, r[1]!)), r[0] + ' [' + r[1] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('検査用数字の計算', () => {
  const ng = new Mismatches();
  for (const r of readVectors('number_check.tsv')) {
    ng.check(r[2]!, check(r[0]!, r[1]!), r[0] + ' [' + r[1] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('正規化', () => {
  const ng = new Mismatches();
  for (const r of readVectors('number_normalize.tsv')) {
    ng.check(r[1]!, CheckDigits.normalize(r[0]!), '[' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('電話番号', () => {
  const ng = new Mismatches();
  for (const r of readVectors('number_phone.tsv')) {
    ng.check(r[1]!, run(() => PhoneNumbers.formatPhone(r[0]!)), '[' + r[0] + ']');
    ng.check(b(!r[1]!.startsWith('!')), b(PhoneNumbers.isValidPhone(r[0]!)), 'isValidPhone [' + r[0] + ']');
  }
  assert.ok(ng.count > 800); // 400 行 × 2
  assert.equal(ng.list.length, 0, ng.report());
});

test('郵便番号', () => {
  const ng = new Mismatches();
  for (const r of readVectors('number_postal.tsv')) {
    ng.check(r[1]!, run(() => PhoneNumbers.formatPostalCode(r[0]!)), '[' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('null は偽', () => {
  assert.ok(!CheckDigits.isValidMyNumber(null) && !CheckDigits.isValidCorporateNumber(null)
    && !CheckDigits.isValidInvoiceNumber(null) && !CheckDigits.isValidGtin(null) && !CheckDigits.isValidLuhn(null));
  assert.equal(CheckDigits.normalize(null), null);
  assert.ok(!PhoneNumbers.isValidPhone(null));
  assert.ok(CheckDigits.isValidInvoiceNumber(CheckDigits.normalize('Ｔ７０００－０１２０－５０００２')));
});

test('地方公共団体コード', () => {
  const ng = new Mismatches();
  let n = 0;
  for (const r of readVectors('code_lg.tsv')) {
    ng.check(r[1]!, b(PublicCodes.isValidLocalGovernmentCode(r[0]!)), 'lg [' + r[0] + ']');
    n++;
  }
  for (const r of readVectors('code_lg_check.tsv')) {
    ng.check(r[1]!, run(() => PublicCodes.localGovernmentCodeCheckDigit(r[0]!)), 'lg cd [' + r[0] + ']');
  }
  assert.ok(n > 1900);
  assert.equal(ng.list.length, 0, ng.report());
});

test('学校コード', () => {
  const ng = new Mismatches();
  for (const r of readVectors('code_school.tsv')) {
    ng.check(r[1]!, b(PublicCodes.isValidSchoolCode(r[0]!)), 'school strict [' + r[0] + ']');
    ng.check(r[2]!, b(PublicCodes.isValidSchoolCode(r[0]!, true)), 'school lenient [' + r[0] + ']');
  }
  for (const r of readVectors('code_school_check.tsv')) {
    ng.check(r[1]!, run(() => PublicCodes.schoolCodeCheckDigit(r[0]!)), 'school cd [' + r[0] + ']');
  }
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});

test('保険者番号と都道府県', () => {
  const ng = new Mismatches();
  for (const r of readVectors('code_insurer.tsv')) {
    ng.check(r[1]!, b(PublicCodes.isValidInsurerNumber(r[0]!)), 'insurer [' + r[0] + ']');
  }
  for (const r of readVectors('code_prefecture.tsv')) {
    const got = PublicCodes.prefectureName(r[0]!);
    ng.check(r[1]!, got === null ? '!INVALID' : got, 'pref [' + r[0] + ']');
  }
  ng.check('!INVALID', run(() => PublicCodes.insurerNumberCheckDigit('011300')), 'insurer cd 6');
  ng.check('2', run(() => PublicCodes.insurerNumberCheckDigit('0113001')), 'insurer cd');
  assert.ok(ng.count > 0);
  assert.equal(ng.list.length, 0, ng.report());
});
