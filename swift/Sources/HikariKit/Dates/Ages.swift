/// 年齢・学年
public enum Ages {
    /// 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
    /// 基準日が生年月日より前なら INVALID。
    public static func age(birth: CalendarDate, on: CalendarDate) throws -> Int { do {
        if on < birth {
            throw HikariKitDateError(.invalid, "基準日が生年月日より前です", errorCode: DatesErrorCodes.baseBeforeBirth)
        }
        var age = on.year - birth.year
        if on.month * 100 + on.day < birth.month * 100 + birth.day {
            age -= 1
        }
        return age
        } catch let lookError {
            throw lookAt(lookError, DatesErrorCodes.LOOK_AGES_AGE, [birth, on])
        }
    }

    /// 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる
    public static func schoolEntryYear(birth: CalendarDate) -> Int {
        let md = birth.month * 100 + birth.day
        return md <= 401 ? birth.year + 6 : birth.year + 7
    }
}
