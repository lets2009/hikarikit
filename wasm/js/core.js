// ---- JP Hikari Kit WebAssembly 版の読み込み部品（tools/gen_js.py が ESM・CommonJS に書き出す。直接は使わない）----
// 文字列の受け渡しは、実行役の取り決め（docs/runner-protocol.md）の 1 行の呼び出し・応答。
// JavaScript の値（number・bigint・string・boolean・Uint8Array・配列）との変換はここで行う。

const SPEC = /*@SPEC@*/;

const TE = new TextEncoder();
const TD = new TextDecoder();

/**
 * JP Hikari Kit の関数が返したエラー。`code` は正解表と同じ書き方（`!RANGE`・`!INVALID`・`!PARSE`・
 * `!INVALID@位置`・`!INVALID@レコード:項目`・`!PROTOCOL`・`!INTERNAL`）。
 */
class HikariKitError extends Error {
  constructor(code, message) {
    super(message || code);
    this.name = 'HikariKitError';
    /** エラーの書き方（例 `!INVALID@3`） */
    this.code = code;
    const n = /^\[(HK-[A-Z]+-\d{4})\] /.exec(message || '');
    /** エラー番号（`HK-CSV-0001` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
    this.errorCode = n ? n[1] : null;
    const m = /^!([A-Z]+)(?:@(.*))?$/.exec(code);
    /** 種類（`RANGE`・`INVALID`・`PARSE`・`PROTOCOL`・`INTERNAL` など） */
    this.kind = m ? m[1] : 'INTERNAL';
    /** 文字モジュールの `!INVALID@位置`（0 始まり）。無ければ null */
    this.position = null;
    /** 全銀ファイルの `!INVALID@レコード:項目` のレコード番号。無ければ null */
    this.record = null;
    /** 全銀ファイルの項目名。無ければ null */
    this.field = null;
    if (m && m[2] !== undefined) {
      const d = m[2];
      const rf = /^(\d+):(.*)$/.exec(d);
      if (rf) {
        this.record = Number(rf[1]);
        this.field = rf[2];
      } else if (/^\d+$/.test(d)) {
        this.position = Number(d);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 値の書き方（文字列にして受け渡す）
// ---------------------------------------------------------------------------

const escStr = (s) => s.replace(/\\/g, '\\\\').replace(/\t/g, '\\t').replace(/\n/g, '\\n').replace(/\r/g, '\\r');
const unescStr = (s) => s.replace(/\\([tnr\\])/g, (_, c) => (c === 't' ? '\t' : c === 'n' ? '\n' : c === 'r' ? '\r' : '\\'));
const escCell = (s) =>
  s.replace(/\\/g, '\\\\').replace(/;/g, '\\;').replace(/\|/g, '\\|').replace(/\t/g, '\\t').replace(/\n/g, '\\n').replace(/\r/g, '\\r');

/** 区切り文字 sep で分ける（「\」で始まる 2 文字は 1 つとして扱い、外さない） */
function splitUnescaped(s, sep) {
  const parts = [];
  let cur = '';
  for (let i = 0; i < s.length; i++) {
    const c = s[i];
    if (c === '\\' && i + 1 < s.length) {
      cur += c + s[i + 1];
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

const unescCell = (s) => s.replace(/\\([;|\\tnr])/g, (_, c) => (c === 't' ? '\t' : c === 'n' ? '\n' : c === 'r' ? '\r' : c));

const pad = (n, w) => String(n).padStart(w, '0');

function encodeInt(v, what) {
  if (typeof v === 'bigint') return v.toString();
  if (typeof v === 'number' && Number.isSafeInteger(v)) return String(v);
  throw new TypeError(`${what}: 整数（number か bigint）を渡してください: ${String(v)}`);
}

function encodeLong(v, what) {
  if (typeof v === 'bigint') return v.toString();
  if (typeof v === 'number' && Number.isSafeInteger(v)) return String(v);
  if (typeof v === 'string' && /^-?\d+$/.test(v)) return v;
  throw new TypeError(`${what}: 金額・整数（bigint・number・数字の文字列）を渡してください: ${String(v)}`);
}

function encodeDate(v, what) {
  if (typeof v === 'string') return v;
  if (v && typeof v === 'object' && Number.isInteger(v.year) && Number.isInteger(v.month) && Number.isInteger(v.day)) {
    return `${pad(v.year, 4)}-${pad(v.month, 2)}-${pad(v.day, 2)}`;
  }
  throw new TypeError(`${what}: 日付（'YYYY-MM-DD' か { year, month, day }）を渡してください: ${String(v)}`);
}

function toBytes(v, what) {
  if (v instanceof Uint8Array) return v;
  if (v instanceof ArrayBuffer) return new Uint8Array(v);
  if (ArrayBuffer.isView(v)) return new Uint8Array(v.buffer, v.byteOffset, v.byteLength);
  if (Array.isArray(v)) return Uint8Array.from(v);
  throw new TypeError(`${what}: バイト列（Uint8Array）を渡してください`);
}

function hexOf(bytes) {
  let s = '';
  for (let i = 0; i < bytes.length; i++) s += (bytes[i] < 16 ? '0' : '') + bytes[i].toString(16);
  return s;
}

function bytesOf(hex) {
  const out = new Uint8Array(hex.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(hex.substr(i * 2, 2), 16);
  return out;
}

/** JavaScript の値 → 実行役の取り決めの文字列（型は `int long string bool date enum bytes table list`） */
function encodeValue(type, item, v, what) {
  switch (type) {
    case 'int':
    case 'enum':
      return encodeInt(v, what);
    case 'long':
      return encodeLong(v, what);
    case 'string':
      if (typeof v !== 'string') throw new TypeError(`${what}: 文字列を渡してください`);
      return escStr(v);
    case 'bool':
      if (typeof v !== 'boolean') throw new TypeError(`${what}: true か false を渡してください`);
      return v ? 'true' : 'false';
    case 'date':
      return encodeDate(v, what);
    case 'bytes':
      return hexOf(toBytes(v, what));
    case 'table':
      if (!Array.isArray(v)) throw new TypeError(`${what}: 行の配列（string[][]）を渡してください`);
      return v
        .map((row) => {
          if (!Array.isArray(row)) throw new TypeError(`${what}: 行は配列で渡してください`);
          return row.map((c) => escCell(String(c))).join('|');
        })
        .join(';');
    case 'list':
      if (!Array.isArray(v)) throw new TypeError(`${what}: 配列を渡してください`);
      return v.map((x) => escCell(encodeValue(item, null, x, what))).join('|');
    default:
      throw new Error('知らない型: ' + type);
  }
}

/** 実行役の取り決めの文字列 → JavaScript の値。値が無い（`!NULL`）ときは null */
/** `input` が true のときは引数の書き方（list の要素は \; \| \\ で書く）、false のときは戻り値の書き方（list の要素は string の書き方だけ） */
function decodeValue(type, item, s, input = false) {
  if (s === '!NULL') return null;
  switch (type) {
    case 'int':
    case 'enum': {
      const n = Number(s);
      return Number.isSafeInteger(n) || !/^-?\d+$/.test(s) ? n : BigInt(s); // 型は int でも、安全な整数を超える答えは bigint で返す
    }
    case 'long':
      return BigInt(s);
    case 'string':
      return unescStr(s);
    case 'bool':
      return s === 'true';
    case 'date':
      return s;
    case 'bytes':
      return bytesOf(s);
    case 'table':
      if (s === '') return [];
      return splitUnescaped(s, ';').map((r) => splitUnescaped(r, '|').map(unescCell));
    case 'list':
      if (s === '') return [];
      return splitUnescaped(s, '|').map((x) => decodeValue(item, null, input ? unescCell(x) : x));
    default:
      throw new Error('知らない型: ' + type);
  }
}

// ---------------------------------------------------------------------------
// WebAssembly の読み込み
// ---------------------------------------------------------------------------

let wasmModule = null;
let wasm = null; // { exports }
const NOT_READY = 'hikarikit: 先に await init() を呼んでください（Node でもブラウザでも .wasm の読み込みが要ります）';

function instantiate(module) {
  const instance = new WebAssembly.Instance(module, {});
  const x = instance.exports;
  for (const n of ['memory', 'uf_alloc', 'uf_free', 'uf_call', 'uf_result_len']) {
    if (!(n in x)) throw new Error('hikarikit: .wasm が JP Hikari Kit のものではありません（' + n + ' がありません）');
  }
  wasmModule = module;
  wasm = x;
}

const isNode = () =>
  typeof process !== 'undefined' && process.versions != null && process.versions.node != null &&
  typeof window === 'undefined';

function isBytes(s) {
  return s instanceof ArrayBuffer || ArrayBuffer.isView(s);
}

async function compileFrom(source) {
  if (source instanceof WebAssembly.Module) return source;
  if (isBytes(source)) return WebAssembly.compile(source);
  if (source == null) source = DEFAULT_URL;
  if (typeof source.then === 'function') source = await source; // Promise<Response> など
  const isResponse = typeof Response !== 'undefined' && source instanceof Response;
  if (!isResponse) {
    const href = typeof source === 'string' ? source : source instanceof URL ? source.href : null;
    const remote = href != null && /^https?:/i.test(href);
    if (isNode() && !remote && href != null) return WebAssembly.compile(await readLocal(source));
    if (typeof fetch !== 'function') throw new Error('hikarikit: fetch が使えません。バイト列を init() に渡してください');
    source = await fetch(source);
  }
  if (!source.ok) throw new Error(`hikarikit: .wasm を読めませんでした（HTTP ${source.status}）`);
  const type = source.headers && source.headers.get ? source.headers.get('content-type') || '' : '';
  if (typeof WebAssembly.compileStreaming === 'function' && type.indexOf('application/wasm') === 0) {
    return WebAssembly.compileStreaming(source);
  }
  return WebAssembly.compile(await source.arrayBuffer());
}

/**
 * .wasm を読み込んで使えるようにする（一度だけ。2 回目以降は何もしない）。
 * `source` を省略すると、このファイルと同じ場所の `hikarikit.wasm` を読む
 * （Node では fs で、ブラウザでは fetch で）。URL・パス・`Response`・バイト列・`WebAssembly.Module` も渡せる。
 */
async function init(source) {
  if (wasm) return;
  instantiate(await compileFrom(source));
}

/** 同期版。バイト列か `WebAssembly.Module` を渡す（ブラウザの主スレッドでは大きなバイト列は同期でコンパイルできないので `init` を使う）。 */
function initSync(source) {
  if (wasm) return;
  if (source instanceof WebAssembly.Module) instantiate(source);
  else if (isBytes(source)) instantiate(new WebAssembly.Module(source));
  else if (source == null && isNode()) instantiate(new WebAssembly.Module(readLocalSync(DEFAULT_URL)));
  else throw new TypeError('hikarikit: initSync にはバイト列か WebAssembly.Module を渡してください');
}

/** 読み込み済みか */
const isReady = () => wasm !== null;

// ---------------------------------------------------------------------------
// 呼び出し
// ---------------------------------------------------------------------------

/** 実行役の取り決めの 1 行（改行なし）を渡して、応答の 1 行を返す。 */
function callLine(line) {
  if (!wasm) throw new Error(NOT_READY);
  const bytes = TE.encode(line);
  let reply;
  try {
    const p = wasm.uf_alloc(bytes.length);
    new Uint8Array(wasm.memory.buffer, p, bytes.length).set(bytes);
    const r = wasm.uf_call(p, bytes.length);
    const n = wasm.uf_result_len();
    reply = TD.decode(new Uint8Array(wasm.memory.buffer, r, n));
    wasm.uf_free(p, bytes.length);
  } catch (e) {
    // 想定外の失敗（Rust の panic など）。メモリの状態が不確かなので作り直す
    try {
      instantiate(wasmModule);
    } catch (_) { /* 次の呼び出しで再び失敗する */ }
    throw new HikariKitError('!INTERNAL', 'WebAssembly の実行に失敗しました: ' + (e && e.message));
  }
  return reply;
}

/** 応答の 1 行 → 値（`ERR` なら HikariKitError を投げる） */
function parseReply(reply, returns) {
  const parts = reply.split('\t');
  if (parts[0] === 'OK') return decodeValue(returns.type, returns.item, parts.length > 1 ? parts[1] : '');
  if (parts[0] === 'ERR') throw new HikariKitError(parts[1] || '!INTERNAL', parts.slice(2).join('\t'));
  throw new HikariKitError('!INTERNAL', '応答の形が不正です: ' + reply);
}

function makeFunction(f) {
  const required = f.params.reduce((n, p, i) => (p.optional ? n : i + 1), 0);
  const fn = function (...args) {
    if (args.length < required || args.length > f.params.length) {
      throw new TypeError(`${f.id}: 引数は ${required}〜${f.params.length} 個です（${args.length} 個渡されました）`);
    }
    const fields = [f.id];
    for (let i = 0; i < args.length; i++) {
      const p = f.params[i];
      const v = args[i];
      if (v === null || v === undefined) {
        if (!p.optional) throw new TypeError(`${f.id}: ${p.name} は省略できません`);
        fields.push('!NULL');
      } else {
        fields.push(encodeValue(p.type, p.item, v, `${f.id}: ${p.name}`));
      }
    }
    return parseReply(callLine(fields.join('\t')), f.returns);
  };
  Object.defineProperty(fn, 'name', { value: f.name });
  return fn;
}

/** 呼べる関数の一覧（id・日本語名・引数・戻り値） */
const functions = SPEC.map((f) => ({ ...f }));

const api = {};
for (const f of SPEC) {
  const ns = api[f.module] || (api[f.module] = {});
  const cls = ns[f.cls] || (ns[f.cls] = {});
  cls[f.name] = makeFunction(f);
}

/** id（`dates.wareki.format` など）と JavaScript の値で呼ぶ。 */
function call(id, ...args) {
  const f = SPEC.find((x) => x.id === id);
  if (!f) throw new HikariKitError('!PROTOCOL', 'この版にない関数です: ' + id);
  return api[f.module][f.cls][f.name](...args);
}

/** JavaScript の `Date`（ローカルの年月日）→ `{ year, month, day }`。時刻・タイムゾーンで日がずれないよう、日付はこの形で渡す。 */
function fromJsDate(d) {
  return { year: d.getFullYear(), month: d.getMonth() + 1, day: d.getDate() };
}

/** 実行役の取り決めのまま（文字列で）呼ぶ。適合テスト用。 */
const _protocol = { callLine, encodeValue, decodeValue, escStr, unescStr };

/** この版の情報（`!hello` の応答から） */
function info() {
  const p = callLine('!hello').split('\t');
  return { language: p[2], version: p[3], functions: Number(p[4]) };
}
