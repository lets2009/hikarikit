/**
 * JP Hikari Kit 文字モジュールの例外。
 * `index` で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
 */
export class HikariKitTextError extends Error {
  /** 変換できなかった文字の位置（コードポイント単位・0 始まり） */
  readonly index: number;

  constructor(index: number, message: string) {
    super(message);
    this.name = 'HikariKitTextError';
    this.index = index;
  }
}
