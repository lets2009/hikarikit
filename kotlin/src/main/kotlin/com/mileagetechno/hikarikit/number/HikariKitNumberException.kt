package com.mileagetechno.hikarikit.number

import com.mileagetechno.hikarikit.ComErrorTarget

/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など）、整形できない番号 */
class HikariKitNumberException(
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
}
