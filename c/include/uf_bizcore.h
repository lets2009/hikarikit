/*
 * JP Hikari Kit 業務計算の共通部品（C 版）  bizcore  — 内部のモジュール（利用者が直接呼ぶ関数は無い）
 *
 * 拡充の新しいモジュール（time・kintai・allocate・chihouzei など）が共有する部品。手本は Python 版 python/hikarikit/bizcore/、
 * 説明書は docs/bizcore.md。C99・標準ライブラリだけ・浮動小数点なし。
 *
 * ---- 作りの考え方（拡充のモジュール共通の流儀） ----
 * 1. 公開の関数は int を返す。成功は UF_OK(0)、失敗は負のエラー番号（uf_common.h: RANGE・INVALID・PARSE・PROTOCOL・NOMEM）。
 *    エラーの「場所」（!INVALID@場所 の場所）は、第 1 引数の uf_err *err（NULL でもよい）に書く。場所が無いエラーは err->where が NULL。
 *    場所が空文字のとき（!INVALID@）は where が ""（NULL と区別する）。場所は確保されるので uf_err_free で解放する。
 * 2. 関数の中身は「文脈 uf_ctx」を持ち回る。文脈は (a) 一時メモリの領域（arena。関数が終わるとまとめて解放）、
 *    (b) エラーを投げる仕組み（setjmp / longjmp。深い呼び出しからでも uf_invalid などで一気に抜けられる）を持つ。
 *    公開の関数は次の型で書く:
 *
 *        int uf_xxx_foo(uf_err *err, ...入力..., ...出力...)
 *        {
 *            UF_BEGIN(c, err);                   // 文脈 c を作る。投げられたら、ここで後始末して負の値を返す
 *            ...                                 // 一時メモリは uf_alloc(c, n)。エラーは uf_invalid(c, "場所") などで投げる
 *            *out = uf_xstrdup(c, text);         // 呼び出し側へ返すものは uf_x...（malloc。失敗・後続のエラーなら自動で解放）
 *            return UF_END(c, err);              // 成功。一時メモリを解放して UF_OK
 *        }
 *
 *    UF_BEGIN は関数の先頭（宣言のあと）に 1 回だけ。出力の引数は UF_BEGIN より前に書き換えない。
 *    setjmp のあとで値を変える局所変数は volatile にする（出力は引数のポインタ先に書くので不要）。
 * 3. 返すものの流儀: 短い文字列（上限が決まっているもの）は呼び出し側のバッファ（buf, size。入らなければ UF_ERR_BUFFER）、
 *    長さが決まらない文字列・一覧・表は確保して返す（uf_xalloc・uf_xstrdup・uf_rows_out など）。
 *    確保して返したものは、文字列は uf_free、表は uf_rows_free、そのモジュールの一覧は各ヘッダーの解放の関数で解放する。
 *    失敗したときは何も確保されない（出力は NULL・0 になる）。
 * 4. ほかの拡充のモジュールの公開関数を中から呼ぶときは  uf_chk(c, uf_other(uf_cerr(c), ...))  と書く（エラーの種類と場所を引き継いで投げ直す）。
 *    日付モジュール（uf_dates_calc.h など。err を持たない）は  uf_chk(c, uf_calc_xxx(...))  でよい。
 *    公開関数が確保して返したものは uf_adopt(c, p) で文脈に預けると、あとでエラーになっても解放される。
 */
#ifndef UF_BIZCORE_H
#define UF_BIZCORE_H

#include <setjmp.h>
#include <stddef.h>
#include <stdint.h>

#include "uf_common.h"
#include "uf_error.h"

#ifdef __cplusplus
extern "C" {
#endif

#if defined(__GNUC__) || defined(__clang__)
#define UF_NORETURN __attribute__((noreturn))
#define UF_PRINTF(a, b) __attribute__((format(printf, a, b)))
#else
#define UF_NORETURN
#define UF_PRINTF(a, b)
#endif

/* ======================================================================
 * エラー
 * ====================================================================== */

typedef struct uf_err {
    int kind;       /* UF_OK・UF_ERR_RANGE・UF_ERR_INVALID・UF_ERR_PARSE・UF_ERR_PROTOCOL・UF_ERR_NOMEM */
    char *where;    /* 場所（確保した文字列。無ければ NULL。"" と NULL は別） */
    char msg[192];   /* 人が読むメッセージ（日本語。実行役の 3 つ目の欄） */
    const char *code; /* 理由ごとの番号（"HK-CSV-0001" など。定数の文字列を指す。解放しない。無ければ NULL）。失敗して返るとき uf_last_error_code() でも取れる */
} uf_err;

void uf_err_init(uf_err *e);      /* 空にする（確保済みの場所があれば解放しない。初期化のとき用。memset 0 でもよい） */
void uf_err_free(uf_err *e);      /* 場所を解放して空にする（NULL でも可） */
/* 実行役の書き方（"!RANGE"・"!INVALID"・"!INVALID@場所"・"!PARSE"・"!PROTOCOL"）。確保して返す（uf_free） */
char *uf_err_code(const uf_err *e);

/* ======================================================================
 * 文脈（一時メモリ + エラーを投げる仕組み）
 * ====================================================================== */

typedef struct uf_blk uf_blk;
typedef struct uf_xnode uf_xnode;

typedef struct uf_ctx {
    jmp_buf jb;
    uf_blk *blocks;       /* 一時メモリの塊（新しい順） */
    uf_xnode *xs;         /* 呼び出し側へ返すものの一覧（失敗したら解放する） */
    uf_err scratch;       /* uf_cerr / uf_chk が使う */
    uf_err pending;       /* 投げられたエラー */
} uf_ctx;

typedef struct uf_mark { uf_blk *blk; size_t used; } uf_mark;

void uf_ctx_init(uf_ctx *c);
/* 失敗の後始末: 一時メモリと x 系のものを解放し、err に種類・場所を書いて種類（負）を返す */
int uf_ctx_fail(uf_ctx *c, uf_err *err);
/* 成功の後始末: 一時メモリを解放し（x 系のものは残す）、err を空にして UF_OK を返す */
int uf_ctx_done(uf_ctx *c, uf_err *err);

#define UF_BEGIN(c, err)                                                  \
    uf_ctx c;                                                             \
    uf_ctx_init(&c);                                                      \
    if (setjmp(c.jb) != 0) return uf_ctx_fail(&c, (err))
#define UF_END(c, err) uf_ctx_done(&(c), (err))

/* 一時メモリ（関数が終わるとまとめて解放。0 で埋めて返す。足りなければ NOMEM を投げる） */
void *uf_alloc(uf_ctx *c, size_t n);
char *uf_strdup(uf_ctx *c, const char *s);
char *uf_strndup(uf_ctx *c, const char *s, size_t n);
char *uf_sprintf(uf_ctx *c, const char *fmt, ...) UF_PRINTF(2, 3);
/* 繰り返しの中で一時メモリを使い回す: 印を付け、戻す（印より後の確保をまとめて解放。戻したあとは中身を使わない） */
uf_mark uf_ctx_mark(uf_ctx *c);
void uf_ctx_release(uf_ctx *c, uf_mark m);

/* 呼び出し側へ返すもの（malloc。uf_free で解放する）。投げられたら自動で解放される */
void *uf_xalloc(uf_ctx *c, size_t n);             /* 0 で埋める */
char *uf_xstrdup(uf_ctx *c, const char *s);
char *uf_xstrndup(uf_ctx *c, const char *s, size_t n);
void *uf_adopt(uf_ctx *c, void *p);               /* 別の関数が malloc して返したものを預ける（p を返す） */
void uf_free(void *p);

/* エラーを投げる（戻らない）。where は NULL なら場所なし */
UF_NORETURN void uf_throw(uf_ctx *c, int kind, const char *where, const char *msg);
UF_NORETURN void uf_range(uf_ctx *c);                                  /* !RANGE（場所は付けない） */
UF_NORETURN void uf_range_msg(uf_ctx *c, const char *msg);
UF_NORETURN void uf_invalid(uf_ctx *c, const char *where);             /* !INVALID / !INVALID@where */
UF_NORETURN void uf_invalid_msg(uf_ctx *c, const char *where, const char *msg);
UF_NORETURN void uf_invalidf(uf_ctx *c, const char *msg, const char *where_fmt, ...) UF_PRINTF(3, 4);
UF_NORETURN void uf_parse_err(uf_ctx *c, const char *msg);             /* !PARSE */
UF_NORETURN void uf_shape(uf_ctx *c, const char *msg);                 /* !PROTOCOL（表の列の数の誤り） */

/* 理由ごとの番号を付けて投げる（uf_error.h・include/uf_<分野>_errors.h の定数 UF_<分野>_E_<名前>）。上の関数の第 2 引数に番号を足した形。
 * 番号は消えない文字列（定数）だけを渡す。製品のエラーはすべてこちらで投げる（番号の無い上の関数は、メモリ不足と !PROTOCOL だけ） */
UF_NORETURN void uf_throw_code(uf_ctx *c, const char *code, int kind, const char *where, const char *msg);
UF_NORETURN void uf_range_code(uf_ctx *c, const char *code);
UF_NORETURN void uf_range_msg_code(uf_ctx *c, const char *code, const char *msg);
UF_NORETURN void uf_invalid_code(uf_ctx *c, const char *code, const char *where);
UF_NORETURN void uf_invalid_msg_code(uf_ctx *c, const char *code, const char *where, const char *msg);
UF_NORETURN void uf_invalidf_code(uf_ctx *c, const char *code, const char *msg, const char *where_fmt, ...) UF_PRINTF(4, 5);
UF_NORETURN void uf_parse_code(uf_ctx *c, const char *code, const char *msg);

/* ほかの公開関数の結果を引き継ぐ: uf_chk(c, uf_other(uf_cerr(c), ...))。rc が負なら同じ種類・場所で投げ直す。UF_ERR_BUFFER は INVALID 扱い */
uf_err *uf_cerr(uf_ctx *c);
void uf_chk(uf_ctx *c, int rc);

/* ======================================================================
 * 多倍長の整数（符号つき・任意の長さ。32 ビットずつの配列）。値は一時メモリに作る（不変として扱う）
 * ====================================================================== */

typedef struct uf_big { int neg; size_t n; uint32_t *d; } uf_big;   /* 絶対値は d[0..n)（下位が先）。0 は n=0・neg=0 */

uf_big *uf_big_from_ll(uf_ctx *c, long long v);
uf_big *uf_big_from_ull(uf_ctx *c, unsigned long long v);
/* ASCII の 10 進の数字 n 個（符号なし。数字以外が無い前提） */
uf_big *uf_big_from_digits(uf_ctx *c, const char *digits, size_t n);
uf_big *uf_big_pow10(uf_ctx *c, unsigned k);
uf_big *uf_big_neg(uf_ctx *c, const uf_big *a);
uf_big *uf_big_abs(uf_ctx *c, const uf_big *a);
uf_big *uf_big_add(uf_ctx *c, const uf_big *a, const uf_big *b);
uf_big *uf_big_sub(uf_ctx *c, const uf_big *a, const uf_big *b);
uf_big *uf_big_mul(uf_ctx *c, const uf_big *a, const uf_big *b);
uf_big *uf_big_mul_ll(uf_ctx *c, const uf_big *a, long long b);
/* 割る。b が 0 なら INVALID を投げる。trunc は 0 の方へ切り捨て（余りは a と同じ符号）、floor は床（余りは b と同じ符号） */
void uf_big_divmod_trunc(uf_ctx *c, const uf_big *a, const uf_big *b, uf_big **q, uf_big **r);
void uf_big_divmod_floor(uf_ctx *c, const uf_big *a, const uf_big *b, uf_big **q, uf_big **r);
uf_big *uf_big_div_trunc(uf_ctx *c, const uf_big *a, const uf_big *b);
uf_big *uf_big_div_floor(uf_ctx *c, const uf_big *a, const uf_big *b);
int uf_big_cmp(const uf_big *a, const uf_big *b);        /* -1・0・1 */
int uf_big_cmp_ll(const uf_big *a, long long b);
int uf_big_sign(const uf_big *a);                        /* -1・0・1 */
/* |a| が 2^63−1 以下か（−2^63 は使わない） */
int uf_big_fits_ll(const uf_big *a);
/* long long にする。|a| が 2^63−1 を超えたら !RANGE を投げる */
long long uf_big_to_ll(uf_ctx *c, const uf_big *a);
/* |a| が limit 以下なら long long にする。超えたら !RANGE */
/* 10 進の文字列（負は先頭に -）。一時メモリ */
char *uf_big_to_str(uf_ctx *c, const uf_big *a);
/* n ÷ d（d > 0）を端数処理した整数（0 を中心に対称。mode 0〜4。mode の誤りは INVALID） */
uf_big *uf_big_round_div(uf_ctx *c, const uf_big *n, const uf_big *d, int mode);
/* 平方根の整数部（n < 0 は INVALID） */
uf_big *uf_big_isqrt(uf_ctx *c, const uf_big *n);
size_t uf_big_bitlen(const uf_big *a);

/* ======================================================================
 * 整数の部品（docs/boundary-rules.md §2・§3）
 * ====================================================================== */

#define UF_I64_MAX 9223372036854775807LL
#define UF_I32_MAX 2147483647LL

/* 端数処理の番号（どのモジュールも同じ。uf_money.h の UF_ROUND_* と値は同じだが名前は別） */
enum { UF_RM_DOWN = 0, UF_RM_HALF_UP = 1, UF_RM_UP = 2, UF_RM_HALF_EVEN = 3, UF_RM_HALF_DOWN = 4 };

int uf_is_ascii_digits(const char *s);                   /* 空でなく ASCII の 0〜9 だけ */
long long uf_check_i64(uf_ctx *c, long long x);          /* −2^63 なら !RANGE（x を返す。|x| の検査は uf_big_to_ll 側） */
/* long の引数の −2^63 は !INVALID（実行役がまとめて判定するので、製品の関数では通常使わない） */
void uf_check_long_arg(uf_ctx *c, long long x);
/* 端数処理の番号が 0〜3（allow_half_down なら 0〜4）でなければ !INVALID（場所なし） */
int uf_check_round_mode(uf_ctx *c, long long mode, int allow_half_down);
/* n ÷ d（d > 0）。負の n は絶対値で処理して符号を戻す。mode の誤り・d <= 0 は INVALID。答えが入らなければ !RANGE */
long long uf_bz_round_div(uf_ctx *c, long long n, long long d, int mode);
/* a × b ÷ c（c > 0）を端数処理。途中の積は 64 ビットを超えてよく、答えが ±(2^63−1)（limit 以下）に入れば返す。入らなければ !RANGE */
long long uf_muldiv(uf_ctx *c, long long a, long long b, long long cc, int mode);
long long uf_muldiv_limit(uf_ctx *c, long long a, long long b, long long cc, int mode, long long limit);
/* 答えが入らないときの番号を呼ぶ側が決める版（over_code） */
long long uf_muldiv_limit_code(uf_ctx *c, long long a, long long b, long long cc, int mode, long long limit, const char *over_code);
unsigned long long uf_isqrt_ull(unsigned long long n);  /* 平方根の整数部 */
long long uf_pow10(uf_ctx *c, int k);                    /* 10^k（k は 0〜18。外は !RANGE） */
long long uf_floor_div(long long a, long long b);        /* 床の商（b != 0） */
long long uf_floor_mod(long long a, long long b);        /* 床の余り（b と同じ符号） */

#define UF_NOLIM_LO (-9223372036854775807LL - 1)   /* uf_parse_int の lo・hi に「制限なし」を渡す印 */
#define UF_NOLIM_HI 9223372036854775807LL
/* 文字列の中の整数（spec・表の欄など）。形は -?[0-9]+（ASCII だけ。+・空白・全角は不可）で 18 桁まで。
 * 形の誤り・18 桁超・lo 未満は !INVALID@where（where が NULL なら場所なし）。hi を超えたら !INVALID@where（range_is_error なら !RANGE） */
long long uf_parse_int(uf_ctx *c, const char *s, long long lo, long long hi, const char *where, int range_is_error);

/* ======================================================================
 * 小数（10^scale 倍の整数で持つ）
 * ====================================================================== */

/* -?[0-9]+(\.[0-9]+)? の形か。分けて返す（ip・fp は s の中の位置と長さ。fp が無ければ fp_n=0・has_dot=0）。形が違えば 0 */
int uf_split_decimal(const char *s, int *neg, const char **ip, size_t *ip_n, const char **fp, size_t *fp_n);
/* 小数の文字列 → 符号つきの整数と小数点以下の桁数（-1.50 → -150, 2）。形の誤りは !INVALID@where */
uf_big *uf_parse_decimal_parts(uf_ctx *c, const char *s, const char *where, int *scale);
/* 10^scale 倍の整数にする。形の誤り・負（allow_neg でないとき）・小数点以下が scale 桁を超える・整数部（先頭の 0 を除く）が
 * max_int_digits 桁（0 以下なら見ない）を超える・値が ±(2^63−1) に入らないときは !INVALID@where */
long long uf_parse_decimal(uf_ctx *c, const char *s, int scale, int allow_neg, const char *where, int max_int_digits);
/* すぐあとで上限と比べる値の読み取り。負は受けない。long long に入らない値は LLONG_MAX にして返す（呼ぶ側の「範囲の外」のエラーにするため） */
long long uf_parse_decimal_sat(uf_ctx *c, const char *s, int scale, const char *where);
/* v（10^scale 倍の整数）を小数の文字列にする。trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号なし。一時メモリ */
char *uf_format_decimal(uf_ctx *c, long long v, int scale, int trim);
char *uf_format_decimal_big(uf_ctx *c, const uf_big *v, int scale, int trim);

/* ======================================================================
 * spec（名前=値;名前=値）
 * ====================================================================== */

typedef struct uf_spec { size_t n; char **names; char **values; } uf_spec;   /* 書いた順 */

/* allowed・required は NULL で終わる文字列の並び（required は NULL でもよい）。where は書き方の誤りの場所（既定 "spec"。NULL で "spec"） */
uf_spec *uf_spec_parse(uf_ctx *c, const char *text, const char *const *allowed, const char *const *required, const char *where);
const char *uf_spec_get(const uf_spec *sp, const char *name);   /* 無ければ NULL */
int uf_spec_has(const uf_spec *sp, const char *name);

typedef struct uf_int_opt {
    int has_lo, has_hi, has_def, range_is_error;
    long long lo, hi, def;
} uf_int_opt;
/* spec の整数。無ければ既定値（has_def が 0 なら !INVALID@名前）。形・範囲の誤りは !INVALID@名前（range_is_error なら hi 超過だけ !RANGE）。
 * 使い方: uf_spec_int(c, sp, "n", &(uf_int_opt){.has_lo = 1, .lo = 0, .has_def = 1, .def = 5}) */
long long uf_spec_int(uf_ctx *c, const uf_spec *sp, const char *name, const uf_int_opt *o);
/* spec の小数。無ければ def（has_def が 0 なら !INVALID@名前）。形の誤り・桁の超過は !INVALID@名前 */
long long uf_spec_decimal(uf_ctx *c, const uf_spec *sp, const char *name, int scale, int allow_neg, int has_def, long long def,
                          int max_int_digits);

/* ======================================================================
 * 表（行 × 文字列の列）
 * ====================================================================== */

/* 入力の表（実行役の rn_table と同じ並び。呼び出し側が持つ）と、出力の表（uf_rows_out で作る。uf_rows_free で解放）に共通 */
typedef struct uf_row { char **cells; size_t n; } uf_row;
typedef struct uf_rows { uf_row *rows; size_t n; } uf_rows;

void uf_rows_free(uf_rows *t);   /* 出力の表を解放して空にする（NULL・空でも可） */
/* 各行の列の数が ncols でなければ !PROTOCOL（行を上から順に） */
void uf_need_columns(uf_ctx *c, const uf_rows *t, size_t ncols);
/* 件数が limit を超えたら !RANGE */

/* 表を組み立てる（一時メモリ上。行の列は 1 行ずつ足す）。最後に uf_rows_out で呼び出し側へ返す形（確保）にする */
typedef struct uf_tb { uf_row *rows; size_t n, cap; } uf_tb;
void uf_tb_init(uf_tb *t);
/* 1 行足す。cells は uf_alloc で作った char* の配列（文字列も一時メモリ）。n は列の数 */
void uf_tb_add(uf_ctx *c, uf_tb *t, char **cells, size_t n);
/* 文字列をそのまま 1 行にする（可変長引数の最後は NULL）: uf_tb_addv(c, &t, "a", "b", NULL)。文字列は写す */
void uf_tb_addv(uf_ctx *c, uf_tb *t, ...);
/* 出力の表（malloc。uf_rows_free で解放）にする。投げられたら解放される */
void uf_rows_out(uf_ctx *c, const uf_tb *t, uf_rows *out);

/* ======================================================================
 * 文字
 * ====================================================================== */

/* 全角の英数字・記号（U+FF01〜U+FF5E）を半角に、全角の空白（U+3000）を空白に（NFKC は使わない）。UTF-8。一時メモリ */
char *uf_fullwidth_to_half(uf_ctx *c, const char *s);
/* UTF-8 → コードポイントの並び（一時メモリ）。不正なバイトは 1 バイトごとに U+FFFD */
size_t uf_utf8_decode(uf_ctx *c, const char *s, unsigned **cps);
size_t uf_utf8_decode_n(uf_ctx *c, const char *s, size_t len, unsigned **cps);
const char *uf_utf8_skip(const char *s, size_t n);   /* 先頭から n コードポイント進んだ所（足りなければ終端） */
size_t uf_utf8_len(const char *s);   /* コードポイントの数（不正なバイトは 1 バイト 1 文字） */
/* 1 文字読む。*p を進めて、コードポイントを返す（不正なら U+FFFD で 1 バイト進む） */
unsigned uf_utf8_next(const char **p);
/* コードポイントの並び → UTF-8（一時メモリ）。範囲外・サロゲートは U+FFFD */
char *uf_utf8_encode(uf_ctx *c, const unsigned *cps, size_t n);
size_t uf_utf8_put(char *out, unsigned cp);   /* 1 文字を書く（最大 4 バイト。書いたバイト数） */

/* ======================================================================
 * 文字列の組み立て（一時メモリ）
 * ====================================================================== */

typedef struct uf_sb { char *p; size_t len, cap; } uf_sb;
void uf_sb_init(uf_ctx *c, uf_sb *b);
void uf_sb_putn(uf_ctx *c, uf_sb *b, const char *s, size_t n);
void uf_sb_put(uf_ctx *c, uf_sb *b, const char *s);
void uf_sb_putc(uf_ctx *c, uf_sb *b, char ch);
void uf_sb_printf(uf_ctx *c, uf_sb *b, const char *fmt, ...) UF_PRINTF(3, 4);
void uf_sb_put_cp(uf_ctx *c, uf_sb *b, unsigned cp);   /* コードポイントを UTF-8 で */
/* 終端の NUL を付けた文字列（b->p）。何も足していなければ "" */
const char *uf_sb_str(uf_ctx *c, uf_sb *b);

/* 一時メモリの配列を伸ばす: *pcap 個分の p に、need 個以上入るようにする（elem は 1 つの大きさ） */
void *uf_grow(uf_ctx *c, void *p, size_t *pcap, size_t need, size_t elem);

/* ======================================================================
 * SHA-256・ハッシュ表
 * ====================================================================== */

void uf_sha256(const unsigned char *data, size_t n, unsigned char out[32]);
char *uf_sha256_hex(uf_ctx *c, const unsigned char *data, size_t n);   /* 小文字 64 桁（一時メモリ） */

/* 文字列を鍵にするハッシュ表（一時メモリ。値は void *。鍵の文字列は呼び出し側が生かしておく） */
typedef struct uf_map uf_map;
uf_map *uf_map_new(uf_ctx *c);
/* 入れる。すでにあれば置き換えて 1（古い値を *old に）、新しければ 0 */
int uf_map_put(uf_ctx *c, uf_map *m, const char *key, void *val, void **old);
void *uf_map_get(const uf_map *m, const char *key);          /* 無ければ NULL */
int uf_map_has(const uf_map *m, const char *key);
int uf_map_find(const uf_map *m, const char *key, void **val);  /* あれば 1（値は *val）。値が NULL でも区別できる */
size_t uf_map_count(const uf_map *m);
/* 入れた順に調べる。i は 0〜count-1。鍵と値を返す */
void uf_map_at(const uf_map *m, size_t i, const char **key, void **val);

/* ======================================================================
 * 小数の一覧の部品（bizcore.scaled。stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）
 * 小数を「整数＋小数点以下の桁数」で持ち、一覧の中の値は桁数のいちばん多いものにそろえる。数字は 15 個・小数点以下 9 桁まで。
 * ====================================================================== */

#define UF_SC_N_MAX 100000LL          /* 一覧の長さ・表の行数の上限 */
#define UF_SC_DIG_TOTAL 15
#define UF_SC_DIG_FRAC 9
#define UF_SC_SCALED_MAX 1000000000000000LL   /* 10^15（そろえた値の絶対値の上限。これ未満） */

long long uf_sc_ck(uf_ctx *c, long long x);       /* 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE（−2^63 も） */
/* 小数の文字列 → 整数と桁数。形の誤りは !INVALID、数字 15 個・小数 9 桁超は !RANGE */
long long uf_sc_parse_dec(uf_ctx *c, const char *s, int *scale);
/* spec の小数 → 整数と桁数。形・桁数の誤りは !INVALID@名前 */
long long uf_sc_s_dec(uf_ctx *c, const uf_spec *sp, const char *name, int *scale);
/* 桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE */
long long uf_sc_rescale(uf_ctx *c, long long m, int sc, int S);
/* 小数の文字列の一覧（n 個）→ 共通の桁数にそろえた整数（一時メモリ）と S。n が nmax を超えれば !RANGE（先に調べる。nmax <= 0 なら既定の上限） */
long long *uf_sc_parse_dlist(uf_ctx *c, char *const *items, size_t n, long long nmax, int *S);
void uf_sc_realign(uf_ctx *c, long long *xs, size_t n, int S, int S2);   /* xs を S → S2 にそろえ直す（その場で） */
void uf_sc_need_list(uf_ctx *c, size_t n, long long nmax);
void uf_sc_need_rows(uf_ctx *c, size_t n, long long nmax);
char *uf_sc_fmt_dec(uf_ctx *c, long long m, int sc);     /* 桁数どおり。-0 は 0 */
char *uf_sc_fmt_dec_big(uf_ctx *c, const uf_big *m, int sc);
char *uf_sc_fmt_ans(uf_ctx *c, long long m, int sc);     /* |m| が 2^63−1 を超えたら !RANGE */
char *uf_sc_fmt_ans_big(uf_ctx *c, const uf_big *m, int sc);
int uf_sc_p_mode(uf_ctx *c, long long mode);              /* 端数処理の番号 0〜3（外は !INVALID） */
int uf_sc_p_digits(uf_ctx *c, long long d);               /* 小数点以下の桁数 0〜9（外は !INVALID） */
/* num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし。上限と比べるだけの値に使う） */
uf_big *uf_sc_div_round_nock(uf_ctx *c, const uf_big *num, const uf_big *den, int e, int mode);
long long uf_sc_div_round(uf_ctx *c, const uf_big *num, const uf_big *den, int e, int mode);   /* 答えが 64 ビットに入らなければ !RANGE */
/* 値 num ÷ (den × 10^s_from)（den > 0）を、小数点以下 d 桁の整数に端数処理する */
long long uf_sc_scaled_div(uf_ctx *c, const uf_big *num, const uf_big *den, int s_from, int d, int mode);
/* sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。浮動小数点を使わない（整数の開平）。答えが 64 ビットに入らなければ !RANGE */
long long uf_sc_sqrt_ratio_round(uf_ctx *c, const uf_big *W, const uf_big *D, int e, int mode);

#ifdef __cplusplus
}
#endif

#endif /* UF_BIZCORE_H */
