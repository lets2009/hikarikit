package com.mileagetechno.hikarikit.nayose

/** JP Hikari Kit 名寄せモジュールの例外。flags・corp_mode が範囲外のときに投げる。 */
class HikariKitNayoseException(message: String) : IllegalArgumentException(message)
