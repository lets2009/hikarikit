package com.mileagetechno.hikarikit.nayose

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes

/**
 * 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
 *
 * 表（幅・互換・旧字体・法人格・カナ）は [NayoseTables] に埋め込んである。
 * `java.text.Normalizer` は使わない（全言語で同じ結果にするため）。
 * 文字は Unicode の符号位置（コードポイント）で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
 */
object Nayose {

    /** 英数字・記号は半角、カナは全角にそろえる */
    const val WIDTH = 1

    /** 囲み文字・単位記号・互換漢字などを分解する */
    const val COMPAT = 2

    /** 旧字体・異体字を標準の字にする */
    const val KANJI = 4

    /** 空白を取り除く */
    const val SPACE = 8

    /** 英字を大文字にそろえる */
    const val CASE = 16

    /** ハイフン・長音・ダッシュの類を 1 種類にそろえる */
    const val HYPHEN = 32

    /** 中黒・読点・括弧などの区切り記号を取り除く */
    const val SYMBOL = 64

    /** カナのゆれを吸収する */
    const val KANA_LOOSE = 128

    /** WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN */
    const val STANDARD = 63

    /** 全部 */
    const val LOOSE = 255

    /** corp_mode：法人格はそのまま */
    const val CORP_KEEP = 0

    /** corp_mode：法人格を取り除く */
    const val CORP_REMOVE = 1

    /** corp_mode：法人格を正式名に統一する */
    const val CORP_UNIFY = 2

    private val COMPAT_MAP = HashMap<Int, IntArray>()
    private val WIDE_MAP = HashMap<Int, Int>()
    private val NARROW_MAP = HashMap<Int, Int>()
    private val COMPOSE_MAP = HashMap<Long, Int>()
    private val KANJI_MAP = HashMap<Int, Int>()
    private val KANA_FIRST = HashMap<Int, Int>()
    private val KANA_SMALL = HashMap<Int, Int>()
    private val KANA_VOICE = HashMap<Int, Int>()
    private val SYMBOLS = HashSet<Int>()
    private val HYPHENS = HashSet<Int>()
    private val SPACES = HashSet<Int>()
    private val CORP_FORMAL = HashMap<Int, IntArray>()

    /** 法人格の表記の 1 つ。pos は 'A'（前後どちらも）・'F'（前だけ）・'B'（後ろだけ） */
    private class Variant(val text: IntArray, val id: Int, val pos: Char)

    private val CORP_VARIANTS = ArrayList<Variant>()

    init {
        for (chunk in NayoseTables.COMPAT) {
            for (line in chunk.split("\n")) {
                if (line.isEmpty()) continue
                val f = line.split(";")
                val cp = f[0].toInt(16)
                val to = hexList(f[2])
                when (f[1]) {
                    "wide" -> WIDE_MAP[cp] = to[0]
                    "narrow" -> NARROW_MAP[cp] = to[0]
                    "compose" -> COMPOSE_MAP[(to[0].toLong() shl 32) or to[1].toLong()] = cp
                    else -> COMPAT_MAP[cp] = to
                }
            }
        }
        for (chunk in NayoseTables.KANJI) {
            for (line in chunk.split("\n")) {
                if (line.isEmpty()) continue
                val f = line.split(";")
                KANJI_MAP[f[0].toInt(16)] = f[1].toInt(16)
            }
        }
        for (chunk in NayoseTables.KANA) {
            for (line in chunk.split("\n")) {
                if (line.isEmpty()) continue
                val f = line.split(";")
                val m = if (f[0] == "first") KANA_FIRST else if (f[0] == "small") KANA_SMALL else KANA_VOICE
                m[f[1].toInt(16)] = f[2].toInt(16)
            }
        }
        for (chunk in NayoseTables.CORP) {
            for (line in chunk.split("\n")) {
                if (line.isEmpty()) continue
                val f = line.split(";")
                val id = f[0].toInt()
                val formal = hexList(f[1])
                CORP_FORMAL[id] = formal
                val zengin = f[3]
                val add = ArrayList<Variant>()
                add.add(Variant(formal, id, 'A'))
                if (f[2].isNotEmpty()) {
                    for (sh in f[2].split("|")) add.add(Variant(wrap('('.code, hexList(sh), ')'.code), id, 'A'))
                }
                if (zengin.isNotEmpty()) {
                    val z = hexList(zengin)
                    add.add(Variant(wrap(-1, z, ')'.code), id, 'F'))
                    add.add(Variant(wrap('('.code, z, -1), id, 'B'))
                }
                // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
                for (v in add) CORP_VARIANTS.add(Variant(normalizeCps(v.text, COMPAT or WIDTH or KANJI), v.id, v.pos))
            }
        }
        for (c in toCps("・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》")) SYMBOLS.add(c)
        for (c in intArrayOf(0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501, 0xFE58, 0xFE63)) HYPHENS.add(c)
        for (c in intArrayOf(0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000)) SPACES.add(c)
        for (c in 0x2000..0x200A) SPACES.add(c)
    }

    // ------------------------------------------------------------ 部品

    /** 文字列 → コードポイントの並び */
    private fun toCps(s: String): IntArray {
        val out = IntBuf()
        var i = 0
        while (i < s.length) {
            val c = Character.codePointAt(s, i)
            out.add(c)
            i += Character.charCount(c)
        }
        return out.toArray()
    }

    private fun hexList(s: String): IntArray {
        if (s.isEmpty()) return IntArray(0)
        return s.split(" ").map { it.toInt(16) }.toIntArray()
    }

    /** 前後に 1 文字ずつ付ける（-1 なら付けない） */
    private fun wrap(before: Int, mid: IntArray, after: Int): IntArray {
        val r = IntBuf()
        if (before >= 0) r.add(before)
        r.addAll(mid)
        if (after >= 0) r.add(after)
        return r.toArray()
    }

    private class IntBuf {
        var a = IntArray(16)
        var n = 0

        fun add(c: Int) {
            if (n == a.size) a = a.copyOf(n * 2)
            a[n++] = c
        }

        fun addAll(cs: IntArray) {
            for (c in cs) add(c)
        }

        fun toArray(): IntArray = a.copyOf(n)
    }

    private fun str(cps: IntArray): String = String(cps, 0, cps.size)

    private fun checkFlags(flags: Int) {
        if (flags < 0 || flags > 255) throw HikariKitNayoseException("flags は 0〜255", NayoseErrorCodes.BAD_FLAGS)
    }

    private fun isKana(c: Int): Boolean =
        (c in 0x3041..0x3096) || (c in 0x309D..0x309F) || (c in 0x30A1..0x30FA) ||
            (c in 0x30FC..0x30FF) || (c in 0x31F0..0x31FF) || (c in 0xFF66..0xFF9F)

    private fun isKanji(c: Int): Boolean =
        (c in 0x3400..0x4DBF) || (c in 0x4E00..0x9FFF) || (c in 0xF900..0xFAFF) || (c in 0x20000..0x2FA1F) || c == 0x3005

    // ------------------------------------------------------------ normalize_text

    private fun compat(input: IntArray): IntArray {
        val out = IntBuf()
        for (c in input) {
            val to = COMPAT_MAP[c]
            if (to != null) out.addAll(to) else out.add(c)
        }
        return out.toArray()
    }

    private fun width(input: IntArray): IntArray {
        val out = IntBuf()
        for (c in input) {
            val w = WIDE_MAP[c]
            if (w != null) {
                out.add(w)
                continue
            }
            val m = NARROW_MAP[c]
            if (m == null) {
                out.add(c)
                continue
            }
            if (c == 0xFF9E || c == 0xFF9F) {
                val mark = if (c == 0xFF9E) 0x3099 else 0x309A
                if (out.n > 0) {
                    val comp = COMPOSE_MAP[(out.a[out.n - 1].toLong() shl 32) or mark.toLong()]
                    if (comp != null) {
                        out.a[out.n - 1] = comp
                        continue
                    }
                }
            }
            out.add(m)
        }
        return out.toArray()
    }

    private fun kanji(input: IntArray): IntArray = IntArray(input.size) { KANJI_MAP[input[it]] ?: input[it] }

    private fun hyphen(input: IntArray): IntArray {
        val out = IntBuf()
        for (c in input) {
            if (c in HYPHENS) out.add(if (out.n > 0 && isKana(out.a[out.n - 1])) 0x30FC else 0x2D) else out.add(c)
        }
        return out.toArray()
    }

    private fun looseOne(c0: Int): Int {
        var c = c0
        val hira = (c in 0x3041..0x3096) || c == 0x309D || c == 0x309E
        if (hira) c += 0x60
        KANA_FIRST[c]?.let { c = it }
        KANA_SMALL[c]?.let { c = it }
        KANA_VOICE[c]?.let { c = it }
        if (hira) c -= 0x60
        return c
    }

    private fun loose(input: IntArray): IntArray {
        val out = IntBuf()
        for (c in input) {
            if (c == 0x30FC || (c in 0x3099..0x309C)) continue
            out.add(looseOne(c))
        }
        return out.toArray()
    }

    private fun upper(input: IntArray): IntArray = IntArray(input.size) {
        val c = input[it]
        if ((c in 0x61..0x7A) || (c in 0xFF41..0xFF5A)) c - 0x20 else c
    }

    private fun remove(input: IntArray, set: Set<Int>): IntArray {
        val out = IntBuf()
        for (c in input) if (c !in set) out.add(c)
        return out.toArray()
    }

    private fun normalizeCps(cps0: IntArray, flags: Int): IntArray {
        var cps = cps0
        if (flags and COMPAT != 0) cps = compat(cps)
        if (flags and WIDTH != 0) cps = width(cps)
        if (flags and KANJI != 0) cps = kanji(cps)
        if (flags and HYPHEN != 0) cps = hyphen(cps)
        if (flags and KANA_LOOSE != 0) cps = loose(cps)
        if (flags and SYMBOL != 0) cps = remove(cps, SYMBOLS)
        if (flags and SPACE != 0) cps = remove(cps, SPACES)
        if (flags and CASE != 0) cps = upper(cps)
        return cps
    }

    /**
     * 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
     *
     * @throws HikariKitNayoseException flags が 0〜255 でないとき
     */
    fun normalizeText(s: String, flags: Int): String {
        try {
            return normalizeTextImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_TEXT, arrayOf<Any?>(s, flags))
        }
    }

    private fun normalizeTextImpl(s: String, flags: Int): String {
        checkFlags(flags)
        return str(normalizeCps(toCps(s), flags))
    }

    /** 旧字体・異体字を標準の字に置き換えるだけ */
    fun standardKanji(s: String): String = str(kanji(toCps(s)))

    private fun trim(input: IntArray): IntArray {
        var a = 0
        var b = input.size
        while (a < b && input[a] in SPACES) a++
        while (b > a && input[b - 1] in SPACES) b--
        return input.copyOfRange(a, b)
    }

    // ------------------------------------------------------------ 会社・法人

    private fun startsWith(s: IntArray, p: IntArray): Boolean {
        if (p.size > s.size) return false
        for (i in p.indices) if (s[i] != p[i]) return false
        return true
    }

    private fun endsWith(s: IntArray, p: IntArray): Boolean {
        if (p.size > s.size) return false
        val off = s.size - p.size
        for (i in p.indices) if (s[off + i] != p[i]) return false
        return true
    }

    /** 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。 */
    fun companyParts(s: String): CompanyParts {
        val d = trim(normalizeCps(toCps(s), COMPAT or WIDTH or KANJI))
        var bestLen = -1
        var bestId = 0
        for (v in CORP_VARIANTS) {
            if ((v.pos == 'A' || v.pos == 'F') && startsWith(d, v.text)) {
                if (v.text.size > bestLen || (v.text.size == bestLen && v.id < bestId)) {
                    bestLen = v.text.size
                    bestId = v.id
                }
            }
        }
        if (bestLen >= 0) {
            return CompanyParts(bestId, CompanyParts.POSITION_FRONT, str(trim(d.copyOfRange(bestLen, d.size))))
        }
        for (v in CORP_VARIANTS) {
            if ((v.pos == 'A' || v.pos == 'B') && endsWith(d, v.text)) {
                if (v.text.size > bestLen || (v.text.size == bestLen && v.id < bestId)) {
                    bestLen = v.text.size
                    bestId = v.id
                }
            }
        }
        if (bestLen >= 0) {
            return CompanyParts(bestId, CompanyParts.POSITION_BACK, str(trim(d.copyOfRange(0, d.size - bestLen))))
        }
        return CompanyParts(0, CompanyParts.POSITION_NONE, str(d))
    }

    /**
     * 会社・法人名のそろえ。corp_mode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
     * （flags に含まれていなくても本体に反映される）。
     *
     * @param corpMode 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）
     * @throws HikariKitNayoseException flags・corpMode が範囲外のとき
     */
    fun normalizeCompany(s: String, flags: Int, corpMode: Int): String {
        try {
            return normalizeCompanyImpl(s, flags, corpMode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_COMPANY, arrayOf<Any?>(s, flags, corpMode))
        }
    }

    private fun normalizeCompanyImpl(s: String, flags: Int, corpMode: Int): String {
        checkFlags(flags)
        if (corpMode < 0 || corpMode > 2) throw HikariKitNayoseException("corp_mode は 0〜2", ComErrorCodes.BAD_ENUM)
        if (corpMode == CORP_KEEP) return normalizeText(s, flags)
        val p = companyParts(s)
        var body = p.body
        if (corpMode == CORP_UNIFY && p.type != 0) {
            val formal = str(CORP_FORMAL[p.type]!!)
            body = if (p.position == CompanyParts.POSITION_FRONT) formal + body else body + formal
        }
        return normalizeText(body, flags)
    }

    // ------------------------------------------------------------ 個人・カナ・住所

    /** 個人の氏名のそろえ。前後の空白を取り除いてから [normalizeText]。 */
    fun normalizePerson(s: String, flags: Int): String {
        try {
            return normalizePersonImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_PERSON, arrayOf<Any?>(s, flags))
        }
    }

    private fun normalizePersonImpl(s: String, flags: Int): String {
        checkFlags(flags)
        return str(normalizeCps(trim(toCps(s)), flags))
    }

    /** 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて [normalizeText]。 */
    fun normalizeKana(s: String, flags: Int): String {
        try {
            return normalizeKanaImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_KANA, arrayOf<Any?>(s, flags))
        }
    }

    private fun normalizeKanaImpl(s: String, flags: Int): String {
        checkFlags(flags)
        val cps = toCps(s)
        for (i in cps.indices) {
            val c = cps[i]
            if ((c in 0x3041..0x3096) || c == 0x309D || c == 0x309E) cps[i] = c + 0x60
        }
        return str(normalizeCps(cps, flags or WIDTH))
    }

    private const val KNUM = "〇一二三四五六七八九十百千"

    private fun isKNum(c: Int): Boolean = c < 0x10000 && KNUM.indexOf(c.toChar()) >= 0

    private fun isDigit(c: Int): Boolean = c >= '0'.code && c <= '9'.code

    private fun has(t: IntArray, i: Int, lit: String): Boolean {
        if (i + lit.length > t.size) return false
        for (k in lit.indices) if (t[i + k] != lit[k].code) return false
        return true
    }

    private fun kdigit(c: Int): Int = if (c < 0x10000) "〇一二三四五六七八九".indexOf(c.toChar()) else -1

    private fun kunit(c: Int): Int = when (c) {
        '十'.code -> 10
        '百'.code -> 100
        '千'.code -> 1000
        else -> 0
    }

    /** 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ null。 */
    private fun kanjiNumber(t: IntArray, from: Int, to: Int): String? {
        var pos = false
        for (i in from until to) if (kunit(t[i]) != 0) pos = true
        if (!pos) {
            val sb = StringBuilder()
            for (i in from until to) sb.append(kdigit(t[i]))
            return sb.toString()
        }
        var total = 0
        var cur = -1
        var last = 10000
        for (i in from until to) {
            val c = t[i]
            val u = kunit(c)
            if (u == 0) {
                if (cur != -1) return null
                cur = kdigit(c)
            } else {
                if (u >= last) return null
                total += (if (cur == -1) 1 else cur) * u
                cur = -1
                last = u
            }
        }
        if (cur != -1) total += cur
        return total.toString()
    }

    private fun afterHyphen(out: IntBuf): Boolean {
        var k = out.n
        while (k > 0 && isDigit(out.a[k - 1])) k--
        return k > 0 && out.a[k - 1] == '-'.code
    }

    private fun isNoChar(c: Int): Boolean = c == 'の'.code || c == 'ノ'.code || c == '之'.code

    private fun addressRules(t0: IntArray): IntArray {
        var t = t0
        // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
        var out = IntBuf()
        var i = 0
        while (i < t.size) {
            if (isKNum(t[i])) {
                var j = i
                while (j < t.size && isKNum(t[j])) j++
                var conv: String? = null
                val n = out.n
                val afterNo = n >= 2 && isNoChar(out.a[n - 1]) &&
                    (out.a[n - 2] == '番'.code ||
                        (n >= 3 && out.a[n - 3] == '丁'.code && out.a[n - 2] == '目'.code) ||
                        (n >= 3 && out.a[n - 3] == '番'.code && out.a[n - 2] == '地'.code))
                if (afterNo) {
                    conv = kanjiNumber(t, i, j)
                } else if (has(t, j, "丁目") || has(t, j, "番地") || has(t, j, "号") || has(t, j, "階")) {
                    conv = kanjiNumber(t, i, j)
                } else if (has(t, j, "番") && !(j - i == 1 && t[i] == '十'.code)) {
                    if (j + 1 < t.size && (isDigit(t[j + 1]) || isKNum(t[j + 1]))) conv = kanjiNumber(t, i, j)
                }
                if (conv != null) {
                    for (k in conv.indices) out.add(conv[k].code)
                } else {
                    for (k in i until j) out.add(t[k])
                }
                i = j
            } else {
                out.add(t[i])
                i++
            }
        }
        t = out.toArray()
        // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
        out = IntBuf()
        i = 0
        while (i < t.size) {
            val c = t[i]
            if (i > 0 && isDigit(t[i - 1])) {
                val unit = if (has(t, i, "丁目")) "丁目" else if (has(t, i, "番地")) "番地" else if (has(t, i, "番")) "番" else null
                if (unit != null) {
                    val k = i + unit.length
                    if (k < t.size && isDigit(t[k])) {
                        out.add('-'.code)
                        i = k
                        continue
                    }
                    if (k + 1 < t.size && isNoChar(t[k]) && isDigit(t[k + 1])) {
                        out.add('-'.code)
                        i = k + 1
                        continue
                    }
                }
                if (isNoChar(c) && i + 1 < t.size && isDigit(t[i + 1])) {
                    out.add('-'.code)
                    i++
                    continue
                }
                if (c == '号'.code && (i + 1 == t.size || (t[i + 1] != '室'.code && afterHyphen(out)))) {
                    i++
                    continue
                }
            }
            out.add(c)
            i++
        }
        t = out.toArray()
        // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
        out = IntBuf()
        for (idx in t.indices) {
            val c = t[idx]
            val prevK = idx > 0 && isKanji(t[idx - 1])
            val nextK = idx + 1 < t.size && isKanji(t[idx + 1])
            if (c == 'ヶ'.code || c == 'ゖ'.code) out.add('ケ'.code)
            else if (c == 'が'.code && prevK && nextK) out.add('ケ'.code)
            else if (isNoChar(c) && prevK && nextK) out.add('ノ'.code)
            else out.add(c)
        }
        return out.toArray()
    }

    /** 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalizeText し、漢数字・丁目番地号・ヶ・ノ をそろえる。 */
    fun normalizeAddress(s: String, flags: Int): String {
        try {
            return normalizeAddressImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_ADDRESS, arrayOf<Any?>(s, flags))
        }
    }

    private fun normalizeAddressImpl(s: String, flags: Int): String {
        checkFlags(flags)
        return str(addressRules(normalizeCps(toCps(s), flags or WIDTH or COMPAT or HYPHEN)))
    }
}
