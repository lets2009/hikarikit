/// 全角⇔半角、ひらがな⇔カタカナの変換。
///
/// どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない
/// （Unicode スカラー単位で処理する）。
public enum Kana {

    /// 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
    public static let alnum = 1
    /// 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）
    public static let symbol = 2
    /// 空白（全角空白 U+3000 ⇔ 半角空白）
    public static let space = 4
    /// カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）
    public static let kana = 8
    /// 全部
    public static let all = alnum | symbol | space | kana

    /// U+FF61〜U+FF9D の半角カナに対応する全角の文字
    static let fullOfHalf: [UInt32] = codePoints(
        "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン")
    static let halfDakuten: UInt32 = 0xFF9E // ﾞ
    static let halfHandakuten: UInt32 = 0xFF9F // ﾟ

    /// 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0
    static func halfOf(_ full: UInt32) -> UInt32 {
        guard let i = fullOfHalf.firstIndex(of: full) else { return 0 }
        return 0xFF61 + UInt32(i)
    }

    /// 全角カナを半角にする。濁点つきは 2 文字。変換できなければ nil
    static func halfKana(_ c: UInt32) -> [UInt32]? {
        let h = halfOf(c)
        if h != 0 { return [h] }
        switch c {
        case 0x30F4: return [0xFF73, halfDakuten] // ヴ → ｳﾞ
        case 0x30F7: return [0xFF9C, halfDakuten] // ヷ → ﾜﾞ
        case 0x30FA: return [0xFF66, halfDakuten] // ヺ → ｦﾞ
        case 0x309B, 0x3099: return [halfDakuten] // ゛・結合用の濁点
        case 0x309C, 0x309A: return [halfHandakuten] // ゜・結合用の半濁点
        default: break
        }
        // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
        if c >= 0x30AC && c <= 0x30C9 && isVoicedKa(c) {
            return [halfOf(c - 1), halfDakuten]
        }
        if c >= 0x30CF && c <= 0x30DD {
            let k = (c - 0x30CF) % 3
            let base = c - k
            if k == 1 { return [halfOf(base), halfDakuten] }
            if k == 2 { return [halfOf(base), halfHandakuten] }
        }
        return nil
    }

    /// カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
    private static func isVoicedKa(_ c: UInt32) -> Bool {
        if c <= 0x30C2 {
            return (c - 0x30AB) % 2 == 1
        }
        return c == 0x30C5 || c == 0x30C7 || c == 0x30C9
    }

    /// 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0
    static func combine(_ half: UInt32, _ mark: UInt32) -> UInt32 {
        if half < 0xFF61 { return 0 }
        let i = Int(half - 0xFF61)
        if i >= fullOfHalf.count { return 0 }
        let full = fullOfHalf[i]
        if mark == halfDakuten {
            if full == 0x30A6 { return 0x30F4 } // ウ → ヴ
            if full == 0x30EF { return 0x30F7 } // ワ → ヷ
            if full == 0x30F2 { return 0x30FA } // ヲ → ヺ
            if (full >= 0x30AB && full <= 0x30C1 && (full - 0x30AB) % 2 == 0)
                || full == 0x30C4 || full == 0x30C6 || full == 0x30C8 {
                return full + 1
            }
            if full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0 {
                return full + 1
            }
        } else if mark == halfHandakuten {
            if full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0 {
                return full + 2
            }
        }
        return 0
    }

    private static func isAsciiLetterOrDigit(_ a: UInt32) -> Bool {
        (a >= 0x30 && a <= 0x39) || (a >= 0x41 && a <= 0x5A) || (a >= 0x61 && a <= 0x7A)
    }

    /// 全角 → 半角。flags は alnum・symbol・space・kana の組み合わせ
    public static func toHankaku(_ s: String, flags: Int = Kana.all) -> String {
        var out: [UInt32] = []
        for c in codePoints(s) {
            if c >= 0xFF01 && c <= 0xFF5E {
                let a = c - 0xFEE0
                let isAlnum = isAsciiLetterOrDigit(a)
                if (isAlnum && flags & alnum != 0) || (!isAlnum && flags & symbol != 0) {
                    out.append(a)
                    continue
                }
            } else if c == 0x3000 {
                if flags & space != 0 {
                    out.append(0x20)
                    continue
                }
            } else if flags & kana != 0 {
                if let h = halfKana(c) {
                    out.append(contentsOf: h)
                    continue
                }
            }
            out.append(c)
        }
        return string(fromCodePoints: out)
    }

    /// 半角 → 全角。flags は alnum・symbol・space・kana の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる
    public static func toZenkaku(_ s: String, flags: Int = Kana.all) -> String {
        let cps = codePoints(s)
        var out: [UInt32] = []
        var i = 0
        while i < cps.count {
            let c = cps[i]
            i += 1
            if c >= 0x21 && c <= 0x7E {
                let isAlnum = isAsciiLetterOrDigit(c)
                if (isAlnum && flags & alnum != 0) || (!isAlnum && flags & symbol != 0) {
                    out.append(c + 0xFEE0)
                    continue
                }
            } else if c == 0x20 {
                if flags & space != 0 {
                    out.append(0x3000)
                    continue
                }
            } else if flags & kana != 0 && c >= 0xFF61 && c <= 0xFF9D {
                if i < cps.count {
                    let m = cps[i]
                    if m == halfDakuten || m == halfHandakuten {
                        let comb = combine(c, m)
                        if comb != 0 {
                            out.append(comb)
                            i += 1
                            continue
                        }
                    }
                }
                out.append(fullOfHalf[Int(c - 0xFF61)])
                continue
            } else if flags & kana != 0 && c == halfDakuten {
                out.append(0x309B) // ゛
                continue
            } else if flags & kana != 0 && c == halfHandakuten {
                out.append(0x309C) // ゜
                continue
            }
            out.append(c)
        }
        return string(fromCodePoints: out)
    }

    /// ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
    public static func hiraganaToKatakana(_ s: String) -> String {
        string(fromCodePoints: codePoints(s).map { hiraToKata($0) })
    }

    /// カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
    public static func katakanaToHiragana(_ s: String) -> String {
        string(fromCodePoints: codePoints(s).map { c in
            ((c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE) ? c - 0x60 : c
        })
    }

    static func hiraToKata(_ c: UInt32) -> UInt32 {
        if (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E {
            return c + 0x60
        }
        return c
    }
}
