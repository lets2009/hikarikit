package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.ComErrorCodes

/** 実行役自身が返すエラー（code は !INVALID など）。 */
class Err(val code: String, message: String) : RuntimeException(message) {
    companion object {
        /** 番号が表に無いとき。 */
        fun badEnum(code: Long): Err = Err("!INVALID", "[${ComErrorCodes.BAD_ENUM}] 列挙の番号が不正です: $code")
    }
}

/** 取り決め違反（引数の形・数の誤り）。!PROTOCOL で返す。 */
class ProtocolException(message: String) : Exception(message)
