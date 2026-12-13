/*
 * JP Hikari Kit C 版のテスト用: メモリ確保の失敗を差し込む部品
 *
 * 各テストの先頭（ほかの #include より前）で  #include "oom.h"  と書くと、
 *   1. そのテストを普通に 1 回流し（結果はそのまま）、
 *   2. そのあと、ライブラリの中の malloc・calloc・realloc を「n 回に 1 回」失敗させて、同じテストを何度か流し直す。
 *      このときは結果の照合を見ない（失敗してよい）。落ちない・固まらないことだけを確かめる（アドレス・未定義動作の検査つきなら、
 *      解放漏れ以外の誤りも見つかる）。
 * 失敗させるのはライブラリ（c/src）の中の呼び出しだけで、テスト自身の malloc は失敗させない
 * （テストのコードは、テストの先頭で切った専用の領域 __hktest に入れ、呼び出し元の番地で見分ける）。
 * 環境変数 HK_OOM=0 で 2 を飛ばす（HK_OOM=v は、流し直しの途中経過を画面に出す）。macOS（Mach-O）だけで働き、それ以外では何もしない。
 */
#ifndef HK_OOM_H
#define HK_OOM_H

/* 失敗の差し込み中なら真。ライブラリの戻り値をそのまま使うテストの部分は、これが真なら飛ばす */
#if defined(__APPLE__) && defined(__clang__) && !defined(HK_NO_OOM)
#define HK_OOM_ON() (hk_oom_every != 0)

#include <malloc/malloc.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <signal.h>
#include <execinfo.h>
#include <unistd.h>

static void hk_oom_segv(int sig)
{
    void *bt[24];
    int n = backtrace(bt, 24);
    (void)sig;
    backtrace_symbols_fd(bt, n, 2);
    _exit(139);
}

#pragma clang section text = "__TEXT,__hktest,regular,pure_instructions"

extern char hk_sec_start __asm("section$start$__TEXT$__hktest");
extern char hk_sec_end __asm("section$end$__TEXT$__hktest");

static unsigned long hk_oom_every = 0, hk_oom_count = 0;

static int hk_oom_fail_now(void *ret)
{
    if (hk_oom_every == 0) return 0;
    if ((char *)ret >= &hk_sec_start && (char *)ret < &hk_sec_end) return 0; /* テストの中の確保 */
    return ++hk_oom_count % hk_oom_every == 0;
}

/* 実行ファイルの中で定義すると、リンクされた C 版のライブラリの呼び出しはこちらに結びつく */
void *malloc(size_t n);
void *calloc(size_t a, size_t b);
void *realloc(void *p, size_t n);

void *malloc(size_t n)
{
    if (hk_oom_fail_now(__builtin_return_address(0))) return NULL;
    return malloc_zone_malloc(malloc_default_zone(), n);
}

void *calloc(size_t a, size_t b)
{
    if (hk_oom_fail_now(__builtin_return_address(0))) return NULL;
    return malloc_zone_calloc(malloc_default_zone(), a, b);
}

void *realloc(void *p, size_t n)
{
    if (hk_oom_fail_now(__builtin_return_address(0))) return NULL;
    return malloc_zone_realloc(malloc_default_zone(), p, n);
}

int hk_oom_test_main(int argc, char **argv);

int main(int argc, char **argv)
{
    static const unsigned long every[] = {2, 3, 5, 7, 11, 13, 19, 29, 43, 61, 97, 151, 251, 401, 797, 1601, 4001, 12011};
    int rc = hk_oom_test_main(argc, argv);
    const char *off = getenv("HK_OOM");
    size_t i;
    if (rc != 0 || (off && off[0] == '0')) return rc;
    fflush(stdout);
    fflush(stderr);
    if (off && off[0] == 'v') { signal(SIGSEGV, hk_oom_segv); signal(SIGBUS, hk_oom_segv); }
    if (!(off && off[0] == 'v') && (!freopen("/dev/null", "w", stdout) || !freopen("/dev/null", "w", stderr))) return rc;
    for (i = 0; i < sizeof every / sizeof every[0]; i++) {
        hk_oom_every = every[i];
        if (off && off[0] == 'v') fprintf(stderr, "HK_OOM every=%lu\n", hk_oom_every);
        hk_oom_count = 0;
        (void)hk_oom_test_main(argc, argv);
    }
    hk_oom_every = 0;
    return rc;
}

#define HK_OOM_ACTIVE 1
#define main hk_oom_test_main

#else
#define HK_OOM_ON() 0
#endif
#endif
