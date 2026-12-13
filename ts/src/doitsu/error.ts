/** 同一判定モジュールの例外。spec・列・比べる組の数が不正のときに投げる（正解表の `!INVALID`）。 */
export class HikariKitDoitsuError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'HikariKitDoitsuError';
  }
}
