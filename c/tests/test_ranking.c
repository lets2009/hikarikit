/*
 * JP Hikari Kit 順位・ABC 分析 ranking（C 版）のテスト
 *   ./test_ranking <tests/vectors のパス>
 * 全言語共通の正解表（ranking_*.tsv）を、実行役を通して全行照合する（wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_ranking.c"

void rn_register_all(void) { rn_register_ranking(); }

#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"ranking_abc.tsv", "ranking_rank.tsv", NULL};
    return wire_main(argc, argv, files);
}
