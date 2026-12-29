package com.mileagetechno.hikarikit.doitsu

/** 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object DoitsuErrorCodes {
    /** spec の書き方が不正です */
    const val SPEC_SYNTAX = "HK-DOITSU-0001"

    /** spec の名前が不正です */
    const val BAD_SPEC_NAME = "HK-DOITSU-0002"

    /** spec に fields がありません */
    const val MISSING_FIELDS = "HK-DOITSU-0003"

    /** fields の書き方が不正です */
    const val BAD_FIELDS = "HK-DOITSU-0004"

    /** fields が多すぎます */
    const val TOO_MANY_FIELDS = "HK-DOITSU-0005"

    /** threshold が 1〜100 の外です */
    const val BAD_THRESHOLD = "HK-DOITSU-0006"

    /** block の書き方が不正です */
    const val BAD_BLOCK = "HK-DOITSU-0007"

    /** block が多すぎます */
    const val TOO_MANY_BLOCKS = "HK-DOITSU-0008"

    /** max_pairs が 1〜10000000 の外です */
    const val BAD_MAX_PAIRS = "HK-DOITSU-0009"

    /** 比べる組の数が上限を超えています */
    const val TOO_MANY_PAIRS = "HK-DOITSU-0010"

    /** 列の番号が表の幅を超えています */
    const val COLUMN_BEYOND_WIDTH = "HK-DOITSU-0011"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    internal const val LOOK_SCORE_PAIR = "a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2"
    internal const val LOOK_CLUSTER_GROUP = "rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0"
    internal const val LOOK_CLUSTER_PAIRS = "rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0"
}
