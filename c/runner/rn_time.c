/* 時刻モジュール（time）の実行役 */
#include "rn_bz.h"
#include "uf_time.h"

static int f_clock_parse(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_clock_parse(&u, a[0].s, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_clock_format(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_clock_format(&u, a[0].s, rn_int(&a[1]), &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_clock_to_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    int v = 0;
    uf_err_init(&u);
    rc = uf_time_clock_to_minutes(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_clock_from_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_clock_from_minutes(&u, a[0].n, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_clock_diff_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    int v = 0;
    uf_err_init(&u);
    rc = uf_time_clock_diff_minutes(&u, a[0].s, a[1].s, (int)a[2].n, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_clock_add_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_clock_add_minutes(&u, a[0].s, a[1].n, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_clock_overlap_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    int v = 0;
    uf_err_init(&u);
    rc = uf_time_clock_overlap_minutes(&u, a[0].s, a[1].s, a[2].s, a[3].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_duration_parse(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    int v = 0;
    uf_err_init(&u);
    rc = uf_time_duration_parse(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_duration_format(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_duration_format(&u, a[0].n, rn_int(&a[1]), &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_duration_to_decimal(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_duration_to_decimal(&u, a[0].n, rn_int(&a[1]), rn_int(&a[2]), &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_duration_from_decimal(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    int v = 0;
    uf_err_init(&u);
    rc = uf_time_duration_from_decimal(&u, a[0].s, rn_int(&a[1]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_duration_hms_to_seconds(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    int v = 0;
    uf_err_init(&u);
    rc = uf_time_duration_hms_to_seconds(&u, a[0].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_duration_seconds_to_hms(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_duration_seconds_to_hms(&u, a[0].n, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_duration_round_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    long long v = 0;
    uf_err_init(&u);
    rc = uf_time_duration_round_minutes(&u, a[0].n, rn_int(&a[1]), rn_int(&a[2]), &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static int f_datetime_add_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    char *s = NULL;
    uf_err_init(&u);
    rc = uf_time_datetime_add_minutes(&u, a[0].s, a[1].n, &s);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_str(o, s);
    uf_free(s);
    return 0;
}

static int f_datetime_diff_minutes(const rn_val *a, rn_buf *o, rn_err *e)
{
    uf_err u; int rc;
    long long v = 0;
    uf_err_init(&u);
    rc = uf_time_datetime_diff_minutes(&u, a[0].s, a[1].s, &v);
    if (rc) return rn_bz_rc(e, rc, &u);
    rn_put_ll(o, v);
    return 0;
}

static const rn_entry t_funcs[] = {
    {"time.clock.parse", "s", f_clock_parse},
    {"time.clock.format", "se", f_clock_format},
    {"time.clock.to_minutes", "s", f_clock_to_minutes},
    {"time.clock.from_minutes", "l", f_clock_from_minutes},
    {"time.clock.diff_minutes", "ssb", f_clock_diff_minutes},
    {"time.clock.add_minutes", "sl", f_clock_add_minutes},
    {"time.clock.overlap_minutes", "ssss", f_clock_overlap_minutes},
    {"time.duration.parse", "s", f_duration_parse},
    {"time.duration.format", "le", f_duration_format},
    {"time.duration.to_decimal", "lie", f_duration_to_decimal},
    {"time.duration.from_decimal", "se", f_duration_from_decimal},
    {"time.duration.hms_to_seconds", "s", f_duration_hms_to_seconds},
    {"time.duration.seconds_to_hms", "l", f_duration_seconds_to_hms},
    {"time.duration.round_minutes", "lie", f_duration_round_minutes},
    {"time.datetime.add_minutes", "sl", f_datetime_add_minutes},
    {"time.datetime.diff_minutes", "ss", f_datetime_diff_minutes},
};

void rn_register_time(void) { rn_register_ex(t_funcs, sizeof t_funcs / sizeof t_funcs[0]); }
