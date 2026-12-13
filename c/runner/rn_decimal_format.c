/* 10 進数の形式モジュール（decimal_format）の実行役 */
#include "rn_bz.h"
#include "uf_decimal_format.h"

#define BYTES_RESULT(CALL)                              \
    uf_err u; unsigned char *p = NULL; size_t n = 0; int rc; \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_hex(o, p, n);                                \
    uf_free(p);                                         \
    return 0

#define LONG_RESULT(CALL)                               \
    uf_err u; long long v = 0; int rc;                  \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_ll(o, v);                                    \
    return 0

#define BOOL_RESULT(CALL)                               \
    uf_err u; int v = 0; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_bool(o, v);                                  \
    return 0

static int f_p_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_decimal_format_packed_encode(&u, a[0].n, rn_int(&a[1]), (int)a[2].n, rn_int(&a[3]), rn_int(&a[4]), &p, &n)); }
static int f_p_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ LONG_RESULT(uf_decimal_format_packed_decode(&u, a[0].b, a[0].blen, rn_int(&a[1]), (int)a[2].n, &v)); }
static int f_p_val(const rn_val *a, rn_buf *o, rn_err *e)
{ BOOL_RESULT(uf_decimal_format_packed_is_valid(&u, a[0].b, a[0].blen, rn_int(&a[1]), (int)a[2].n, &v)); }
static int f_z_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_decimal_format_zoned_encode(&u, a[0].n, rn_int(&a[1]), (int)a[2].n, rn_int(&a[3]), rn_int(&a[4]), rn_int(&a[5]), &p, &n)); }
static int f_z_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ LONG_RESULT(uf_decimal_format_zoned_decode(&u, a[0].b, a[0].blen, rn_int(&a[1]), (int)a[2].n, &v)); }
static int f_z_val(const rn_val *a, rn_buf *o, rn_err *e)
{ BOOL_RESULT(uf_decimal_format_zoned_is_valid(&u, a[0].b, a[0].blen, rn_int(&a[1]), (int)a[2].n, &v)); }
static int f_b_size(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int v = 0; int rc;
    uf_err_init(&u);
    rc = uf_decimal_format_binary_size(&u, rn_int(&a[0]), rn_int(&a[1]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}
static int f_b_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_decimal_format_binary_encode(&u, a[0].n, rn_int(&a[1]), (int)a[2].n, rn_int(&a[3]), rn_int(&a[4]), rn_int(&a[5]), &p, &n)); }
static int f_b_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ LONG_RESULT(uf_decimal_format_binary_decode(&u, a[0].b, a[0].blen, rn_int(&a[1]), (int)a[2].n, rn_int(&a[3]), rn_int(&a[4]), (int)a[5].n, &v)); }

static const rn_entry d_funcs[] = {
    {"decimal_format.packed.encode", "libee", f_p_enc},
    {"decimal_format.packed.decode", "xeb", f_p_dec},
    {"decimal_format.packed.is_valid", "xeb", f_p_val},
    {"decimal_format.zoned.encode", "libeee", f_z_enc},
    {"decimal_format.zoned.decode", "xeb", f_z_dec},
    {"decimal_format.zoned.is_valid", "xeb", f_z_val},
    {"decimal_format.binary.size", "ie", f_b_size},
    {"decimal_format.binary.encode", "libeee", f_b_enc},
    {"decimal_format.binary.decode", "xibeeb", f_b_dec},
};

void rn_register_decimal_format(void) { rn_register_ex(d_funcs, sizeof d_funcs / sizeof d_funcs[0]); }
