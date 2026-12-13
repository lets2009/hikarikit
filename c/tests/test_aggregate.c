/*
 * JP Hikari Kit 期間・分類の集計 aggregate（C 版）のテスト
 *   ./test_aggregate <tests/vectors のパス>
 * 全言語共通の正解表（aggregate_*.tsv）を、実行役を通して全行照合する（wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_aggregate.c"

void rn_register_all(void) { rn_register_aggregate(); }

#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv", NULL};
    return wire_main(argc, argv, files);
}
