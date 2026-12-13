/* 移行の照合（reconcile_totals）の実行役 */
#include "rn_bz.h"
#include "uf_reconcile_totals.h"

#define STR_RESULT(CALL)                                \
    uf_err u; char *s = NULL; int rc;                   \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_put_str(o, s);                                   \
    uf_free(s);                                         \
    return 0

#define TABLE_RESULT(CALL)                              \
    uf_err u; uf_rows t; int rc;                        \
    uf_err_init(&u);                                    \
    rc = (CALL);                                        \
    if (rc) return rn_bz_rc(e, rc, &u);                 \
    rn_bz_put_table(o, &t);                             \
    uf_rows_free(&t);                                   \
    return 0

static int f_block_hashes(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_reconcile_totals_total_block_hashes(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), a[2].s, &t)); }
static int f_column_hash(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_column_hash(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), a[2].s, &s)); }
static int f_column_hash_ordered(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_column_hash_ordered(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), a[2].s, &s)); }
static int f_column_sum(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_column_sum(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), a[2].s, &s)); }
static int f_compare_totals(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_reconcile_totals_total_compare_totals(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), &t)); }
static int f_control_totals(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_reconcile_totals_total_control_totals(&u, rn_bz_tab(&a[0]), a[1].s, a[2].s, &t)); }
static int f_group_totals(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_reconcile_totals_total_group_totals(&u, rn_bz_tab(&a[0]), rn_int(&a[1]), rn_int(&a[2]), a[3].s, &t)); }
static int f_row_hash(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_row_hash(&u, rn_bz_list(&a[0]), rn_bz_list_n(&a[0]), a[1].s, &s)); }
static int f_sha256_hex(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_sha256_hex(&u, a[0].s, &s)); }
static int f_table_hash(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_table_hash(&u, rn_bz_tab(&a[0]), a[1].s, &s)); }
static int f_table_hash_ordered(const rn_val *a, rn_buf *o, rn_err *e) { STR_RESULT(uf_reconcile_totals_total_table_hash_ordered(&u, rn_bz_tab(&a[0]), a[1].s, &s)); }
static int f_unmatched_rows(const rn_val *a, rn_buf *o, rn_err *e) { TABLE_RESULT(uf_reconcile_totals_total_unmatched_rows(&u, rn_bz_tab(&a[0]), rn_bz_tab(&a[1]), a[2].s, &t)); }

static const rn_entry rt_funcs[] = {
    {"reconcile_totals.total.block_hashes", "tis", f_block_hashes},
    {"reconcile_totals.total.column_hash", "tis", f_column_hash},
    {"reconcile_totals.total.column_hash_ordered", "tis", f_column_hash_ordered},
    {"reconcile_totals.total.column_sum", "tis", f_column_sum},
    {"reconcile_totals.total.compare_totals", "tt", f_compare_totals},
    {"reconcile_totals.total.control_totals", "tss", f_control_totals},
    {"reconcile_totals.total.group_totals", "tiis", f_group_totals},
    {"reconcile_totals.total.row_hash", "Ss", f_row_hash},
    {"reconcile_totals.total.sha256_hex", "s", f_sha256_hex},
    {"reconcile_totals.total.table_hash", "ts", f_table_hash},
    {"reconcile_totals.total.table_hash_ordered", "ts", f_table_hash_ordered},
    {"reconcile_totals.total.unmatched_rows", "tts", f_unmatched_rows},
};

void rn_register_reconcile_totals(void) { rn_register_ex(rt_funcs, sizeof rt_funcs / sizeof rt_funcs[0]); }
