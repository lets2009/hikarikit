/* 金額モジュールの実行役 */
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "rn_money_errors.h"
#include "uf_money.h"
#include "uf_error.h"
#include "uf_com_errors.h"
#include "uf_money_errors.h"

static int num(int rc, long long v, rn_buf *o, rn_err *e)
{
    if (rc != UF_OK) return rn_rc_code(e, rc);
    rn_put_ll(o, v);
    return 0;
}

/* 端数処理の番号は、手本の実行役が最初に読む（ほかの検査より先） */
static int bad_mode(rn_err *e, int mode)
{
    if (mode >= 0 && mode <= 3) return 0;
    return rn_failf(e, "!INVALID", "[%s] 端数処理の番号が不正です", UF_COM_E_BAD_ENUM);
}

static int f_round(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v = 0;
    if (bad_mode(e, rn_int(&a[2]))) return 1;
    return num(uf_round_div(a[0].n, a[1].n, rn_int(&a[2]), &v), v, o, e);
}

static int f_tax_of_net(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v = 0;
    if (bad_mode(e, rn_int(&a[2]))) return 1;
    return num(uf_tax_of_net(a[0].n, rn_int(&a[1]), rn_int(&a[2]), &v), v, o, e);
}

static int f_gross_of_net(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v = 0;
    if (bad_mode(e, rn_int(&a[2]))) return 1;
    return num(uf_gross_of_net(a[0].n, rn_int(&a[1]), rn_int(&a[2]), &v), v, o, e);
}

static int f_tax_in_gross(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v = 0;
    if (bad_mode(e, rn_int(&a[2]))) return 1;
    return num(uf_tax_in_gross(a[0].n, rn_int(&a[1]), rn_int(&a[2]), &v), v, o, e);
}

static int f_net_of_gross(const rn_val *a, rn_buf *o, rn_err *e)
{
    long long v = 0;
    if (bad_mode(e, rn_int(&a[2]))) return 1;
    return num(uf_net_of_gross(a[0].n, rn_int(&a[1]), rn_int(&a[2]), &v), v, o, e);
}

/* 表の欄の整数: 引数の int・long と同じ書き方（ASCII の -?[0-9]+・64 ビット）。読めなければ 0（!INVALID） */
static int cell_ll(const char *s, long long *out)
{
    size_t i = 0, n = strlen(s);
    int neg = 0;
    unsigned long long acc = 0, limit = 9223372036854775807ULL;
    if (n > 0 && s[0] == '-') { neg = 1; i = 1; limit++; }
    if (i >= n) return 0;
    for (; i < n; i++) {
        unsigned d;
        if (s[i] < '0' || s[i] > '9') return 0;
        d = (unsigned)(s[i] - '0');
        if (acc > (limit - d) / 10) return 0;
        acc = acc * 10 + d;
    }
    if (neg) *out = acc == 9223372036854775808ULL ? LLONG_MIN : -(long long)acc;
    else *out = (long long)acc;
    return 1;
}

/* 行は 税率|金額 の 2 列。判定の順: 列挙の番号 → 行ごとに 列の数（!PROTOCOL）→ 欄（!INVALID） */
static int f_invoice(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = a[0].tab.n, i, cnt = 0;
    uf_invoice_line *lines;
    uf_rate_total *tot;
    int rc, ret = 0, mode = rn_int(&a[2]);
    if (bad_mode(e, mode)) return 1;
    lines = (uf_invoice_line *)calloc(n + 1, sizeof *lines);
    tot = (uf_rate_total *)calloc(n + 1, sizeof *tot);
    if (!lines || !tot) { free(lines); free(tot); return rn_fail(e, "!INTERNAL", "メモリが足りません"); }
    for (i = 0; i < n; i++) {
        const rn_row *r = &a[0].tab.rows[i];
        long long rate, amount;
        if (r->n != 2) { ret = rn_fail(e, "!PROTOCOL", "行は 税率|金額 の 2 列です"); goto done; }
        if (!cell_ll(r->cells[0], &rate) || !cell_ll(r->cells[1], &amount)) {
            ret = rn_failf(e, "!INVALID", "[%s] 税率・金額が整数ではありません", UF_MONEY_E_CELL_NOT_INTEGER);
            goto done;
        }
        lines[i].rate = rate > 1000000 ? 1000000 : rate < -1000000 ? -1000000 : (int)rate;
        lines[i].amount = amount;
    }
    rc = uf_invoice(lines, n, (int)a[1].n, mode, tot, n + 1, &cnt);
    if (rc != UF_OK) { ret = rn_rc_code(e, rc); goto done; }
    for (i = 0; i < cnt; i++) {
        if (i) rn_putc(o, ';');
        rn_put_ll(o, tot[i].rate);
        rn_putc(o, '|');
        rn_put_ll(o, tot[i].net);
        rn_putc(o, '|');
        rn_put_ll(o, tot[i].tax);
        rn_putc(o, '|');
        rn_put_ll(o, tot[i].gross);
    }
done:
    free(lines);
    free(tot);
    return ret;
}

typedef int (*kfn)(long long, char *, size_t);

static int kanji(kfn f, const rn_val *a, rn_buf *o, rn_err *e)
{
    char out[256];
    int rc = f(a[0].n, out, sizeof out);
    if (rc != UF_OK) return rn_rc_code(e, rc);
    rn_put_str(o, out);
    return 0;
}

static int f_kanji(const rn_val *a, rn_buf *o, rn_err *e) { return kanji(uf_to_kanji, a, o, e); }
static int f_daiji(const rn_val *a, rn_buf *o, rn_err *e) { return kanji(uf_to_daiji, a, o, e); }
static int f_receipt(const rn_val *a, rn_buf *o, rn_err *e) { return kanji(uf_receipt_amount, a, o, e); }
static int f_commas(const rn_val *a, rn_buf *o, rn_err *e) { return kanji(uf_with_commas, a, o, e); }

void rn_register_money(void)
{
    rn_register_returns(RN_MONEY_RETURNS, sizeof RN_MONEY_RETURNS / sizeof RN_MONEY_RETURNS[0]);
    static const rn_entry tbl[] = {
        {"money.tax.round", "lle", f_round},
        {"money.tax.tax_of_net", "lie", f_tax_of_net},
        {"money.tax.gross_of_net", "lie", f_gross_of_net},
        {"money.tax.tax_in_gross", "lie", f_tax_in_gross},
        {"money.tax.net_of_gross", "lie", f_net_of_gross},
        {"money.tax.invoice", "tbe", f_invoice},
        {"money.kanji_numbers.to_kanji", "l", f_kanji},
        {"money.kanji_numbers.to_daiji", "l", f_daiji},
        {"money.kanji_numbers.receipt_amount", "l", f_receipt},
        {"money.kanji_numbers.with_commas", "l", f_commas},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
