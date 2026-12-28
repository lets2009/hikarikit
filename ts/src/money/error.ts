/** 金額モジュールの失敗の種類（Java の HikariKitMoneyException に対応） */
export type MoneyErrorKind =
  /** 金額・桁数が対応範囲の外 */
  | 'RANGE'
  /** 税率・端数処理の番号・割る数などの引数が不正 */
  | 'INVALID';

/** 金額モジュールの例外。`kind` で原因（RANGE / INVALID）が分かる。 */
export class HikariKitMoneyError extends Error {
  /** 原因の種類 */
  readonly kind: MoneyErrorKind;
  /** エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
  readonly errorCode: string | null;

  constructor(kind: MoneyErrorKind, message: string, errorCode: string | null = null) {
    super(errorCode !== null ? `[${errorCode}] ${message}` : message);
    this.name = 'HikariKitMoneyError';
    this.kind = kind;
    this.errorCode = errorCode;
  }
}
