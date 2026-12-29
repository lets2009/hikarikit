/// 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
///
/// - 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
/// - 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）
public enum KanjiNumbers {

    private static let digits = Array("〇一二三四五六七八九")
    private static let groupUnits = ["", "万", "億", "兆"]
    private static let max = 10_000_000_000_000_000

    /// 漢数字。0 は「零」
    public static func toKanji(_ n: Int) throws -> String { do {
        return try build(n, daiji: false)
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_KANJI_NUMBERS_TO_KANJI, [n])
        }
    }

    /// 大字（壱 弐 参 拾）。0 は「零」
    public static func toDaiji(_ n: Int) throws -> String { do {
        return try build(n, daiji: true)
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_KANJI_NUMBERS_TO_DAIJI, [n])
        }
    }

    /// 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上）
    public static func receiptAmount(_ n: Int) throws -> String { do {
        if n <= 0 || n >= max {
            throw HikariKitMoneyError("金額が範囲外です（1 以上 1 京未満）", errorCode: MoneyErrorCodes.receiptAmountOutOfRange)
        }
        return "金" + (try toDaiji(n)) + "円也"
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, [n])
        }
    }

    /// 3 桁区切り（-1234567 → -1,234,567）
    public static func withCommas(_ n: Int) throws -> String { do {
        if n == Int.min {
            throw HikariKitMoneyError("範囲外です", errorCode: ComErrorCodes.int64Min)
        }
        let s = Array(String(n < 0 ? -n : n))
        var out = ""
        let first = s.count % 3 == 0 ? 3 : s.count % 3
        out += String(s[0..<first])
        var i = first
        while i < s.count {
            out += "," + String(s[i..<i + 3])
            i += 3
        }
        return (n < 0 ? "-" : "") + out
        } catch let lookError {
            throw lookAt(lookError, MoneyErrorCodes.LOOK_KANJI_NUMBERS_WITH_COMMAS, [n])
        }
    }

    private static func build(_ n: Int, daiji: Bool) throws -> String {
        if n < 0 || n >= max {
            throw HikariKitMoneyError("範囲外です（0 以上 1 京未満）", errorCode: MoneyErrorCodes.kanjiOutOfRange)
        }
        if n == 0 {
            return "零"
        }
        var sb = ""
        let pow = [1, 10_000, 100_000_000, 1_000_000_000_000]
        let vals = [1000, 100, 10, 1]
        let units = ["千", "百", "十", ""]
        for gi in stride(from: 3, through: 0, by: -1) {
            let g = n / pow[gi] % 10000
            if g == 0 {
                continue
            }
            for k in 0..<4 {
                let d = g / vals[k] % 10
                if d == 0 {
                    continue
                }
                if !(d == 1 && k < 3 && !daiji) {
                    sb.append(digit(d, daiji: daiji))
                }
                sb += (daiji && k == 2) ? "拾" : units[k]
            }
            sb += groupUnits[gi]
        }
        return sb
    }

    private static func digit(_ d: Int, daiji: Bool) -> Character {
        if daiji {
            switch d {
            case 1: return "壱"
            case 2: return "弐"
            case 3: return "参"
            default: break
            }
        }
        return digits[d]
    }
}
