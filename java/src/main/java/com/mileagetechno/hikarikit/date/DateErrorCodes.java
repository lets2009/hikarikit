package com.mileagetechno.hikarikit.date;

/** 日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class DateErrorCodes {
    private DateErrorCodes() {
    }

    /** 祝日の表にない年です */
    public static final String HOLIDAY_YEAR_OUT_OF_RANGE = "HK-DATE-0001";

    /** 日付が扱える範囲の外です */
    public static final String DATE_OUT_OF_RANGE = "HK-DATE-0002";

    /** 和暦で扱えない年です */
    public static final String WAREKI_OUT_OF_RANGE = "HK-DATE-0003";

    /** その元号の期間にない日です */
    public static final String OUTSIDE_ERA = "HK-DATE-0004";

    /** 和暦の年が不正です */
    public static final String BAD_ERA_YEAR = "HK-DATE-0005";

    /** 和暦として読めません */
    public static final String WAREKI_UNREADABLE = "HK-DATE-0006";

    /** 基準日が生年月日より前です */
    public static final String BASE_BEFORE_BIRTH = "HK-DATE-0007";

    /** 営業日が見つかりません */
    public static final String NO_BUSINESS_DAY = "HK-DATE-0008";

    /** 締め日・支払日の指定が不正です */
    public static final String BAD_PAYMENT_TERMS = "HK-DATE-0009";

    /** 何番目か、月の指定が不正です */
    public static final String BAD_NTH_OR_MONTH = "HK-DATE-0010";

    /** 年が 1〜9999 の外です */
    public static final String YEAR_OUT_OF_RANGE = "HK-DATE-0011";

    /** その月に、指定した番目の営業日はありません */
    public static final String NOT_ENOUGH_BUSINESS_DAYS = "HK-DATE-0012";

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    static final String LOOK_WAREKI_FORMAT = "date,style=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0";
    static final String LOOK_WAREKI_PARSE = "text|HK-DATE-0006=0";
    static final String LOOK_HOLIDAYS_NAME_OF = "date|HK-COM-0002=0 HK-DATE-0001=0";
    static final String LOOK_HOLIDAYS_IS_HOLIDAY = "date|HK-COM-0002=0 HK-DATE-0001=0";
    static final String LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY = "date|HK-COM-0002=0 HK-DATE-0001=0";
    static final String LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS = "date,n=|HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0";
    static final String LOOK_BUSINESS_CALENDAR_ADJUST = "date,mode=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0";
    static final String LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1";
    static final String LOOK_BUSINESS_CALENDAR_PAYMENT_DATE = "date,closing_day=,months_after=,pay_day=,mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-DATE-0009=1.2.3";
    static final String LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH = "year=,month=,n=|HK-DATE-0010=1.2 HK-DATE-0011=0 HK-DATE-0012=2";
    static final String LOOK_AGES_AGE = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1";
    static final String LOOK_AGES_SCHOOL_ENTRY_YEAR = "birth|HK-COM-0002=0";
}
