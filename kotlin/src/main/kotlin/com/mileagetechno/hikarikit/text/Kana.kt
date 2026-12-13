package com.mileagetechno.hikarikit.text

/**
 * 全角⇔半角、ひらがな⇔カタカナの変換。
 *
 * どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。
 * flags は [ALNUM]・[SYMBOL]・[SPACE]・[KANA] の組み合わせ（[ALL] は全部）。
 */
object Kana {

    /** 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9） */
    const val ALNUM = 1

    /** 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応） */
    const val SYMBOL = 2

    /** 空白（全角空白 U+3000 ⇔ 半角空白） */
    const val SPACE = 4

    /** カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ） */
    const val KANA = 8

    /** 全部 */
    const val ALL = ALNUM or SYMBOL or SPACE or KANA

    /** U+FF61〜U+FF9D の半角カナに対応する全角の文字 */
    private const val FULL_OF_HALF =
        "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン"
    private const val HALF_DAKUTEN = 'ﾞ'
    private const val HALF_HANDAKUTEN = 'ﾟ'

    /** 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0 */
    private fun halfOf(full: Int): Char {
        if (full > 0xFFFF) return 0.toChar()
        val i = FULL_OF_HALF.indexOf(full.toChar())
        return if (i < 0) 0.toChar() else (0xFF61 + i).toChar()
    }

    /** 全角カナを半角にする。濁点つきは 2 文字。変換できなければ null */
    internal fun halfKana(c: Int): String? {
        val h = halfOf(c)
        if (h.code != 0) {
            return h.toString()
        }
        when (c) {
            0x30F4 -> return "ｳﾞ" // ヴ → ｳﾞ
            0x30F7 -> return "ﾜﾞ" // ヷ → ﾜﾞ
            0x30FA -> return "ｦﾞ" // ヺ → ｦﾞ
            0x309B, 0x3099 -> return HALF_DAKUTEN.toString() // ゛・結合用の濁点
            0x309C, 0x309A -> return HALF_HANDAKUTEN.toString() // ゜・結合用の半濁点
        }
        // ガ〜ド（カ〜トの次の文字）。この範囲で半角にできないのは濁音（ガ ギ グ ゲ ゴ ザ … ド）だけ
        if (c in 0x30AC..0x30C9) {
            return halfOf(c - 1).toString() + "ﾞ"
        }
        // バ〜ボ・パ〜ポ。ハ・ヒ・フ・ヘ・ホ（k = 0）は上で半角になっているので、ここへ来るのは k = 1（濁音）か 2（半濁音）
        if (c in 0x30CF..0x30DD) {
            val k = (c - 0x30CF) % 3
            return halfOf(c - k).toString() + (if (k == 1) "ﾞ" else "ﾟ")
        }
        return null
    }

    /** 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0 */
    private fun combine(half: Char, mark: Char): Int {
        val i = half.code - 0xFF61 // 呼び出し側が half を U+FF61〜U+FF9D に絞っている
        val full = FULL_OF_HALF[i].code
        if (mark == HALF_DAKUTEN) {
            if (full == 0x30A6) return 0x30F4 // ウ → ヴ
            if (full == 0x30EF) return 0x30F7 // ワ → ヷ
            if (full == 0x30F2) return 0x30FA // ヲ → ヺ
            // 半角になる全角のうち、カ〜チ（ｶ〜ﾁ）・ツ テ ト（ｯ の大きい字 ﾂ ﾃ ﾄ）・ハ ヒ フ ヘ ホ だけがこの範囲に入る
            if (full in 0x30AB..0x30C1 || full in 0x30C4..0x30C8 || full in 0x30CF..0x30DB) {
                return full + 1
            }
        } else if (full in 0x30CF..0x30DB) { // 半濁点（呼び出し側が濁点か半濁点だけに絞っている）。ハ ヒ フ ヘ ホ だけ
            return full + 2
        }
        return 0
    }

    /** 全角 → 半角。flags は [ALNUM]・[SYMBOL]・[SPACE]・[KANA] の組み合わせ（既定は [ALL]） */
    @JvmStatic
    @JvmOverloads
    fun toHankaku(s: String, flags: Int = ALL): String {
        val sb = StringBuilder(s.length)
        var i = 0
        while (i < s.length) {
            val c = s.codePointAt(i)
            i += Character.charCount(c)
            if (c in 0xFF01..0xFF5E) {
                val a = c - 0xFEE0
                val alnum = Character.isLetterOrDigit(a)
                if ((alnum && (flags and ALNUM) != 0) || (!alnum && (flags and SYMBOL) != 0)) {
                    sb.append(a.toChar())
                    continue
                }
            } else if (c == 0x3000) {
                if ((flags and SPACE) != 0) {
                    sb.append(' ')
                    continue
                }
            } else if ((flags and KANA) != 0) {
                val h = halfKana(c)
                if (h != null) {
                    sb.append(h)
                    continue
                }
            }
            sb.appendCodePoint(c)
        }
        return sb.toString()
    }

    /** 半角 → 全角。flags は [ALNUM]・[SYMBOL]・[SPACE]・[KANA] の組み合わせ（既定は [ALL]）。ｶﾞ のような 2 文字は 1 文字にまとめる */
    @JvmStatic
    @JvmOverloads
    fun toZenkaku(s: String, flags: Int = ALL): String {
        val sb = StringBuilder(s.length)
        var i = 0
        while (i < s.length) {
            val c = s.codePointAt(i)
            i += Character.charCount(c)
            if (c in 0x21..0x7E) {
                val alnum = Character.isLetterOrDigit(c)
                if ((alnum && (flags and ALNUM) != 0) || (!alnum && (flags and SYMBOL) != 0)) {
                    sb.append((c + 0xFEE0).toChar())
                    continue
                }
            } else if (c == ' '.code) {
                if ((flags and SPACE) != 0) {
                    sb.append('　')
                    continue
                }
            } else if ((flags and KANA) != 0 && c in 0xFF61..0xFF9D) {
                if (i < s.length) {
                    val m = s[i]
                    if (m == HALF_DAKUTEN || m == HALF_HANDAKUTEN) {
                        val comb = combine(c.toChar(), m)
                        if (comb != 0) {
                            sb.append(comb.toChar())
                            i++
                            continue
                        }
                    }
                }
                sb.append(FULL_OF_HALF[c - 0xFF61])
                continue
            } else if ((flags and KANA) != 0 && c == HALF_DAKUTEN.code) {
                sb.append('゛')
                continue
            } else if ((flags and KANA) != 0 && c == HALF_HANDAKUTEN.code) {
                sb.append('゜')
                continue
            }
            sb.appendCodePoint(c)
        }
        return sb.toString()
    }

    /** ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない */
    @JvmStatic
    fun hiraganaToKatakana(s: String): String {
        val sb = StringBuilder(s.length)
        for (c in s) {
            sb.append(hiraToKata(c))
        }
        return sb.toString()
    }

    /** カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま */
    @JvmStatic
    fun katakanaToHiragana(s: String): String {
        val sb = StringBuilder(s.length)
        for (ch in s) {
            var c = ch
            if (c.code in 0x30A1..0x30F6 || c.code == 0x30FD || c.code == 0x30FE) {
                c = (c.code - 0x60).toChar()
            }
            sb.append(c)
        }
        return sb.toString()
    }

    internal fun hiraToKata(c: Char): Char {
        if (c.code in 0x3041..0x3096 || c.code == 0x309D || c.code == 0x309E) {
            return (c.code + 0x60).toChar()
        }
        return c
    }
}
