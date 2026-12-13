package com.mileagetechno.hikarikit.encoding

/** バイト列の先頭の BOM。 */
object Bom {
    private fun starts(d: ByteArray, vararg p: Int): Boolean {
        if (d.size < p.size) return false
        for (i in p.indices) {
            if ((d[i].toInt() and 0xFF) != p[i]) return false
        }
        return true
    }

    /** 種類と BOM の長さ。 */
    private fun kind(d: ByteArray): Pair<String, Int> = when {
        starts(d, 0xEF, 0xBB, 0xBF) -> Pair("utf8", 3)
        starts(d, 0xFF, 0xFE, 0x00, 0x00) -> Pair("utf32le", 4)
        starts(d, 0x00, 0x00, 0xFE, 0xFF) -> Pair("utf32be", 4)
        starts(d, 0xFF, 0xFE) -> Pair("utf16le", 2)
        starts(d, 0xFE, 0xFF) -> Pair("utf16be", 2)
        else -> Pair("none", 0)
    }

    /** BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none（UTF-32LE を先に判定する）。 */
    @JvmStatic
    fun detect(d: ByteArray): String = kind(d).first

    /** 先頭の BOM を取り除く（無ければそのまま）。 */
    @JvmStatic
    fun strip(d: ByteArray): ByteArray = d.copyOfRange(kind(d).second, d.size)
}
