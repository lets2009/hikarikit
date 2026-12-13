/// [Nayose.companyParts] の結果：法人格の種類（番号）・位置・本体。
class CompanyParts {
  /// 位置：法人格が無い
  static const int positionNone = 0;

  /// 位置：名前の前（株式会社サンプル）
  static const int positionFront = 1;

  /// 位置：名前の後ろ（サンプル株式会社）
  static const int positionBack = 2;

  /// 法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし
  final int type;

  /// 0 なし、1 前、2 後
  final int position;

  /// 法人格を除いた本体（COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形）
  final String body;

  /// 結果を作る
  const CompanyParts(this.type, this.position, this.body);
}
