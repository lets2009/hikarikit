// 値の読み書き（docs/runner-protocol.md「値の書き方」）と、実行役の共通部品。外部ライブラリなし。
import * as com from '../dist/esm/com_error_codes.js';

export const NULL = '!NULL';

export class ProtocolError extends Error {}

/** 実行役が自分で返すエラー（code は !INVALID など） */
export class Err extends Error {
  constructor(code, message = '') {
    super(message);
    this.code = code;
  }
}

/** 番号から列挙の値を探す。無ければ !INVALID */
export function enumOf(pairs, code) {
  for (const [k, v] of pairs) {
    if (k === code) return v;
  }
  throw new Err('!INVALID', `[${com.BAD_ENUM}] 列挙の番号が不正です: ` + code);
}

export function unescape(s) {
  if (!s.includes('\\')) return s;
  let out = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    const n = s[i + 1];
    if (c === '\\' && n !== undefined && (n === 't' || n === 'n' || n === 'r' || n === '\\')) {
      out += n === 't' ? '\t' : n === 'n' ? '\n' : n === 'r' ? '\r' : '\\';
      i++;
    } else {
      out += c;
    }
  }
  return out;
}

export function escape(s) {
  return s.replaceAll('\\', '\\\\').replaceAll('\t', '\\t').replaceAll('\n', '\\n').replaceAll('\r', '\\r');
}

/** 「\」で始まる 2 文字を 1 つとして sep で区切る（要素の「\」はまだ外さない） */
function splitUnescaped(s, sep) {
  const parts = [];
  let cur = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (c === '\\' && i + 1 < s.length) {
      cur += s[i] + s[i + 1];
      i++;
    } else if (c === sep) {
      parts.push(cur);
      cur = '';
    } else {
      cur += c;
    }
  }
  parts.push(cur);
  return parts;
}

function cellUnescape(s) {
  let out = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    const n = s[i + 1];
    if (c === '\\' && n !== undefined && ';|\\tnr'.includes(n)) {
      out += n === 't' ? '\t' : n === 'n' ? '\n' : n === 'r' ? '\r' : n;
      i++;
    } else {
      out += c;
    }
  }
  return out;
}

function cellEscape(s) {
  return s.replaceAll('\\', '\\\\').replaceAll(';', '\\;').replaceAll('|', '\\|')
    .replaceAll('\t', '\\t').replaceAll('\n', '\\n').replaceAll('\r', '\\r');
}

export function parseTable(s) {
  if (s === '') return [];
  return splitUnescaped(s, ';').map((r) => splitUnescaped(r, '|').map(cellUnescape));
}

export function formatTable(rows) {
  return rows.map((r) => r.map((c) => cellEscape(String(c))).join('|')).join(';');
}

// 数字は ASCII の 0〜9 だけ（全角数字などは受けない。docs/boundary-rules.md の 2）
const DATE = /^[0-9]{4}-[0-9]{2}-[0-9]{2}$/;
const INT = /^-?[0-9]+$/;
const INT32_MAX = 2147483647n;
const INT64_MAX = 9223372036854775807n;

/** 表の欄の整数: 引数の long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ製品の引数の誤り !INVALID */
export function cellInt(s) {
  if (!INT.test(s)) throw new Err('!INVALID', `[HK-MONEY-0006] 税率・金額が整数ではありません: ` + s.slice(0, 40));
  const v = BigInt(s);
  if (v < -INT64_MAX - 1n || v > INT64_MAX) throw new Err('!INVALID', `[HK-MONEY-0006] 税率・金額が整数ではありません: ` + s.slice(0, 40));
  return v;
}
/** 16 進（偶数桁・小文字だけ。大文字・空白は !PROTOCOL）か。正規表現のグループ繰り返しは大きな入力でスタックを使い切るため、1 文字ずつ見る */
function isHex(s) {
  if (s.length % 2 !== 0) return false;
  for (let i = 0; i < s.length; i++) {
    const c = s.charCodeAt(i);
    if (!((c >= 48 && c <= 57) || (c >= 97 && c <= 102))) return false;
  }
  return true;
}

function validDate(s) {
  const y = Number(s.slice(0, 4));
  const m = Number(s.slice(5, 7));
  const d = Number(s.slice(8, 10));
  if (m < 1 || m > 12 || d < 1) return false;
  const leap = (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0;
  const len = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1];
  return y >= 1 && d <= len;
}

/** 型 t（int long string bool date enum bytes table list:型）の文字列を値にする。long は bigint */
export function parseValue(t, s) {
  if (t.startsWith('list:')) {
    if (s === '') return [];
    return splitUnescaped(s, '|').map((x) => parseValue(t.slice(5), cellUnescape(x)));
  }
  switch (t) {
    case 'int':
    case 'enum':
    {
      // int・enum は 32 ビットの符号付き整数に入る値だけ（外は !PROTOCOL）
      if (!INT.test(s)) throw new ProtocolError('整数ではありません: ' + s);
      const v = BigInt(s);
      if (v < -INT32_MAX - 1n || v > INT32_MAX) throw new ProtocolError('整数の範囲を超えています: ' + s);
      return Number(v);
    }
    case 'long': {
      if (!INT.test(s)) throw new ProtocolError('整数ではありません: ' + s);
      const v = BigInt(s);
      if (v < -INT64_MAX - 1n || v > INT64_MAX) throw new ProtocolError('整数の範囲を超えています: ' + s);
      return v;
    }
    case 'string':
      return unescape(s);
    case 'bool':
      if (s !== 'true' && s !== 'false') throw new ProtocolError('true / false ではありません: ' + s);
      return s === 'true';
    case 'date':
      if (!DATE.test(s)) throw new ProtocolError('日付（YYYY-MM-DD）ではありません: ' + s);
      // 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01）は、取り決めどおり !INVALID（!PROTOCOL ではない）
      if (!validDate(s)) throw new Err('!INVALID', `[${com.NO_SUCH_DATE}] 存在しない日付です: ` + s);
      return s;
    case 'bytes': {
      if (!isHex(s)) throw new ProtocolError('16 進ではありません');
      const out = new Uint8Array(s.length / 2);
      for (let i = 0; i < out.length; i++) out[i] = parseInt(s.slice(2 * i, 2 * i + 2), 16);
      return out;
    }
    case 'table':
      return parseTable(s);
    default:
      throw new ProtocolError('知らない型: ' + t);
  }
}

export function formatValue(t, v) {
  if (v === null || v === undefined) return NULL;
  if (t.startsWith('list:')) return v.map((x) => formatValue(t.slice(5), x)).join('|');
  switch (t) {
    case 'int':
    case 'long':
    case 'enum':
      return String(v);
    case 'string':
      return escape(v);
    case 'bool':
      return v ? 'true' : 'false';
    case 'date':
      return String(v);
    case 'bytes':
      return Array.from(v, (b) => b.toString(16).padStart(2, '0')).join('');
    case 'table':
      return formatTable(v);
    default:
      throw new ProtocolError('知らない型: ' + t);
  }
}
