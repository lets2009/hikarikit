/*
 * JP Hikari Kit 文字の検査・整えモジュールの C 版  text_check — 文字の検査（Kind）と文字の整え（Clean）
 *
 * 手本は Python 版 python/hikarikit/text_check/、説明書は docs/text-check.md、共通の正解表は tests/vectors/text_check_*.tsv。
 * 依存: bizcore・encoding（CP932 の表。検査の 3 関数だけ）。エラーの作りは uf_bizcore.h の冒頭。C99・標準ライブラリだけ・浮動小数点なし。
 * 状態を持たない（スレッド安全）。言語の文字クラス・地域設定は使わない。
 *
 * 型: 文字列は UTF-8（NUL 終端）。位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）で、無ければ -1（エラーではない）。
 *     is_ 系は空の文字列なら 0。bool の答えは 0 か 1（int *out）。
 * flags・番号（width・style・scope・mode・kind・sep・max_level）の誤りは UF_ERR_INVALID（場所なし）。flags は足し合わせる整数で、決めたビット以外は誤り。
 * 解放: 確保して返す文字列（char **out）は uf_free で解放する。失敗したときは何も確保されない（*out は NULL）。
 */
#ifndef UF_TEXT_CHECK_H
#define UF_TEXT_CHECK_H

#include <stddef.h>

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- Kind（文字の検査） ---- */
/* 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags（0〜3）: 1 空白（全角・半角）も許す・2 中黒（・）も許す */
int uf_text_check_kind_is_zenkaku_kana(uf_err *err, const char *s, int flags, int *out);
/* 全部が半角カタカナ（ｦ〜ﾟ）。flags（0〜7）: 1 半角空白・2 ･・4 ｡ ｢ ｣ ､ */
int uf_text_check_kind_is_hankaku_kana(uf_err *err, const char *s, int flags, int *out);
/* 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags（0〜3）: 1 空白・2 中黒（・） */
int uf_text_check_kind_is_hiragana(uf_err *err, const char *s, int flags, int *out);
/* 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも */
int uf_text_check_kind_is_alnum(uf_err *err, const char *s, int width, int *out);
/* 数字だけ。width は is_alnum と同じ */
int uf_text_check_kind_is_digits(uf_err *err, const char *s, int width, int *out);
/* 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置 */
int uf_text_check_kind_find_platform_dependent(uf_err *err, const char *s, long long *out);
/* 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。1 文字でなければ INVALID */
int uf_text_check_kind_jis_level(uf_err *err, const char *ch, int *out);
/* 全部が JIS X 0208 の字。max_level 1 は第 1 水準まで・2 は第 2 水準まで（ほかは INVALID）。single_byte なら半角（ASCII・半角カナ）も許す */
int uf_text_check_kind_is_jis_x0208(uf_err *err, const char *s, int max_level, int single_byte, int *out);
/* U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置・数 */
int uf_text_check_kind_find_nonbmp(uf_err *err, const char *s, long long *out);
int uf_text_check_kind_count_nonbmp(uf_err *err, const char *s, long long *out);
/* flags（0〜15）の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域 */
int uf_text_check_kind_find_control(uf_err *err, const char *s, int flags, long long *out);
/* 半角数字 3 桁＋4 桁。style 0 `123-4567`・1 `1234567`・2 どちらでも。実在は調べない */
int uf_text_check_kind_is_postal_code(uf_err *err, const char *s, int style, int *out);
/* どちらの形も受けて、hyphen なら `123-4567`、そうでなければ `1234567`。形が違えば INVALID */
int uf_text_check_kind_format_postal_code(uf_err *err, const char *s, int hyphen, char **out);
/* 実務の簡易なメールアドレスの形。legacy のときだけ先頭・末尾のドットと連続ドットを許す */
int uf_text_check_kind_is_email(uf_err *err, const char *s, int legacy, int *out);
/* カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも */
int uf_text_check_kind_is_kana_name(uf_err *err, const char *s, int kind, int sep, int *out);

/* ---- Clean（文字の整え）。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部 ---- */
/* 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ */
int uf_text_check_clean_trim(uf_err *err, const char *s, int scope, int mode, char **out);
/* 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す */
int uf_text_check_clean_squeeze_spaces(uf_err *err, const char *s, int scope, int keep, char **out);
/* CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない */
int uf_text_check_clean_normalize_newline(uf_err *err, const char *s, int style, char **out);
int uf_text_check_clean_has_bom(uf_err *err, const char *s, int *out);       /* 先頭が U+FEFF か */
int uf_text_check_clean_strip_bom(uf_err *err, const char *s, char **out);   /* 先頭の U+FEFF を 1 つだけ取り除く */
int uf_text_check_clean_add_bom(uf_err *err, const char *s, char **out);     /* 先頭が U+FEFF でなければ付ける */
/* find_control と同じ種類の文字を取り除く（flags 0〜15） */
int uf_text_check_clean_remove_control(uf_err *err, const char *s, int flags, char **out);

#ifdef __cplusplus
}
#endif

#endif /* UF_TEXT_CHECK_H */
