/* 同一判定モジュールの実行役 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_doitsu.h"

static int fail_rc(rn_err *e, int rc)
{
    if (rc == UF_ERR_BUFFER) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    return rn_rc_code(e, rc);
}

/* 実行役の表（rn_table）を同一判定の表にする。rows は呼び出し側が free */
static int tab_make(const rn_table *t, uf_doitsu_table *out, uf_doitsu_row **rowsp)
{
    size_t i;
    uf_doitsu_row *rows = (uf_doitsu_row *)calloc(t->n + 1, sizeof *rows);
    if (!rows) return UF_ERR_BUFFER;
    for (i = 0; i < t->n; i++) {
        rows[i].cells = (const char *const *)t->rows[i].cells;
        rows[i].ncells = t->rows[i].n;
    }
    out->rows = rows;
    out->nrows = t->n;
    *rowsp = rows;
    return UF_OK;
}

static int f_pair(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_doitsu_row ra, rb;
    int score = 0, rc;
    char detail[UF_DOITSU_DETAIL_MAX];
    char num[32];
    ra.cells = (const char *const *)a[0].tab.rows[0].cells;
    ra.ncells = a[0].tab.rows[0].n;
    rb.cells = (const char *const *)a[1].tab.rows[0].cells;
    rb.ncells = a[1].tab.rows[0].n;
    rc = uf_doitsu_score_pair(&ra, &rb, a[2].s, &score, detail, sizeof detail);
    if (rc != UF_OK) return fail_rc(e, rc);
    snprintf(num, sizeof num, "%d|", score);
    rn_put(o, num);
    rn_put(o, detail);
    return 0;
}

static int f_group(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_doitsu_table t;
    uf_doitsu_row *rows = NULL;
    uf_doitsu_group_row *res = NULL;
    size_t n = 0, i;
    int rc = tab_make(&a[0].tab, &t, &rows);
    if (rc == UF_OK) rc = uf_doitsu_cluster_group(&t, a[1].s, &res, &n);
    free(rows);
    if (rc != UF_OK) return fail_rc(e, rc);
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, ';');
        rn_put_ll(o, (long long)res[i].index);
        rn_putc(o, '|');
        rn_put_ll(o, (long long)res[i].cluster);
        rn_putc(o, '|');
        rn_put_ll(o, (long long)res[i].representative);
        rn_putc(o, '|');
        rn_put_ll(o, res[i].representative_score);
        rn_putc(o, '|');
        rn_put_ll(o, (long long)res[i].partner);
        rn_putc(o, '|');
        rn_put_ll(o, res[i].partner_score);
    }
    uf_doitsu_free_group(res, n);
    return 0;
}

static int f_pairs(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_doitsu_table t;
    uf_doitsu_row *rows = NULL;
    uf_doitsu_pair_row *res = NULL;
    size_t n = 0, i;
    int rc = tab_make(&a[0].tab, &t, &rows);
    if (rc == UF_OK) rc = uf_doitsu_cluster_pairs(&t, a[1].s, &res, &n);
    free(rows);
    if (rc != UF_OK) return fail_rc(e, rc);
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, ';');
        rn_put_ll(o, (long long)res[i].a);
        rn_putc(o, '|');
        rn_put_ll(o, (long long)res[i].b);
        rn_putc(o, '|');
        rn_put_ll(o, res[i].score);
        rn_putc(o, '|');
        rn_put_cell(o, res[i].detail);
    }
    uf_doitsu_free_pairs(res, n);
    return 0;
}

void rn_register_doitsu(void)
{
    static const rn_entry tbl[] = {
        {"doitsu.score.pair", "SSs", f_pair},
        {"doitsu.cluster.group", "ts", f_group},
        {"doitsu.cluster.pairs", "ts", f_pairs},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
