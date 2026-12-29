package com.mileagetechno.hikarikit.bizcore

import com.mileagetechno.hikarikit.ComErrorTarget

/**
 * 拡充の新しいモジュールの例外。[kind] が種類、[where] が場所（無ければ null）。
 * 実行役の取り決めでは `!INVALID@場所` と書く（場所が空文字でも `@` は付ける。null と空を区別する）。
 * 場所を付けるのは INVALID だけ（RANGE には付けない。docs/boundary-rules.md §1.2）。
 * [errorCode] はエラー番号（HK-CSV-0001 など。番号の無いエラーは null。一覧は docs/error-codes.md）。番号は文面の先頭にも付く。
 */
open class HikariKitError(
    val kind: ErrorKind,
    message: String?,
    override val where: String?,
    /** エラー番号（各分野の `XxxErrorCodes`）。番号の無いエラーは null */
    override val errorCode: String? = null,
) : IllegalArgumentException(withCode(errorCode, if (message == null || message.isEmpty()) kind.name else message)), ComErrorTarget {
    private var look: String? = null

    /** 【内部用】利用者は呼ばない。エラーの文に見る引数を足す（ComErrorDetail が使う）。 */
    override fun internalSetLook(detail: String?) {
        look = detail
    }

    override val message: String?
        get() {
            val m = super.message
            val l = look
            return if (m == null || l.isNullOrEmpty()) m else m + l
        }


    /** 実行役の書き方（`!RANGE`・`!INVALID@spec` など）。 */
    fun code(): String = "!" + kind.name + (if (where != null) "@$where" else "")

    companion object {
        private fun withCode(errorCode: String?, text: String): String = if (errorCode == null) text else "[$errorCode] $text"

        /** 範囲の外。場所は付けない。 */
        @JvmStatic
        fun range(message: String = "範囲の外です"): HikariKitError = HikariKitError(ErrorKind.RANGE, message, null)

        /** 範囲の外（エラー番号つき）。場所は付けない。 */
        @JvmStatic
        fun range(message: String, errorCode: String?): HikariKitError = HikariKitError(ErrorKind.RANGE, message, null, errorCode)

        /** 不正な値（場所なし）。 */
        @JvmStatic
        fun invalid(): HikariKitError = HikariKitError(ErrorKind.INVALID, "不正な値です", null)

        /** 不正な値（メッセージだけ。場所なし）。 */
        @JvmStatic
        fun invalidMsg(message: String): HikariKitError = HikariKitError(ErrorKind.INVALID, message, null)

        /** 不正な値（メッセージとエラー番号。場所なし）。 */
        @JvmStatic
        fun invalidMsg(message: String, errorCode: String?): HikariKitError = HikariKitError(ErrorKind.INVALID, message, null, errorCode)

        /** 不正な値（場所つき。where が null なら場所なし）。 */
        @JvmStatic
        fun invalid(where: String?): HikariKitError =
            HikariKitError(ErrorKind.INVALID, "不正な値です" + (if (where != null && where.isNotEmpty()) "（$where）" else ""), where)

        @JvmStatic
        fun invalid(where: String?, message: String): HikariKitError =
            HikariKitError(ErrorKind.INVALID, message + (if (where != null && where.isNotEmpty()) "（$where）" else ""), where)

        /** 不正な値（場所・メッセージ・エラー番号）。 */
        @JvmStatic
        fun invalid(where: String?, message: String, errorCode: String?): HikariKitError =
            HikariKitError(ErrorKind.INVALID, message + (if (where != null && where.isNotEmpty()) "（$where）" else ""), where, errorCode)

        @JvmStatic
        fun parse(message: String = "読み取れません"): HikariKitError = HikariKitError(ErrorKind.PARSE, message, null)

        @JvmStatic
        fun parse(message: String, where: String?): HikariKitError = HikariKitError(ErrorKind.PARSE, message, where)

        /** 読み取れない（メッセージ・場所・エラー番号。場所が無ければ null）。 */
        @JvmStatic
        fun parse(message: String, where: String?, errorCode: String?): HikariKitError = HikariKitError(ErrorKind.PARSE, message, where, errorCode)

        /** 表の列の数の誤り（!PROTOCOL）。 */
        @JvmStatic
        fun shape(message: String): HikariKitError = HikariKitError(ErrorKind.PROTOCOL, message, null)
    }
}
