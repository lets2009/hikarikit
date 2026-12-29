/*
 * JP Hikari Kit 日付モジュール（C 版） 実装
 * 仕様は uf_date.h と docs/date.md を参照。
 */
#include "uf_date.h"
#include "uf_error.h"
#include "uf_com_errors.h"
#include "uf_date_errors.h"
#include "uf_error.h"

#include <limits.h>
#include <stdio.h>
#include <string.h>
#include "uf_look.h"
#include "uf_date_look.h"

/* =================================================================== */
/* 基本                                                                */
/* =================================================================== */

int uf_is_leap_year(int y)
{
    return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
}

int uf_days_in_month(int y, int m)
{
    static const int days[12] = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31};
    if (m < 1 || m > 12) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if (m == 2 && uf_is_leap_year(y)) return 29;
    return days[m - 1];
}

int uf_date_valid(int y, int m, int d)
{
    if (y < 1 || y > 9999 || m < 1 || m > 12 || d < 1) return 0;
    return d <= uf_days_in_month(y, m);
}

/* Howard Hinnant の days_from_civil。1970-01-01 = 0 */
long uf_to_serial(int y, int m, int d)
{
    long yy = (long)y - (m <= 2 ? 1 : 0);
    long era = (yy >= 0 ? yy : yy - 399) / 400;
    long yoe = yy - era * 400;
    long mp = ((long)m + 9) % 12;
    long doy = (153 * mp + 2) / 5 + d - 1;
    long doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    return era * 146097 + doe - 719468;
}

void uf_from_serial(long serial, int *y, int *m, int *d)
{
    long z = (serial > LONG_MAX / 2 ? LONG_MAX / 2 : (serial < LONG_MIN / 2 ? LONG_MIN / 2 : serial)) + 719468;
    long era = (z >= 0 ? z : z - 146096) / 146097;
    long doe = z - era * 146097;
    long yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
    long doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    long mp = (5 * doy + 2) / 153;
    long dd = doy - (153 * mp + 2) / 5 + 1;
    long mm = mp < 10 ? mp + 3 : mp - 9;
    long yy = yoe + era * 400 + (mm <= 2 ? 1 : 0);
    *y = (int)yy;
    *m = (int)mm;
    *d = (int)dd;
}

int uf_weekday(int y, int m, int d)
{
    long s;
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    s = uf_to_serial(y, m, d);
    /* 1970-01-01 は木曜(4) */
    return (int)(((s % 7) + 7 + 4) % 7);
}

#define UF_SERIAL_MIN (-719162L) /* 0001-01-01 */
#define UF_SERIAL_MAX (2932896L) /* 9999-12-31 */

int uf_add_days(int y, int m, int d, long n, int *oy, int *om, int *od)
{
    long s;
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    s = uf_to_serial(y, m, d);
    if ((n > 0 && s > UF_SERIAL_MAX - n) || (n < 0 && s < UF_SERIAL_MIN - n)) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    uf_from_serial(s + n, oy, om, od);
    return UF_OK;
}

/* (y,m,d) の比較用キー */
static long ymd_key(int y, int m, int d) { return (long)y * 10000L + m * 100L + d; }

/* =================================================================== */
/* 和暦                                                                */
/* =================================================================== */

typedef struct {
    const char *name;
    char letter;
    int y, m, d; /* 開始日 */
} era_info;

static const era_info ERAS[6] = {
    {NULL, 0, 0, 0, 0},
    {"明治", 'M', 1868, 1, 25},
    {"大正", 'T', 1912, 7, 30},
    {"昭和", 'S', 1926, 12, 25},
    {"平成", 'H', 1989, 1, 8},
    {"令和", 'R', 2019, 5, 1},
};
#define ERA_COUNT 5
/* 本ライブラリが扱う最初の日（グレゴリオ暦の採用日） */
#define WAREKI_MIN_KEY 18730101L

const char *uf_era_name(int era)
{
    return (era >= 1 && era <= ERA_COUNT) ? ERAS[era].name : NULL;
}

char uf_era_letter(int era)
{
    return (era >= 1 && era <= ERA_COUNT) ? ERAS[era].letter : 0;
}

static long era_start_key(int era) { return ymd_key(ERAS[era].y, ERAS[era].m, ERAS[era].d); }

int uf_wareki_from_date(int y, int m, int d, int *era, int *era_year)
{
    int e;
    long k;
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    k = ymd_key(y, m, d);
    if (k < WAREKI_MIN_KEY) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    for (e = ERA_COUNT; e >= 1; e--) {
        if (k >= era_start_key(e)) {
            *era = e;
            *era_year = y - ERAS[e].y + 1;
            return UF_OK;
        }
    }
    return uf_fail(UF_ERR_RANGE, NULL); /* 元号の表の更新に備えた守り */
}

int uf_date_from_wareki(int era, int era_year, int m, int d, int *oy, int *om, int *od)
{
    int y, e2, ey2;
    if (era < 1 || era > ERA_COUNT) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    if (era_year < 1) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_ERA_YEAR);
    if (era_year > 9999 - ERAS[era].y + 1) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_ERA_YEAR);
    y = ERAS[era].y + era_year - 1;
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if (ymd_key(y, m, d) < WAREKI_MIN_KEY) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    /* 逆変換して同じ元号・年になるか（＝その元号の期間内か） */
    if (uf_wareki_from_date(y, m, d, &e2, &ey2) != UF_OK || e2 != era || ey2 != era_year)
        return uf_fail(UF_ERR_INVALID, UF_DATE_E_OUTSIDE_ERA);
    *oy = y;
    *om = m;
    *od = d;
    return UF_OK;
}

static int uf_wareki_format_body(int y, int m, int d, int style, char *buf, size_t bufsize)
{
    int era, ey, rc, n;
    char year_part[16];
    if (buf == NULL || bufsize == 0) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    buf[0] = '\0';
    /* 列挙の番号の検査は範囲の検査より先（docs/boundary-rules.md の 4） */
    if (style != UF_WAREKI_KANJI && style != UF_WAREKI_KANJI_NUM && style != UF_WAREKI_ALPHA
        && style != UF_WAREKI_ALPHA_PAD) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    rc = uf_wareki_from_date(y, m, d, &era, &ey);
    if (rc != UF_OK) return rc;
    switch (style) {
    case UF_WAREKI_KANJI:
        if (ey == 1) strcpy(year_part, "元");
        else snprintf(year_part, sizeof year_part, "%d", ey);
        n = snprintf(buf, bufsize, "%s%s年%d月%d日", ERAS[era].name, year_part, m, d);
        break;
    case UF_WAREKI_KANJI_NUM:
        n = snprintf(buf, bufsize, "%s%d年%d月%d日", ERAS[era].name, ey, m, d);
        break;
    case UF_WAREKI_ALPHA:
        n = snprintf(buf, bufsize, "%c%d.%d.%d", ERAS[era].letter, ey, m, d);
        break;
    default:   /* UF_WAREKI_ALPHA_PAD（style は上で検査済み） */
        n = snprintf(buf, bufsize, "%c%02d.%02d.%02d", ERAS[era].letter, ey, m, d);
        break;
    }
    if (n < 0 || (size_t)n >= bufsize) {
        buf[0] = '\0';
        return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    }
    return UF_OK;
}

int uf_wareki_format(int y, int m, int d, int style, char *buf, size_t bufsize)
{
    int rc = uf_wareki_format_body(y, m, d, style, buf, bufsize);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_WAREKI_FORMAT, "di", (int)style);
    return rc;
}

/* --- 読み取り ------------------------------------------------------- */

/* 全角の英数字・記号を半角に、空白を取り除いた文字列を作る。
 * 漢字（元号・年月日・元）はそのまま残す。 */
static int normalize_input(const char *s, char *out, size_t outsize)
{
    const unsigned char *p = (const unsigned char *)s;
    size_t o = 0;
    while (*p) {
        unsigned char c = *p;
        if (c == ' ' || c == '\t' || c == '\r' || c == '\n') { p++; continue; }
        /* U+3000 全角空白 E3 80 80 */
        if (c == 0xE3 && p[1] == 0x80 && p[2] == 0x80) { p += 3; continue; }
        /* U+FF01〜U+FF5E 全角 ASCII: EF BC 81〜BF, EF BD 80〜9E */
        if (c == 0xEF && (p[1] == 0xBC || p[1] == 0xBD) && p[2] >= 0x80 && p[2] <= 0xBF) {
            unsigned cp = 0xFF00u + ((p[1] == 0xBC) ? 0u : 0x40u) + (p[2] - 0x80u);
            if (cp >= 0xFF01 && cp <= 0xFF5E) {
                if (o + 1 >= outsize) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);
                out[o++] = (char)(cp - 0xFF01 + 0x21);
                p += 3;
                continue;
            }
        }
        if (o + 1 >= outsize) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);
        out[o++] = (char)c;
        p++;
    }
    out[o] = '\0';
    return UF_OK;
}

static int starts_with(const char *s, const char *prefix)
{
    return strncmp(s, prefix, strlen(prefix)) == 0;
}

/* 数字列を読む（最大 4 桁）。読めた桁数を返す */
static int read_number(const char **pp, int *value)
{
    const char *p = *pp;
    int v = 0, n = 0;
    while (*p >= '0' && *p <= '9') {
        if (n >= 4) return 0;
        v = v * 10 + (*p - '0');
        p++;
        n++;
    }
    if (n == 0) return 0;
    *pp = p;
    *value = v;
    return n;
}

/* 区切り（年/月 または . / -）を読む。kanji は "年" / "月"。
 * 返り値: 1=漢字, 2=記号, 0=なし */
static int read_separator(const char **pp, const char *kanji)
{
    const char *p = *pp;
    if (starts_with(p, kanji)) { *pp = p + strlen(kanji); return 1; }
    if (*p == '.' || *p == '/' || *p == '-') { *pp = p + 1; return 2; }
    return 0;
}

static int uf_wareki_parse_body(const char *s, int *oy, int *om, int *od)
{
    static const char *const SHORT_KANJI[6] = {NULL, "明", "大", "昭", "平", "令"};
    char buf[128];
    const char *p;
    int era = 0, ey = 0, m = 0, d = 0, e, sep1, sep2;

    if (s == NULL) return uf_fail(UF_ERR_PARSE, UF_COM_E_NULL_ARGUMENT);
    if (normalize_input(s, buf, sizeof buf) != UF_OK) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);
    if (strlen(buf) == 7 && strspn(buf, "0123456789") == 7 && buf[0] >= '1' && buf[0] <= '5') {
        /* 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える */
        char t[16];
        sprintf(t, "%c%.2s.%.2s.%.2s", ERAS[buf[0] - '0'].letter, buf + 1, buf + 3, buf + 5);
        strcpy(buf, t);
    }
    p = buf;

    /* 元号 */
    for (e = 1; e <= ERA_COUNT && era == 0; e++) {
        if (starts_with(p, ERAS[e].name)) { era = e; p += strlen(ERAS[e].name); }
    }
    for (e = 1; e <= ERA_COUNT && era == 0; e++) {
        if (starts_with(p, SHORT_KANJI[e])) { era = e; p += strlen(SHORT_KANJI[e]); }
    }
    for (e = 1; e <= ERA_COUNT && era == 0; e++) {
        if (*p == ERAS[e].letter || *p == ERAS[e].letter + ('a' - 'A')) { era = e; p++; }
    }
    if (era == 0) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);

    /* 年（数字 または 元） */
    if (starts_with(p, "元")) { ey = 1; p += strlen("元"); }
    else if (!read_number(&p, &ey)) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);

    sep1 = read_separator(&p, "年");
    if (sep1 == 0) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);
    if (!read_number(&p, &m)) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);
    sep2 = read_separator(&p, "月");
    if (sep2 == 0 || sep1 != sep2) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE); /* 「年」と「.」の混在は不可 */
    if (!read_number(&p, &d)) return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);
    if (sep1 == 1 && starts_with(p, "日")) p += strlen("日");
    if (*p != '\0') return uf_fail(UF_ERR_PARSE, UF_DATE_E_WAREKI_UNREADABLE);

    return uf_date_from_wareki(era, ey, m, d, oy, om, od);
}

int uf_wareki_parse(const char *s, int *oy, int *om, int *od)
{
    int rc = uf_wareki_parse_body(s, oy, om, od);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_WAREKI_PARSE, "s", s);
    return rc;
}

/* =================================================================== */
/* 祝日                                                                */
/* =================================================================== */

/* 第 n 月曜日 */
static int nth_monday(int y, int m, int n)
{
    int w1 = uf_weekday(y, m, 1);
    int first = 1 + (8 - w1) % 7; /* 最初の月曜 */
    return first + (n - 1) * 7;
}

/* 春分日・秋分日（1900〜2099 年で有効な近似式）。
 * (y-1983)/4 等は 0 方向への切り捨て（C の整数除算）で内閣府の表と一致する。 */
static int vernal_equinox(int y)
{
    if (y <= 1979) return (int)(20.8357 + 0.242194 * (y - 1980) - (double)((y - 1983) / 4));
    return (int)(20.8431 + 0.242194 * (y - 1980) - (double)((y - 1980) / 4));
}

static int autumnal_equinox(int y)
{
    if (y <= 1979) return (int)(23.2588 + 0.242194 * (y - 1980) - (double)((y - 1983) / 4));
    return (int)(23.2488 + 0.242194 * (y - 1980) - (double)((y - 1980) / 4));
}

/* 国民の祝日（振替休日・国民の休日を除く）の名称。無ければ NULL。
 * 範囲 1955〜2099 年を前提とする。 */
static const char *national_holiday(int y, int m, int d)
{
    switch (m) {
    case 1:
        if (d == 1) return "元日";
        if (y <= 1999 ? d == 15 : d == nth_monday(y, 1, 2)) return "成人の日";
        break;
    case 2:
        if (d == 11 && y >= 1967) return "建国記念の日";
        if (d == 23 && y >= 2020) return "天皇誕生日";
        if (y == 1989 && d == 24) return "大喪の礼";
        break;
    case 3:
        if (d == vernal_equinox(y)) return "春分の日";
        break;
    case 4:
        if (d == 29) return y <= 1988 ? "天皇誕生日" : (y <= 2006 ? "みどりの日" : "昭和の日");
        if (y == 1959 && d == 10) return "結婚の儀";
        break;
    case 5:
        if (d == 3) return "憲法記念日";
        if (d == 4 && y >= 2007) return "みどりの日";
        if (d == 5) return "こどもの日";
        if (y == 2019 && d == 1) return "休日（祝日扱い）";
        break;
    case 6:
        if (y == 1993 && d == 9) return "結婚の儀";
        break;
    case 7:
        if (y == 2020) { if (d == 23) return "海の日"; if (d == 24) return "スポーツの日"; break; }
        if (y == 2021) { if (d == 22) return "海の日"; if (d == 23) return "スポーツの日"; break; }
        if (y >= 1996 && y <= 2002 && d == 20) return "海の日";
        if (y >= 2003 && d == nth_monday(y, 7, 3)) return "海の日";
        break;
    case 8:
        if (y == 2020) { if (d == 10) return "山の日"; break; }
        if (y == 2021) { if (d == 8) return "山の日"; break; }
        if (y >= 2016 && d == 11) return "山の日";
        break;
    case 9:
        if (d == autumnal_equinox(y)) return "秋分の日";
        if (y >= 1966 && y <= 2002 && d == 15) return "敬老の日";
        if (y >= 2003 && d == nth_monday(y, 9, 3)) return "敬老の日";
        break;
    case 10:
        if (y == 2020 || y == 2021) break; /* 五輪の年は 7 月へ移動 */
        if (y >= 1966 && y <= 1999 && d == 10) return "体育の日";
        if (y >= 2000 && d == nth_monday(y, 10, 2)) {
            if (y <= 2018) return "体育の日";
            if (y == 2019) return "体育の日（スポーツの日）";
            return "スポーツの日";
        }
        if (y == 2019 && d == 22) return "休日（祝日扱い）";
        break;
    case 11:
        if (d == 3) return "文化の日";
        if (d == 23) return "勤労感謝の日";
        if (y == 1990 && d == 12) return "即位礼正殿の儀";
        break;
    case 12:
        if (d == 23 && y >= 1989 && y <= 2018) return "天皇誕生日";
        break;
    }
    return NULL;
}

static int in_holiday_range(int y) { return y >= UF_HOLIDAY_MIN_YEAR && y <= UF_HOLIDAY_MAX_YEAR; }

/* 範囲の端（1954-12-31 / 2100-01-01）でも呼べるよう、範囲外は「祝日なし」とみなす */
static const char *national_holiday_s(long serial)
{
    int y, m, d;
    uf_from_serial(serial, &y, &m, &d);
    if (!in_holiday_range(y)) return NULL;
    return national_holiday(y, m, d);
}

static int weekday_s(long serial) { return (int)(((serial % 7) + 7 + 4) % 7); }

#define SERIAL_19730412 1197L  /* 振替休日の始まり */
#define SERIAL_19851227 5839L  /* 国民の休日の始まり */
#define SERIAL_20070101 13514L /* 祝日法改正（振替・国民の休日の規定変更） */

const char *uf_holiday_name(int y, int m, int d)
{
    const char *name;
    long s, k;

    if (!uf_date_valid(y, m, d) || !in_holiday_range(y)) return NULL;
    name = national_holiday(y, m, d);
    if (name) return name;

    s = uf_to_serial(y, m, d);

    /* 振替休日: 日曜の祝日の代わり */
    if (s >= SERIAL_20070101 + 1) {
        /* 2007 年以降: 日曜の祝日のあと、最初の「祝日でない日」 */
        for (k = s - 1; national_holiday_s(k) != NULL; k--) {
            if (weekday_s(k) == 0 && k >= SERIAL_20070101) return "休日";
        }
    }
    if (s - 1 >= SERIAL_19730412 && s - 1 < SERIAL_20070101) {
        /* 2006 年まで: 日曜の祝日の翌日（翌日が祝日でなければ） */
        if (weekday_s(s - 1) == 0 && national_holiday_s(s - 1) != NULL) return "休日";
    }

    /* 国民の休日: 前日と翌日がともに祝日 */
    if (s >= SERIAL_19851227 && national_holiday_s(s - 1) && national_holiday_s(s + 1)) {
        if (s >= SERIAL_20070101 || weekday_s(s) != 0) return "休日";
    }
    return NULL;
}

static int uf_is_holiday_body(int y, int m, int d)
{
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if (!in_holiday_range(y)) return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    return uf_holiday_name(y, m, d) != NULL;
}

int uf_is_holiday(int y, int m, int d)
{
    int rc = uf_is_holiday_body(y, m, d);
    /* dates.holidays.name_of の失敗もこの関数（uf_holiday_name は失敗を返さない）。指定は dates.holidays.is_holiday（UF_DATE_LOOK_HOLIDAYS_IS_HOLIDAY）と同じ */
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_HOLIDAYS_NAME_OF, "d");
    return rc;
}

/* =================================================================== */
/* 営業日                                                              */
/* =================================================================== */

static int uf_is_business_day_body(const uf_calendar *cal, int y, int m, int d)
{
    unsigned f;
    int w;
    if (cal == NULL) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    f = cal->flags;
    w = uf_weekday(y, m, d);
    if ((f & UF_OFF_SAT) && w == 6) return 0;
    if ((f & UF_OFF_SUN) && w == 0) return 0;
    if ((f & UF_OFF_YEAREND) && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) return 0;
    if ((f & UF_OFF_BANK) && ((m == 12 && d == 31) || (m == 1 && d <= 3))) return 0;
    if (f & UF_OFF_HOLIDAY) {
        int h = uf_is_holiday(y, m, d);
        if (h < 0) return h;
        if (h) return 0;
    }
    if (cal->is_closed && cal->is_closed(y, m, d, cal->ctx)) return 0;
    return 1;
}

int uf_is_business_day(const uf_calendar *cal, int y, int m, int d)
{
    int rc = uf_is_business_day_body(cal, y, m, d);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, "d");
    return rc;
}

/* 休みが続きすぎる設定（全部休みなど）で止まらないための上限 */
#define UF_MAX_CONSECUTIVE_OFF 366

/* 1 日ずつ動いて、次の営業日を探す（step=+1/-1）。起点は含まない */
static int step_business(const uf_calendar *cal, int *y, int *m, int *d, int step)
{
    int i, rc;
    for (i = 0; i < UF_MAX_CONSECUTIVE_OFF; i++) {
        rc = uf_add_days(*y, *m, *d, step, y, m, d);
        if (rc != UF_OK) return rc;
        rc = uf_is_business_day(cal, *y, *m, *d);
        if (rc < 0) return rc;
        if (rc == 1) return UF_OK;
    }
    return uf_fail(UF_ERR_INVALID, UF_DATE_E_NO_BUSINESS_DAY);
}

static int uf_add_business_days_body(const uf_calendar *cal, int y, int m, int d, int n,
                         int *oy, int *om, int *od)
{
    int step = n >= 0 ? 1 : -1, rc;
    long i, cnt = n >= 0 ? n : -(long)n;
    if (cal == NULL) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    for (i = 0; i < cnt; i++) {
        rc = step_business(cal, &y, &m, &d, step);
        if (rc != UF_OK) return rc;
    }
    *oy = y;
    *om = m;
    *od = d;
    return UF_OK;
}

int uf_add_business_days(const uf_calendar *cal, int y, int m, int d, int n, int *oy, int *om, int *od)
{
    int rc = uf_add_business_days_body(cal, y, m, d, n, oy, om, od);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, "di", (int)n);
    return rc;
}

static int uf_adjust_business_day_body(const uf_calendar *cal, int y, int m, int d, int mode,
                           int *oy, int *om, int *od)
{
    int rc, ny = y, nm = m, nd = d;
    if (cal == NULL) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if (mode < UF_ADJ_NONE || mode > UF_ADJ_MODIFIED_PRECEDING) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    /* 寄せない（0）なら日付をそのまま返す。祝日の表は引かない（docs/boundary-rules.md の 1.4） */
    if (mode == UF_ADJ_NONE) {
        *oy = y; *om = m; *od = d;
        return UF_OK;
    }
    rc = uf_is_business_day(cal, y, m, d);
    if (rc < 0) return rc;
    if (rc == 1) {
        *oy = y; *om = m; *od = d;
        return UF_OK;
    }
    if (mode == UF_ADJ_FOLLOWING || mode == UF_ADJ_MODIFIED_FOLLOWING) {
        rc = step_business(cal, &ny, &nm, &nd, 1);
        if (rc == UF_OK && mode == UF_ADJ_MODIFIED_FOLLOWING && nm != m) {
            ny = y; nm = m; nd = d;
            rc = step_business(cal, &ny, &nm, &nd, -1);
        }
    } else {
        rc = step_business(cal, &ny, &nm, &nd, -1);
        if (rc == UF_OK && mode == UF_ADJ_MODIFIED_PRECEDING && nm != m) {
            ny = y; nm = m; nd = d;
            rc = step_business(cal, &ny, &nm, &nd, 1);
        }
    }
    if (rc != UF_OK) return rc;
    *oy = ny; *om = nm; *od = nd;
    return UF_OK;
}

int uf_adjust_business_day(const uf_calendar *cal, int y, int m, int d, int mode, int *oy, int *om, int *od)
{
    int rc = uf_adjust_business_day_body(cal, y, m, d, mode, oy, om, od);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_BUSINESS_CALENDAR_ADJUST, "di", (int)mode);
    return rc;
}

static int uf_count_business_days_body(const uf_calendar *cal,
                           int fy, int fm, int fd, int ty, int tm, int td, long *count)
{
    long a, b, s, c = 0;
    int sign = 1, y, m, d, rc;
    if (cal == NULL) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!uf_date_valid(fy, fm, fd) || !uf_date_valid(ty, tm, td)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    a = uf_to_serial(fy, fm, fd);
    b = uf_to_serial(ty, tm, td);
    if (a > b) { long t = a; a = b; b = t; sign = -1; }
    for (s = a; s <= b; s++) {
        uf_from_serial(s, &y, &m, &d);
        rc = uf_is_business_day(cal, y, m, d);
        if (rc < 0) return rc;
        c += rc;
    }
    *count = c * sign;
    return UF_OK;
}

int uf_count_business_days(const uf_calendar *cal, int fy, int fm, int fd, int ty, int tm, int td, long *count)
{
    int rc = uf_count_business_days_body(cal, fy, fm, fd, ty, tm, td, count);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, "dd");
    return rc;
}

static void add_months(int *y, int *m, int n)
{
    int idx = *y * 12 + (*m - 1) + n;
    *y = idx / 12;
    *m = idx % 12 + 1;
}

static int uf_payment_date_body(const uf_calendar *cal, int y, int m, int d,
                    int closing_day, int months_after, int pay_day, int adjust,
                    int *oy, int *om, int *od)
{
    int cy = y, cm = m, close, py, pm, pd, dim;
    if (cal == NULL) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (!uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if (adjust < UF_ADJ_NONE || adjust > UF_ADJ_MODIFIED_PRECEDING) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM); /* 列挙の番号が先（手本の実行役が先に読む） */
    if (closing_day < 0 || (closing_day > 31 && closing_day != 99) || pay_day < 0 || (pay_day > 31 && pay_day != 99) || months_after < 0 || months_after > 120) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_PAYMENT_TERMS);

    /* 締めの月を決める */
    dim = uf_days_in_month(y, m);
    close = (closing_day == 0 || closing_day > dim) ? dim : closing_day;
    if (d > close) add_months(&cy, &cm, 1);

    /* 支払いの月と日 */
    py = cy; pm = cm;
    add_months(&py, &pm, months_after);
    if (py > 9999) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    dim = uf_days_in_month(py, pm);
    pd = (pay_day == 0 || pay_day > dim) ? dim : pay_day;

    return uf_adjust_business_day(cal, py, pm, pd, adjust, oy, om, od);
}

int uf_payment_date(const uf_calendar *cal, int y, int m, int d, int closing_day, int months_after, int pay_day,
                    int adjust, int *oy, int *om, int *od)
{
    int rc = uf_payment_date_body(cal, y, m, d, closing_day, months_after, pay_day, adjust, oy, om, od);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, "diiii", (int)closing_day, (int)months_after, (int)pay_day, (int)adjust);
    return rc;
}

static int uf_nth_business_day_body(const uf_calendar *cal, int y, int m, int n,
                        int *oy, int *om, int *od)
{
    int dim, d, step, end, rc;
    long count = 0, target;
    if (cal == NULL) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (n == 0 || m < 1 || m > 12) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BAD_NTH_OR_MONTH);
    if (y < 1 || y > 9999) return uf_fail(UF_ERR_RANGE, UF_DATE_E_YEAR_OUT_OF_RANGE); /* n=0・月の誤り（INVALID）が先 */
    dim = uf_days_in_month(y, m);
    d = n > 0 ? 1 : dim;
    end = n > 0 ? dim + 1 : 0;
    step = n > 0 ? 1 : -1;
    target = n > 0 ? (long)n : -(long)n;
    for (; d != end; d += step) {
        rc = uf_is_business_day(cal, y, m, d);
        if (rc < 0) return rc;
        if (rc == 1 && ++count == target) {
            *oy = y; *om = m; *od = d;
            return UF_OK;
        }
    }
    return uf_fail(UF_ERR_INVALID, UF_DATE_E_NOT_ENOUGH_BUSINESS_DAYS);
}

int uf_nth_business_day(const uf_calendar *cal, int y, int m, int n, int *oy, int *om, int *od)
{
    int rc = uf_nth_business_day_body(cal, y, m, n, oy, om, od);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, "iii", (int)y, (int)m, (int)n);
    return rc;
}

/* =================================================================== */
/* 年齢                                                                */
/* =================================================================== */

static int uf_age_body(int by, int bm, int bd, int y, int m, int d)
{
    int age;
    if (!uf_date_valid(by, bm, bd) || !uf_date_valid(y, m, d)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if (ymd_key(y, m, d) < ymd_key(by, bm, bd)) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BASE_BEFORE_BIRTH);
    age = y - by;
    if (m * 100 + d < bm * 100 + bd) age--;
    return age;
}

int uf_age(int by, int bm, int bd, int y, int m, int d)
{
    int rc = uf_age_body(by, bm, bd, y, m, d);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_AGES_AGE, "dd");
    return rc;
}

static int uf_school_entry_year_body(int by, int bm, int bd)
{
    /* 答えは年の数（日付ではない）なので、9999-12-31 生まれでも 10006 を返す */
    if (!uf_date_valid(by, bm, bd)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    /* 4/2〜翌年4/1 生まれが同じ学年。4/1 生まれは前の学年 */
    return (bm * 100 + bd <= 401) ? by + 6 : by + 7;
}

int uf_school_entry_year(int by, int bm, int bd)
{
    int rc = uf_school_entry_year_body(by, bm, bd);
    if (rc < 0) UF_LOOK(UF_DATE_LOOK_AGES_SCHOOL_ENTRY_YEAR, "d");
    return rc;
}
