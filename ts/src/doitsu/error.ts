/** 同一判定モジュールの例外。spec・列・比べる組の数が不正のときに投げる（正解表の `!INVALID`）。 */
export class HikariKitDoitsuError extends Error {
  /** エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
  readonly errorCode: string | null;
  constructor(message: string, errorCode: string | null = null) {
    super(errorCode !== null ? `[${errorCode}] ${message}` : message);
    this.name = 'HikariKitDoitsuError';
    this.errorCode = errorCode;
  }
}
