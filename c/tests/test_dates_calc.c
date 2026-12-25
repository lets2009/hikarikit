/*
 * JP Hikari Kit 日付の計算モジュール（C 版）のテスト
 *
 *   ./test_dates_calc <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の dates_ext_calc_*.tsv）を、関数ごとに全行照合する。
 * どの関数にも 1 行以上あること、不一致が 0 件であることを見る。失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_dates_calc.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int g_pass = 0, g_fail = 0;
static const char *g_dir = "../tests/vectors";

#define CHECK(cond, ...)                                   \
    do {                                                   \
        if (cond) { g_pass++; }                            \
        else {                                             \
            g_fail++;                                      \
            fprintf(stderr, "  NG %s:%d: ", __FILE__, __LINE__); \
            fprintf(stderr, __VA_ARGS__);                  \
            fprintf(stderr, "\n");                         \
        }                                                  \
    } while (0)

#define MAX_COLS 8

/* ---- 正解表（TSV） ---- */
typedef struct {
    FILE *fp;
    char *line;
    size_t cap;
    char *cols[MAX_COLS];
    int ncols;
    int header_skipped;
} tsv_reader;

static int tsv_open(tsv_reader *r, const char *name)
{
    char path[1024];
    snprintf(path, sizeof path, "%s/%s", g_dir, name);
    memset(r, 0, sizeof *r);
    r->fp = fopen(path, "rb");
    if (!r->fp) {
        fprintf(stderr, "ファイルを開けません: %s\n", path);
        g_fail++;
        return 0;
    }
    r->cap = 4096;
    r->line = (char *)malloc(r->cap);
    return r->line != NULL;
}

static int read_line(tsv_reader *r)
{
    size_t len = 0;
    for (;;) {
        if (!fgets(r->line + len, (int)(r->cap - len), r->fp)) return len > 0;
        len += strlen(r->line + len);
        if (len > 0 && r->line[len - 1] == '\n') return 1;
        if (len + 1 >= r->cap) {
            char *nb = (char *)realloc(r->line, r->cap * 2);
            if (!nb) return 0;
            r->line = nb;
            r->cap *= 2;
        }
    }
}

/* 次の行。列は MAX_COLS 個まで（足りない列は空文字） */
static int tsv_next(tsv_reader *r)
{
    static char empty[1] = "";
    while (read_line(r)) {
        char *p = r->line;
        size_t n = strlen(p);
        int i;
        while (n > 0 && (p[n - 1] == '\n' || p[n - 1] == '\r')) p[--n] = '\0';
        if (p[0] == '#' || n == 0) continue;
        if (!r->header_skipped) { r->header_skipped = 1; continue; }
        r->ncols = 0;
        r->cols[r->ncols++] = p;
        for (; *p; p++) {
            if (*p == '\t' && r->ncols < MAX_COLS) { *p = '\0'; r->cols[r->ncols++] = p + 1; }
        }
        for (i = r->ncols; i < MAX_COLS; i++) r->cols[i] = empty;
        return 1;
    }
    return 0;
}

static void tsv_close(tsv_reader *r)
{
    if (r->fp) fclose(r->fp);
    free(r->line);
}

/* ---- 実行役の取り決めと同じ書き方の文字列にする ---- */
#define OUTSZ 400000
static char g_out[OUTSZ];

static void put(const char *s) { strncat(g_out, s, OUTSZ - strlen(g_out) - 1); }

static void put_err(int rc)
{
    g_out[0] = '\0';
    put(rc == UF_ERR_RANGE ? "!RANGE" : rc == UF_ERR_INVALID ? "!INVALID" : rc == UF_ERR_PARSE ? "!PARSE" : "!INTERNAL");
}

static void put_ymd(uf_ymd d)
{
    char t[32];
    sprintf(t, "%04d-%02d-%02d", d.y, d.m, d.d);
    put(t);
}

static void put_ll(long long v)
{
    char t[32];
    sprintf(t, "%lld", v);
    put(t);
}

/* 形が YYYY-MM-DD なら 1。存在しない日でも値は入る（呼ぶ側が INVALID にする） */
static int arg_date(const char *s, uf_ymd *d)
{
    if (strlen(s) != 10 || s[4] != '-' || s[7] != '-') return 0;
    d->y = atoi(s);
    d->m = atoi(s + 5);
    d->d = atoi(s + 8);
    return 1;
}

static long long arg_int(const char *s) { return atoll(s); }

#define DATE_ARG(var, s) uf_ymd var; do { if (!arg_date((s), &var)) { put_err(UF_ERR_INVALID); return; } \
    { long o_; int rc_ = uf_calc_ord_of(var, &o_); if (rc_) { put_err(rc_); return; } } } while (0)
#define FAIL(rc) do { put_err(rc); return; } while (0)

static void call(const char *fn, char **a)
{
    int rc = 0, iv;
    long long lv;
    uf_ymd d, d2;
    char buf[64];
    g_out[0] = '\0';

    if (strcmp(fn, "dates.calc.weekday") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_weekday(x, (int)arg_int(a[1]), &iv)) != 0) FAIL(rc);
        put_ll(iv);
    } else if (strcmp(fn, "dates.calc.weekday_name") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_weekday_name(x, (int)arg_int(a[1]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.calc.is_weekend") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_is_weekend(x, &iv)) != 0) FAIL(rc);
        put(iv ? "true" : "false");
    } else if (strcmp(fn, "dates.calc.next_weekday") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_next_weekday(x, (int)arg_int(a[1]), strcmp(a[2], "true") == 0, &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.prev_weekday") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_prev_weekday(x, (int)arg_int(a[1]), strcmp(a[2], "true") == 0, &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.nth_weekday") == 0) {
        if ((rc = uf_calc_nth_weekday(arg_int(a[0]), arg_int(a[1]), arg_int(a[2]), arg_int(a[3]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.add_days") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_add_days(x, arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.add_weeks") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_add_weeks(x, arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.add_months") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_add_months(x, arg_int(a[1]), (int)arg_int(a[2]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.add_years") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_add_years(x, arg_int(a[1]), (int)arg_int(a[2]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.add_ymd") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_add_ymd(x, arg_int(a[1]), arg_int(a[2]), arg_int(a[3]), (int)arg_int(a[4]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.diff_days") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_diff_days(x, y, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.diff_weeks") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_diff_weeks(x, y, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.diff_months") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_diff_months(x, y, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.diff_years") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_diff_years(x, y, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.diff_ymd") == 0) {
        long long v[3];
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_diff_ymd(x, y, v)) != 0) FAIL(rc);
        put_ll(v[0]); put("|"); put_ll(v[1]); put("|"); put_ll(v[2]);
    } else if (strcmp(fn, "dates.calc.first_of_month") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_first_of_month(x, &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.end_of_month") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_end_of_month(x, &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.days_in_month") == 0) {
        if ((rc = uf_calc_days_in_month(arg_int(a[0]), arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.is_leap_year") == 0) {
        if ((rc = uf_calc_is_leap_year(arg_int(a[0]), &iv)) != 0) FAIL(rc);
        put(iv ? "true" : "false");
    } else if (strcmp(fn, "dates.calc.day_of_year") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_day_of_year(x, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.add_year_month") == 0) {
        if ((rc = uf_calc_add_year_month(a[0], arg_int(a[1]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.calc.diff_year_month") == 0) {
        if ((rc = uf_calc_diff_year_month(a[0], a[1], &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.list_year_months") == 0) {
        char *l;
        size_t n, i;
        if ((rc = uf_calc_list_year_months(a[0], a[1], &l, &n)) != 0) FAIL(rc);
        for (i = 0; i < n; i++) { if (i) put("|"); put(l + i * 8); }
        uf_calc_free(l);
    } else if (strcmp(fn, "dates.calc.week_start") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_week_start(x, (int)arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.week_end") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_week_end(x, (int)arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.iso_week") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_iso_week(x, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.iso_week_year") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_iso_week_year(x, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.week_of_month") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_week_of_month(x, (int)arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.fiscal_year") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_fiscal_year(x, arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.fiscal_year_start") == 0) {
        if ((rc = uf_calc_fiscal_year_start(arg_int(a[0]), arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.fiscal_year_end") == 0) {
        if ((rc = uf_calc_fiscal_year_end(arg_int(a[0]), arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.fiscal_quarter") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_fiscal_quarter(x, arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.quarter_start") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_quarter_start(x, arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.quarter_end") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_quarter_end(x, arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calc.fiscal_half") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_fiscal_half(x, arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.overlaps") == 0) {
        DATE_ARG(p, a[0]); DATE_ARG(q, a[1]); DATE_ARG(r, a[2]); DATE_ARG(s, a[3]);
        if ((rc = uf_calc_overlaps(p, q, r, s, &iv)) != 0) FAIL(rc);
        put(iv ? "true" : "false");
    } else if (strcmp(fn, "dates.calc.overlap_days") == 0) {
        DATE_ARG(p, a[0]); DATE_ARG(q, a[1]); DATE_ARG(r, a[2]); DATE_ARG(s, a[3]);
        if ((rc = uf_calc_overlap_days(p, q, r, s, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calc.list_days") == 0) {
        uf_ymd *l;
        size_t n, i;
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_list_days(x, y, arg_int(a[2]), &l, &n)) != 0) FAIL(rc);
        for (i = 0; i < n; i++) { if (i) put("|"); put_ymd(l[i]); }
        uf_calc_free(l);
    } else if (strcmp(fn, "dates.calc.is_valid_date") == 0) {
        put(uf_calc_is_valid_date(a[0]) ? "true" : "false");
    } else if (strcmp(fn, "dates.wareki.era_of") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_era_of(x, buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.wareki.era_year") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_era_year(x, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.wareki.eras") == 0) {
        uf_table t;
        size_t r, c;
        if ((rc = uf_calc_eras(&t)) != 0) FAIL(rc);
        for (r = 0; r < t.nrows; r++) {
            if (r) put(";");
            for (c = 0; c < t.ncols; c++) { if (c) put("|"); put(t.cells[r * t.ncols + c]); }
        }
        uf_table_free(&t);
    } else if (strcmp(fn, "dates.wareki.to_seireki") == 0) {
        if ((rc = uf_calc_to_seireki(a[0], arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.wareki.year_from_code") == 0) {
        if ((rc = uf_calc_year_from_code(a[0], (int)arg_int(a[1]), &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.wareki.from_code") == 0) {
        if ((rc = uf_calc_from_code(a[0], (int)arg_int(a[1]), &d)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.wareki.to_code") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_to_code(x, (int)arg_int(a[1]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.wareki.code_to_ymd") == 0) {
        if ((rc = uf_calc_code_to_ymd(a[0], (int)arg_int(a[1]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.wareki.ymd_to_code") == 0) {
        if ((rc = uf_calc_ymd_to_code(a[0], (int)arg_int(a[1]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.wareki.format_with_rule") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_format_with_rule(x, (int)arg_int(a[1]), (int)arg_int(a[2]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.calc.eto_of_year") == 0) {
        if ((rc = uf_calc_eto_of_year(arg_int(a[0]), buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.calc.eto_of_day") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_calc_eto_of_day(x, buf, sizeof buf)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.ages.school_grade") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_calc_school_grade(x, y, &lv)) != 0) FAIL(rc);
        put_ll(lv);
    } else {
        strcpy(g_out, "!UNKNOWN");
    }
    (void)d2;
}

static const char *const FNS[] = {
    "dates.calc.weekday", "dates.calc.weekday_name", "dates.calc.is_weekend", "dates.calc.next_weekday",
    "dates.calc.prev_weekday", "dates.calc.nth_weekday", "dates.calc.add_days", "dates.calc.add_weeks",
    "dates.calc.add_months", "dates.calc.add_years", "dates.calc.add_ymd", "dates.calc.diff_days",
    "dates.calc.diff_weeks", "dates.calc.diff_months", "dates.calc.diff_years", "dates.calc.diff_ymd",
    "dates.calc.first_of_month", "dates.calc.end_of_month", "dates.calc.days_in_month", "dates.calc.is_leap_year",
    "dates.calc.day_of_year", "dates.calc.add_year_month", "dates.calc.diff_year_month",
    "dates.calc.list_year_months", "dates.calc.week_start", "dates.calc.week_end", "dates.calc.iso_week",
    "dates.calc.iso_week_year", "dates.calc.week_of_month", "dates.calc.fiscal_year",
    "dates.calc.fiscal_year_start", "dates.calc.fiscal_year_end", "dates.calc.fiscal_quarter",
    "dates.calc.quarter_start", "dates.calc.quarter_end", "dates.calc.fiscal_half", "dates.calc.overlaps",
    "dates.calc.overlap_days", "dates.calc.list_days", "dates.calc.is_valid_date", "dates.wareki.era_of",
    "dates.wareki.era_year", "dates.wareki.eras", "dates.wareki.to_seireki", "dates.wareki.year_from_code",
    "dates.wareki.from_code", "dates.wareki.to_code", "dates.wareki.code_to_ymd",
    "dates.wareki.ymd_to_code", "dates.wareki.format_with_rule", "dates.calc.eto_of_year",
    "dates.calc.eto_of_day", "dates.ages.school_grade",
};
#define NFNS (sizeof FNS / sizeof FNS[0])

static const char *const TABLES[] = {"weekday", "add", "diff", "month", "week", "fiscal", "period", "era"};

static void test_vectors(void)
{
    size_t t, f;
    int per_fn[NFNS];
    int total = 0;
    memset(per_fn, 0, sizeof per_fn);
    CHECK(NFNS == 53, "関数の数 %lu", (unsigned long)NFNS);
    for (t = 0; t < sizeof TABLES / sizeof TABLES[0]; t++) {
        tsv_reader r;
        char name[64];
        snprintf(name, sizeof name, "dates_ext_calc_%s.tsv", TABLES[t]);
        if (!tsv_open(&r, name)) continue;
        while (tsv_next(&r)) {
            const char *fn = r.cols[0];
            for (f = 0; f < NFNS; f++) if (strcmp(FNS[f], fn) == 0) break;
            if (f == NFNS) { CHECK(0, "知らない関数 %s（%s）", fn, name); continue; }
            call(fn, r.cols + 1);
            CHECK(strcmp(g_out, r.cols[6]) == 0, "%s [%s|%s|%s|%s|%s] 期待=[%s] 結果=[%s]", fn, r.cols[1], r.cols[2],
                  r.cols[3], r.cols[4], r.cols[5], r.cols[6], g_out);
            per_fn[f]++;
            total++;
        }
        tsv_close(&r);
    }
    for (f = 0; f < NFNS; f++) CHECK(per_fn[f] > 0, "正解表に行がありません: %s", FNS[f]);
    CHECK(total > 3000, "行数 %d", total);
    printf("dates_calc 正解表: %d 行（%lu 関数）\n", total, (unsigned long)NFNS);
}

/* 正解表に書けないもの: 通日・元号の内部表の検算と、メモリを返す関数の使い方 */
static void test_api(void)
{
    long o;
    uf_ymd d, *l = NULL;
    size_t n = 0;
    long long v[3];
    char *ym = NULL;
    uf_table t;
    const uf_calc_era_row *rows;
    size_t i, nrows;

    CHECK(uf_calc_to_ord(1, 1, 1) == 1 && uf_calc_to_ord(9999, 12, 31) == UF_CALC_MAX_ORD, "通日の端");
    CHECK(uf_calc_to_ord(1873, 1, 1) == uf_calc_wareki_min_ord() && uf_calc_to_ord(2099, 12, 31) == uf_calc_wareki_max_ord(),
          "和暦の範囲の通日");
    rows = uf_calc_era_rows(&nrows);
    CHECK(nrows == 5, "元号の数");
    {
        static const int ymd[5][2][3] = {
            {{1868, 1, 25}, {1912, 7, 29}}, {{1912, 7, 30}, {1926, 12, 24}}, {{1926, 12, 25}, {1989, 1, 7}},
            {{1989, 1, 8}, {2019, 4, 30}}, {{2019, 5, 1}, {0, 0, 0}}};
        for (i = 0; i < 5; i++) {
            CHECK(rows[i].first == uf_calc_to_ord(ymd[i][0][0], ymd[i][0][1], ymd[i][0][2]), "元号 %lu の初日", (unsigned long)i);
            if (i < 4) CHECK(rows[i].last == uf_calc_to_ord(ymd[i][1][0], ymd[i][1][1], ymd[i][1][2]), "元号 %lu の末日", (unsigned long)i);
        }
    }
    {   /* 全日の往復 */
        long x;
        int bad = 0;
        for (x = 1; x <= UF_CALC_MAX_ORD; x += 7) {
            long long y;
            int m, dd;
            uf_calc_from_ord(x, &y, &m, &dd);
            if (uf_calc_to_ord(y, m, dd) != x) bad++;
        }
        CHECK(bad == 0, "通日の往復で %d 件の不一致", bad);
    }
    d.y = 2026; d.m = 2; d.d = 30;
    CHECK(uf_calc_ord_of(d, &o) == UF_ERR_INVALID, "存在しない日は INVALID");
    d.d = 28;
    CHECK(uf_calc_ord_of(d, &o) == UF_OK, "存在する日");
    {   /* 一覧の確保と解放。失敗時は NULL */
        uf_ymd a = {2026, 1, 1}, b = {2026, 1, 3};
        CHECK(uf_calc_list_days(a, b, 127, &l, &n) == UF_OK && n == 3 && l && l[2].d == 3, "list_days");
        uf_calc_free(l);
        l = NULL;
        a.y = 1; a.m = 1; a.d = 1; b.y = 9999; b.m = 12; b.d = 31;
        CHECK(uf_calc_list_days(a, b, 127, &l, &n) == UF_ERR_RANGE && l == NULL && n == 0, "list_days の上限");
        CHECK(uf_calc_list_year_months("2026-01", "2026-12", &ym, &n) == UF_OK && n == 12 && strcmp(ym + 11 * 8, "2026-12") == 0,
              "list_year_months");
        uf_calc_free(ym);
        CHECK(uf_calc_list_year_months("2026-12", "2026-01", &ym, &n) == UF_OK && n == 0 && ym == NULL, "逆順は空");
    }
    {
        uf_ymd a = {2026, 1, 31}, b = {2027, 3, 1};
        CHECK(uf_calc_diff_ymd(a, b, v) == UF_OK && v[0] == 1 && v[1] == 1 && v[2] == 1, "diff_ymd");
    }
    CHECK(uf_calc_eras(&t) == UF_OK && t.nrows == 5 && t.ncols == 4 && strcmp(t.cells[4 * 4 + 3], "") == 0, "eras");
    uf_table_free(&t);
    CHECK(t.cells == NULL && t.nrows == 0, "uf_table_free で空になる");
    {
        char small[3];
        uf_ymd a = {2026, 12, 10};
        CHECK(uf_calc_weekday_name(a, 3, small, sizeof small) == UF_ERR_BUFFER && small[0] == '\0', "バッファが小さい");
    }
}

/* 存在しない日（月・日・年が範囲の外）を引数に渡す。正解表の日付は読み取りの段階で弾かれるので、関数まで届かない */
static void test_invalid_ymd(void)
{
    static const uf_ymd bad[] = {{2026, 0, 1}, {2026, 13, 1}, {2026, 1, 0}, {2026, 2, 30}, {0, 1, 1}, {10000, 1, 1}};
    const uf_ymd ok = {2026, 12, 10};
    uf_ymd out, *l = NULL;
    char buf[64];
    long long v, w3[3];
    size_t n = 0, i;
    int iv;
    uf_table_free(NULL);
    for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
        const uf_ymd b = bad[i];
#define INV(call) CHECK((call) == UF_ERR_INVALID, "%s（%lu 番目）", #call, (unsigned long)i)
        INV(uf_calc_weekday(b, 0, &iv));
        INV(uf_calc_weekday_name(b, 0, buf, sizeof buf));
        INV(uf_calc_is_weekend(b, &iv));
        INV(uf_calc_next_weekday(b, 1, 0, &out));
        INV(uf_calc_prev_weekday(b, 1, 0, &out));
        INV(uf_calc_add_days(b, 1, &out));
        INV(uf_calc_add_weeks(b, 1, &out));
        INV(uf_calc_add_months(b, 1, 0, &out));
        INV(uf_calc_add_years(b, 1, 0, &out));
        INV(uf_calc_add_ymd(b, 1, 1, 1, 0, &out));
        INV(uf_calc_diff_days(b, ok, &v));
        INV(uf_calc_diff_days(ok, b, &v));
        INV(uf_calc_diff_weeks(b, ok, &v));
        INV(uf_calc_diff_weeks(ok, b, &v));
        INV(uf_calc_diff_months(b, ok, &v));
        INV(uf_calc_diff_months(ok, b, &v));
        INV(uf_calc_diff_years(b, ok, &v));
        INV(uf_calc_diff_years(ok, b, &v));
        INV(uf_calc_diff_ymd(b, ok, w3));
        INV(uf_calc_diff_ymd(ok, b, w3));
        INV(uf_calc_first_of_month(b, &out));
        INV(uf_calc_end_of_month(b, &out));
        INV(uf_calc_day_of_year(b, &v));
        INV(uf_calc_week_start(b, 1, &out));
        INV(uf_calc_week_end(b, 1, &out));
        INV(uf_calc_iso_week(b, &v));
        INV(uf_calc_iso_week_year(b, &v));
        INV(uf_calc_week_of_month(b, 1, &v));
        INV(uf_calc_fiscal_year(b, 4, &v));
        INV(uf_calc_fiscal_quarter(b, 4, &v));
        INV(uf_calc_quarter_start(b, 4, &out));
        INV(uf_calc_quarter_end(b, 4, &out));
        INV(uf_calc_fiscal_half(b, 4, &v));
        INV(uf_calc_overlaps(b, ok, ok, ok, &iv));
        INV(uf_calc_overlaps(ok, b, ok, ok, &iv));
        INV(uf_calc_overlaps(ok, ok, b, ok, &iv));
        INV(uf_calc_overlaps(ok, ok, ok, b, &iv));
        INV(uf_calc_overlap_days(b, ok, ok, ok, &v));
        INV(uf_calc_overlap_days(ok, b, ok, ok, &v));
        INV(uf_calc_overlap_days(ok, ok, b, ok, &v));
        INV(uf_calc_overlap_days(ok, ok, ok, b, &v));
        INV(uf_calc_list_days(b, ok, 127, &l, &n));
        INV(uf_calc_list_days(ok, b, 127, &l, &n));
        INV(uf_calc_era_of(b, buf, sizeof buf));
        INV(uf_calc_era_year(b, &v));
        INV(uf_calc_eto_of_day(b, buf, sizeof buf));
        INV(uf_calc_school_grade(b, ok, &v));
        INV(uf_calc_school_grade(ok, b, &v));
#undef INV
    }
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    test_vectors();
    test_api();
    test_invalid_ymd();
    printf("dates_calc: 合格 %d / 不合格 %d\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
