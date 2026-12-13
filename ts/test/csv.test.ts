import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Cell, Line, Sheet } from 'hikarikit/csv';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['csv_line.tsv', 'csv_sheet.tsv', 'csv_cell.tsv'];

// ts/runner/m_csv.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
    'csv.line.quote_field': ['string enum enum', 'string', (a, b, c) => Line.quoteField(a, b, c)],
    'csv.line.neutralize_formula': ['string bool', 'string', (a, b) => Line.neutralizeFormula(a, b)],
    'csv.line.parse_record': ['string enum', 'table', (a, b) => Line.parseRecord(a, b)],
    'csv.line.format_record': ['table enum enum', 'string', (a, b, c) => Line.formatRecord(a, b, c)],
    'csv.sheet.parse': ['string enum bool', 'table', (a, b, c) => Sheet.parse(a, b, c)],
    'csv.sheet.format': ['table enum enum enum int', 'string', (a, b, c, d, e) => Sheet.format(a, b, c, d, e)],
    'csv.sheet.detect_delimiter': ['string', 'int', (a) => Sheet.detectDelimiter(a)],
    'csv.sheet.record_count': ['string enum', 'long', (a, b) => Sheet.recordCount(a, b)],
    'csv.sheet.column_counts': ['string enum', 'list:int', (a, b) => Sheet.columnCounts(a, b)],
    'csv.sheet.check_columns': ['string enum long', 'long', (a, b, c) => Sheet.checkColumns(a, b, c)],
    'csv.sheet.get_cell': ['string enum long long', 'string', (a, b, c, d) => Sheet.getCell(a, b, c, d)],
    'csv.cell.column_to_number': ['string', 'int', (a) => Cell.columnToNumber(a)],
    'csv.cell.number_to_column': ['long', 'string', (a) => Cell.numberToColumn(a)],
    'csv.cell.parse_ref': ['string', 'list:int', (a) => Cell.parseRef(a)],
    'csv.cell.format_ref': ['long long enum', 'string', (a, b, c) => Cell.formatRef(a, b, c)],
    'csv.cell.parse_range': ['string', 'list:int', (a) => Cell.parseRange(a)],
};

test('csv: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 16);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 500);
});
