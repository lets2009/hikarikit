/* 日付モジュールの実行役 */
#include <stdio.h>
#include <string.h>

#include "rn.h"
#include "uf_date.h"

static int closed_cb(int y, int m, int d, void *ctx)
{
    const rn_val *l = (const rn_val *)ctx;
    size_t i;
    for (i = 0; i < l->ndl; i++)
        if (l->dl[i].y == y && l->dl[i].m == m && l->dl[i].d == d) return 1;
    return 0;
}

static uf_calendar mkcal(const rn_val *flags, const rn_val *closed)
{
    uf_calendar c;
    c.flags = (unsigned)rn_int(flags);
    c.is_closed = closed->ndl ? closed_cb : NULL;
    c.ctx = (void *)closed;
    return c;
}

static int f_wareki_format(const rn_val *a, rn_buf *o, rn_err *e)
{
    char buf[64];
    int rc;
    RN_ENUM_RANGE(e, &a[1], UF_WAREKI_KANJI, UF_WAREKI_ALPHA_PAD);
    rc = uf_wareki_format(a[0].dt.y, a[0].dt.m, a[0].dt.d, rn_int(&a[1]), buf, sizeof buf);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_str(o, buf);
    return 0;
}

static int f_wareki_parse(const rn_val *a, rn_buf *o, rn_err *e)
{
    int y, m, d, rc = uf_wareki_parse(a[0].s, &y, &m, &d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_date(o, y, m, d);
    return 0;
}

static int f_holiday_name(const rn_val *a, rn_buf *o, rn_err *e)
{
    const char *n;
    int rc = uf_is_holiday(a[0].dt.y, a[0].dt.m, a[0].dt.d);   /* 1955〜2099 年の外は !RANGE（!NULL にしない） */
    if (rc < 0) return rn_rc_code(e, rc);
    n = uf_holiday_name(a[0].dt.y, a[0].dt.m, a[0].dt.d);
    if (n) rn_put_str(o, n); else rn_put_null(o);
    return 0;
}

static int f_is_holiday(const rn_val *a, rn_buf *o, rn_err *e)
{
    int rc = uf_is_holiday(a[0].dt.y, a[0].dt.m, a[0].dt.d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_bool(o, rc);
    return 0;
}

static int f_is_business_day(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_calendar c = mkcal(&a[1], &a[2]);
    int rc = uf_is_business_day(&c, a[0].dt.y, a[0].dt.m, a[0].dt.d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_bool(o, rc);
    return 0;
}

static int f_add_business_days(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_calendar c = mkcal(&a[2], &a[3]);
    int y, m, d, rc = uf_add_business_days(&c, a[0].dt.y, a[0].dt.m, a[0].dt.d, rn_int(&a[1]), &y, &m, &d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_date(o, y, m, d);
    return 0;
}

static int f_adjust(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_calendar c = mkcal(&a[2], &a[3]);
    int y, m, d, rc;
    RN_ENUM_RANGE(e, &a[1], UF_ADJ_NONE, UF_ADJ_MODIFIED_PRECEDING);
    rc = uf_adjust_business_day(&c, a[0].dt.y, a[0].dt.m, a[0].dt.d, rn_int(&a[1]), &y, &m, &d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_date(o, y, m, d);
    return 0;
}

static int f_count(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_calendar c = mkcal(&a[2], &a[3]);
    long n = 0;
    int rc = uf_count_business_days(&c, a[0].dt.y, a[0].dt.m, a[0].dt.d, a[1].dt.y, a[1].dt.m, a[1].dt.d, &n);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_ll(o, n);
    return 0;
}

static int f_payment_date(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_calendar c = mkcal(&a[5], &a[6]);
    int y, m, d, rc;
    RN_ENUM_RANGE(e, &a[4], UF_ADJ_NONE, UF_ADJ_MODIFIED_PRECEDING);
    rc = uf_payment_date(&c, a[0].dt.y, a[0].dt.m, a[0].dt.d, rn_int(&a[1]), rn_int(&a[2]), rn_int(&a[3]),
                             rn_int(&a[4]), &y, &m, &d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_date(o, y, m, d);
    return 0;
}

static int f_nth(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_calendar c = mkcal(&a[3], &a[4]);
    int y, m, d, rc = uf_nth_business_day(&c, rn_int(&a[0]), rn_int(&a[1]), rn_int(&a[2]), &y, &m, &d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_date(o, y, m, d);
    return 0;
}

static int f_age(const rn_val *a, rn_buf *o, rn_err *e)
{
    int rc = uf_age(a[0].dt.y, a[0].dt.m, a[0].dt.d, a[1].dt.y, a[1].dt.m, a[1].dt.d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_ll(o, rc);
    return 0;
}

static int f_school_entry(const rn_val *a, rn_buf *o, rn_err *e)
{
    int rc = uf_school_entry_year(a[0].dt.y, a[0].dt.m, a[0].dt.d);
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_ll(o, rc);
    return 0;
}

void rn_register_date(void)
{
    static const rn_entry tbl[] = {
        {"dates.wareki.format", "de", f_wareki_format},
        {"dates.wareki.parse", "s", f_wareki_parse},
        {"dates.holidays.name_of", "d", f_holiday_name},
        {"dates.holidays.is_holiday", "d", f_is_holiday},
        {"dates.business_calendar.is_business_day", "diD", f_is_business_day},
        {"dates.business_calendar.add_business_days", "diiD", f_add_business_days},
        {"dates.business_calendar.adjust", "deiD", f_adjust},
        {"dates.business_calendar.count_business_days", "ddiD", f_count},
        {"dates.business_calendar.payment_date", "diiieiD", f_payment_date},
        {"dates.business_calendar.nth_business_day_of_month", "iiiiD", f_nth},
        {"dates.ages.age", "dd", f_age},
        {"dates.ages.school_entry_year", "d", f_school_entry},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
