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

  constructor(kind: MoneyErrorKind, message: string) {
    super(message);
    this.name = 'HikariKitMoneyError';
    this.kind = kind;
  }
}
