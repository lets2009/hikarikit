package com.mileagetechno.hikarikit.money

/** 範囲外の金額・不正な税率や端数処理の指定 */
class HikariKitMoneyException(
    message: String,
    /** エラー番号（一覧は docs/error-codes.md。まだ番号の無いエラーは null） */
    val errorCode: String? = null,
) : IllegalArgumentException(if (errorCode == null) message else "[$errorCode] $message")
