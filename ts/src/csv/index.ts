// CSV・TSV・Excel のセル番地（説明書_CSVモジュール.md）。言語の CSV の機能も浮動小数点も使わない。
//
// 表は「行 × 文字列の列」。区切り delim: 0 `,`・1 タブ・2 `;`・3 `|`。エラーは bizcore の HikariKitError。
import { invalid, parseError, rangeError } from '../bizcore/index.js';
import * as com from '../com_error_codes.js';
import * as ec from './error_codes.js';
import { lookAt } from '../com_error_detail.js';

const DELIMS = [',', '\t', ';', '|'];
/** Excel の列の数（XFD） */
const MAX_COL = 16384;
/** Excel の行の数 */
const MAX_ROW = 1048576;
const MAX_RECORDS = 1000000;
const NEWLINES = ['\r\n', '\n', '\r'];
const BOM = '﻿';

function delimOf(d: number): string {
  if (d !== 0 && d !== 1 && d !== 2 && d !== 3) throw invalid(null, '区切りの番号が不正です', com.BAD_ENUM);
  return DELIMS[d]!;
}

const isDigit = (c: string): boolean => c >= '0' && c <= '9';

function digitsOnly(t: string): boolean {
  if (t === '') return false;
  for (let i = 0; i < t.length; i++) if (!isDigit(t[i]!)) return false;
  return true;
}

function isPlainNumber(s: string): boolean {
  const t = s.startsWith('-') ? s.slice(1) : s;
  if (t === '') return false;
  const i = t.indexOf('.');
  if (i >= 0) return digitsOnly(t.slice(0, i)) && digitsOnly(t.slice(i + 1));
  return digitsOnly(t);
}

function quote(s: string, d: string, mode: number): string {
  if (mode !== 0 && mode !== 1 && mode !== 2) throw invalid(null, '引用の番号が不正です', com.BAD_ENUM);
  let need = s.includes(d) || s.includes('"') || s.includes('\r') || s.includes('\n');
  if (mode === 1) need = true;
  else if (mode === 2) need = need || !(s === '' || isPlainNumber(s));
  return need ? '"' + s.replaceAll('"', '""') + '"' : s;
}

/** text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字 */
function parseRecords(text: string, d: string): string[][] {
  const recs: string[][] = [];
  let i = 0;
  const n = text.length;
  while (i < n) {
    const row: string[] = [];
    for (;;) {
      if (i < n && text[i] === '"') {
        i += 1;
        const buf: string[] = [];
        for (;;) {
          if (i >= n) throw parseError('引用符が閉じていません', null, ec.UNCLOSED_QUOTE);
          const c = text[i]!;
          if (c === '"') {
            if (i + 1 < n && text[i + 1] === '"') {
              buf.push('"');
              i += 2;
              continue;
            }
            i += 1;
            break;
          }
          buf.push(c);
          i += 1;
        }
        row.push(buf.join(''));
        if (i < n && text[i] !== d && text[i] !== '\r' && text[i] !== '\n') throw parseError('閉じ引用符のあとに余計な文字があります', null, ec.TEXT_AFTER_QUOTE);
      } else {
        let j = i;
        while (j < n && text[j] !== d && text[j] !== '\r' && text[j] !== '\n') j++;
        row.push(text.slice(i, j));
        i = j;
      }
      if (i < n && text[i] === d) {
        i += 1;
        if (i >= n) {
          row.push('');
          break;
        }
        continue;
      }
      break;
    }
    recs.push(row);
    if (recs.length > MAX_RECORDS) throw rangeError('行が多すぎます', ec.TOO_MANY_RECORDS);
    if (i < n) {
      if (text[i] === '\r') i += text[i + 1] === '\n' ? 2 : 1;
      else i += 1;
    }
  }
  return recs;
}

function sheetParse(text0: string, delim: number, bom: boolean): string[][] {
  const d = delimOf(delim);
  const text = bom && text0.startsWith(BOM) ? text0.slice(1) : text0;
  return parseRecords(text, d);
}

/** 項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む */
export class Line {
  /** 項目を書く（区切り・`"`・CR・LF を含むときは `"` で囲み、中の `"` は 2 つにする） */
  static quoteField(s: string, delim: number, mode: number): string {
    try {
      return quote(s, delimOf(delim), mode);
    } catch (err) {
      throw lookAt(err, ec.LOOK_LINE_QUOTE_FIELD, [s, delim, mode]);
    }
  }

  /** 表計算で式として実行されうる先頭（`= + - @` タブ CR）の前に `'` を付ける。allowNumbers なら `-12.5` のような数はそのまま */
  static neutralizeFormula(s: string, allowNumbers: boolean): string {
    if (s !== '' && '=+-@\t\r'.includes(s[0]!)) {
      if (allowNumbers && isPlainNumber(s)) return s;
      return "'" + s;
    }
    return s;
  }

  /** 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE */
  static parseRecord(text: string, delim: number): string[][] {
    try {
      const d = delimOf(delim);
      const recs = parseRecords(text, d);
      if (recs.length !== 1) throw parseError('1 件ではありません', null, ec.NOT_ONE_RECORD);
      return recs;
    } catch (err) {
      throw lookAt(err, ec.LOOK_LINE_PARSE_RECORD, [text, delim]);
    }
  }

  /** 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID） */
  static formatRecord(table: readonly (readonly string[])[], delim: number, mode: number): string {
    try {
      const d = delimOf(delim);
      if (table.length !== 1) throw invalid(null, '1 行ではありません', ec.NOT_ONE_ROW);
      return table[0]!.map((c) => quote(c, d, mode)).join(d);
    } catch (err) {
      throw lookAt(err, ec.LOOK_LINE_FORMAT_RECORD, [table, delim, mode]);
    }
  }
}

/** CSV 全体の読み書き */
export class Sheet {
  /** CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE */
  static parse(text: string, delim: number, bom: boolean): string[][] {
    try {
      return sheetParse(text, delim, bom);
    } catch (err) {
      throw lookAt(err, ec.LOOK_SHEET_PARSE, [text, delim, bom]);
    }
  }

  /** 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3） */
  static format(table: readonly (readonly string[])[], delim: number, newline: number, mode: number, flags: number): string {
    try {
      const d = delimOf(delim);
      if (newline !== 0 && newline !== 1 && newline !== 2) throw invalid(null, '改行の番号が不正です', com.BAD_ENUM);
      if (flags < 0 || flags > 3) throw invalid(null, 'flags が不正です', ec.BAD_FLAGS);
      const nl = NEWLINES[newline]!;
      let body = table.map((row) => row.map((c) => quote(c, d, mode)).join(d)).join(nl);
      if ((flags & 2) && table.length > 0) body += nl;
      return ((flags & 1) ? BOM : '') + body;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SHEET_FORMAT, [table, delim, newline, mode, flags]);
    }
  }

  /** 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方） */
  static detectDelimiter(text0: string): number {
    const text = text0.startsWith(BOM) ? text0.slice(1) : text0;
    const counts = [0, 0, 0, 0];
    let inq = false;
    let i = 0;
    while (i < text.length) {
      const c = text[i]!;
      if (c === '"') {
        if (inq && text[i + 1] === '"') {
          i += 2;
          continue;
        }
        inq = !inq;
      } else if (!inq) {
        if (c === '\r' || c === '\n') {
          if (counts.some((x) => x !== 0)) break;
        } else {
          for (let k = 0; k < 4; k++) if (c === DELIMS[k]) counts[k]! += 1;
        }
      }
      i += 1;
    }
    let best = 0;
    let bc = counts[0]!;
    for (const k of [1, 2, 3]) {
      if (counts[k]! > bc) {
        best = k;
        bc = counts[k]!;
      }
    }
    return best;
  }

  /** 件数（BOM は読み飛ばす） */
  static recordCount(text: string, delim: number): bigint {
    try {
      return BigInt(sheetParse(text, delim, true).length);
    } catch (err) {
      throw lookAt(err, ec.LOOK_SHEET_RECORD_COUNT, [text, delim]);
    }
  }

  /** 各行の項目の数 */
  static columnCounts(text: string, delim: number): number[] {
    try {
      return sheetParse(text, delim, true).map((r) => r.length);
    } catch (err) {
      throw lookAt(err, ec.LOOK_SHEET_COLUMN_COUNTS, [text, delim]);
    }
  }

  /** 項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID */
  static checkColumns(text: string, delim: number, expected: bigint): bigint {
    try {
      if (expected < 0n) throw invalid(null, '項目の数が負です', ec.NEGATIVE_COLUMN_COUNT);
      const counts = Sheet.columnCounts(text, delim);
      if (counts.length === 0) return 0n;
      const want = expected === 0n ? BigInt(counts[0]!) : expected;
      for (let i = 0; i < counts.length; i++) if (BigInt(counts[i]!) !== want) return BigInt(i + 1);
      return 0n;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SHEET_CHECK_COLUMNS, [text, delim, expected]);
    }
  }

  /** row 行目（1 始まり）・col 列目の項目。範囲の外は null。row・col が 1 未満は !INVALID */
  static getCell(text: string, delim: number, row: bigint, col: bigint): string | null {
    try {
      if (row < 1n || col < 1n) throw invalid(null, '行・列は 1 以上です', ec.ROW_COL_TOO_SMALL);
      const recs = sheetParse(text, delim, true);
      if (row > BigInt(recs.length) || col > BigInt(recs[Number(row) - 1]!.length)) return null;
      return recs[Number(row) - 1]![Number(col) - 1]!;
    } catch (err) {
      throw lookAt(err, ec.LOOK_SHEET_GET_CELL, [text, delim, row, col]);
    }
  }
}

// ---------------------------------------------------------------- Excel の列名・セル番地
function colNum(letters: string): number {
  let v = 0;
  for (const c of letters) {
    v = v * 26 + (c.toUpperCase().charCodeAt(0) - 64);
    if (v > MAX_COL) throw rangeError('列が XFD を超えています', ec.COLUMN_BEYOND_XFD);
  }
  return v;
}

const isLetter = (c: string): boolean => (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');

function isLetters(s: string): boolean {
  if (s === '') return false;
  for (let i = 0; i < s.length; i++) if (!isLetter(s[i]!)) return false;
  return true;
}

function colName(n0: bigint): string {
  if (n0 < 1n) throw invalid(null, '列番号は 1 以上です', ec.COLUMN_NUMBER_TOO_SMALL);
  if (n0 > BigInt(MAX_COL)) throw rangeError('列番号が 16384 を超えています', ec.COLUMN_BEYOND_XFD);
  let n = Number(n0);
  const out: string[] = [];
  while (n > 0) {
    const r = (n - 1) % 26;
    n = Math.floor((n - 1) / 26);
    out.push(String.fromCharCode(65 + r));
  }
  return out.reverse().join('');
}

function parseRefOf(s: string): [number, number] {
  let i = 0;
  if (s.startsWith('$')) i = 1;
  let j = i;
  while (j < s.length && isLetter(s[j]!)) j++;
  const letters = s.slice(i, j);
  if (letters === '') throw invalid(null, '列の英字がありません', ec.BAD_COLUMN_NAME);
  if (s[j] === '$') j += 1;
  const digits = s.slice(j);
  if (digits === '' || !digitsOnly(digits) || digits[0] === '0') throw invalid(null, '行番号が不正です', ec.BAD_ROW_NUMBER);
  const col = colNum(letters);
  if (digits.length > 7 || Number(digits) > MAX_ROW) throw rangeError('行が 1048576 を超えています', ec.ROW_BEYOND_LIMIT);
  return [col, Number(digits)];
}

/** Excel の列名（A〜XFD）・セル番地（`B2`・`$B$2`）・範囲（`A1:C3`） */
export class Cell {
  /** 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE */
  static columnToNumber(letters: string): number {
    try {
      if (!isLetters(letters)) throw invalid(null, '列名ではありません', ec.BAD_COLUMN_NAME);
      return colNum(letters);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CELL_COLUMN_TO_NUMBER, [letters]);
    }
  }

  /** 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE */
  static numberToColumn(n: bigint): string {
    try {
      return colName(n);
    } catch (err) {
      throw lookAt(err, ec.LOOK_CELL_NUMBER_TO_COLUMN, [n]);
    }
  }

  /** セル番地（`B2`・`$B$2`・`$B2`・`B$2`）→ [列番号, 行番号] */
  static parseRef(ref: string): number[] {
    try {
      return [...parseRefOf(ref)];
    } catch (err) {
      throw lookAt(err, ec.LOOK_CELL_PARSE_REF, [ref]);
    }
  }

  /** 列番号・行番号 → セル番地。absolute 0 `B2`・1 `$B$2`・2 `$B2`・3 `B$2` */
  static formatRef(col: bigint, row: bigint, absolute: number): string {
    try {
      if (absolute !== 0 && absolute !== 1 && absolute !== 2 && absolute !== 3) throw invalid(null, '絶対参照の番号が不正です', com.BAD_ENUM);
      const name = colName(col);
      if (row < 1n) throw invalid(null, '行番号は 1 以上です', ec.BAD_ROW_NUMBER);
      if (row > BigInt(MAX_ROW)) throw rangeError('行が 1048576 を超えています', ec.ROW_BEYOND_LIMIT);
      const ca = absolute === 1 || absolute === 2 ? '$' : '';
      const ra = absolute === 1 || absolute === 3 ? '$' : '';
      return ca + name + ra + row.toString();
    } catch (err) {
      throw lookAt(err, ec.LOOK_CELL_FORMAT_REF, [col, row, absolute]);
    }
  }

  /** 範囲（`A1:C3`・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行] */
  static parseRange(ref: string): number[] {
    try {
      if (ref.split(':').length - 1 > 1) throw invalid(null, '範囲の書き方が不正です', ec.BAD_RANGE);
      let a: string;
      let b: string;
      if (ref.includes(':')) [a, b] = ref.split(':') as [string, string];
      else a = b = ref;
      const [c1, r1] = parseRefOf(a);
      const [c2, r2] = parseRefOf(b);
      return [Math.min(c1, c2), Math.min(r1, r2), Math.max(c1, c2), Math.max(r1, r2)];
    } catch (err) {
      throw lookAt(err, ec.LOOK_CELL_PARSE_RANGE, [ref]);
    }
  }
}
