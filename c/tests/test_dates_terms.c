/*
 * JP Hikari Kit dates_terms モジュール（C 版）のテスト
 *   ./test_dates_terms <tests/vectors のパス>
 * 共通の正解表（dates_terms_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_dates_terms.c"
void rn_register_all(void) { rn_register_dates_terms(); }
#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"dates_terms_closing.tsv", "dates_terms_contract.tsv", "dates_terms_payment.tsv", "dates_terms_prorate.tsv", "dates_terms_recur.tsv", "dates_terms_terms.tsv", NULL};
    return wire_main(argc, argv, files);
}
