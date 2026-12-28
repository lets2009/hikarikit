/* 突合モジュールの実行役 */
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_tsugo.h"

/* 実行役の表（rn_table）を突合の表にする。解放は tab_free */
static int tab_make(const rn_table *t, uf_tsugo_table *out, uf_tsugo_row **rowsp)
{
    size_t i;
    uf_tsugo_row *rows = (uf_tsugo_row *)calloc(t->n + 1, sizeof *rows);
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

static int f_reconcile(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_tsugo_table l, r;
    uf_tsugo_row *lrows = NULL, *rrows = NULL;
    uf_tsugo_match_row *res = NULL;
    size_t n = 0, i;
    int rc;
    rc = tab_make(&a[0].tab, &l, &lrows);
    if (rc == UF_OK) rc = tab_make(&a[1].tab, &r, &rrows);
    if (rc == UF_OK) rc = uf_tsugo_reconcile(&l, &r, a[2].s, &res, &n);
    free(lrows);
    free(rrows);
    if (rc != UF_OK) {
        if (rc == UF_ERR_BUFFER) return rn_fail(e, "!INTERNAL", "メモリが足りません");
        return rn_rc_code(e, rc);
    }
    for (i = 0; i < n; i++) {
        static const char *const names[] = {"MATCH", "DIFF", "LEFT", "RIGHT", "BAD"};
        if (i) rn_putc(o, ';');
        rn_put(o, names[res[i].status]);
        rn_putc(o, '|');
        rn_put_ll(o, (long long)res[i].left);
        rn_putc(o, '|');
        rn_put_ll(o, (long long)res[i].right);
        rn_putc(o, '|');
        rn_put_cell(o, res[i].columns);
    }
    uf_tsugo_free_rows(res, n);
    return 0;
}

static int status_of(const char *s)
{
    static const char *const names[] = {"MATCH", "DIFF", "LEFT", "RIGHT", "BAD"};
    int i;
    for (i = 0; i < 5; i++) if (strcmp(s, names[i]) == 0) return i;
    return 99;     /* 知らない状態は summary が !INVALID にする */
}

static int f_summary(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t i, n = a[0].tab.n;
    uf_tsugo_match_row *rows = (uf_tsugo_match_row *)calloc(n + 1, sizeof *rows);
    char out[256];
    int rc;
    if (!rows) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    for (i = 0; i < n; i++) {
        rows[i].status = status_of(a[0].tab.rows[i].n > 0 ? a[0].tab.rows[i].cells[0] : "");
        rows[i].columns = (char *)"";
    }
    rc = uf_tsugo_summary(rows, n, out, sizeof out);
    free(rows);
    if (rc != UF_OK) return rn_rc_code(e, rc);
    rn_put_str(o, out);
    return 0;
}

static int f_find(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t idx[UF_TSUGO_MAX_ITEMS], n = 0, i;
    int rc = uf_tsugo_find(a[0].ll, a[0].nll, a[1].n, a[2].s, idx, UF_TSUGO_MAX_ITEMS, &n);
    if (rc != UF_OK) return rn_rc_code(e, rc);
    for (i = 0; i < n; i++) {
        if (i) rn_putc(o, '|');
        rn_put_ll(o, (long long)idx[i]);
    }
    return 0;
}

void rn_register_tsugo(void)
{
    static const rn_entry tbl[] = {
        {"tsugo.match.reconcile", "tts", f_reconcile},
        {"tsugo.match.summary", "t", f_summary},
        {"tsugo.combination.find", "Lls", f_find},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
