package com.mileagetechno.hikarikit.datescalc;

/** 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class DatesCalcErrorCodes {
    private DatesCalcErrorCodes() {
    }

    /** 日付が YYYY-MM-DD の形ではありません */
    public static final String DATE_FORMAT = "HK-CALC-0001";

    /** 年月が YYYY-MM の形ではありません */
    public static final String YEAR_MONTH_FORMAT = "HK-CALC-0002";

    /** 月が 1〜12 の外です */
    public static final String BAD_MONTH = "HK-CALC-0003";

    /** 年度の始まりの月が 1〜12 の外です */
    public static final String BAD_FISCAL_START_MONTH = "HK-CALC-0004";

    /** 何番目か、曜日の指定が不正です */
    public static final String BAD_NTH_OR_WEEKDAY = "HK-CALC-0005";

    /** その月に該当の曜日がありません */
    public static final String NO_SUCH_WEEKDAY_IN_MONTH = "HK-CALC-0006";

    /** 終了日が開始日より前です */
    public static final String END_BEFORE_START = "HK-CALC-0007";

    /** 期間の始めが終わりより後です */
    public static final String PERIOD_REVERSED = "HK-CALC-0008";

    /** 一覧が 3,700 個を超えます */
    public static final String LIST_TOO_LONG = "HK-CALC-0009";

    /** 曜日の組み合わせが 1〜127 の外です */
    public static final String BAD_WEEKDAY_MASK = "HK-CALC-0010";

    /** 元号の名前か年が不正です */
    public static final String BAD_ERA_NAME_OR_YEAR = "HK-CALC-0011";

    /** その元号にない年です */
    public static final String NO_SUCH_ERA_YEAR = "HK-CALC-0012";

    /** 決まった桁数の半角数字ではありません */
    public static final String CODE_DIGITS = "HK-CALC-0013";

    /** 元号の番号か年が不正です */
    public static final String BAD_ERA_NUMBER_OR_YEAR = "HK-CALC-0014";
}
