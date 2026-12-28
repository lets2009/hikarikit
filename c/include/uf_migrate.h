/*
 * JP Hikari Kit データ移行の変換モジュール（C 版）  migrate
 *
 * 項目の値の変換（空・真偽・数のゆれ・桁数・文字数・文字列の切り出し）と、定義の表による値・列・表の一括変換。
 * 手本は Python 版 python/hikarikit/migrate/、説明書は docs/migrate.md、設計は docs/migrate-design.md、
 * 共通の正解表は tests/vectors/migrate_*.tsv。浮動小数点なし・正規表現なし。
 * 依存: bizcore・dates_calc・dates_text・date（和暦）・nayose・number・text。
 *
 * - 作りの考え方（戻り値・エラーの場所 err・確保して返すものの解放）は uf_bizcore.h の冒頭。
 * - 関数名は関数の id（migrate.value.parse_number）の . を _ にして uf_ を付ける（uf_migrate_value_parse_number）。
 * - 文字列の答えは確保して返す（uf_free で解放）。表（uf_rows）は uf_rows_free、文字列の一覧（uf_row）は uf_row_free（uf_lists.h）で解放する。
 *   失敗したときは何も確保されない（出力は NULL・0 になる）。
 * - 既存の text・nayose・number のエラーは、すべて !INVALID にする（Python 版の lib()）。日付・和暦のエラーは種類をそのまま引き継ぐ。
 * - 範囲: 表の行数 2,000,000・列番号と定義の規則の数 1,000・長さ・幅 1,000,000・小数の桁数の合計 38（超えると !RANGE）。
 *
 * 後半の「内部の部品」の節は、codemap・reconcile_totals・delta・validate が使う（Python 版の migrate/_core.py）。
 * 内部の部品は uf_ctx を持ち回る throwing 形式（エラーは uf_invalid などで投げる）。公開関数の外から使わない。
 */
#ifndef UF_MIGRATE_H
#define UF_MIGRATE_H

#include <stddef.h>

#include "uf_bizcore.h"
#include "uf_text.h"   /* validate が CP932 の検査に使う（validate は migrate 経由で text に依存） */

#ifdef __cplusplus
extern "C" {
#endif

/* ======================================================================
 * 項目の値の変換（migrate.value.*）
 * ====================================================================== */

/* 空のゆれ（空・NULL・nil・n/a・-・--・\N・空白だけ）か */
int uf_migrate_value_is_blank(uf_err *err, const char *t, int *out);
/* 真偽のゆれを真偽にする。*out は 1 真・0 偽・-1 空のゆれ（実行役では !NULL）。それ以外は !INVALID */
int uf_migrate_value_parse_bool(uf_err *err, const char *t, int *out);
/* 数のゆれを小数の文字列にする。mode 0 そのまま・1 整数だけ・2 小数点以下の末尾の 0 を落とす。読めなければ !PARSE・38 桁超は !RANGE */
int uf_migrate_value_parse_number(uf_err *err, const char *t, int mode, char **out);
/* 小数点以下の桁数 scale（0〜18）にそろえる。mode 0〜3（切り捨て・四捨五入・切り上げ・銀行型） */
int uf_migrate_value_set_scale(uf_err *err, const char *t, int scale, int mode, char **out);
/* DECIMAL(prec, scale) に収める。整数部があふれたら !RANGE */
int uf_migrate_value_fit_decimal(uf_err *err, const char *t, int prec, int scale, int mode, char **out);
/* 整数の型（bits は 8・16・32・64）に収まるか確かめる。収まらなければ !RANGE */
int uf_migrate_value_fit_int(uf_err *err, const char *t, int bits, int is_signed, char **out);
/* 長さ。unit 0 文字数・1 CP932 のバイト数（表せない文字は !INVALID）・2 UTF-8 のバイト数 */
int uf_migrate_value_length(uf_err *err, const char *t, int unit, int *out);
/* 上限 mx に切る（mode 0。文字の途中では切らない）か、超えたら !RANGE（mode 1） */
int uf_migrate_value_fit_text(uf_err *err, const char *t, int mx, int unit, int mode, char **out);
/* 幅 w まで fill（1 文字）で詰める。side 0 左に詰める・1 右に詰める */
int uf_migrate_value_pad(uf_err *err, const char *t, int w, const char *fill, int side, char **out);
/* 1 始まり・文字単位の切り出し */
int uf_migrate_value_substr(uf_err *err, const char *t, int start, int len, char **out);
/* 区切り文字で分けて idx 番目（1 始まり。無ければ空） */
int uf_migrate_value_split_part(uf_err *err, const char *t, const char *delim, int idx, char **out);

/* ======================================================================
 * 定義の表による一括変換（migrate.convert.*）
 * ====================================================================== */

/* 値を 1 つ、名前で選んだ変換にかける。params は引数の一覧（np 個） */
int uf_migrate_convert_value(uf_err *err, const char *text, const char *kind, char *const *params, size_t np, char **out);
/* 変換の種類の一覧（名前の昇順。uf_row_free で解放） */
int uf_migrate_convert_kinds(uf_err *err, uf_row *out);
/* 定義の表 新しい列|元の列|種類|引数… で表を一括変換する。options は header・on_error */
int uf_migrate_convert_apply(uf_err *err, const uf_rows *table, const uf_rows *defs, const char *options, uf_rows *out);
int uf_migrate_convert_apply_column(uf_err *err, const uf_rows *table, int col, const char *kind, char *const *params, size_t np,
                                    const char *options, uf_rows *out);
/* 定義の誤りを調べる（規則の数を返す。誤りは !INVALID@defs:何番目） */
int uf_migrate_convert_check_defs(uf_err *err, const uf_rows *defs, int ncols, int *out);
/* 誤りになったセルの一覧 行|規則番号|名前|エラー|元の値 */
int uf_migrate_convert_errors(uf_err *err, const uf_rows *table, const uf_rows *defs, const char *options, uf_rows *out);
/* 桁あふれ・文字数あふれのセル 行|列|種類|実際|上限 */
int uf_migrate_convert_find_overflow(uf_err *err, const uf_rows *table, const uf_rows *limits, const char *options, uf_rows *out);

/* ======================================================================
 * 内部の部品（codemap・reconcile_totals・delta・validate が使う。Python 版 migrate/_core.py）
 * ====================================================================== */

#define UF_MG_MAX_ROWS 2000000       /* 表の行数 */
#define UF_MG_MAX_COLS 1000          /* 列番号・定義の規則の数 */
#define UF_MG_MAX_LEN 1000000        /* 長さ・幅・桁位置の引数 */
#define UF_MG_MAX_DIGITS 38          /* 小数の桁数の合計 */
#define UF_MG_MAX_SCALE_SUM 9        /* 合計の小数点以下の桁数 */
#define UF_MG_MAX_LIST 1000000       /* 一覧の要素数 */

/* ---- エラーを受ける（Python の try / except CATCH） ---- */
typedef struct uf_mg_caught {
    int kind;           /* 投げられたエラーの種類（UF_ERR_RANGE・INVALID・PARSE・PROTOCOL）。無ければ 0 */
    const char *code;   /* 実行役の書き方（"!INVALID@場所" など。一時メモリ。呼び出し元の文脈が生きている間だけ有効） */
    const char *num;    /* 投げられたエラーの番号（"HK-…"。静的な文字列）。無ければ NULL */
} uf_mg_caught;
typedef void (*uf_mg_fn)(uf_ctx *c, void *arg);
/* fn(c, arg) を呼び、投げられたエラーを受け止める。成功は 0、投げられたら種類（負）を返し、out（NULL でもよい）に書く。
 * 受け止める間に uf_xalloc などの「呼び出し側へ返すもの」を作らない。メモリ不足（NOMEM）は受けずに投げ直す。 */
int uf_mg_try(uf_ctx *c, uf_mg_fn fn, void *arg, uf_mg_caught *out);
/* 表の where 番目（行:列）で起きたエラーを場所つきで投げ直す（Python の at）。RANGE は場所なし、PARSE・INVALID は !INVALID@where */
UF_NORETURN void uf_mg_at(uf_ctx *c, int kind, const char *where);

/* ---- 表・セル ---- */
const char *uf_mg_cell(const uf_row *row, size_t col);      /* 1 始まりの列番号のセル。行が短ければ "" */
size_t uf_mg_width(const uf_rows *t);                        /* 行の列の数の最大 */
void uf_mg_check_table(uf_ctx *c, const uf_rows *t);         /* 行数が UF_MG_MAX_ROWS を超えたら !RANGE */
int uf_mg_need_col(uf_ctx *c, long long col);                /* 列番号の確かめ（1 未満は !INVALID・1000 超は !RANGE）。col を返す */
typedef struct uf_mg_drow { size_t n; const uf_row *row; } uf_mg_drow;   /* n は 1 始まりの行番号 */
/* 見出し（header なら 1 行目）を除いた行（check_table を先に行う）。*cnt に件数 */
uf_mg_drow *uf_mg_data_rows(uf_ctx *c, const uf_rows *t, int header, size_t *cnt);

/* ---- 文字 ---- */
const char *uf_mg_strip(uf_ctx *c, const char *s);           /* 前後の空白（半角空白・タブ・CR・LF・全角空白）を取る。一時メモリ */
int uf_mg_is_ws(const char *s);                              /* strip(s) == "" */
char *uf_mg_ascii_lower(uf_ctx *c, const char *s);           /* 英大文字だけを小文字に */
/* 照合のためのキーのゆれの吸収。flags: 1 前後の空白・2 全角の英数記号を半角に・4 英大→小（2 → 1 → 4 の順） */
const char *uf_mg_fold_key(uf_ctx *c, const char *s, int flags);

/* ---- オプション（spec）・列番号 ---- */
long long uf_mg_opt_int(uf_ctx *c, const uf_spec *sp, const char *name, long long lo, long long hi, long long def);
/* "1,3,5" の列番号の並び（1〜1000・重なりなし）。個数が maxn を超える・形の誤りは !INVALID@where。*n に個数。一時メモリ */
int *uf_mg_parse_cols(uf_ctx *c, const char *v, const char *where, size_t maxn, size_t *n);
/* spec の名前の列番号の並び。無ければ NULL（*n は 0） */
int *uf_mg_opt_cols(uf_ctx *c, const uf_spec *sp, const char *name, size_t maxn, size_t *n);

/* ---- 10 進数（整数 × 10^-s） ---- */
typedef struct uf_mg_dec { uf_big *v; int s; } uf_mg_dec;
/* 数のゆれを読む。mode 0 そのまま・1 整数だけ・2 小数点以下の末尾の 0 を落とす。読めないと !PARSE、桁が 38 を超えると !RANGE */
uf_mg_dec uf_mg_read_number(uf_ctx *c, const char *text, int mode);
/* 読めたら 0、読めなければ投げられた種類（負）。code に実行役の書き方 */
int uf_mg_try_read_number(uf_ctx *c, const char *text, int mode, uf_mg_dec *out, uf_mg_caught *caught);
char *uf_mg_fmt_dec(uf_ctx *c, const uf_big *v, int scale);                      /* 桁数どおりの小数の文字列 */
uf_big *uf_mg_rescale(uf_ctx *c, const uf_big *v, int s, int to, int mode);      /* 桁数 s の整数 v を桁数 to に（減らすときは端数処理 mode 0〜4） */
size_t uf_mg_ndigits(uf_ctx *c, const uf_big *v);                                /* 絶対値の桁数（0 は 1 桁） */
int uf_mg_dec_cmp(uf_ctx *c, uf_mg_dec a, uf_mg_dec b);                          /* -1・0・1 */
/* 合計。桁数は最大にそろえる（9 を超えると !RANGE）。check なら合計が ±(2^63−1) に入らないとき !RANGE。*scale に桁数 */
uf_big *uf_mg_sum_scaled(uf_ctx *c, const uf_mg_dec *vals, size_t n, int check, int *scale);

/* ---- 空・真偽のゆれ ---- */
int uf_mg_is_blank(uf_ctx *c, const char *text);
int uf_mg_parse_bool(uf_ctx *c, const char *text);       /* 1 真・0 偽・-1 空のゆれ。それ以外は !INVALID */
/* 1 文字（コードポイント）の長さ。unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数。CP932 で表せない文字は !INVALID */
int uf_mg_char_len(uf_ctx *c, unsigned cp, int unit);
size_t uf_mg_text_length(uf_ctx *c, const char *s, int unit);

/* ---- 値の変換の部品（convert の種類から使う。throwing 形式。答えは一時メモリ） ---- */
void uf_mgv_need_mode4(uf_ctx *c, long long m);
char *uf_mgv_parse_number(uf_ctx *c, const char *t, int mode);
char *uf_mgv_set_scale(uf_ctx *c, const char *t, int scale, int mode);
char *uf_mgv_fit_decimal(uf_ctx *c, const char *t, int prec, int scale, int mode);
char *uf_mgv_fit_int(uf_ctx *c, const char *t, int bits, int is_signed);
int uf_mgv_length(uf_ctx *c, const char *t, int unit);
char *uf_mgv_fit_text(uf_ctx *c, const char *t, int mx, int unit, int mode);
char *uf_mgv_pad(uf_ctx *c, const char *t, int w, const char *fill, int side);
char *uf_mgv_substr(uf_ctx *c, const char *t, int start, int len);
char *uf_mgv_split_part(uf_ctx *c, const char *t, const char *delim, int idx);

#ifdef __cplusplus
}
#endif

#endif /* UF_MIGRATE_H */
