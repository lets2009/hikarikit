/* JP Hikari Kit 金額モジュール（C 版）の実装。仕様は include/uf_money.h */
#include "uf_money.h"

#include <limits.h>
#include <string.h>

#include "uf_com_errors.h"
#include "uf_error.h"
#include "uf_money_errors.h"
#include "uf_look.h"
#include "uf_money_look.h"

/* ---- 端数処理・消費税 ------------------------------------------------ */

static int uf_round_div_body(long long num, long long den, int mode, long long *out)
{
    unsigned long long a, d, q, r;
    int up;

    if (!out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if (den <= 0) return uf_fail(UF_ERR_INVALID, UF_MONEY_E_DENOMINATOR_NOT_POSITIVE);
    if (num == LLONG_MIN) return uf_fail(UF_ERR_RANGE, UF_COM_E_INT64_MIN);
    if (mode < 0 || mode > 3) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);
    a = (unsigned long long)(num < 0 ? -num : num);
    d = (unsigned long long)den;
    q = a / d;
    r = a % d;
    switch (mode) {
    case UF_ROUND_DOWN:      up = 0; break;
    case UF_ROUND_UP:        up = r > 0; break;
    case UF_ROUND_HALF_UP:   up = r >= d - r; break; /* 2r >= d（桁あふれしない書き方） */
    default:                 up = r > d - r || (r == d - r && (q % 2) == 1); break;
    }
    if (up) q++;
    /* q は a 以下か a/d+1。a < 2^63 かつ den >= 1 なので、den=1 で up になることはなく LLONG_MAX を超えない */
    *out = num < 0 ? -(long long)q : (long long)q;
    return UF_OK;
}

int uf_round_div(long long num, long long den, int mode, long long *out)
{
    int rc = uf_round_div_body(num, den, mode, out);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_TAX_ROUND, "lli", (long long)num, (long long)den, (int)mode);
    return rc;
}

static int check_amount(long long a)
{
    return (a > -UF_MONEY_LIMIT && a < UF_MONEY_LIMIT) ? UF_OK : uf_fail(UF_ERR_RANGE, UF_MONEY_E_AMOUNT_OUT_OF_RANGE);
}

static int check_rate(int rate)
{
    return (rate >= 0 && rate <= 100) ? UF_OK : uf_fail(UF_ERR_RANGE, UF_MONEY_E_RATE_OUT_OF_RANGE);
}

static int uf_tax_of_net_body(long long net, int rate, int mode, long long *out)
{
    int rc;
    if (!out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((rc = check_amount(net)) != UF_OK) return rc;
    if ((rc = check_rate(rate)) != UF_OK) return rc;
    return uf_round_div(net * rate, 100, mode, out);
}

int uf_tax_of_net(long long net, int rate, int mode, long long *out)
{
    int rc = uf_tax_of_net_body(net, rate, mode, out);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_TAX_TAX_OF_NET, "lii", (long long)net, (int)rate, (int)mode);
    return rc;
}

static int uf_gross_of_net_body(long long net, int rate, int mode, long long *out)
{
    long long tax;
    int rc = uf_tax_of_net(net, rate, mode, &tax);
    if (rc != UF_OK) return rc;
    *out = net + tax;
    return UF_OK;
}

int uf_gross_of_net(long long net, int rate, int mode, long long *out)
{
    int rc = uf_gross_of_net_body(net, rate, mode, out);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_TAX_GROSS_OF_NET, "lii", (long long)net, (int)rate, (int)mode);
    return rc;
}

static int uf_tax_in_gross_body(long long gross, int rate, int mode, long long *out)
{
    int rc;
    if (!out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    if ((rc = check_amount(gross)) != UF_OK) return rc;
    if ((rc = check_rate(rate)) != UF_OK) return rc;
    return uf_round_div(gross * rate, 100 + rate, mode, out);
}

int uf_tax_in_gross(long long gross, int rate, int mode, long long *out)
{
    int rc = uf_tax_in_gross_body(gross, rate, mode, out);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_TAX_TAX_IN_GROSS, "lii", (long long)gross, (int)rate, (int)mode);
    return rc;
}

static int uf_net_of_gross_body(long long gross, int rate, int mode, long long *out)
{
    long long tax;
    int rc = uf_tax_in_gross(gross, rate, mode, &tax);
    if (rc != UF_OK) return rc;
    *out = gross - tax;
    return UF_OK;
}

int uf_net_of_gross(long long gross, int rate, int mode, long long *out)
{
    int rc = uf_net_of_gross_body(gross, rate, mode, out);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_TAX_NET_OF_GROSS, "lii", (long long)gross, (int)rate, (int)mode);
    return rc;
}

/* ---- インボイス ------------------------------------------------------ */

static int uf_invoice_body(const uf_invoice_line *lines, size_t n, int inclusive, int mode,
               uf_rate_total *out, size_t outcap, size_t *outn)
{
    long long sum[101];
    unsigned char used[101];
    size_t i, cnt = 0;
    int rate;

    int rc;
    if (!outn) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    *outn = 0;
    if ((n > 0 && !lines) || (outcap > 0 && !out)) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    memset(sum, 0, sizeof sum);
    memset(used, 0, sizeof used);
    for (i = 0; i < n; i++) {
        long long a = lines[i].amount;
        int r = lines[i].rate;
        if ((rc = check_amount(a)) != UF_OK) return rc;
        if ((rc = check_rate(r)) != UF_OK) return rc;
        /* 合計が 64 ビットを超えるほど行が多い入力は範囲外にする */
        if ((a > 0 && sum[r] > LLONG_MAX - a) || (a < 0 && sum[r] < LLONG_MIN - a)) return uf_fail(UF_ERR_RANGE, UF_MONEY_E_AMOUNT_OUT_OF_RANGE);
        sum[r] += a;
        used[r] = 1;
    }
    for (rate = 0; rate <= 100; rate++) {
        if (used[rate]) {
            if ((rc = check_amount(sum[rate])) != UF_OK) return rc;
            cnt++;
        }
    }
    if (cnt > 0 && (mode < 0 || mode > 3)) return uf_fail(UF_ERR_INVALID, UF_COM_E_BAD_ENUM);   /* 端数処理は、合計する税率があるときだけ確かめる（手本と同じ） */
    if (cnt > outcap) return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    cnt = 0;
    for (rate = 100; rate >= 0; rate--) {
        long long t, tax;
        if (!used[rate]) continue;
        t = sum[rate];
        if (inclusive) {
            uf_tax_in_gross(t, rate, mode, &tax);
            out[cnt].net = t - tax;
            out[cnt].gross = t;
        } else {
            uf_tax_of_net(t, rate, mode, &tax);
            out[cnt].net = t;
            out[cnt].gross = t + tax;
        }
        out[cnt].rate = rate;
        out[cnt].tax = tax;
        cnt++;
    }
    *outn = cnt;
    return UF_OK;
}

int uf_invoice(const uf_invoice_line *lines, size_t n, int inclusive, int mode, uf_rate_total *out, size_t outcap,
               size_t *outn)
{
    int rc = uf_invoice_body(lines, n, inclusive, mode, out, outcap, outn);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_TAX_INVOICE, "nBi", n, inclusive, (int)mode);
    return rc;
}

/* ---- 漢数字・大字・3 桁区切り ----------------------------------------- */

#define MAX_KANJI 10000000000000000LL /* 1 京 */

typedef struct {
    char *p;
    size_t size, len;
    int over;
} sbuf;

static void put(sbuf *b, const char *s)
{
    size_t n = strlen(s);
    if (b->over) return;
    if (b->len + n + 1 > b->size) { b->over = 1; return; }
    memcpy(b->p + b->len, s, n + 1);
    b->len += n;
}

/* 出力の準備。size が 1 以上なら先に空文字列にしておく */
static int begin(sbuf *b, char *out, size_t size)
{
    if (!out) return uf_fail(UF_ERR_INVALID, UF_COM_E_NULL_ARGUMENT);
    b->p = out; b->size = size; b->len = 0; b->over = 0;
    if (size > 0) out[0] = '\0';
    return UF_OK;
}

static int finish(sbuf *b)
{
    if (b->over) {
        if (b->size > 0) b->p[0] = '\0';
        return uf_fail(UF_ERR_BUFFER, UF_COM_E_BUFFER_TOO_SMALL);
    }
    return UF_OK;
}

static int build_kanji(long long n, int daiji, char *out, size_t size)
{
    static const char *const DIGITS[10] = {"〇", "一", "二", "三", "四", "五", "六", "七", "八", "九"};
    static const char *const DAIJI[4] = {"〇", "壱", "弐", "参"};
    static const char *const GROUP_UNITS[4] = {"", "万", "億", "兆"};
    static const long long POW[4] = {1LL, 10000LL, 100000000LL, 1000000000000LL};
    static const int VALS[4] = {1000, 100, 10, 1};
    static const char *const UNITS[4] = {"千", "百", "十", ""};
    sbuf b;
    int gi, k, rc;

    if ((rc = begin(&b, out, size)) != UF_OK) return rc;
    if (n < 0 || n >= MAX_KANJI) return uf_fail(UF_ERR_RANGE, UF_MONEY_E_KANJI_OUT_OF_RANGE);
    if (n == 0) {
        put(&b, "零");
        return finish(&b);
    }
    for (gi = 3; gi >= 0; gi--) {
        int g = (int)(n / POW[gi] % 10000);
        if (g == 0) continue;
        for (k = 0; k < 4; k++) {
            int d = g / VALS[k] % 10;
            if (d == 0) continue;
            /* 漢数字では 十・百・千 の前の 一 を書かない。大字では書く */
            if (!(d == 1 && k < 3 && !daiji)) put(&b, (daiji && d <= 3) ? DAIJI[d] : DIGITS[d]);
            put(&b, (daiji && k == 2) ? "拾" : UNITS[k]);
        }
        put(&b, GROUP_UNITS[gi]);
    }
    return finish(&b);
}

static int uf_to_kanji_body(long long n, char *out, size_t size) { return build_kanji(n, 0, out, size); }

int uf_to_kanji(long long n, char *out, size_t size)
{
    int rc = uf_to_kanji_body(n, out, size);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_KANJI_NUMBERS_TO_KANJI, "l", (long long)n);
    return rc;
}

static int uf_to_daiji_body(long long n, char *out, size_t size) { return build_kanji(n, 1, out, size); }

int uf_to_daiji(long long n, char *out, size_t size)
{
    int rc = uf_to_daiji_body(n, out, size);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_KANJI_NUMBERS_TO_DAIJI, "l", (long long)n);
    return rc;
}

static int uf_receipt_amount_body(long long n, char *out, size_t size)
{
    sbuf b;
    char tmp[160];
    int rc;

    if ((rc = begin(&b, out, size)) != UF_OK) return rc;
    if (n <= 0 || n >= MAX_KANJI) return uf_fail(UF_ERR_RANGE, UF_MONEY_E_RECEIPT_AMOUNT_OUT_OF_RANGE);
    rc = build_kanji(n, 1, tmp, sizeof tmp);
    if (rc != UF_OK) return rc;
    put(&b, "金");
    put(&b, tmp);
    put(&b, "円也");
    return finish(&b);
}

int uf_receipt_amount(long long n, char *out, size_t size)
{
    int rc = uf_receipt_amount_body(n, out, size);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, "l", (long long)n);
    return rc;
}

static int uf_with_commas_body(long long n, char *out, size_t size)
{
    sbuf b;
    char digits[24], one[2] = {0, 0};
    size_t len = 0, i, first;
    unsigned long long a;
    int rc;

    if ((rc = begin(&b, out, size)) != UF_OK) return rc;
    if (n == LLONG_MIN) return uf_fail(UF_ERR_RANGE, UF_COM_E_INT64_MIN);
    a = (unsigned long long)(n < 0 ? -n : n);
    do { digits[len++] = (char)('0' + a % 10); a /= 10; } while (a > 0);
    if (n < 0) put(&b, "-");
    first = len % 3 == 0 ? 3 : len % 3;
    for (i = 0; i < len; i++) {
        if (i > 0 && (i + 3 - first) % 3 == 0) put(&b, ",");
        one[0] = digits[len - 1 - i];
        put(&b, one);
    }
    return finish(&b);
}

int uf_with_commas(long long n, char *out, size_t size)
{
    int rc = uf_with_commas_body(n, out, size);
    if (rc < 0) UF_LOOK(UF_MONEY_LOOK_KANJI_NUMBERS_WITH_COMMAS, "l", (long long)n);
    return rc;
}
