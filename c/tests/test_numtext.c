/*
 * JP Hikari Kit numtext モジュール（C 版）のテスト
 *   ./test_numtext <tests/vectors のパス>
 * 共通の正解表（numtext_*.tsv）を、実行役の書き方のまま全件照合する（tests/wire_vectors.h）。
 */
#include "oom.h"
#undef main
#define main rn_runner_main_unused
#include "../runner/core.c"
#undef main
#include "oom_rename.h"
#include "../runner/rn_numtext.c"
void rn_register_all(void) { rn_register_numtext(); }
#include "wire_vectors.h"

int main(int argc, char **argv)
{
    static const char *const files[] = {"numtext_format.tsv", "numtext_kanji.tsv", "numtext_parse.tsv", NULL};
    return wire_main(argc, argv, files);
}
