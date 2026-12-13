/*
 * JP Hikari Kit 統計モジュール stats（C 版）のテスト
 *   ./test_stats <tests/vectors のパス>
 * 全言語共通の正解表（stats_*.tsv）を、実行役を通して全行照合する（wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_stats.c"

void rn_register_all(void) { rn_register_stats(); }

#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv", NULL};
    return wire_main(argc, argv, files);
}
