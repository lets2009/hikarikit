/* 文字コードモジュール（encoding）の実行役 */
#include "rn_bz.h"
#include "uf_encoding.h"

/* string の答え（U+0000 を含みうるので長さつきで書く。\ タブ 改行 CR は書き換える） */
static void put_str_n(rn_buf *o, const char *s, size_t n)
{
    size_t i;
    for (i = 0; i < n; i++) {
        switch (s[i]) {
        case '\\': rn_put(o, "\\\\"); break;
        case '\t': rn_put(o, "\\t"); break;
        case '\n': rn_put(o, "\\n"); break;
        case '\r': rn_put(o, "\\r"); break;
        default: rn_putc(o, s[i]); break;
        }
    }
}

#define STRN_RESULT(CALL)                               \
    uf_err u; char *s = NULL; size_t sn = 0; int rc;    \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    put_str_n(o, s, sn);                                \
    uf_free(s);                                         \
    return 0

#define BYTES_RESULT(CALL)                              \
    uf_err u; unsigned char *p = NULL; size_t n = 0; int rc; \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_hex(o, p, n);                                \
    uf_free(p);                                         \
    return 0

#define BOOL_RESULT(CALL)                               \
    uf_err u; int v = 0; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_bool(o, v);                                  \
    return 0

#define LONG_RESULT(CALL)                               \
    uf_err u; long long v = 0; int rc;                  \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_ll(o, v);                                    \
    return 0

static int f_replace(const rn_val *a, rn_buf *o, rn_err *e)
{ STRN_RESULT(uf_encoding_convert_apply_replace_table(&u, a[0].s, a[1].s, &s, &sn)); }
static int f_u8_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_encoding_utf8_encode(&u, a[0].s, &p, &n)); }
static int f_u8_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ STRN_RESULT(uf_encoding_utf8_decode(&u, a[0].b, a[0].blen, &s, &sn)); }
static int f_u8_val(const rn_val *a, rn_buf *o, rn_err *e)
{ BOOL_RESULT(uf_encoding_utf8_is_valid(&u, a[0].b, a[0].blen, &v)); }
static int f_u16_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_encoding_utf16_encode(&u, a[0].s, rn_int(&a[1]), (int)a[2].n, &p, &n)); }
static int f_u16_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ STRN_RESULT(uf_encoding_utf16_decode(&u, a[0].b, a[0].blen, rn_int(&a[1]), &s, &sn)); }
static int f_bom_detect(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; char *s = NULL; int rc;
    uf_err_init(&u);
    rc = uf_encoding_bom_detect(&u, a[0].b, a[0].blen, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}
static int f_bom_strip(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_encoding_bom_strip(&u, a[0].b, a[0].blen, &p, &n)); }
static int f_cp_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_encoding_cp932_encode(&u, a[0].s, rn_int(&a[1]), a[2].s, &p, &n)); }
static int f_cp_find(const rn_val *a, rn_buf *o, rn_err *e)
{ LONG_RESULT(uf_encoding_cp932_find_unconvertible(&u, a[0].s, a[1].s, &v)); }
static int f_cp_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ STRN_RESULT(uf_encoding_cp932_decode(&u, a[0].b, a[0].blen, rn_int(&a[1]), &s, &sn)); }
static int f_eb_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_encoding_ebcdic_encode(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &p, &n)); }
static int f_eb_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ STRN_RESULT(uf_encoding_ebcdic_decode(&u, a[0].b, a[0].blen, rn_int(&a[1]), rn_int(&a[2]), &s, &sn)); }
static int f_eb_find(const rn_val *a, rn_buf *o, rn_err *e)
{ LONG_RESULT(uf_encoding_ebcdic_find_unconvertible(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_eb_val(const rn_val *a, rn_buf *o, rn_err *e)
{ BOOL_RESULT(uf_encoding_ebcdic_is_valid(&u, a[0].b, a[0].blen, rn_int(&a[1]), &v)); }
static int f_cu_check(const rn_val *a, rn_buf *o, rn_err *e)
{ LONG_RESULT(uf_encoding_custom_check_table(&u, a[0].s, &v)); }
static int f_cu_enc(const rn_val *a, rn_buf *o, rn_err *e)
{ BYTES_RESULT(uf_encoding_custom_encode(&u, a[0].s, a[1].s, rn_int(&a[2]), &p, &n)); }
static int f_cu_dec(const rn_val *a, rn_buf *o, rn_err *e)
{ STRN_RESULT(uf_encoding_custom_decode(&u, a[0].b, a[0].blen, a[1].s, rn_int(&a[2]), &s, &sn)); }

static const rn_entry en_funcs[] = {
    {"encoding.convert.apply_replace_table", "ss", f_replace},
    {"encoding.utf8.encode", "s", f_u8_enc},
    {"encoding.utf8.decode", "x", f_u8_dec},
    {"encoding.utf8.is_valid", "x", f_u8_val},
    {"encoding.utf16.encode", "seb", f_u16_enc},
    {"encoding.utf16.decode", "xe", f_u16_dec},
    {"encoding.bom.detect", "x", f_bom_detect},
    {"encoding.bom.strip", "x", f_bom_strip},
    {"encoding.cp932.encode", "ses", f_cp_enc},
    {"encoding.cp932.find_unconvertible", "ss", f_cp_find},
    {"encoding.cp932.decode", "xe", f_cp_dec},
    {"encoding.ebcdic.encode", "see", f_eb_enc},
    {"encoding.ebcdic.decode", "xee", f_eb_dec},
    {"encoding.ebcdic.find_unconvertible", "se", f_eb_find},
    {"encoding.ebcdic.is_valid", "xe", f_eb_val},
    {"encoding.custom.check_table", "s", f_cu_check},
    {"encoding.custom.encode", "sse", f_cu_enc},
    {"encoding.custom.decode", "xse", f_cu_dec},
};

void rn_register_encoding(void) { rn_register_ex(en_funcs, sizeof en_funcs / sizeof en_funcs[0]); }
