/* 名寄せモジュールの実行役 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_nayose.h"

typedef int (*nfn)(const char *in, int flags, char *out, size_t outsize);

static size_t outsize_for(const char *s) { return strlen(s) * 8 + 64; }

static int run_flags(const rn_val *a, nfn f, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s);
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = f(a[0].s, rn_int(&a[1]), out, n);
    if (rc != UF_OK) { free(out); return rn_rc_code(e, rc); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_text(const rn_val *a, rn_buf *o, rn_err *e) { return run_flags(a, uf_nayose_normalize_text, o, e); }
static int f_person(const rn_val *a, rn_buf *o, rn_err *e) { return run_flags(a, uf_nayose_normalize_person, o, e); }
static int f_kana(const rn_val *a, rn_buf *o, rn_err *e) { return run_flags(a, uf_nayose_normalize_kana, o, e); }
static int f_address(const rn_val *a, rn_buf *o, rn_err *e) { return run_flags(a, uf_nayose_normalize_address, o, e); }

static int f_company(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s);
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_nayose_normalize_company(a[0].s, rn_int(&a[1]), rn_int(&a[2]), out, n);
    if (rc != UF_OK) { free(out); return rn_rc_code(e, rc); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_kanji(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s);
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_nayose_standard_kanji(a[0].s, out, n);
    if (rc != UF_OK) { free(out); return rn_rc_code(e, rc); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_parts(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s);
    char *body = (char *)malloc(n);
    int rc, type = 0, pos = 0;
    if (!body) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_nayose_company_parts(a[0].s, &type, &pos, body, n);
    if (rc != UF_OK) { free(body); return rn_rc_code(e, rc); }
    rn_put_ll(o, type);
    rn_putc(o, '|');
    rn_put_ll(o, pos);
    rn_putc(o, '|');
    rn_put_cell(o, body);
    free(body);
    return 0;
}

void rn_register_nayose(void)
{
    static const rn_entry tbl[] = {
        {"nayose.nayose.normalize_text", "si", f_text},
        {"nayose.nayose.normalize_company", "sie", f_company},
        {"nayose.nayose.company_parts", "s", f_parts},
        {"nayose.nayose.normalize_person", "si", f_person},
        {"nayose.nayose.normalize_kana", "si", f_kana},
        {"nayose.nayose.normalize_address", "si", f_address},
        {"nayose.nayose.standard_kanji", "s", f_kanji},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
