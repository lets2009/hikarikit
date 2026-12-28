/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など）や、整形できない番号 */
export class HikariKitNumberError extends Error {
  /** エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
  readonly errorCode: string | null;
  constructor(message: string, errorCode: string | null = null) {
    super(errorCode !== null ? `[${errorCode}] ${message}` : message);
    this.name = 'HikariKitNumberError';
    this.errorCode = errorCode;
  }
}
