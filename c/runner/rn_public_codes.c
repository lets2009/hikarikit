/* 公的なコード（都道府県・自治体・学校・保険者）の実行役。番号モジュールの一部 */
#include <stdio.h>

#include "rn.h"
#include "uf_public_codes.h"

static int b1(rn_buf *o, int v) { rn_put_bool(o, v == 1); return 0; }

static int digit(int rc, rn_buf *o, rn_err *e)
{
    if (rc < 0) return rn_rc_code(e, rc);
    rn_put_ll(o, rc);
    return 0;
}

static int f_pref(const rn_val *a, rn_buf *o, rn_err *e)
{
    const char *n = uf_prefecture_name(a[0].s);
    (void)e;
    if (n) rn_put_str(o, n); else rn_put_null(o);
    return 0;
}

static int f_v_lg(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_local_government_code(a[0].s)); }
static int f_c_lg(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_local_government_code_check_digit(a[0].s), o, e); }
static int f_v_school(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_school_code(a[0].s, (int)a[1].n)); }
static int f_c_school(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_school_code_check_digit(a[0].s), o, e); }
static int f_v_ins(const rn_val *a, rn_buf *o, rn_err *e) { (void)e; return b1(o, uf_is_valid_insurer_number(a[0].s)); }
static int f_c_ins(const rn_val *a, rn_buf *o, rn_err *e) { return digit(uf_insurer_number_check_digit(a[0].s), o, e); }

void rn_register_public_codes(void)
{
    static const rn_entry tbl[] = {
        {"number.public_codes.prefecture_name", "s", f_pref},
        {"number.public_codes.is_valid_local_government_code", "s", f_v_lg},
        {"number.public_codes.local_government_code_check_digit", "s", f_c_lg},
        {"number.public_codes.is_valid_school_code", "sb", f_v_school},
        {"number.public_codes.school_code_check_digit", "s", f_c_school},
        {"number.public_codes.is_valid_insurer_number", "s", f_v_ins},
        {"number.public_codes.insurer_number_check_digit", "s", f_c_ins},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
