/*
 * JP Hikari Kit 文字コードモジュールの C 版  encoding — UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表
 *
 * 手本は Python 版 python/hikarikit/encoding/、説明書は 説明書_文字コードモジュール.md、共通の正解表は tests/vectors/encoding_*.tsv。依存: bizcore。
 * C99・標準ライブラリだけ・浮動小数点なし。iconv などは使わない（変換は埋め込んだ表 uf_encoding_table.c だけで行う。表は static const で、
 * 起動時に何も読み込まない。検索は 2 分探索・添字引き）。状態を持たない（スレッド安全）。エラーの作りは uf_bizcore.h の冒頭。
 *
 * 型: 文字列は UTF-8（NUL 終端）。バイト列は (const unsigned char *, size_t)。位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は
 *     「バイトの 0 始まり」。不正な UTF-8 の入力の文字は U+FFFD として扱う。
 * 解放: 確保して返すもの（char **out・unsigned char **out）は uf_free で解放する。失敗したときは何も確保されない（*out は NULL、長さは 0）。
 *     バイト列の答えは長さが 0 でも *out は NULL にならない（1 バイト確保する）。
 * 文字列の答え（decode 系・apply_replace_table）は U+0000 を含みうるので、長さ（*outlen。NULL でもよい）も返す。終端の NUL は常に付く。
 * エラー: 番号（on_error・endian・ccsid）の誤り・変換できない文字・読めないバイトは UF_ERR_INVALID。場所があるものは err->where に書く
 *     （置き換え表の誤りは "map:何番目"（1 始まり）、利用者の表の誤りは "table:何番目"・"table:so"・"table:lead"、変換できない所は
 *     文字の位置・バイトの位置）。置き換え表・変換表の項目が多すぎるのは UF_ERR_RANGE。
 */
#ifndef UF_ENCODING_H
#define UF_ENCODING_H

#include <stddef.h>
#include <stdint.h>

#include "uf_bizcore.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 外字の置き換え表（`U+XXXX=U+YYYY,U+ZZZZ;…`。右が空なら削除。1 回だけ適用する） ---- */
int uf_encoding_convert_apply_replace_table(uf_err *err, const char *s, const char *replace_map, char **out, size_t *outlen);

/* ---- UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可。BOM は付けず、decode でも残す） ---- */
int uf_encoding_utf8_encode(uf_err *err, const char *s, unsigned char **out, size_t *n);
/* 不正な並びは INVALID@その先頭のバイト位置 */
int uf_encoding_utf8_decode(uf_err *err, const unsigned char *data, size_t n, char **out, size_t *outlen);
int uf_encoding_utf8_is_valid(uf_err *err, const unsigned char *data, size_t n, int *out);

/* ---- UTF-16。endian: 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定して取り除く） ---- */
int uf_encoding_utf16_encode(uf_err *err, const char *s, int endian, int bom, unsigned char **out, size_t *n);
int uf_encoding_utf16_decode(uf_err *err, const unsigned char *data, size_t n, int endian, char **out, size_t *outlen);

/* ---- BOM ---- */
/* utf8・utf16le・utf16be・utf32le・utf32be・none（確保した文字列） */
int uf_encoding_bom_detect(uf_err *err, const unsigned char *data, size_t n, char **out);
/* 先頭の BOM を取り除いたバイト列（確保。無ければそのまま写す） */
int uf_encoding_bom_strip(uf_err *err, const unsigned char *data, size_t n, unsigned char **out, size_t *outn);

/* ---- CP932。encode の on_error: 0 エラー・1 ?・2 〓・3 読み飛ばす。decode の on_error: 0 エラー・1 U+FFFD・2 読み飛ばす ---- */
int uf_encoding_cp932_encode(uf_err *err, const char *s, int on_error, const char *replace_map, unsigned char **out, size_t *n);
int uf_encoding_cp932_find_unconvertible(uf_err *err, const char *s, const char *replace_map, long long *out);
int uf_encoding_cp932_decode(uf_err *err, const unsigned char *data, size_t n, int on_error, char **out, size_t *outlen);

/* ---- EBCDIC（日本語）。ccsid は 37・290・930・939・1390・1399。on_error: 0 エラー・1 代わりの文字（3F）か U+FFFD・2 読み飛ばす ---- */
int uf_encoding_ebcdic_encode(uf_err *err, const char *s, int ccsid, int on_error, unsigned char **out, size_t *n);
int uf_encoding_ebcdic_decode(uf_err *err, const unsigned char *data, size_t n, int ccsid, int on_error, char **out, size_t *outlen);
int uf_encoding_ebcdic_find_unconvertible(uf_err *err, const char *s, int ccsid, long long *out);
int uf_encoding_ebcdic_is_valid(uf_err *err, const unsigned char *data, size_t n, int ccsid, int *out);

/* ---- 利用者の変換表（`so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1`。|1 は文字→バイトだけ・|3 はバイト→文字だけ） ---- */
int uf_encoding_custom_check_table(uf_err *err, const char *table, long long *out);   /* 変換の項目数（so・si を除く） */
int uf_encoding_custom_encode(uf_err *err, const char *s, const char *table, int on_error, unsigned char **out, size_t *n);
int uf_encoding_custom_decode(uf_err *err, const unsigned char *data, size_t n, const char *table, int on_error, char **out, size_t *outlen);

/* ======================================================================
 * 内部（text_check・fixed が使う CP932 の 1 文字の部品と、表の型。利用者は直接使わない）
 * ====================================================================== */

/* CP932 の 1 文字 → バイト列。表せなければ 0、1 バイトなら 1（out[0]）、2 バイトなら 2（out[0..1]） */
int uf_enc_cp932_char(unsigned cp, unsigned char out[2]);
/* CP932 のバイト数（1 か 2）。表せない文字は 0 */
int uf_enc_cp932_width(unsigned cp);
/* 2 バイトのコード → Unicode（無ければ 0。0 の文字は 2 バイトの表に無い） */
unsigned uf_enc_cp932_dec2(unsigned code);
/* data[i] からの 1 文字を読む。使うバイト数を返す（読めないときは読み飛ばす長さ）。*cp は読めたとき文字、読めないとき 0xFFFFFFFF。i < n */
size_t uf_enc_cp932_decode_at(const unsigned char *data, size_t n, size_t i, unsigned *cp);

#define UF_ENC_NONE 0xFFFFFFFFu
typedef struct { uint32_t a, b; } uf_enc_seq;                  /* 文字の並び（1 文字なら b == UF_ENC_NONE。a == UF_ENC_NONE は「無し」） */
typedef struct { uint32_t code; uf_enc_seq seq; } uf_enc_dent;  /* 復号の表の 1 行（code 順） */
typedef struct { uf_enc_seq key; uint32_t code; } uf_enc_eent;  /* 符号化の表の 1 行（key の順。a・b の順に符号なしで比べる） */
typedef struct {
    int so, si;                          /* シフトのバイト（シフトなしは -1） */
    int stateful, maxseq;
    const uf_enc_seq *sdec;              /* 1 バイトの復号（256 個） */
    const uf_enc_dent *ddec; size_t nddec;
    const uf_enc_eent *senc; size_t nsenc;
    const uf_enc_eent *denc; size_t ndenc;
    const unsigned char *leads;          /* 先頭のバイトの印（256 個。NULL は無し。シフトなしの表だけで使う） */
} uf_enc_codec;
extern const uf_enc_codec uf_enc_ccsid[6];   /* 37・290・930・939・1390・1399（uf_encoding_table.c） */

typedef struct { uint16_t code, uni, n; } uf_enc_cp932_range;   /* 2 バイトのコードの連続（code から n 個が uni から n 個に当たる） */
typedef struct { uint16_t uni, code; } uf_enc_cp932_ent;
extern const uf_enc_cp932_range uf_enc_cp932_ranges[];
extern const size_t uf_enc_cp932_nranges;
extern const uf_enc_cp932_ent uf_enc_cp932_enc[];
extern const size_t uf_enc_cp932_nenc;

#ifdef __cplusplus
}
#endif

#endif /* UF_ENCODING_H */
