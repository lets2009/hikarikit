import assert from 'node:assert/strict';
import { test } from 'node:test';
import { RuleCheck, TableCheck, ValueCheck } from 'hikarikit/validate';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['validate_value.tsv', 'validate_rule.tsv', 'validate_table.tsv'];

// ts/runner/m_validate.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'validate.rule.check_rules': ['table', 'int', (a) => RuleCheck.checkRules(a)],
    'validate.rule.check_value': ['string string list:string', 'int', (a, b, c) => RuleCheck.checkValue(a, b, c)],
    'validate.rule.reasons': ['', 'table', () => RuleCheck.reasons()],
    'validate.table.check': ['table table string', 'table', (a, b, c) => TableCheck.check(a, b, c)],
    'validate.table.check_ref': ['table list:string table list:string string', 'table', (a, b, c, d, e) => TableCheck.checkRef(a, b, c, d, e)],
    'validate.table.check_rows': ['table table string', 'table', (a, b, c) => TableCheck.checkRows(a, b, c)],
    'validate.table.check_sum': ['table table string', 'table', (a, b, c) => TableCheck.checkSum(a, b, c)],
    'validate.table.find_duplicates': ['table list:string string', 'table', (a, b, c) => TableCheck.findDuplicates(a, b, c)],
    'validate.table.summary': ['table', 'table', (a) => TableCheck.summary(a)],
    'validate.value.compare_decimal': ['string string', 'int', (a, b) => ValueCheck.compareDecimal(a, b)],
    'validate.value.is_charset': ['string int', 'bool', (a, b) => ValueCheck.isCharset(a, b)],
    'validate.value.is_date': ['string enum', 'bool', (a, b) => ValueCheck.isDate(a, b)],
    'validate.value.is_decimal': ['string int int', 'bool', (a, b, c) => ValueCheck.isDecimal(a, b, c)],
    'validate.value.is_email': ['string enum', 'bool', (a, b) => ValueCheck.isEmail(a, b)],
    'validate.value.is_integer': ['string', 'bool', (a) => ValueCheck.isInteger(a)],
    'validate.value.is_postal': ['string enum', 'bool', (a, b) => ValueCheck.isPostal(a, b)],
    'validate.value.is_time': ['string enum', 'bool', (a, b) => ValueCheck.isTime(a, b)],
    'validate.value.is_year_month': ['string', 'bool', (a) => ValueCheck.isYearMonth(a)],
    'validate.value.matches_mask': ['string string', 'bool', (a, b) => ValueCheck.matchesMask(a, b)],
};

test('validate: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 19);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 2000);
});
