// 拡充の新しいモジュールのエラー。種類は RANGE・INVALID・PARSE（と表の形の PROTOCOL）。場所（where）を持てる。
// 手本は Python 版 hikarikit/bizcore/errors.py。

/** エラーの種類。値は実行役の書き方（`!` の後ろ） */
export type ErrorKind = 'RANGE' | 'INVALID' | 'PARSE' | 'PROTOCOL';

/**
 * 拡充の新しいモジュールの例外。
 * `kind` が種類、`where` が場所（無ければ null）。実行役の取り決めでは `!INVALID@where` と書く
 * （where が空文字でも `@` は付ける。null と空を区別する）。
 */
export class HikariKitError extends Error {
  readonly kind: ErrorKind;
  readonly where: string | null;

  constructor(kind: ErrorKind, message = '', where: string | null = null) {
    super(message === '' ? kind : message);
    this.name = 'HikariKitError';
    this.kind = kind;
    this.where = where;
  }

  /** 実行役の書き方（`!RANGE`・`!INVALID@spec` など） */
  get code(): string {
    return '!' + this.kind + (this.where !== null ? '@' + this.where : '');
  }
}

/** 範囲の外。**場所は付けない**（場所 @ は !INVALID だけ。docs/boundary-rules.md §1.2） */
export function rangeError(message = '範囲の外です'): HikariKitError {
  return new HikariKitError('RANGE', message);
}

/** 値として意味をなさない。where があれば `!INVALID@where` */
export function invalid(where: string | null = null, message = '不正な値です'): HikariKitError {
  return new HikariKitError('INVALID', message + (where ? `（${where}）` : ''), where);
}

export function parseError(message = '読み取れません', where: string | null = null): HikariKitError {
  return new HikariKitError('PARSE', message, where);
}

/** 表（table）の引数の列の数が決まった形と違う（実行役では !PROTOCOL） */
export function shapeError(message = '表の列の数が違います'): HikariKitError {
  return new HikariKitError('PROTOCOL', message);
}
