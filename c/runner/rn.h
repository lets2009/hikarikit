/*
 * JP Hikari Kit C 版の実行役（ランナー）の共通部分。取り決めは docs/runner-protocol.md。
 *
 * 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ
 * 「OK<TAB>値」か「ERR<TAB>!エラー<TAB>メッセージ」を返す。標準ライブラリだけ・C99。
 * モジュールごとに runner/rn_<名前>.c に分けてあり、c/src に uf_<名前>.c があるものだけがビルドに入る。
 */
#ifndef RN_H
#define RN_H

#include <stddef.h>

#include "uf_common.h"

typedef struct { int y, m, d; } rn_date;
typedef struct { char **cells; size_t n; } rn_row;
typedef struct { rn_row *rows; size_t n; } rn_table;

/* 引数 1 つ分の値。型ごとに使う欄が違う */
typedef struct {
    int isnull;            /* !NULL（省略）が渡された */
    long long n;           /* i l e b */
    char *s;               /* s（\t \n \\ をもどしたもの） */
    unsigned char *b;      /* x（16 進をバイト列にしたもの） */
    size_t blen;
    rn_date dt;            /* d */
    rn_date *dl;           /* D（日付のリスト） */
    size_t ndl;
    long long *ll;         /* L（long のリスト） */
    size_t nll;
    rn_table tab;          /* t */
} rn_val;

/* 戻り値の組み立て用（伸びる文字列） */
typedef struct { char *p; size_t len, cap; } rn_buf;

typedef struct { char code[4096]; char msg[256]; } rn_err;

/* 関数の本体。0 で成功（out に値を書く）、0 以外で失敗（e に表記とメッセージ） */
typedef int (*rn_fn)(const rn_val *a, rn_buf *out, rn_err *e);

/* types: 引数の型を 1 文字ずつ。i int / l long / e enum / s string / b bool / d date / x bytes / t table /
 *        D list:date / L list:long / S list:string（tab の 1 行目に入る）。型の後ろに ? を付けると省略可 */
typedef struct { const char *id; const char *types; rn_fn fn; } rn_entry;

void rn_register(const rn_entry *tbl, size_t n);
/* 拡充の新しいモジュール（docs/porting-guide-4.md）の関数はこちら。long の引数の −2^63 を実行役が !INVALID にする */
void rn_register_ex(const rn_entry *tbl, size_t n);

/* 出力 */
void rn_put(rn_buf *o, const char *s);
void rn_putn(rn_buf *o, const char *s, size_t n);
void rn_putc(rn_buf *o, char c);
void rn_put_ll(rn_buf *o, long long v);
void rn_put_bool(rn_buf *o, int v);
void rn_put_date(rn_buf *o, int y, int m, int d);
void rn_put_str(rn_buf *o, const char *s);       /* string 型（\ タブ 改行 を書き換える） */
void rn_put_cell(rn_buf *o, const char *s);      /* 表のセル（; | も書き換える） */
void rn_put_hex(rn_buf *o, const unsigned char *b, size_t n);
void rn_put_null(rn_buf *o);

/* エラー */
int rn_fail(rn_err *e, const char *code, const char *msg);
int rn_failf(rn_err *e, const char *code, const char *fmt, ...);
int rn_rc(rn_err *e, int rc);       /* RANGE・INVALID・PARSE をそのまま表記にする */
int rn_rc_inv(rn_err *e, int rc);   /* 負ならすべて !INVALID（正解表がそう書いているモジュール用） */

/* 引数の便利関数 */
int rn_int(const rn_val *v);        /* int の範囲に収める */

#endif /* RN_H */
