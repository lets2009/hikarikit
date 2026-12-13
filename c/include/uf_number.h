/*
 * JP Hikari Kit 番号モジュール（C 版）
 *
 *   個人番号・法人番号・インボイス登録番号・GTIN（JAN）・Luhn の検査 / 入力の正規化 /
 *   電話番号・郵便番号の整形
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。メモリの確保もしない。
 * - 文字列はすべて UTF-8（NUL 終端）。不正な UTF-8 を含む入力は UF_ERR_PARSE
 *   （uf_is_valid_* は戻り値が 1/0 なので 0 になる）。
 * - 出力は呼び出し側のバッファ（out, outsize）に書く。終端の '\0' を含めて入らなければ UF_ERR_BUFFER。
 *   outsize が 1 以上なら、失敗したときも out は必ず '\0' で終わる（空になる）。
 * - NULL の入力は UF_ERR_INVALID（uf_is_valid_* は 0）。
 * - uf_is_valid_* は形式の検査だけを行う（実在する番号かどうかは分からない）。桁数違い・数字以外を
 *   含む入力は 0。空白やハイフンは取り除かないので、必要なら先に uf_number_normalize を通す。
 * - uf_*_check_digit は、検査用数字を除いた部分から検査用数字（0〜9 の整数）を返す。
 *   計算できない入力（桁数違い・数字以外を含む・NULL）は負のエラー番号。
 */
#ifndef UF_NUMBER_H
#define UF_NUMBER_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 検査用数字（チェックデジット） ---------------------------------- */

/* 個人番号（マイナンバー）の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁 */
int uf_mynumber_check_digit(const char *body);
/* 個人番号（12 桁）として正しければ 1 */
int uf_is_valid_mynumber(const char *s);

/* 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。body は基礎番号 12 桁。
 * 法人番号では先頭の 1 桁になる */
int uf_corporate_number_check_digit(const char *body);
/* 法人番号（13 桁）として正しければ 1 */
int uf_is_valid_corporate_number(const char *s);

/* 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しければ 1。T は半角大文字のみ */
int uf_is_valid_invoice_number(const char *s);

/* GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
 * body は検査用数字を除いた 7・11・12・13 桁 */
int uf_gtin_check_digit(const char *body);
/* GTIN（8・12・13・14 桁）として正しければ 1 */
int uf_is_valid_gtin(const char *s);

/* Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上 */
int uf_luhn_check_digit(const char *body);
/* Luhn で正しければ 1（2 桁以上） */
int uf_is_valid_luhn(const char *s);

/* ---- 正規化 ---------------------------------------------------------- */

/* 全角英数（０-９ Ａ-Ｚ ａ-ｚ）を半角にし、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。
 * 戻り値: UF_OK / UF_ERR_PARSE / UF_ERR_BUFFER / UF_ERR_INVALID（in か out が NULL） */
int uf_number_normalize(const char *in, char *out, size_t outsize);

/* ---- 電話番号・郵便番号 ---------------------------------------------- */

/* 電話番号をハイフン区切りにする。
 *  - 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
 *    （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
 *  - 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）。
 *    市外局番の長さは総務省「電気通信番号指定状況」による（c/src/uf_phone_table.c）
 *  - 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
 *  - 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
 * 上のどれにも当たらないものは UF_ERR_INVALID。out は 14 バイトあれば足りる（最長は 090-1234-5678 の 13 文字＋終端）。 */
int uf_format_phone(const char *in, char *out, size_t outsize);

/* 電話番号として整形できれば 1（NULL・不正な UTF-8 は 0） */
int uf_is_valid_phone(const char *in);

/* 郵便番号を 123-4567 の形にする。前後の空白・先頭の 〒・ハイフン類は無視し、全角数字も可。
 * 7 桁でなければ UF_ERR_INVALID（実在するかは確かめない）。out は 9 バイトあれば足りる（100-0001 の 8 文字＋終端）。 */
int uf_format_postal_code(const char *in, char *out, size_t outsize);

#ifdef __cplusplus
}
#endif

#endif /* UF_NUMBER_H */
