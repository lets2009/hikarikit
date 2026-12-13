/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など）や、整形できない番号 */
export class HikariKitNumberError extends Error {
  constructor(message: string) {
    super(message);
    this.name = 'HikariKitNumberError';
  }
}
