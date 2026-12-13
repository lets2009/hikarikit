/* 親子の表の読み込み（tree と hiercode が使う内部の部品。公開しない）。手本 python/hikarikit/tree/_load.py */
#ifndef UF_TREE_LOAD_H
#define UF_TREE_LOAD_H

#include "uf_bizcore.h"

typedef struct uf_tree_t {
    size_t n;                   /* 出てきた順の id の数（重複は最初の行だけ） */
    const uf_row **row;         /* 行 */
    long long *par;             /* 親の番号（根・親なしは -1） */
    long long *dups;            /* 出てきた回数（2 以上のものだけ。無ければ 0） */
    int *cyc;                   /* 循環に含まれるなら 1 */
    size_t *orphans, norph;     /* 親が表に無い行（番号） */
    size_t *roots, nroots;      /* 根（表の順） */
    size_t *kstart, *klist;     /* 子（表の順）の CSR: k の子は klist[kstart[k] .. kstart[k+1]) */
    uf_map *index;              /* id → 番号（値は index_vals の中の要素へのポインタ） */
    size_t *index_vals;
    int any_dup, any_cyc;
} uf_tree_t;

/* tolerant なら重複・循環があっても読む。そうでなければ INVALID。rows は件数の上限（RANGE）を先に確かめてから渡す */
uf_tree_t *uf_tree_load(uf_ctx *c, const uf_rows *rows, int tolerant);
/* id の番号。無ければ -1 */
long long uf_tree_find(const uf_tree_t *t, const char *id);

#endif
