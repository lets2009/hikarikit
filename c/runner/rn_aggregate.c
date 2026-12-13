/* 期間・分類の集計（aggregate）の実行役 */
#include "rn_bz.h"
#include "uf_aggregate.h"

#define TAB(k) rn_bz_tab(&a[k])
#define LIST(k) rn_bz_list(&a[k]), rn_bz_list_n(&a[k])
#define E0 uf_err err; int rc; uf_err_init(&err);
#define S_(call) E0 char *s = NULL; rc = (call); if (rc) return rn_bz_rc(e, rc, &err); rn_bz_put_str_or_null(o, s); uf_free(s); return 0;
#define T_(call) E0 uf_rows t = {NULL, 0}; rc = (call); if (rc) return rn_bz_rc(e, rc, &err); rn_bz_put_table(o, &t); uf_rows_free(&t); return 0;
#define L_(call) E0 uf_row r = {NULL, 0}; rc = (call); if (rc) return rn_bz_rc(e, rc, &err); rn_bz_put_list(o, &r); uf_row_free(&r); return 0;

static int f_period_of(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_aggregate_period_of(&err, a[0].s, a[1].n, a[2].s, &s)) }
static int f_list_periods(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_aggregate_list_periods(&err, a[0].s, a[1].s, a[2].n, a[3].s, &r)) }
static int f_by_period(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_aggregate_by_period(&err, TAB(0), a[1].n, a[2].s, &t)) }
static int f_age_band(const rn_val *a, rn_buf *o, rn_err *e) { S_(uf_aggregate_age_band(&err, a[0].n, a[1].n, a[2].n, &s)) }
static int f_by_age_band(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_aggregate_by_age_band(&err, LIST(0), a[1].s, a[2].n, a[3].n, &t)) }
static int f_bins(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_aggregate_bins(&err, LIST(0), a[1].s, &t)) }
static int f_class_of(const rn_val *a, rn_buf *o, rn_err *e) { L_(uf_aggregate_class_of(&err, a[0].s, a[1].s, a[2].s, a[3].n, &r)) }
static int f_crosstab(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_aggregate_crosstab(&err, TAB(0), a[1].s, &t)) }
static int f_group_by(const rn_val *a, rn_buf *o, rn_err *e) { T_(uf_aggregate_group_by(&err, TAB(0), a[1].s, &t)) }

void rn_register_aggregate(void)
{
    static const rn_entry tbl[] = {
        {"aggregate.period.period_of", "ses", f_period_of}, {"aggregate.period.list_periods", "sses", f_list_periods},
        {"aggregate.period.by_period", "tes", f_by_period}, {"aggregate.age.age_band", "iii", f_age_band},
        {"aggregate.age.by_age_band", "Ssii", f_by_age_band}, {"aggregate.histogram.bins", "Ss", f_bins},
        {"aggregate.histogram.class_of", "sssi", f_class_of}, {"aggregate.cross.crosstab", "ts", f_crosstab},
        {"aggregate.group.group_by", "ts", f_group_by},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
