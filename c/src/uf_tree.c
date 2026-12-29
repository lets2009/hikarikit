/* JP Hikari Kit 階層（ツリー）tree（C 版）。手本は python/hikarikit/tree/tree.py。再帰は使わない。 */
#include "uf_tree.h"

#include <stdlib.h>
#include <string.h>

#include "uf_tree_load.h"
#include "uf_com_errors.h"
#include "uf_tree_errors.h"
#include "uf_look.h"
#include "uf_tree_look.h"

#define OUTLINE_CHARS 10000000L   /* dfs_order の番号の長さの合計の上限 */

typedef struct { const char *s; size_t k; } idkey;

static int cmp_idkey(const void *a, const void *b)
{
    return strcmp(((const idkey *)a)->s, ((const idkey *)b)->s);
}

/* arr（添字の並び）を id の文字列の順に並べる（id は重複しないので安定性は要らない） */
static void sort_ids(uf_ctx *c, const uf_tree_t *t, size_t *arr, size_t n)
{
    idkey *ks;
    size_t i;
    if (n < 2) return;
    ks = (idkey *)uf_alloc(c, n * sizeof *ks);
    for (i = 0; i < n; i++) { ks[i].s = t->row[arr[i]]->cells[0]; ks[i].k = arr[i]; }
    qsort(ks, n, sizeof *ks, cmp_idkey);
    for (i = 0; i < n; i++) arr[i] = ks[i].k;
}

typedef struct { size_t n; size_t *ord; int *dep; char **num; } pre_t;

/* 深さ優先（先に親）。sort=1 なら根・子を id の順に。nums なら番号 '1.2.3' も作る */
static pre_t preorder(uf_ctx *c, const uf_tree_t *t, int sort, int nums)
{
    pre_t p;
    size_t *roots = t->roots, *klist = t->klist, i, sp = 0;
    size_t *st_k;
    int *st_d;
    char **st_n;
    long used = 0;
    size_t cap = t->n ? t->n : 1;
    if (sort) {
        roots = (size_t *)uf_alloc(c, cap * sizeof *roots);
        memcpy(roots, t->roots, t->nroots * sizeof *roots);
        sort_ids(c, t, roots, t->nroots);
        klist = (size_t *)uf_alloc(c, cap * sizeof *klist);
        memcpy(klist, t->klist, t->n * sizeof *klist);
        for (i = 0; i < t->n; i++) sort_ids(c, t, klist + t->kstart[i], t->kstart[i + 1] - t->kstart[i]);
    }
    p.n = 0;
    p.ord = (size_t *)uf_alloc(c, cap * sizeof *p.ord);
    p.dep = (int *)uf_alloc(c, cap * sizeof *p.dep);
    p.num = (char **)uf_alloc(c, cap * sizeof *p.num);
    st_k = (size_t *)uf_alloc(c, cap * sizeof *st_k);
    st_d = (int *)uf_alloc(c, cap * sizeof *st_d);
    st_n = (char **)uf_alloc(c, cap * sizeof *st_n);
    for (i = t->nroots; i > 0; i--) {
        st_k[sp] = roots[i - 1];
        st_d[sp] = 1;
        st_n[sp] = nums ? uf_sprintf(c, "%lu", (unsigned long)i) : NULL;
        sp++;
    }
    while (sp > 0) {
        size_t k, b, e;
        int dep;
        char *num;
        sp--;
        k = st_k[sp];
        dep = st_d[sp];
        num = st_n[sp];
        p.ord[p.n] = k;
        p.dep[p.n] = dep;
        p.num[p.n] = num;
        p.n++;
        b = t->kstart[k];
        e = t->kstart[k + 1];
        for (i = e - b; i > 0; i--) {
            char *nn = NULL;
            if (nums) {
                nn = uf_sprintf(c, "%s.%lu", num, (unsigned long)i);
                used += (long)strlen(nn);
                if (used > OUTLINE_CHARS) uf_range_code(c, UF_TREE_E_OUTLINE_TOO_LONG);
            }
            st_k[sp] = klist[b + i - 1];
            st_d[sp] = dep + 1;
            st_n[sp] = nn;
            sp++;
        }
    }
    return p;
}

static uf_tree_t *load_tree(uf_ctx *c, const uf_rows *table)
{
    uf_sc_need_rows(c, table->n, 0);
    return uf_tree_load(c, table, 0);
}

static size_t need_id(uf_ctx *c, const uf_tree_t *t, const char *id)
{
    long long k = uf_tree_find(t, id);
    if (k < 0) uf_invalid_code(c, UF_TREE_E_UNKNOWN_ID, NULL);
    return (size_t)k;
}

/* k の子孫（k を含まない）を深さ優先で。返す配列の長さは *n */
static size_t *descend(uf_ctx *c, const uf_tree_t *t, size_t k, size_t *n)
{
    size_t cap = t->n ? t->n : 1, sp = 0, i;
    size_t *st = (size_t *)uf_alloc(c, cap * sizeof *st);
    size_t *out = (size_t *)uf_alloc(c, cap * sizeof *out);
    *n = 0;
    for (i = t->kstart[k + 1]; i > t->kstart[k]; i--) st[sp++] = t->klist[i - 1];
    while (sp > 0) {
        size_t u = st[--sp];
        out[(*n)++] = u;
        for (i = t->kstart[u + 1]; i > t->kstart[u]; i--) st[sp++] = t->klist[i - 1];
    }
    return out;
}

/* k の祖先（親から根へ）。循環があれば終わらないので、読み込みで循環を除いた木にだけ使う */
static size_t *up(uf_ctx *c, const uf_tree_t *t, size_t k, size_t *n)
{
    size_t *out = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *out);
    long long p = t->par[k];
    *n = 0;
    while (p >= 0) {
        out[(*n)++] = (size_t)p;
        p = t->par[p];
    }
    return out;
}

static void emit(uf_ctx *c, const uf_tree_t *t, const size_t *idx, size_t n, uf_row *out)
{
    size_t i;
    char **cells = (char **)uf_xalloc(c, (n ? n : 1) * sizeof *cells);
    for (i = 0; i < n; i++) cells[i] = uf_xstrdup(c, t->row[idx[i]]->cells[0]);
    out->cells = cells;
    out->n = n;
}

static void list_init(uf_row *out) { out->cells = NULL; out->n = 0; }
static void rows_init(uf_rows *out) { out->rows = NULL; out->n = 0; }

static int uf_tree_check_body(uf_err *err, const uf_rows *table, uf_rows *out)
{
    uf_tb tb;
    size_t k;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    rows_init(out);
    uf_sc_need_rows(c, table->n, 0);
    t = uf_tree_load(c, table, 1);
    uf_tb_init(&tb);
    for (k = 0; k < t->n; k++)
        if (t->dups[k]) uf_tb_addv(c, &tb, "DUPLICATE", t->row[k]->cells[0], uf_sprintf(c, "%lld", t->dups[k]), (const char *)NULL);
    for (k = 0; k < t->norph; k++)
        uf_tb_addv(c, &tb, "ORPHAN", t->row[t->orphans[k]]->cells[0], t->row[t->orphans[k]]->cells[1], (const char *)NULL);
    for (k = 0; k < t->n; k++)
        if (t->cyc[k]) uf_tb_addv(c, &tb, "CYCLE", t->row[k]->cells[0], "", (const char *)NULL);
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_tree_check(uf_err *err, const uf_rows *table, uf_rows *out)
{
    int rc = uf_tree_check_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_CHECK, "n", (table ? table->n : (size_t)0));
    return rc;
}

static int uf_tree_has_cycle_body(uf_err *err, const uf_rows *table, int *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_sc_need_rows(c, table->n, 0);
    *out = uf_tree_load(c, table, 1)->any_cyc != 0;
    return UF_END(cx, err);
}

int uf_tree_has_cycle(uf_err *err, const uf_rows *table, int *out)
{
    int rc = uf_tree_has_cycle_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_HAS_CYCLE, "n", (table ? table->n : (size_t)0));
    return rc;
}

static int uf_tree_cycle_members_body(uf_err *err, const uf_rows *table, uf_row *out)
{
    size_t k, m = 0;
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t *idx;
    list_init(out);
    uf_sc_need_rows(c, table->n, 0);
    t = uf_tree_load(c, table, 1);
    idx = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *idx);
    for (k = 0; k < t->n; k++) if (t->cyc[k]) idx[m++] = k;
    emit(c, t, idx, m, out);
    return UF_END(cx, err);
}

int uf_tree_cycle_members(uf_err *err, const uf_rows *table, uf_row *out)
{
    int rc = uf_tree_cycle_members_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_CYCLE_MEMBERS, "n", (table ? table->n : (size_t)0));
    return rc;
}

static int uf_tree_roots_body(uf_err *err, const uf_rows *table, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    list_init(out);
    t = load_tree(c, table);
    emit(c, t, t->roots, t->nroots, out);
    return UF_END(cx, err);
}

int uf_tree_roots(uf_err *err, const uf_rows *table, uf_row *out)
{
    int rc = uf_tree_roots_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_ROOTS, "n", (table ? table->n : (size_t)0));
    return rc;
}

static int uf_tree_orphans_body(uf_err *err, const uf_rows *table, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    list_init(out);
    t = load_tree(c, table);
    emit(c, t, t->orphans, t->norph, out);
    return UF_END(cx, err);
}

int uf_tree_orphans(uf_err *err, const uf_rows *table, uf_row *out)
{
    int rc = uf_tree_orphans_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_ORPHANS, "n", (table ? table->n : (size_t)0));
    return rc;
}

static int uf_tree_children_body(uf_err *err, const uf_rows *table, const char *id, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k;
    list_init(out);
    t = load_tree(c, table);
    k = need_id(c, t, id);
    emit(c, t, t->klist + t->kstart[k], t->kstart[k + 1] - t->kstart[k], out);
    return UF_END(cx, err);
}

int uf_tree_children(uf_err *err, const uf_rows *table, const char *id, uf_row *out)
{
    int rc = uf_tree_children_body(err, table, id, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_CHILDREN, "ns", (table ? table->n : (size_t)0), id);
    return rc;
}

static int uf_tree_descendants_body(uf_err *err, const uf_rows *table, const char *id, int include_self, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, n, *d, *all;
    list_init(out);
    t = load_tree(c, table);
    k = need_id(c, t, id);
    d = descend(c, t, k, &n);
    all = (size_t *)uf_alloc(c, (n + 1) * sizeof *all);
    if (include_self) { all[0] = k; memcpy(all + 1, d, n * sizeof *d); n++; }
    else memcpy(all, d, n * sizeof *d);
    emit(c, t, all, n, out);
    return UF_END(cx, err);
}

int uf_tree_descendants(uf_err *err, const uf_rows *table, const char *id, int include_self, uf_row *out)
{
    int rc = uf_tree_descendants_body(err, table, id, include_self, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_DESCENDANTS, "nsB", (table ? table->n : (size_t)0), id, (int)include_self);
    return rc;
}

static int uf_tree_ancestors_body(uf_err *err, const uf_rows *table, const char *id, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, n, *u;
    list_init(out);
    t = load_tree(c, table);
    k = need_id(c, t, id);
    u = up(c, t, k, &n);
    emit(c, t, u, n, out);
    return UF_END(cx, err);
}

int uf_tree_ancestors(uf_err *err, const uf_rows *table, const char *id, uf_row *out)
{
    int rc = uf_tree_ancestors_body(err, table, id, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_ANCESTORS, "ns", (table ? table->n : (size_t)0), id);
    return rc;
}

static int uf_tree_path_body(uf_err *err, const uf_rows *table, const char *id, const char *sep, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, n, *u, i;
    uf_sb sb;
    *out = NULL;
    t = load_tree(c, table);
    k = need_id(c, t, id);
    u = up(c, t, k, &n);
    uf_sb_init(c, &sb);
    for (i = 0; i <= n; i++) {
        size_t v = i < n ? u[n - 1 - i] : k;
        const uf_row *r = t->row[v];
        if (i != 0) uf_sb_put(c, &sb, sep);
        uf_sb_put(c, &sb, (r->n >= 3 && r->cells[2][0] != '\0') ? r->cells[2] : r->cells[0]);
    }
    *out = uf_xstrdup(c, uf_sb_str(c, &sb));
    return UF_END(cx, err);
}

int uf_tree_path(uf_err *err, const uf_rows *table, const char *id, const char *sep, char **out)
{
    int rc = uf_tree_path_body(err, table, id, sep, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_PATH, "nss", (table ? table->n : (size_t)0), id, sep);
    return rc;
}

static int uf_tree_depth_body(uf_err *err, const uf_rows *table, const char *id, long long base, long long *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, n;
    t = load_tree(c, table);
    if (base < 0 || base > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    k = need_id(c, t, id);
    (void)up(c, t, k, &n);
    *out = (long long)n + base;
    return UF_END(cx, err);
}

int uf_tree_depth(uf_err *err, const uf_rows *table, const char *id, long long base, long long *out)
{
    int rc = uf_tree_depth_body(err, table, id, base, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_DEPTH, "nsl", (table ? table->n : (size_t)0), id, (long long)base);
    return rc;
}

static int uf_tree_is_leaf_body(uf_err *err, const uf_rows *table, const char *id, int *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k;
    t = load_tree(c, table);
    k = need_id(c, t, id);
    *out = t->kstart[k + 1] == t->kstart[k];
    return UF_END(cx, err);
}

int uf_tree_is_leaf(uf_err *err, const uf_rows *table, const char *id, int *out)
{
    int rc = uf_tree_is_leaf_body(err, table, id, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_IS_LEAF, "ns", (table ? table->n : (size_t)0), id);
    return rc;
}

static int uf_tree_leaves_body(uf_err *err, const uf_rows *table, uf_row *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    pre_t p;
    size_t i, m = 0, *idx;
    list_init(out);
    t = load_tree(c, table);
    p = preorder(c, t, 0, 0);
    idx = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *idx);
    for (i = 0; i < p.n; i++) if (t->kstart[p.ord[i] + 1] == t->kstart[p.ord[i]]) idx[m++] = p.ord[i];
    emit(c, t, idx, m, out);
    return UF_END(cx, err);
}

int uf_tree_leaves(uf_err *err, const uf_rows *table, uf_row *out)
{
    int rc = uf_tree_leaves_body(err, table, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_LEAVES, "n", (table ? table->n : (size_t)0));
    return rc;
}

static int uf_tree_subtree_size_body(uf_err *err, const uf_rows *table, const char *id, long long *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, n;
    t = load_tree(c, table);
    k = need_id(c, t, id);
    (void)descend(c, t, k, &n);
    *out = (long long)n + 1;
    return UF_END(cx, err);
}

int uf_tree_subtree_size(uf_err *err, const uf_rows *table, const char *id, long long *out)
{
    int rc = uf_tree_subtree_size_body(err, table, id, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_SUBTREE_SIZE, "ns", (table ? table->n : (size_t)0), id);
    return rc;
}

static int in_up(uf_ctx *c, const uf_tree_t *t, size_t k, size_t target)
{
    size_t n, i, *u = up(c, t, k, &n);
    for (i = 0; i < n; i++) if (u[i] == target) return 1;
    return 0;
}

static int uf_tree_is_descendant_body(uf_err *err, const uf_rows *table, const char *id, const char *ancestor, int *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, a;
    t = load_tree(c, table);
    k = need_id(c, t, id);
    a = need_id(c, t, ancestor);
    *out = in_up(c, t, k, a);
    return UF_END(cx, err);
}

int uf_tree_is_descendant(uf_err *err, const uf_rows *table, const char *id, const char *ancestor, int *out)
{
    int rc = uf_tree_is_descendant_body(err, table, id, ancestor, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_IS_DESCENDANT, "nss", (table ? table->n : (size_t)0), id, ancestor);
    return rc;
}

static int uf_tree_lowest_common_ancestor_body(uf_err *err, const uf_rows *table, const char *a, const char *b, char **out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t ka, kb, n, i;
    long long v;
    unsigned char *mark;
    size_t *u;
    *out = NULL;
    t = load_tree(c, table);
    ka = need_id(c, t, a);
    kb = need_id(c, t, b);
    mark = (unsigned char *)uf_alloc(c, t->n ? t->n : 1);
    u = up(c, t, ka, &n);
    mark[ka] = 1;
    for (i = 0; i < n; i++) mark[u[i]] = 1;
    v = (long long)kb;
    while (v >= 0) {
        if (mark[v]) { *out = uf_xstrdup(c, t->row[v]->cells[0]); break; }
        v = t->par[v];
    }
    return UF_END(cx, err);
}

int uf_tree_lowest_common_ancestor(uf_err *err, const uf_rows *table, const char *a, const char *b, char **out)
{
    int rc = uf_tree_lowest_common_ancestor_body(err, table, a, b, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_LOWEST_COMMON_ANCESTOR, "nss", (table ? table->n : (size_t)0), a, b);
    return rc;
}

static int uf_tree_would_cycle_body(uf_err *err, const uf_rows *table, const char *id, const char *new_parent, int *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    size_t k, p;
    t = load_tree(c, table);
    k = need_id(c, t, id);
    *out = 0;
    if (new_parent[0] != '\0') {
        p = need_id(c, t, new_parent);
        *out = p == k || in_up(c, t, p, k);
    }
    return UF_END(cx, err);
}

int uf_tree_would_cycle(uf_err *err, const uf_rows *table, const char *id, const char *new_parent, int *out)
{
    int rc = uf_tree_would_cycle_body(err, table, id, new_parent, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_WOULD_CYCLE, "nss", (table ? table->n : (size_t)0), id, new_parent);
    return rc;
}

static int uf_tree_dfs_order_body(uf_err *err, const uf_rows *table, long long sort, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    pre_t p;
    uf_tb tb;
    size_t i;
    rows_init(out);
    t = load_tree(c, table);
    if (sort < 0 || sort > 1) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    p = preorder(c, t, (int)sort, 1);
    uf_tb_init(&tb);
    for (i = 0; i < p.n; i++)
        uf_tb_addv(c, &tb, p.num[i], t->row[p.ord[i]]->cells[0], uf_sprintf(c, "%d", p.dep[i]), (const char *)NULL);
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_tree_dfs_order(uf_err *err, const uf_rows *table, long long sort, uf_rows *out)
{
    int rc = uf_tree_dfs_order_body(err, table, sort, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_DFS_ORDER, "nl", (table ? table->n : (size_t)0), (long long)sort);
    return rc;
}

static int uf_tree_rollup_body(uf_err *err, const uf_rows *table, long long agg, uf_rows *out)
{
    UF_BEGIN(cx, err);
    uf_ctx *c = &cx;
    uf_tree_t *t;
    pre_t p;
    uf_tb tb;
    size_t k, i, n;
    int s = 0;
    long long *vals, *mx, *mn, *cnt;
    int *scs, *hasv, *hmx, *hmn;
    uf_big **tot;
    rows_init(out);
    uf_sc_need_rows(c, table->n, 0);
    if (agg < 0 || agg > 3) uf_invalid_code(c, UF_COM_E_BAD_ENUM, NULL);
    t = uf_tree_load(c, table, 0);
    n = t->n;
    vals = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *vals);
    scs = (int *)uf_alloc(c, (n ? n : 1) * sizeof *scs);
    hasv = (int *)uf_alloc(c, (n ? n : 1) * sizeof *hasv);
    for (k = 0; k < n; k++) {
        const uf_row *r = t->row[k];
        if (r->n >= 3 && r->cells[2][0] != '\0') {
            hasv[k] = 1;
            vals[k] = uf_sc_parse_dec(c, r->cells[2], &scs[k]);
            if (scs[k] > s) s = scs[k];
        }
    }
    for (k = 0; k < n; k++) if (hasv[k]) vals[k] = uf_sc_rescale(c, vals[k], scs[k], s);
    p = preorder(c, t, 0, 0);
    cnt = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *cnt);
    mx = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *mx);
    mn = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *mn);
    hmx = (int *)uf_alloc(c, (n ? n : 1) * sizeof *hmx);
    hmn = (int *)uf_alloc(c, (n ? n : 1) * sizeof *hmn);
    tot = (uf_big **)uf_alloc(c, (n ? n : 1) * sizeof *tot);
    for (k = 0; k < n; k++) {
        cnt[k] = hasv[k] ? 1 : 0;
        tot[k] = uf_big_from_ll(c, hasv[k] ? vals[k] : 0);
        hmx[k] = hmn[k] = hasv[k];
        mx[k] = mn[k] = hasv[k] ? vals[k] : 0;
    }
    for (i = p.n; i > 0; i--) {
        size_t kk = p.ord[i - 1];
        long long pp = t->par[kk];
        if (pp < 0) continue;
        cnt[pp] += cnt[kk];
        tot[pp] = uf_big_add(c, tot[pp], tot[kk]);
        if (hmx[kk] && (!hmx[pp] || mx[kk] > mx[pp])) { mx[pp] = mx[kk]; hmx[pp] = 1; }
        if (hmn[kk] && (!hmn[pp] || mn[kk] < mn[pp])) { mn[pp] = mn[kk]; hmn[pp] = 1; }
    }
    uf_tb_init(&tb);
    for (i = 0; i < p.n; i++) {
        size_t kk = p.ord[i];
        const char *own = hasv[kk] ? uf_sc_fmt_dec(c, vals[kk], s) : "";
        const char *tv;
        if (agg == 0) tv = uf_sc_fmt_ans_big(c, tot[kk], s);
        else if (agg == 1) tv = uf_sprintf(c, "%lld", cnt[kk]);
        else if (agg == 2) tv = hmx[kk] ? uf_sc_fmt_dec(c, mx[kk], s) : "";
        else tv = hmn[kk] ? uf_sc_fmt_dec(c, mn[kk], s) : "";
        uf_tb_addv(c, &tb, t->row[kk]->cells[0], own, tv, (const char *)NULL);
    }
    uf_rows_out(c, &tb, out);
    return UF_END(cx, err);
}

int uf_tree_rollup(uf_err *err, const uf_rows *table, long long agg, uf_rows *out)
{
    int rc = uf_tree_rollup_body(err, table, agg, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TREE_LOOK_TREE_ROLLUP, "nl", (table ? table->n : (size_t)0), (long long)agg);
    return rc;
}
