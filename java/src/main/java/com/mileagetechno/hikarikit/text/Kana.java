package com.mileagetechno.hikarikit.text;

/**
 * 全角⇔半角、ひらがな⇔カタカナの変換。
 *
 * <p>どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。</p>
 */
public final class Kana {

    /** 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9） */
    public static final int ALNUM = 1;
    /** 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応） */
    public static final int SYMBOL = 2;
    /** 空白（全角空白 U+3000 ⇔ 半角空白） */
    public static final int SPACE = 4;
    /** カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ） */
    public static final int KANA = 8;
    /** 全部 */
    public static final int ALL = ALNUM | SYMBOL | SPACE | KANA;

    /** U+FF61〜U+FF9D の半角カナに対応する全角の文字 */
    static final String FULL_OF_HALF =
            "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン";
    static final char HALF_DAKUTEN = 'ﾞ';
    static final char HALF_HANDAKUTEN = 'ﾟ';

    private Kana() {
    }

    /** 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0 */
    static char halfOf(int full) {
        int i = FULL_OF_HALF.indexOf(full);
        return i < 0 ? 0 : (char) (0xFF61 + i);
    }

    /** 全角カナを半角にする。濁点つきは 2 文字。変換できなければ null */
    static String halfKana(int c) {
        char h = halfOf(c);
        if (h != 0) {
            return String.valueOf(h);
        }
        switch (c) {
            case 0x30F4: return "ｳﾞ"; // ヴ → ｳﾞ
            case 0x30F7: return "ﾜﾞ"; // ヷ → ﾜﾞ
            case 0x30FA: return "ｦﾞ"; // ヺ → ｦﾞ
            case 0x309B: // ゛
            case 0x3099: // 結合用の濁点
                return String.valueOf(HALF_DAKUTEN);
            case 0x309C: // ゜
            case 0x309A: // 結合用の半濁点
                return String.valueOf(HALF_HANDAKUTEN);
            default:
                break;
        }
        // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ。
        // 半角にできる清音（カ キ … ト、ハ ヒ … ホ）は上で返してあるので、この範囲に残るのは濁音・半濁音だけ
        if (c >= 0x30AC && c <= 0x30C9) {
            return halfOf(c - 1) + "ﾞ";
        }
        if (c >= 0x30CF && c <= 0x30DD) {
            int k = (c - 0x30CF) % 3; // 0（ハ ヒ フ ヘ ホ）は上で返してある。1 は濁音、2 は半濁音
            return halfOf(c - k) + (k == 1 ? "ﾞ" : "ﾟ");
        }
        return null;
    }

    /** 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0 */
    static int combine(char half, char mark) {
        int i = half - 0xFF61; // 呼ぶのは 0xFF61〜0xFF9D の文字だけ
        int full = FULL_OF_HALF.charAt(i);
        if (mark == HALF_DAKUTEN) {
            if (full == 0x30A6) return 0x30F4; // ウ → ヴ
            if (full == 0x30EF) return 0x30F7; // ワ → ヷ
            if (full == 0x30F2) return 0x30FA; // ヲ → ヺ
            // full は FULL_OF_HALF の清音だけ（カ キ … チ・ツ テ ト・ハ ヒ … ホ）なので、範囲だけ見ればよい
            if ((full >= 0x30AB && full <= 0x30C1) || full == 0x30C4 || full == 0x30C6 || full == 0x30C8) {
                return full + 1;
            }
            if (full >= 0x30CF && full <= 0x30DB) {
                return full + 1;
            }
        } else if (full >= 0x30CF && full <= 0x30DB) { // 呼ぶ側が mark を ﾞ か ﾟ に絞ってあるので、ここは ﾟ
            return full + 2;
        }
        return 0;
    }

    /** 全角 → 半角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ */
    public static String toHankaku(String s, int flags) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); ) {
            int c = s.codePointAt(i);
            i += Character.charCount(c);
            if (c >= 0xFF01 && c <= 0xFF5E) {
                int a = c - 0xFEE0;
                boolean alnum = Character.isLetterOrDigit(a);
                if ((alnum && (flags & ALNUM) != 0) || (!alnum && (flags & SYMBOL) != 0)) {
                    sb.append((char) a);
                    continue;
                }
            } else if (c == 0x3000) {
                if ((flags & SPACE) != 0) {
                    sb.append(' ');
                    continue;
                }
            } else if ((flags & KANA) != 0) {
                String h = halfKana(c);
                if (h != null) {
                    sb.append(h);
                    continue;
                }
            }
            sb.appendCodePoint(c);
        }
        return sb.toString();
    }

    /** 半角 → 全角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる */
    public static String toZenkaku(String s, int flags) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); ) {
            int c = s.codePointAt(i);
            i += Character.charCount(c);
            if (c >= 0x21 && c <= 0x7E) {
                boolean alnum = Character.isLetterOrDigit(c);
                if ((alnum && (flags & ALNUM) != 0) || (!alnum && (flags & SYMBOL) != 0)) {
                    sb.append((char) (c + 0xFEE0));
                    continue;
                }
            } else if (c == ' ') {
                if ((flags & SPACE) != 0) {
                    sb.append('　');
                    continue;
                }
            } else if ((flags & KANA) != 0 && c >= 0xFF61 && c <= 0xFF9D) {
                if (i < s.length()) {
                    int m = s.charAt(i);
                    if (m == HALF_DAKUTEN || m == HALF_HANDAKUTEN) {
                        int comb = combine((char) c, (char) m);
                        if (comb != 0) {
                            sb.append((char) comb);
                            i++;
                            continue;
                        }
                    }
                }
                sb.append(FULL_OF_HALF.charAt(c - 0xFF61));
                continue;
            } else if ((flags & KANA) != 0 && c == HALF_DAKUTEN) {
                sb.append('゛');
                continue;
            } else if ((flags & KANA) != 0 && c == HALF_HANDAKUTEN) {
                sb.append('゜');
                continue;
            }
            sb.appendCodePoint(c);
        }
        return sb.toString();
    }

    /** ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない */
    public static String hiraganaToKatakana(String s) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            sb.append(hiraToKata(c));
        }
        return sb.toString();
    }

    /** カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま */
    public static String katakanaToHiragana(String s) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if ((c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE) {
                c = (char) (c - 0x60);
            }
            sb.append(c);
        }
        return sb.toString();
    }

    static char hiraToKata(char c) {
        if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) {
            return (char) (c + 0x60);
        }
        return c;
    }
}
