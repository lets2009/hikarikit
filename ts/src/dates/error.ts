/** 日付モジュールの失敗の種類（Java の HikariKitDateException.Kind、C 版のエラー番号と対応） */
export type DateErrorKind =
  /** 対応範囲の外（C 版 UF_ERR_RANGE） */
  | 'RANGE'
  /** 存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID） */
  | 'INVALID'
  /** 文字列を読み取れない（C 版 UF_ERR_PARSE） */
  | 'PARSE';

/**
 * JP Hikari Kit 日付モジュールの例外。
 * `kind` で原因の種類（RANGE / INVALID / PARSE）が分かる。
 */
export class HikariKitDateError extends Error {
  /** 原因の種類 */
  readonly kind: DateErrorKind;
  /** エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
  readonly errorCode: string | null;

  constructor(kind: DateErrorKind, message: string, errorCode: string | null = null) {
    super(errorCode !== null ? `[${errorCode}] ${message}` : message);
    this.name = 'HikariKitDateError';
    this.kind = kind;
    this.errorCode = errorCode;
  }
}
