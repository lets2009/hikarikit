package com.mileagetechno.hikarikit.date

/**
 * JP Hikari Kit 日付モジュールの例外。
 * [kind] で原因の種類が分かる（C 版のエラー番号と対応）。
 */
open class HikariKitDateException(
    /** 原因の種類 */
    val kind: Kind,
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message") {

    /** 原因の種類 */
    enum class Kind {
        /** 対応範囲の外（C 版 UF_ERR_RANGE） */
        RANGE,

        /** 存在しない日付・元号の期間外・不正な引数（C 版 UF_ERR_INVALID） */
        INVALID,

        /** 文字列を読み取れない（C 版 UF_ERR_PARSE） */
        PARSE,
    }
}
