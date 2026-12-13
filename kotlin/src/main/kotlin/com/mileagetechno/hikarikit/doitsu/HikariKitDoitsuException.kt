package com.mileagetechno.hikarikit.doitsu

/** JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるときに投げる。 */
class HikariKitDoitsuException(message: String) : IllegalArgumentException(message)
