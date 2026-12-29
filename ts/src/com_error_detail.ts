// エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用。公開しない）。
// 公開の関数の出入口の catch で `throw lookAt(e, ec.LOOK_…, [引数…])` と呼ぶ。エラーが起きないときは何も動かない。
// 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。区分の番号・日数・桁数・年などは値を書く。
// 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md、手本は python/hikarikit/com_error_detail.py。

const MARK = '（引数 ';

/** 日付の引数に付ける印（日付は文字列でも日付の型でも「日付」と書く） */
const DATE = Object.freeze({ date: true });

/** 日付の引数の値を、形を書くための印に替える（値なしはそのまま） */
export function lookDate(v: unknown): unknown {
  return v === null || v === undefined ? null : DATE;
}

/** 文字列で書く列挙（'KANJI' など）の引数を、番号に直す（番号で来たときはそのまま。見つからなければそのまま） */
export function lookEnum(v: unknown, pairs: ReadonlyArray<readonly [number, string]>): unknown {
  if (typeof v !== 'string') return v;
  for (const [code, name] of pairs) if (name === v) return code;
  return v;
}

function count(s: string): number {
  let n = 0;
  for (const _ of s) n++; // コードポイントで数える
  return n;
}

function shape(value: unknown, show: boolean): string {
  if (value === null || value === undefined) return '値なし';
  if (typeof value === 'boolean') return show ? String(value) : '値';
  if (typeof value === 'number' || typeof value === 'bigint') {
    if (show) return String(value);
    const neg = value < 0;
    if (neg) return '負の数';
    if (value == 0) return '0';
    return `${String(value).length} 桁の数`;
  }
  if (typeof value === 'string') return value === '' ? '空の文字列' : `${count(value)} 文字`;
  if (value instanceof Uint8Array) return `${value.length} バイト`;
  if (value === DATE) return '日付';
  if (Array.isArray(value)) return `${value.length} 件`;
  return '値';
}

function detail(spec: string, code: string, args: readonly unknown[], where: unknown): string {
  const bar = spec.indexOf('|');
  const head = spec.slice(0, bar);
  let at: string | undefined;
  for (const x of spec.slice(bar + 1).split(' ')) {
    const eq = x.indexOf('=');
    if (x.slice(0, eq) === code) at = x.slice(eq + 1);
  }
  if (at === undefined) return '';
  const names = head.split(',');
  let idx = at.split('.').map(Number);
  if (typeof where === 'string') {
    const w = where.split(':')[0];
    const one = idx.filter((i) => names[i]!.replace(/[=-]+$/, '') === w);
    if (one.length > 0) idx = one;
  }
  const out = idx.map((i) => {
    const n = names[i]!;
    const last = n[n.length - 1];
    return last === '-' ? n.slice(0, -1) : `${n.replace(/=+$/, '')}: ${shape(args[i], last === '=')}`;
  });
  return `（引数 ${out.join('、')}）`;
}

/**
 * 公開の関数の catch から呼ぶ。番号の付いたエラーなら、文の末尾に見る引数を足して（既にあれば書き直して）同じ例外を返す。
 * 中で別の公開の関数を呼んでいても、いちばん外側（利用者が呼んだ関数）の引数で書き直す。
 */
export function lookAt(e: unknown, spec: string, args: readonly unknown[]): unknown {
  if (!(e instanceof Error)) return e;
  const code = (e as { errorCode?: unknown }).errorCode;
  if (typeof code !== 'string' || typeof e.message !== 'string') return e;
  const old = e.message;
  const msg = old.split(MARK)[0]! + detail(spec, code, args, (e as { where?: unknown }).where);
  if (msg === old) return e;
  e.message = msg;
  // stack の先頭行には古い文が残るので、新しい文に差し替える
  const stack = e.stack;
  if (typeof stack === 'string') {
    const head = `${e.name}: ${old}`;
    if (stack.startsWith(head)) e.stack = `${e.name}: ${msg}` + stack.slice(head.length);
  }
  return e;
}
