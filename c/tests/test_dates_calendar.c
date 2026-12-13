/*
 * JP Hikari Kit 会社のカレンダー・祝日の一覧モジュール（C 版）のテスト
 *
 *   ./test_dates_calendar <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の dates_ext_calendar_*.tsv・dates_ext_holidays.tsv・dates_ext_hours.tsv）を、関数ごとに全行照合する。
 * どの関数にも 1 行以上あること、不一致が 0 件であることを見る。失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_dates_calendar.h"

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

static uf_cal_err g_err;

static void put_err(int rc)
{
    g_out[0] = '\0';
    put(rc == UF_ERR_RANGE ? "!RANGE" : rc == UF_ERR_INVALID ? "!INVALID" : rc == UF_ERR_PARSE ? "!PARSE" : "!INTERNAL");
    if (rc == UF_ERR_INVALID && g_err.has_where) { put("@"); put(g_err.where); }
}

/* 表のセル（\ ; | を \ で逃がす） */
static void put_cell(const char *s)
{
    char t[2];
    t[1] = '\0';
    for (; *s; s++) {
        if (*s == '\\' || *s == ';' || *s == '|') put("\\");
        t[0] = *s;
        put(t);
    }
}

static void put_table(const uf_table *tb)
{
    size_t r, c;
    for (r = 0; r < tb->nrows; r++) {
        if (r) put(";");
        for (c = 0; c < tb->ncols; c++) { if (c) put("|"); put_cell(tb->cells[r * tb->ncols + c]); }
    }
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
    int rc = 0, iv, closed;
    long long lv;
    uf_ymd d;
    char buf[256];
    uf_cal_err *E = &g_err;
    g_out[0] = '\0';
    g_err.has_where = 0;
    g_err.where[0] = '\0';

    if (strcmp(fn, "dates.calendar.normalize") == 0) {
        if ((rc = uf_cal_normalize(a[0], buf, sizeof buf, E)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.calendar.is_business_day") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_cal_is_business_day(x, a[1], &iv, E)) != 0) FAIL(rc);
        put(iv ? "true" : "false");
    } else if (strcmp(fn, "dates.calendar.closed_reason") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_cal_closed_reason(x, a[1], buf, sizeof buf, &closed, E)) != 0) FAIL(rc);
        put(closed ? buf : "!NULL");
    } else if (strcmp(fn, "dates.calendar.next_business_day") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_cal_next_business_day(x, a[1], &d, E)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calendar.prev_business_day") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_cal_prev_business_day(x, a[1], &d, E)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calendar.add_business_days") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_cal_add_business_days(x, arg_int(a[1]), a[2], &d, E)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calendar.adjust") == 0) {
        DATE_ARG(x, a[0]);
        if ((rc = uf_cal_adjust(x, (int)arg_int(a[1]), a[2], &d, E)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calendar.count_business_days") == 0) {
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_cal_count_business_days(x, y, a[2], &lv, E)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calendar.list_business_days") == 0) {
        uf_ymd *l;
        size_t n, i;
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_cal_list_business_days(x, y, a[2], &l, &n, E)) != 0) FAIL(rc);
        for (i = 0; i < n; i++) { if (i) put("|"); put_ymd(l[i]); }
        uf_calc_free(l);
    } else if (strcmp(fn, "dates.calendar.list_closed_days") == 0) {
        uf_table t;
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_cal_list_closed_days(x, y, a[2], &t, E)) != 0) FAIL(rc);
        put_table(&t);
        uf_table_free(&t);
    } else if (strcmp(fn, "dates.calendar.business_days_in_month") == 0) {
        if ((rc = uf_cal_business_days_in_month(arg_int(a[0]), arg_int(a[1]), a[2], &lv, E)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.calendar.nth_business_day") == 0) {
        if ((rc = uf_cal_nth_business_day(arg_int(a[0]), arg_int(a[1]), arg_int(a[2]), a[3], &d, E)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calendar.last_business_day") == 0) {
        if ((rc = uf_cal_last_business_day(arg_int(a[0]), arg_int(a[1]), a[2], &d, E)) != 0) FAIL(rc);
        put_ymd(d);
    } else if (strcmp(fn, "dates.calendar.add_business_minutes") == 0) {
        if ((rc = uf_cal_add_business_minutes(a[0], arg_int(a[1]), a[2], a[3], buf, sizeof buf, E)) != 0) FAIL(rc);
        put(buf);
    } else if (strcmp(fn, "dates.calendar.business_minutes_between") == 0) {
        if ((rc = uf_cal_business_minutes_between(a[0], a[1], a[2], a[3], &lv, E)) != 0) FAIL(rc);
        put_ll(lv);
    } else if (strcmp(fn, "dates.holidays.list_year") == 0) {
        uf_table t;
        if ((rc = uf_hol_list_year(arg_int(a[0]), &t)) != 0) FAIL(rc);
        put_table(&t);
        uf_table_free(&t);
    } else if (strcmp(fn, "dates.holidays.list_range") == 0) {
        uf_table t;
        DATE_ARG(x, a[0]); DATE_ARG(y, a[1]);
        if ((rc = uf_hol_list_range(x, y, &t)) != 0) FAIL(rc);
        put_table(&t);
        uf_table_free(&t);
    } else if (strcmp(fn, "dates.holidays.next_holiday") == 0) {
        const char *name;
        DATE_ARG(x, a[0]);
        if ((rc = uf_hol_next_holiday(x, &d, &name)) != 0) FAIL(rc);
        put_ymd(d);
        put("|");
        put_cell(name);
    } else {
        strcpy(g_out, "!UNKNOWN");
    }
}

static const char *const FNS[] = {
    "dates.calendar.normalize", "dates.calendar.is_business_day", "dates.calendar.closed_reason",
    "dates.calendar.next_business_day", "dates.calendar.prev_business_day", "dates.calendar.add_business_days",
    "dates.calendar.adjust", "dates.calendar.count_business_days", "dates.calendar.list_business_days",
    "dates.calendar.list_closed_days", "dates.calendar.business_days_in_month", "dates.calendar.nth_business_day",
    "dates.calendar.last_business_day", "dates.calendar.add_business_minutes",
    "dates.calendar.business_minutes_between", "dates.holidays.list_year", "dates.holidays.list_range",
    "dates.holidays.next_holiday",
};
#define NFNS (sizeof FNS / sizeof FNS[0])

static const char *const TABLES[] = {"dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv",
                                     "dates_ext_calendar_count.tsv", "dates_ext_holidays.tsv", "dates_ext_hours.tsv"};

static void test_vectors(void)
{
    size_t t, f;
    int per_fn[NFNS];
    int total = 0;
    memset(per_fn, 0, sizeof per_fn);
    CHECK(NFNS == 18, "関数の数 %lu", (unsigned long)NFNS);
    for (t = 0; t < sizeof TABLES / sizeof TABLES[0]; t++) {
        tsv_reader r;
        if (!tsv_open(&r, TABLES[t])) continue;
        while (tsv_next(&r)) {
            const char *fn = r.cols[0];
            for (f = 0; f < NFNS; f++) if (strcmp(FNS[f], fn) == 0) break;
            if (f == NFNS) { CHECK(0, "知らない関数 %s", fn); continue; }
            call(fn, r.cols + 1);
            CHECK(strcmp(g_out, r.cols[6]) == 0, "%s [%s|%s|%s|%s] 期待=[%.200s] 結果=[%.200s]", fn, r.cols[1], r.cols[2],
                  r.cols[3], r.cols[4], r.cols[6], g_out);
            per_fn[f]++;
            total++;
        }
        tsv_close(&r);
    }
    for (f = 0; f < NFNS; f++) CHECK(per_fn[f] > 0, "正解表に行がありません: %s", FNS[f]);
    CHECK(total > 1500, "行数 %d", total);
    printf("dates_calendar 正解表: %d 行（%lu 関数）\n", total, (unsigned long)NFNS);
}

/* 正解表に書けないもの: 場所つきの誤り・NULL の扱い・メモリを返す関数の使い方 */
static void test_api(void)
{
    uf_cal_err e;
    char buf[64];
    uf_ymd *l = NULL, d = {2026, 12, 10};
    uf_table t;
    size_t n = 0;
    int iv;
    CHECK(uf_cal_normalize("base=std;yearly=12-29..01-03,13-01", buf, sizeof buf, &e) == UF_ERR_INVALID && e.has_where
              && strcmp(e.where, "yearly:2") == 0, "場所つきの誤り");
    CHECK(uf_cal_normalize("=1", buf, sizeof buf, &e) == UF_ERR_INVALID && e.has_where && e.where[0] == '\0', "名前が空");
    CHECK(uf_cal_adjust(d, 9, "base=std", &d, &e) == UF_ERR_INVALID && !e.has_where, "列挙の誤りに場所は付かない");
    CHECK(uf_cal_normalize("base=std", buf, sizeof buf, NULL) == UF_OK && strcmp(buf, "base=std") == 0, "err は NULL でもよい");
    CHECK(uf_cal_normalize("base=std;weekly=wed", buf, 4, NULL) == UF_ERR_BUFFER, "バッファが小さい");
    CHECK(uf_cal_is_business_day(d, "base=std", &iv, &e) == UF_OK && iv == 1, "営業日");
    CHECK(uf_cal_list_business_days(d, d, "base=std;weekly=thu", &l, &n, &e) == UF_OK && l == NULL && n == 0, "空の一覧は NULL");
    CHECK(uf_cal_list_closed_days(d, d, "base=std", &t, &e) == UF_OK && t.nrows == 0 && t.cells == NULL, "空の表");
    uf_table_free(&t);
    CHECK(uf_hol_list_year(2026, &t) == UF_OK && t.nrows > 10 && t.ncols == 2, "祝日の表");
    uf_table_free(&t);
    CHECK(uf_hol_list_year(2100, &t) == UF_ERR_RANGE && t.cells == NULL, "範囲外");
}

/* 存在しない日（月・日・年が範囲の外）を引数に渡す。正解表の日付は読み取りの段階で弾かれるので、関数まで届かない */
static void test_invalid_ymd(void)
{
    static const uf_ymd bad[] = {{2026, 0, 1}, {2026, 13, 1}, {2026, 1, 0}, {2026, 2, 30}, {0, 1, 1}, {10000, 1, 1}};
    uf_ymd ok = {2026, 12, 10}, out, *l = NULL;
    uf_table t;
    uf_cal_err e;
    char buf[64];
    const char *name;
    long long cnt;
    size_t n = 0, i;
    int iv;
    for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
        uf_ymd b = bad[i];
        CHECK(uf_cal_is_business_day(b, "", &iv, &e) == UF_ERR_INVALID, "is_business_day %lu", (unsigned long)i);
        CHECK(uf_cal_closed_reason(b, "", buf, sizeof buf, &iv, &e) == UF_ERR_INVALID, "closed_reason");
        CHECK(uf_cal_next_business_day(b, "", &out, &e) == UF_ERR_INVALID, "next");
        CHECK(uf_cal_prev_business_day(b, "", &out, &e) == UF_ERR_INVALID, "prev");
        CHECK(uf_cal_add_business_days(b, 1, "", &out, &e) == UF_ERR_INVALID, "add");
        CHECK(uf_cal_adjust(b, 0, "", &out, &e) == UF_ERR_INVALID, "adjust");
        CHECK(uf_cal_count_business_days(b, ok, "", &cnt, &e) == UF_ERR_INVALID, "count from");
        CHECK(uf_cal_count_business_days(ok, b, "", &cnt, &e) == UF_ERR_INVALID, "count to");
        CHECK(uf_cal_list_business_days(b, ok, "", &l, &n, &e) == UF_ERR_INVALID, "list from");
        CHECK(uf_cal_list_business_days(ok, b, "", &l, &n, &e) == UF_ERR_INVALID, "list to");
        CHECK(uf_cal_list_closed_days(b, ok, "", &t, &e) == UF_ERR_INVALID, "closed from");
        CHECK(uf_cal_list_closed_days(ok, b, "", &t, &e) == UF_ERR_INVALID, "closed to");
        CHECK(uf_hol_list_range(b, ok, &t) == UF_ERR_INVALID, "holidays from");
        CHECK(uf_hol_list_range(ok, b, &t) == UF_ERR_INVALID, "holidays to");
        CHECK(uf_hol_next_holiday(b, &out, &name) == UF_ERR_INVALID, "next_holiday");
    }
}

/* 定義の中の空白（タブ・復帰・改行）は取り除く。誤りを返すとき err が NULL でもよい */
static void test_calendar_text_edges(void)
{
    char buf[64];
    uf_cal_err e;
    CHECK(uf_cal_normalize("weekly=\tsat,\r\nsun", buf, sizeof buf, &e) == UF_OK && strcmp(buf, "weekly=sat,sun") == 0, "タブ・復帰・改行");
    CHECK(uf_cal_normalize("x=1", buf, sizeof buf, NULL) == UF_ERR_INVALID, "err が NULL のまま誤りを返す");
    CHECK(uf_cal_normalize("yearly=01-01,yearly", buf, sizeof buf, NULL) == UF_ERR_INVALID, "場所つきの誤りでも err が NULL");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    test_vectors();
    test_api();
    test_invalid_ymd();
    test_calendar_text_edges();
    printf("dates_calendar: 合格 %d / 不合格 %d\n", g_pass, g_fail);
    return g_fail ? 1 : 0;
}
