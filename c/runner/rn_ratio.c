/* 比率・伸び率（ratio）の実行役 */
#include "rn_bz.h"
#include "uf_ratio.h"

#define LIST(k) rn_bz_list(&a[k]), rn_bz_list_n(&a[k])

static int str_out(rn_buf *o, rn_err *e, int rc, uf_err *err, char *s)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_str_or_null(o, s);
    uf_free(s);
    return 0;
}

static int list_out(rn_buf *o, rn_err *e, int rc, uf_err *err, uf_row *r)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_list(o, r);
    uf_row_free(r);
    return 0;
}

#define S_(call) uf_err err; char *s = NULL; int rc; uf_err_init(&err); rc = (call); return str_out(o, e, rc, &err, s);
#define L_(call) uf_err err; uf_row r = {NULL, 0}; int rc; uf_err_init(&err); rc = (call); return list_out(o, e, rc, &err, &r);

static int f_percent(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_ratio_percent(&err, a[0].s, a[1].s, a[2].n, a[3].n, a[4].n, &s)) }
static int f_growth(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_ratio_growth(&err, a[0].s, a[1].s, a[2].n, a[3].n, &s)) }
static int f_achievement(const rn_val *a, rn_buf *o, rn_err *e)
{
    S_(uf_ratio_achievement(&err, a[0].s, a[1].s, a[2].s, a[3].n, a[4].n, &s))
}
static int f_share(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_ratio_share(&err, LIST(0), a[1].n, a[2].n, &r)) }
static int f_share_fit(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_ratio_share_fit(&err, LIST(0), a[1].n, &r)) }
static int f_contribution(const rn_val *a, rn_buf *o, rn_err *e)
{
    L_(uf_ratio_contribution(&err, LIST(0), LIST(1), a[2].n, a[3].n, a[4].n, &r))
}
static int f_moving_average(const rn_val *a, rn_buf *o, rn_err *e)
{
    L_(uf_ratio_moving_average(&err, LIST(0), a[1].n, a[2].n, a[3].n, a[4].n, &r))
}
static int f_cumulative(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_ratio_cumulative(&err, LIST(0), &r)) }
static int f_cumulative_share(const rn_val *a, rn_buf *o, rn_err *e)
{
    L_(uf_ratio_cumulative_share(&err, LIST(0), a[1].n, a[2].n, &r))
}
static int f_index(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_ratio_index(&err, LIST(0), a[1].n, a[2].n, a[3].n, &r)) }

static int f_series_change(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_rows t = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ratio_series_change(&err, rn_bz_tab(&a[0]), a[1].n, a[2].n, a[3].n, &t);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_bz_put_table(o, &t);
    uf_rows_free(&t);
    return 0;
}

void rn_register_ratio(void)
{
    static const rn_entry tbl[] = {
        {"ratio.rate.percent", "sseie", f_percent},
        {"ratio.rate.share", "Sie", f_share},
        {"ratio.rate.share_fit", "Si", f_share_fit},
        {"ratio.rate.growth", "ssie", f_growth},
        {"ratio.rate.achievement", "sssie", f_achievement},
        {"ratio.rate.contribution", "SSeie", f_contribution},
        {"ratio.rate.series_change", "tiie", f_series_change},
        {"ratio.series.moving_average", "Siiie", f_moving_average},
        {"ratio.series.cumulative", "S", f_cumulative},
        {"ratio.series.cumulative_share", "Sie", f_cumulative_share},
        {"ratio.series.index", "Siie", f_index},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
