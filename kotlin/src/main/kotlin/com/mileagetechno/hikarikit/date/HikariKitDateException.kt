package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.ComErrorTarget

/**
 * JP Hikari Kit 日付モジュールの例外。
 * [kind] で原因の種類が分かる（C 版のエラー番号と対応）。
 */
open class HikariKitDateException(
    /** 原因の種類 */
    val kind: Kind,
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    override val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message"), ComErrorTarget {
    private var look: String? = null

    /** 【内部用】利用者は呼ばない。エラーの文に見る引数を足す（ComErrorDetail が使う）。 */
    override fun internalSetLook(detail: String?) {
        look = detail
    }

    override val message: String?
        get() {
            val m = super.message
            val l = look
            return if (m == null || l.isNullOrEmpty()) m else m + l
        }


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
