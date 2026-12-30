/*
 * JP Hikari Kit 固定長モジュールの C 版  fixed — 文字列の幅・埋め・固定長レコードの切り出しと組み立て
 *
 * 位置・長さは CP932 のバイトで数える（全角 = 2・半角 = 1）。手本は Python 版 python/hikarikit/fixed/、説明書は 説明書_固定長モジュール.md、
 * 共通の正解表は tests/vectors/fixed_*.tsv。依存: bizcore・encoding（CP932 の表 uf_enc_cp932_*）。エラーの作りは uf_bizcore.h の冒頭。
 * C99・標準ライブラリだけ・浮動小数点なし。状態を持たない（スレッド安全）。
 *
 * 型: 文字列は UTF-8（NUL 終端）。バイト列は (const unsigned char *, size_t)。表は const uf_rows *（出力は uf_rows。uf_rows_free で解放）。
 * 解放: 確保して返す文字列（char **out）は uf_free、バイト列（unsigned char **out）は uf_free、表は uf_rows_free。失敗したときは何も確保されない。
 *   バイト列の答えは長さが 0 でも *out は NULL にならない。表のセルが U+0000 を含むときは（split_hex だけ）、普通の版は文字列がそこで終わる（C の文字列の限界）。_len 版は長さも返す。
 * other（CP932 に無い文字の扱い）: 0 エラー（INVALID@文字の位置）・1 1 バイトと数える・2 2 バイトと数える。overflow: 0 RANGE・1 切り詰める。
 * 項目の定義 spec は `名前:位置:長さ:種類` を `,` でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が `_` で始まる項目は読み飛ばす）。
 *   spec の誤りは INVALID@何番目（1 始まり）、大きすぎる（幅・レコードの長さ 100000 バイト・項目 1000 個）のは RANGE。
 */
#ifndef UF_FIXED_H
#define UF_FIXED_H

#include <stddef.h>

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- Width（文字列の幅） ---- */
int uf_fixed_width_byte_length(uf_err *err, const char *s, int other, long long *out);
int uf_fixed_width_fits(uf_err *err, const char *s, long long width, int other, int *out);    /* width 負は INVALID・100000 超は RANGE */
int uf_fixed_width_truncate(uf_err *err, const char *s, long long width, int other, char **out);   /* 全角を半分に切らない */

/* ---- Pad（埋め）。fill は 1 文字で CP932 にある字 ---- */
int uf_fixed_pad_ljust(uf_err *err, const char *s, long long width, const char *fill, int overflow, int other, char **out);
int uf_fixed_pad_rjust(uf_err *err, const char *s, long long width, const char *fill, int overflow, int other, char **out);
/* 数を width 桁に 0 埋め。sign 0 負の数は INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は INVALID・あふれは RANGE */
int uf_fixed_pad_zero_pad(uf_err *err, long long n, long long width, int sign, char **out);

/* ---- Record（固定長のレコード） ---- */
int uf_fixed_record_record_length(uf_err *err, const char *spec, long long *out);
/* 1 行（文字列）を項目に切る → 2 列（名前・値）の表。CP932 に無い文字は INVALID@位置・長さの違い・読めない形は PARSE */
int uf_fixed_record_split(uf_err *err, const char *line, const char *spec, uf_rows *out);
int uf_fixed_record_split_hex(uf_err *err, const unsigned char *data, size_t n, const char *spec, uf_rows *out);
/* split_hex の長さつき版。vlens は行ごとの値のバイト数（uf_free で解放）。値が U+0000 を含むとき、普通の版は文字列がそこで終わるが、
 * こちらは値の領域に NUL を含めて写してあるので vlens の長さで読める（実行役が使う） */
int uf_fixed_record_split_hex_len(uf_err *err, const unsigned char *data, size_t n, const char *spec, uf_rows *out, size_t **vlens);
/* 項目の表（名前・値の 2 列。列の数が違えば PROTOCOL）からレコードのバイト列・文字列を作る。足りない項目・知らない名前・重複は INVALID@名前 */
int uf_fixed_record_join_hex(uf_err *err, const char *spec, const uf_rows *table, unsigned char **out, size_t *n);
int uf_fixed_record_join(uf_err *err, const char *spec, const uf_rows *table, char **out);

#ifdef __cplusplus
}
#endif

#endif /* UF_FIXED_H */
