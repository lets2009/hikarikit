package com.mileagetechno.hikarikit.doitsu

import com.mileagetechno.hikarikit.ComErrorTarget

/** JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるときに投げる。 */
class HikariKitDoitsuException(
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
