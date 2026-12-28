/* 拡充の新しいモジュールの実行役の共通の小さな部品（グループ B）。製品のエラー（uf_err）を実行役の書き方にする・一覧と表の読み書き */
#ifndef RN_BZ_H
#define RN_BZ_H

#include <stdio.h>
#include <string.h>

#include "rn.h"
#include "uf_bizcore.h"
#include "uf_lists.h"

/* 製品が返した uf_err を実行役のエラーにして 1 を返す（rc が 0 なら 0）。err は解放する */
static inline int rn_bz_rc(rn_err *e, int rc, uf_err *err)
{
    char *code, *at;
    const char *kind;
    char head[4300], msg[256];
    if (rc == 0) return 0;
    if (rc == UF_ERR_NOMEM) { uf_err_free(err); return rn_fail(e, "!RANGE", "メモリが足りません"); }
    code = uf_err_code(err);   /* "!種類" か "!種類@場所" */
    at = code ? strchr(code, '@') : NULL;
    kind = rn_kind_of(err->kind, err->code);   /* C だけ種類が違う番号は、正本の c_return の表で読み替える */
    if (kind) snprintf(head, sizeof head, "%s%s", kind, at ? at : "");
    else snprintf(head, sizeof head, "%s", code ? code : "!INVALID");
    if (err->code) snprintf(msg, sizeof msg, "[%s] %s", err->code, err->msg);
    else snprintf(msg, sizeof msg, "%s", err->msg);
    rn_fail(e, head, msg);
    uf_free(code);
    uf_err_free(err);
    return 1;
}

/* list:string の引数（型 S）。空の文字列は空の一覧（Python 版と同じ） */
static inline size_t rn_bz_list_n(const rn_val *v)
{
    const rn_row *r;
    if (v->tab.n == 0) return 0;
    r = &v->tab.rows[0];
    if (r->n == 1 && r->cells[0][0] == '\0') return 0;
    return r->n;
}
static inline char *const *rn_bz_list(const rn_val *v) { return v->tab.n == 0 ? NULL : v->tab.rows[0].cells; }

/* table の引数（型 t）。rn_table と uf_rows は同じ並び */
static inline const uf_rows *rn_bz_tab(const rn_val *v) { return (const uf_rows *)&v->tab; }

/* string の答え（NULL なら !NULL） */
static inline void rn_bz_put_str_or_null(rn_buf *o, const char *s)
{
    if (s) rn_put_str(o, s); else rn_put_null(o);
}

/* list:string の答え（cells が NULL なら !NULL） */
static inline void rn_bz_put_list(rn_buf *o, const uf_row *r)
{
    size_t i;
    if (!r->cells) { rn_put_null(o); return; }
    for (i = 0; i < r->n; i++) {
        if (i) rn_putc(o, '|');
        rn_put_str(o, r->cells[i]);
    }
}

/* table の答え（rows が NULL なら !NULL。空の表は rows が空でない・n==0 で、何も書かない） */
static inline void rn_bz_put_table(rn_buf *o, const uf_rows *t)
{
    size_t i, j;
    if (!t->rows) { rn_put_null(o); return; }
    for (i = 0; i < t->n; i++) {
        if (i) rn_putc(o, ';');
        for (j = 0; j < t->rows[i].n; j++) {
            if (j) rn_putc(o, '|');
            rn_put_cell(o, t->rows[i].cells[j]);
        }
    }
}

#endif /* RN_BZ_H */
