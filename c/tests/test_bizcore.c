/*
 * JP Hikari Kit 共通部品（C 版）のテスト  bizcore
 *   ./test_bizcore [tests/vectors のパス]   （正解表は使わない。手本は python/tests/test_bizcore.py）
 * 端数処理・muldiv・多倍長・整数と小数の読み取り・spec・表の形・全角・UTF-8・SHA-256・ハッシュ表・小数の一覧。
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "uf_bizcore.h"

static int g_pass = 0, g_fail = 0;

#define CHECK(cond, ...)                                          \
    do {                                                          \
        if (cond) { g_pass++; }                                   \
        else {                                                    \
            g_fail++;                                             \
            fprintf(stderr, "  NG %s:%d: ", __FILE__, __LINE__);  \
            fprintf(stderr, __VA_ARGS__);                         \
            fprintf(stderr, "\n");                                \
        }                                                         \
    } while (0)

/* 本体 f を文脈つきで流して、エラーの書き方（"OK"・"!RANGE"・"!INVALID@x"）を返す（確保。free する） */
typedef void (*body_fn)(uf_ctx *c, void *arg);

static int run_body(uf_err *err, body_fn f, void *arg)
{
    UF_BEGIN(c, err);
    f(&c, arg);
    return UF_END(c, err);
}

static char *code_of(body_fn f, void *arg)
{
    uf_err e;
    int rc;
    char *s;
    uf_err_init(&e);
    rc = run_body(&e, f, arg);
    if (rc == 0) {
        s = (char *)malloc(3);
        strcpy(s, "OK");
        return s;
    }
    s = uf_err_code(&e);
    uf_err_free(&e);
    return s;
}

static void expect_code(const char *want, body_fn f, void *arg, int line)
{
    char *got = code_of(f, arg);
    CHECK(strcmp(got, want) == 0, "行 %d: 期待 %s 結果 %s", line, want, got);
    free(got);
}
#define EXPECT(want, f, arg) expect_code(want, f, arg, __LINE__)

/* ---- 端数処理・muldiv ---- */
static void b_rd(uf_ctx *c, void *a) { long long *p = (long long *)a; p[3] = uf_bz_round_div(c, p[0], p[1], (int)p[2]); }
static void b_md(uf_ctx *c, void *a) { long long *p = (long long *)a; p[4] = uf_muldiv(c, p[0], p[1], p[2], (int)p[3]); }

static long long rd(long long n, long long d, int m, const char *want_code)
{
    long long p[4] = {n, d, m, 0};
    EXPECT(want_code, b_rd, p);
    return p[3];
}

static long long md(long long a, long long b, long long c3, int m, const char *want_code)
{
    long long p[5] = {a, b, c3, m, 0};
    EXPECT(want_code, b_md, p);
    return p[4];
}

static void test_round(void)
{
    static const struct { long long n, d; long long want[5]; } cs[] = {
        {5, 2, {2, 3, 3, 2, 2}}, {7, 2, {3, 4, 4, 4, 3}}, {-5, 2, {-2, -3, -3, -2, -2}},
        {-7, 3, {-2, -2, -3, -2, -2}}, {6, 3, {2, 2, 2, 2, 2}}, {0, 7, {0, 0, 0, 0, 0}},
    };
    size_t i;
    int m;
    for (i = 0; i < sizeof cs / sizeof cs[0]; i++)
        for (m = 0; m < 5; m++) {
            long long v = rd(cs[i].n, cs[i].d, m, "OK");
            CHECK(v == cs[i].want[m], "round_div(%lld,%lld,%d)=%lld", cs[i].n, cs[i].d, m, v);
        }
    rd(1, 2, 5, "!INVALID");
    rd(1, 0, 0, "!INVALID");
}

static void test_muldiv(void)
{
    long long big = 1000000000000000000LL;
    CHECK(md(big, big, big, 0, "OK") == big, "10^36 / 10^18");
    CHECK(md(UF_I64_MAX, 3, 3, 0, "OK") == UF_I64_MAX, "最大");
    md(1LL << 62, 4, 2, 0, "!RANGE");
    CHECK(md(-5, 3, 5, 1, "OK") == -3, "-5*3/5");
    CHECK(md(1000, 1, 3, 2, "OK") == 334, "切り上げ");
    CHECK(md(-1000, 1, 3, 2, "OK") == -334, "負の切り上げ");
    md(1, 1, 0, 0, "!INVALID");
    CHECK(md(UF_I64_MAX, UF_I64_MAX, UF_I64_MAX, 3, "OK") == UF_I64_MAX, "最大の 3 乗の割り");
    md(UF_I64_MAX, UF_I64_MAX, 1, 0, "!RANGE");
}

/* ---- 多倍長 ---- */
static void b_big(uf_ctx *c, void *a)
{
    char **out = (char **)a;
    uf_big *x = uf_big_from_digits(c, "123456789012345678901234567890", 30), *y = uf_big_from_ll(c, -987654321);
    uf_big *q, *r;
    uf_big_divmod_floor(c, x, y, &q, &r);
    out[0] = uf_xstrdup(c, uf_big_to_str(c, uf_big_mul(c, x, y)));
    out[1] = uf_xstrdup(c, uf_big_to_str(c, q));
    out[2] = uf_xstrdup(c, uf_big_to_str(c, r));
    out[3] = uf_xstrdup(c, uf_big_to_str(c, uf_big_isqrt(c, uf_big_pow10(c, 41))));
}

static void test_big(void)
{
    char *out[4] = {NULL, NULL, NULL, NULL};
    uf_err e;
    int i, rc;
    uf_err_init(&e);
    rc = run_body(&e, b_big, out);
    CHECK(rc == 0, "big");
    if (rc == 0) {
        CHECK(strcmp(out[0], "-121932631124828532112482853211126352690") == 0, "mul %s", out[0]);
        CHECK(strcmp(out[1], "-124999998873437499902") == 0, "floor q %s", out[1]);
        CHECK(strcmp(out[2], "-412808652") == 0, "floor r %s", out[2]);
        CHECK(strcmp(out[3], "316227766016837933199") == 0, "isqrt %s", out[3]);
    }
    for (i = 0; i < 4; i++) uf_free(out[i]);
    uf_err_free(&e);
}

/* ---- 読み取り ---- */
static void b_int(uf_ctx *c, void *a)
{
    const char **p = (const char **)a;   /* p[0]=文字列 p[1]=hi（"" なら無し） p[2]="r" なら range_is_error */
    long long hi = p[1][0] ? atoll(p[1]) : UF_NOLIM_HI;
    (void)uf_parse_int(c, p[0], UF_NOLIM_LO, hi, "x", p[2][0] == 'r');
}

static void test_parse(void)
{
    static const char *const bad[] = {"+1", " 1", "１", "1_0", "", "-", "1234567890123456789"};
    size_t i;
    const char *ok[3] = {"-12", "", ""};
    EXPECT("OK", b_int, ok);
    for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
        const char *a[3];
        a[0] = bad[i]; a[1] = ""; a[2] = "";
        EXPECT("!INVALID@x", b_int, a);
    }
    {
        const char *a[3] = {"11", "10", "r"};
        EXPECT("!RANGE", b_int, a);
        a[2] = "";
        EXPECT("!INVALID@x", b_int, a);
    }
}

typedef struct { const char *s; int scale, neg; long long v; char *fmt; int trim; long long fv; } dec_arg;

static void b_dec(uf_ctx *c, void *a)
{
    dec_arg *d = (dec_arg *)a;
    d->v = uf_parse_decimal(c, d->s, d->scale, d->neg, NULL, 0);
}

static void b_fmt(uf_ctx *c, void *a)
{
    dec_arg *d = (dec_arg *)a;
    d->fmt = uf_xstrdup(c, uf_format_decimal(c, d->fv, d->scale, d->trim));
}

static void test_decimal(void)
{
    dec_arg d;
    static const char *const bad[] = {".5", "5.", "1e3", "１.5", "-1", "1.2345"};
    size_t i;
    memset(&d, 0, sizeof d);
    d.s = "1.5"; d.scale = 3;
    EXPECT("OK", b_dec, &d);
    CHECK(d.v == 1500, "1.5 → %lld", d.v);
    d.s = "-0.05"; d.neg = 1;
    EXPECT("OK", b_dec, &d);
    CHECK(d.v == -50, "-0.05 → %lld", d.v);
    d.neg = 0;
    for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
        d.s = bad[i];
        EXPECT("!INVALID", b_dec, &d);
    }
    {
        static const struct { long long v; int scale, trim; const char *want; } fs[] = {
            {-150, 2, 0, "-1.50"}, {150, 2, 1, "1.5"}, {200, 2, 1, "2"}, {0, 2, 0, "0.00"}, {5, 3, 0, "0.005"}, {-5, 0, 0, "-5"},
        };
        for (i = 0; i < sizeof fs / sizeof fs[0]; i++) {
            d.fv = fs[i].v; d.scale = fs[i].scale; d.trim = fs[i].trim; d.fmt = NULL;
            EXPECT("OK", b_fmt, &d);
            CHECK(d.fmt && strcmp(d.fmt, fs[i].want) == 0, "format_decimal(%lld,%d)=%s", fs[i].v, fs[i].scale, d.fmt ? d.fmt : "(null)");
            uf_free(d.fmt);
        }
    }
}

/* ---- spec ---- */
typedef struct { const char *text; const char *const *allowed; const char *const *required; const char *name; int dflt; long long got; } spec_arg;

static void b_spec(uf_ctx *c, void *a)
{
    spec_arg *s = (spec_arg *)a;
    uf_spec *sp = uf_spec_parse(c, s->text, s->allowed, s->required, NULL);
    if (s->name) s->got = uf_spec_int(c, sp, s->name, &(uf_int_opt){.has_def = s->dflt, .def = 5});
}

static void test_spec(void)
{
    static const char *const ab[] = {"a", "b", NULL}, *const a1[] = {"a", NULL};
    spec_arg s;
    memset(&s, 0, sizeof s);
    s.allowed = ab;
    s.text = "a=1;;b=;";
    EXPECT("OK", b_spec, &s);
    s.text = "a"; EXPECT("!INVALID@spec", b_spec, &s);
    s.text = "=1"; EXPECT("!INVALID@spec", b_spec, &s);
    s.text = "c=1"; EXPECT("!INVALID@c", b_spec, &s);
    s.text = "a=1;a=2"; EXPECT("!INVALID@a", b_spec, &s);
    s.allowed = a1; s.required = a1; s.text = ""; EXPECT("!INVALID@a", b_spec, &s);
    s.required = NULL; s.allowed = ab; s.text = "a= 1"; s.name = "a"; EXPECT("!INVALID@a", b_spec, &s);
    s.text = ""; s.dflt = 1; s.got = 0; EXPECT("OK", b_spec, &s);
    CHECK(s.got == 5, "既定値 %lld", s.got);
}

/* ---- 表・全角・UTF-8・SHA-256・ハッシュ表 ---- */
static void b_cols(uf_ctx *c, void *a)
{
    uf_rows *t = (uf_rows *)a;
    uf_need_columns(c, t, 2);
}

static void b_misc(uf_ctx *c, void *a)
{
    char **out = (char **)a;
    unsigned *cps;
    size_t n;
    uf_map *m = uf_map_new(c);
    int i;
    char key[16];
    void *v = NULL;
    out[0] = uf_xstrdup(c, uf_fullwidth_to_half(c, "ＡＢ　１２"));
    n = uf_utf8_decode(c, "aあ😀", &cps);
    out[1] = uf_xstrdup(c, uf_sprintf(c, "%lu %X %X %X", (unsigned long)n, cps[0], cps[1], cps[2]));
    out[2] = uf_xstrdup(c, uf_sha256_hex(c, (const unsigned char *)"abc", 3));
    out[3] = uf_xstrdup(c, uf_sha256_hex(c, (const unsigned char *)"", 0));
    for (i = 0; i < 1000; i++) {
        char *k = (char *)uf_alloc(c, 16);
        snprintf(k, 16, "k%d", i);
        uf_map_put(c, m, k, (void *)(size_t)(i + 1), NULL);
    }
    snprintf(key, sizeof key, "k%d", 777);
    v = uf_map_get(m, key);
    out[4] = uf_xstrdup(c, uf_sprintf(c, "%lu %lu %d", (unsigned long)uf_map_count(m), (unsigned long)(size_t)v, uf_map_has(m, "zz")));
    {   /* 長い入力の SHA-256（ブロックをまたぐ） */
        unsigned char *buf = (unsigned char *)uf_alloc(c, 1000);
        memset(buf, 'a', 1000);
        out[5] = uf_xstrdup(c, uf_sha256_hex(c, buf, 1000));
    }
}

static void test_misc(void)
{
    uf_row r1[1], r2[2];
    uf_rows t;
    char *cell1[2] = {(char *)"1", (char *)"2"}, *cell2[1] = {(char *)"1"};
    char *out[6] = {NULL, NULL, NULL, NULL, NULL, NULL};
    uf_err e;
    int i, rc;
    r2[0].cells = cell1; r2[0].n = 2;
    t.rows = r2; t.n = 1;
    EXPECT("OK", b_cols, &t);
    r1[0].cells = cell2; r1[0].n = 1;
    t.rows = r1; t.n = 1;
    EXPECT("!PROTOCOL", b_cols, &t);
    uf_err_init(&e);
    rc = run_body(&e, b_misc, out);
    CHECK(rc == 0, "misc");
    if (rc == 0) {
        CHECK(strcmp(out[0], "AB 12") == 0, "全角 %s", out[0]);
        CHECK(strcmp(out[1], "3 61 3042 1F600") == 0, "utf8 %s", out[1]);
        CHECK(strcmp(out[2], "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad") == 0, "sha abc %s", out[2]);
        CHECK(strcmp(out[3], "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855") == 0, "sha empty %s", out[3]);
        CHECK(strcmp(out[4], "1000 778 0") == 0, "map %s", out[4]);
        CHECK(strcmp(out[5], "41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3") == 0, "sha 1000a %s", out[5]);
    }
    for (i = 0; i < 6; i++) uf_free(out[i]);
    uf_err_free(&e);
}

/* ---- 小数の一覧 ---- */
static void b_sc(uf_ctx *c, void *a)
{
    char **out = (char **)a;
    char *items[3] = {(char *)"1.5", (char *)"2", (char *)"-0.25"};
    int S = 0, sc = 0;
    long long *v = uf_sc_parse_dlist(c, items, 3, 0, &S);
    out[0] = uf_xstrdup(c, uf_sprintf(c, "%d %lld %lld %lld", S, v[0], v[1], v[2]));
    out[1] = uf_xstrdup(c, uf_sc_fmt_dec(c, uf_sc_parse_dec(c, "-0.50", &sc), sc));
    out[2] = uf_xstrdup(c, uf_sprintf(c, "%lld", uf_sc_sqrt_ratio_round(c, uf_big_from_ll(c, 2), uf_big_from_ll(c, 1), 4, 1)));
    out[3] = uf_xstrdup(c, uf_sprintf(c, "%lld", uf_sc_div_round(c, uf_big_from_ll(c, 10), uf_big_from_ll(c, 3), 2, 1)));
}

static void test_scaled(void)
{
    char *out[4] = {NULL, NULL, NULL, NULL};
    uf_err e;
    int i, rc;
    uf_err_init(&e);
    rc = run_body(&e, b_sc, out);
    CHECK(rc == 0, "scaled");
    if (rc == 0) {
        CHECK(strcmp(out[0], "2 150 200 -25") == 0, "dlist %s", out[0]);
        CHECK(strcmp(out[1], "-0.50") == 0, "fmt %s", out[1]);
        CHECK(strcmp(out[2], "14142") == 0, "sqrt(2)*10^4 %s", out[2]);
        CHECK(strcmp(out[3], "333") == 0, "10/3*100 %s", out[3]);
    }
    for (i = 0; i < 4; i++) uf_free(out[i]);
    uf_err_free(&e);
}


/* ---- 誤りの種類の名前・多倍長の割り算の足し直し・UTF-8 の不正・ハッシュ表の上書き ---- */
static void b_throw_kind(uf_ctx *c, void *a) { uf_throw(c, *(int *)a, "loc", NULL); }

static void b_edge(uf_ctx *c, void *a)
{
    char **out = (char **)a;
    /* 2^96 ÷ (2^64 + 1): 商を 1 つ引きすぎて足し直す入力（商 4294967295・余り 18446744069414584321。Python の整数で確かめた） */
    uf_big *u = uf_big_from_digits(c, "79228162514264337593543950336", 29), *v = uf_big_from_digits(c, "18446744073709551617", 20);
    uf_big *q, *r;
    unsigned *cps;
    size_t n;
    uf_map *m = uf_map_new(c);
    void *old = NULL;
    uf_big_divmod_trunc(c, u, v, &q, &r);
    out[0] = uf_xstrdup(c, uf_sprintf(c, "%s %s", uf_big_to_str(c, q), uf_big_to_str(c, r)));
    /* 不正な UTF-8: 先頭が不正 (0xFF)・長すぎる表現 (E0 80 80)・サロゲート (ED A0 80)・U+10FFFF 超え (F4 90 80 80) は、1 バイトずつ U+FFFD */
    n = uf_utf8_decode(c, "\xFF" "a" "\xE0\x80\x80" "\xED\xA0\x80" "\xF4\x90\x80\x80", &cps);
    {
        size_t i;
        char *t = uf_strdup(c, "");
        for (i = 0; i < n; i++) t = uf_sprintf(c, "%s%X ", t, cps[i]);
        out[1] = uf_xstrdup(c, t);
    }
    uf_map_put(c, m, "k", (void *)(size_t)1, NULL);
    CHECK(uf_map_put(c, m, "k", (void *)(size_t)2, &old) == 1, "上書きは 1 を返す");
    out[2] = uf_xstrdup(c, uf_sprintf(c, "%lu %lu %lu", (unsigned long)(size_t)old, (unsigned long)(size_t)uf_map_get(m, "k"), (unsigned long)uf_map_count(m)));
}

static void test_edge(void)
{
    char *out[3] = {NULL, NULL, NULL};
    uf_err e;
    int i, rc, kinds[2] = {UF_ERR_NOMEM, 99};
    uf_err_init(&e);
    rc = run_body(&e, b_edge, out);
    CHECK(rc == 0, "edge");
    if (rc == 0) {
        CHECK(strcmp(out[0], "4294967295 18446744069414584321") == 0, "足し直し %s", out[0]);
        CHECK(strcmp(out[1], "FFFD 61 FFFD FFFD FFFD FFFD FFFD FFFD FFFD FFFD FFFD FFFD ") == 0, "不正な UTF-8 %s", out[1]);
        CHECK(strcmp(out[2], "1 2 1") == 0, "map 上書き %s", out[2]);
    }
    for (i = 0; i < 3; i++) uf_free(out[i]);
    uf_err_free(&e);
    /* 誤りの種類の名前と、種類ごとの既定の文言（NOMEM・知らない種類） */
    for (i = 0; i < 2; i++) {
        uf_err er;
        char *code;
        uf_err_init(&er);
        rc = run_body(&er, b_throw_kind, &kinds[i]);
        CHECK(rc != 0 && er.msg[0] != '\0', "種類 %d の文言", kinds[i]);
        code = uf_err_code(&er);
        CHECK(code && strcmp(code, i == 0 ? "!NOMEM@loc" : "!INVALID@loc") == 0, "種類 %d の名前 %s", kinds[i], code ? code : "(null)");
        free(code);
        uf_err_free(&er);
    }
    {   /* 知らない種類の誤りを手で作ると、名前は INTERNAL */
        uf_err er;
        char *code;
        uf_err_init(&er);
        er.kind = 99;
        code = uf_err_code(&er);
        CHECK(code && strcmp(code, "!INTERNAL") == 0, "知らない種類の名前 %s", code ? code : "(null)");
        free(code);
    }
    {   /* err を渡さない呼び出し（場所の文字列を捨てる）。NOMEM 以外の誤りで確かめる */
        int kind = UF_ERR_INVALID;
        CHECK(run_body(NULL, b_throw_kind, &kind) != 0, "err なしでも失敗は返る");
    }
}


/* ---- 呼び出し側の検査をすり抜けた引数への守り（共通部品に直接渡す） ---- */
static void b_guard(uf_ctx *c, void *a)
{
    int k = *(int *)a;
    static const char *const only_a[] = {"a", NULL};
    uf_big *one = uf_big_from_ll(c, 1), *zero = uf_big_from_ll(c, 0), *neg = uf_big_from_ll(c, -1), *q, *r;
    uf_spec *sp = uf_spec_parse(c, "", only_a, NULL, NULL);
    switch (k) {
    case 0: uf_check_i64(c, -UF_I64_MAX - 1); break;
    case 1: uf_check_long_arg(c, -UF_I64_MAX - 1); break;
    case 2: uf_check_round_mode(c, 5, 1); break;
    case 3: uf_check_round_mode(c, 4, 0); break;
    case 4: uf_check_round_mode(c, 4, 1); break;
    case 5: uf_muldiv_limit(c, 1, 1, 0, 0, UF_I64_MAX); break;
    case 6: uf_muldiv_limit(c, 1, 1, 1, 5, UF_I64_MAX); break;
    case 7: uf_muldiv_limit(c, 10, 10, 1, 0, 50); break;
    case 8: uf_muldiv_limit(c, -10, 10, 1, 0, 50); break;
    case 9: uf_pow10(c, -1); break;
    case 10: uf_pow10(c, 19); break;
    case 11: uf_bz_round_div(c, -UF_I64_MAX - 1, 1, 0); break;
    case 12: uf_big_divmod_trunc(c, one, zero, &q, &r); break;
    case 13: uf_big_round_div(c, one, neg, 0); break;
    case 14: uf_big_round_div(c, one, zero, 0); break;
    case 15: uf_big_round_div(c, one, one, 5); break;
    case 16: uf_big_isqrt(c, neg); break;
    case 17: uf_parse_decimal(c, "99999999999999999999", 0, 1, "w", 30); break;
    case 18: uf_spec_decimal(c, sp, "a", 0, 1, 0, 0, 18); break;
    case 19: { int sc; uf_sc_s_dec(c, sp, "a", &sc); } break;
    case 20: uf_sc_ck(c, -UF_I64_MAX - 1); break;
    case 21: uf_sc_rescale(c, UF_SC_SCALED_MAX, 0, 0); break;
    case 22: uf_alloc(c, (size_t)-1); break;
    case 23: (void)uf_muldiv_limit(c, 1190112520884487201LL, 31, 2, UF_RM_HALF_UP, UF_I64_MAX); break;
    default: break;
    }
}

static void test_guards(void)
{
    static const char *const want[] = {"!RANGE", "!INVALID", "!INVALID", "!INVALID", "OK", "!INVALID", "!INVALID", "!RANGE", "!RANGE", "!RANGE", "!RANGE",
                                       "!RANGE", "!INVALID", "!INVALID", "!INVALID", "!INVALID", "!INVALID", "!INVALID@w", "!INVALID@a", "!INVALID@a",
                                       "!RANGE", "!RANGE", "!NOMEM", "!RANGE"};
    int k;
    for (k = 0; k < (int)(sizeof want / sizeof *want); k++) {
        char *got = code_of(b_guard, &k);
        CHECK(strncmp(got, want[k], strlen(want[k])) == 0, "守り %d: 期待 %s 結果 %s", k, want[k], got);
        free(got);
    }
}

/* ---- 共通部品の分岐（NULL を渡してよい出力・端の値・空の入力）を直接たたく ---- */

static unsigned hash_fnv(const char *s)
{
    unsigned h = 2166136261u;
    for (; *s; s++) h = (h ^ (unsigned char)*s) * 16777619u;
    return h;
}

static int cmp_hk(const void *x, const void *y)
{
    const unsigned *a = (const unsigned *)x, *b = (const unsigned *)y;
    return a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0;
}

static void b_branches(uf_ctx *c, void *a)
{
    static const char *const only_a[] = {"a", NULL};
    static const long long vals[] = {0, 5, -5, 1LL << 40, -(1LL << 40), UF_I64_MAX, -UF_I64_MAX, -UF_I64_MAX - 1, 3, -3};
    size_t i, j, cap = 0;
    int zero_scale;
    uf_big *big = uf_big_from_ll(c, 1), *nbig = NULL, *zero = uf_big_from_ll(c, 0);
    uf_tb t;
    uf_rows rows;
    uf_map *m;
    uf_spec *sp;
    const char *p;
    char buf[8];
    void *old = NULL, *q;
    (void)a;
    /* 文脈 */
    CHECK(uf_alloc(c, 0) != NULL, "uf_alloc(0)");
    CHECK(uf_adopt(c, NULL) == NULL, "uf_adopt(NULL)");
    q = uf_xalloc(c, 0);
    CHECK(q != NULL, "uf_xalloc(0)");
    uf_chk(c, 1);
    CHECK(1, "uf_chk は正の値では何もしない");
    /* 大きい整数と long long の比べ（全部の組み合わせ） */
    for (i = 0; i < sizeof vals / sizeof *vals; i++)
        for (j = 0; j < sizeof vals / sizeof *vals; j++) {
            uf_big *x = uf_big_from_ll(c, vals[i]);
            int want = vals[i] < vals[j] ? -1 : vals[i] > vals[j] ? 1 : 0;
            CHECK(uf_big_cmp_ll(x, vals[j]) == want, "cmp_ll %lld %lld", vals[i], vals[j]);
        }
    nbig = uf_big_from_ll(c, 1);
    for (i = 0; i < 70; i++) nbig = uf_big_mul_ll(c, nbig, 2);   /* 2^70（4 つ以上の桁） */
    for (j = 0; j < sizeof vals / sizeof *vals; j++) {
        CHECK(uf_big_cmp_ll(nbig, vals[j]) == 1, "2^70 は大きい");
        CHECK(uf_big_cmp_ll(uf_big_neg(c, nbig), vals[j]) == -1, "-2^70 は小さい");
    }
    CHECK(uf_big_bitlen(zero) == 0 && uf_big_bitlen(big) == 1, "bitlen");
    CHECK(uf_bz_round_div(c, 7, 2, 3) == 4 && uf_big_cmp_ll(uf_big_round_div(c, big, big, 0), 1) == 0, "round_div");
    /* 小数の読み取り: 出力の欄は NULL でもよい */
    CHECK(uf_split_decimal("12", NULL, NULL, NULL, NULL, NULL) == 1, "整数");
    CHECK(uf_split_decimal("-12", NULL, NULL, NULL, NULL, NULL) == 1, "負の整数");
    CHECK(uf_split_decimal("1.5", NULL, NULL, NULL, NULL, NULL) == 1, "小数");
    CHECK(uf_split_decimal("1.5a", NULL, NULL, NULL, NULL, NULL) == 0, "小数の後ろの字");
    CHECK(uf_split_decimal("1.:", NULL, NULL, NULL, NULL, NULL) == 0, "小数点の後ろが数字の外");
    CHECK(uf_split_decimal("1./", NULL, NULL, NULL, NULL, NULL) == 0, "小数点の後ろが数字の外（下）");
    CHECK(uf_parse_decimal(c, "12", -1, 1, "w", 0) == 12, "scale が負なら 0");
    /* 1 つの値の読み取り */
    {
        int sc = 0;
        CHECK(uf_sc_parse_dec(c, "1.5", NULL) == 15 && uf_sc_parse_dec(c, "1.5", &sc) == 15 && sc == 1, "scale は NULL でもよい");
        sp = uf_spec_parse(c, "a=2.5", only_a, NULL, NULL);
        CHECK(uf_sc_s_dec(c, sp, "a", NULL) == 25, "s_dec の scale は NULL でもよい");
    }
    /* 桁をそろえる・件数の上限 */
    CHECK(uf_sc_parse_dlist(c, NULL, 0, 5, NULL) != NULL, "空の一覧（S も NULL でもよい）");
    {
        char *items[2];
        long long *out;
        int S = 0;
        items[0] = (char *)"1.5";
        items[1] = (char *)"2";
        out = uf_sc_parse_dlist(c, items, 2, 5, &S);
        CHECK(S == 1 && out[0] == 15 && out[1] == 20, "桁をそろえる");
        out = uf_sc_parse_dlist(c, items, 2, 0, &S);
        CHECK(out[1] == 20, "nmax が 0 以下なら既定");
        out = uf_sc_parse_dlist(c, items, 2, 2, NULL);
        CHECK(out[0] == 15, "S は NULL でもよい");
    }
    uf_sc_need_list(c, 2, 5);
    uf_sc_need_rows(c, 2, 5);
    uf_sc_need_list(c, 2, 0);
    uf_sc_need_rows(c, 2, 0);
    zero_scale = 0;
    CHECK(uf_sc_rescale(c, 5, 0, zero_scale) == 5 && uf_sc_rescale(c, -5, 0, 2) == -500, "rescale");
    /* spec */
    sp = uf_spec_parse(c, "a=2", only_a, NULL, NULL);
    CHECK(uf_spec_int(c, sp, "a", NULL) == 2, "spec_int の o は NULL でもよい");
    /* 表 */
    uf_tb_init(&t);
    uf_tb_addv(c, &t, NULL);
    uf_tb_add(c, &t, (char **)uf_alloc(c, sizeof(char *)), 0);
    uf_tb_addv(c, &t, "a", "b", NULL);
    uf_rows_out(c, &t, &rows);
    CHECK(rows.n == 3 && rows.rows[0].n == 0 && rows.rows[2].n == 2, "空の行を持つ表");
    uf_rows_free(&rows);
    /* UTF-8 */
    p = "\xF0\x80\x80\x80";
    CHECK(uf_utf8_next(&p) == 0xFFFD, "4 バイトの過長表現");
    p = "\xF4\x90\x80\x80";
    CHECK(uf_utf8_next(&p) == 0xFFFD, "U+10FFFF より大きい");
    p = "\xE0\x80\x80";
    CHECK(uf_utf8_next(&p) == 0xFFFD, "3 バイトの過長表現");
    p = "\xED\xA0\x80";
    CHECK(uf_utf8_next(&p) == 0xFFFD, "サロゲート");
    CHECK(uf_utf8_put(buf, 0xD800) == 3 && (unsigned char)buf[0] == 0xEF && (unsigned char)buf[1] == 0xBF && (unsigned char)buf[2] == 0xBD, "サロゲートは U+FFFD に直す");
    CHECK(uf_utf8_put(buf, 0x110000) == 3, "範囲の外は U+FFFD に直す");
    CHECK(uf_utf8_put(buf, 0xDFFF) == 3 && uf_utf8_put(buf, 0xE000) == 3, "サロゲートの端");
    /* 伸ばす */
    {
        size_t cp = 0;
        void *pp = uf_grow(c, NULL, &cp, 3, 4);
        CHECK(pp != NULL && cp == 8, "最初の確保");
        CHECK(uf_grow(c, pp, &cp, 8, 4) == pp, "足りていれば同じ");
        CHECK(uf_grow(c, pp, &cp, 100, 4) != pp && cp == 100, "倍より大きく伸ばす");
        cap = 0;
        pp = uf_grow(c, buf, &cap, 2, 1);
        CHECK(pp != NULL && pp != (void *)buf && cap == 8, "p があって cap が 0 なら写さない");
        cap = 4;
        CHECK(uf_grow(c, NULL, &cap, 2, 1) != NULL && cap == 8, "p が NULL なら cap があっても作り直す");
    }
    /* map */
    m = uf_map_new(c);
    CHECK(uf_map_put(c, m, "k", (void *)1, NULL) == 0 && uf_map_put(c, m, "k", (void *)2, NULL) == 1 && uf_map_get(m, "k") == (void *)2, "old は NULL でもよい");
    CHECK(uf_map_put(c, m, "k", (void *)3, &old) == 1 && old == (void *)2, "old を受け取る");
    {
        const char *k = NULL;
        void *v = NULL;
        uf_map_at(m, 0, NULL, NULL);
        uf_map_at(m, 0, &k, NULL);
        uf_map_at(m, 0, NULL, &v);
        CHECK(k && strcmp(k, "k") == 0 && v == (void *)3, "map_at");
    }
    {   /* ハッシュが同じで文字が違う 2 つのキー（FNV-1a の衝突を、9 文字の擬似乱数のキーから探す） */
        enum { NKEYS = 400000 };
        typedef struct { unsigned h; unsigned idx; } hk;
        hk *hv = (hk *)uf_alloc(c, NKEYS * sizeof(hk));
        char (*keys)[10] = (char (*)[10])uf_alloc(c, (size_t)NKEYS * 10);
        size_t n;
        long fx = -1, fy = -1;
        for (n = 0; n < NKEYS; n++) {
            unsigned long long v = (n + 1) * 6364136223846793005ULL + 1442695040888963407ULL;   /* 決まった並びの擬似乱数 */
            int d;
            for (d = 0; d < 9; d++) { keys[n][d] = (char)('a' + (v >> 33) % 26); v = v * 6364136223846793005ULL + 1442695040888963407ULL; }
            keys[n][9] = '\0';
            hv[n].h = hash_fnv(keys[n]);
            hv[n].idx = (unsigned)n;
        }
        qsort(hv, NKEYS, sizeof(hk), cmp_hk);
        for (n = 1; n < NKEYS; n++)
            if (hv[n].h == hv[n - 1].h) { fx = (long)hv[n - 1].idx; fy = (long)hv[n].idx; break; }
        CHECK(fx >= 0, "9 文字のキー %d 個の中に FNV-1a の衝突がある", (int)NKEYS);
        if (fx >= 0) {
            uf_map *m2 = uf_map_new(c);
            uf_map_put(c, m2, keys[fx], (void *)1, NULL);
            uf_map_put(c, m2, keys[fy], (void *)2, NULL);
            CHECK(uf_map_get(m2, keys[fx]) == (void *)1 && uf_map_get(m2, keys[fy]) == (void *)2 && uf_map_count(m2) == 2, "ハッシュが同じ別のキー");
        }
    }
}

static void b_spec_no_list(uf_ctx *c, void *a) { (void)a; (void)uf_spec_parse(c, "a=1", NULL, NULL, NULL); }
static void b_throw_buffer(uf_ctx *c, void *a) { (void)a; uf_throw(c, UF_ERR_BUFFER, NULL, NULL); }
static void b_throw_positive(uf_ctx *c, void *a) { (void)a; uf_throw(c, 1, NULL, NULL); }
static void b_longjmp_bare(uf_ctx *c, void *a) { (void)a; longjmp(c->jb, 1); }
static void b_chk_empty_msg(uf_ctx *c, void *a)
{
    uf_err *e = uf_cerr(c);
    (void)a;
    e->kind = UF_ERR_RANGE;
    e->msg[0] = '\0';
    uf_chk(c, UF_ERR_RANGE);
}
static void b_int_null(uf_ctx *c, void *a) { (void)a; (void)uf_parse_int(c, NULL, 0, 10, "w", 0); }
static void b_mode_neg(uf_ctx *c, void *a)
{
    uf_big *one = uf_big_from_ll(c, 1);
    int k = *(int *)a;
    if (k == 0) (void)uf_big_round_div(c, one, one, -1);
    else (void)uf_bz_round_div(c, 1, 1, -1);
}
static void b_rescale_neg(uf_ctx *c, void *a)
{
    int k = *(int *)a;
    if (k == 0) (void)uf_sc_rescale(c, -(UF_SC_SCALED_MAX - 1), 0, 1);       /* 繰り返しの中で負の側があふれる */
    else (void)uf_sc_rescale(c, -UF_SC_SCALED_MAX, 0, 0);                     /* 掛けずに負の側があふれる */
}

static void test_branches(void)
{
    int k;
    run_body(NULL, b_branches, NULL);
    EXPECT("!INVALID@a", b_spec_no_list, NULL);
    EXPECT("!INVALID", b_throw_buffer, NULL);
    EXPECT("!INVALID", b_throw_positive, NULL);
    EXPECT("!INVALID", b_longjmp_bare, NULL);
    EXPECT("!RANGE", b_chk_empty_msg, NULL);
    EXPECT("!INVALID@w", b_int_null, NULL);
    for (k = 0; k < 2; k++) {
        EXPECT("!INVALID", b_mode_neg, &k);
        EXPECT("!RANGE", b_rescale_neg, &k);
    }
}

int main(int argc, char **argv)
{
    (void)argc;
    (void)argv;
    printf("共通部品（C 版）\n");
    test_round();
    test_muldiv();
    test_big();
    test_parse();
    test_decimal();
    test_spec();
    test_misc();
    test_scaled();
    test_edge();
    test_guards();
    test_branches();
    printf("結果: 成功 %d / 失敗 %d\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
