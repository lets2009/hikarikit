package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorDetail

/** 外字の置き換え表の適用。 */
object Convert {
    /**
     * 置き換え表（`U+301C=U+FF5E` を `;` でつなぐ。右が空なら削除）を 1 回だけ適用する。
     * 置き換えた結果は再び置き換えない。誤りは !INVALID@map:何番目。
     */
    @JvmStatic
    fun applyReplaceTable(s: String, replaceMap: String): String {
        try {
            return applyReplaceTableImpl(s, replaceMap)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_CONVERT_APPLY_REPLACE_TABLE, arrayOf<Any?>(s, replaceMap))
        }
    }

    private fun applyReplaceTableImpl(s: String, replaceMap: String): String {
        val mp = ReplaceMap.parse(replaceMap)
        val sb = StringBuilder(s.length)
        for (cp in codePointsOf(s)) {
            val r = if (mp.isEmpty()) null else mp[cp]
            if (r == null) {
                sb.appendCodePoint(cp)
            } else {
                for (rc in r) sb.appendCodePoint(rc)
            }
        }
        return sb.toString()
    }
}
