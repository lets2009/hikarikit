// 全言語共通の正解表（tests/vectors）を読む。場所は環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors。
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

export function vectorsDir(): string {
  return process.env['HIKARIKIT_VECTORS'] ?? '../tests/vectors';
}

/**
 * 正解表の行を読む。`#` で始まる行と見出しは除く。各行は列の配列（末尾の空の列も残す）。
 * CSV は空行を飛ばす。TSV は空行も 1 行として扱う（入力が空の行があるため）。
 */
export function readVectors(name: string): string[][] {
  const sep = name.endsWith('.tsv') ? '\t' : ',';
  const lines = readFileSync(resolve(vectorsDir(), name), 'utf8').split(/\r?\n/);
  if (lines.length > 0 && lines[lines.length - 1] === '') {
    lines.pop();
  }
  const rows: string[][] = [];
  let header = true;
  for (const line of lines) {
    if (line.startsWith('#') || (sep === ',' && line === '')) {
      continue;
    }
    if (header) {
      header = false;
      continue;
    }
    rows.push(line.split(sep));
  }
  return rows;
}

/** 照合の食い違いを溜めて、最後にまとめて報告する */
export class Mismatches {
  readonly list: string[] = [];
  count = 0;

  check(expect: string, got: string, label: string): void {
    this.count++;
    if (expect !== got) {
      this.list.push(label + '\n  期待=[' + expect + ']\n  結果=[' + got + ']');
    }
  }

  report(): string {
    return this.list.length + ' 件の食い違い\n' + this.list.slice(0, 20).join('\n');
  }
}

export function hex(b: Uint8Array): string {
  let s = '';
  for (const x of b) {
    s += (x < 16 ? '0' : '') + x.toString(16).toUpperCase();
  }
  return s;
}

// ---- 日付の拡充・旧暦（dates_calc・dates_text・dates_calendar・koyomi）の正解表を、関数ごとに引く補助

/** 正解表（見出し fn・a〜e・expected の tsv）から、関数 fn の行 [a, b, c, d, e, expected] を返す */
export function fnRows(name: string, fn: string): string[][] {
  const out: string[][] = [];
  for (const r of readVectors(name)) {
    if (r[0] === fn) {
      const x = r.slice(1, 7);
      while (x.length < 6) {
        x.push('');
      }
      out.push(x);
    }
  }
  return out;
}

/** 正解表の日付の引数。形は YYYY-MM-DD だが存在しない日（2100-02-29・0000-01-01）は INVALID のエラー */
export function dateArg(s: string): string {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (m !== null) {
    const y = Number(m[1]);
    const mo = Number(m[2]);
    const d = Number(m[3]);
    const leap = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
    const len = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][mo - 1];
    if (y >= 1 && mo >= 1 && mo <= 12 && d >= 1 && d <= len!) {
      return s;
    }
  }
  throw new ArgInvalid('存在しない日付です: ' + s);
}

/** dateArg の誤り（実行役の取り決めでは !INVALID） */
export class ArgInvalid extends Error {
  readonly kind = 'INVALID';
}

function cellEscape(s: string): string {
  return s.replaceAll('\\', '\\\\').replaceAll(';', '\\;').replaceAll('|', '\\|').replaceAll('\t', '\\t')
    .replaceAll('\n', '\\n').replaceAll('\r', '\\r');
}

/** 戻り値を、実行役の取り決めと同じ書き方の文字列にする（null は !NULL・一覧は | でつなぐ・表は行を ; 列を | でつなぐ） */
export function wire(value: unknown): string {
  if (value === null || value === undefined) {
    return '!NULL';
  }
  if (typeof value === 'boolean') {
    return value ? 'true' : 'false';
  }
  if (Array.isArray(value)) {
    if (value.length > 0 && Array.isArray(value[0])) {
      return value.map((row: unknown[]) => row.map((c) => cellEscape(String(c))).join('|')).join(';');
    }
    return value.map((x) => wire(x)).join('|');
  }
  return String(value);
}

/** f() の結果を wire() の書き方で返す。日付のエラーは !RANGE・!INVALID・!PARSE（場所つきは !INVALID@場所） */
export function outcome(f: () => unknown): string {
  try {
    return wire(f());
  } catch (e) {
    const kind = (e as { kind?: unknown } | null)?.kind;
    if (typeof kind !== 'string') {
      throw e;
    }
    const where = (e as { where?: unknown }).where;
    return '!' + kind + (typeof where === 'string' ? '@' + where : '');
  }
}

export type VectorFn = (a: string, b: string, c: string, d: string, e: string) => unknown;

/**
 * fns（関数 id → 引数の文字列 a〜e を受ける関数）を、正解表 tables の行で全件照合する。
 * どの関数にも 1 行以上あること、不一致が無いことを確かめる。照合した件数を返す。
 */
export function checkFunctions(tables: string[], fns: Record<string, VectorFn>): { count: number; list: string[] } {
  let count = 0;
  const list: string[] = [];
  for (const fid of Object.keys(fns).sort()) {
    const call = fns[fid]!;
    let rows: string[][] = [];
    for (const t of tables) {
      rows = rows.concat(fnRows(t, fid));
    }
    if (rows.length === 0) {
      list.push('正解表に行がありません: ' + fid);
    }
    for (const r of rows) {
      const got = outcome(() => call(r[0]!, r[1]!, r[2]!, r[3]!, r[4]!));
      if (got !== r[5]) {
        list.push(fid + ' ' + JSON.stringify(r.slice(0, 5)) + '\n  期待=[' + r[5] + ']\n  結果=[' + got + ']');
      }
    }
    count += rows.length;
  }
  return { count, list };
}
