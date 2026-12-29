package com.mileagetechno.hikarikit.text

import com.mileagetechno.hikarikit.ComErrorDetail

/**
 * 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
 *
 * 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
 * 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
 * `ext` を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
 *
 * - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
 * - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
 * - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
 * - それ以外の文字（漢字・、 。 , & など）は [HikariKitTextException]。位置は [HikariKitTextException.index] で分かる。
 */
object Zengin {

    private const val SMALL_FULL = "ァィゥェォッャュョヮヵヶヰヱ"
    private const val LARGE_FULL = "アイウエオツヤユヨワカケイエ"
    private const val SMALL_HALF = "ｧｨｩｪｫｯｬｭｮ"
    private const val LARGE_HALF = "ｱｲｳｴｵﾂﾔﾕﾖ"
    private const val DASHES = "ーｰ-‐‑–—―−"

    /** コードポイント c が s に含まれる位置（無ければ -1） */
    private fun indexOfCp(s: String, c: Int): Int = if (c > 0xFFFF) -1 else s.indexOf(c.toChar())

    /** 全銀フォーマット用の半角カナにする */
    @JvmStatic
    @JvmOverloads
    fun toZengin(s: String, ext: Boolean = false): String = try {
        toZenginImpl(s, ext)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TextErrorCodes.LOOK_ZENGIN_TO_ZENGIN, arrayOf<Any?>(s, ext))
    }

    private fun toZenginImpl(s: String, ext: Boolean): String = convert(s, ext, 0)

    /** 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す */
    @JvmStatic
    @JvmOverloads
    fun toZenginBytes(s: String, ext: Boolean = false): ByteArray {
        try {
            return toZenginBytesImpl(s, ext)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextErrorCodes.LOOK_ZENGIN_TO_ZENGIN_BYTES, arrayOf<Any?>(s, ext))
        }
    }

    private fun toZenginBytesImpl(s: String, ext: Boolean): ByteArray {
        val z = toZengin(s, ext)
        val b = ByteArray(z.length)
        for (i in z.indices) {
            val c = z[i].code
            b[i] = (if (c < 0x80) c else c - 0xFF61 + 0xA1).toByte()
        }
        return b
    }

    private fun convert(s: String, ext: Boolean, offset: Int): String {
        val sb = StringBuilder(s.length)
        var idx = 0
        var i = 0
        while (i < s.length) {
            var c = s.codePointAt(i)
            i += Character.charCount(c)
            val pos = offset + idx
            idx++
            if (c in 0xFF01..0xFF5E) {
                c -= 0xFEE0
            } else if (c == 0x3000) {
                c = ' '.code
            }
            if (c >= 'a'.code && c <= 'z'.code) {
                c -= 0x20
            }
            if (c < 0x10000) {
                c = Kana.hiraToKata(c.toChar()).code
            }
            if (indexOfCp(DASHES, c) >= 0) {
                sb.append('-')
                continue
            }
            if (c == 0x30FB || c == 0xFF65) {
                sb.append('.')
                continue
            }
            if (c == '\\'.code || c == 0xA5 || c == 0xFFE5) {
                if (!ext) {
                    throw invalid(pos, c)
                }
                sb.append('\\')
                continue
            }
            if (c == 0x300C) {
                c = 0xFF62
            } else if (c == 0x300D) {
                c = 0xFF63
            }
            // 全角カナ: 大きい字にしてから半角へ
            val seq: String
            if (c == 0x30F8) {
                seq = "ｲﾞ" // ヸ → ｲﾞ
            } else if (c == 0x30F9) {
                seq = "ｴﾞ" // ヹ → ｴﾞ
            } else {
                val k = indexOfCp(SMALL_FULL, c)
                if (k >= 0) {
                    c = LARGE_FULL[k].code
                }
                val h = if (c < 0x10000) Kana.halfKana(c) else null
                seq = h ?: String(Character.toChars(c))
            }
            for (j in seq.indices) {
                var x = seq[j]
                val k = SMALL_HALF.indexOf(x)
                if (k >= 0) {
                    x = LARGE_HALF[k]
                }
                if (!allowed(x, ext)) {
                    throw invalid(pos, c)
                }
                sb.append(x)
            }
        }
        return sb.toString()
    }

    private fun allowed(x: Char, ext: Boolean): Boolean {
        if (x in '0'..'9' || x in 'A'..'Z') {
            return true
        }
        if (x == ' ' || x == '(' || x == ')' || x == '-' || x == '.') {
            return true
        }
        if (x.code in 0xFF66..0xFF9F && x.code != 0xFF70) {
            return true // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
        }
        return ext && (x == '\\' || x == '/' || x.code == 0xFF62 || x.code == 0xFF63)
    }

    private fun invalid(index: Int, c: Int) = HikariKitTextException(
        index,
        "全銀フォーマットで使えない文字です: 位置 $index 「${String(Character.toChars(c))}」",
        TextErrorCodes.CHAR_NOT_ZENGIN,
    )

    // ---- 口座名義の略語 --------------------------------------------------

    /** 略語の種類 */
    enum class Category {
        /** 法人略語（株式会社 → ｶ など）。かっこを付ける */
        CORP,

        /** 営業所略語（営業所 → ｴｲ など）。かっこを付ける */
        OFFICE,

        /** 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない */
        BUSINESS,
    }

    /**
     * 略語表の 1 行。
     * @property category 略語の種類
     * @property name 正式名称（漢字）
     * @property kana 略語（半角カナ）
     */
    data class Abbreviation(val category: Category, val name: String, val kana: String)

    private val TABLE: List<Triple<String, String, String>> = listOf(
        Triple("C", "株式会社", "カ"), Triple("C", "有限会社", "ユ"), Triple("C", "合名会社", "メ"), Triple("C", "合資会社", "シ"),
        Triple("C", "合同会社", "ド"), Triple("C", "医療法人", "イ"), Triple("C", "医療法人社団", "イ"), Triple("C", "医療法人財団", "イ"),
        Triple("C", "社会医療法人", "イ"), Triple("C", "財団法人", "ザイ"), Triple("C", "一般財団法人", "ザイ"), Triple("C", "公益財団法人", "ザイ"),
        Triple("C", "社団法人", "シヤ"), Triple("C", "一般社団法人", "シヤ"), Triple("C", "公益社団法人", "シヤ"), Triple("C", "宗教法人", "シユウ"),
        Triple("C", "学校法人", "ガク"), Triple("C", "社会福祉法人", "フク"), Triple("C", "更生保護法人", "ホゴ"), Triple("C", "相互会社", "ソ"),
        Triple("C", "特定非営利活動法人", "トクヒ"), Triple("C", "独立行政法人", "ドク"), Triple("C", "地方独立行政法人", "チドク"), Triple("C", "中期目標管理法人", "モク"),
        Triple("C", "国立研究開発法人", "ケン"), Triple("C", "行政執行法人", "シツ"), Triple("C", "弁護士法人", "ベン"), Triple("C", "有限責任中間法人", "チユウ"),
        Triple("C", "無限責任中間法人", "チユウ"), Triple("C", "行政書士法人", "ギヨ"), Triple("C", "司法書士法人", "シホウ"), Triple("C", "税理士法人", "ゼイ"),
        Triple("C", "国立大学法人", "ダイ"), Triple("C", "公立大学法人", "ダイ"), Triple("C", "農事組合法人", "ノウ"), Triple("C", "管理組合法人", "カンリ"),
        Triple("C", "社会保険労務士法人", "ロウム"), Triple("O", "営業所", "エイ"), Triple("O", "出張所", "シユツ"), Triple("B", "連合会", "レン"),
        Triple("B", "共済組合", "キヨウサイ"), Triple("B", "協同組合", "キヨウクミ"), Triple("B", "生命保険", "セイメイ"), Triple("B", "海上火災保険", "カイジヨウ"),
        Triple("B", "火災海上保険", "カサイ"), Triple("B", "健康保険組合", "ケンポ"), Triple("B", "国民健康保険組合", "コクホ"), Triple("B", "国民健康保険団体連合会", "コクホレン"),
        Triple("B", "社会保険診療報酬支払基金", "シヤホ"), Triple("B", "厚生年金基金", "コウネン"), Triple("B", "従業員組合", "ジユウクミ"), Triple("B", "労働組合", "ロウクミ"),
        Triple("B", "生活協同組合", "セイキヨウ"), Triple("B", "食糧販売協同組合", "シヨクハンキヨウ"), Triple("B", "国家公務員共済組合連合会", "コクキヨウレン"), Triple("B", "農業協同組合連合会", "ノウキヨウレン"),
        Triple("B", "経済農業協同組合連合会", "ケイザイレン"), Triple("B", "共済農業協同組合連合会", "キヨウサイレン"), Triple("B", "漁業協同組合", "ギヨキヨウ"), Triple("B", "漁業協同組合連合会", "ギヨレン"),
        Triple("B", "公共職業安定所", "シヨクアン"), Triple("B", "社会福祉協議会", "シヤキヨウ"), Triple("B", "特別養護老人ホーム", "トクヨウ"), Triple("B", "有限責任事業組合", "ユウクミ"),
    )

    private val ABBREVIATIONS: List<Abbreviation> = TABLE.map { (c, name, kana) ->
        val cat = when (c) {
            "C" -> Category.CORP
            "O" -> Category.OFFICE
            else -> Category.BUSINESS
        }
        Abbreviation(cat, name, convert(kana, false, 0))
    }

    /** 長い名称から順に（「医療法人社団」を「医療法人」より先に見る。同じ長さは表の順） */
    private val BY_LENGTH: List<Abbreviation> = ABBREVIATIONS.sortedBy { -it.name.length }

    /** 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語） */
    @JvmStatic
    fun abbreviations(): List<Abbreviation> = ABBREVIATIONS

    /** 正式名称（漢字）から略語を探す。無ければ null */
    @JvmStatic
    fun findAbbreviation(name: String): Abbreviation? = ABBREVIATIONS.firstOrNull { it.name == name }

    private fun isSpace(c: Int): Boolean = c == ' '.code || c == 0x3000

    /**
     * 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
     * ```
     * 株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
     * ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
     * ```
     * 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
     * 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら [HikariKitTextException]。
     * 漢字の名称（商事 など）が残っていても [HikariKitTextException]（名称部分はカナで渡す）。
     */
    @JvmStatic
    @JvmOverloads
    fun accountName(s: String, ext: Boolean = false): String {
        try {
            return accountNameImpl(s, ext)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextErrorCodes.LOOK_ZENGIN_ACCOUNT_NAME, arrayOf<Any?>(s, ext))
        }
    }

    private fun accountNameImpl(s: String, ext: Boolean): String {
        val cps = s.codePoints().toArray()
        var start = 0
        var end = cps.size
        while (start < end && isSpace(cps[start])) {
            start++
        }
        while (end > start && isSpace(cps[end - 1])) {
            end--
        }
        val out = StringBuilder()
        val used = HashSet<Category>()
        var bufStart = start
        var afterAbbrev = false
        var i = start
        while (i < end) {
            val hit = BY_LENGTH.firstOrNull { matches(cps, i, end, it.name) }
            if (hit == null) {
                i++
                continue
            }
            if (!used.add(hit.category)) {
                throw HikariKitTextException(i, "同じ種類の略語が 2 回あります: 位置 $i 「${hit.name}」", TextErrorCodes.DUPLICATE_ABBREVIATION)
            }
            appendText(out, cps, bufStart, i, afterAbbrev, true, ext)
            val len = hit.name.codePointCount(0, hit.name.length)
            val head = i == start
            val tail = i + len == end
            if (hit.category == Category.BUSINESS) {
                out.append(hit.kana)
            } else if (head) {
                out.append(hit.kana).append(')')
            } else if (tail) {
                out.append('(').append(hit.kana)
            } else {
                out.append('(').append(hit.kana).append(')')
            }
            i += len
            bufStart = i
            afterAbbrev = true
        }
        appendText(out, cps, bufStart, end, afterAbbrev, false, ext)
        return out.toString()
    }

    private fun matches(cps: IntArray, at: Int, end: Int, word: String): Boolean {
        val w = word.codePoints().toArray()
        if (at + w.size > end) {
            return false
        }
        return cps.copyOfRange(at, at + w.size).contentEquals(w)
    }

    /** cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす */
    private fun appendText(
        out: StringBuilder,
        cps: IntArray,
        from0: Int,
        to0: Int,
        afterAbbrev: Boolean,
        beforeAbbrev: Boolean,
        ext: Boolean,
    ) {
        var from = from0
        var to = to0
        if (afterAbbrev) {
            while (from < to && isSpace(cps[from])) {
                from++
            }
        }
        if (beforeAbbrev) {
            while (to > from && isSpace(cps[to - 1])) {
                to--
            }
        }
        out.append(convert(String(cps, from, to - from), ext, from))
    }
}
