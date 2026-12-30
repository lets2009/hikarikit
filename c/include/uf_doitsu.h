/*
 * JP Hikari Kit 同一判定モジュール（C 版）
 *
 *   1 つの表の中の「同じ人・同じ会社」を、項目ごとの点数の重みつき合計で見つけて束ねる。仕様は ../説明書_同一判定モジュール.md。
 *   依存は名寄せ（uf_nayose.h）。
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（グローバルな状態を持たない）。浮動小数点は使わない。
 * - 文字列は UTF-8（NUL 終端）。列の番号・件番号は 1 始まり。足りない列は空の文字列として扱う。
 * - 戻り値は UF_OK（0）か負のエラー番号。
 *     UF_ERR_INVALID … spec が不正・列の番号が表の幅を超える（cluster のみ）・比べる組が max_pairs を超える・ポインタが NULL
 *     UF_ERR_BUFFER  … メモリが確保できない・出力の領域が足りない
 *     UF_ERR_PARSE   … 不正な UTF-8 を含む
 * - cluster の結果の配列は、呼び出し側が対応する uf_doitsu_free_* で解放する。
 */
#ifndef UF_DOITSU_H
#define UF_DOITSU_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 項目ごとの点の文字列（列:点 を , でつないだもの）の入る大きさの目安（項目 100 個まで） */
#define UF_DOITSU_DETAIL_MAX 2048

/* 表の 1 件（列の並び） */
typedef struct {
    const char *const *cells;
    size_t ncells;
} uf_doitsu_row;

/* 表（件の並び） */
typedef struct {
    const uf_doitsu_row *rows;
    size_t nrows;
} uf_doitsu_table;

/* cluster.group の結果の 1 行（1 件ぶん）。相手が無いときは partner・partner_score とも 0 */
typedef struct {
    size_t index;
    size_t cluster;
    size_t representative;
    int representative_score;
    size_t partner;
    int partner_score;
} uf_doitsu_group_row;

/* cluster.pairs の結果の 1 行。a < b。detail は 列:点 を , でつないだもの（比べなかった項目は 列:-） */
typedef struct {
    size_t a;
    size_t b;
    int score;
    char *detail;
} uf_doitsu_pair_row;

/* 2 件の点数（0〜100）を *score に、項目ごとの点を detail（detailsize バイト）に書く。spec は fields だけ */
int uf_doitsu_score_pair(const uf_doitsu_row *a, const uf_doitsu_row *b, const char *spec,
                         int *score, char *detail, size_t detailsize);

/* 束ね。*out に表の件数ぶんの行（件番号の順）を作る（成功したときだけ。0 行でも uf_doitsu_free_group で解放する） */
int uf_doitsu_cluster_group(const uf_doitsu_table *t, const char *spec, uf_doitsu_group_row **out, size_t *outn);
void uf_doitsu_free_group(uf_doitsu_group_row *rows, size_t n);

/* しきい値以上の組（A、B の小さい順） */
int uf_doitsu_cluster_pairs(const uf_doitsu_table *t, const char *spec, uf_doitsu_pair_row **out, size_t *outn);
void uf_doitsu_free_pairs(uf_doitsu_pair_row *rows, size_t n);

#ifdef __cplusplus
}
#endif

#endif /* UF_DOITSU_H */
