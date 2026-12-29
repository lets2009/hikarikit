package com.mileagetechno.hikarikit.money

import com.mileagetechno.hikarikit.ComErrorTarget

/** 範囲外の金額・不正な税率や端数処理の指定 */
class HikariKitMoneyException(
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
