/* 番号モジュール（検査用数字・正規化・電話・郵便）の実行役 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_number.h"

static int b1(rn_buf *o, int v) { rn_put_bool(o, v == 1); return 0; }

static int f_v_my(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_mynumber(a[0].s)); }
static int f_v_corp(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_corporate_number(a[0].s)); }
static int f_v_inv(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_invoice_number(a[0].s)); }
static int f_v_gtin(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_gtin(a[0].s)); }
static int f_v_luhn(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_luhn(a[0].s)); }
static int f_v_phone(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_phone(a[0].s)); }

static int digit(int rc, rn_buf *o, rn_err *e)
{
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_ll(o, rc);
    return 0;
}

static int f_c_my(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_mynumber_check_digit(a[0].s), o, e); }
static int f_c_corp(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_corporate_number_check_digit(a[0].s), o, e); }
static int f_c_gtin(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_gtin_check_digit(a[0].s), o, e); }
static int f_c_luhn(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_luhn_check_digit(a[0].s), o, e); }

static int f_normalize(const rn_val *a, rn_buf *o, rn_err *e)
{
    char out[4096];
    size_t n = strlen(a[0].s) * 3 + 16;
    char *p = out;
    int rc;
    char *heap = NULL;
    if (n > sizeof out) {
        heap = (char *)malloc(n);
        if (!heap) return rn_fail(e, "!INTERNAL", "メモリが足りません");
        p = heap;
    } else {
        n = sizeof out;
    }
    rc = uf_number_normalize(a[0].s, p, n);
    if (rc != UF_OK) { free(heap); return rn_rc_code(e, rc); }
    rn_put_str(o, p);
    free(heap);
    return 0;
}

static int f_phone(const rn_val *a, rn_buf *o, rn_err *e)
{
    char out[64];
    int rc = uf_format_phone(a[0].s, out, sizeof out);
    if (rc != UF_OK) return rn_rc_code(e, rc);
    rn_put_str(o, out);
    return 0;
}

static int f_postal(const rn_val *a, rn_buf *o, rn_err *e)
{
    char out[64];
    int rc = uf_format_postal_code(a[0].s, out, sizeof out);
    if (rc != UF_OK) return rn_rc_code(e, rc);
    rn_put_str(o, out);
    return 0;
}

void rn_register_number(void)
{
    static const rn_entry tbl[] = {
        {"number.check_digits.is_valid_my_number", "s", f_v_my},
        {"number.check_digits.is_valid_corporate_number", "s", f_v_corp},
        {"number.check_digits.is_valid_invoice_number", "s", f_v_inv},
        {"number.check_digits.is_valid_gtin", "s", f_v_gtin},
        {"number.check_digits.is_valid_luhn", "s", f_v_luhn},
        {"number.check_digits.my_number_check_digit", "s", f_c_my},
        {"number.check_digits.corporate_number_check_digit", "s", f_c_corp},
        {"number.check_digits.gtin_check_digit", "s", f_c_gtin},
        {"number.check_digits.luhn_check_digit", "s", f_c_luhn},
        {"number.check_digits.normalize", "s", f_normalize},
        {"number.phone_numbers.format_phone", "s", f_phone},
        {"number.phone_numbers.is_valid_phone", "s", f_v_phone},
        {"number.phone_numbers.format_postal_code", "s", f_postal},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
