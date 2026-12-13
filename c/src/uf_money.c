/* JP Hikari Kit 金額モジュール（C 版）の実装。仕様は include/uf_money.h */
#include "uf_money.h"

#include <limits.h>
#include <string.h>

/* ---- 端数処理・消費税 ------------------------------------------------ */

int uf_round_div(long long num, long long den, int mode, long long *out)
{
    unsigned long long a, d, q, r;
    int up;

    if (!out || den <= 0 || mode < 0 || mode > 3) return UF_ERR_INVALID;
    if (num == LLONG_MIN) return UF_ERR_RANGE;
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

static int check_amount(long long a)
{
    return (a > -UF_MONEY_LIMIT && a < UF_MONEY_LIMIT) ? UF_OK : UF_ERR_RANGE;
}

static int check_rate(int rate)
{
    return (rate >= 0 && rate <= 100) ? UF_OK : UF_ERR_RANGE;
}

int uf_tax_of_net(long long net, int rate, int mode, long long *out)
{
    if (!out) return UF_ERR_INVALID;
    if (check_amount(net) || check_rate(rate)) return UF_ERR_RANGE;
    return uf_round_div(net * rate, 100, mode, out);
}

int uf_gross_of_net(long long net, int rate, int mode, long long *out)
{
    long long tax;
    int rc = uf_tax_of_net(net, rate, mode, &tax);
    if (rc != UF_OK) return rc;
    *out = net + tax;
    return UF_OK;
}

int uf_tax_in_gross(long long gross, int rate, int mode, long long *out)
{
    if (!out) return UF_ERR_INVALID;
    if (check_amount(gross) || check_rate(rate)) return UF_ERR_RANGE;
    return uf_round_div(gross * rate, 100 + rate, mode, out);
}

int uf_net_of_gross(long long gross, int rate, int mode, long long *out)
{
    long long tax;
    int rc = uf_tax_in_gross(gross, rate, mode, &tax);
    if (rc != UF_OK) return rc;
    *out = gross - tax;
    return UF_OK;
}

/* ---- インボイス ------------------------------------------------------ */

int uf_invoice(const uf_invoice_line *lines, size_t n, int inclusive, int mode,
               uf_rate_total *out, size_t outcap, size_t *outn)
{
    long long sum[101];
    unsigned char used[101];
    size_t i, cnt = 0;
    int rate;

    if (!outn) return UF_ERR_INVALID;
    *outn = 0;
    if ((n > 0 && !lines) || (outcap > 0 && !out) || mode < 0 || mode > 3) return UF_ERR_INVALID;
    memset(sum, 0, sizeof sum);
    memset(used, 0, sizeof used);
    for (i = 0; i < n; i++) {
        long long a = lines[i].amount;
        int r = lines[i].rate;
        if (check_amount(a) || check_rate(r)) return UF_ERR_RANGE;
        /* 合計が 64 ビットを超えるほど行が多い入力は範囲外にする */
        if ((a > 0 && sum[r] > LLONG_MAX - a) || (a < 0 && sum[r] < LLONG_MIN - a)) return UF_ERR_RANGE;
        sum[r] += a;
        used[r] = 1;
    }
    for (rate = 0; rate <= 100; rate++) {
        if (used[rate]) {
            if (check_amount(sum[rate])) return UF_ERR_RANGE;
            cnt++;
        }
    }
    if (cnt > outcap) return UF_ERR_BUFFER;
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
    if (!out) return UF_ERR_INVALID;
    b->p = out; b->size = size; b->len = 0; b->over = 0;
    if (size > 0) out[0] = '\0';
    return UF_OK;
}

static int finish(sbuf *b)
{
    if (b->over) {
        if (b->size > 0) b->p[0] = '\0';
        return UF_ERR_BUFFER;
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
    int gi, k;

    if (begin(&b, out, size)) return UF_ERR_INVALID;
    if (n < 0 || n >= MAX_KANJI) return UF_ERR_RANGE;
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

int uf_to_kanji(long long n, char *out, size_t size) { return build_kanji(n, 0, out, size); }

int uf_to_daiji(long long n, char *out, size_t size) { return build_kanji(n, 1, out, size); }

int uf_receipt_amount(long long n, char *out, size_t size)
{
    sbuf b;
    char tmp[160];
    int rc;

    if (begin(&b, out, size)) return UF_ERR_INVALID;
    if (n <= 0 || n >= MAX_KANJI) return UF_ERR_RANGE;
    rc = build_kanji(n, 1, tmp, sizeof tmp);
    if (rc != UF_OK) return rc;
    put(&b, "金");
    put(&b, tmp);
    put(&b, "円也");
    return finish(&b);
}

int uf_with_commas(long long n, char *out, size_t size)
{
    sbuf b;
    char digits[24], one[2] = {0, 0};
    size_t len = 0, i, first;
    unsigned long long a;

    if (begin(&b, out, size)) return UF_ERR_INVALID;
    if (n == LLONG_MIN) return UF_ERR_RANGE;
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
