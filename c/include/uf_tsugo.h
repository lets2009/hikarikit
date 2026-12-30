/*
 * JP Hikari Kit 突合モジュール（C 版）
 *
 *   2 つの表を突き合わせ（reconcile）、結果を数え（summary）、合計が合う組み合わせを探す（find）。仕様は ../説明書_突合モジュール.md。
 *   依存は名寄せ（uf_nayose.h）だけ（spec に norm を指定したとき normalize_text を使う）。
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（グローバルな状態を持たない）。浮動小数点は使わない。
 * - 文字列は UTF-8（NUL 終端）。列の番号・件番号は 1 始まり。
 * - 戻り値は UF_OK（0）か負のエラー番号。
 *     UF_ERR_INVALID … spec が不正・列の番号が表の幅を超える・金額が範囲外・ポインタが NULL・状態が不正
 *     UF_ERR_BUFFER  … メモリが確保できない・出力の領域が足りない
 *     UF_ERR_PARSE   … norm を指定したとき、キーや比べる文字列に不正な UTF-8 があった
 * - reconcile の結果（uf_tsugo_match_row の配列）は呼び出し側が uf_tsugo_free_rows で解放する。
 */
#ifndef UF_TSUGO_H
#define UF_TSUGO_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 状態 */
#define UF_TSUGO_MATCH 0
#define UF_TSUGO_DIFF  1
#define UF_TSUGO_LEFT  2
#define UF_TSUGO_RIGHT 3
#define UF_TSUGO_BAD   4

/* find の件番号の最大数（spec の max の上限） */
#define UF_TSUGO_MAX_ITEMS 100

/* 表の 1 件（列の並び。足りない列は空の文字列として扱う） */
typedef struct {
    const char *const *cells;
    size_t ncells;
} uf_tsugo_row;

/* 表（件の並び） */
typedef struct {
    const uf_tsugo_row *rows;
    size_t nrows;
} uf_tsugo_table;

/* 結果の 1 行。left・right は件番号（1 始まり。無い側は 0）、columns は違った列（, でつないだもの。無ければ空） */
typedef struct {
    int status;
    size_t left;
    size_t right;
    char *columns;
} uf_tsugo_match_row;

/* 2 つの表を spec に従って突き合わせる。*out に結果（*outn 行）を作る（成功したときだけ。0 行でも uf_tsugo_free_rows で解放する） */
int uf_tsugo_reconcile(const uf_tsugo_table *left, const uf_tsugo_table *right, const char *spec,
                       uf_tsugo_match_row **out, size_t *outn);

/* uf_tsugo_reconcile の結果を解放する（NULL でもよい） */
void uf_tsugo_free_rows(uf_tsugo_match_row *rows, size_t n);

/* 結果を数えて「MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数」にする。状態が 0〜4 の外なら UF_ERR_INVALID。
 * 出力は終端の '\0' を含めて入らなければ UF_ERR_BUFFER（目安: 5 つの件数が 20 桁でも 140 バイトあれば足りる） */
int uf_tsugo_summary(const uf_tsugo_match_row *rows, size_t n, char *out, size_t outsize);

/* amounts[0..n) から合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を out[0..*outn) に書く。
 * 見つからなければ *outn は 0。outcap は UF_TSUGO_MAX_ITEMS（100）あれば必ず足りる。spec は NULL か "" で全部既定。 */
int uf_tsugo_find(const long long *amounts, size_t n, long long target, const char *spec,
                  size_t *out, size_t outcap, size_t *outn);

#ifdef __cplusplus
}
#endif

#endif /* UF_TSUGO_H */
