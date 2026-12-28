package com.mileagetechno.hikarikit.nayose

/** JP Hikari Kit 名寄せモジュールの例外。flags・corp_mode が範囲外のときに投げる。 */
class HikariKitNayoseException(
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message")
