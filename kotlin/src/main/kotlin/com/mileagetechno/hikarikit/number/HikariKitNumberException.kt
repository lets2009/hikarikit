package com.mileagetechno.hikarikit.number

/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など）、整形できない番号 */
class HikariKitNumberException(message: String) : IllegalArgumentException(message)
