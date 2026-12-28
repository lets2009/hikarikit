// 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** 表の行の列が足りません */
export const ROW_TOO_SHORT = 'HK-AGG-0001';

/** 月度の名前の付け方と締め日が合いません */
export const BAD_NAMING_CLOSING = 'HK-AGG-0002';

/** 年齢階級の幅が 1〜100 の外です */
export const BAD_BAND_WIDTH = 'HK-AGG-0003';

/** 「何歳以上」とまとめる年齢が正しくありません */
export const BAD_OPEN_FROM = 'HK-AGG-0004';

/** 年齢が負です */
export const AGE_NEGATIVE = 'HK-AGG-0005';

/** 基準日より後の生年月日があります */
export const BIRTH_AFTER_BASE_DATE = 'HK-AGG-0006';

/** 階級の幅が 0 以下です */
export const BAD_CLASS_WIDTH = 'HK-AGG-0007';

/** 集計方法が sum か count ではありません */
export const BAD_AGG = 'HK-AGG-0008';

/** 並び順が first か asc ではありません */
export const BAD_ORDER = 'HK-AGG-0009';

/** 期間が長すぎます */
export const PERIOD_TOO_LONG = 'HK-AGG-0010';

/** 年齢が 200 を超えています */
export const AGE_TOO_LARGE = 'HK-AGG-0011';

/** 階級の数が多すぎます */
export const TOO_MANY_CLASSES = 'HK-AGG-0012';
