// 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** 日付が YYYY-MM-DD の形ではありません */
export const DATE_FORMAT = 'HK-CALC-0001';

/** 年月が YYYY-MM の形ではありません */
export const YEAR_MONTH_FORMAT = 'HK-CALC-0002';

/** 月が 1〜12 の外です */
export const BAD_MONTH = 'HK-CALC-0003';

/** 年度の始まりの月が 1〜12 の外です */
export const BAD_FISCAL_START_MONTH = 'HK-CALC-0004';

/** 何番目か、曜日の指定が不正です */
export const BAD_NTH_OR_WEEKDAY = 'HK-CALC-0005';

/** その月に該当の曜日がありません */
export const NO_SUCH_WEEKDAY_IN_MONTH = 'HK-CALC-0006';

/** 終了日が開始日より前です */
export const END_BEFORE_START = 'HK-CALC-0007';

/** 期間の始めが終わりより後です */
export const PERIOD_REVERSED = 'HK-CALC-0008';

/** 一覧が 3,700 個を超えます */
export const LIST_TOO_LONG = 'HK-CALC-0009';

/** 曜日の組み合わせが 1〜127 の外です */
export const BAD_WEEKDAY_MASK = 'HK-CALC-0010';

/** 元号の名前か年が不正です */
export const BAD_ERA_NAME_OR_YEAR = 'HK-CALC-0011';

/** その元号にない年です */
export const NO_SUCH_ERA_YEAR = 'HK-CALC-0012';

/** 決まった桁数の半角数字ではありません */
export const CODE_DIGITS = 'HK-CALC-0013';

/** 元号の番号か年が不正です */
export const BAD_ERA_NUMBER_OR_YEAR = 'HK-CALC-0014';
