/*
 * JP Hikari Kit 数の書き方モジュール（C 版）  numtext
 *
 * 数字のゆれ（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）を読んで金額・固定小数にする／漢数字・大字を読む／固定小数・
 * 負の金額・「3億5,000万」の書き出し／千円などの単位の換算。手本は Python 版 python/hikarikit/numtext/、説明書は 説明書_数の書き方モジュール.md、
 * 共通の正解表は tests/vectors/numtext_*.tsv。依存: bizcore。エラーの作り・確保して返すものの解放は uf_bizcore.h の冒頭。
 * 金額（円）は絶対値 10^15 未満、固定小数は 10^18 未満（超えると UF_ERR_RANGE）。string は UTF-8。rounding は 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
 */
#ifndef UF_NUMTEXT_H
#define UF_NUMTEXT_H

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 数字のゆれを読んで金額（円）にする。読めなければ UF_ERR_PARSE */
int uf_numtext_parse_amount(uf_err *err, const char *text, int rounding, long long *out);
/* 数字のゆれを読んで固定小数（小数点以下 scale 桁。scale は 0〜9）にする */
int uf_numtext_parse_fixed(uf_err *err, const char *text, int scale, int rounding, long long *out);
/* 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする */
int uf_numtext_kanji_parse(uf_err *err, const char *text, long long *out);
/* 数を位取りの漢数字（2026 → 二〇二六）にする。*out は uf_free で解放 */
int uf_numtext_kanji_to_positional(uf_err *err, long long number, char **out);
/* 固定小数の文字列（scale は 0〜18。with_comma なら整数部を 3 桁区切り）。*out は uf_free で解放 */
int uf_numtext_format_fixed(uf_err *err, long long value, int scale, int with_comma, char **out);
/* 負の金額の書き方（style 0 -1,234・1 ▲1,234・2 △1,234・3 (1,234)） */
int uf_numtext_format_negative(uf_err *err, long long amount, int style, char **out);
/* 3億5,000万 の形（style 0 そのまま・1 末尾に 円） */
int uf_numtext_format_man_oku(uf_err *err, long long amount, int style, char **out);
/* 金額（円）を千円・万円などの単位にする（unit 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円） */
int uf_numtext_format_to_unit(uf_err *err, long long amount, int unit, int scale, int rounding, long long *out);
int uf_numtext_format_from_unit(uf_err *err, long long value, int scale, int unit, int rounding, long long *out);
/* 固定小数の桁数を変える（減らすときだけ端数処理） */
int uf_numtext_fixed_rescale(uf_err *err, long long value, int from_scale, int to_scale, int rounding, long long *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_NUMTEXT_H */
