package com.mileagetechno.hikarikit.tsugo

/** JP Hikari Kit 突合モジュールの例外。spec・列の番号・金額が不正なときに投げる。 */
class HikariKitTsugoException(
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message")
