/** 名寄せモジュールの例外。flags・corp_mode が範囲外のときに投げる（Java の HikariKitNayoseException に対応。正解表の `!INVALID`）。 */
export class HikariKitNayoseError extends Error {
  /** エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
  readonly errorCode: string | null;
  constructor(message: string, errorCode: string | null = null) {
    super(errorCode !== null ? `[${errorCode}] ${message}` : message);
    this.name = 'HikariKitNayoseError';
    this.errorCode = errorCode;
  }
}
