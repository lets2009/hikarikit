"""全角⇔半角、ひらがな⇔カタカナの変換。

どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。
"""

#: U+FF61〜U+FF9D の半角カナに対応する全角の文字
_FULL_OF_HALF = "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン"
_HALF_DAKUTEN = "ﾞ"
_HALF_HANDAKUTEN = "ﾟ"


def _is_letter_or_digit(c):
    """ASCII の英数字か（Java の Character.isLetterOrDigit を ASCII 範囲で）。"""
    return ("0" <= c <= "9") or ("A" <= c <= "Z") or ("a" <= c <= "z")


def _half_of(full):
    """全角の文字（コードポイント）に対応する半角カナ（U+FF61〜U+FF9D）。無ければ空文字。"""
    i = _FULL_OF_HALF.find(chr(full))
    return "" if i < 0 else chr(0xFF61 + i)


def _is_voiced_ka(c):
    """カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）。"""
    if c <= 0x30C2:
        return (c - 0x30AB) % 2 == 1
    return c in (0x30C5, 0x30C7, 0x30C9)


def _half_kana(c):
    """全角カナ（コードポイント）を半角にする。濁点つきは 2 文字。変換できなければ None。"""
    h = _half_of(c)
    if h:
        return h
    if c == 0x30F4:
        return "ｳﾞ"  # ヴ
    if c == 0x30F7:
        return "ﾜﾞ"  # ヷ
    if c == 0x30FA:
        return "ｦﾞ"  # ヺ
    if c in (0x309B, 0x3099):  # ゛ と結合用の濁点
        return _HALF_DAKUTEN
    if c in (0x309C, 0x309A):  # ゜ と結合用の半濁点
        return _HALF_HANDAKUTEN
    # ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
    if 0x30AC <= c <= 0x30C9 and _is_voiced_ka(c):
        return _half_of(c - 1) + "ﾞ"
    if 0x30CF <= c <= 0x30DD:
        k = (c - 0x30CF) % 3
        base = c - k
        # k == 0（ハ ヒ フ ヘ ホ）は _half_of が先に半角にしているのでここに来ない
        return _half_of(base) + ("ﾞ" if k == 1 else "ﾟ")
    return None


def _combine(half, mark):
    """半角カナ＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0。"""
    i = ord(half) - 0xFF61
    full = ord(_FULL_OF_HALF[i])
    if mark == _HALF_DAKUTEN:
        if full == 0x30A6:
            return 0x30F4  # ウ → ヴ
        if full == 0x30EF:
            return 0x30F7  # ワ → ヷ
        if full == 0x30F2:
            return 0x30FA  # ヲ → ヺ
        if ((0x30AB <= full <= 0x30C1 and (full - 0x30AB) % 2 == 0)
                or full in (0x30C4, 0x30C6, 0x30C8)):
            return full + 1
        if 0x30CF <= full <= 0x30DB and (full - 0x30CF) % 3 == 0:
            return full + 1
    else:  # 半濁点
        if 0x30CF <= full <= 0x30DB and (full - 0x30CF) % 3 == 0:
            return full + 2
    return 0


def _hira_to_kata(c):
    """ひらがな 1 文字（コードポイント）をカタカナにしたコードポイントを返す。"""
    if 0x3041 <= c <= 0x3096 or c == 0x309D or c == 0x309E:
        return c + 0x60
    return c


class Kana:
    """全角⇔半角、ひらがな⇔カタカナの変換。"""

    #: 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
    ALNUM = 1
    #: 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）
    SYMBOL = 2
    #: 空白（全角空白 U+3000 ⇔ 半角空白）
    SPACE = 4
    #: カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）
    KANA = 8
    #: 全部
    ALL = ALNUM | SYMBOL | SPACE | KANA

    @staticmethod
    def to_hankaku(s, flags=15):
        """全角 → 半角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ（既定は ALL）。"""
        out = []
        for ch in s:
            c = ord(ch)
            if 0xFF01 <= c <= 0xFF5E:
                a = chr(c - 0xFEE0)
                alnum = _is_letter_or_digit(a)
                if (alnum and (flags & Kana.ALNUM)) or (not alnum and (flags & Kana.SYMBOL)):
                    out.append(a)
                    continue
            elif c == 0x3000:
                if flags & Kana.SPACE:
                    out.append(" ")
                    continue
            elif flags & Kana.KANA:
                h = _half_kana(c)
                if h is not None:
                    out.append(h)
                    continue
            out.append(ch)
        return "".join(out)

    @staticmethod
    def to_zenkaku(s, flags=15):
        """半角 → 全角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ（既定は ALL）。

        ｶﾞ のような 2 文字は 1 文字にまとめる。
        """
        out = []
        i = 0
        n = len(s)
        while i < n:
            ch = s[i]
            c = ord(ch)
            i += 1
            if 0x21 <= c <= 0x7E:
                alnum = _is_letter_or_digit(ch)
                if (alnum and (flags & Kana.ALNUM)) or (not alnum and (flags & Kana.SYMBOL)):
                    out.append(chr(c + 0xFEE0))
                    continue
            elif ch == " ":
                if flags & Kana.SPACE:
                    out.append("　")
                    continue
            elif (flags & Kana.KANA) and 0xFF61 <= c <= 0xFF9D:
                if i < n:
                    m = s[i]
                    if m == _HALF_DAKUTEN or m == _HALF_HANDAKUTEN:
                        comb = _combine(ch, m)
                        if comb != 0:
                            out.append(chr(comb))
                            i += 1
                            continue
                out.append(_FULL_OF_HALF[c - 0xFF61])
                continue
            elif (flags & Kana.KANA) and ch == _HALF_DAKUTEN:
                out.append("゛")
                continue
            elif (flags & Kana.KANA) and ch == _HALF_HANDAKUTEN:
                out.append("゜")
                continue
            out.append(ch)
        return "".join(out)

    @staticmethod
    def hiragana_to_katakana(s):
        """ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない。"""
        return "".join(chr(_hira_to_kata(ord(ch))) for ch in s)

    @staticmethod
    def katakana_to_hiragana(s):
        """カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま。"""
        out = []
        for ch in s:
            c = ord(ch)
            if 0x30A1 <= c <= 0x30F6 or c == 0x30FD or c == 0x30FE:
                c -= 0x60
            out.append(chr(c))
        return "".join(out)
