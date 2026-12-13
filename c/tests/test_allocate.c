/*
 * JP Hikari Kit allocate モジュール（C 版）のテスト
 *   ./test_allocate <tests/vectors のパス>
 * 共通の正解表（allocate_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_allocate.c"
void rn_register_all(void) { rn_register_allocate(); }
#include "wire_vectors.h"

/* 正解表では書けない呼び出し: 明細の合計が 64 ビットを超える値引き額の配分（範囲の検査をしない内部の部品なので自分で守る） */
static int check_discount_shares_overflow(void)
{
    uf_err e;
    long long *out = NULL;
    size_t n = 0;
    long long amounts[2];
    int rc;
    amounts[0] = 9223372036854775807LL;
    amounts[1] = 1;
    uf_err_init(&e);
    rc = uf_allocate_split_discount_shares(&e, amounts, 2, 1, 0, &out, &n);
    uf_free(out);
    uf_err_free(&e);
    if (rc != UF_ERR_RANGE) {
        fprintf(stderr, "  NG discount_shares の合計の桁あふれ: rc=%d\n", rc);
        return 1;
    }
    return 0;
}

int main(int argc, char **argv)
{
    static const char *const files[] = {"allocate_average.tsv", "allocate_price.tsv", "allocate_split.tsv", NULL};
    int rc = wire_main(argc, argv, files);
    return check_discount_shares_overflow() ? 1 : rc;
}
