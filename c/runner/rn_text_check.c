/* 文字の検査・整えモジュール（text_check）の実行役 */
#include "rn_bz.h"
#include "uf_text_check.h"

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

#define INT_RESULT(CALL)                                \
    uf_err u; int v = 0; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_ll(o, v);                                    \
    return 0

#define STR_RESULT(CALL)                                \
    uf_err u; char *s = NULL; int rc;                   \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_str(o, s);                                   \
    uf_free(s);                                         \
    return 0

static int f_zkana(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_zenkaku_kana(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_hkana(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_hankaku_kana(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_hira(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_hiragana(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_alnum(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_alnum(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_digits(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_digits(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_platform(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_text_check_kind_find_platform_dependent(&u, a[0].s, &v)); }
static int f_level(const rn_val *a, rn_buf *o, rn_err *e) { INT_RESULT(uf_text_check_kind_jis_level(&u, a[0].s, &v)); }
static int f_jis(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_jis_x0208(&u, a[0].s, rn_int(&a[1]), (int)a[2].n, &v)); }
static int f_find_nonbmp(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_text_check_kind_find_nonbmp(&u, a[0].s, &v)); }
static int f_count_nonbmp(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_text_check_kind_count_nonbmp(&u, a[0].s, &v)); }
static int f_find_control(const rn_val *a, rn_buf *o, rn_err *e) { LONG_RESULT(uf_text_check_kind_find_control(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_postal(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_postal_code(&u, a[0].s, rn_int(&a[1]), &v)); }
static int f_fmt_postal(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_kind_format_postal_code(&u, a[0].s, (int)a[1].n, &s)); }
static int f_email(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_email(&u, a[0].s, (int)a[1].n, &v)); }
static int f_kana_name(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_kind_is_kana_name(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &v)); }
static int f_trim(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_clean_trim(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_squeeze(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_clean_squeeze_spaces(&u, a[0].s, rn_int(&a[1]), rn_int(&a[2]), &s)); }
static int f_newline(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_clean_normalize_newline(&u, a[0].s, rn_int(&a[1]), &s)); }
static int f_has_bom(const rn_val *a, rn_buf *o, rn_err *e) { BOOL_RESULT(uf_text_check_clean_has_bom(&u, a[0].s, &v)); }
static int f_strip_bom(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_clean_strip_bom(&u, a[0].s, &s)); }
static int f_add_bom(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_clean_add_bom(&u, a[0].s, &s)); }
static int f_remove_control(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_text_check_clean_remove_control(&u, a[0].s, rn_int(&a[1]), &s)); }

static const rn_entry tc_funcs[] = {
    {"text_check.kind.is_zenkaku_kana", "si", f_zkana},
    {"text_check.kind.is_hankaku_kana", "si", f_hkana},
    {"text_check.kind.is_hiragana", "si", f_hira},
    {"text_check.kind.is_alnum", "se", f_alnum},
    {"text_check.kind.is_digits", "se", f_digits},
    {"text_check.kind.find_platform_dependent", "s", f_platform},
    {"text_check.kind.jis_level", "s", f_level},
    {"text_check.kind.is_jis_x0208", "sib", f_jis},
    {"text_check.kind.find_nonbmp", "s", f_find_nonbmp},
    {"text_check.kind.count_nonbmp", "s", f_count_nonbmp},
    {"text_check.kind.find_control", "si", f_find_control},
    {"text_check.kind.is_postal_code", "se", f_postal},
    {"text_check.kind.format_postal_code", "sb", f_fmt_postal},
    {"text_check.kind.is_email", "sb", f_email},
    {"text_check.kind.is_kana_name", "see", f_kana_name},
    {"text_check.clean.trim", "see", f_trim},
    {"text_check.clean.squeeze_spaces", "see", f_squeeze},
    {"text_check.clean.normalize_newline", "se", f_newline},
    {"text_check.clean.has_bom", "s", f_has_bom},
    {"text_check.clean.strip_bom", "s", f_strip_bom},
    {"text_check.clean.add_bom", "s", f_add_bom},
    {"text_check.clean.remove_control", "si", f_remove_control},
};

void rn_register_text_check(void) { rn_register_ex(tc_funcs, sizeof tc_funcs / sizeof tc_funcs[0]); }
