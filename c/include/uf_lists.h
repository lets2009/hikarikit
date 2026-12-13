/*
 * 文字列の一覧（list:string）を返す関数の出力の解放（グループ B のモジュールが共有）。
 * 一覧は uf_row（cells・n）。cells は uf_xalloc、各文字列は uf_xstrdup で確保されたもの。
 */
#ifndef UF_LISTS_H
#define UF_LISTS_H

#include <stdlib.h>

#include "uf_bizcore.h"

/* 一覧の出力を解放して空にする（NULL・空でも可） */
static inline void uf_row_free(uf_row *r)
{
    size_t i;
    if (!r) return;
    for (i = 0; i < r->n; i++) uf_free(r->cells[i]);
    uf_free(r->cells);
    r->cells = NULL;
    r->n = 0;
}

#endif /* UF_LISTS_H */
