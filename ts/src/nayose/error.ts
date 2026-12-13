/** 名寄せモジュールの例外。flags・corp_mode が範囲外のときに投げる（Java の HikariKitNayoseException に対応。正解表の `!INVALID`）。 */
export class HikariKitNayoseError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'HikariKitNayoseError';
  }
}
