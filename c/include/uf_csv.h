/*
 * JP Hikari Kit CSV・TSV・Excel のセル番地モジュール（C 版）  csv
 *
 * 表は「行 × 文字列の列」（uf_rows）。区切り delim: 0 ,・1 タブ・2 ;・3 |。標準ライブラリの CSV は使わない。浮動小数点なし。
 * 手本は Python 版 python/hikarikit/csv/、説明書は 説明書_CSVモジュール.md、共通の正解表は tests/vectors/csv_*.tsv。依存: bizcore。
 * エラーの作り・確保して返すものの解放は uf_bizcore.h の冒頭（文字列は uf_free、表は uf_rows_free、list:int は uf_free）。
 * 入力の文字列は UTF-8（構造の文字はすべて ASCII なのでバイトのまま読む。BOM は U+FEFF = EF BB BF）。
 */
#ifndef UF_CSV_H
#define UF_CSV_H

#include <stddef.h>

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 1 件（1 行）の読み書き。mode: 0 必要なときだけ囲む・1 すべて囲む・2 数字だけと空の項目以外を囲む ---- */
int uf_csv_line_quote_field(uf_err *err, const char *s, int delim, int mode, char **out);
int uf_csv_line_neutralize_formula(uf_err *err, const char *s, int allow_numbers, char **out);
/* 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ UF_ERR_PARSE */
int uf_csv_line_parse_record(uf_err *err, const char *text, int delim, uf_rows *out);
/* 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ INVALID） */
int uf_csv_line_format_record(uf_err *err, const uf_rows *table, int delim, int mode, char **out);

/* ---- CSV 全体 ---- */
int uf_csv_sheet_parse(uf_err *err, const char *text, int delim, int bom, uf_rows *out);
/* newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3） */
int uf_csv_sheet_format(uf_err *err, const uf_rows *table, int delim, int newline, int mode, int flags, char **out);
int uf_csv_sheet_detect_delimiter(uf_err *err, const char *text, int *out);
int uf_csv_sheet_record_count(uf_err *err, const char *text, int delim, long long *out);
/* 各行の項目の数。*out は uf_free で解放（*n 個） */
int uf_csv_sheet_column_counts(uf_err *err, const char *text, int delim, long long **out, size_t *n);
int uf_csv_sheet_check_columns(uf_err *err, const char *text, int delim, long long expected, long long *out);
/* row 行目・col 列目（1 始まり）の項目。範囲の外は成功で *out = NULL（実行役では !NULL） */
int uf_csv_sheet_get_cell(uf_err *err, const char *text, int delim, long long row, long long col, char **out);

/* ---- Excel の列名・セル番地 ---- */
int uf_csv_cell_column_to_number(uf_err *err, const char *letters, int *out);
int uf_csv_cell_number_to_column(uf_err *err, long long n, char **out);
int uf_csv_cell_parse_ref(uf_err *err, const char *ref, long long out[2]);
int uf_csv_cell_format_ref(uf_err *err, long long col, long long row, int absolute, char **out);
int uf_csv_cell_parse_range(uf_err *err, const char *ref, long long out[4]);

#ifdef __cplusplus
}
#endif

#endif /* UF_CSV_H */
