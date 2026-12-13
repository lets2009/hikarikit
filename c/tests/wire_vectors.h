/*
 * 拡充の新しいモジュール（docs/porting-guide-4.md）の単体テストの共通部品（C 版）。
 *
 * 正解表（tests/vectors/<モジュール>_*.tsv。見出し fn・a〜h・expected）を全件照合する。
 * 引数・答えは実行役の書き方（wire）のままなので、実行役（c/runner/core.c と rn_<モジュール>.c）を
 * そのままテストに取り込み、「関数の id＋引数」の 1 行を実行役の 1 行の処理（handle）に渡して答えを比べる。
 * つまりこのテストは、実行役の読み取り・書き出しと製品の関数をまとめて通す（Python 版の check_wire と同じ照合）。
 *
 * 使い方（tests/test_<モジュール>.c）:
 *     #define main rn_runner_main_unused
 *     #include "../runner/core.c"
 *     #undef main
 *     #include "../runner/rn_<モジュール>.c"
 *     void rn_register_all(void) { rn_register_<モジュール>(); }
 *     #include "wire_vectors.h"
 *     int main(int argc, char **argv) {
 *         static const char *const files[] = {"<モジュール>_a.tsv", ..., NULL};
 *         return wire_main(argc, argv, files);
 *     }
 * 実行: ./test_<モジュール> <tests/vectors のパス>（既定 ../tests/vectors）
 */
#ifndef WIRE_VECTORS_H
#define WIRE_VECTORS_H

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define WV_MAX_COLS 16
#define WV_MAX_SHOW 8

typedef struct { char *fn; size_t rows; } wv_count;

static wv_count *wv_counts = NULL;
static size_t wv_ncounts = 0;

static void wv_count_up(const char *fn)
{
    size_t i;
    for (i = 0; i < wv_ncounts; i++) {
        if (strcmp(wv_counts[i].fn, fn) == 0) { wv_counts[i].rows++; return; }
    }
    wv_counts = (wv_count *)realloc(wv_counts, (wv_ncounts + 1) * sizeof *wv_counts);
    if (!wv_counts) { fputs("メモリが足りません\n", stderr); exit(2); }
    wv_counts[wv_ncounts].fn = (char *)malloc(strlen(fn) + 1);
    strcpy(wv_counts[wv_ncounts].fn, fn);
    wv_counts[wv_ncounts].rows = 1;
    wv_ncounts++;
}

/* 1 つの正解表を照合する。見つけた不一致の数を返す（ファイルが開けなければ -1） */
static long wv_file(const char *dir, const char *name, long *pass, int *shown)
{
    char path[1024];
    FILE *fp;
    char *line;
    int header = 1;
    int has_nul;
    long ng = 0;
    snprintf(path, sizeof path, "%s/%s", dir, name);
    fp = fopen(path, "rb");
    if (!fp) { fprintf(stderr, "ファイルを開けません: %s\n", path); return -1; }
    while ((line = read_line_nul(fp, &has_nul)) != NULL) {
        char *cols[WV_MAX_COLS];
        size_t nc = 0, len = strlen(line), k;
        char *p = line;
        const rn_entry *fe;
        if (len > 0 && line[len - 1] == '\r') line[--len] = '\0';
        if (line[0] == '#') { free(line); continue; }
        if (header) { header = 0; free(line); continue; }
        if (line[0] == '\0') { free(line); continue; }
        for (;;) {
            char *tab = strchr(p, '\t');
            if (nc < WV_MAX_COLS) cols[nc] = p;
            nc++;
            if (!tab) break;
            *tab = '\0';
            p = tab + 1;
        }
        if (nc < 2 || nc > WV_MAX_COLS) {
            fprintf(stderr, "  列の数が合いません: %s\n", name);
            ng++;
            free(line);
            continue;
        }
        fe = find_func(cols[0]);
        wv_count_up(cols[0]);
        if (!fe) {
            ng++;
            if (*shown < WV_MAX_SHOW) { (*shown)++; fprintf(stderr, "  NG 正解表にあるのに関数がありません: %s\n", cols[0]); }
            free(line);
            continue;
        }
        {
            /* 引数の数（型の並びの ? を除く）。a〜h を左から使う。足りない列は空 */
            size_t na = 0, i;
            rn_buf in = {NULL, 0, 0}, out = {NULL, 0, 0};
            const char *ty = fe->types;
            const char *expected = cols[nc - 1];
            char *copy;
            const char *got;
            int is_err;
            for (i = 0; ty[i]; i++) if (ty[i] != '?') na++;
            rn_put(&in, cols[0]);
            for (i = 0; i < na; i++) {
                rn_putc(&in, '\t');
                /* 引数の列は 1..nc-2（expected は最後） */
                if (i + 1 < nc - 1) rn_put(&in, cols[i + 1]);
            }
            copy = (char *)malloc(in.len + 1);
            memcpy(copy, in.p ? in.p : "", in.len);
            copy[in.len] = '\0';
            free(in.p);
            handle(copy, &out);
            free(copy);
            {
                char *r = out.p ? out.p : (char *)"";
                is_err = strncmp(r, "ERR\t", 4) == 0;
                if (is_err) {
                    char *code = r + 4;
                    char *t = strchr(code, '\t');
                    if (t) *t = '\0';
                    got = code;
                } else if (strncmp(r, "OK\t", 3) == 0) {
                    got = r + 3;
                } else {
                    got = r;
                }
                if (strcmp(got, expected) == 0) {
                    (*pass)++;
                } else {
                    ng++;
                    if (*shown < WV_MAX_SHOW) {
                        (*shown)++;
                        fprintf(stderr, "  NG %s %s:\n    期待=[%s]\n    結果=[%s]\n", name, cols[0], expected, got);
                        for (k = 1; k + 1 < nc; k++) fprintf(stderr, "    引数%lu=[%.200s]\n", (unsigned long)k, cols[k]);
                    }
                }
            }
            free(out.p);
        }
        free(line);
    }
    fclose(fp);
    return ng;
}

/* files は NULL で終わる正解表のファイル名の並び。全関数に 1 行以上あることも確かめる。0 で全件合格 */
static int wire_main(int argc, char **argv, const char *const *files)
{
    const char *dir = argc > 1 ? argv[1] : "../tests/vectors";
    long pass = 0, fail = 0;
    int shown = 0;
    size_t i;
    rn_register_all();
    qsort(g_funcs, g_nfuncs, sizeof *g_funcs, cmp_entry);
    for (i = 0; files[i]; i++) {
        long ng = wv_file(dir, files[i], &pass, &shown);
        if (ng < 0) fail++; else fail += ng;
    }
    for (i = 0; i < g_nfuncs; i++) {
        size_t k;
        int found = 0;
        for (k = 0; k < wv_ncounts; k++) if (strcmp(wv_counts[k].fn, g_funcs[i].id) == 0) found = 1;
        if (!found) { fprintf(stderr, "  NG 正解表に行がありません: %s\n", g_funcs[i].id); fail++; }
    }
    {
        size_t nf = 0;
        while (files[nf]) nf++;
        printf("%ld 件合格・%ld 件不合格（関数 %lu 個・正解表 %lu 個）\n", pass, fail, (unsigned long)g_nfuncs, (unsigned long)nf);
    }
    return fail ? 1 : 0;
}

#endif /* WIRE_VECTORS_H */
