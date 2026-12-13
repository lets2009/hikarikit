/* 順位・ABC 分析（ranking）の実行役 */
#include "rn_bz.h"
#include "uf_ranking.h"

#define LIST(k) rn_bz_list(&a[k]), rn_bz_list_n(&a[k])

static int f_rank(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_row r = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_rank(&err, LIST(0), a[1].n, a[2].n, &r);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_bz_put_list(o, &r);
    uf_row_free(&r);
    return 0;
}

static int f_deviation_score(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_row r = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_deviation_score(&err, LIST(0), a[1].n, a[2].n, &r);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_bz_put_list(o, &r);
    uf_row_free(&r);
    return 0;
}

static int table_out(rn_buf *o, rn_err *e, int rc, uf_err *err, uf_rows *t)
{
    if (rc) return rn_bz_rc(e, rc, err);
    rn_bz_put_table(o, t);
    uf_rows_free(t);
    return 0;
}

static int f_rank_table(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_rows t = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_rank_table(&err, rn_bz_tab(&a[0]), a[1].n, a[2].n, &t);
    return table_out(o, e, rc, &err, &t);
}

static int f_top_n(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_rows t = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_top_n(&err, rn_bz_tab(&a[0]), a[1].n, a[2].n, (int)a[3].n, &t);
    return table_out(o, e, rc, &err, &t);
}

static int f_classify(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_rows t = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_abc_classify(&err, rn_bz_tab(&a[0]), a[1].s, &t);
    return table_out(o, e, rc, &err, &t);
}

static int f_summary(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    uf_rows t = {NULL, 0};
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_abc_summary(&err, rn_bz_tab(&a[0]), a[1].n, a[2].n, &t);
    return table_out(o, e, rc, &err, &t);
}

static int f_percent_rank(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    char *s = NULL;
    int rc;
    uf_err_init(&err);
    rc = uf_ranking_percent_rank(&err, LIST(0), a[1].s, a[2].n, a[3].n, &s);
    if (rc) return rn_bz_rc(e, rc, &err);
    rn_bz_put_str_or_null(o, s);
    uf_free(s);
    return 0;
}

static int f_pareto_count(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err err;
    long long v = 0;
    int found = 0, rc;
    uf_err_init(&err);
    rc = uf_ranking_abc_pareto_count(&err, LIST(0), a[1].s, &v, &found);
    if (rc) return rn_bz_rc(e, rc, &err);
    if (found) rn_put_ll(o, v); else rn_put_null(o);
    return 0;
}

void rn_register_ranking(void)
{
    static const rn_entry tbl[] = {
        {"ranking.rank.rank", "See", f_rank},
        {"ranking.rank.rank_table", "tee", f_rank_table},
        {"ranking.rank.top_n", "tieb", f_top_n},
        {"ranking.rank.percent_rank", "Ssie", f_percent_rank},
        {"ranking.rank.deviation_score", "Sie", f_deviation_score},
        {"ranking.abc.classify", "ts", f_classify},
        {"ranking.abc.summary", "tie", f_summary},
        {"ranking.abc.pareto_count", "Ss", f_pareto_count},
    };
    rn_register_ex(tbl, sizeof tbl / sizeof tbl[0]);
}
