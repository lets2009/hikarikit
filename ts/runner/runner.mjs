#!/usr/bin/env node
// JP Hikari Kit TypeScript 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
//
// 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
// 「ERR<TAB>!エラー<TAB>メッセージ」を返す。ビルド済みの dist/esm を読む（先に `npm run build` が要る）。
// ts に入っていないモジュール（組み立てで外されたもの）の関数は表に入れず !PROTOCOL で断る。
//
// 使い方: node runner/runner.mjs     （どこからでも可）
import * as com from '../dist/esm/com_error_codes.js';
import { Err, NULL, ProtocolError, formatValue, parseValue } from './values.mjs';

const VERSION = '1.0.0';
const MODULES = ['dates', 'text', 'number', 'money', 'file', 'tax', 'law', 'medical', 'finance', 'nayose', 'tsugo', 'shokomi', 'doitsu',
  'dates_calc', 'dates_text', 'dates_calendar', 'koyomi'];
// 拡充の新しいモジュール（docs/porting-guide-4.md）。入っていないもの（組み立てで外されたもの・まだ無いもの）は読み込めないので表に入れない。
// この関数たちは long の引数の −2^63 を !INVALID にする（docs/boundary-rules.md §3.1）。
const EXPANSION_MODULES = ['time', 'dates_terms', 'kintai', 'encoding', 'text_check', 'fixed', 'csv', 'numtext', 'allocate', 'kinshu',
  'decimal_format', 'units', 'migrate', 'codemap', 'reconcile_totals', 'delta', 'validate', 'stats', 'ranking', 'aggregate', 'ratio',
  'tree', 'bom', 'hiercode', 'report', 'chihouzei', 'kokuho', 'fukushi', 'gyousei', 'shuunou', 'koumuin_kyuyo', 'koumuin_teate',
  'kimatsu_kinben', 'kyousai', 'taishoku_teate', 'tokubetsushoku', 'shaho', 'zaiko', 'kessai', 'tsuhan', 'yoyaku', 'compound'];
const LONG_MIN_INVALID = new Set();
const INT64_MIN = -(2n ** 63n);

/** 呼べる関数の表（id -> [型の並び, 戻り値の型, 関数]）を作る。読み込めないモジュールは入れない */
async function loadFunctions() {
  const funcs = new Map();
  for (const name of [...MODULES, ...EXPANSION_MODULES]) {
    let lib;
    let table;
    try {
      lib = await import(new URL(`../dist/esm/${name}/index.js`, import.meta.url));
      table = (await import(new URL(`./m_${name}.mjs`, import.meta.url))).default(lib);
    } catch (e) {
      if (e && (e.code === 'ERR_MODULE_NOT_FOUND' || e.code === 'ERR_UNSUPPORTED_DIR_IMPORT')) continue;
      throw e;
    }
    for (const [id, [types, ret, fn]] of Object.entries(table)) {
      funcs.set(id, [types === '' ? [] : types.split(' '), ret, fn]); // 引数なしは ''
      if (EXPANSION_MODULES.includes(name)) LONG_MIN_INVALID.add(id);
    }
  }
  return funcs;
}

const oneLine = (s) => String(s).replace(/[\t\r\n]/g, ' ');

function errorCode(e) {
  if (e instanceof Err) return e.code;
  // 日付だけは !RANGE !INVALID !PARSE を区別する。ほかのモジュールは、正解表では !INVALID にまとめる
  if (typeof e.kind === 'string') {
    if (e.name === 'HikariKitError' || e.name === 'HikariKitCalendarError') return '!' + e.kind + (typeof e.where === 'string' ? '@' + e.where : ''); // 会社のカレンダーの定義の誤り
    return e.name === 'HikariKitDateError' ? '!' + e.kind : '!INVALID';
  }
  if (typeof e.record === 'number' && typeof e.field === 'string') return `!INVALID@${e.record}:${e.field}`;
  if (typeof e.index === 'number') return `!INVALID@${e.index}`; // 文字
  return '!INVALID';
}

const isHikariKitError = (e) => e instanceof Err || (e instanceof Error && e.name.startsWith('HikariKit'));

/** 1 行を処理して、返す 1 行（改行なし）を返す。null は終了 */
function handle(line, funcs) {
  if (line === '!quit') return null;
  if (line === '!hello') return `OK\thikarikit-runner\ttypescript\t${VERSION}\t${funcs.size}`;
  if (line === '!list') return 'OK\t' + [...funcs.keys()].sort().join('|');
  const fields = line.split('\t');
  const entry = funcs.get(fields[0]);
  if (entry === undefined) return 'ERR\t!PROTOCOL\t' + oneLine('この実行役にない関数です: ' + fields[0]);
  const [types, ret, fn] = entry;
  const raw = fields.slice(1);
  let required = 0;
  types.forEach((t, i) => {
    if (!t.endsWith('?')) required = i + 1;
  });
  if (raw.length < required || raw.length > types.length) {
    return 'ERR\t!PROTOCOL\t' + oneLine(
      `引数の数が違います（${required}〜${types.length} 個。受け取ったのは ${raw.length} 個）`);
  }
  let args;
  try {
    args = types.map((t0, i) => {
      const optional = t0.endsWith('?');
      const t = optional ? t0.slice(0, -1) : t0;
      if (i >= raw.length || raw[i] === NULL) {
        if (!optional) throw new ProtocolError(`${i + 1} 番目の引数は省略できません`);
        return null;
      }
      return parseValue(t, raw[i]);
    });
  } catch (e) {
    if (e instanceof ProtocolError) return 'ERR\t!PROTOCOL\t' + oneLine(e.message);
    if (e instanceof Err) return `ERR\t${oneLine(e.code)}\t${oneLine(e.message)}`; // 存在しない日付（!INVALID）
    return 'ERR\t!INTERNAL\t' + oneLine(e);
  }
  if (LONG_MIN_INVALID.has(fields[0]) && types.some((t, i) => t.replace('?', '') === 'long' && args[i] === INT64_MIN)) {
    return `ERR\t!INVALID\t[${com.INT64_MIN}] 64 ビットの最小値は受けません`;
  }
  try {
    return 'OK\t' + formatValue(ret, fn(...args));
  } catch (e) {
    if (e instanceof ProtocolError) return 'ERR\t!PROTOCOL\t' + oneLine(e.message);
    if (isHikariKitError(e)) return `ERR\t${oneLine(errorCode(e))}\t${oneLine(e.message)}`;
    return 'ERR\t!INTERNAL\t' + oneLine(`${e?.name ?? 'Error'}: ${e?.message ?? e}`);
  }
}

async function main() {
  const funcs = await loadFunctions();
  // 行の区切りは LF だけ（readline は U+2028・U+2029・CR も区切りにするので使わない。Python の実行役と同じ）
  process.stdin.setEncoding('utf8');
  let buf = '';
  for await (const chunk of process.stdin) {
    buf += chunk;
    let i;
    while ((i = buf.indexOf('\n')) >= 0) {
      const line = buf.slice(0, i);
      buf = buf.slice(i + 1);
      let out;
      try {
        out = handle(line, funcs);
      } catch (e) {
        out = 'ERR\t!INTERNAL\t' + oneLine(e);
      }
      if (out === null) return;
      process.stdout.write(out + '\n');
    }
  }
}

main();
