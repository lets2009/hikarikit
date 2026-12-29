/*
 * JP Hikari Kit 移行の照合モジュール（C 版）  reconcile_totals
 * 使い方は include/uf_reconcile_totals.h。手本は Python 版 python/hikarikit/reconcile_totals/totals.py。
 */
#include "uf_reconcile_totals.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "uf_migrate_errors.h"
#include "uf_reconcile_totals_errors.h"
#include "uf_look.h"
#include "uf_reconcile_totals_look.h"

typedef unsigned char dg_t[32];

/* ---------------------------------------------------------------- ダイジェスト */

static void enc_put(uf_ctx *c, uf_sb *sb, const char *s)
{
    size_t n = strlen(s);
    uf_sb_printf(c, sb, "%lu:", (unsigned long)n);
    uf_sb_putn(c, sb, s, n);
}

static void cell_digest(uf_ctx *c, const char *s, unsigned char out[32])
{
    uf_mark m = uf_ctx_mark(c);
    uf_sb sb;
    uf_sb_init(c, &sb);
    uf_sb_putc(c, &sb, 'C');
    enc_put(c, &sb, s);
    uf_sha256((const unsigned char *)sb.p, sb.len, out);
    uf_ctx_release(c, m);
}

static void row_digest(uf_ctx *c, char *const *cells, size_t n, unsigned char out[32])
{
    uf_mark m = uf_ctx_mark(c);
    uf_sb sb;
    size_t i;
    uf_sb_init(c, &sb);
    uf_sb_putc(c, &sb, 'R');
    uf_sb_printf(c, &sb, "%lu;", (unsigned long)n);
    for (i = 0; i < n; i++) enc_put(c, &sb, cells[i]);
    uf_sha256((const unsigned char *)sb.p, sb.len, out);
    uf_ctx_release(c, m);
}

static char *hex_of(uf_ctx *c, const unsigned char *b, size_t n)
{
    static const char H[] = "0123456789abcdef";
    char *r = (char *)uf_alloc(c, n * 2 + 1);
    size_t i;
    for (i = 0; i < n; i++) {
        r[i * 2] = H[b[i] >> 4];
        r[i * 2 + 1] = H[b[i] & 15];
    }
    r[n * 2] = '\0';
    return r;
}

/* 順序によらないハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの整数として足し（2^128 を法とする）、32 桁の 16 進にする */
static char *set_hash(uf_ctx *c, const dg_t *ds, size_t n)
{
    unsigned char t[16];
    size_t i;
    int k;
    memset(t, 0, sizeof t);
    for (i = 0; i < n; i++) {
        unsigned carry = 0;
        for (k = 15; k >= 0; k--) {
            unsigned s = (unsigned)t[k] + (unsigned)ds[i][k] + carry;
            t[k] = (unsigned char)(s & 0xFF);
            carry = s >> 8;
        }
    }
    return hex_of(c, t, 16);
}

/* 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする */
static char *ordered_hash(uf_ctx *c, const dg_t *ds, size_t n)
{
    unsigned char out[32];
    unsigned char *buf = (unsigned char *)uf_alloc(c, n * 32 + 1);
    size_t i;
    for (i = 0; i < n; i++) memcpy(buf + i * 32, ds[i], 32);
    uf_sha256(buf, n * 32, out);
    return hex_of(c, out, 16);
}

/* ---------------------------------------------------------------- セルの整え */

/* 位置 col（0 なら行だけ）の where */
static const char *where_of(uf_ctx *c, size_t ri, size_t col)
{
    return col ? uf_sprintf(c, "%lu:%lu", (unsigned long)ri, (unsigned long)col) : uf_sprintf(c, "%lu", (unsigned long)ri);
}

static const char *norm_cell(uf_ctx *c, const char *text, int trim, int num, size_t ri, size_t col)
{
    if (trim) text = uf_mg_strip(c, text);
    if (num) {
        uf_mg_dec d;
        int rc;
        if (uf_mg_is_ws(text)) return "";
        rc = uf_mg_try_read_number(c, text, 2, &d, NULL);
        if (rc) uf_mg_at(c, rc, where_of(c, ri, col));
        return uf_mg_fmt_dec(c, d.v, d.s);
    }
    return text;
}

static unsigned char *numset_of(uf_ctx *c, const int *num, size_t n)
{
    unsigned char *s = (unsigned char *)uf_alloc(c, UF_MG_MAX_COLS + 2);
    size_t i;
    for (i = 0; i < n; i++) s[num[i]] = 1;
    return s;
}

/* 選んだ列（無ければ全列。幅は ncols_all）のセルを整える。num は選んだ列の何番目か（1 始まり） */
static char **row_cells(uf_ctx *c, const uf_row *row, const int *cols, size_t ncols, size_t ncols_all, int trim,
                        const unsigned char *numset, size_t ri, size_t *outn)
{
    size_t n = cols ? ncols : ncols_all, p;
    char **out = (char **)uf_alloc(c, (n + 1) * sizeof(char *));
    for (p = 1; p <= n; p++) {
        size_t col = cols ? (size_t)cols[p - 1] : p;
        int isnum = p <= UF_MG_MAX_COLS && numset[p];
        out[p - 1] = (char *)norm_cell(c, uf_mg_cell(row, col), trim, isnum, ri, col);
    }
    *outn = n;
    return out;
}

typedef struct ropts { int header, trim; int *num; size_t nnum; int *cols; size_t ncols; } ropts;

static ropts row_opts(uf_ctx *c, const char *options, const char *const *allowed)
{
    uf_spec *sp = uf_spec_parse(c, options, allowed, NULL, NULL);
    ropts r;
    r.header = (int)uf_mg_opt_int(c, sp, "header", 0, 1, 0);
    r.trim = (int)uf_mg_opt_int(c, sp, "trim", 0, 1, 0);
    r.num = uf_mg_opt_cols(c, sp, "num", UF_MG_MAX_COLS, &r.nnum);
    r.cols = uf_mg_opt_cols(c, sp, "cols", UF_MG_MAX_COLS, &r.ncols);
    return r;
}

static const char *const A_ROW[] = {"header", "trim", "num", "cols", NULL};
static const char *const A_COL[] = {"header", "trim", "num", NULL};

/* 表のダイジェスト（データ行ごと） */
static dg_t *digests(uf_ctx *c, const uf_rows *table, const ropts *o, const int *cols, size_t ncols, size_t *n)
{
    size_t cnt, i, w;
    uf_mg_drow *rows = uf_mg_data_rows(c, table, o->header, &cnt);
    unsigned char *ns = numset_of(c, o->num, o->nnum);
    dg_t *ds = (dg_t *)uf_alloc(c, (cnt + 1) * sizeof(dg_t));
    w = uf_mg_width(table);
    for (i = 0; i < cnt; i++) {
        size_t m;
        char **cells = row_cells(c, rows[i].row, cols, ncols, w, o->trim, ns, rows[i].n, &m);
        row_digest(c, cells, m, ds[i]);
    }
    *n = cnt;
    return ds;
}

/* 列の整えた値 */
static const char **colnorm(uf_ctx *c, const uf_mg_drow *rows, size_t cnt, int col, int trim, int num)
{
    const char **out = (const char **)uf_alloc(c, (cnt + 1) * sizeof(char *));
    size_t i;
    for (i = 0; i < cnt; i++) out[i] = norm_cell(c, uf_mg_cell(rows[i].row, (size_t)col), trim, num, rows[i].n, 0);
    return out;
}

static dg_t *cell_digests(uf_ctx *c, const char **vals, size_t n)
{
    dg_t *ds = (dg_t *)uf_alloc(c, (n + 1) * sizeof(dg_t));
    size_t i;
    for (i = 0; i < n; i++) cell_digest(c, vals[i], ds[i]);
    return ds;
}

/* ---------------------------------------------------------------- ハッシュ */

int uf_reconcile_totals_total_sha256_hex(uf_err *err, const char *t, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, uf_sha256_hex(&c, (const unsigned char *)t, strlen(t)));
    return UF_END(c, err);
}

static void column_hash_impl(uf_ctx *c, const uf_rows *table, int col, const char *options, int ordered, char **out)
{
    ropts o;
    size_t cnt;
    uf_mg_drow *rows;
    const char **vals;
    dg_t *ds;
    int numcol;
    uf_mg_need_col(c, col);
    {
        uf_spec *sp = uf_spec_parse(c, options, (const char *const[]){"header", "trim", "num", NULL}, NULL, NULL);
        o.header = (int)uf_mg_opt_int(c, sp, "header", 0, 1, 0);
        o.trim = (int)uf_mg_opt_int(c, sp, "trim", 0, 1, 0);
        numcol = (int)uf_mg_opt_int(c, sp, "num", 0, 1, 0);
    }
    rows = uf_mg_data_rows(c, table, o.header, &cnt);
    vals = colnorm(c, rows, cnt, col, o.trim, numcol);
    ds = cell_digests(c, vals, cnt);
    *out = uf_xstrdup(c, ordered ? ordered_hash(c, ds, cnt) : set_hash(c, ds, cnt));
}

static int uf_reconcile_totals_total_column_hash_body(uf_err *err, const uf_rows *table, int col, const char *options, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    column_hash_impl(&c, table, col, options, 0, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_column_hash(uf_err *err, const uf_rows *table, int col, const char *options, char **out)
{
    int rc = uf_reconcile_totals_total_column_hash_body(err, table, col, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_COLUMN_HASH, "nis", (table ? table->n : (size_t)0), (int)col, options);
    return rc;
}

static int uf_reconcile_totals_total_column_hash_ordered_body(uf_err *err, const uf_rows *table, int col, const char *options, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    column_hash_impl(&c, table, col, options, 1, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_column_hash_ordered(uf_err *err, const uf_rows *table, int col, const char *options,
                                                  char **out)
{
    int rc = uf_reconcile_totals_total_column_hash_ordered_body(err, table, col, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_COLUMN_HASH_ORDERED, "nis", (table ? table->n : (size_t)0), (int)col, options);
    return rc;
}

static int uf_reconcile_totals_total_row_hash_body(uf_err *err, char *const *cells, size_t n, const char *options, char **out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"trim", "num", NULL};
    uf_spec *sp;
    int trim;
    int *num;
    size_t nnum, m;
    unsigned char *ns, dg[32];
    uf_row row;
    char **cs;
    *out = NULL;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    trim = (int)uf_mg_opt_int(&c, sp, "trim", 0, 1, 0);
    num = uf_mg_opt_cols(&c, sp, "num", UF_MG_MAX_COLS, &nnum);
    if (n > UF_MG_MAX_COLS) uf_range_code(&c, UF_RECONCILE_TOTALS_E_ROW_TOO_WIDE);
    ns = numset_of(&c, num, nnum);
    row.cells = (char **)cells;
    row.n = n;
    cs = row_cells(&c, &row, NULL, 0, n, trim, ns, 1, &m);
    row_digest(&c, cs, m, dg);
    *out = uf_xstrdup(&c, hex_of(&c, dg, 16));
    return UF_END(c, err);
}

int uf_reconcile_totals_total_row_hash(uf_err *err, char *const *cells, size_t n, const char *options, char **out)
{
    int rc = uf_reconcile_totals_total_row_hash_body(err, cells, n, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_ROW_HASH, "ns", (size_t)n, options);
    return rc;
}

static void table_hash_impl(uf_ctx *c, const uf_rows *table, const char *options, int ordered, char **out)
{
    ropts o = row_opts(c, options, A_ROW);
    size_t n;
    dg_t *ds = digests(c, table, &o, o.cols, o.ncols, &n);
    *out = uf_xstrdup(c, ordered ? ordered_hash(c, ds, n) : set_hash(c, ds, n));
}

static int uf_reconcile_totals_total_table_hash_body(uf_err *err, const uf_rows *table, const char *options, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    table_hash_impl(&c, table, options, 0, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_table_hash(uf_err *err, const uf_rows *table, const char *options, char **out)
{
    int rc = uf_reconcile_totals_total_table_hash_body(err, table, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_TABLE_HASH, "ns", (table ? table->n : (size_t)0), options);
    return rc;
}

static int uf_reconcile_totals_total_table_hash_ordered_body(uf_err *err, const uf_rows *table, const char *options, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    table_hash_impl(&c, table, options, 1, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_table_hash_ordered(uf_err *err, const uf_rows *table, const char *options, char **out)
{
    int rc = uf_reconcile_totals_total_table_hash_ordered_body(err, table, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_TABLE_HASH_ORDERED, "ns", (table ? table->n : (size_t)0), options);
    return rc;
}

/* ---------------------------------------------------------------- 合計 */

/* 列の数（空は飛ばす。blank_mode 1 なら空は !INVALID@行）。読めなければ !INVALID@行（RANGE は !RANGE） */
static uf_mg_dec *read_col_nums(uf_ctx *c, const uf_mg_drow *rows, size_t cnt, int col, int blank_mode, size_t *nout)
{
    uf_mg_dec *vals = (uf_mg_dec *)uf_alloc(c, (cnt + 1) * sizeof *vals);
    size_t i, k = 0;
    for (i = 0; i < cnt; i++) {
        const char *s = uf_mg_cell(rows[i].row, (size_t)col);
        int rc;
        if (uf_mg_is_ws(s)) {
            if (blank_mode == 1) uf_invalid_code(c, UF_RECONCILE_TOTALS_E_BLANK_NUMBER, uf_sprintf(c, "%lu", (unsigned long)rows[i].n));
            continue;
        }
        rc = uf_mg_try_read_number(c, s, 0, &vals[k], NULL);
        if (rc) uf_mg_at(c, rc, uf_sprintf(c, "%lu", (unsigned long)rows[i].n));
        k++;
    }
    *nout = k;
    return vals;
}

static int uf_reconcile_totals_total_column_sum_body(uf_err *err, const uf_rows *table, int col, const char *options, char **out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "blank", NULL};
    uf_spec *sp;
    int h, b, sc;
    size_t cnt, nv;
    uf_mg_drow *rows;
    uf_mg_dec *vals;
    uf_big *t;
    *out = NULL;
    uf_mg_need_col(&c, col);
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    h = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    b = (int)uf_mg_opt_int(&c, sp, "blank", 0, 1, 0);
    rows = uf_mg_data_rows(&c, table, h, &cnt);
    vals = read_col_nums(&c, rows, cnt, col, b, &nv);
    t = uf_mg_sum_scaled(&c, vals, nv, 1, &sc);
    *out = uf_xstrdup(&c, uf_mg_fmt_dec(&c, t, sc));
    return UF_END(c, err);
}

int uf_reconcile_totals_total_column_sum(uf_err *err, const uf_rows *table, int col, const char *options, char **out)
{
    int rc = uf_reconcile_totals_total_column_sum_body(err, table, col, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_COLUMN_SUM, "nis", (table ? table->n : (size_t)0), (int)col, options);
    return rc;
}

typedef struct group { const char *key; size_t count; uf_mg_dec *vals; size_t nv, cap; } group;

static int cmp_group(const void *a, const void *b)
{
    return strcmp((*(group *const *)a)->key, (*(group *const *)b)->key);
}

static int uf_reconcile_totals_total_group_totals_body(uf_err *err, const uf_rows *table, int kcol, int vcol, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "trim", NULL};
    uf_spec *sp;
    int h, tr, sc = 0;
    size_t cnt, i, ng = 0, ngcap = 0, nall = 0;
    uf_mg_drow *rows;
    group **gs = NULL;
    uf_map *gm;
    uf_tb tb;
    uf_mg_dec *allv;
    out->rows = NULL;
    out->n = 0;
    uf_mg_need_col(&c, kcol);
    uf_mg_need_col(&c, vcol);
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    h = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    tr = (int)uf_mg_opt_int(&c, sp, "trim", 0, 1, 0);
    rows = uf_mg_data_rows(&c, table, h, &cnt);
    gm = uf_map_new(&c);
    allv = (uf_mg_dec *)uf_alloc(&c, (cnt + 1) * sizeof *allv);
    for (i = 0; i < cnt; i++) {
        const char *k = uf_mg_cell(rows[i].row, (size_t)kcol), *v;
        group *g;
        if (tr) k = uf_mg_strip(&c, k);
        g = (group *)uf_map_get(gm, k);
        if (!g) {
            g = (group *)uf_alloc(&c, sizeof *g);
            g->key = k;
            uf_map_put(&c, gm, k, g, NULL);
            if (ng == ngcap) gs = (group **)uf_grow(&c, gs, &ngcap, ng + 1, sizeof(group *));
            gs[ng++] = g;
        }
        g->count++;
        v = uf_mg_cell(rows[i].row, (size_t)vcol);
        if (!uf_mg_is_ws(v)) {
            uf_mg_dec d;
            int rc = uf_mg_try_read_number(&c, v, 0, &d, NULL);
            if (rc) uf_mg_at(&c, rc, uf_sprintf(&c, "%lu", (unsigned long)rows[i].n));
            if (g->nv == g->cap) g->vals = (uf_mg_dec *)uf_grow(&c, g->vals, &g->cap, g->nv + 1, sizeof(uf_mg_dec));
            g->vals[g->nv++] = d;
            allv[nall++] = d;
        }
    }
    for (i = 0; i < nall; i++)
        if (allv[i].s > sc) sc = allv[i].s;
    if (sc > UF_MG_MAX_SCALE_SUM) uf_range_code(&c, UF_MIGRATE_E_SCALE_TOO_LARGE);
    if (ng) qsort(gs, ng, sizeof gs[0], cmp_group);
    uf_tb_init(&tb);
    for (i = 0; i < ng; i++) {
        int s2;
        uf_big *tot;
        char **cells;
        /* 合計の桁数は全体の最大にそろえる（(0, sc) を 1 つ足して計算する） */
        uf_mg_dec *vs = (uf_mg_dec *)uf_alloc(&c, (gs[i]->nv + 1) * sizeof *vs);
        memcpy(vs, gs[i]->vals, gs[i]->nv * sizeof *vs);
        vs[gs[i]->nv].v = uf_big_from_ll(&c, 0);
        vs[gs[i]->nv].s = sc;
        tot = uf_mg_sum_scaled(&c, vs, gs[i]->nv + 1, 1, &s2);
        cells = (char **)uf_alloc(&c, 3 * sizeof(char *));
        cells[0] = (char *)gs[i]->key;
        cells[1] = uf_sprintf(&c, "%lu", (unsigned long)gs[i]->count);
        cells[2] = uf_mg_fmt_dec(&c, tot, s2);
        uf_tb_add(&c, &tb, cells, 3);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_group_totals(uf_err *err, const uf_rows *table, int kcol, int vcol, const char *options,
                                           uf_rows *out)
{
    int rc = uf_reconcile_totals_total_group_totals_body(err, table, kcol, vcol, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_GROUP_TOTALS, "niis", (table ? table->n : (size_t)0), (int)kcol, (int)vcol, options);
    return rc;
}

/* ---------------------------------------------------------------- コントロールトータル */

enum { CT_SUM, CT_HASH, CT_ORDHASH, CT_NONBLANK, CT_BLANK, CT_DISTINCT };
static const char *const CT_KINDS[] = {"sum", "hash", "ordhash", "nonblank", "blank", "distinct", NULL};

typedef struct ct_item { int col, kind; } ct_item;

static int uf_reconcile_totals_total_control_totals_body(uf_err *err, const uf_rows *table, const char *spec, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed_spec[] = {"cols", "table", NULL};
    uf_spec *sp;
    ct_item *items = NULL;
    size_t nitems = 0, i, cnt;
    const char *tk;
    ropts o;
    uf_mg_drow *rows;
    uf_tb tb;
    unsigned char *ns;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, spec, allowed_spec, NULL, NULL);
    {
        const char *cols = uf_spec_get(sp, "cols");
        if (cols) {
            size_t parts = 1;
            const char *p;
            for (p = cols; *p; p++)
                if (*p == ',') parts++;
            if (parts > UF_MG_MAX_COLS) uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_CONTROL_SPEC, "cols");
            items = (ct_item *)uf_alloc(&c, parts * sizeof *items);
            p = cols;
            for (;;) {
                const char *e = strchr(p, ','), *colon;
                size_t len = e ? (size_t)(e - p) : strlen(p), cl, j;
                int x = 0, kind = -1, k;
                colon = (const char *)memchr(p, ':', len);
                cl = colon ? (size_t)(colon - p) : len;
                if (cl == 0 || cl > 4 || p[0] == '0') uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_CONTROL_SPEC, "cols");
                for (j = 0; j < cl; j++) {
                    if (p[j] < '0' || p[j] > '9') uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_CONTROL_SPEC, "cols");
                    x = x * 10 + (p[j] - '0');
                }
                if (x > UF_MG_MAX_COLS) uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_CONTROL_SPEC, "cols");
                if (colon) {
                    size_t kl = len - cl - 1;
                    for (k = 0; CT_KINDS[k]; k++)
                        if (strlen(CT_KINDS[k]) == kl && memcmp(CT_KINDS[k], colon + 1, kl) == 0) kind = k;
                }
                if (kind < 0) uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_CONTROL_SPEC, "cols");
                items[nitems].col = x;
                items[nitems].kind = kind;
                nitems++;
                if (!e) break;
                p = e + 1;
            }
        }
    }
    tk = uf_spec_get(sp, "table");
    if (tk && strcmp(tk, "hash") != 0 && strcmp(tk, "ordhash") != 0) uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_CONTROL_SPEC, "table");
    o = row_opts(&c, options, A_COL);
    rows = uf_mg_data_rows(&c, table, o.header, &cnt);
    ns = numset_of(&c, o.num, o.nnum);
    uf_tb_init(&tb);
    uf_tb_addv(&c, &tb, "0", "rows", uf_sprintf(&c, "%lu", (unsigned long)cnt), (const char *)NULL);
    for (i = 0; i < nitems; i++) {
        const char *cs = uf_sprintf(&c, "%d", items[i].col);
        const char *kn = CT_KINDS[items[i].kind];
        const char *val;
        if (items[i].kind == CT_SUM) {
            size_t nv;
            int sc;
            uf_mg_dec *vals = read_col_nums(&c, rows, cnt, items[i].col, 0, &nv);
            uf_big *ts = uf_mg_sum_scaled(&c, vals, nv, 1, &sc);
            val = uf_mg_fmt_dec(&c, ts, sc);
        } else {
            const char **vals = colnorm(&c, rows, cnt, items[i].col, o.trim, items[i].col <= UF_MG_MAX_COLS && ns[items[i].col]);
            size_t j;
            if (items[i].kind == CT_HASH) val = set_hash(&c, cell_digests(&c, vals, cnt), cnt);
            else if (items[i].kind == CT_ORDHASH) val = ordered_hash(&c, cell_digests(&c, vals, cnt), cnt);
            else if (items[i].kind == CT_NONBLANK || items[i].kind == CT_BLANK) {
                size_t nb = 0;
                for (j = 0; j < cnt; j++)
                    if (!uf_mg_is_ws(vals[j])) nb++;
                val = uf_sprintf(&c, "%lu", (unsigned long)(items[i].kind == CT_NONBLANK ? nb : cnt - nb));
            } else {
                uf_map *seen = uf_map_new(&c);
                size_t nd = 0;
                for (j = 0; j < cnt; j++) {
                    if (uf_mg_is_ws(vals[j])) continue;
                    if (!uf_map_has(seen, vals[j])) {
                        uf_map_put(&c, seen, vals[j], (void *)vals[j], NULL);
                        nd++;
                    }
                }
                val = uf_sprintf(&c, "%lu", (unsigned long)nd);
            }
        }
        uf_tb_addv(&c, &tb, cs, kn, val, (const char *)NULL);
    }
    if (tk) {
        size_t n;
        dg_t *ds = digests(&c, table, &o, NULL, 0, &n);
        const char *h = strcmp(tk, "hash") == 0 ? set_hash(&c, ds, n) : ordered_hash(&c, ds, n);
        uf_tb_addv(&c, &tb, "0", uf_sprintf(&c, "table%s", tk), h, (const char *)NULL);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_control_totals(uf_err *err, const uf_rows *table, const char *spec, const char *options,
                                             uf_rows *out)
{
    int rc = uf_reconcile_totals_total_control_totals_body(err, table, spec, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_CONTROL_TOTALS, "nss", (table ? table->n : (size_t)0), spec, options);
    return rc;
}

/* ---------------------------------------------------------------- 突き合わせ */

typedef struct tot { const char *num, *kind, *val; } tot;

/* 先頭の 0 を落とした数字列（全部 0 なら "0"） */
static const char *norm_num(const char *s)
{
    while (s[0] == '0' && s[1]) s++;
    return s;
}

static int cmp_tot(const void *a, const void *b)
{
    const tot *x = (const tot *)a, *y = (const tot *)b;
    size_t lx = strlen(x->num), ly = strlen(y->num);
    int r;
    if (lx != ly) return lx < ly ? -1 : 1;
    r = strcmp(x->num, y->num);
    if (r) return r;
    return strcmp(x->kind, y->kind);
}

static const char *tot_key(uf_ctx *c, const tot *t)
{
    return uf_sprintf(c, "%s:%s", t->num, t->kind);
}

static int uf_reconcile_totals_total_compare_totals_body(uf_err *err, const uf_rows *a, const uf_rows *b, uf_rows *out)
{
    UF_BEGIN(c, err);
    size_t i, nall = 0, nu = 0;
    uf_map *ma, *mb, *seen;
    tot *all, *uni;
    uf_tb tb;
    int pass;
    out->rows = NULL;
    out->n = 0;
    for (pass = 0; pass < 2; pass++) {
        const uf_rows *t = pass ? b : a;
        for (i = 0; i < t->n; i++)
            if (t->rows[i].n != 3) uf_shape(&c, "表の列の数が違います");
    }
    for (pass = 0; pass < 2; pass++) {
        const uf_rows *t = pass ? b : a;
        for (i = 0; i < t->n; i++)
            if (!uf_is_ascii_digits(t->rows[i].cells[0])) uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_TOTAL_COLUMN, NULL);
    }
    ma = uf_map_new(&c);
    mb = uf_map_new(&c);
    seen = uf_map_new(&c);
    all = (tot *)uf_alloc(&c, (a->n + b->n + 1) * sizeof *all);
    uni = (tot *)uf_alloc(&c, (a->n + b->n + 1) * sizeof *uni);
    for (pass = 0; pass < 2; pass++) {
        const uf_rows *t = pass ? b : a;
        uf_map *m = pass ? mb : ma;
        for (i = 0; i < t->n; i++) {
            tot *x = &all[nall++];
            const char *k;
            void *old;
            x->num = norm_num(t->rows[i].cells[0]);
            x->kind = t->rows[i].cells[1];
            x->val = t->rows[i].cells[2];
            k = tot_key(&c, x);
            uf_map_put(&c, m, k, x, &old);
            if (!uf_map_has(seen, k)) {
                uf_map_put(&c, seen, k, x, NULL);
                uni[nu++] = *x;
            }
        }
    }
    qsort(uni, nu, sizeof uni[0], cmp_tot);
    uf_tb_init(&tb);
    for (i = 0; i < nu; i++) {
        const char *k = tot_key(&c, &uni[i]);
        tot *xa = (tot *)uf_map_get(ma, k), *xb = (tot *)uf_map_get(mb, k);
        if (xa && xb) {
            int same = strcmp(xa->val, xb->val) == 0;
            if (!same && strcmp(uni[i].kind, "sum") == 0) {
                uf_mg_dec da, db;
                if (uf_mg_try_read_number(&c, xa->val, 0, &da, NULL) == 0 && uf_mg_try_read_number(&c, xb->val, 0, &db, NULL) == 0)
                    same = uf_mg_dec_cmp(&c, da, db) == 0;
            }
            uf_tb_addv(&c, &tb, uni[i].num, uni[i].kind, xa->val, xb->val, same ? "OK" : "NG", (const char *)NULL);
        } else if (xa) {
            uf_tb_addv(&c, &tb, uni[i].num, uni[i].kind, xa->val, "", "前のみ", (const char *)NULL);
        } else {
            uf_tb_addv(&c, &tb, uni[i].num, uni[i].kind, "", xb->val, "後のみ", (const char *)NULL);
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_compare_totals(uf_err *err, const uf_rows *a, const uf_rows *b, uf_rows *out)
{
    int rc = uf_reconcile_totals_total_compare_totals_body(err, a, b, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_COMPARE_TOTALS, "nn", (a ? a->n : (size_t)0), (b ? b->n : (size_t)0));
    return rc;
}

typedef struct hrow { size_t row; char *hex; } hrow;

static int cmp_hrow_hash(const void *a, const void *b)
{
    const hrow *x = (const hrow *)a, *y = (const hrow *)b;
    int r = strcmp(x->hex, y->hex);
    if (r) return r;
    return x->row < y->row ? -1 : x->row > y->row;
}

static int cmp_hrow_row(const void *a, const void *b)
{
    const hrow *x = (const hrow *)a, *y = (const hrow *)b;
    return x->row < y->row ? -1 : x->row > y->row;
}

static hrow *row_hashes(uf_ctx *c, const uf_rows *table, const ropts *o, const int *cols, size_t ncols, size_t *n)
{
    size_t cnt, i, w;
    uf_mg_drow *rows = uf_mg_data_rows(c, table, o->header, &cnt);
    unsigned char *ns = numset_of(c, o->num, o->nnum);
    hrow *hs = (hrow *)uf_alloc(c, (cnt + 1) * sizeof *hs);
    w = uf_mg_width(table);
    for (i = 0; i < cnt; i++) {
        size_t m;
        unsigned char dg[32];
        char **cells = row_cells(c, rows[i].row, cols, ncols, w, o->trim, ns, rows[i].n, &m);
        row_digest(c, cells, m, dg);
        hs[i].row = rows[i].n;
        hs[i].hex = hex_of(c, dg, 16);
    }
    *n = cnt;
    return hs;
}

static int uf_reconcile_totals_total_unmatched_rows_body(uf_err *err, const uf_rows *before, const uf_rows *after, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    static const char *const allowed[] = {"header", "trim", "num", "cols", "cols_b", NULL};
    uf_spec *sp;
    ropts o;
    int *cb;
    size_t ncb, na, nb, i, j, nua = 0, nub = 0;
    hrow *da, *db, *ua, *ub;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    sp = uf_spec_parse(&c, options, allowed, NULL, NULL);
    o.header = (int)uf_mg_opt_int(&c, sp, "header", 0, 1, 0);
    o.trim = (int)uf_mg_opt_int(&c, sp, "trim", 0, 1, 0);
    o.num = uf_mg_opt_cols(&c, sp, "num", UF_MG_MAX_COLS, &o.nnum);
    o.cols = uf_mg_opt_cols(&c, sp, "cols", UF_MG_MAX_COLS, &o.ncols);
    cb = uf_mg_opt_cols(&c, sp, "cols_b", UF_MG_MAX_COLS, &ncb);
    if (!cb) { cb = o.cols; ncb = o.ncols; }
    da = row_hashes(&c, before, &o, o.cols, o.ncols, &na);
    db = row_hashes(&c, after, &o, cb, ncb, &nb);
    if (na) qsort(da, na, sizeof da[0], cmp_hrow_hash);
    if (nb) qsort(db, nb, sizeof db[0], cmp_hrow_hash);
    ua = (hrow *)uf_alloc(&c, (na + 1) * sizeof *ua);
    ub = (hrow *)uf_alloc(&c, (nb + 1) * sizeof *ub);
    i = j = 0;
    while (i < na && j < nb) {
        int r = strcmp(da[i].hex, db[j].hex);
        if (r == 0) { i++; j++; }
        else if (r < 0) ua[nua++] = da[i++];
        else ub[nub++] = db[j++];
    }
    while (i < na) ua[nua++] = da[i++];
    while (j < nb) ub[nub++] = db[j++];
    if (nua) qsort(ua, nua, sizeof ua[0], cmp_hrow_row);
    if (nub) qsort(ub, nub, sizeof ub[0], cmp_hrow_row);
    uf_tb_init(&tb);
    for (i = 0; i < nua; i++) uf_tb_addv(&c, &tb, "前", uf_sprintf(&c, "%lu", (unsigned long)ua[i].row), ua[i].hex, (const char *)NULL);
    for (i = 0; i < nub; i++) uf_tb_addv(&c, &tb, "後", uf_sprintf(&c, "%lu", (unsigned long)ub[i].row), ub[i].hex, (const char *)NULL);
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_unmatched_rows(uf_err *err, const uf_rows *before, const uf_rows *after,
                                             const char *options, uf_rows *out)
{
    int rc = uf_reconcile_totals_total_unmatched_rows_body(err, before, after, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_UNMATCHED_ROWS, "nns", (before ? before->n : (size_t)0), (after ? after->n : (size_t)0), options);
    return rc;
}

static int uf_reconcile_totals_total_block_hashes_body(uf_err *err, const uf_rows *table, int size, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    ropts o;
    size_t cnt, s, w;
    uf_mg_drow *rows;
    unsigned char *ns;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    if (size < 1) uf_invalid_code(&c, UF_RECONCILE_TOTALS_E_BAD_BLOCK_SIZE, NULL);
    if (size > UF_MG_MAX_LEN * 10) uf_range_code(&c, UF_RECONCILE_TOTALS_E_BLOCK_SIZE_TOO_LARGE);
    o = row_opts(&c, options, A_ROW);
    rows = uf_mg_data_rows(&c, table, o.header, &cnt);
    ns = numset_of(&c, o.num, o.nnum);
    w = uf_mg_width(table);
    uf_tb_init(&tb);
    for (s = 0; s < cnt; s += (size_t)size) {
        size_t e = s + (size_t)size < cnt ? s + (size_t)size : cnt, i;
        dg_t *ds = (dg_t *)uf_alloc(&c, (e - s + 1) * sizeof(dg_t));
        for (i = s; i < e; i++) {
            size_t m;
            char **cells = row_cells(&c, rows[i].row, o.cols, o.ncols, w, o.trim, ns, rows[i].n, &m);
            row_digest(&c, cells, m, ds[i - s]);
        }
        uf_tb_addv(&c, &tb, uf_sprintf(&c, "%lu", (unsigned long)rows[s].n), uf_sprintf(&c, "%lu", (unsigned long)rows[e - 1].n),
                   ordered_hash(&c, ds, e - s), (const char *)NULL);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_reconcile_totals_total_block_hashes(uf_err *err, const uf_rows *table, int size, const char *options,
                                           uf_rows *out)
{
    int rc = uf_reconcile_totals_total_block_hashes_body(err, table, size, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_RECONCILE_TOTALS_LOOK_TOTAL_BLOCK_HASHES, "nis", (table ? table->n : (size_t)0), (int)size, options);
    return rc;
}
