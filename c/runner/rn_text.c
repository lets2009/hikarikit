/* 文字モジュールの実行役 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "rn.h"
#include "uf_error.h"
#include "uf_text.h"

typedef int (*conv1)(const char *in, char *out, size_t outsize);

static size_t outsize_for(const char *s) { return strlen(s) * 8 + 64; }

static int run_conv(const char *in, conv1 f, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(in);
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = f(in, out, n);
    if (rc != UF_OK) { free(out); return rn_rc_code(e, rc); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_hira(const rn_val *a, rn_buf *o, rn_err *e) { return run_conv(a[0].s, uf_hiragana_to_katakana, o, e); }
static int f_kata(const rn_val *a, rn_buf *o, rn_err *e) { return run_conv(a[0].s, uf_katakana_to_hiragana, o, e); }
static int f_safe(const rn_val *a, rn_buf *o, rn_err *e) { return run_conv(a[0].s, uf_cp932_safe, o, e); }

static int kana_flags(const rn_val *v) { return rn_int(v); }

static int f_hankaku(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s);
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_to_hankaku(a[0].s, kana_flags(&a[1]), out, n);
    if (rc != UF_OK) { free(out); return rn_rc_code(e, rc); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_zenkaku(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s);
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_to_zenkaku(a[0].s, kana_flags(&a[1]), out, n);
    if (rc != UF_OK) { free(out); return rn_rc_code(e, rc); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

/* 使えない文字は !INVALID@位置 */
static int zengin_err(rn_err *e, int rc, size_t pos)
{
    if (rc == UF_ERR_INVALID) {
        char code[64];
        snprintf(code, sizeof code, "!INVALID@%lu", (unsigned long)pos);
        return rn_failf(e, code, "[%s] 使えない文字があります（%lu 文字目）%s", uf_last_error_code() ? uf_last_error_code() : "?", (unsigned long)pos, uf_last_error_detail());
    }
    return rn_rc_code(e, rc);
}

static int f_zengin(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s), pos = 0;
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_zengin(a[0].s, (int)a[1].n, out, n, &pos);
    if (rc != UF_OK) { free(out); return zengin_err(e, rc, pos); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_zengin_bytes(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s), pos = 0, len = 0;
    unsigned char *out = (unsigned char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_zengin_bytes(a[0].s, (int)a[1].n, out, n, &len, &pos);
    if (rc != UF_OK) { free(out); return zengin_err(e, rc, pos); }
    rn_put_hex(o, out, len);
    free(out);
    return 0;
}

static int f_account_name(const rn_val *a, rn_buf *o, rn_err *e)
{
    size_t n = outsize_for(a[0].s), pos = 0;
    char *out = (char *)malloc(n);
    int rc;
    if (!out) return rn_fail(e, "!INTERNAL", "メモリが足りません");
    rc = uf_zengin_account_name(a[0].s, (int)a[1].n, out, n, &pos);
    if (rc != UF_OK) { free(out); return zengin_err(e, rc, pos); }
    rn_put_str(o, out);
    free(out);
    return 0;
}

static int f_find(const rn_val *a, rn_buf *o, rn_err *e)
{
    long r = uf_cp932_find(a[0].s);
    if (r < -1) return rn_rc_code(e, (int)r);
    rn_put_ll(o, r);
    return 0;
}

static int f_is_cp932(const rn_val *a, rn_buf *o, rn_err *e)
{
    long r = uf_cp932_find(a[0].s);
    if (r < -1) return rn_rc_code(e, (int)r);
    rn_put_bool(o, r == -1);
    return 0;
}

void rn_register_text(void)
{
    static const rn_entry tbl[] = {
        {"text.kana.to_hankaku", "si", f_hankaku},
        {"text.kana.to_zenkaku", "si", f_zenkaku},
        {"text.kana.hiragana_to_katakana", "s", f_hira},
        {"text.kana.katakana_to_hiragana", "s", f_kata},
        {"text.zengin.to_zengin", "sb", f_zengin},
        {"text.zengin.to_zengin_bytes", "sb", f_zengin_bytes},
        {"text.zengin.account_name", "sb", f_account_name},
        {"text.cp932.find_non_cp932", "s", f_find},
        {"text.cp932.is_cp932", "s", f_is_cp932},
        {"text.cp932.to_cp932_safe", "s", f_safe},
    };
    rn_register(tbl, sizeof tbl / sizeof tbl[0]);
}
