/*
 * JP Hikari Kit 日付モジュール（C 版）のテスト
 *
 *   ./test_date <tests/vectors のパス>
 *
 * 全言語共通の正解表（tests/vectors の CSV）を読み、すべての行を照合する。
 * 失敗した行は内容を表示し、終了コード 1 で終わる。
 */
#include "oom.h"
#include "uf_date.h"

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

/* ---- CSV 読み込み（引用符なしの単純な形式だけ） ---------------------- */

#define MAX_COLS 10
#define MAX_LINE 512

typedef struct {
    FILE *fp;
    char line[MAX_LINE];
    char *cols[MAX_COLS];
    int ncols;
    int header_skipped;
} csv_reader;

static int csv_open(csv_reader *r, const char *name)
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
    return 1;
}

static int csv_next(csv_reader *r)
{
    while (fgets(r->line, sizeof r->line, r->fp)) {
        char *p = r->line;
        size_t n = strlen(p);
        while (n > 0 && (p[n - 1] == '\n' || p[n - 1] == '\r')) p[--n] = '\0';
        if (n == 0 || p[0] == '#') continue;
        if (!r->header_skipped) { r->header_skipped = 1; continue; }
        r->ncols = 0;
        r->cols[r->ncols++] = p;
        for (; *p; p++) {
            if (*p == ',' && r->ncols < MAX_COLS) { *p = '\0'; r->cols[r->ncols++] = p + 1; }
        }
        return 1;
    }
    return 0;
}

static void csv_close(csv_reader *r) { if (r->fp) fclose(r->fp); }

static int parse_ymd(const char *s, int *y, int *m, int *d)
{
    return sscanf(s, "%d-%d-%d", y, m, d) == 3;
}

static const char *err_name(int rc)
{
    switch (rc) {
    case UF_ERR_RANGE: return "RANGE";
    case UF_ERR_INVALID: return "INVALID";
    case UF_ERR_BUFFER: return "BUFFER";
    case UF_ERR_PARSE: return "PARSE";
    default: return "?";
    }
}

/* ---- 会社独自の休み（extra 列） ------------------------------------- */

typedef struct { long serials[32]; int n; } extra_days;

static void parse_extra(const char *s, extra_days *e)
{
    char buf[512];
    char *tok;
    e->n = 0;
    strncpy(buf, s, sizeof buf - 1);
    buf[sizeof buf - 1] = '\0';
    for (tok = strtok(buf, ";"); tok && e->n < 32; tok = strtok(NULL, ";")) {
        int y, m, d;
        if (parse_ymd(tok, &y, &m, &d)) e->serials[e->n++] = uf_to_serial(y, m, d);
    }
}

static int extra_closed(int y, int m, int d, void *ctx)
{
    const extra_days *e = (const extra_days *)ctx;
    long s = uf_to_serial(y, m, d);
    int i;
    for (i = 0; i < e->n; i++) if (e->serials[i] == s) return 1;
    return 0;
}

static uf_calendar make_cal(const char *flags, const char *extra, extra_days *buf)
{
    uf_calendar c = UF_CALENDAR_INIT((unsigned)atoi(flags));
    parse_extra(extra, buf);
    if (buf->n > 0) { c.is_closed = extra_closed; c.ctx = buf; }
    return c;
}

/* ---- 基本 ---------------------------------------------------------- */

static void test_basic(void)
{
    long s;
    int y, m, d;
    printf("基本\n");
    CHECK(uf_weekday(2026, 12, 8) == 2, "2026-12-08 は火曜");
    CHECK(uf_weekday(1970, 1, 1) == 4, "1970-01-01 は木曜");
    CHECK(uf_weekday(1, 1, 1) == 1, "0001-01-01 は月曜");
    CHECK(uf_weekday(2026, 2, 29) == UF_ERR_INVALID, "2026-02-29 は無い");
    CHECK(uf_date_valid(2024, 2, 29) == 1 && uf_date_valid(1900, 2, 29) == 0 && uf_date_valid(2000, 2, 29) == 1,
          "うるう年の判定");
    CHECK(uf_days_in_month(2026, 13) == UF_ERR_INVALID, "13 月は無い");
    /* 通算日の往復（全範囲を 1 日おきではなく 97 日おきに） */
    for (s = uf_to_serial(1, 1, 1); s <= uf_to_serial(9999, 12, 31); s += 97) {
        uf_from_serial(s, &y, &m, &d);
        if (uf_to_serial(y, m, d) != s || !uf_date_valid(y, m, d)) {
            CHECK(0, "通算日の往復が合わない: %ld", s);
            break;
        }
    }
    g_pass++;
    CHECK(uf_add_days(2026, 12, 31, 1, &y, &m, &d) == UF_OK && y == 2027 && m == 1 && d == 1, "大みそかの翌日");
    CHECK(uf_add_days(9999, 12, 31, 1, &y, &m, &d) == UF_ERR_RANGE, "9999 年を越えると RANGE");
    CHECK(uf_add_days(1, 1, 1, -1, &y, &m, &d) == UF_ERR_RANGE, "1 年より前は RANGE");
}

/* ---- 祝日（内閣府の表と全日照合） ------------------------------------ */

typedef struct { long serial; char name[64]; } holiday_row;

static void test_holidays(void)
{
    csv_reader r;
    holiday_row *rows = NULL;
    int n = 0, cap = 0, i = 0, max_year = 0, y, m, d, mismatches = 0;
    long s, first, last;

    printf("祝日（内閣府の表と全日照合）\n");
    if (!csv_open(&r, "holidays.csv")) return;
    while (csv_next(&r)) {
        if (n == cap) {
            cap = cap ? cap * 2 : 1024;
            rows = (holiday_row *)realloc(rows, sizeof *rows * (size_t)cap);
        }
        parse_ymd(r.cols[0], &y, &m, &d);
        rows[n].serial = uf_to_serial(y, m, d);
        strncpy(rows[n].name, r.cols[1], sizeof rows[n].name - 1);
        rows[n].name[sizeof rows[n].name - 1] = '\0';
        if (y > max_year) max_year = y;
        n++;
    }
    csv_close(&r);

    first = uf_to_serial(UF_HOLIDAY_MIN_YEAR, 1, 1);
    last = uf_to_serial(max_year, 12, 31);
    for (s = first; s <= last; s++) {
        const char *expect = NULL, *got;
        uf_from_serial(s, &y, &m, &d);
        while (i < n && rows[i].serial < s) i++;
        if (i < n && rows[i].serial == s) expect = rows[i].name;
        got = uf_holiday_name(y, m, d);
        if ((expect == NULL) != (got == NULL) || (expect && strcmp(expect, got) != 0)) {
            if (mismatches++ < 20)
                fprintf(stderr, "  NG %04d-%02d-%02d 期待=%s 結果=%s\n", y, m, d,
                        expect ? expect : "(なし)", got ? got : "(なし)");
            g_fail++;
        } else {
            g_pass++;
        }
        if (uf_is_holiday(y, m, d) != (expect != NULL)) {
            g_fail++;
            if (mismatches++ < 20) fprintf(stderr, "  NG uf_is_holiday %04d-%02d-%02d\n", y, m, d);
        }
    }
    printf("  %d 件の祝日・休日、%d〜%d 年の全 %ld 日を照合\n", n, UF_HOLIDAY_MIN_YEAR, max_year, last - first + 1);
    free(rows);

    CHECK(uf_is_holiday(1954, 12, 31) == UF_ERR_RANGE, "1954 年は範囲外");
    CHECK(uf_is_holiday(2100, 1, 1) == UF_ERR_RANGE, "2100 年は範囲外");
    CHECK(uf_holiday_name(2100, 1, 1) == NULL, "範囲外は NULL");
    CHECK(uf_is_holiday(2026, 2, 30) == UF_ERR_INVALID, "存在しない日");

    /* 公表前の年（予測）: 各年の祝日・休日の数がありえる範囲か */
    for (y = max_year + 1; y <= UF_HOLIDAY_MAX_YEAR; y++) {
        int cnt = 0, yy, mm, dd;
        for (s = uf_to_serial(y, 1, 1); s <= uf_to_serial(y, 12, 31); s++) {
            uf_from_serial(s, &yy, &mm, &dd);
            if (uf_holiday_name(yy, mm, dd)) cnt++;
        }
        CHECK(cnt >= 16 && cnt <= 22, "%d 年の祝日数 %d が想定外", y, cnt);
    }
    /* 予測の年の代表例 */
    CHECK(uf_holiday_name(2028, 1, 10) && strcmp(uf_holiday_name(2028, 1, 10), "成人の日") == 0, "2028 成人の日");
    CHECK(uf_holiday_name(2032, 9, 21) && strcmp(uf_holiday_name(2032, 9, 21), "休日") == 0,
          "2032-09-21 国民の休日（敬老の日と秋分の日の間）");
}

/* ---- 和暦 ---------------------------------------------------------- */

static void test_wareki(void)
{
    csv_reader r;
    char buf[64];
    int st, y, m, d, rc;
    printf("和暦の書式\n");
    if (!csv_open(&r, "wareki.csv")) return;
    while (csv_next(&r)) {
        parse_ymd(r.cols[0], &y, &m, &d);
        for (st = 0; st < 4; st++) {
            const char *expect = r.cols[1 + st];
            rc = uf_wareki_format(y, m, d, st, buf, sizeof buf);
            if (rc == UF_OK) CHECK(strcmp(buf, expect) == 0, "%s style=%d 期待=%s 結果=%s", r.cols[0], st, expect, buf);
            else CHECK(strcmp(err_name(rc), expect) == 0, "%s style=%d 期待=%s エラー=%s", r.cols[0], st, expect, err_name(rc));
        }
    }
    csv_close(&r);

    CHECK(uf_wareki_format(2019, 5, 1, UF_WAREKI_KANJI, buf, 10) == UF_ERR_BUFFER && buf[0] == '\0', "バッファ不足");
    CHECK(uf_wareki_format(2019, 5, 1, 9, buf, sizeof buf) == UF_ERR_INVALID, "不正な書式");
    {
        int era, ey;
        CHECK(uf_wareki_from_date(2019, 5, 1, &era, &ey) == UF_OK && era == UF_ERA_REIWA && ey == 1, "令和元年");
        CHECK(strcmp(uf_era_name(UF_ERA_SHOWA), "昭和") == 0 && uf_era_letter(UF_ERA_HEISEI) == 'H', "元号名");
        CHECK(uf_era_name(6) == NULL && uf_era_letter(0) == 0, "不正な元号");
        CHECK(uf_date_from_wareki(UF_ERA_SHOWA, 64, 1, 7, &y, &m, &d) == UF_OK && y == 1989, "昭和64年1月7日");
        CHECK(uf_date_from_wareki(UF_ERA_SHOWA, 64, 1, 8, &y, &m, &d) == UF_ERR_INVALID, "昭和64年1月8日は無い");
    }

    printf("和暦の読み取り\n");
    if (!csv_open(&r, "wareki_parse.csv")) return;
    while (csv_next(&r)) {
        const char *expect = r.ncols > 1 ? r.cols[1] : "";
        rc = uf_wareki_parse(r.cols[0], &y, &m, &d);
        if (rc == UF_OK) {
            snprintf(buf, sizeof buf, "%04d-%02d-%02d", y, m, d);
            CHECK(strcmp(buf, expect) == 0, "[%s] 期待=%s 結果=%s", r.cols[0], expect, buf);
        } else {
            CHECK(strcmp(err_name(rc), expect) == 0, "[%s] 期待=%s エラー=%s", r.cols[0], expect, err_name(rc));
        }
    }
    csv_close(&r);
    CHECK(uf_wareki_parse(NULL, &y, &m, &d) == UF_ERR_PARSE, "NULL は PARSE");
}

/* ---- 営業日 -------------------------------------------------------- */

static int same_date(const char *expect, int y, int m, int d)
{
    char buf[16];
    snprintf(buf, sizeof buf, "%04d-%02d-%02d", y, m, d);
    return strcmp(buf, expect) == 0;
}

/* 正解表の答えの欄: "RANGE"・"INVALID" ならそのエラー、日付ならその日付 */
static int expect_date(int rc, const char *expect, int y, int m, int d)
{
    if (strcmp(expect, "RANGE") == 0) return rc == UF_ERR_RANGE;
    if (strcmp(expect, "INVALID") == 0) return rc == UF_ERR_INVALID;
    return rc == UF_OK && same_date(expect, y, m, d);
}

static void test_business(void)
{
    csv_reader r;
    extra_days ex;
    uf_calendar cal;
    int y, m, d, oy, om, od, rc;

    printf("営業日\n");
    if (csv_open(&r, "bd_is.csv")) {
        while (csv_next(&r)) {
            cal = make_cal(r.cols[1], r.cols[2], &ex);
            parse_ymd(r.cols[0], &y, &m, &d);
            rc = uf_is_business_day(&cal, y, m, d);
            CHECK(strcmp(r.cols[3], "RANGE") == 0 ? rc == UF_ERR_RANGE
                  : strcmp(r.cols[3], "INVALID") == 0 ? rc == UF_ERR_INVALID : rc == atoi(r.cols[3]),
                  "is %s flags=%s 期待=%s 結果=%d", r.cols[0], r.cols[1], r.cols[3], rc);
        }
        csv_close(&r);
    }
    if (csv_open(&r, "bd_add.csv")) {
        while (csv_next(&r)) {
            cal = make_cal(r.cols[2], r.cols[3], &ex);
            parse_ymd(r.cols[0], &y, &m, &d);
            rc = uf_add_business_days(&cal, y, m, d, atoi(r.cols[1]), &oy, &om, &od);
            CHECK(expect_date(rc, r.cols[4], oy, om, od), "add %s n=%s flags=%s 期待=%s 結果=%04d-%02d-%02d rc=%d",
                  r.cols[0], r.cols[1], r.cols[2], r.cols[4], oy, om, od, rc);
        }
        csv_close(&r);
    }
    if (csv_open(&r, "bd_adjust.csv")) {
        while (csv_next(&r)) {
            cal = make_cal(r.cols[2], r.cols[3], &ex);
            parse_ymd(r.cols[0], &y, &m, &d);
            rc = uf_adjust_business_day(&cal, y, m, d, atoi(r.cols[1]), &oy, &om, &od);
            CHECK(expect_date(rc, r.cols[4], oy, om, od), "adjust %s mode=%s 期待=%s 結果=%04d-%02d-%02d rc=%d",
                  r.cols[0], r.cols[1], r.cols[4], oy, om, od, rc);
        }
        csv_close(&r);
    }
    if (csv_open(&r, "bd_count.csv")) {
        while (csv_next(&r)) {
            int fy, fm, fd, ty, tm, td;
            long cnt = -999;
            cal = make_cal(r.cols[2], r.cols[3], &ex);
            parse_ymd(r.cols[0], &fy, &fm, &fd);
            parse_ymd(r.cols[1], &ty, &tm, &td);
            rc = uf_count_business_days(&cal, fy, fm, fd, ty, tm, td, &cnt);
            CHECK(strcmp(r.cols[4], "RANGE") == 0 ? rc == UF_ERR_RANGE
                  : strcmp(r.cols[4], "INVALID") == 0 ? rc == UF_ERR_INVALID : (rc == UF_OK && cnt == atol(r.cols[4])),
                  "count %s〜%s flags=%s 期待=%s 結果=%ld rc=%d", r.cols[0], r.cols[1], r.cols[2], r.cols[4], cnt, rc);
        }
        csv_close(&r);
    }
    printf("締め日・支払日\n");
    if (csv_open(&r, "payment.csv")) {
        while (csv_next(&r)) {
            cal = make_cal(r.cols[5], r.cols[6], &ex);
            parse_ymd(r.cols[0], &y, &m, &d);
            rc = uf_payment_date(&cal, y, m, d, atoi(r.cols[1]), atoi(r.cols[2]), atoi(r.cols[3]), atoi(r.cols[4]),
                                 &oy, &om, &od);
            CHECK(expect_date(rc, r.cols[7], oy, om, od), "payment %s 締%s 後%s 払%s 寄%s 期待=%s 結果=%04d-%02d-%02d rc=%d",
                  r.cols[0], r.cols[1], r.cols[2], r.cols[3], r.cols[4], r.cols[7], oy, om, od, rc);
        }
        csv_close(&r);
    }

    printf("月の n 番目の営業日\n");
    if (csv_open(&r, "bd_nth.csv")) {
        while (csv_next(&r)) {
            cal = make_cal(r.cols[3], r.cols[4], &ex);
            rc = uf_nth_business_day(&cal, atoi(r.cols[0]), atoi(r.cols[1]), atoi(r.cols[2]), &oy, &om, &od);
            CHECK(expect_date(rc, r.cols[5], oy, om, od), "nth %s-%s n=%s 期待=%s 結果=%04d-%02d-%02d rc=%d",
                  r.cols[0], r.cols[1], r.cols[2], r.cols[5], oy, om, od, rc);
        }
        csv_close(&r);
    }

    /* エラー系 */
    {
        uf_calendar std = UF_CALENDAR_INIT(UF_CAL_STANDARD);
        uf_calendar all = UF_CALENDAR_INIT(0);
        long cnt;
        CHECK(uf_is_business_day(NULL, 2026, 1, 1) == UF_ERR_INVALID, "cal が NULL");
        CHECK(uf_is_business_day(&std, 2100, 1, 4) == UF_ERR_RANGE, "祝日の範囲外は RANGE");
        CHECK(uf_is_business_day(&all, 2100, 1, 4) == 1, "祝日を見ない設定なら範囲外でも可");
        CHECK(uf_add_business_days(&std, 2099, 12, 30, 5, &oy, &om, &od) == UF_ERR_RANGE, "途中で範囲外");
        CHECK(uf_adjust_business_day(&std, 2026, 12, 12, 9, &oy, &om, &od) == UF_ERR_INVALID, "不正な寄せ方");
        CHECK(uf_count_business_days(&std, 2026, 2, 30, 2026, 3, 1, &cnt) == UF_ERR_INVALID, "不正な日付");
        CHECK(uf_payment_date(&std, 2026, 1, 1, -1, 1, 0, 0, &oy, &om, &od) == UF_ERR_INVALID, "締め日が負");
    }
}

/* 毎日休みのカレンダー */
static int always_closed(int y, int m, int d, void *ctx)
{
    (void)y; (void)m; (void)d; (void)ctx;
    return 1;
}

static void test_never_open(void)
{
    uf_calendar c = {0, always_closed, NULL};
    int oy, om, od;
    CHECK(uf_add_business_days(&c, 2026, 1, 1, 1, &oy, &om, &od) == UF_ERR_INVALID, "営業日が無いカレンダーは INVALID");
}

/* ---- 年齢 ---------------------------------------------------------- */

static void test_age(void)
{
    csv_reader r;
    int by, bm, bd, y, m, d;
    printf("年齢\n");
    if (csv_open(&r, "age.csv")) {
        while (csv_next(&r)) {
            parse_ymd(r.cols[0], &by, &bm, &bd);
            parse_ymd(r.cols[1], &y, &m, &d);
            CHECK(uf_age(by, bm, bd, y, m, d) == atoi(r.cols[2]), "age %s %s 期待=%s", r.cols[0], r.cols[1], r.cols[2]);
        }
        csv_close(&r);
    }
    if (csv_open(&r, "school_entry.csv")) {
        while (csv_next(&r)) {
            parse_ymd(r.cols[0], &by, &bm, &bd);
            CHECK(uf_school_entry_year(by, bm, bd) == atoi(r.cols[1]), "school %s 期待=%s", r.cols[0], r.cols[1]);
        }
        csv_close(&r);
    }
    CHECK(uf_age(2026, 12, 9, 2026, 12, 8) == UF_ERR_INVALID, "生まれる前");
}
/* ---- 引数の誤り（NULL のカレンダー・存在しない日・列挙の外）。正解表の日付は読み取りの段階で弾かれる ---- */

static void test_bad_arguments(void)
{
    uf_calendar cal = {UF_CAL_STANDARD, NULL, NULL};
    int oy, om, od, wy, wm;
    long cnt;
    static const int bad[][3] = {{2026, 0, 1}, {2026, 13, 1}, {2026, 1, 0}, {2026, 2, 30}, {0, 1, 1}, {10000, 1, 1}};
    size_t i;
    CHECK(uf_is_business_day(NULL, 2026, 12, 10) == UF_ERR_INVALID, "is_business_day: NULL");
    CHECK(uf_add_business_days(NULL, 2026, 12, 10, 1, &oy, &om, &od) == UF_ERR_INVALID, "add: NULL");
    CHECK(uf_adjust_business_day(NULL, 2026, 12, 10, UF_ADJ_NONE, &oy, &om, &od) == UF_ERR_INVALID, "adjust: NULL");
    CHECK(uf_count_business_days(NULL, 2026, 12, 1, 2026, 12, 10, &cnt) == UF_ERR_INVALID, "count: NULL");
    CHECK(uf_payment_date(NULL, 2026, 12, 10, 0, 1, 0, UF_ADJ_NONE, &oy, &om, &od) == UF_ERR_INVALID, "payment: NULL");
    CHECK(uf_nth_business_day(NULL, 2026, 12, 1, &oy, &om, &od) == UF_ERR_INVALID, "nth: NULL");
    CHECK(uf_adjust_business_day(&cal, 2026, 12, 10, UF_ADJ_NONE - 1, &oy, &om, &od) == UF_ERR_INVALID, "adjust: 列挙の下");
    CHECK(uf_adjust_business_day(&cal, 2026, 12, 10, UF_ADJ_MODIFIED_PRECEDING + 1, &oy, &om, &od) == UF_ERR_INVALID, "adjust: 列挙の上");
    CHECK(uf_payment_date(&cal, 2026, 12, 10, 0, 1, 0, UF_ADJ_NONE - 1, &oy, &om, &od) == UF_ERR_INVALID, "payment: 列挙の下");
    CHECK(uf_payment_date(&cal, 2026, 12, 10, 0, 1, 0, UF_ADJ_MODIFIED_PRECEDING + 1, &oy, &om, &od) == UF_ERR_INVALID, "payment: 列挙の上");
    CHECK(uf_nth_business_day(&cal, 2026, 0, 1, &oy, &om, &od) == UF_ERR_INVALID, "nth: 月が 0");
    CHECK(uf_nth_business_day(&cal, 2026, 13, 1, &oy, &om, &od) == UF_ERR_INVALID, "nth: 月が 13");
    CHECK(uf_nth_business_day(&cal, 2026, 12, 0, &oy, &om, &od) == UF_ERR_INVALID, "nth: n が 0");
    for (i = 0; i < sizeof bad / sizeof bad[0]; i++) {
        int y = bad[i][0], m = bad[i][1], d = bad[i][2];
        CHECK(uf_is_business_day(&cal, y, m, d) == UF_ERR_INVALID, "is_business_day: %d-%d-%d", y, m, d);
        CHECK(uf_add_business_days(&cal, y, m, d, 1, &oy, &om, &od) == UF_ERR_INVALID, "add: %d-%d-%d", y, m, d);
        CHECK(uf_adjust_business_day(&cal, y, m, d, UF_ADJ_NONE, &oy, &om, &od) == UF_ERR_INVALID, "adjust: %d-%d-%d", y, m, d);
        CHECK(uf_count_business_days(&cal, y, m, d, 2026, 12, 10, &cnt) == UF_ERR_INVALID, "count 始め: %d-%d-%d", y, m, d);
        CHECK(uf_count_business_days(&cal, 2026, 12, 10, y, m, d, &cnt) == UF_ERR_INVALID, "count 終わり: %d-%d-%d", y, m, d);
        CHECK(uf_payment_date(&cal, y, m, d, 0, 1, 0, UF_ADJ_NONE, &oy, &om, &od) == UF_ERR_INVALID, "payment: %d-%d-%d", y, m, d);
        CHECK(uf_wareki_from_date(y, m, d, &wy, &wm) == UF_ERR_INVALID, "wareki_from_date: %d-%d-%d", y, m, d);
    }
}

/* 祝日の表の端（1955 年の初め・2099 年の終わり）では、前後の日が範囲の外になる（外は「祝日なし」とみなす） */
static void test_holiday_range_edges(void)
{
    CHECK(uf_holiday_name(2099, 12, 31) == NULL, "2099-12-31 は祝日でない（翌日は範囲の外）");
    CHECK(uf_holiday_name(1955, 1, 2) == NULL, "1955-01-02");
    CHECK(uf_holiday_name(1954, 12, 31) == NULL && uf_holiday_name(2100, 1, 1) == NULL, "範囲の外は NULL");
}

/* 和暦の読み取りは、空白（半角・タブ・復帰・改行・全角）を取り除いてから読む */
static void test_wareki_spaces(void)
{
    int y, m, d;
    CHECK(uf_wareki_parse("令和\t1年\r5月\n1日", &y, &m, &d) == UF_OK && y == 2019 && m == 5 && d == 1, "タブ・復帰・改行");
    CHECK(uf_wareki_parse("令和\xE3\x80\x80" "1年5月1日", &y, &m, &d) == UF_OK && y == 2019, "全角空白");
    CHECK(uf_wareki_parse("令和1年5月1日\xEF\xBC\x41", &y, &m, &d) == UF_ERR_PARSE, "EF BC 41（3 バイト目が範囲の外）は文字として残る");
    CHECK(uf_wareki_parse("令和1年5月1日\xEF\xBC\xC0", &y, &m, &d) == UF_ERR_PARSE, "EF BC C0（3 バイト目が範囲の外）は文字として残る");
}

int main(int argc, char **argv)
{
    if (argc > 1) g_dir = argv[1];
    test_basic();
    test_holidays();
    test_wareki();
    test_business();
    test_never_open();
    test_age();
    test_bad_arguments();
    test_wareki_spaces();
    test_holiday_range_edges();
    printf("\n結果: 成功 %d / 失敗 %d\n", g_pass, g_fail);
    return g_fail == 0 ? 0 : 1;
}
