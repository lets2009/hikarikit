/** 突合モジュールの例外。spec・列・金額が不正のときに投げる（正解表の `!INVALID`）。 */
export class HikariKitTsugoError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'HikariKitTsugoError';
  }
}
