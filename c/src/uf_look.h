/*
 * 失敗の文に「（引数 名前: 形）」を足す部品（内部用。公開しない）。仕様は docs/error-detail.md、手本は python/hikarikit/com_error_detail.py。
 * 実装は uf_error.c。どの分野のヘッダーも include しない。
 *
 * 公開の関数は、本体を static の uf_xxx_body に移し、失敗したとき（エラーの起きないときは何もしない）だけ呼ぶ:
 *     int rc = uf_xxx_body(...);
 *     if (rc < 0) UF_LOOK(UF_<分野>_LOOK_XXX, "lsi", amount, rate, mode);        uf_err の無い関数
 *     if (rc < 0) UF_LOOK_ERR(err, UF_<分野>_LOOK_XXX, "lsi", amount, rate, mode);   uf_err を受け取る関数
 * spec は指定の文字列（tools/error_look.py が作る）。types は引数ごとの型の印を、spec の引数の並びと同じ順で 1 文字ずつ:
 *   l long long   i int   B 真偽（int）   s UTF-8 の文字列（const char *。NULL は値なし。長さはコードポイント）
 *   P long long へのポインタ（const long long *。NULL は値なし）
 *   d 日付（値は渡さない。値を書かない引数にも使う）   n 件数（size_t。一覧・表の行の数）   b バイト数（size_t）
 * 整数・真偽は、spec の名前の末尾が = のときだけ値を書き、そうでなければ形（負の数・0・N 桁の数／値）だけを書く。
 */
#ifndef UF_LOOK_H
#define UF_LOOK_H

#include <stddef.h>

#include "uf_error.h"

#ifdef __cplusplus
extern "C" {
#endif

/* msg（cap バイト。NULL でもよい）の「（引数 」以降を、番号 code の見る引数で書き直す。where は文の場所（NULL なら無し）。
 * uf_last_error_detail() の文も同じにする */
void uf_look_apply(char *msg, size_t cap, const char *code, const char *where, const char *spec, const char *types, ...);

#ifdef __cplusplus
}
#endif

#define UF_LOOK(spec, ...) uf_look_apply(NULL, 0, uf_last_error_code(), NULL, (spec), __VA_ARGS__)
#define UF_LOOK_ERR(err, spec, ...) \
    uf_look_apply((err) ? (err)->msg : NULL, (err) ? sizeof (err)->msg : 0, (err) ? (err)->code : uf_last_error_code(), \
                  (err) ? (err)->where : NULL, (spec), __VA_ARGS__)

#endif /* UF_LOOK_H */
