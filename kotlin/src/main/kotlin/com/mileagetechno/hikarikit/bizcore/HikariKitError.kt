package com.mileagetechno.hikarikit.bizcore

/**
 * 拡充の新しいモジュールの例外。[kind] が種類、[where] が場所（無ければ null）。
 * 実行役の取り決めでは `!INVALID@場所` と書く（場所が空文字でも `@` は付ける。null と空を区別する）。
 * 場所を付けるのは INVALID だけ（RANGE には付けない。docs/boundary-rules.md §1.2）。
 */
open class HikariKitError(val kind: ErrorKind, message: String?, val where: String?) :
    IllegalArgumentException(if (message == null || message.isEmpty()) kind.name else message) {

    /** 実行役の書き方（`!RANGE`・`!INVALID@spec` など）。 */
    fun code(): String = "!" + kind.name + (if (where != null) "@$where" else "")

    companion object {
        /** 範囲の外。場所は付けない。 */
        @JvmStatic
        fun range(message: String = "範囲の外です"): HikariKitError = HikariKitError(ErrorKind.RANGE, message, null)

        /** 不正な値（場所なし）。 */
        @JvmStatic
        fun invalid(): HikariKitError = HikariKitError(ErrorKind.INVALID, "不正な値です", null)

        /** 不正な値（メッセージだけ。場所なし）。 */
        @JvmStatic
        fun invalidMsg(message: String): HikariKitError = HikariKitError(ErrorKind.INVALID, message, null)

        /** 不正な値（場所つき。where が null なら場所なし）。 */
        @JvmStatic
        fun invalid(where: String?): HikariKitError =
            HikariKitError(ErrorKind.INVALID, "不正な値です" + (if (where != null && where.isNotEmpty()) "（$where）" else ""), where)

        @JvmStatic
        fun invalid(where: String?, message: String): HikariKitError =
            HikariKitError(ErrorKind.INVALID, message + (if (where != null && where.isNotEmpty()) "（$where）" else ""), where)

        @JvmStatic
        fun parse(message: String = "読み取れません"): HikariKitError = HikariKitError(ErrorKind.PARSE, message, null)

        @JvmStatic
        fun parse(message: String, where: String?): HikariKitError = HikariKitError(ErrorKind.PARSE, message, where)

        /** 表の列の数の誤り（!PROTOCOL）。 */
        @JvmStatic
        fun shape(message: String): HikariKitError = HikariKitError(ErrorKind.PROTOCOL, message, null)
    }
}
