package com.mileagetechno.hikarikit.aggregate;

/** 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class AggregateErrorCodes {
    private AggregateErrorCodes() {
    }

    /** 表の行の列が足りません */
    public static final String ROW_TOO_SHORT = "HK-AGG-0001";

    /** 月度の名前の付け方と締め日が合いません */
    public static final String BAD_NAMING_CLOSING = "HK-AGG-0002";

    /** 年齢階級の幅が 1〜100 の外です */
    public static final String BAD_BAND_WIDTH = "HK-AGG-0003";

    /** 「何歳以上」とまとめる年齢が正しくありません */
    public static final String BAD_OPEN_FROM = "HK-AGG-0004";

    /** 年齢が負です */
    public static final String AGE_NEGATIVE = "HK-AGG-0005";

    /** 基準日より後の生年月日があります */
    public static final String BIRTH_AFTER_BASE_DATE = "HK-AGG-0006";

    /** 階級の幅が 0 以下です */
    public static final String BAD_CLASS_WIDTH = "HK-AGG-0007";

    /** 集計方法が sum か count ではありません */
    public static final String BAD_AGG = "HK-AGG-0008";

    /** 並び順が first か asc ではありません */
    public static final String BAD_ORDER = "HK-AGG-0009";

    /** 期間が長すぎます */
    public static final String PERIOD_TOO_LONG = "HK-AGG-0010";

    /** 年齢が 200 を超えています */
    public static final String AGE_TOO_LARGE = "HK-AGG-0011";

    /** 階級の数が多すぎます */
    public static final String TOO_MANY_CLASSES = "HK-AGG-0012";
}
