/**
 * JP Hikari Kit 文字モジュールの例外。
 * `index` で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
 */
export class HikariKitTextError extends Error {
  /** 変換できなかった文字の位置（コードポイント単位・0 始まり） */
  readonly index: number;
  /** エラー番号（`HK-LAW-0012` など。一覧は docs/error-codes.md）。無ければ null。文面の先頭にも付く */
  readonly errorCode: string | null;

  constructor(index: number, message: string, errorCode: string | null = null) {
    super(errorCode !== null ? `[${errorCode}] ${message}` : message);
    this.name = 'HikariKitTextError';
    this.index = index;
    this.errorCode = errorCode;
  }
}
