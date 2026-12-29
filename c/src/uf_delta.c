/*
 * JP Hikari Kit 差分の抽出モジュール（C 版）  delta
 * 使い方は include/uf_delta.h。手本は Python 版 python/hikarikit/delta/diff.py。
 */
#include "uf_delta.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "uf_delta_errors.h"
#include "uf_look.h"
#include "uf_delta_look.h"

typedef struct dspec {
    int *key;
    size_t nkey;
    int *cols;      /* 比べる列（無ければ NULL） */
    size_t ncols;
    unsigned char *numset;
    int header, dupkey, trim;
} dspec;

static dspec delta_spec(uf_ctx *c, const char *spec)
{
    static const char *const allowed[] = {"key", "cols", "header", "dupkey", "trim", "num", NULL};
    static const char *const required[] = {"key", NULL};
    uf_spec *sp = uf_spec_parse(c, spec, allowed, required, NULL);
    dspec d;
    size_t i, j, nnum;
    int *num;
    d.key = uf_mg_parse_cols(c, uf_spec_get(sp, "key"), "key", 20, &d.nkey);
    d.cols = uf_mg_opt_cols(c, sp, "cols", UF_MG_MAX_COLS, &d.ncols);
    if (d.cols)
        for (i = 0; i < d.ncols; i++)
            for (j = 0; j < d.nkey; j++)
                if (d.cols[i] == d.key[j]) uf_invalid_code(c, UF_DELTA_E_COLS_OVERLAP_KEY, "cols");
    num = uf_mg_opt_cols(c, sp, "num", UF_MG_MAX_COLS, &nnum);
    d.numset = (unsigned char *)uf_alloc(c, UF_MG_MAX_COLS + 2);
    for (i = 0; i < nnum; i++) d.numset[num[i]] = 1;
    d.header = (int)uf_mg_opt_int(c, sp, "header", 0, 1, 0);
    d.dupkey = (int)uf_mg_opt_int(c, sp, "dupkey", 0, 2, 0);
    d.trim = (int)uf_mg_opt_int(c, sp, "trim", 0, 1, 0);
    return d;
}

/* キーの組と行 */
typedef struct item { const char **k; size_t nk, i; const uf_row *r; } item;   /* nk はキーの列数（比較関数に渡すため各要素が持つ） */

static int cmp_keys_n(const char *const *a, const char *const *b, size_t n)
{
    size_t j;
    for (j = 0; j < n; j++) {
        int r = strcmp(a[j], b[j]);
        if (r) return r;
    }
    return 0;
}

static int cmp_item(const void *a, const void *b)
{
    const item *x = (const item *)a, *y = (const item *)b;
    int r = cmp_keys_n(x->k, y->k, x->nk);
    if (r) return r;
    return x->i < y->i ? -1 : x->i > y->i;
}

/* キーの順に並べた行（同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行） */
static item *load_keyed(uf_ctx *c, const uf_rows *table, const dspec *d, const char *label, size_t *n)
{
    item *items;
    size_t i, k = 0, m = 0, min_dup = 0;
    int has_dup = 0;
    item *out;
    uf_mg_check_table(c, table);
    items = (item *)uf_alloc(c, (table->n + 1) * sizeof *items);
    for (i = 1; i <= table->n; i++) {
        const uf_row *r = &table->rows[i - 1];
        size_t j;
        if (d->header && i == 1) continue;
        items[k].k = (const char **)uf_alloc(c, d->nkey * sizeof(char *));
        for (j = 0; j < d->nkey; j++) {
            const char *v = uf_mg_cell(r, (size_t)d->key[j]);
            items[k].k[j] = d->trim ? uf_mg_strip(c, v) : v;
        }
        items[k].nk = d->nkey;
        items[k].i = i;
        items[k].r = r;
        k++;
    }
    if (k) qsort(items, k, sizeof items[0], cmp_item);
    out = (item *)uf_alloc(c, (k + 1) * sizeof *out);
    for (i = 0; i < k; i++) {
        if (m > 0 && cmp_keys_n(out[m - 1].k, items[i].k, d->nkey) == 0) {
            if (!has_dup || items[i].i < min_dup) min_dup = items[i].i;
            has_dup = 1;
            if (d->dupkey == 2) out[m - 1] = items[i];
            continue;
        }
        out[m++] = items[i];
    }
    if (has_dup && d->dupkey == 0) uf_invalid_code(c, UF_DELTA_E_DUPLICATE_KEY, uf_sprintf(c, "%s:%lu", label, (unsigned long)min_dup));
    *n = m;
    return out;
}

static int cells_equal(uf_ctx *c, const char *a, const char *b, int trim, int numeric)
{
    uf_mark m = uf_ctx_mark(c);
    int r;
    if (trim) {
        a = uf_mg_strip(c, a);
        b = uf_mg_strip(c, b);
    }
    if (numeric) {
        uf_mg_dec x, y;
        if (a[0] == '\0' && b[0] == '\0') { uf_ctx_release(c, m); return 1; }
        if (uf_mg_try_read_number(c, a, 0, &x, NULL) == 0 && uf_mg_try_read_number(c, b, 0, &y, NULL) == 0)
            r = uf_mg_dec_cmp(c, x, y) == 0;
        else
            r = strcmp(a, b) == 0;
        uf_ctx_release(c, m);
        return r;
    }
    r = strcmp(a, b) == 0;
    uf_ctx_release(c, m);
    return r;
}

typedef struct event {
    char kind;                 /* 'A' 'D' 'C' 'U' */
    const uf_row *ra, *rb;
    int *ch;                   /* 変わった列 */
    size_t nch;
} event;

static event *run_delta(uf_ctx *c, const uf_rows *before, const uf_rows *after, const char *spec, dspec *d, size_t *nev)
{
    item *A, *B;
    size_t na, nb, i = 0, j = 0, w, ne = 0, ncmp, k;
    int *cmp_cols;
    event *ev;
    *d = delta_spec(c, spec);
    A = load_keyed(c, before, d, "before", &na);
    B = load_keyed(c, after, d, "after", &nb);
    w = uf_mg_width(before) > uf_mg_width(after) ? uf_mg_width(before) : uf_mg_width(after);
    if (d->cols) {
        cmp_cols = d->cols;
        ncmp = d->ncols;
    } else {
        cmp_cols = (int *)uf_alloc(c, (w + 1) * sizeof(int));
        ncmp = 0;
        for (k = 1; k <= w; k++) {
            size_t q;
            int inkey = 0;
            for (q = 0; q < d->nkey; q++)
                if ((size_t)d->key[q] == k) inkey = 1;
            if (!inkey) cmp_cols[ncmp++] = (int)k;
        }
    }
    ev = (event *)uf_alloc(c, (na + nb + 1) * sizeof *ev);
    while (i < na || j < nb) {
        event *e = &ev[ne++];
        int r = (i < na && j < nb) ? cmp_keys_n(A[i].k, B[j].k, d->nkey) : (j >= nb ? -1 : 1);
        memset(e, 0, sizeof *e);
        if (r < 0) {
            e->kind = 'D';
            e->ra = A[i].r;
            i++;
        } else if (r > 0) {
            e->kind = 'A';
            e->rb = B[j].r;
            j++;
        } else {
            size_t q;
            e->ra = A[i].r;
            e->rb = B[j].r;
            e->ch = (int *)uf_alloc(c, (ncmp + 1) * sizeof(int));
            for (q = 0; q < ncmp; q++) {
                int col = cmp_cols[q];
                if (!cells_equal(c, uf_mg_cell(e->ra, (size_t)col), uf_mg_cell(e->rb, (size_t)col), d->trim,
                                 col <= UF_MG_MAX_COLS && d->numset[col]))
                    e->ch[e->nch++] = col;
            }
            e->kind = e->nch ? 'C' : 'U';
            i++;
            j++;
        }
    }
    *nev = ne;
    return ev;
}

static void rows_of(uf_ctx *c, const event *ev, size_t n, char kind, int use_after, uf_rows *out)
{
    uf_tb tb;
    size_t i;
    uf_tb_init(&tb);
    for (i = 0; i < n; i++) {
        const uf_row *r;
        if (ev[i].kind != kind) continue;
        r = use_after ? ev[i].rb : ev[i].ra;
        uf_tb_add(c, &tb, r->cells, r->n);
    }
    uf_rows_out(c, &tb, out);
}

static int uf_delta_diff_diff_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n, i, q, j;
    event *ev;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    uf_tb_init(&tb);
    for (i = 0; i < n; i++) {
        const uf_row *kr;
        if (ev[i].kind == 'U') continue;
        kr = ev[i].rb ? ev[i].rb : ev[i].ra;
        if (ev[i].kind == 'A' || ev[i].kind == 'D') {
            char **cells = (char **)uf_alloc(&c, (4 + d.nkey) * sizeof(char *));
            cells[0] = (char *)(ev[i].kind == 'A' ? "A" : "D");
            cells[1] = (char *)"0";
            cells[2] = (char *)"";
            cells[3] = (char *)"";
            for (j = 0; j < d.nkey; j++) cells[4 + j] = (char *)uf_mg_cell(kr, (size_t)d.key[j]);
            uf_tb_add(&c, &tb, cells, 4 + d.nkey);
        } else {
            for (q = 0; q < ev[i].nch; q++) {
                char **cells = (char **)uf_alloc(&c, (4 + d.nkey) * sizeof(char *));
                cells[0] = (char *)"C";
                cells[1] = uf_sprintf(&c, "%d", ev[i].ch[q]);
                cells[2] = (char *)uf_mg_cell(ev[i].ra, (size_t)ev[i].ch[q]);
                cells[3] = (char *)uf_mg_cell(ev[i].rb, (size_t)ev[i].ch[q]);
                for (j = 0; j < d.nkey; j++) cells[4 + j] = (char *)uf_mg_cell(kr, (size_t)d.key[j]);
                uf_tb_add(&c, &tb, cells, 4 + d.nkey);
            }
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_delta_diff_diff(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    int rc = uf_delta_diff_diff_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_DIFF, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}

static int uf_delta_diff_added_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n;
    event *ev;
    out->rows = NULL;
    out->n = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    rows_of(&c, ev, n, 'A', 1, out);
    return UF_END(c, err);
}

int uf_delta_diff_added(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    int rc = uf_delta_diff_added_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_ADDED, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}

static int uf_delta_diff_deleted_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n;
    event *ev;
    out->rows = NULL;
    out->n = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    rows_of(&c, ev, n, 'D', 0, out);
    return UF_END(c, err);
}

int uf_delta_diff_deleted(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    int rc = uf_delta_diff_deleted_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_DELETED, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}

static int uf_delta_diff_changed_rows_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n;
    event *ev;
    out->rows = NULL;
    out->n = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    rows_of(&c, ev, n, 'C', 1, out);
    return UF_END(c, err);
}

int uf_delta_diff_changed_rows(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec,
                               uf_rows *out)
{
    int rc = uf_delta_diff_changed_rows_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_CHANGED_ROWS, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}

static int uf_delta_diff_summary_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, long long out[4])
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n, i;
    event *ev;
    long long cnt[4] = {0, 0, 0, 0};
    out[0] = out[1] = out[2] = out[3] = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    for (i = 0; i < n; i++) {
        switch (ev[i].kind) {
        case 'A': cnt[0]++; break;
        case 'C': cnt[1]++; break;
        case 'D': cnt[2]++; break;
        default: cnt[3]++; break;
        }
    }
    memcpy(out, cnt, sizeof cnt);
    return UF_END(c, err);
}

int uf_delta_diff_summary(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec,
                          long long out[4])
{
    int rc = uf_delta_diff_summary_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_SUMMARY, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}

static int uf_delta_diff_changed_columns_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out)
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n, i, q, maxc = 0;
    event *ev;
    size_t *cnt;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    for (i = 0; i < n; i++)
        for (q = 0; q < ev[i].nch; q++)
            if ((size_t)ev[i].ch[q] > maxc) maxc = (size_t)ev[i].ch[q];
    cnt = (size_t *)uf_alloc(&c, (maxc + 1) * sizeof(size_t));
    for (i = 0; i < n; i++)
        for (q = 0; q < ev[i].nch; q++) cnt[ev[i].ch[q]]++;
    uf_tb_init(&tb);
    for (i = 1; i <= maxc; i++)
        if (cnt[i]) uf_tb_addv(&c, &tb, uf_sprintf(&c, "%lu", (unsigned long)i), uf_sprintf(&c, "%lu", (unsigned long)cnt[i]), (const char *)NULL);
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_delta_diff_changed_columns(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec,
                                  uf_rows *out)
{
    int rc = uf_delta_diff_changed_columns_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_CHANGED_COLUMNS, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}

static int uf_delta_diff_is_same_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, int *out)
{
    UF_BEGIN(c, err);
    dspec d;
    size_t n, i;
    event *ev;
    int same = 1;
    *out = 0;
    ev = run_delta(&c, before, after, spec, &d, &n);
    for (i = 0; i < n; i++)
        if (ev[i].kind != 'U') same = 0;
    *out = same;
    return UF_END(c, err);
}

int uf_delta_diff_is_same(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, int *out)
{
    int rc = uf_delta_diff_is_same_body(err, before, after, spec, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DELTA_LOOK_DIFF_IS_SAME, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), spec);
    return rc;
}
