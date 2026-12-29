/*
 * JP Hikari Kit コード変換表モジュール（C 版）  codemap
 * 使い方は include/uf_codemap.h。手本は Python 版 python/hikarikit/codemap/codemap.py。
 */
#include "uf_codemap.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_lists.h"
#include "uf_codemap_errors.h"
#include "uf_com_errors.h"
#include "uf_look.h"
#include "uf_codemap_look.h"

/* ---------------------------------------------------------------- オプション */

typedef struct mopts {
    int missing, dup, fold, header, blank, unmatched;
    const char *def;      /* default=値（無ければ NULL） */
} mopts;

static mopts map_opts(uf_ctx *c, const char *options, const char *const *allowed)
{
    uf_spec *sp = uf_spec_parse(c, options, allowed, NULL, NULL);
    mopts o;
    o.missing = (int)uf_mg_opt_int(c, sp, "missing", 0, 3, 0);
    o.dup = (int)uf_mg_opt_int(c, sp, "dup", 0, 2, 0);
    o.fold = (int)uf_mg_opt_int(c, sp, "fold", 0, 7, 0);
    o.header = (int)uf_mg_opt_int(c, sp, "header", 0, 1, 0);
    o.blank = (int)uf_mg_opt_int(c, sp, "blank", 0, 1, 0);
    o.unmatched = (int)uf_mg_opt_int(c, sp, "unmatched", 0, 2, 0);
    o.def = uf_spec_get(sp, "default");
    if (o.missing == 3 && !o.def) uf_invalid_code(c, UF_CODEMAP_E_MISSING_DEFAULT, "default");
    return o;
}

static const char *const A_APPLY[] = {"missing", "default", "dup", "fold", "header", "blank", NULL};
static const char *const A_FOLD_HEADER[] = {"fold", "header", NULL};
static const char *const A_DUP_HEADER[] = {"dup", "header", NULL};
static const char *const A_COMPOSE[] = {"unmatched", "dup", "fold", NULL};

/* ---------------------------------------------------------------- 変換表 */

typedef struct entry { size_t i; const char *old, *nw; } entry;

static entry *load_map(uf_ctx *c, const uf_rows *t, int header, const char *label, size_t *n)
{
    entry *out;
    size_t i, k = 0;
    uf_mg_check_table(c, t);
    out = (entry *)uf_alloc(c, (t->n + 1) * sizeof *out);
    for (i = 1; i <= t->n; i++) {
        const uf_row *r = &t->rows[i - 1];
        if (header && i == 1) continue;
        if (r->n < 2) uf_invalid_code(c, UF_CODEMAP_E_SHORT_MAP_ROW, uf_sprintf(c, "%s:%lu", label, (unsigned long)i));
        out[k].i = i;
        out[k].old = r->cells[0];
        out[k].nw = r->cells[1];
        k++;
    }
    *n = k;
    return out;
}

/* キー → 新コードの並び（書いた順） */
typedef struct vlist { const char *key; const char **v; size_t n, cap; } vlist;

typedef struct mm {
    uf_map *m;
    vlist **order;
    size_t n, cap;
} mm;

static mm *mm_new(uf_ctx *c)
{
    mm *x = (mm *)uf_alloc(c, sizeof *x);
    x->m = uf_map_new(c);
    return x;
}

static vlist *mm_get(const mm *x, const char *key)
{
    return (vlist *)uf_map_get(x->m, key);
}

static vlist *mm_make(uf_ctx *c, mm *x, const char *key)
{
    vlist *l = mm_get(x, key);
    if (l) return l;
    l = (vlist *)uf_alloc(c, sizeof *l);
    l->key = key;
    uf_map_put(c, x->m, key, l, NULL);
    if (x->n == x->cap) x->order = (vlist **)uf_grow(c, x->order, &x->cap, x->n + 1, sizeof(vlist *));
    x->order[x->n++] = l;
    return l;
}

static void vl_push(uf_ctx *c, vlist *l, const char *val, int dedup)
{
    size_t i;
    if (dedup)
        for (i = 0; i < l->n; i++)
            if (strcmp(l->v[i], val) == 0) return;
    if (l->n == l->cap) l->v = (const char **)uf_grow(c, l->v, &l->cap, l->n + 1, sizeof(char *));
    l->v[l->n++] = val;
}

static int cmp_cstr(const void *a, const void *b)
{
    return strcmp(*(const char *const *)a, *(const char *const *)b);
}

static int cmp_vlist_key(const void *a, const void *b)
{
    return strcmp((*(vlist *const *)a)->key, (*(vlist *const *)b)->key);
}

/* 旧コードのキー → 新コードの並び */
static mm *build_index(uf_ctx *c, const entry *ent, size_t n, int fold)
{
    mm *x = mm_new(c);
    size_t i;
    for (i = 0; i < n; i++) vl_push(c, mm_make(c, x, uf_mg_fold_key(c, ent[i].old, fold)), ent[i].nw, 0);
    return x;
}

static int distinct(const vlist *l)
{
    size_t i;
    for (i = 1; i < l->n; i++)
        if (strcmp(l->v[i], l->v[0]) != 0) return 1;
    return 0;
}

/* 旧コード 1 つを引く。誤り（!INVALID・場所なし）なら 0 を返す */
static int lookup(uf_ctx *c, const char *code, const mm *idx, const mopts *o, const char **out)
{
    const char *key;
    vlist *l;
    if (o->blank && uf_mg_is_ws(code)) { *out = code; return 1; }
    key = uf_mg_fold_key(c, code, o->fold);
    l = mm_get(idx, key);
    if (!l) {
        if (o->missing == 0) { uf_fail(UF_ERR_INVALID, UF_CODEMAP_E_CODE_NOT_FOUND); return 0; }
        if (o->missing == 1) *out = code;
        else if (o->missing == 2) *out = "";
        else *out = o->def;
        return 1;
    }
    if (distinct(l)) {
        if (o->dup == 0) { uf_fail(UF_ERR_INVALID, UF_CODEMAP_E_CONFLICTING_MAPPING); return 0; }   /* 失敗の番号は呼ぶ側が uf_last_error_code() で取る */
        *out = o->dup == 1 ? l->v[0] : l->v[l->n - 1];
        return 1;
    }
    *out = l->v[0];
    return 1;
}

static void row_out(uf_ctx *c, const char *const *items, size_t n, uf_row *out)
{
    char **cells = (char **)uf_xalloc(c, (n ? n : 1) * sizeof(char *));
    size_t i;
    for (i = 0; i < n; i++) cells[i] = uf_xstrdup(c, items[i]);
    out->cells = cells;
    out->n = n;
}

static char *u2s(uf_ctx *c, size_t n) { return uf_sprintf(c, "%lu", (unsigned long)n); }

static void add2(uf_ctx *c, uf_tb *tb, const char *a, const char *b)
{
    char **cells = (char **)uf_alloc(c, 2 * sizeof(char *));
    cells[0] = (char *)a;
    cells[1] = (char *)b;
    uf_tb_add(c, tb, cells, 2);
}

/* ---------------------------------------------------------------- 公開関数（適用） */

static int uf_codemap_map_normalize_key_body(uf_err *err, const char *code, int fold, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    if (fold < 0 || fold > 7) uf_invalid_code(&c, UF_COM_E_BAD_ENUM, NULL);
    *out = uf_xstrdup(&c, uf_mg_fold_key(&c, code, fold));
    return UF_END(c, err);
}

int uf_codemap_map_normalize_key(uf_err *err, const char *code, int fold, char **out)
{
    int rc = uf_codemap_map_normalize_key_body(err, code, fold, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_NORMALIZE_KEY, "si", code, (int)fold);
    return rc;
}

static int uf_codemap_map_apply_body(uf_err *err, const char *code, const uf_rows *mp, const char *options, char **out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t n;
    const char *r = NULL;
    mm *idx;
    *out = NULL;
    o = map_opts(&c, options, A_APPLY);
    ent = load_map(&c, mp, o.header, "map", &n);
    idx = build_index(&c, ent, n, o.fold);
    if (!lookup(&c, code, idx, &o, &r)) uf_invalid_code(&c, uf_last_error_code(), NULL);
    *out = uf_xstrdup(&c, r);
    return UF_END(c, err);
}

int uf_codemap_map_apply(uf_err *err, const char *code, const uf_rows *mp, const char *options, char **out)
{
    int rc = uf_codemap_map_apply_body(err, code, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_APPLY, "sns", code, (mp ? mp->n : (size_t)0), options);
    return rc;
}

static int uf_codemap_map_apply_all_body(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options, uf_row *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t ne, i;
    mm *idx;
    const char **res;
    out->cells = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_APPLY);
    if (n > UF_MG_MAX_LIST) uf_range_code(&c, UF_CODEMAP_E_LIST_TOO_LONG);
    ent = load_map(&c, mp, o.header, "map", &ne);
    idx = build_index(&c, ent, ne, o.fold);
    res = (const char **)uf_alloc(&c, (n + 1) * sizeof(char *));
    for (i = 0; i < n; i++) {
        uf_mark m = uf_ctx_mark(&c);     /* 答え（r）は入力・変換表・default の文字列を指すので、一時メモリを戻してよい */
        const char *r = NULL;
        if (!lookup(&c, codes[i], idx, &o, &r)) uf_invalid_code(&c, uf_last_error_code(), u2s(&c, i + 1));
        res[i] = r;
        uf_ctx_release(&c, m);
    }
    row_out(&c, res, n, out);
    return UF_END(c, err);
}

int uf_codemap_map_apply_all(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options,
                             uf_row *out)
{
    int rc = uf_codemap_map_apply_all_body(err, codes, n, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_APPLY_ALL, "nns", (size_t)n, (mp ? mp->n : (size_t)0), options);
    return rc;
}

static int uf_codemap_map_apply_column_body(uf_err *err, const uf_rows *table, int col, const uf_rows *mp, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t ne, ri;
    mm *idx;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_APPLY);
    uf_mg_need_col(&c, col);
    ent = load_map(&c, mp, 0, "map", &ne);     /* 変換表には header を付けない（header オプションはデータ表の見出し行） */
    idx = build_index(&c, ent, ne, o.fold);
    uf_mg_check_table(&c, table);
    uf_tb_init(&tb);
    for (ri = 1; ri <= table->n; ri++) {
        const uf_row *src = &table->rows[ri - 1];
        size_t w = (o.header && ri == 1) ? src->n : (src->n > (size_t)col ? src->n : (size_t)col);
        char **cells = (char **)uf_alloc(&c, (w ? w : 1) * sizeof(char *));
        size_t j;
        for (j = 0; j < w; j++) cells[j] = (char *)(j < src->n ? src->cells[j] : "");
        if (!(o.header && ri == 1)) {
            const char *r = NULL;
            if (!lookup(&c, uf_mg_cell(src, (size_t)col), idx, &o, &r))
                uf_invalid_code(&c, uf_last_error_code(), uf_sprintf(&c, "%lu:%d", (unsigned long)ri, col));
            cells[col - 1] = (char *)r;
        }
        uf_tb_add(&c, &tb, cells, w);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_apply_column(uf_err *err, const uf_rows *table, int col, const uf_rows *mp, const char *options,
                                uf_rows *out)
{
    int rc = uf_codemap_map_apply_column_body(err, table, col, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_APPLY_COLUMN, "nins", (table ? table->n : (size_t)0), (int)col, (mp ? mp->n : (size_t)0), options);
    return rc;
}

/* ---------------------------------------------------------------- 循環（強連結成分） */

typedef struct graph {
    size_t nn;               /* ノードの数 */
    const char **names;      /* ノードの名前（ id → キー） */
    uf_map *ids;             /* キー → id + 1（size_t へのポインタ） */
    size_t *comp, *csize;    /* ノード → 成分番号・成分の要素数 */
    unsigned char *outgoing; /* 出ていく辺があるか */
} graph;

static size_t node_id(uf_ctx *c, graph *g, size_t *cap, const char *key)
{
    size_t *p = (size_t *)uf_map_get(g->ids, key);
    if (p) return *p - 1;
    p = (size_t *)uf_alloc(c, sizeof *p);
    if (g->nn == *cap) g->names = (const char **)uf_grow(c, g->names, cap, g->nn + 1, sizeof(char *));
    g->names[g->nn] = key;
    *p = g->nn + 1;
    uf_map_put(c, g->ids, key, p, NULL);
    return g->nn++;
}

static int graph_id(const graph *g, const char *key, size_t *id)
{
    size_t *p = (size_t *)uf_map_get(g->ids, key);
    if (!p) return 0;
    *id = *p - 1;
    return 1;
}

#define UNSET ((size_t)-1)

/* 辺（旧→新。空・自分自身は除く）から強連結成分を作る（Tarjan・再帰なし） */
static graph *build_graph(uf_ctx *c, const entry *ent, size_t n, int fold)
{
    graph *g = (graph *)uf_alloc(c, sizeof *g);
    const char **ea = (const char **)uf_alloc(c, (n + 1) * sizeof(char *));
    const char **eb = (const char **)uf_alloc(c, (n + 1) * sizeof(char *));
    size_t *ia, *ib, ne = 0, i, cap = 0;
    size_t *off, *adj, *pos, *index, *low, *stack, *wv, *wp;
    unsigned char *onst;
    size_t counter = 0, sp = 0, wsp = 0, ncomp = 0, root;
    g->ids = uf_map_new(c);
    for (i = 0; i < n; i++) {
        const char *a = uf_mg_fold_key(c, ent[i].old, fold), *b = uf_mg_fold_key(c, ent[i].nw, fold);
        if (!uf_mg_is_ws(ent[i].old) && !uf_mg_is_ws(ent[i].nw) && strcmp(a, b) != 0) {
            ea[ne] = a;
            eb[ne] = b;
            ne++;
        }
    }
    ia = (size_t *)uf_alloc(c, (ne + 1) * sizeof(size_t));
    ib = (size_t *)uf_alloc(c, (ne + 1) * sizeof(size_t));
    for (i = 0; i < ne; i++) {
        ia[i] = node_id(c, g, &cap, ea[i]);
        ib[i] = node_id(c, g, &cap, eb[i]);
    }
    g->comp = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    g->csize = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    g->outgoing = (unsigned char *)uf_alloc(c, g->nn + 1);
    off = (size_t *)uf_alloc(c, (g->nn + 2) * sizeof(size_t));
    adj = (size_t *)uf_alloc(c, (ne + 1) * sizeof(size_t));
    pos = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    index = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    low = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    stack = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    wv = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    wp = (size_t *)uf_alloc(c, (g->nn + 1) * sizeof(size_t));
    onst = (unsigned char *)uf_alloc(c, g->nn + 1);
    for (i = 0; i < ne; i++) off[ia[i] + 1]++, g->outgoing[ia[i]] = 1;
    for (i = 0; i < g->nn; i++) off[i + 1] += off[i];
    for (i = 0; i < g->nn; i++) pos[i] = off[i];
    for (i = 0; i < ne; i++) adj[pos[ia[i]]++] = ib[i];
    for (i = 0; i < g->nn; i++) { index[i] = UNSET; g->comp[i] = UNSET; }
    for (root = 0; root < g->nn; root++) {
        if (index[root] != UNSET) continue;
        index[root] = low[root] = counter++;
        stack[sp++] = root;
        onst[root] = 1;
        wv[wsp] = root;
        wp[wsp] = 0;
        wsp++;
        while (wsp > 0) {
            size_t v = wv[wsp - 1], pi = wp[wsp - 1];
            if (off[v] + pi < off[v + 1]) {
                size_t w = adj[off[v] + pi];
                wp[wsp - 1] = pi + 1;
                if (index[w] == UNSET) {
                    index[w] = low[w] = counter++;
                    stack[sp++] = w;
                    onst[w] = 1;
                    wv[wsp] = w;
                    wp[wsp] = 0;
                    wsp++;
                } else if (onst[w]) {
                    if (index[w] < low[v]) low[v] = index[w];
                }
            } else {
                wsp--;
                if (wsp > 0) {
                    size_t u = wv[wsp - 1];
                    if (low[v] < low[u]) low[u] = low[v];
                }
                if (low[v] == index[v]) {
                    size_t cnt = 0, w;
                    do {
                        w = stack[--sp];
                        onst[w] = 0;
                        g->comp[w] = ncomp;
                        cnt++;
                    } while (w != v);
                    g->csize[ncomp] = cnt;
                    ncomp++;
                }
            }
        }
    }
    g->names = g->names ? g->names : (const char **)uf_alloc(c, sizeof(char *));
    return g;
}

/* ---------------------------------------------------------------- 検査 */

static const char *const REASONS_MAP[] = {
    "", "旧コードが空です", "新コードが空です", "同じ行が重複しています", "同じ旧コードに別の新コードがあります（1対多）",
    "旧コードと新コードが同じです", "循環しています", "連鎖しています（新コードがさらに別のコードに変わります）"};

static int uf_codemap_map_check_body(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t n, i;
    uf_tb tb;
    mm *news_of;
    uf_map *seen;
    graph *g;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_FOLD_HEADER);
    ent = load_map(&c, mp, o.header, "map", &n);
    news_of = mm_new(&c);
    for (i = 0; i < n; i++)
        vl_push(&c, mm_make(&c, news_of, uf_mg_fold_key(&c, ent[i].old, o.fold)), uf_mg_fold_key(&c, ent[i].nw, o.fold), 1);
    g = build_graph(&c, ent, n, o.fold);
    seen = uf_map_new(&c);
    uf_tb_init(&tb);
    for (i = 0; i < n; i++) {
        const char *ko = uf_mg_fold_key(&c, ent[i].old, o.fold), *kn = uf_mg_fold_key(&c, ent[i].nw, o.fold);
        int blank_o = uf_mg_is_ws(ent[i].old), blank_n = uf_mg_is_ws(ent[i].nw);
        int codes[6], nc = 0, k;
        if (blank_o) codes[nc++] = 1;
        if (blank_n) codes[nc++] = 2;
        if (!blank_o) {
            const char *pk = uf_sprintf(&c, "%lu:%s%s", (unsigned long)strlen(ko), ko, kn);
            if (uf_map_has(seen, pk)) codes[nc++] = 3;
            else uf_map_put(&c, seen, pk, (void *)pk, NULL);
            if (mm_get(news_of, ko)->n > 1) codes[nc++] = 4;
        }
        if (!blank_o && !blank_n && strcmp(ko, kn) == 0) codes[nc++] = 5;
        if (!blank_o && !blank_n && strcmp(ko, kn) != 0) {
            size_t io = 0, in = 0;
            graph_id(g, ko, &io);
            graph_id(g, kn, &in);
            if (g->csize[g->comp[io]] >= 2 && g->comp[io] == g->comp[in]) codes[nc++] = 6;
            else if (g->outgoing[in]) codes[nc++] = 7;
        }
        for (k = 0; k < nc; k++) {
            char **cells = (char **)uf_alloc(&c, 5 * sizeof(char *));
            cells[0] = u2s(&c, ent[i].i);
            cells[1] = (char *)ent[i].old;
            cells[2] = (char *)ent[i].nw;
            cells[3] = uf_sprintf(&c, "%d", codes[k]);
            cells[4] = (char *)REASONS_MAP[codes[k]];
            uf_tb_add(&c, &tb, cells, 5);
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_check(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    int rc = uf_codemap_map_check_body(err, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_CHECK, "ns", (mp ? mp->n : (size_t)0), options);
    return rc;
}

typedef struct gpair { size_t grp; const char *name; } gpair;

static int cmp_gpair(const void *a, const void *b)
{
    const gpair *x = (const gpair *)a, *y = (const gpair *)b;
    if (x->grp != y->grp) return x->grp < y->grp ? -1 : 1;
    return strcmp(x->name, y->name);
}

static int uf_codemap_map_find_cycles_body(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t n, i, k = 0, ngroups = 0;
    graph *g;
    uf_tb tb;
    const char **names;
    size_t *grp_of_comp;
    gpair *pairs;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_FOLD_HEADER);
    ent = load_map(&c, mp, o.header, "map", &n);
    g = build_graph(&c, ent, n, o.fold);
    names = (const char **)uf_alloc(&c, (g->nn + 1) * sizeof(char *));
    pairs = (gpair *)uf_alloc(&c, (g->nn + 1) * sizeof(gpair));
    grp_of_comp = (size_t *)uf_alloc(&c, (g->nn + 1) * sizeof(size_t));
    for (i = 0; i < g->nn; i++)
        if (g->csize[g->comp[i]] >= 2) names[k++] = g->names[i];
    qsort(names, k, sizeof names[0], cmp_cstr);
    for (i = 0; i < g->nn; i++) grp_of_comp[i] = UNSET;
    for (i = 0; i < k; i++) {
        size_t id = 0, cmp;
        graph_id(g, names[i], &id);
        cmp = g->comp[id];
        if (grp_of_comp[cmp] == UNSET) grp_of_comp[cmp] = ++ngroups;
        pairs[i].grp = grp_of_comp[cmp];
        pairs[i].name = names[i];
    }
    qsort(pairs, k, sizeof pairs[0], cmp_gpair);
    uf_tb_init(&tb);
    for (i = 0; i < k; i++) add2(&c, &tb, u2s(&c, pairs[i].grp), pairs[i].name);
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_find_cycles(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    int rc = uf_codemap_map_find_cycles_body(err, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_FIND_CYCLES, "ns", (mp ? mp->n : (size_t)0), options);
    return rc;
}

/* ---------------------------------------------------------------- 多対 1・1 対多・ひっくり返す */

static int uf_codemap_map_many_to_one_body(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t n, i, j;
    mm *by_new;
    uf_tb tb;
    vlist **ls;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_FOLD_HEADER);
    ent = load_map(&c, mp, o.header, "map", &n);
    by_new = mm_new(&c);
    for (i = 0; i < n; i++) vl_push(&c, mm_make(&c, by_new, ent[i].nw), uf_mg_fold_key(&c, ent[i].old, o.fold), 1);
    ls = (vlist **)uf_alloc(&c, (by_new->n + 1) * sizeof(vlist *));
    memcpy(ls, by_new->order, by_new->n * sizeof(vlist *));
    qsort(ls, by_new->n, sizeof ls[0], cmp_vlist_key);
    uf_tb_init(&tb);
    for (i = 0; i < by_new->n; i++) {
        if (ls[i]->n < 2) continue;
        qsort(ls[i]->v, ls[i]->n, sizeof(char *), cmp_cstr);
        for (j = 0; j < ls[i]->n; j++) add2(&c, &tb, ls[i]->key, ls[i]->v[j]);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_many_to_one(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    int rc = uf_codemap_map_many_to_one_body(err, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_MANY_TO_ONE, "ns", (mp ? mp->n : (size_t)0), options);
    return rc;
}

static int uf_codemap_map_one_to_many_body(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t n, i, j;
    mm *by_old;
    uf_tb tb;
    vlist **ls;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_FOLD_HEADER);
    ent = load_map(&c, mp, o.header, "map", &n);
    by_old = mm_new(&c);
    for (i = 0; i < n; i++) vl_push(&c, mm_make(&c, by_old, uf_mg_fold_key(&c, ent[i].old, o.fold)), ent[i].nw, 1);
    ls = (vlist **)uf_alloc(&c, (by_old->n + 1) * sizeof(vlist *));
    memcpy(ls, by_old->order, by_old->n * sizeof(vlist *));
    qsort(ls, by_old->n, sizeof ls[0], cmp_vlist_key);
    uf_tb_init(&tb);
    for (i = 0; i < by_old->n; i++) {
        if (ls[i]->n < 2) continue;
        qsort(ls[i]->v, ls[i]->n, sizeof(char *), cmp_cstr);
        for (j = 0; j < ls[i]->n; j++) add2(&c, &tb, ls[i]->key, ls[i]->v[j]);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_one_to_many(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    int rc = uf_codemap_map_one_to_many_body(err, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_ONE_TO_MANY, "ns", (mp ? mp->n : (size_t)0), options);
    return rc;
}

static int uf_codemap_map_invert_body(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t n, i;
    mm *olds;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_DUP_HEADER);
    ent = load_map(&c, mp, o.header, "map", &n);
    olds = mm_new(&c);
    for (i = 0; i < n; i++) {
        vlist *l;
        size_t before;
        const char *w;
        if (uf_mg_is_ws(ent[i].old) || uf_mg_is_ws(ent[i].nw)) uf_invalid_code(&c, UF_CODEMAP_E_BLANK_CODE_IN_MAP, uf_sprintf(&c, "map:%lu", (unsigned long)ent[i].i));
        l = mm_make(&c, olds, ent[i].nw);
        before = l->n;
        vl_push(&c, l, ent[i].old, 1);
        w = NULL;
        if (l->n > before && l->n > 1 && o.dup == 0) w = uf_sprintf(&c, "map:%lu", (unsigned long)ent[i].i);
        if (w) uf_invalid_code(&c, UF_CODEMAP_E_CONFLICTING_MAPPING, w);
    }
    uf_tb_init(&tb);
    for (i = 0; i < olds->n; i++) {
        vlist *l = olds->order[i];
        add2(&c, &tb, l->key, o.dup != 2 ? l->v[0] : l->v[l->n - 1]);
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_invert(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out)
{
    int rc = uf_codemap_map_invert_body(err, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_INVERT, "ns", (mp ? mp->n : (size_t)0), options);
    return rc;
}

/* ---------------------------------------------------------------- 抜け・未使用・つなぐ */

static int uf_codemap_map_unmapped_body(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options, uf_row *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t ne, i, k = 0;
    uf_map *keys, *seen;
    const char **res;
    out->cells = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_FOLD_HEADER);
    if (n > UF_MG_MAX_LIST) uf_range_code(&c, UF_CODEMAP_E_LIST_TOO_LONG);
    ent = load_map(&c, mp, o.header, "map", &ne);
    keys = uf_map_new(&c);
    seen = uf_map_new(&c);
    for (i = 0; i < ne; i++) {
        const char *key = uf_mg_fold_key(&c, ent[i].old, o.fold);
        if (!uf_map_has(keys, key)) uf_map_put(&c, keys, key, (void *)key, NULL);
    }
    res = (const char **)uf_alloc(&c, (n + 1) * sizeof(char *));
    for (i = 0; i < n; i++) {
        const char *key = uf_mg_fold_key(&c, codes[i], o.fold);
        if (!uf_map_has(keys, key) && !uf_map_has(seen, key)) {
            uf_map_put(&c, seen, key, (void *)key, NULL);
            res[k++] = key;
        }
    }
    row_out(&c, res, k, out);
    return UF_END(c, err);
}

int uf_codemap_map_unmapped(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options,
                            uf_row *out)
{
    int rc = uf_codemap_map_unmapped_body(err, codes, n, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_UNMAPPED, "nns", (size_t)n, (mp ? mp->n : (size_t)0), options);
    return rc;
}

static int uf_codemap_map_unused_body(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options, uf_row *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *ent;
    size_t ne, i, k = 0;
    uf_map *used, *seen;
    const char **res;
    out->cells = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_FOLD_HEADER);
    if (n > UF_MG_MAX_LIST) uf_range_code(&c, UF_CODEMAP_E_LIST_TOO_LONG);
    used = uf_map_new(&c);
    seen = uf_map_new(&c);
    for (i = 0; i < n; i++) {
        const char *key = uf_mg_fold_key(&c, codes[i], o.fold);
        if (!uf_map_has(used, key)) uf_map_put(&c, used, key, (void *)key, NULL);
    }
    ent = load_map(&c, mp, o.header, "map", &ne);
    res = (const char **)uf_alloc(&c, (ne + 1) * sizeof(char *));
    for (i = 0; i < ne; i++) {
        const char *key = uf_mg_fold_key(&c, ent[i].old, o.fold);
        if (!uf_map_has(used, key) && !uf_map_has(seen, key)) {
            uf_map_put(&c, seen, key, (void *)key, NULL);
            res[k++] = key;
        }
    }
    row_out(&c, res, k, out);
    return UF_END(c, err);
}

int uf_codemap_map_unused(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options,
                          uf_row *out)
{
    int rc = uf_codemap_map_unused_body(err, codes, n, mp, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_UNUSED, "nns", (size_t)n, (mp ? mp->n : (size_t)0), options);
    return rc;
}

static int uf_codemap_map_compose_body(uf_err *err, const uf_rows *a, const uf_rows *b, const char *options, uf_rows *out)
{
    UF_BEGIN(c, err);
    mopts o;
    entry *eb, *ea;
    size_t nb, na, i;
    mm *idx;
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    o = map_opts(&c, options, A_COMPOSE);
    eb = load_map(&c, b, 0, "b", &nb);
    idx = build_index(&c, eb, nb, o.fold);
    ea = load_map(&c, a, 0, "a", &na);
    uf_tb_init(&tb);
    for (i = 0; i < na; i++) {
        vlist *l = mm_get(idx, uf_mg_fold_key(&c, ea[i].nw, o.fold));
        if (!l) {
            if (o.unmatched == 0) continue;
            if (o.unmatched == 1) { add2(&c, &tb, ea[i].old, ea[i].nw); continue; }
            uf_invalid_code(&c, UF_CODEMAP_E_UNMATCHED_MIDDLE, uf_sprintf(&c, "a:%lu", (unsigned long)ea[i].i));
        }
        if (distinct(l)) {
            if (o.dup == 0) uf_invalid_code(&c, UF_CODEMAP_E_CONFLICTING_MAPPING, uf_sprintf(&c, "a:%lu", (unsigned long)ea[i].i));
            add2(&c, &tb, ea[i].old, o.dup == 1 ? l->v[0] : l->v[l->n - 1]);
        } else {
            add2(&c, &tb, ea[i].old, l->v[0]);
        }
    }
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_codemap_map_compose(uf_err *err, const uf_rows *a, const uf_rows *b, const char *options, uf_rows *out)
{
    int rc = uf_codemap_map_compose_body(err, a, b, options, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CODEMAP_LOOK_MAP_COMPOSE, "nns", (a ? a->n : (size_t)0), (b ? b->n : (size_t)0), options);
    return rc;
}
