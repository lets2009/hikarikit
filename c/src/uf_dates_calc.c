/*
 * JP Hikari Kit 日付の計算モジュール（C 版） 実装
 * 仕様は uf_dates_calc.h と docs/dates-ext.md を参照。手本は Python 版 python/hikarikit/dates_calc/。
 */
#include "uf_dates_calc.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_date.h"
#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_date_errors.h"
#include "uf_dates_calc_errors.h"
#include "uf_look.h"
#include "uf_dates_calc_look.h"

typedef long long ll;

#define MAXO UF_CALC_MAX_ORD
#define HOL_MIN 1955
#define HOL_MAX 2099
#define WAREKI_MIN_YEAR 1873
#define WAREKI_MAX_YEAR 2099

/* ====================================================================== */
/* 部品                                                                   */
/* ====================================================================== */

static const int CUM[12] = {0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334};

const char *const uf_calc_wd_kanji[7] = {"月", "火", "水", "木", "金", "土", "日"};
const char *const uf_calc_wd_en3[7] = {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"};
const char *const uf_calc_wd_en[7] = {"Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"};

/* 元号（初日・末日は通日。令和の末日は 0 = 無し） */
static const uf_calc_era_row ERAS[5] = {
    {"明治", "M", "明", 681932L, 698188L},
    {"大正", "T", "大", 698189L, 703449L},
    {"昭和", "S", "昭", 703450L, 726109L},
    {"平成", "H", "平", 726110L, 737179L},
    {"令和", "R", "令", 737180L, 0L},
};
#define WAREKI_MIN_ORD 683735L
#define WAREKI_MAX_ORD 766644L

long uf_calc_wareki_min_ord(void) { return WAREKI_MIN_ORD; }
long uf_calc_wareki_max_ord(void) { return WAREKI_MAX_ORD; }

const uf_calc_era_row *uf_calc_era_rows(size_t *n)
{
    if (n) *n = 5;
    return ERAS;
}

void uf_table_free(uf_table *t)
{
    size_t i;
    if (!t) return;
    if (t->cells) {
        for (i = 0; i < t->nrows * t->ncols; i++) free(t->cells[i]);
        free(t->cells);
    }
    t->cells = NULL;
    t->nrows = t->ncols = 0;
}

void uf_calc_free(void *p) { free(p); }

char *uf_calc_dup(const char *s)
{
    size_t n = strlen(s);
    char *p = (char *)malloc(n + 1);
    if (p) memcpy(p, s, n + 1);
    return p;
}

int uf_calc_put(char *buf, size_t size, const char *s)
{
    size_t n = strlen(s);
    if (!buf) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (size == 0) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);   /* 置き場の大きさ 0（INVALID のまま。BUFFER ではない） */
    if (n + 1 > size) { buf[0] = '\0'; return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL); }
    memcpy(buf, s, n + 1);
    return UF_OK;
}

int uf_calc_is_leap(ll y) { return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0; }

int uf_calc_dim(ll y, int m)
{
    if (m == 2) return uf_calc_is_leap(y) ? 29 : 28;
    return (m == 4 || m == 6 || m == 9 || m == 11) ? 30 : 31;
}

/* 日付が正しい前提の部品。正しくない月・極端な年を渡されても表の外を読まず、整数があふれないよう、
   月は 1〜12、年は ±CALC_Y_LIM に収めてから計算する（正しい日付の答えは変わらない。正しくない日付の答えは決めていない） */
#define CALC_Y_LIM 1000000000000000LL
#define CALC_N_LIM 1000000000000000000LL

static ll calc_clamp(ll v, ll lim) { return v < -lim ? -lim : (v > lim ? lim : v); }

long uf_calc_to_ord(ll y, int m, int d)
{
    int mi = m < 1 ? 1 : (m > 12 ? 12 : m);
    ll yc = calc_clamp(y, CALC_Y_LIM), y1 = yc - 1;
    return (long)(y1 * 365 + y1 / 4 - y1 / 100 + y1 / 400 + CUM[mi - 1] + (mi > 2 && uf_calc_is_leap(yc) ? 1 : 0) + d);
}

void uf_calc_from_ord(long n, ll *y, int *m, int *d)
{
    ll n0 = calc_clamp((ll)n, CALC_N_LIM) - 1, q400 = n0 / 146097, r = n0 % 146097, q100, q4, q1, yy;
    int mm = 1;
    q100 = r / 36524;
    if (q100 > 3) q100 = 3;
    r -= q100 * 36524;
    q4 = r / 1461;
    r %= 1461;
    q1 = r / 365;
    if (q1 > 3) q1 = 3;
    r -= q1 * 365;
    yy = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1;
    while (r >= uf_calc_dim(yy, mm)) { r -= uf_calc_dim(yy, mm); mm++; }
    *y = yy;
    *m = mm;
    *d = (int)r + 1;
}

int uf_calc_iso_wd(long n) { return (int)((calc_clamp((ll)n, CALC_N_LIM) - 1) % 7) + 1; }

int uf_calc_ord_of(uf_ymd d, long *ord)
{
    if (d.y < 1 || d.y > 9999 || d.m < 1 || d.m > 12 || d.d < 1 || d.d > uf_calc_dim(d.y, d.m)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    *ord = uf_calc_to_ord(d.y, d.m, d.d);
    return UF_OK;
}

int uf_calc_date_of(ll ord, uf_ymd *out)
{
    ll y;
    int m, d;
    if (ord < UF_CALC_MIN_ORD || ord > MAXO) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    uf_calc_from_ord((long)ord, &y, &m, &d);
    out->y = (int)y;
    out->m = m;
    out->d = d;
    return UF_OK;
}

static int is_dig(char c) { return c >= '0' && c <= '9'; }

static int all_dig(const char *s, size_t from, size_t to)
{
    size_t i;
    for (i = from; i < to; i++) if (!is_dig(s[i])) return 0;
    return to > from;
}

static ll num_of(const char *s, size_t from, size_t to)
{
    ll v = 0;
    size_t i;
    for (i = from; i < to; i++) v = v * 10 + (s[i] - '0');
    return v;
}

int uf_calc_parse_iso(const char *s, long *ord)
{
    ll y, m, d;
    if (strlen(s) != 10 || s[4] != '-' || s[7] != '-' || !all_dig(s, 0, 4) || !all_dig(s, 5, 7) || !all_dig(s, 8, 10))
        return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_DATE_FORMAT);
    y = num_of(s, 0, 4);
    m = num_of(s, 5, 7);
    d = num_of(s, 8, 10);
    if (y < 1 || m < 1 || m > 12 || d < 1 || d > uf_calc_dim(y, (int)m)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    *ord = uf_calc_to_ord(y, (int)m, (int)d);
    return UF_OK;
}

int uf_calc_parse_ym(const char *s, ll *y, int *m)
{
    ll yy, mm;
    if (strlen(s) != 7 || s[4] != '-' || !all_dig(s, 0, 4) || !all_dig(s, 5, 7)) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_YEAR_MONTH_FORMAT);
    yy = num_of(s, 0, 4);
    mm = num_of(s, 5, 7);
    if (mm < 1 || mm > 12) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_MONTH);
    if (yy < 1) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    *y = yy;
    *m = (int)mm;
    return UF_OK;
}

void uf_calc_fmt_date(long n, char *buf)
{
    ll y;
    int m, d;
    uf_calc_from_ord(n, &y, &m, &d);
    sprintf(buf, "%04d-%02d-%02d", (int)y, m, d);
}

void uf_calc_fmt_ym(ll y, int m, char *buf) { sprintf(buf, "%04d-%02d", (int)y, m); }

/* 年月に k か月を足す。結果の年が 1〜9999 の外なら UF_ERR_RANGE */
int uf_calc_ym_add(ll y, int m, ll k, ll *y2, int *m2)
{
    ll t;
    if (k > 200000 || k < -200000) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    t = calc_clamp(y, CALC_Y_LIM) * 12 + (m - 1) + k;
    *y2 = t >= 0 ? t / 12 : -((-t + 11) / 12);
    *m2 = (int)(t - *y2 * 12) + 1;
    if (*y2 < 1 || *y2 > 9999) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    return UF_OK;
}

int uf_calc_era_row_of(long ord, const uf_calc_era_row **row, ll *era_year)
{
    int i;
    ll y, ey;
    int m, d;
    if (ord < WAREKI_MIN_ORD || ord > WAREKI_MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    for (i = 4; i >= 0; i--) {
        if (ord >= ERAS[i].first) {
            ll fy;
            int fm, fd;
            uf_calc_from_ord(ord, &y, &m, &d);
            uf_calc_from_ord(ERAS[i].first, &fy, &fm, &fd);
            ey = y - fy + 1;
            *row = &ERAS[i];
            if (era_year) *era_year = ey;
            return UF_OK;
        }
    }
    return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE); /* 元号の表の更新に備えた守り */
}

int uf_calc_holiday_name(long ord, const char **name)
{
    ll y;
    int m, d;
    uf_calc_from_ord(ord, &y, &m, &d);
    *name = NULL;
    if (y < HOL_MIN || y > HOL_MAX) return uf_fail(UF_ERR_RANGE, UF_DATE_E_HOLIDAY_YEAR_OUT_OF_RANGE);
    *name = uf_holiday_name((int)y, m, d);
    return UF_OK;
}

static ll fmod_pos(ll a, ll b) { ll r = a % b; return r < 0 ? r + b : r; }

#define CHK_DATE(dv) do { long t_; int rc_ = uf_calc_ord_of((dv), &t_); if (rc_) return rc_; } while (0)
#define ORD_OF(dv, var) long var; do { int rc_ = uf_calc_ord_of((dv), &(var)); if (rc_) return rc_; } while (0)

static int need_month(ll m) { return (m < 1 || m > 12) ? uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_MONTH) : UF_OK; }
static int need_year(ll y) { return (y < 1 || y > 9999) ? uf_fail(UF_ERR_RANGE, UF_DATE_E_YEAR_OUT_OF_RANGE) : UF_OK; }

/* ====================================================================== */
/* 曜日                                                                   */
/* ====================================================================== */

static int uf_calc_weekday_body(uf_ymd d, int style, int *out)
{
    int w;
    ORD_OF(d, n);
    w = uf_calc_iso_wd(n);
    if (style == 0) { *out = w; return UF_OK; }
    if (style == 1) { *out = w % 7; return UF_OK; }
    return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
}

int uf_calc_weekday(uf_ymd d, int style, int *out)
{
    int rc = uf_calc_weekday_body(d, style, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_WEEKDAY, "di", (int)style);
    return rc;
}

static int uf_calc_weekday_name_body(uf_ymd d, int style, char *buf, size_t size)
{
    int w;
    char t[32];
    ORD_OF(d, n);
    w = uf_calc_iso_wd(n) - 1;
    switch (style) {
    case 0: return uf_calc_put(buf, size, uf_calc_wd_kanji[w]);
    case 1: sprintf(t, "%s曜日", uf_calc_wd_kanji[w]); return uf_calc_put(buf, size, t);
    case 2: return uf_calc_put(buf, size, uf_calc_wd_en3[w]);
    case 3: return uf_calc_put(buf, size, uf_calc_wd_en[w]);
    default: return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    }
}

int uf_calc_weekday_name(uf_ymd d, int style, char *buf, size_t size)
{
    int rc = uf_calc_weekday_name_body(d, style, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_WEEKDAY_NAME, "di", (int)style);
    return rc;
}

static int uf_calc_is_weekend_body(uf_ymd d, int *out)
{
    ORD_OF(d, n);
    *out = uf_calc_iso_wd(n) >= 6;
    return UF_OK;
}

int uf_calc_is_weekend(uf_ymd d, int *out)
{
    int rc = uf_calc_is_weekend_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_IS_WEEKEND, "d");
    return rc;
}

static int uf_calc_next_weekday_body(uf_ymd d, int weekday, int include, uf_ymd *out)
{
    ll delta;
    ORD_OF(d, n);
    if (weekday < 1 || weekday > 7) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    delta = fmod_pos(weekday - uf_calc_iso_wd(n), 7);
    if (delta == 0 && !include) delta = 7;
    return uf_calc_date_of(n + delta, out);
}

int uf_calc_next_weekday(uf_ymd d, int weekday, int include, uf_ymd *out)
{
    int rc = uf_calc_next_weekday_body(d, weekday, include, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_NEXT_WEEKDAY, "diB", (int)weekday, (int)include);
    return rc;
}

static int uf_calc_prev_weekday_body(uf_ymd d, int weekday, int include, uf_ymd *out)
{
    ll delta;
    ORD_OF(d, n);
    if (weekday < 1 || weekday > 7) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    delta = fmod_pos(uf_calc_iso_wd(n) - weekday, 7);
    if (delta == 0 && !include) delta = 7;
    return uf_calc_date_of(n - delta, out);
}

int uf_calc_prev_weekday(uf_ymd d, int weekday, int include, uf_ymd *out)
{
    int rc = uf_calc_prev_weekday_body(d, weekday, include, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_PREV_WEEKDAY, "diB", (int)weekday, (int)include);
    return rc;
}

static int uf_calc_nth_weekday_body(ll year, ll month, ll n, ll weekday, uf_ymd *out)
{
    long first;
    int dm, rc;
    ll day;
    if ((rc = need_month(month)) != 0) return rc;
    if (weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_NTH_OR_WEEKDAY);
    if ((rc = need_year(year)) != 0) return rc;
    first = uf_calc_to_ord(year, (int)month, 1);
    dm = uf_calc_dim(year, (int)month);
    if (n > 0) day = 1 + fmod_pos(weekday - uf_calc_iso_wd(first), 7) + 7 * (n - 1);
    else day = dm - fmod_pos(uf_calc_iso_wd(first + dm - 1) - weekday, 7) - 7 * (-n - 1);
    if (day < 1 || day > dm) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_NO_SUCH_WEEKDAY_IN_MONTH);
    return uf_calc_date_of(first + day - 1, out);
}

int uf_calc_nth_weekday(ll year, ll month, ll n, ll weekday, uf_ymd *out)
{
    int rc = uf_calc_nth_weekday_body(year, month, n, weekday, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_NTH_WEEKDAY, "llll", (long long)year, (long long)month, (long long)n, (long long)weekday);
    return rc;
}

/* ====================================================================== */
/* 足し引き                                                               */
/* ====================================================================== */

static int uf_calc_add_days_body(uf_ymd d, ll n, uf_ymd *out)
{
    ORD_OF(d, o);
    if (n > MAXO || n < -MAXO) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    return uf_calc_date_of(o + n, out);
}

int uf_calc_add_days(uf_ymd d, ll n, uf_ymd *out)
{
    int rc = uf_calc_add_days_body(d, n, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ADD_DAYS, "dl", (long long)n);
    return rc;
}

static int uf_calc_add_weeks_body(uf_ymd d, ll n, uf_ymd *out)
{
    ORD_OF(d, o);
    if (n > MAXO || n < -MAXO) return uf_fail(UF_ERR_RANGE, UF_DATE_E_DATE_OUT_OF_RANGE);
    return uf_calc_date_of(o + 7 * n, out);
}

int uf_calc_add_weeks(uf_ymd d, ll n, uf_ymd *out)
{
    int rc = uf_calc_add_weeks_body(d, n, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ADD_WEEKS, "dl", (long long)n);
    return rc;
}

/* 通日 n に k か月を足した通日（結果の範囲の検査は呼び出し側） */
static int add_months_ord(long n, ll k, int mode, ll *res)
{
    ll y, y2;
    int m, d, m2, dm, rc;
    if (mode != 0 && mode != 1 && mode != 2) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    uf_calc_from_ord(n, &y, &m, &d);
    if ((rc = uf_calc_ym_add(y, m, k, &y2, &m2)) != 0) return rc;
    dm = uf_calc_dim(y2, m2);
    if (mode == 1 && d > dm) *res = uf_calc_to_ord(y2, m2, dm) + (d - dm);
    else if (mode == 2 && d == uf_calc_dim(y, m)) *res = uf_calc_to_ord(y2, m2, dm);
    else *res = uf_calc_to_ord(y2, m2, d < dm ? d : dm);
    return UF_OK;
}

static int uf_calc_add_months_body(uf_ymd d, ll n, int end_mode, uf_ymd *out)
{
    ll r;
    int rc;
    ORD_OF(d, o);
    if ((rc = add_months_ord(o, n, end_mode, &r)) != 0) return rc;
    return uf_calc_date_of(r, out);
}

int uf_calc_add_months(uf_ymd d, ll n, int end_mode, uf_ymd *out)
{
    int rc = uf_calc_add_months_body(d, n, end_mode, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ADD_MONTHS, "dli", (long long)n, (int)end_mode);
    return rc;
}

static int uf_calc_add_years_body(uf_ymd d, ll n, int leap_mode, uf_ymd *out)
{
    ll y2;
    int rc;
    ORD_OF(d, o);
    (void)o;
    if (leap_mode != 0 && leap_mode != 1) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    if (n > 20000 || n < -20000) return uf_fail(UF_ERR_RANGE, UF_DATE_E_YEAR_OUT_OF_RANGE);
    y2 = d.y + n;
    if ((rc = need_year(y2)) != 0) return rc;
    if (d.m == 2 && d.d == 29 && !uf_calc_is_leap(y2))
        return uf_calc_date_of(leap_mode == 0 ? uf_calc_to_ord(y2, 2, 28) : uf_calc_to_ord(y2, 3, 1), out);
    return uf_calc_date_of(uf_calc_to_ord(y2, d.m, d.d), out);
}

int uf_calc_add_years(uf_ymd d, ll n, int leap_mode, uf_ymd *out)
{
    int rc = uf_calc_add_years_body(d, n, leap_mode, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ADD_YEARS, "dli", (long long)n, (int)leap_mode);
    return rc;
}

static int uf_calc_add_ymd_body(uf_ymd d, ll years, ll months, ll days, int end_mode, uf_ymd *out)
{
    ll r, tm;
    int rc;
    ORD_OF(d, o);
    /* 桁あふれを避けるため、どのみち範囲外になる大きさの値は端に寄せる */
    if (years > 1000000000000LL) years = 1000000000000LL;
    if (years < -1000000000000LL) years = -1000000000000LL;
    if (months > 1000000000000000LL) months = 1000000000000000LL;
    if (months < -1000000000000000LL) months = -1000000000000000LL;
    if (days > 2 * MAXO) days = 2 * MAXO;
    if (days < -2 * MAXO) days = -2 * MAXO;
    tm = years * 12 + months;
    if ((rc = add_months_ord(o, tm, end_mode, &r)) != 0) return rc;
    return uf_calc_date_of(r + days, out);
}

int uf_calc_add_ymd(uf_ymd d, ll years, ll months, ll days, int end_mode, uf_ymd *out)
{
    int rc = uf_calc_add_ymd_body(d, years, months, days, end_mode, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ADD_YMD, "dllli", (long long)years, (long long)months, (long long)days, (int)end_mode);
    return rc;
}

/* ====================================================================== */
/* 差                                                                     */
/* ====================================================================== */

static int uf_calc_diff_days_body(uf_ymd from, uf_ymd to, ll *out)
{
    ORD_OF(from, a);
    ORD_OF(to, b);
    *out = (ll)b - a;
    return UF_OK;
}

int uf_calc_diff_days(uf_ymd from, uf_ymd to, ll *out)
{
    int rc = uf_calc_diff_days_body(from, to, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DIFF_DAYS, "dd");
    return rc;
}

static int uf_calc_diff_weeks_body(uf_ymd from, uf_ymd to, ll *out)
{
    ORD_OF(from, a);
    ORD_OF(to, b);
    *out = ((ll)b - a) / 7;
    return UF_OK;
}

int uf_calc_diff_weeks(uf_ymd from, uf_ymd to, ll *out)
{
    int rc = uf_calc_diff_weeks_body(from, to, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DIFF_WEEKS, "dd");
    return rc;
}

static ll diff_months_ord(long a, long b)
{
    ll fy, ty, m0, r;
    int fm, fd, tm, td;
    if (b < a) return -diff_months_ord(b, a);
    uf_calc_from_ord(a, &fy, &fm, &fd);
    uf_calc_from_ord(b, &ty, &tm, &td);
    m0 = (ty * 12 + tm) - (fy * 12 + fm);
    if (add_months_ord(a, m0, 0, &r) != 0) return m0 - 1;
    return r <= b ? m0 : m0 - 1;
}

static int uf_calc_diff_months_body(uf_ymd from, uf_ymd to, ll *out)
{
    ORD_OF(from, a);
    ORD_OF(to, b);
    *out = diff_months_ord(a, b);
    return UF_OK;
}

int uf_calc_diff_months(uf_ymd from, uf_ymd to, ll *out)
{
    int rc = uf_calc_diff_months_body(from, to, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DIFF_MONTHS, "dd");
    return rc;
}

static int uf_calc_diff_years_body(uf_ymd from, uf_ymd to, ll *out)
{
    ORD_OF(from, a);
    ORD_OF(to, b);
    *out = diff_months_ord(a, b) / 12;
    return UF_OK;
}

int uf_calc_diff_years(uf_ymd from, uf_ymd to, ll *out)
{
    int rc = uf_calc_diff_years_body(from, to, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DIFF_YEARS, "dd");
    return rc;
}

static int uf_calc_diff_ymd_body(uf_ymd from, uf_ymd to, ll out[3])
{
    ll m, base;
    ORD_OF(from, a);
    ORD_OF(to, b);
    if (b < a) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_END_BEFORE_START);
    m = diff_months_ord(a, b);
    add_months_ord(a, m, 0, &base);
    out[0] = m / 12;
    out[1] = m % 12;
    out[2] = (ll)b - base;
    return UF_OK;
}

int uf_calc_diff_ymd(uf_ymd from, uf_ymd to, ll out[3])
{
    int rc = uf_calc_diff_ymd_body(from, to, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DIFF_YMD, "dd");
    return rc;
}

/* ====================================================================== */
/* 月・年                                                                 */
/* ====================================================================== */

static int uf_calc_first_of_month_body(uf_ymd d, uf_ymd *out)
{
    ORD_OF(d, o);
    (void)o;
    return uf_calc_date_of(uf_calc_to_ord(d.y, d.m, 1), out);
}

int uf_calc_first_of_month(uf_ymd d, uf_ymd *out)
{
    int rc = uf_calc_first_of_month_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_FIRST_OF_MONTH, "d");
    return rc;
}

static int uf_calc_end_of_month_body(uf_ymd d, uf_ymd *out)
{
    ORD_OF(d, o);
    (void)o;
    return uf_calc_date_of(uf_calc_to_ord(d.y, d.m, uf_calc_dim(d.y, d.m)), out);
}

int uf_calc_end_of_month(uf_ymd d, uf_ymd *out)
{
    int rc = uf_calc_end_of_month_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_END_OF_MONTH, "d");
    return rc;
}

static int uf_calc_days_in_month_body(ll year, ll month, ll *out)
{
    int rc;
    if ((rc = need_month(month)) != 0) return rc;
    if ((rc = need_year(year)) != 0) return rc;
    *out = uf_calc_dim(year, (int)month);
    return UF_OK;
}

int uf_calc_days_in_month(ll year, ll month, ll *out)
{
    int rc = uf_calc_days_in_month_body(year, month, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DAYS_IN_MONTH, "ll", (long long)year, (long long)month);
    return rc;
}

static int uf_calc_is_leap_year_body(ll year, int *out)
{
    int rc;
    if ((rc = need_year(year)) != 0) return rc;
    *out = uf_calc_is_leap(year);
    return UF_OK;
}

int uf_calc_is_leap_year(ll year, int *out)
{
    int rc = uf_calc_is_leap_year_body(year, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_IS_LEAP_YEAR, "l", (long long)year);
    return rc;
}

static int uf_calc_day_of_year_body(uf_ymd d, ll *out)
{
    ORD_OF(d, o);
    *out = (ll)o - uf_calc_to_ord(d.y, 1, 1) + 1;
    return UF_OK;
}

int uf_calc_day_of_year(uf_ymd d, ll *out)
{
    int rc = uf_calc_day_of_year_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DAY_OF_YEAR, "d");
    return rc;
}

static int uf_calc_add_year_month_body(const char *ym, ll n, char *buf, size_t size)
{
    ll y, y2;
    int m, m2, rc;
    char t[16];
    if ((rc = uf_calc_parse_ym(ym, &y, &m)) != 0) return rc;
    if ((rc = uf_calc_ym_add(y, m, n, &y2, &m2)) != 0) return rc;
    uf_calc_fmt_ym(y2, m2, t);
    return uf_calc_put(buf, size, t);
}

int uf_calc_add_year_month(const char *ym, ll n, char *buf, size_t size)
{
    int rc = uf_calc_add_year_month_body(ym, n, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ADD_YEAR_MONTH, "sl", ym, (long long)n);
    return rc;
}

static int uf_calc_diff_year_month_body(const char *from_ym, const char *to_ym, ll *out)
{
    ll fy, ty;
    int fm, tm, rc;
    if ((rc = uf_calc_parse_ym(from_ym, &fy, &fm)) != 0) return rc;
    if ((rc = uf_calc_parse_ym(to_ym, &ty, &tm)) != 0) return rc;
    *out = (ty * 12 + tm) - (fy * 12 + fm);
    return UF_OK;
}

int uf_calc_diff_year_month(const char *from_ym, const char *to_ym, ll *out)
{
    int rc = uf_calc_diff_year_month_body(from_ym, to_ym, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_DIFF_YEAR_MONTH, "ss", from_ym, to_ym);
    return rc;
}

static int uf_calc_list_year_months_body(const char *from_ym, const char *to_ym, char **out, size_t *n)
{
    ll fy, ty, cnt, i, y2;
    int fm, tm, rc, m2;
    char *p;
    *out = NULL;
    *n = 0;
    if ((rc = uf_calc_parse_ym(from_ym, &fy, &fm)) != 0) return rc;
    if ((rc = uf_calc_parse_ym(to_ym, &ty, &tm)) != 0) return rc;
    cnt = (ty * 12 + tm) - (fy * 12 + fm) + 1;
    if (cnt <= 0) return UF_OK;
    if (cnt > UF_LIST_LIMIT) return uf_fail(UF_ERR_RANGE, UF_DATES_CALC_E_LIST_TOO_LONG);
    p = (char *)malloc((size_t)cnt * 8);
    if (!p) return uf_fail(UF_ERR_INVALID, NULL);
    for (i = 0; i < cnt; i++) {
        uf_calc_ym_add(fy, fm, i, &y2, &m2);
        uf_calc_fmt_ym(y2, m2, p + i * 8);
    }
    *out = p;
    *n = (size_t)cnt;
    return UF_OK;
}

int uf_calc_list_year_months(const char *from_ym, const char *to_ym, char **out, size_t *n)
{
    int rc = uf_calc_list_year_months_body(from_ym, to_ym, out, n);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_LIST_YEAR_MONTHS, "ss", from_ym, to_ym);
    return rc;
}

/* ====================================================================== */
/* 週                                                                     */
/* ====================================================================== */

static int week_offset(long n, int start, ll *off)
{
    if (start == 0) { *off = uf_calc_iso_wd(n) - 1; return UF_OK; }
    if (start == 1) { *off = uf_calc_iso_wd(n) % 7; return UF_OK; }
    return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
}

static int uf_calc_week_start_body(uf_ymd d, int start, uf_ymd *out)
{
    ll off;
    int rc;
    ORD_OF(d, n);
    if ((rc = week_offset(n, start, &off)) != 0) return rc;
    return uf_calc_date_of(n - off, out);
}

int uf_calc_week_start(uf_ymd d, int start, uf_ymd *out)
{
    int rc = uf_calc_week_start_body(d, start, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_WEEK_START, "di", (int)start);
    return rc;
}

static int uf_calc_week_end_body(uf_ymd d, int start, uf_ymd *out)
{
    ll off;
    int rc;
    ORD_OF(d, n);
    if ((rc = week_offset(n, start, &off)) != 0) return rc;
    return uf_calc_date_of(n - off + 6, out);
}

int uf_calc_week_end(uf_ymd d, int start, uf_ymd *out)
{
    int rc = uf_calc_week_end_body(d, start, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_WEEK_END, "di", (int)start);
    return rc;
}

static int uf_calc_iso_week_body(uf_ymd d, ll *out)
{
    ll y;
    int m, dd;
    long th;
    ORD_OF(d, n);
    th = n - uf_calc_iso_wd(n) + 4;
    uf_calc_from_ord(th, &y, &m, &dd);
    *out = ((ll)th - uf_calc_to_ord(y, 1, 1)) / 7 + 1;
    return UF_OK;
}

int uf_calc_iso_week(uf_ymd d, ll *out)
{
    int rc = uf_calc_iso_week_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ISO_WEEK, "d");
    return rc;
}

static int uf_calc_iso_week_year_body(uf_ymd d, ll *out)
{
    ll y;
    int m, dd;
    ORD_OF(d, n);
    uf_calc_from_ord(n - uf_calc_iso_wd(n) + 4, &y, &m, &dd);
    *out = y;
    return UF_OK;
}

int uf_calc_iso_week_year(uf_ymd d, ll *out)
{
    int rc = uf_calc_iso_week_year_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ISO_WEEK_YEAR, "d");
    return rc;
}

static int uf_calc_week_of_month_body(uf_ymd d, int start, ll *out)
{
    ll off;
    int rc;
    ORD_OF(d, n);
    (void)n;
    if ((rc = week_offset(uf_calc_to_ord(d.y, d.m, 1), start, &off)) != 0) return rc;
    *out = (off + d.d - 1) / 7 + 1;
    return UF_OK;
}

int uf_calc_week_of_month(uf_ymd d, int start, ll *out)
{
    int rc = uf_calc_week_of_month_body(d, start, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_WEEK_OF_MONTH, "di", (int)start);
    return rc;
}

/* ====================================================================== */
/* 年度・四半期                                                           */
/* ====================================================================== */

static int need_start(ll sm) { return (sm < 1 || sm > 12) ? uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_FISCAL_START_MONTH) : UF_OK; }

static int uf_calc_fiscal_year_body(uf_ymd d, ll sm, ll *out)
{
    int rc;
    CHK_DATE(d);
    if ((rc = need_start(sm)) != 0) return rc;
    *out = d.m >= sm ? d.y : d.y - 1;
    return UF_OK;
}

int uf_calc_fiscal_year(uf_ymd d, ll sm, ll *out)
{
    int rc = uf_calc_fiscal_year_body(d, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_FISCAL_YEAR, "dl", (long long)sm);
    return rc;
}

static int uf_calc_fiscal_year_start_body(ll fy, ll sm, uf_ymd *out)
{
    int rc;
    if ((rc = need_start(sm)) != 0) return rc;
    if ((rc = need_year(fy)) != 0) return rc;
    return uf_calc_date_of(uf_calc_to_ord(fy, (int)sm, 1), out);
}

int uf_calc_fiscal_year_start(ll fy, ll sm, uf_ymd *out)
{
    int rc = uf_calc_fiscal_year_start_body(fy, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_FISCAL_YEAR_START, "ll", (long long)fy, (long long)sm);
    return rc;
}

static int uf_calc_fiscal_year_end_body(ll fy, ll sm, uf_ymd *out)
{
    int rc;
    if ((rc = need_start(sm)) != 0) return rc;
    if ((rc = need_year(fy)) != 0) return rc;
    if (sm == 1) return uf_calc_date_of(uf_calc_to_ord(fy, 12, 31), out);
    if ((rc = need_year(fy + 1)) != 0) return rc;
    return uf_calc_date_of(uf_calc_to_ord(fy + 1, (int)sm, 1) - 1, out);
}

int uf_calc_fiscal_year_end(ll fy, ll sm, uf_ymd *out)
{
    int rc = uf_calc_fiscal_year_end_body(fy, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_FISCAL_YEAR_END, "ll", (long long)fy, (long long)sm);
    return rc;
}

/* 年度の最初の月から何か月目か（0〜11） */
static int fiscal_k(uf_ymd d, ll sm) { return (int)fmod_pos(d.m - sm, 12); }

static int uf_calc_fiscal_quarter_body(uf_ymd d, ll sm, ll *out)
{
    int rc;
    CHK_DATE(d);
    if ((rc = need_start(sm)) != 0) return rc;
    *out = fiscal_k(d, sm) / 3 + 1;
    return UF_OK;
}

int uf_calc_fiscal_quarter(uf_ymd d, ll sm, ll *out)
{
    int rc = uf_calc_fiscal_quarter_body(d, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_FISCAL_QUARTER, "dl", (long long)sm);
    return rc;
}

static int uf_calc_quarter_start_body(uf_ymd d, ll sm, uf_ymd *out)
{
    ll y2;
    int m2, rc;
    CHK_DATE(d);
    if ((rc = need_start(sm)) != 0) return rc;
    if ((rc = uf_calc_ym_add(d.y, d.m, -(fiscal_k(d, sm) % 3), &y2, &m2)) != 0) return rc;
    return uf_calc_date_of(uf_calc_to_ord(y2, m2, 1), out);
}

int uf_calc_quarter_start(uf_ymd d, ll sm, uf_ymd *out)
{
    int rc = uf_calc_quarter_start_body(d, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_QUARTER_START, "dl", (long long)sm);
    return rc;
}

static int uf_calc_quarter_end_body(uf_ymd d, ll sm, uf_ymd *out)
{
    ll y2;
    int m2, rc;
    CHK_DATE(d);
    if ((rc = need_start(sm)) != 0) return rc;
    if ((rc = uf_calc_ym_add(d.y, d.m, 3 - (fiscal_k(d, sm) % 3), &y2, &m2)) != 0) return rc;
    return uf_calc_date_of(uf_calc_to_ord(y2, m2, 1) - 1, out);
}

int uf_calc_quarter_end(uf_ymd d, ll sm, uf_ymd *out)
{
    int rc = uf_calc_quarter_end_body(d, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_QUARTER_END, "dl", (long long)sm);
    return rc;
}

static int uf_calc_fiscal_half_body(uf_ymd d, ll sm, ll *out)
{
    int rc;
    CHK_DATE(d);
    if ((rc = need_start(sm)) != 0) return rc;
    *out = fiscal_k(d, sm) < 6 ? 1 : 2;
    return UF_OK;
}

int uf_calc_fiscal_half(uf_ymd d, ll sm, ll *out)
{
    int rc = uf_calc_fiscal_half_body(d, sm, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_FISCAL_HALF, "dl", (long long)sm);
    return rc;
}

/* ====================================================================== */
/* 期間                                                                   */
/* ====================================================================== */

static int four_dates(uf_ymd af, uf_ymd at, uf_ymd bf, uf_ymd bt, long v[4])
{
    int rc;
    if ((rc = uf_calc_ord_of(af, &v[0])) != 0) return rc;
    if ((rc = uf_calc_ord_of(at, &v[1])) != 0) return rc;
    if ((rc = uf_calc_ord_of(bf, &v[2])) != 0) return rc;
    if ((rc = uf_calc_ord_of(bt, &v[3])) != 0) return rc;
    if (v[0] > v[1] || v[2] > v[3]) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_PERIOD_REVERSED);
    return UF_OK;
}

static int uf_calc_overlaps_body(uf_ymd af, uf_ymd at, uf_ymd bf, uf_ymd bt, int *out)
{
    long v[4];
    int rc = four_dates(af, at, bf, bt, v);
    if (rc) return rc;
    *out = (v[0] > v[2] ? v[0] : v[2]) <= (v[1] < v[3] ? v[1] : v[3]);
    return UF_OK;
}

int uf_calc_overlaps(uf_ymd af, uf_ymd at, uf_ymd bf, uf_ymd bt, int *out)
{
    int rc = uf_calc_overlaps_body(af, at, bf, bt, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_OVERLAPS, "dddd");
    return rc;
}

static int uf_calc_overlap_days_body(uf_ymd af, uf_ymd at, uf_ymd bf, uf_ymd bt, ll *out)
{
    long v[4], lo, hi;
    int rc = four_dates(af, at, bf, bt, v);
    if (rc) return rc;
    lo = v[0] > v[2] ? v[0] : v[2];
    hi = v[1] < v[3] ? v[1] : v[3];
    *out = hi - lo + 1 > 0 ? hi - lo + 1 : 0;
    return UF_OK;
}

int uf_calc_overlap_days(uf_ymd af, uf_ymd at, uf_ymd bf, uf_ymd bt, ll *out)
{
    int rc = uf_calc_overlap_days_body(af, at, bf, bt, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_OVERLAP_DAYS, "dddd");
    return rc;
}

static int uf_calc_list_days_body(uf_ymd from, uf_ymd to, ll weekdays, uf_ymd **out, size_t *n)
{
    long f, t, o;
    size_t cnt = 0, cap;
    uf_ymd *v;
    *out = NULL;
    *n = 0;
    {
        int rc;
        if ((rc = uf_calc_ord_of(from, &f)) != 0) return rc;
        if ((rc = uf_calc_ord_of(to, &t)) != 0) return rc;
    }
    if (weekdays < 1 || weekdays > 127) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_WEEKDAY_MASK);
    if (t < f) return UF_OK;
    cap = (size_t)(t - f + 1);
    if (cap > UF_LIST_LIMIT + 1) cap = UF_LIST_LIMIT + 1;
    v = (uf_ymd *)malloc(cap * sizeof *v);
    if (!v) return uf_fail(UF_ERR_INVALID, NULL);
    for (o = f; o <= t; o++) {
        if (weekdays & (1LL << (uf_calc_iso_wd(o) - 1))) {
            ll y;
            int m, d;
            uf_calc_from_ord(o, &y, &m, &d);
            v[cnt].y = (int)y;
            v[cnt].m = m;
            v[cnt].d = d;
            cnt++;
            if (cnt > UF_LIST_LIMIT) { free(v); return uf_fail(UF_ERR_RANGE, UF_DATES_CALC_E_LIST_TOO_LONG); }
        }
    }
    if (cnt == 0) { free(v); return UF_OK; }
    *out = v;
    *n = cnt;
    return UF_OK;
}

int uf_calc_list_days(uf_ymd from, uf_ymd to, ll weekdays, uf_ymd **out, size_t *n)
{
    int rc = uf_calc_list_days_body(from, to, weekdays, out, n);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_LIST_DAYS, "ddl", (long long)weekdays);
    return rc;
}

int uf_calc_is_valid_date(const char *text)
{
    long o;
    return uf_calc_parse_iso(text, &o) == 0;
}

/* ====================================================================== */
/* 暦の周辺                                                               */
/* ====================================================================== */

static int uf_calc_era_of_body(uf_ymd d, char *buf, size_t size)
{
    const uf_calc_era_row *e;
    int rc;
    ORD_OF(d, n);
    if ((rc = uf_calc_era_row_of(n, &e, NULL)) != 0) return rc;
    return uf_calc_put(buf, size, e->name);
}

int uf_calc_era_of(uf_ymd d, char *buf, size_t size)
{
    int rc = uf_calc_era_of_body(d, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_ERA_OF, "d");
    return rc;
}

static int uf_calc_era_year_body(uf_ymd d, ll *out)
{
    const uf_calc_era_row *e;
    int rc;
    ORD_OF(d, n);
    if ((rc = uf_calc_era_row_of(n, &e, out)) != 0) return rc;
    return UF_OK;
}

int uf_calc_era_year(uf_ymd d, ll *out)
{
    int rc = uf_calc_era_year_body(d, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_ERA_YEAR, "d");
    return rc;
}

int uf_calc_eras(uf_table *out)
{
    size_t i;
    out->nrows = 5;
    out->ncols = 4;
    out->cells = (char **)calloc(20, sizeof(char *));
    if (!out->cells) { out->nrows = out->ncols = 0; return uf_fail(UF_ERR_INVALID, NULL); }
    for (i = 0; i < 5; i++) {
        char a[16], b[16];
        uf_calc_fmt_date(ERAS[i].first, a);
        if (ERAS[i].last) uf_calc_fmt_date(ERAS[i].last, b); else b[0] = '\0';
        out->cells[i * 4 + 0] = uf_calc_dup(ERAS[i].name);
        out->cells[i * 4 + 1] = uf_calc_dup(ERAS[i].letter);
        out->cells[i * 4 + 2] = uf_calc_dup(a);
        out->cells[i * 4 + 3] = uf_calc_dup(b);
    }
    for (i = 0; i < 20; i++) {
        if (!out->cells[i]) { uf_table_free(out); return uf_fail(UF_ERR_INVALID, NULL); }
    }
    return UF_OK;
}

static const uf_calc_era_row *era_by_name(const char *tok)
{
    size_t i, n = strlen(tok);
    for (i = 0; i < 5; i++) {
        if (strcmp(tok, ERAS[i].name) == 0 || strcmp(tok, ERAS[i].one) == 0) return &ERAS[i];
        if (n == 1) {
            char c = tok[0];
            if (c >= 'a' && c <= 'z') c = (char)(c - 'a' + 'A');
            if (c >= 'A' && c <= 'Z' && c == ERAS[i].letter[0]) return &ERAS[i];
        }
    }
    return NULL;
}

static int uf_calc_to_seireki_body(const char *era, ll year, ll *out)
{
    const uf_calc_era_row *e = era_by_name(era);
    ll gy, fy, ly;
    int m, d;
    if (e == NULL || year < 1) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_ERA_NAME_OR_YEAR);
    if (year > 100000) year = 100000;
    uf_calc_from_ord(e->first, &fy, &m, &d);
    gy = fy + year - 1;
    if (e->last) {
        uf_calc_from_ord(e->last, &ly, &m, &d);
        if (gy > ly) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_NO_SUCH_ERA_YEAR);
    }
    if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    *out = gy;
    return UF_OK;
}

int uf_calc_to_seireki(const char *era, ll year, ll *out)
{
    int rc = uf_calc_to_seireki_body(era, year, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_TO_SEIREKI, "sl", era, (long long)year);
    return rc;
}

/* ---- 元号の番号つきの和暦（1 明治〜5 令和は ERAS の並び順 + 1）と、元号の切り替わりのルール ---- */

/* 半角数字 width けたを確かめ、元号の番号と年を返す */
static int split_code(const char *text, size_t width, int *g, int *yy)
{
    size_t i;
    if (strlen(text) != width) return uf_fail(UF_ERR_PARSE, UF_DATES_CALC_E_CODE_DIGITS);
    for (i = 0; i < width; i++) {
        if (text[i] < '0' || text[i] > '9') return uf_fail(UF_ERR_PARSE, UF_DATES_CALC_E_CODE_DIGITS);
    }
    *g = text[0] - '0';
    *yy = (text[1] - '0') * 10 + (text[2] - '0');
    if (*g < 1 || *g > 5 || *yy < 1) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_BAD_ERA_NUMBER_OR_YEAR);
    return UF_OK;
}

static int need_rule(int rule) { return (rule == 0 || rule == 1) ? UF_OK : uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM); }

/* 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年） */
static ll fiscal_first_year(long start)
{
    ll y;
    int m, d;
    uf_calc_from_ord(start, &y, &m, &d);
    return (m < 4 || (m == 4 && d <= 1)) ? y : y + 1;
}

/* 元号 g のルールでの最初の年と最後の年。最後の年が無い（令和）なら *has_last は 0 */
static void era_years(int g, int rule, ll *first, ll *last, int *has_last)
{
    const uf_calc_era_row *e = &ERAS[g - 1];
    int m, d;
    *last = 0;
    if (rule == 0) {
        uf_calc_from_ord(e->first, first, &m, &d);
        *has_last = e->last != 0;
        if (*has_last) uf_calc_from_ord(e->last, last, &m, &d);
        return;
    }
    *first = fiscal_first_year(e->first);
    *has_last = g != 5;
    if (*has_last) *last = fiscal_first_year(ERAS[g].first);
}

static int code_year(int g, int yy, int rule, ll *out)
{
    ll first, last, fy, gy;
    int has_last, m, d;
    era_years(g, rule, &first, &last, &has_last);
    uf_calc_from_ord(ERAS[g - 1].first, &fy, &m, &d);
    gy = fy + yy - 1;
    if (gy < first || (has_last && gy > last)) return uf_fail(UF_ERR_INVALID, UF_DATES_CALC_E_NO_SUCH_ERA_YEAR);
    if (gy < WAREKI_MIN_YEAR || gy > WAREKI_MAX_YEAR) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    *out = gy;
    return UF_OK;
}

/* 通日 n の元号の番号（1〜5）と元号の年。1873-01-01〜2099-12-31 の外は RANGE */
static int era_index_year(long n, int rule, int *g, ll *ey)
{
    ll y, fy;
    int m, d, k;
    long key = n;
    if (n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);
    uf_calc_from_ord(n, &y, &m, &d);
    if (rule == 1) key = uf_calc_to_ord(m >= 4 ? y : y - 1, 4, 1);   /* 年度の初日 */
    *g = 1;
    for (k = 0; k < 5; k++) {
        if (key >= ERAS[k].first) *g = k + 1;
    }
    uf_calc_from_ord(ERAS[*g - 1].first, &fy, &m, &d);
    *ey = y - fy + 1;
    return UF_OK;
}

static int uf_calc_year_from_code_body(const char *text, int rule, ll *out)
{
    int rc, g, yy;
    if ((rc = split_code(text, 3, &g, &yy)) != 0) return rc;
    if ((rc = need_rule(rule)) != 0) return rc;
    return code_year(g, yy, rule, out);
}

int uf_calc_year_from_code(const char *text, int rule, ll *out)
{
    int rc = uf_calc_year_from_code_body(text, rule, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_YEAR_FROM_CODE, "si", text, (int)rule);
    return rc;
}

static int uf_calc_from_code_body(const char *text, int rule, uf_ymd *out)
{
    int rc, g, yy, m, d, got;
    ll gy, ey;
    long n;
    if ((rc = split_code(text, 7, &g, &yy)) != 0) return rc;
    if ((rc = need_rule(rule)) != 0) return rc;
    if ((rc = code_year(g, yy, rule, &gy)) != 0) return rc;
    m = (text[3] - '0') * 10 + (text[4] - '0');
    d = (text[5] - '0') * 10 + (text[6] - '0');
    if (m < 1 || m > 12 || d < 1 || d > uf_calc_dim(gy, m)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    n = uf_calc_to_ord(gy, m, d);
    if ((rc = era_index_year(n, rule, &got, &ey)) != 0) return rc;
    if (got != g) return uf_fail(UF_ERR_INVALID, UF_DATE_E_OUTSIDE_ERA);
    return uf_calc_date_of(n, out);
}

int uf_calc_from_code(const char *text, int rule, uf_ymd *out)
{
    int rc = uf_calc_from_code_body(text, rule, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_FROM_CODE, "si", text, (int)rule);
    return rc;
}

static int uf_calc_to_code_body(uf_ymd d, int rule, char *buf, size_t size)
{
    char t[32];
    int rc, g, m, dd;
    ll y, ey;
    ORD_OF(d, n);
    if (n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);   /* rule より先 */
    if ((rc = need_rule(rule)) != 0) return rc;
    if ((rc = era_index_year(n, rule, &g, &ey)) != 0) return rc;
    uf_calc_from_ord(n, &y, &m, &dd);
    sprintf(t, "%d%02d%02d%02d", g, (int)ey, m, dd);
    return uf_calc_put(buf, size, t);
}

int uf_calc_to_code(uf_ymd d, int rule, char *buf, size_t size)
{
    int rc = uf_calc_to_code_body(d, rule, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_TO_CODE, "di", (int)rule);
    return rc;
}

static int uf_calc_code_to_ymd_body(const char *text, int rule, char *buf, size_t size)
{
    char t[32];
    int rc, m, dd;
    ll y;
    uf_ymd d;
    if ((rc = uf_calc_from_code(text, rule, &d)) != 0) return rc;
    {
        ORD_OF(d, n);
        uf_calc_from_ord(n, &y, &m, &dd);
    }
    sprintf(t, "%04d%02d%02d", (int)y, m, dd);
    return uf_calc_put(buf, size, t);
}

int uf_calc_code_to_ymd(const char *text, int rule, char *buf, size_t size)
{
    int rc = uf_calc_code_to_ymd_body(text, rule, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_CODE_TO_YMD, "si", text, (int)rule);
    return rc;
}

static int uf_calc_ymd_to_code_body(const char *text, int rule, char *buf, size_t size)
{
    size_t i;
    int rc, m, dd;
    ll y;
    uf_ymd d;
    if (strlen(text) != 8) return uf_fail(UF_ERR_PARSE, UF_DATES_CALC_E_CODE_DIGITS);
    for (i = 0; i < 8; i++) {
        if (text[i] < '0' || text[i] > '9') return uf_fail(UF_ERR_PARSE, UF_DATES_CALC_E_CODE_DIGITS);
    }
    y = (text[0] - '0') * 1000 + (text[1] - '0') * 100 + (text[2] - '0') * 10 + (text[3] - '0');
    m = (text[4] - '0') * 10 + (text[5] - '0');
    dd = (text[6] - '0') * 10 + (text[7] - '0');
    if (y < 1 || m < 1 || m > 12 || dd < 1 || dd > uf_calc_dim(y, m)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NO_SUCH_DATE);
    if ((rc = uf_calc_date_of(uf_calc_to_ord(y, m, dd), &d)) != 0) return rc;
    return uf_calc_to_code(d, rule, buf, size);
}

int uf_calc_ymd_to_code(const char *text, int rule, char *buf, size_t size)
{
    int rc = uf_calc_ymd_to_code_body(text, rule, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_YMD_TO_CODE, "si", text, (int)rule);
    return rc;
}

static int uf_calc_format_with_rule_body(uf_ymd d, int style, int rule, char *buf, size_t size)
{
    char t[64];
    int rc, g, m, dd;
    ll y, ey;
    const char *kanji, *letter;
    ORD_OF(d, n);
    if (n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD) return uf_fail(UF_ERR_RANGE, UF_DATE_E_WAREKI_OUT_OF_RANGE);   /* style・rule より先 */
    if (style < 0 || style > 3) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    if ((rc = need_rule(rule)) != 0) return rc;
    if ((rc = era_index_year(n, rule, &g, &ey)) != 0) return rc;
    uf_calc_from_ord(n, &y, &m, &dd);
    kanji = ERAS[g - 1].name;
    letter = ERAS[g - 1].letter;
    if (style == 0) {
        if (ey == 1) sprintf(t, "%s元年%d月%d日", kanji, m, dd);
        else sprintf(t, "%s%d年%d月%d日", kanji, (int)ey, m, dd);
    } else if (style == 1) {
        sprintf(t, "%s%d年%d月%d日", kanji, (int)ey, m, dd);
    } else if (style == 2) {
        sprintf(t, "%s%d.%d.%d", letter, (int)ey, m, dd);
    } else {
        sprintf(t, "%s%02d.%02d.%02d", letter, (int)ey, m, dd);
    }
    return uf_calc_put(buf, size, t);
}

int uf_calc_format_with_rule(uf_ymd d, int style, int rule, char *buf, size_t size)
{
    int rc = uf_calc_format_with_rule_body(d, style, rule, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_WAREKI_FORMAT_WITH_RULE, "dii", (int)style, (int)rule);
    return rc;
}

static const char *const STEMS[10] = {"甲", "乙", "丙", "丁", "戊", "己", "庚", "辛", "壬", "癸"};
static const char *const BRANCHES[12] = {"子", "丑", "寅", "卯", "辰", "巳", "午", "未", "申", "酉", "戌", "亥"};

static int put_eto(ll i, char *buf, size_t size)
{
    char t[16];
    sprintf(t, "%s%s", STEMS[i % 10], BRANCHES[i % 12]);
    return uf_calc_put(buf, size, t);
}

static int uf_calc_eto_of_year_body(ll year, char *buf, size_t size)
{
    int rc;
    if ((rc = need_year(year)) != 0) return rc;
    return put_eto(fmod_pos(year - 4, 60), buf, size);
}

int uf_calc_eto_of_year(ll year, char *buf, size_t size)
{
    int rc = uf_calc_eto_of_year_body(year, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ETO_OF_YEAR, "l", (long long)year);
    return rc;
}

static int uf_calc_eto_of_day_body(uf_ymd d, char *buf, size_t size)
{
    ORD_OF(d, n);
    return put_eto(fmod_pos((ll)n + 1721425 + 49, 60), buf, size);
}

int uf_calc_eto_of_day(uf_ymd d, char *buf, size_t size)
{
    int rc = uf_calc_eto_of_day_body(d, buf, size);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_CALC_ETO_OF_DAY, "d");
    return rc;
}

static int uf_calc_school_grade_body(uf_ymd birth, uf_ymd on, ll *out)
{
    ll school_year, entry, g;
    ORD_OF(birth, b);
    ORD_OF(on, o);
    if (o < b) return uf_fail(UF_ERR_INVALID, UF_DATE_E_BASE_BEFORE_BIRTH);
    school_year = on.m >= 4 ? on.y : on.y - 1;
    entry = (birth.m < 4 || (birth.m == 4 && birth.d <= 1)) ? birth.y + 6 : birth.y + 7;
    g = school_year - entry + 1;
    *out = g < 1 ? 0 : (g > 12 ? 13 : g);
    return UF_OK;
}

int uf_calc_school_grade(uf_ymd birth, uf_ymd on, ll *out)
{
    int rc = uf_calc_school_grade_body(birth, on, out);
    if (rc < 0) UF_LOOK(UF_DATES_CALC_LOOK_AGES_SCHOOL_GRADE, "dd");
    return rc;
}

