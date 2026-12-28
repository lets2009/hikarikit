/* 親子の表の読み込み。手本 python/hikarikit/tree/_load.py */
#include "uf_tree_load.h"

#include <string.h>
#include "uf_tree_errors.h"

long long uf_tree_find(const uf_tree_t *t, const char *id)
{
    void *v;
    if (!uf_map_find(t->index, id, &v)) return -1;
    return (long long)(*(const size_t *)v);
}

uf_tree_t *uf_tree_load(uf_ctx *c, const uf_rows *rows, int tolerant)
{
    uf_tree_t *t = (uf_tree_t *)uf_alloc(c, sizeof *t);
    size_t i, k, n = rows->n;
    long long *rawpar_idx;
    unsigned char *state;
    size_t *path;
    for (i = 0; i < n; i++) {
        if (rows->rows[i].n < 2 || rows->rows[i].cells[0][0] == '\0') uf_invalid_code(c, UF_TREE_E_BAD_ROW, NULL);
    }
    t->row = (const uf_row **)uf_alloc(c, (n ? n : 1) * sizeof *t->row);
    t->dups = (long long *)uf_alloc(c, (n ? n : 1) * sizeof *t->dups);
    t->index = uf_map_new(c);
    t->index_vals = (size_t *)uf_alloc(c, (n ? n : 1) * sizeof *t->index_vals);
    t->n = 0;
    for (i = 0; i < n; i++) {
        const char *key = rows->rows[i].cells[0];
        void *v;
        if (uf_map_find(t->index, key, &v)) {
            size_t kk = *(size_t *)v;
            t->dups[kk] = t->dups[kk] ? t->dups[kk] + 1 : 2;
            t->any_dup = 1;
            continue;
        }
        t->row[t->n] = &rows->rows[i];
        t->index_vals[t->n] = t->n;
        uf_map_put(c, t->index, key, &t->index_vals[t->n], NULL);
        t->n++;
    }
    t->par = (long long *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *t->par);
    t->orphans = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *t->orphans);
    rawpar_idx = t->par;
    for (k = 0; k < t->n; k++) {
        const char *p = t->row[k]->cells[1];
        if (p[0] == '\0') rawpar_idx[k] = -1;
        else {
            long long pi = uf_tree_find(t, p);
            rawpar_idx[k] = pi;
            if (pi < 0) t->orphans[t->norph++] = k;
        }
    }
    /* 循環（親をたどる辺でできる循環に含まれる id） */
    t->cyc = (int *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *t->cyc);
    state = (unsigned char *)uf_alloc(c, (t->n ? t->n : 1));
    path = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *path);
    for (k = 0; k < t->n; k++) {
        size_t np = 0, j;
        long long u = (long long)k;
        if (state[k]) continue;
        while (u >= 0 && state[u] == 0) {
            state[u] = 1;
            path[np++] = (size_t)u;
            u = t->par[u];
        }
        if (u >= 0 && state[u] == 1) {
            for (j = 0; j < np && (long long)path[j] != u; j++) {}
            for (; j < np; j++) { t->cyc[path[j]] = 1; t->any_cyc = 1; }
        }
        for (j = 0; j < np; j++) state[path[j]] = 2;
    }
    if (!tolerant && (t->any_dup || t->any_cyc)) uf_invalid_code(c, UF_TREE_E_DUP_OR_CYCLE, NULL);
    /* 子（表の順）の CSR と根 */
    t->kstart = (size_t *)uf_alloc(c, (t->n + 2) * sizeof *t->kstart);
    t->klist = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *t->klist);
    t->roots = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *t->roots);
    for (k = 0; k < t->n; k++) if (t->par[k] >= 0) t->kstart[t->par[k] + 1]++;
    for (k = 0; k < t->n; k++) t->kstart[k + 1] += t->kstart[k];
    {
        size_t *fill = (size_t *)uf_alloc(c, (t->n ? t->n : 1) * sizeof *fill);
        for (k = 0; k < t->n; k++) {
            if (t->par[k] < 0) t->roots[t->nroots++] = k;
            else { size_t p = (size_t)t->par[k]; t->klist[t->kstart[p] + fill[p]++] = k; }
        }
    }
    return t;
}
