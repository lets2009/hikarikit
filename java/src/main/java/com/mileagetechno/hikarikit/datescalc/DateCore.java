package com.mileagetechno.hikarikit.datescalc;

import com.mileagetechno.hikarikit.date.DateErrorCodes;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.date.HikariKitDateException.Kind;
import com.mileagetechno.hikarikit.date.Holidays;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.Map;

/**
 * 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。内部用で、公開 API ではない
 * （ほかのパッケージから使うために public にしてある）。
 *
 * <p>日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・時刻・地域設定には頼らない）。
 * 公開の関数は {@link LocalDate} で受け渡し、境目（{@link #ordOf}・{@link #dateOf}）だけで通日と変換する。
 */
public final class DateCore {
    private DateCore() {
    }

    /** 一覧の要素・営業日を探す日数の上限 */
    public static final int LIST_LIMIT = 3700;
    /** 祝日の範囲（年） */
    public static final int HOL_MIN = 1955;
    public static final int HOL_MAX = 2099;
    /** 和暦の範囲（年） */
    public static final int WAREKI_MIN_YEAR = 1873;
    public static final int WAREKI_MAX_YEAR = 2099;
    public static final int MIN_ORD = 1;
    /** 9999-12-31 */
    public static final int MAX_ORD = 3652059;
    private static final int[] CUM = {0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334};

    // ---- エラー
    public static HikariKitCalcException rangeError() {
        return new HikariKitCalcException(Kind.RANGE, DateErrorCodes.DATE_OUT_OF_RANGE, "日付が範囲外です");
    }

    public static HikariKitCalcException rangeError(String message) {
        return new HikariKitCalcException(Kind.RANGE, DateErrorCodes.DATE_OUT_OF_RANGE, message);
    }

    public static HikariKitCalcException rangeError(String message, String code) {
        return new HikariKitCalcException(Kind.RANGE, code, message);
    }

    public static HikariKitCalcException invalid() {
        return new HikariKitCalcException(Kind.INVALID, "不正な値です");
    }

    public static HikariKitCalcException invalid(String message) {
        return new HikariKitCalcException(Kind.INVALID, message);
    }

    public static HikariKitCalcException invalid(String message, String code) {
        return new HikariKitCalcException(Kind.INVALID, code, message);
    }

    public static HikariKitCalcException parseError() {
        return new HikariKitCalcException(Kind.PARSE, "読み取れません");
    }

    public static HikariKitCalcException parseError(String message, String code) {
        return new HikariKitCalcException(Kind.PARSE, code, message);
    }

    // ---- 暦
    public static boolean isLeap(long y) {
        return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    }

    public static int dim(long y, int m) {
        if (m == 2) {
            return isLeap(y) ? 29 : 28;
        }
        return (m == 4 || m == 6 || m == 9 || m == 11) ? 30 : 31;
    }

    /** 年月日 → 通日（0001-01-01 = 1）。年が大きくてもあふれないよう long で返す。 */
    public static long toOrdL(long y, int m, int d) {
        long y1 = y - 1;
        return y1 * 365 + Math.floorDiv(y1, 4L) - Math.floorDiv(y1, 100L) + Math.floorDiv(y1, 400L) + CUM[m - 1]
                + (m > 2 && isLeap(y) ? 1 : 0) + d;
    }

    public static int toOrd(int y, int m, int d) {
        return (int) toOrdL(y, m, d);
    }

    /** 通日 → {年, 月, 日} */
    public static int[] fromOrd(int n) {
        int n0 = n - 1;
        int q400 = Math.floorDiv(n0, 146097);
        int r = Math.floorMod(n0, 146097);
        int q100 = Math.min(r / 36524, 3);
        r -= q100 * 36524;
        int q4 = r / 1461;
        r = r % 1461;
        int q1 = Math.min(r / 365, 3);
        r -= q1 * 365;
        int y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1;
        int m = 1;
        while (r >= dim(y, m)) {
            r -= dim(y, m);
            m++;
        }
        return new int[] {y, m, r + 1};
    }

    /** ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜 */
    public static int isoWd(int n) {
        return Math.floorMod(n - 1, 7) + 1;
    }

    /** 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE） */
    public static int chk(long n) {
        if (n < MIN_ORD || n > MAX_ORD) {
            throw rangeError();
        }
        return (int) n;
    }

    /** {@link LocalDate} → 通日（0001〜9999 年の外は RANGE） */
    public static int ordOf(LocalDate d) {
        if (d == null) {
            throw new NullPointerException("date");
        }
        int y = d.getYear();
        if (y < 1 || y > 9999) {
            throw rangeError();
        }
        return toOrd(y, d.getMonthValue(), d.getDayOfMonth());
    }

    /** 通日 → {@link LocalDate}（範囲外は RANGE） */
    public static LocalDate dateOf(long n) {
        int[] v = fromOrd(chk(n));
        return LocalDate.of(v[0], v[1], v[2]);
    }

    private static String pad(long v, int w) {
        String s = Long.toString(v);
        StringBuilder sb = new StringBuilder();
        for (int i = s.length(); i < w; i++) {
            sb.append('0');
        }
        return sb.append(s).toString();
    }

    /** 0 埋めの整数（ロケールに左右されない） */
    public static String zpad(long v, int w) {
        return pad(v, w);
    }

    public static String fmtDate(int n) {
        int[] v = fromOrd(n);
        return pad(v[0], 4) + "-" + pad(v[1], 2) + "-" + pad(v[2], 2);
    }

    /** 半角の 0〜9 だけの 1 文字以上の並びか */
    public static boolean isDig(String s) {
        if (s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** 半角の数字だけの文字列を int にする（10 桁以上は Integer.MAX_VALUE にそろえる。桁数の検査に使う） */
    public static int digVal(String s) {
        if (s.length() > 9) {
            return Integer.MAX_VALUE;
        }
        return Integer.parseInt(s);
    }

    /** {@code YYYY-MM-DD}（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。 */
    public static int parseIso(String s) {
        if (s.length() != 10 || s.charAt(4) != '-' || s.charAt(7) != '-' || !isDig(s.substring(0, 4))
                || !isDig(s.substring(5, 7)) || !isDig(s.substring(8))) {
            throw invalid("YYYY-MM-DD の形ではありません", DatesCalcErrorCodes.DATE_FORMAT);
        }
        int y = digVal(s.substring(0, 4));
        int m = digVal(s.substring(5, 7));
        int d = digVal(s.substring(8));
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)) {
            throw invalid("存在しない日付です", ComErrorCodes.NO_SUCH_DATE);
        }
        return toOrd(y, m, d);
    }

    /** {@code YYYY-MM} → {年, 月}。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。 */
    public static int[] parseYm(String s) {
        if (s.length() != 7 || s.charAt(4) != '-' || !isDig(s.substring(0, 4)) || !isDig(s.substring(5))) {
            throw invalid("YYYY-MM の形ではありません", DatesCalcErrorCodes.YEAR_MONTH_FORMAT);
        }
        int y = digVal(s.substring(0, 4));
        int m = digVal(s.substring(5));
        if (m < 1 || m > 12) {
            throw invalid("月は 1〜12 です", DatesCalcErrorCodes.BAD_MONTH);
        }
        if (y < 1) {
            throw rangeError();
        }
        return new int[] {y, m};
    }

    public static String fmtYm(int y, int m) {
        return pad(y, 4) + "-" + pad(m, 2);
    }

    /** 年月に k か月を足す → {年, 月}（1〜9999 年の外は RANGE） */
    public static int[] ymAdd(int y, int m, long k) {
        long t = (long) y * 12 + (m - 1) + k;
        long y2 = Math.floorDiv(t, 12L);
        int m2 = (int) Math.floorMod(t, 12L) + 1;
        if (y2 < 1 || y2 > 9999) {
            throw rangeError();
        }
        return new int[] {(int) y2, m2};
    }

    public static void needYear(long y) {
        if (y < 1 || y > 9999) {
            throw rangeError("年は 1〜9999 です", DateErrorCodes.YEAR_OUT_OF_RANGE);
        }
    }

    public static void needMonth(int m) {
        if (m < 1 || m > 12) {
            throw invalid("月は 1〜12 です", DatesCalcErrorCodes.BAD_MONTH);
        }
    }

    // ---- 曜日の名前
    public static final String WD_KANJI = "月火水木金土日";
    public static final String[] WD_EN3 = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"};
    public static final String[] WD_EN = {"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"};

    // ---- 元号
    /** 元号の 1 行（名前・略記の英字・1 文字・初日・末日。末日の無い令和は 0）。 */
    public static final class EraRow {
        public final String name;
        public final String abbr;
        public final String one;
        public final int first;
        /** 末日（無ければ 0） */
        public final int last;

        EraRow(String name, String abbr, String one, int first, int last) {
            this.name = name;
            this.abbr = abbr;
            this.one = one;
            this.first = first;
            this.last = last;
        }

        public boolean hasLast() {
            return last != 0;
        }
    }

    public static final EraRow[] ERAS = {
        new EraRow("明治", "M", "明", toOrd(1868, 1, 25), toOrd(1912, 7, 29)),
        new EraRow("大正", "T", "大", toOrd(1912, 7, 30), toOrd(1926, 12, 24)),
        new EraRow("昭和", "S", "昭", toOrd(1926, 12, 25), toOrd(1989, 1, 7)),
        new EraRow("平成", "H", "平", toOrd(1989, 1, 8), toOrd(2019, 4, 30)),
        new EraRow("令和", "R", "令", toOrd(2019, 5, 1), 0),
    };
    public static final int WAREKI_MIN_ORD = toOrd(WAREKI_MIN_YEAR, 1, 1);
    public static final int WAREKI_MAX_ORD = toOrd(WAREKI_MAX_YEAR, 12, 31);

    /** 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE） */
    public static EraRow eraOfOrd(int n) {
        if (n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD) {
            throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE);
        }
        for (int i = ERAS.length - 1; i > 0; i--) {
            if (n >= ERAS[i].first) {
                return ERAS[i];
            }
        }
        return ERAS[0]; // WAREKI_MIN_ORD 以後なので最初の元号
    }

    /** 元号の年（元年は 1） */
    public static int eraYear(int n, EraRow e) {
        return fromOrd(n)[0] - fromOrd(e.first)[0] + 1;
    }

    // ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
    private static final Map<Integer, String> HOL_CACHE = new HashMap<Integer, String>();
    private static final String NONE = "";

    /** 祝日の名前。祝日でなければ null。1955〜2099 年の外は RANGE。 */
    public static String holidayName(int n) {
        synchronized (HOL_CACHE) {
            String c = HOL_CACHE.get(n);
            if (c != null) {
                return c.isEmpty() ? null : c;
            }
        }
        int[] v = fromOrd(n);
        if (v[0] < HOL_MIN || v[0] > HOL_MAX) {
            throw rangeError("祝日は 1955〜2099 年だけです", DateErrorCodes.HOLIDAY_YEAR_OUT_OF_RANGE);
        }
        String name = Holidays.nameOf(LocalDate.of(v[0], v[1], v[2]));
        synchronized (HOL_CACHE) {
            if (HOL_CACHE.size() > 20000) {
                HOL_CACHE.clear();
            }
            HOL_CACHE.put(n, name == null ? NONE : name);
        }
        return name;
    }
}
