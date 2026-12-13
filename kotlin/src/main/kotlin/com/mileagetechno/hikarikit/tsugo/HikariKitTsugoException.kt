package com.mileagetechno.hikarikit.tsugo

/** JP Hikari Kit 突合モジュールの例外。spec・列の番号・金額が不正なときに投げる。 */
class HikariKitTsugoException(message: String) : IllegalArgumentException(message)
