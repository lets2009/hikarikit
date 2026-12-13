/* 統計モジュール（stats）の実行役 */
#include "rn_bz.h"
#include "uf_stats.h"

#define LIST(k) rn_bz_list(&a[k]), rn_bz_list_n(&a[k])
#define FAIL(rc) rn_bz_rc(e, (rc), &err)

static int out_str(rn_buf *o, rn_err *e, int rc, uf_err *err, char *s)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_str_or_null(o, s);
    uf_free(s);
    return 0;
}

#define STR(call) uf_err err; char *s = NULL; uf_err_init(&err); { int rc = (call); return out_str(o, e, rc, &err, s); }

static int f_count(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    long long v = 0;
    int rc;
    uf_err_init(&err);
    rc = uf_stats_count(&err, LIST(0), &v);
    if (rc) return FAIL(rc);
    rn_put_ll(o, v);
    return 0;
}
static int f_sum(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_sum(&err, LIST(0), &s)) }
static int f_min(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_min(&err, LIST(0), &s)) }
static int f_max(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_max(&err, LIST(0), &s)) }
static int f_range(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_range(&err, LIST(0), &s)) }
static int f_mean(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_mean(&err, LIST(0), a[1].n, a[2].n, &s)) }
static int f_median(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_median(&err, LIST(0), a[1].n, a[2].n, &s)) }
static int f_mode(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_mode(&err, LIST(0), a[1].n, &s)) }
static int f_quantile(const rn_val *a, rn_buf *o, rn_err *e)
{
    STR(uf_stats_quantile(&err, LIST(0), a[1].s, a[2].n, a[3].n, a[4].n, &s))
}
static int f_iqr(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_iqr(&err, LIST(0), a[1].n, a[2].n, a[3].n, &s)) }
static int f_variance(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_variance(&err, LIST(0), a[1].n, a[2].n, a[3].n, &s)) }
static int f_stddev(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_stddev(&err, LIST(0), a[1].n, a[2].n, a[3].n, &s)) }
static int f_covariance(const rn_val *a, rn_buf *o, rn_err *e)
{
    STR(uf_stats_covariance(&err, LIST(0), LIST(1), a[2].n, a[3].n, a[4].n, &s))
}
static int f_weighted_mean(const rn_val *a, rn_buf *o, rn_err *e)
{
    STR(uf_stats_weighted_mean(&err, LIST(0), LIST(1), a[2].n, a[3].n, &s))
}
static int f_sqrt(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_sqrt(&err, a[0].s, a[1].n, a[2].n, &s)) }
static int f_round(const rn_val *a, rn_buf *o, rn_err *e) { STR(uf_stats_round(&err, a[0].s, a[1].n, a[2].n, &s)) }

static int f_modes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_row r = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_stats_modes(&err, LIST(0), &r);
    if (rc) return FAIL(rc);
    rn_bz_put_list(o, &r);
    uf_row_free(&r);
    return 0;
}

void rn_register_stats(void)
{
    static const rn_entry tbl[] = {
        {"stats.basic.count", "S", f_count},
        {"stats.basic.sum", "S", f_sum},
        {"stats.basic.min", "S", f_min},
        {"stats.basic.max", "S", f_max},
        {"stats.basic.range", "S", f_range},
        {"stats.basic.mean", "Sie", f_mean},
        {"stats.basic.median", "Sie", f_median},
        {"stats.basic.mode", "Se", f_mode},
        {"stats.basic.modes", "S", f_modes},
        {"stats.basic.quantile", "Sseie", f_quantile},
        {"stats.basic.iqr", "Seie", f_iqr},
        {"stats.basic.variance", "Seie", f_variance},
        {"stats.basic.stddev", "Seie", f_stddev},
        {"stats.basic.covariance", "SSeie", f_covariance},
        {"stats.basic.weighted_mean", "SSie", f_weighted_mean},
        {"stats.basic.sqrt", "sie", f_sqrt},
        {"stats.basic.round", "sie", f_round},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
