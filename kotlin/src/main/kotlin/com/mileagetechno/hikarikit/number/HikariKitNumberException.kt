package com.mileagetechno.hikarikit.number

/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など）、整形できない番号 */
class HikariKitNumberException(
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message")
