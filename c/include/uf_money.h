/*
 * JP Hikari Kit 金額モジュール（C 版）
 *
 *   端数処理・消費税（外税・内税）・インボイス（税率ごとの合計）・漢数字／大字・領収書の書き方・3 桁区切り
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。メモリの確保もしない。
 * - 浮動小数点は使わない。金額・税額はすべて 64 ビット整数（円）。
 * - 金額の絶対値は UF_MONEY_LIMIT（10^15＝1,000 兆円）未満、税率は 0〜100（%）の整数。
 * - 端数処理の方法 mode は UF_ROUND_*（0〜3）。Java 版 Rounding の順（code）と同じ。
 * - エラーの決め方
 *     UF_ERR_RANGE   : 数値が対応範囲の外（金額・税率・漢数字にする数、LLONG_MIN など）
 *     UF_ERR_INVALID : 引数が不正（NULL、mode が 0〜3 でない、割る数が 0 以下、明細があるのに lines が NULL）
 *     UF_ERR_BUFFER  : 出力用のバッファが小さい
 *   正解表の !INVALID は、RANGE・INVALID のどちらでも「エラー」として扱う。
 * - 出力は呼び出し側のバッファ。文字列は終端の '\0' を含めて入らなければ UF_ERR_BUFFER。
 *   size が 1 以上なら、失敗したときも out は必ず '\0' で終わる（空になる）。
 * - 失敗したとき、数値の出力先（*out）は書き換えない。
 */
#ifndef UF_MONEY_H
#define UF_MONEY_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 扱う金額の絶対値の上限（この値未満） */
#define UF_MONEY_LIMIT 1000000000000000LL

/* 端数処理の方法 */
#define UF_ROUND_DOWN       0 /* 切り捨て（0 に近いほうへ。-1.5 → -1） */
#define UF_ROUND_HALF_UP    1 /* 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2） */
#define UF_ROUND_UP         2 /* 切り上げ（0 から遠いほうへ。-1.2 → -2） */
#define UF_ROUND_HALF_EVEN  3 /* 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4） */

/* num / den を端数処理して整数にする。den は正。num が LLONG_MIN なら UF_ERR_RANGE。
 * 桁あふれしない（LLONG_MAX / 2 の四捨五入も正しく求まる） */
int uf_round_div(long long num, long long den, int mode, long long *out);

/* 税抜金額の消費税（外税）。net が範囲外・rate が 0〜100 でないときは UF_ERR_RANGE */
int uf_tax_of_net(long long net, int rate, int mode, long long *out);
/* 税抜 → 税込（net ＋ 消費税） */
int uf_gross_of_net(long long net, int rate, int mode, long long *out);
/* 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate) */
int uf_tax_in_gross(long long gross, int rate, int mode, long long *out);
/* 税込 → 税抜（gross − 内税） */
int uf_net_of_gross(long long gross, int rate, int mode, long long *out);

/* ---- インボイス ------------------------------------------------------ */

/* 明細 1 行（税率と金額） */
typedef struct {
    int rate;         /* 税率（%） 0〜100 */
    long long amount; /* 金額（inclusive なら税込、そうでなければ税抜） */
} uf_invoice_line;

/* 税率ごとの合計 */
typedef struct {
    int rate;
    long long net;   /* 税抜の合計 */
    long long tax;   /* 消費税 */
    long long gross; /* 税込の合計 */
} uf_rate_total;

/* インボイス（適格請求書）の消費税。明細を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
 * inclusive が 0 でなければ明細の金額は税込。結果は税率の大きい順（10% → 8% → …）に out へ書き、
 * 件数を *outn に入れる（n が 0 なら 0 件）。outcap が足りなければ UF_ERR_BUFFER（*outn は 0）。
 * 税率ごとの合計も UF_MONEY_LIMIT 未満でなければ UF_ERR_RANGE。 */
int uf_invoice(const uf_invoice_line *lines, size_t n, int inclusive, int mode,
               uf_rate_total *out, size_t outcap, size_t *outn);

/* ---- 漢数字・大字・3 桁区切り ----------------------------------------- */

/* 漢数字（0 以上 1 京未満）。12345 → 一万二千三百四十五、0 → 零。範囲外は UF_ERR_RANGE。
 * 最長（9999999999999999）でも終端込み 94 バイトなので、128 バイトあれば足りる */
int uf_to_kanji(long long n, char *out, size_t size);
/* 大字（壱 弐 参 拾）。12345 → 壱万弐千参百四拾五。128 バイトあれば足りる */
int uf_to_daiji(long long n, char *out, size_t size);
/* 領収書の金額欄: 金壱万弐千参百四拾五円也（1 以上 1 京未満。0 は UF_ERR_RANGE）。128 バイトあれば足りる */
int uf_receipt_amount(long long n, char *out, size_t size);
/* 3 桁区切り（-1234567 → -1,234,567）。LLONG_MIN は UF_ERR_RANGE。out は 27 バイトあれば足りる */
int uf_with_commas(long long n, char *out, size_t size);

#ifdef __cplusplus
}
#endif

#endif /* UF_MONEY_H */
