/*
 * JP Hikari Kit 按分・単価モジュール（C 版）  allocate
 *
 * 比率の按分・均等割り・値引きの配分・消費税の明細への戻し（split）／単価×数量・掛け率・値引き・利益率と値入率・原価から売価（price）／
 * 加重平均の単価・移動平均法・総平均法（average）。手本は Python 版 python/hikarikit/allocate/、説明書は docs/allocate.md、
 * 共通の正解表は tests/vectors/allocate_*.tsv。依存: bizcore・money（消費税）。エラーの作り・解放は uf_bizcore.h の冒頭。
 * 金額は整数（円）で絶対値 10^15 未満（超えると UF_ERR_RANGE）。端数処理 rounding は 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
 * 一覧（list:long）は呼び出し側の配列と件数で受け、返すときは確保して返す（uf_free）。表は uf_rows（uf_rows_free）、文字列の一覧は uf_row（uf_row_free は uf_lists.h）。
 */
#ifndef UF_ALLOCATE_H
#define UF_ALLOCATE_H

#include <stddef.h>

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- split ---- */
/* remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整 */
int uf_allocate_split_by_ratio(uf_err *err, long long total, const long long *weights, size_t nw, int remainder,
                               long long **out, size_t *nout);
/* remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる */
int uf_allocate_split_equal(uf_err *err, long long total, int n, int remainder, long long **out, size_t *nout);
/* 値引き後の金額の一覧 */
int uf_allocate_split_discount(uf_err *err, const long long *amounts, size_t na, long long discount, int remainder,
                               long long **out, size_t *nout);
/* 明細ごとの値引き額（行ごと）。範囲の上限（10^15）は見ない。tsuhan が使う内部の部品 */
int uf_allocate_split_discount_shares(uf_err *err, const long long *amounts, size_t na, long long discount, int remainder,
                                      long long **out, size_t *nout);
/* 行は 税抜・消費税・税込 の文字列 */
int uf_allocate_split_tax_to_lines(uf_err *err, const long long *nets, size_t nn, int rate, int rounding, int remainder, uf_rows *out);

/* ---- price（小数は文字列。全体 18 桁・小数点以下 9 桁まで） ---- */
int uf_allocate_price_line_total(uf_err *err, const char *unit_price, const char *quantity, int rounding, long long *out);
int uf_allocate_price_apply_rate(uf_err *err, long long amount, const char *rate, int rounding, long long *out);
/* kind 0 率（0〜100）・1 額 */
int uf_allocate_price_discount(uf_err *err, long long amount, int kind, const char *value, int rounding, long long *out);
int uf_allocate_price_margin_to_markup(uf_err *err, const char *margin, int scale, int rounding, char **out);
int uf_allocate_price_markup_to_margin(uf_err *err, const char *markup, int scale, int rounding, char **out);
/* kind 0 利益率・1 値入率 */
int uf_allocate_price_price_from_cost(uf_err *err, long long cost, int kind, const char *percent, int rounding, long long *out);

/* ---- average ---- */
int uf_allocate_average_weighted(uf_err *err, char *const *prices, size_t np, char *const *quantities, size_t nq, int scale,
                                 int rounding, char **out);
/* 受払の表: 行は I|数量|受入金額 と O|数量。結果の各行は 在庫数量・在庫金額・平均単価・払出金額 */
int uf_allocate_average_moving(uf_err *err, const uf_rows *rows, int price_scale, int rounding, uf_rows *out);
/* 総平均法。結果は 平均単価・払出金額・期末数量・期末金額 の 4 つの文字列（*out は uf_row_free で解放） */
int uf_allocate_average_total(uf_err *err, const uf_rows *rows, const char *issue_qty, int price_scale, int rounding, uf_row *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_ALLOCATE_H */
