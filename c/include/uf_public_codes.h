/*
 * JP Hikari Kit 公的なコードの検査（C 版）
 *
 *   全国地方公共団体コード・学校コード・保険者番号の検査数字 / 都道府県コード（JIS X 0401）
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。メモリの確保もしない。
 * - 文字列はすべて UTF-8（NUL 終端）。
 * - uf_is_valid_* は形式の検査だけを行う（実在するかは分からない）。不正な入力は 0。
 * - uf_*_check_digit は、検査数字を除いた部分から検査数字（0〜9 の整数）を返す。
 *   計算できない入力（NULL・桁数違い・形の違い）は UF_ERR_INVALID。
 *   （uf_number.h と違い、不正な UTF-8 も UF_ERR_PARSE ではなく UF_ERR_INVALID にまとめる）
 * - 仕様と式の根拠は docs/number.md の 6 節。Java 版 PublicCodes と 1 対 1 で対応する。
 */
#ifndef UF_PUBLIC_CODES_H
#define UF_PUBLIC_CODES_H

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 都道府県コード（"01"〜"47"）から都道府県名（UTF-8。静的な文字列なので解放不要）。不正なら NULL */
const char *uf_prefecture_name(const char *code);

/* 全国地方公共団体コードの検査数字（総務省の仕様）。body は第 1〜5 桁（半角数字 5 桁） */
int uf_local_government_code_check_digit(const char *body);
/* 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しければ 1 */
int uf_is_valid_local_government_code(const char *code);

/* 学校コードの検査数字（文部科学省の計算）。body は先頭 12 桁（例 "B14821234567"）。
 * 形（先頭が A〜H の英大文字＋数字 11 桁）だけを見る。学校種や都道府県番号の範囲は見ない */
int uf_school_code_check_digit(const char *body);
/* 学校コード（13 桁）として正しければ 1。lenient が 0 なら資料どおりの計算だけを正しいとし、
 * 0 以外なら「積の桁を足さない計算」の検査数字も正しいとする */
int uf_is_valid_school_code(const char *code, int lenient);

/* 保険者番号の検証番号。body は検証番号を除いた 7 桁（国民健康保険は 5 桁） */
int uf_insurer_number_check_digit(const char *body);
/* 保険者番号（8 桁。国民健康保険は 6 桁）として正しければ 1 */
int uf_is_valid_insurer_number(const char *code);

#ifdef __cplusplus
}
#endif

#endif /* UF_PUBLIC_CODES_H */
