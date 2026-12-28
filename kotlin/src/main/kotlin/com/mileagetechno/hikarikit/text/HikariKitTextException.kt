package com.mileagetechno.hikarikit.text

/**
 * JP Hikari Kit 文字モジュールの例外。
 * [index] で、変換できなかった文字の位置（入力のコードポイント位置、0 始まり）が分かる。
 */
class HikariKitTextException(
    /** 変換できなかった文字の位置（コードポイント単位・0 始まり） */
    val index: Int,
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message")
