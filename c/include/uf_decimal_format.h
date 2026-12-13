/*
 * JP Hikari Kit 10 進数の形式モジュール（C 版）  decimal_format — パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）
 *
 * COBOL・汎用機のデータとの変換。値は 64 ビットの整数で、小数点の位置（V）は持たない。手本は Python 版 python/hikarikit/decimal_format/、
 * 説明書は docs/decimal_format.md、共通の正解表は tests/vectors/decimal_format_*.tsv。依存: bizcore。エラーの作りは uf_bizcore.h の冒頭。
 * バイト列は (const unsigned char *, size_t)。書き出したバイト列は *out（確保。uf_free で解放）と *n。
 * 桁数 digits は 1〜18。signed_ は 0（符号なし）か 1。overflow: 0 入らなければ UF_ERR_RANGE・1 桁数で上位を切り捨てる（バイナリは 2 でバイト数の境界で切る）。
 * 番号（style・positive_sign・endian・table・overflow）の誤りは UF_ERR_INVALID。読めない形は UF_ERR_PARSE。
 */
#ifndef UF_DECIMAL_FORMAT_H
#define UF_DECIMAL_FORMAT_H

#include <stddef.h>

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* パック 10 進。positive_sign: 0 C・1 F。style（読み取り）: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負） */
int uf_decimal_format_packed_encode(uf_err *err, long long value, int digits, int signed_, int positive_sign, int overflow,
                                    unsigned char **out, size_t *n);
int uf_decimal_format_packed_decode(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, long long *out);
int uf_decimal_format_packed_is_valid(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, int *out);

/* ゾーン 10 進。style: 0 EBCDIC・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・3 ASCII の文字の符号（正 { A〜I・負 } J〜R） */
int uf_decimal_format_zoned_encode(uf_err *err, long long value, int digits, int signed_, int style, int positive_sign, int overflow,
                                   unsigned char **out, size_t *n);
int uf_decimal_format_zoned_decode(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, long long *out);
int uf_decimal_format_zoned_is_valid(uf_err *err, const unsigned char *data, size_t n, int style, int signed_, int *out);

/* バイナリ（COMP）。table: 0 は 2-4-8・1 は 1-2-4-8。endian: 0 ビッグ・1 リトル。overflow: 0・1・2（TRUNC(BIN)） */
int uf_decimal_format_binary_size(uf_err *err, int digits, int table, int *out);
int uf_decimal_format_binary_encode(uf_err *err, long long value, int digits, int signed_, int endian, int table, int overflow,
                                    unsigned char **out, size_t *n);
int uf_decimal_format_binary_decode(uf_err *err, const unsigned char *data, size_t n, int digits, int signed_, int endian, int table,
                                    int check, long long *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_DECIMAL_FORMAT_H */
