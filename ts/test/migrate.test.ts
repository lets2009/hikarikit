import assert from 'node:assert/strict';
import { test } from 'node:test';
import { MigrateConvert, MigrateValue } from 'hikarikit/migrate';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['migrate_blank_bool.tsv', 'migrate_number.tsv', 'migrate_text.tsv', 'migrate_convert_value.tsv', 'migrate_convert_table.tsv'];

// ts/runner/m_migrate.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'migrate.convert.apply': ['table table string', 'table', (a, b, c) => MigrateConvert.apply(a, b, c)],
    'migrate.convert.apply_column': ['table int string list:string string', 'table', (a, b, c, d, e) => MigrateConvert.applyColumn(a, b, c, d, e)],
    'migrate.convert.check_defs': ['table int', 'int', (a, b) => MigrateConvert.checkDefs(a, b)],
    'migrate.convert.errors': ['table table string', 'table', (a, b, c) => MigrateConvert.errors(a, b, c)],
    'migrate.convert.find_overflow': ['table table string', 'table', (a, b, c) => MigrateConvert.findOverflow(a, b, c)],
    'migrate.convert.kinds': ['', 'list:string', () => MigrateConvert.kinds()],
    'migrate.convert.value': ['string string list:string', 'string', (a, b, c) => MigrateConvert.value(a, b, c)],
    'migrate.value.fit_decimal': ['string int int enum', 'string', (a, b, c, d) => MigrateValue.fitDecimal(a, b, c, d)],
    'migrate.value.fit_int': ['string int bool', 'string', (a, b, c) => MigrateValue.fitInt(a, b, c)],
    'migrate.value.fit_text': ['string int enum enum', 'string', (a, b, c, d) => MigrateValue.fitText(a, b, c, d)],
    'migrate.value.is_blank': ['string', 'bool', (a) => MigrateValue.isBlank(a)],
    'migrate.value.length': ['string enum', 'int', (a, b) => MigrateValue.lengthOf(a, b)],
    'migrate.value.pad': ['string int string enum', 'string', (a, b, c, d) => MigrateValue.pad(a, b, c, d)],
    'migrate.value.parse_bool': ['string', 'bool', (a) => MigrateValue.parseBool(a)],
    'migrate.value.parse_number': ['string enum', 'string', (a, b) => MigrateValue.parseNumber(a, b)],
    'migrate.value.set_scale': ['string int enum', 'string', (a, b, c) => MigrateValue.setScale(a, b, c)],
    'migrate.value.split_part': ['string string int', 'string', (a, b, c) => MigrateValue.splitPart(a, b, c)],
    'migrate.value.substr': ['string int int', 'string', (a, b, c) => MigrateValue.substr(a, b, c)],
};

test('migrate: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 18);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 2000);
});
