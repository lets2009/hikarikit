package com.mileagetechno.hikarikit.doitsu

/** JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるときに投げる。 */
class HikariKitDoitsuException(
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message")
