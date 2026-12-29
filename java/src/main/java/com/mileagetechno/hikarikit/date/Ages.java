package com.mileagetechno.hikarikit.date;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.time.LocalDate;
import java.util.Objects;

/** 年齢・学年 */
public final class Ages {
    private Ages() {
    }

    /**
     * 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
     * 基準日が生年月日より前なら INVALID。
     */
    public static int age(LocalDate birth, LocalDate on) {
        try {
            return implAge(birth, on);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_AGES_AGE, new Object[] {birth, on});
        }
    }

    private static int implAge(LocalDate birth, LocalDate on) {
        Objects.requireNonNull(birth, "birth");
        Objects.requireNonNull(on, "on");
        if (on.isBefore(birth)) {
            throw new HikariKitDateException(HikariKitDateException.Kind.INVALID, DateErrorCodes.BASE_BEFORE_BIRTH, "基準日が生年月日より前です");
        }
        int age = on.getYear() - birth.getYear();
        if (on.getMonthValue() * 100 + on.getDayOfMonth() < birth.getMonthValue() * 100 + birth.getDayOfMonth()) {
            age--;
        }
        return age;
    }

    /** 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる */
    public static int schoolEntryYear(LocalDate birth) {
        try {
            return implSchoolEntryYear(birth);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_AGES_SCHOOL_ENTRY_YEAR, new Object[] {birth});
        }
    }

    private static int implSchoolEntryYear(LocalDate birth) {
        Objects.requireNonNull(birth, "birth");
        int md = birth.getMonthValue() * 100 + birth.getDayOfMonth();
        return md <= 401 ? birth.getYear() + 6 : birth.getYear() + 7;
    }
}
