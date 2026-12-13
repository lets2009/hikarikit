/*
 * JP Hikari Kit 値の検査モジュール（C 版）  validate
 *
 * 値 1 つの形の検査（整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較）と、
 * 検査の定義（列ごとの規則）による表の検査（誤りの一覧・重複・参照・行の中の列の間・合計と明細）。
 * 手本は Python 版 python/hikarikit/validate/、説明書は docs/validate.md、設計は docs/validate-design.md、
 * 共通の正解表は tests/vectors/validate_*.tsv。浮動小数点なし・正規表現なし。
 * 依存: bizcore・dates_calc（月の日数）・dates_text（日付の読み取り）・migrate（内部の部品 uf_mg_*）・number（電話・検査数字）・text（CP932）。
 *
 * - 作りの考え方（戻り値・エラーの場所 err・確保して返すものの解放）は uf_bizcore.h の冒頭。
 * - 関数名は関数の id（validate.value.is_integer）の . を _ にして uf_ を付ける（uf_validate_value_is_integer）。
 * - 真偽は int *（1 か 0）。表は uf_rows_free で解放する。失敗したときは何も確保されない（出力は NULL・0 になる）。
 * - 行の間の検査の和・積（sumeq・prodeq）と check_sum の合計は多倍長（uf_big）で、途中の値が 64 ビットを超えても厳密に比べる
 *   （小数点以下が 9 桁を超える合計は !RANGE）。
 * - 誤りの一覧の表は 行|列|番号|理由|値 の 5 列（summary の入力が 5 列でなければ !PROTOCOL）。
 */
#ifndef UF_VALIDATE_H
#define UF_VALIDATE_H

#include <stddef.h>

#include "uf_bizcore.h"
#include "uf_migrate.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ======================================================================
 * 値 1 つの形の検査（validate.value.*）
 * ====================================================================== */

/* 整数の形（符号と半角数字・38 桁まで） */
int uf_validate_value_is_integer(uf_err *err, const char *t, int *out);
/* DECIMAL(prec, scale) に収まる小数の形（prec 1〜38・scale 0〜prec。外は !INVALID） */
int uf_validate_value_is_decimal(uf_err *err, const char *t, int prec, int scale, int *out);
/* 日付の形。mode 0 YYYY-MM-DD（実在の日）・1 YYYY/MM/DD・YYYYMMDD も・2 和暦・漢数字など日付の読み取りで読める */
int uf_validate_value_is_date(uf_err *err, const char *t, int mode, int *out);
/* 時刻の形。mode 0 HH:MM・1 24:00 も・2 HH:MM:SS */
int uf_validate_value_is_time(uf_err *err, const char *t, int mode, int *out);
int uf_validate_value_is_year_month(uf_err *err, const char *t, int *out);
/* 郵便番号の形（実在は調べない）。mode 1 は 7 桁だけも */
int uf_validate_value_is_postal(uf_err *err, const char *t, int mode, int *out);
/* メールアドレスの形。mode 1 は日本の携帯の古いアドレスのドットも */
int uf_validate_value_is_email(uf_err *err, const char *t, int mode, int *out);
/* 使える文字の種類だけでできているか（classes は 1〜2047 の足し合わせ） */
int uf_validate_value_is_charset(uf_err *err, const char *t, int classes, int *out);
/* 型（マスク）に合うか（9 数字・A 英大・a 英小・Z 英字・N 英数・K 全角カナ・* 何でも 1 字・\ で次の文字そのもの） */
int uf_validate_value_matches_mask(uf_err *err, const char *t, const char *mask, int *out);
/* 2 つの数を比べる（-1・0・1）。数のゆれ（1,000・△5）も読む。読めなければ !PARSE */
int uf_validate_value_compare_decimal(uf_err *err, const char *a, const char *b, int *out);

/* ======================================================================
 * 検査の種類（規則）と定義の確認（validate.rule.*）
 * ====================================================================== */

/* 値を検査の種類 1 つで調べる（*out は 0 なら合格、外れたら理由の番号） */
int uf_validate_rule_check_value(uf_err *err, const char *text, const char *kind, char *const *params, size_t np, int *out);
/* 検査の定義 列|種類|引数… の誤りを調べる（規則の数。誤りは !INVALID@rules:何番目） */
int uf_validate_rule_check_rules(uf_err *err, const uf_rows *rules, int *out);
/* 理由の番号と日本語の一覧 */
int uf_validate_rule_reasons(uf_err *err, uf_rows *out);

/* ======================================================================
 * 表の検査（validate.table.*）
 * ====================================================================== */

/* 検査の定義で表を検査して、誤りの一覧 行|列|番号|理由|値 を返す。options は header・trim・nulls・all・max_errors */
int uf_validate_table_check(uf_err *err, const uf_rows *table, const uf_rows *rules, const char *options, uf_rows *out);
/* 誤りの一覧を理由ごとに数える 番号|理由|件数 */
int uf_validate_table_summary(uf_err *err, const uf_rows *errors, uf_rows *out);
/* キーの重複 行|最初の行|キー…。keys は列番号の文字列の一覧 */
int uf_validate_table_find_duplicates(uf_err *err, const uf_rows *table, char *const *keys, size_t nkeys, const char *options, uf_rows *out);
/* 参照（コードが別の表にあるか）。無い行を番号 191 で */
int uf_validate_table_check_ref(uf_err *err, const uf_rows *table, char *const *cols, size_t ncols, const uf_rows *ref,
                                char *const *refcols, size_t nrefcols, const char *options, uf_rows *out);
/* 行の中の列の間（le・lt・eq・ne・sumeq・prodeq・reqif・reqany） */
int uf_validate_table_check_rows(uf_err *err, const uf_rows *table, const uf_rows *rules, const char *options, uf_rows *out);
/* 合計が明細の和と合うか */
int uf_validate_table_check_sum(uf_err *err, const uf_rows *detail, const uf_rows *totals, const char *spec, uf_rows *out);

/* ======================================================================
 * 内部の部品（validate の中で使う。throwing 形式ではないもの）
 * ====================================================================== */

int uf_vd_is_integer(const char *t);
int uf_vd_is_decimal(const char *t, int prec, int scale);        /* prec・scale は検査済みの前提 */
int uf_vd_is_date(uf_ctx *c, const char *t, int mode);            /* mode は検査済みの前提 */
int uf_vd_date_parts(const char *t, char sep);                    /* sep は '-'・'/'・0（区切りなしの 8 桁）。実在の日なら 1 */
int uf_vd_is_time(const char *t, int mode);
int uf_vd_is_year_month(const char *t);
int uf_vd_is_postal(const char *t, int mode);
int uf_vd_is_email(const char *t, int mode);
int uf_vd_is_charset(const char *t, int classes);
typedef struct uf_vd_mask { size_t n; int *cls; unsigned *ch; } uf_vd_mask;   /* cls 1 は種類の文字・0 はそのままの文字 */
uf_vd_mask *uf_vd_mask_parse(uf_ctx *c, const char *mask);        /* 末尾の \ は !INVALID */
int uf_vd_mask_match(uf_ctx *c, const uf_vd_mask *m, const char *t);
const char *uf_vd_reason(int code);                               /* 理由の日本語（知らない番号は ""） */

#ifdef __cplusplus
}
#endif

#endif /* UF_VALIDATE_H */
