/*
 * JP Hikari Kit 締め・支払い・契約の期間モジュール（C 版）  dates_terms
 * 使い方は include/uf_dates_terms.h。手本は Python 版 python/hikarikit/dates_terms/。
 */
#include "uf_dates_terms.h"

#include <stdio.h>
#include <string.h>

#include "uf_dates_calendar.h"
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_date_errors.h"
#include "uf_dates_calc_errors.h"
#include "uf_dates_calendar_errors.h"
#include "uf_dates_terms_errors.h"
#include "uf_look.h"
#include "uf_dates_terms_look.h"

typedef long long ll;

#define LIST_LIMIT 3700
#define MONTH_LIMIT 1200
#define RENEW_LIMIT 10000
#define TERM_MONTHS_MAX 12000
#define TERM_DAYS_MAX 3660000
#define SITE_DAYS_MAX 3650
#define SITE_MONTHS_MAX 120
#define MIN_ORD UF_CALC_MIN_ORD
#define MAX_ORD UF_CALC_MAX_ORD
#define AMOUNT_MAX 1000000000000LL
#define REC_SCAN_LIMIT 200000
#define REC_BACK 62
#define REC_BD_BUDGET 300000

/* ======================================================================
 * 内部の部品
 * ====================================================================== */

static long ord_of(uf_ctx *c, uf_ymd d)
{
    long o;
    uf_chk(c, uf_calc_ord_of(d, &o));
    return o;
}

static uf_ymd date_of(uf_ctx *c, ll n)
{
    uf_ymd d;
    uf_chk(c, uf_calc_date_of(n, &d));
    return d;
}

static ll chk(uf_ctx *c, ll n)
{
    if (n < MIN_ORD || n > MAX_ORD) uf_range_code(c, UF_DATE_E_DATE_OUT_OF_RANGE);
    return n;
}

static void ym_add(uf_ctx *c, ll y, int m, ll k, ll *y2, int *m2)
{
    uf_chk(c, uf_calc_ym_add(y, m, k, y2, m2));
}

static void parse_ym(uf_ctx *c, const char *s, ll *y, int *m)
{
    uf_chk(c, uf_calc_parse_ym(s, y, m));
}

static ll from_ord_y(ll n, int *m, int *d)
{
    ll y;
    uf_calc_from_ord((long)n, &y, m, d);
    return y;
}

static ll to_ord(ll y, int m, int d) { return (ll)uf_calc_to_ord(y, m, d); }

/* 全角英数を半角にして、空白（全角も）を全部取る */
static char *squash(uf_ctx *c, const char *text)
{
    char *s = uf_fullwidth_to_half(c, text), *r = uf_alloc(c, strlen(s) + 1);
    size_t i, k = 0;
    for (i = 0; s[i]; i++)
        if (!strchr(" \t\r\n", s[i])) r[k++] = s[i];
    r[k] = '\0';
    return r;
}

static int is_dig(char ch) { return ch >= '0' && ch <= '9'; }

static int sw(const char *s, size_t i, const char *w) { return strncmp(s + i, w, strlen(w)) == 0; }

/* s の i から ASCII の数字を読む。数字が無い・maxlen 桁を超えるときは PARSE */
static ll digits_at(uf_ctx *c, const char *s, size_t i, size_t maxlen, size_t *next)
{
    size_t j = i;
    ll v = 0;
    while (is_dig(s[j])) j++;
    if (j == i || j - i > maxlen) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    for (; i < j; i++) v = v * 10 + (s[i] - '0');
    *next = j;
    return v;
}

static ll close_of(ll y, int m, int cl)
{
    int dm = uf_calc_dim(y, m);
    return to_ord(y, m, (cl == 0 || cl >= dm) ? dm : cl);
}

/* n 日を含む締めの期間の締め日（通日） */
static ll closing_ord(uf_ctx *c, ll n, int cl)
{
    int m, d, m2;
    ll y = from_ord_y(n, &m, &d), e, y2;
    e = close_of(y, m, cl);
    if (n <= e) return e;
    ym_add(c, y, m, 1, &y2, &m2);
    return close_of(y2, m2, cl);
}

static void need_enum(uf_ctx *c, ll v, int lo, int hi)
{
    if (v < lo || v > hi) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "番号が不正です");
}

static void need_close(uf_ctx *c, ll cl)
{
    if (cl < 0 || cl > 31) uf_invalid_msg_code(c, UF_DATES_TERMS_E_BAD_CLOSING_DAY, NULL, "締め日は 0〜31 です（0 と 31 は月末）");
}

/* カレンダーの定義を読む（定義の誤りは INVALID@場所） */
static const uf_cal_def *load_cal(uf_ctx *c, const char *text)
{
    uf_cal_err e;
    int rc = 0;
    uf_cal_def *p = uf_cal_load(text, &rc, &e);
    if (!p) {
        if (rc == UF_ERR_INVALID) uf_invalid_code(c, uf_last_error_code(), e.has_where ? e.where : NULL);   /* カレンダーの番号のまま通す */
        uf_chk(c, rc);
        uf_range_code(c, uf_last_error_code());
    }
    return (const uf_cal_def *)uf_adopt(c, p);
}

static int is_bd(uf_ctx *c, const uf_cal_def *cal, ll n)
{
    int bd = 0;
    uf_chk(c, uf_cal_def_is_bd(cal, (long)n, &bd));
    return bd;
}

static ll step(uf_ctx *c, const uf_cal_def *cal, ll n, int dir)
{
    long r = 0;
    uf_chk(c, uf_cal_def_step(cal, (long)n, dir, &r));
    return r;
}

static int same_ym(ll a, ll b)
{
    int m1, m2, d;
    ll y1 = from_ord_y(a, &m1, &d), y2 = from_ord_y(b, &m2, &d);
    return y1 == y2 && m1 == m2;
}

/* 休みの日の寄せ方 */
static ll adjust_day(uf_ctx *c, const uf_cal_def *cal, ll n, int mode)
{
    ll f, p;
    if (mode == 0 || is_bd(c, cal, n)) return n;
    if (mode == 1) return step(c, cal, n, 1);
    if (mode == 2) return step(c, cal, n, -1);
    if (mode == 3) {
        f = step(c, cal, n, 1);
        return same_ym(f, n) ? f : step(c, cal, n, -1);
    }
    p = step(c, cal, n, -1);
    return same_ym(p, n) ? p : step(c, cal, n, 1);
}

/* dates_calc の add_months_ord と同じ（mode 0 月末に収める・1 あふれを翌月へ・2 月末は月末へ） */
static ll add_months_ord(uf_ctx *c, ll n, ll k, int mode)
{
    int m, d, m2, dm;
    ll y = from_ord_y(n, &m, &d), y2;
    ym_add(c, y, m, k, &y2, &m2);
    dm = uf_calc_dim(y2, m2);
    if (mode == 1 && d > dm) return to_ord(y2, m2, dm) + (d - dm);
    if (mode == 2 && d == uf_calc_dim(y, m)) return to_ord(y2, m2, dm);
    return to_ord(y2, m2, d < dm ? d : dm);
}

static uf_ymd *ymd_list(uf_ctx *c, const ll *ords, size_t n)
{
    uf_ymd *p;
    size_t i;
    if (n == 0) return NULL;
    p = (uf_ymd *)uf_xalloc(c, n * sizeof(uf_ymd));
    for (i = 0; i < n; i++) p[i] = date_of(c, ords[i]);
    return p;
}

/* ======================================================================
 * 締めと支払いの書き方
 * ====================================================================== */

typedef struct { int close, after, pay, has_days, days; } terms_t;

static int day31(ll v) { return v == 31 ? 0 : (int)v; }

static ll spec_i(uf_ctx *c, const uf_spec *sp, const char *name, ll lo, ll hi, int has_def, ll def)
{
    uf_int_opt o;
    memset(&o, 0, sizeof o);
    o.has_lo = 1; o.lo = lo; o.has_hi = 1; o.hi = hi;
    o.has_def = has_def; o.def = def;
    return uf_spec_int(c, sp, name, &o);
}

static terms_t spec_terms(uf_ctx *c, const char *text)
{
    static const char *const allowed[] = {"close", "after", "pay", "days", NULL};
    uf_spec *sp = uf_spec_parse(c, text, allowed, NULL, NULL);
    terms_t t;
    int close;
    memset(&t, 0, sizeof t);
    close = day31(spec_i(c, sp, "close", 0, 31, 0, 0));
    if (uf_spec_has(sp, "days")) {
        if (uf_spec_has(sp, "after")) uf_invalid_code(c, UF_DATES_TERMS_E_SPEC_KEY_NOT_ALLOWED, "after");
        if (uf_spec_has(sp, "pay")) uf_invalid_code(c, UF_DATES_TERMS_E_SPEC_KEY_NOT_ALLOWED, "pay");
        t.close = close;
        t.has_days = 1;
        t.days = (int)spec_i(c, sp, "days", 1, SITE_DAYS_MAX, 0, 0);
        return t;
    }
    t.after = (int)spec_i(c, sp, "after", 0, 120, 0, 0);
    t.pay = day31(spec_i(c, sp, "pay", 0, 31, 0, 0));
    t.close = close;
    return t;
}

static const char *const KA[] = {"か", "ヶ", "ケ", "カ", "ヵ", "箇"};
static const char *const PAY_SUFFIX[] = {"お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込"};

static size_t ka_len(const char *s, size_t j)
{
    size_t i;
    for (i = 0; i < sizeof KA / sizeof KA[0]; i++)
        if (sw(s, j, KA[i])) return strlen(KA[i]);
    return 0;
}

static int pay_suffix_ok(const char *rest)
{
    size_t i;
    if (*rest == '\0') return 1;
    for (i = 0; i < sizeof PAY_SUFFIX / sizeof PAY_SUFFIX[0]; i++)
        if (strcmp(rest, PAY_SUFFIX[i]) == 0) return 1;
    return 0;
}

/* 月末日・月末・末日・末・N日 を読む（日・0 は月末）。読めなければ 0 */
static int day_at(uf_ctx *c, const char *s, size_t i, int *day, size_t *next)
{
    static const char *const W[] = {"月末日", "月末", "末日", "末"};
    size_t k;
    for (k = 0; k < 4; k++)
        if (sw(s, i, W[k])) { *day = 0; *next = i + strlen(W[k]); return 1; }
    if (is_dig(s[i])) {
        size_t j;
        ll n = digits_at(c, s, i, 3, &j);
        if (sw(s, j, "日")) {
            if (n < 1 || n > 31) uf_invalid_msg_code(c, UF_DATES_TERMS_E_BAD_CLOSING_DAY, NULL, "日は 1〜31 です");
            *day = day31(n);
            *next = j + strlen("日");
            return 1;
        }
    }
    return 0;
}

static terms_t phrase_pay(uf_ctx *c, const char *s, size_t i, int close, int after)
{
    terms_t t;
    int pay;
    size_t j;
    if (!day_at(c, s, i, &pay, &j)) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    if (!pay_suffix_ok(s + j)) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    memset(&t, 0, sizeof t);
    t.close = close; t.after = after; t.pay = pay;
    return t;
}

static char *replace_all(uf_ctx *c, const char *s, const char *from, const char *to)
{
    uf_sb b;
    size_t fl = strlen(from);
    uf_sb_init(c, &b);
    while (*s) {
        if (strncmp(s, from, fl) == 0) { uf_sb_put(c, &b, to); s += fl; }
        else { uf_sb_putc(c, &b, *s); s++; }
    }
    return (char *)uf_sb_str(c, &b);
}

static terms_t phrase_terms(uf_ctx *c, const char *text)
{
    static const char *const WN[] = {"翌々月", "翌翌月", "翌月", "当月"};
    static const int WA[] = {2, 2, 1, 0};
    char *s = replace_all(c, squash(c, text), "〆", "締め");
    size_t i, j, k;
    int close;
    if (sw(s, 0, "毎月")) s += strlen("毎月");
    if (!day_at(c, s, 0, &close, &i)) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    if (sw(s, i, "締め")) i += strlen("締め");
    else if (sw(s, i, "締")) i += strlen("締");
    else uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    if (is_dig(s[i])) {
        ll n = digits_at(c, s, i, 4, &j);
        if (sw(s, j, "日") && (sw(s, j + strlen("日"), "後") || sw(s, j + strlen("日"), "サイト"))) {
            terms_t t;
            if (n < 1 || n > SITE_DAYS_MAX) uf_invalid_msg_code(c, UF_DATES_TERMS_E_BAD_TERM_LENGTH, NULL, "日数は 1〜3650 です");
            j += strlen("日");
            j += sw(s, j, "後") ? strlen("後") : strlen("サイト");
            if (!pay_suffix_ok(s + j)) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
            memset(&t, 0, sizeof t);
            t.close = close; t.has_days = 1; t.days = (int)n;
            return t;
        }
        {
            size_t kl = ka_len(s, j);
            if (kl && sw(s, j + kl, "月後")) {
                if (n < 1 || n > 120) uf_invalid_msg_code(c, UF_DATES_TERMS_E_BAD_TERM_LENGTH, NULL, "月数は 1〜120 です");
                i = j + kl + strlen("月後");
                if (sw(s, i, "の")) i += strlen("の");
                return phrase_pay(c, s, i, close, (int)n);
            }
        }
    }
    for (k = 0; k < 4; k++)
        if (sw(s, i, WN[k])) return phrase_pay(c, s, i + strlen(WN[k]), close, WA[k]);
    uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
}

static terms_t read_terms(uf_ctx *c, const char *text)
{
    return strchr(text, '=') ? spec_terms(c, text) : phrase_terms(c, text);
}

static char *terms_spec(uf_ctx *c, const terms_t *t)
{
    if (t->has_days) return uf_sprintf(c, "close=%d;days=%d", t->close, t->days);
    return uf_sprintf(c, "close=%d;after=%d;pay=%d", t->close, t->after, t->pay);
}

static char *terms_japanese(uf_ctx *c, const terms_t *t)
{
    static const char *const A[] = {"当月", "翌月", "翌々月"};
    char *cs = t->close == 0 ? uf_strdup(c, "月末") : uf_sprintf(c, "%d日", t->close), *ps, *as;
    if (t->has_days) return uf_sprintf(c, "%s締め%d日後払い", cs, t->days);
    ps = t->pay == 0 ? uf_strdup(c, "末") : uf_sprintf(c, "%d日", t->pay);
    as = t->after <= 2 ? uf_strdup(c, A[t->after]) : uf_sprintf(c, "%dか月後の", t->after);
    return uf_sprintf(c, "%s締め%s%s払い", cs, as, ps);
}

/* y 年 m 月の締めの期間の初日（前の月の締め日の翌日） */
static ll prev_close_next_day(uf_ctx *c, ll y, int m, int cl)
{
    ll py;
    int pm;
    if (y == 1 && m == 1) {
        if (cl == 0 || cl >= 31) return 1;
        uf_range_msg_code(c, UF_DATE_E_DATE_OUT_OF_RANGE, "0001-01 より前の締め日は扱えません");
    }
    ym_add(c, y, m, -1, &py, &pm);
    return close_of(py, pm, cl) + 1;
}

static ll pay_ord(uf_ctx *c, ll n, const terms_t *t)
{
    ll e = closing_ord(c, n, t->close), y, y2;
    int m, d, m2;
    if (t->has_days) return chk(c, e + t->days);
    y = from_ord_y(e, &m, &d);
    ym_add(c, y, m, t->after, &y2, &m2);
    return close_of(y2, m2, t->pay);
}

static void need_naming(uf_ctx *c, ll cl, int naming)
{
    if (naming == 1 && cl > 28) uf_invalid_msg_code(c, UF_DATES_TERMS_E_NAMING_CLOSING_DAY, NULL, "期間の始まりの月で名づけるのは締め日 0〜28 だけです");
}

static int uf_dates_terms_parse_body(uf_err *err, const char *text, char **out)
{
    UF_BEGIN(c, err);
    terms_t t;
    *out = NULL;
    t = read_terms(&c, text);
    *out = uf_xstrdup(&c, terms_spec(&c, &t));
    return UF_END(c, err);
}

int uf_dates_terms_parse(uf_err *err, const char *text, char **out)
{
    int rc = uf_dates_terms_parse_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_PARSE, "s", text);
    return rc;
}

static int uf_dates_terms_format_body(uf_err *err, const char *text, char **out)
{
    UF_BEGIN(c, err);
    terms_t t;
    *out = NULL;
    t = read_terms(&c, text);
    *out = uf_xstrdup(&c, terms_japanese(&c, &t));
    return UF_END(c, err);
}

int uf_dates_terms_format(uf_err *err, const char *text, char **out)
{
    int rc = uf_dates_terms_format_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_FORMAT, "s", text);
    return rc;
}

static int uf_dates_terms_closing_date_body(uf_err *err, uf_ymd date, long long closing_day, uf_ymd *out)
{
    UF_BEGIN(c, err);
    uf_ymd r;
    need_close(&c, closing_day);
    r = date_of(&c, closing_ord(&c, ord_of(&c, date), (int)closing_day));
    *out = r;
    return UF_END(c, err);
}

int uf_dates_terms_closing_date(uf_err *err, uf_ymd date, long long closing_day, uf_ymd *out)
{
    int rc = uf_dates_terms_closing_date_body(err, date, closing_day, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_CLOSING_DATE, "dl", (long long)closing_day);
    return rc;
}

static int uf_dates_terms_closing_period_body(uf_err *err, uf_ymd date, long long closing_day, uf_ymd out[2])
{
    UF_BEGIN(c, err);
    ll e, y;
    int m, d;
    uf_ymd a, b;
    need_close(&c, closing_day);
    e = closing_ord(&c, ord_of(&c, date), (int)closing_day);
    y = from_ord_y(e, &m, &d);
    a = date_of(&c, prev_close_next_day(&c, y, m, (int)closing_day));
    b = date_of(&c, e);
    out[0] = a;
    out[1] = b;
    return UF_END(c, err);
}

int uf_dates_terms_closing_period(uf_err *err, uf_ymd date, long long closing_day, uf_ymd out[2])
{
    int rc = uf_dates_terms_closing_period_body(err, date, closing_day, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_CLOSING_PERIOD, "dl", (long long)closing_day);
    return rc;
}

static int uf_dates_terms_closing_dates_body(uf_err *err, const char *from_ym, const char *to_ym, int closing_day, uf_ymd **out, size_t *n)
{
    UF_BEGIN(c, err);
    ll ya, yb, cnt, k, *ords;
    int ma, mb;
    *out = NULL;
    *n = 0;
    parse_ym(&c, from_ym, &ya, &ma);
    parse_ym(&c, to_ym, &yb, &mb);
    need_close(&c, closing_day);
    cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1;
    if (cnt > MONTH_LIMIT) uf_range_msg_code(&c, UF_DATES_TERMS_E_TOO_MANY_MONTHS, "月の一覧は 1200 か月までです");
    if (cnt < 0) cnt = 0;
    ords = (ll *)uf_alloc(&c, (size_t)cnt * sizeof(ll) + 1);
    for (k = 0; k < cnt; k++) {
        ll y;
        int m;
        ym_add(&c, ya, ma, k, &y, &m);
        ords[k] = close_of(y, m, closing_day);
        (void)date_of(&c, ords[k]);
    }
    *out = ymd_list(&c, ords, (size_t)cnt);
    *n = (size_t)cnt;
    return UF_END(c, err);
}

int uf_dates_terms_closing_dates(uf_err *err, const char *from_ym, const char *to_ym, int closing_day, uf_ymd **out,
                                 size_t *n)
{
    int rc = uf_dates_terms_closing_dates_body(err, from_ym, to_ym, closing_day, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_CLOSING_DATES, "ssi", from_ym, to_ym, (int)closing_day);
    return rc;
}

static int uf_dates_terms_fiscal_month_body(uf_err *err, uf_ymd date, int closing_day, int naming, char **out)
{
    UF_BEGIN(c, err);
    ll y;
    int m, d;
    char buf[16];
    *out = NULL;
    need_enum(&c, naming, 0, 1);
    need_close(&c, closing_day);
    need_naming(&c, closing_day, naming);
    y = from_ord_y(closing_ord(&c, ord_of(&c, date), closing_day), &m, &d);
    if (naming == 1 && closing_day != 0) {
        ll y2;
        int m2;
        ym_add(&c, y, m, -1, &y2, &m2);
        y = y2; m = m2;
    }
    uf_calc_fmt_ym(y, m, buf);
    *out = uf_xstrdup(&c, buf);
    return UF_END(c, err);
}

int uf_dates_terms_fiscal_month(uf_err *err, uf_ymd date, int closing_day, int naming, char **out)
{
    int rc = uf_dates_terms_fiscal_month_body(err, date, closing_day, naming, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_FISCAL_MONTH, "dii", (int)closing_day, (int)naming);
    return rc;
}

static int uf_dates_terms_fiscal_month_range_body(uf_err *err, const char *ym, int closing_day, int naming, uf_ymd out[2])
{
    UF_BEGIN(c, err);
    ll y;
    int m;
    uf_ymd a, b;
    need_enum(&c, naming, 0, 1);
    parse_ym(&c, ym, &y, &m);
    need_close(&c, closing_day);
    need_naming(&c, closing_day, naming);
    if (naming == 1 && closing_day != 0) {
        ll y2;
        int m2;
        ym_add(&c, y, m, 1, &y2, &m2);
        a = date_of(&c, close_of(y, m, closing_day) + 1);
        b = date_of(&c, close_of(y2, m2, closing_day));
    } else {
        a = date_of(&c, prev_close_next_day(&c, y, m, closing_day));
        b = date_of(&c, close_of(y, m, closing_day));
    }
    out[0] = a;
    out[1] = b;
    return UF_END(c, err);
}

int uf_dates_terms_fiscal_month_range(uf_err *err, const char *ym, int closing_day, int naming, uf_ymd out[2])
{
    int rc = uf_dates_terms_fiscal_month_range_body(err, ym, closing_day, naming, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_FISCAL_MONTH_RANGE, "sii", ym, (int)closing_day, (int)naming);
    return rc;
}

static int uf_dates_terms_payment_date_body(uf_err *err, uf_ymd date, const char *terms, const char *calendar, int adjust, uf_ymd *out)
{
    UF_BEGIN(c, err);
    terms_t t;
    const uf_cal_def *cal;
    uf_ymd r;
    need_enum(&c, adjust, 0, 4);
    t = read_terms(&c, terms);
    cal = load_cal(&c, calendar);
    r = date_of(&c, adjust_day(&c, cal, pay_ord(&c, ord_of(&c, date), &t), adjust));
    *out = r;
    uf_free((void *)cal);
    return UF_END(c, err);
}

int uf_dates_terms_payment_date(uf_err *err, uf_ymd date, const char *terms, const char *calendar, int adjust,
                                uf_ymd *out)
{
    int rc = uf_dates_terms_payment_date_body(err, date, terms, calendar, adjust, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_PAYMENT_DATE, "dssi", terms, calendar, (int)adjust);
    return rc;
}

static int uf_dates_terms_payment_dates_body(uf_err *err, const char *from_ym, const char *to_ym, const char *terms, const char *calendar,
                                 int adjust, uf_ymd **out, size_t *n)
{
    UF_BEGIN(c, err);
    ll ya, yb, cnt, k, *ords;
    int ma, mb;
    terms_t t;
    const uf_cal_def *cal;
    *out = NULL;
    *n = 0;
    need_enum(&c, adjust, 0, 4);
    parse_ym(&c, from_ym, &ya, &ma);
    parse_ym(&c, to_ym, &yb, &mb);
    t = read_terms(&c, terms);
    cal = load_cal(&c, calendar);
    cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1;
    if (cnt > MONTH_LIMIT) uf_range_msg_code(&c, UF_DATES_TERMS_E_TOO_MANY_MONTHS, "月の一覧は 1200 か月までです");
    if (cnt < 0) cnt = 0;
    ords = (ll *)uf_alloc(&c, (size_t)cnt * sizeof(ll) + 1);
    for (k = 0; k < cnt; k++) {
        ll y;
        int m;
        ym_add(&c, ya, ma, k, &y, &m);
        ords[k] = adjust_day(&c, cal, pay_ord(&c, close_of(y, m, t.close), &t), adjust);
        (void)date_of(&c, ords[k]);
    }
    *out = ymd_list(&c, ords, (size_t)cnt);
    *n = (size_t)cnt;
    uf_free((void *)cal);
    return UF_END(c, err);
}

int uf_dates_terms_payment_dates(uf_err *err, const char *from_ym, const char *to_ym, const char *terms,
                                 const char *calendar, int adjust, uf_ymd **out, size_t *n)
{
    int rc = uf_dates_terms_payment_dates_body(err, from_ym, to_ym, terms, calendar, adjust, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_PAYMENT_DATES, "ssssi", from_ym, to_ym, terms, calendar, (int)adjust);
    return rc;
}

static int uf_dates_terms_bill_due_date_body(uf_err *err, uf_ymd date, const char *site, const char *calendar, int adjust, uf_ymd *out)
{
    UF_BEGIN(c, err);
    char *s;
    ll v, base, d;
    size_t j;
    int kind;
    const char *rest;
    const uf_cal_def *cal;
    uf_ymd r;
    need_enum(&c, adjust, 0, 4);
    s = squash(&c, site);
    if (*s == '\0') uf_parse_code(&c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    v = digits_at(&c, s, 0, 6, &j);
    rest = s + j;
    if (!strcmp(rest, "日") || !strcmp(rest, "d") || !strcmp(rest, "日間")) kind = 'd';
    else if (!strcmp(rest, "m") || !strcmp(rest, "か月") || !strcmp(rest, "ヶ月") || !strcmp(rest, "ケ月") || !strcmp(rest, "カ月") ||
             !strcmp(rest, "ヵ月") || !strcmp(rest, "箇月") || !strcmp(rest, "月")) kind = 'm';
    else uf_parse_code(&c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    if (v < 1) uf_invalid_msg_code(&c, UF_DATES_TERMS_E_BAD_TERM_LENGTH, NULL, "サイトは 1 以上です");
    cal = load_cal(&c, calendar);
    base = ord_of(&c, date);
    if (kind == 'd') {
        if (v > SITE_DAYS_MAX) uf_range_msg_code(&c, UF_DATES_TERMS_E_TERM_TOO_LONG, "日数は 3650 までです");
        d = chk(&c, base + v);
    } else {
        if (v > SITE_MONTHS_MAX) uf_range_msg_code(&c, UF_DATES_TERMS_E_TERM_TOO_LONG, "月数は 120 までです");
        d = add_months_ord(&c, base, v, 0);
    }
    r = date_of(&c, adjust_day(&c, cal, d, adjust));
    *out = r;
    uf_free((void *)cal);
    return UF_END(c, err);
}

int uf_dates_terms_bill_due_date(uf_err *err, uf_ymd date, const char *site, const char *calendar, int adjust,
                                 uf_ymd *out)
{
    int rc = uf_dates_terms_bill_due_date_body(err, date, site, calendar, adjust, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_BILL_DUE_DATE, "dssi", site, calendar, (int)adjust);
    return rc;
}

/* ======================================================================
 * 契約・保証・更新・通知
 * ====================================================================== */

/* 90日・3か月・1年6か月・1週間3日 など → kind（'m' か 'd'）と数 */
static ll parse_period(uf_ctx *c, const char *text, int *kind)
{
    char *s = squash(c, text);
    size_t i = 0, j, n = strlen(s);
    int last_m = -1, last_d = -1, has_m = 0, has_d = 0;
    ll months = 0, days = 0;
    if (n == 0) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    while (i < n) {
        ll v, mult;
        int grp, rank;
        size_t kl;
        if (!is_dig(s[i])) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
        v = digits_at(c, s, i, 7, &j);
        if (j >= n) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
        if (sw(s, j, "年") || s[j] == 'y') { grp = 'm'; rank = 0; mult = 12; j += s[j] == 'y' ? 1 : strlen("年"); }
        else if ((kl = ka_len(s, j)) != 0 && sw(s, j + kl, "月")) { grp = 'm'; rank = 1; mult = 1; j += kl + strlen("月"); }
        else if (sw(s, j, "月") || s[j] == 'm') { grp = 'm'; rank = 1; mult = 1; j += s[j] == 'm' ? 1 : strlen("月"); }
        else if (sw(s, j, "週間")) { grp = 'd'; rank = 0; mult = 7; j += strlen("週間"); }
        else if (sw(s, j, "週") || s[j] == 'w') { grp = 'd'; rank = 0; mult = 7; j += s[j] == 'w' ? 1 : strlen("週"); }
        else if (sw(s, j, "日") || s[j] == 'd') { grp = 'd'; rank = 1; mult = 1; j += s[j] == 'd' ? 1 : strlen("日"); }
        else uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
        if (rank <= (grp == 'm' ? last_m : last_d)) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
        if (grp == 'm') last_m = rank; else last_d = rank;
        if (j < n && sw(s, j, "間") && !(rank == 0 && grp == 'd')) j += strlen("間");
        if (grp == 'm') { months += v * mult; has_m = 1; }
        else { days += v * mult; has_d = 1; }
        i = j;
    }
    if (has_m && has_d) uf_parse_code(c, UF_DATES_TERMS_E_UNREADABLE, "読み取れません");
    if (has_m) {
        if (months == 0) uf_invalid_msg_code(c, UF_DATES_TERMS_E_BAD_TERM_LENGTH, NULL, "期間が 0 です");
        if (months > TERM_MONTHS_MAX) uf_range_msg_code(c, UF_DATES_TERMS_E_TERM_TOO_LONG, "期間が長すぎます");
        *kind = 'm';
        return months;
    }
    if (days == 0) uf_invalid_msg_code(c, UF_DATES_TERMS_E_BAD_TERM_LENGTH, NULL, "期間が 0 です");
    if (days > TERM_DAYS_MAX) uf_range_msg_code(c, UF_DATES_TERMS_E_TERM_TOO_LONG, "期間が長すぎます");
    *kind = 'd';
    return days;
}

long uf_terms_period_end(uf_ctx *c, long base, int kind, long long n)
{
    ll y, y2;
    int m, d, m2;
    if (kind == 'd') return (long)chk(c, (ll)base + n - 1);
    y = from_ord_y(base, &m, &d);
    ym_add(c, y, m, n, &y2, &m2);
    if (d <= uf_calc_dim(y2, m2)) return (long)(to_ord(y2, m2, d) - 1);
    return (long)to_ord(y2, m2, uf_calc_dim(y2, m2));
}

static ll period_end(uf_ctx *c, ll base, int kind, ll n) { return uf_terms_period_end(c, (long)base, kind, n); }

static ll first_base(uf_ctx *c, ll start, int first_day) { return first_day == 0 ? start : chk(c, start + 1); }

static int uf_dates_terms_contract_end_body(uf_err *err, uf_ymd start, const char *term, int first_day, uf_ymd *out)
{
    UF_BEGIN(c, err);
    int kind;
    ll n;
    uf_ymd r;
    need_enum(&c, first_day, 0, 1);
    n = parse_period(&c, term, &kind);
    r = date_of(&c, period_end(&c, first_base(&c, ord_of(&c, start), first_day), kind, n));
    *out = r;
    return UF_END(c, err);
}

int uf_dates_terms_contract_end(uf_err *err, uf_ymd start, const char *term, int first_day, uf_ymd *out)
{
    int rc = uf_dates_terms_contract_end_body(err, start, term, first_day, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_CONTRACT_END, "dsi", term, (int)first_day);
    return rc;
}

static int uf_dates_terms_warranty_end_body(uf_err *err, uf_ymd delivery, const char *term, uf_ymd *out)
{
    UF_BEGIN(c, err);
    int kind;
    ll n;
    uf_ymd r;
    n = parse_period(&c, term, &kind);
    r = date_of(&c, period_end(&c, chk(&c, ord_of(&c, delivery) + 1), kind, n));
    *out = r;
    return UF_END(c, err);
}

int uf_dates_terms_warranty_end(uf_err *err, uf_ymd delivery, const char *term, uf_ymd *out)
{
    int rc = uf_dates_terms_warranty_end_body(err, delivery, term, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_WARRANTY_END, "ds", term);
    return rc;
}

static int uf_dates_terms_renewal_end_body(uf_err *err, uf_ymd start, const char *term, int n, int first_day, uf_ymd *out)
{
    UF_BEGIN(c, err);
    int kind, i;
    ll k, e;
    uf_ymd r;
    need_enum(&c, first_day, 0, 1);
    k = parse_period(&c, term, &kind);
    if (n < 0) uf_invalid_msg_code(&c, UF_DATES_TERMS_E_BAD_COUNT, NULL, "更新の回数が負です");
    if (n > RENEW_LIMIT) uf_range_msg_code(&c, UF_DATES_TERMS_E_TOO_MANY_RENEWALS, "更新の回数は 10000 までです");
    e = period_end(&c, first_base(&c, ord_of(&c, start), first_day), kind, k);
    for (i = 0; i < n; i++) e = period_end(&c, chk(&c, e + 1), kind, k);
    r = date_of(&c, e);
    *out = r;
    return UF_END(c, err);
}

int uf_dates_terms_renewal_end(uf_err *err, uf_ymd start, const char *term, int n, int first_day, uf_ymd *out)
{
    int rc = uf_dates_terms_renewal_end_body(err, start, term, n, first_day, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_RENEWAL_END, "dsii", term, (int)n, (int)first_day);
    return rc;
}

static int uf_dates_terms_current_term_body(uf_err *err, uf_ymd start, const char *term, uf_ymd on, int first_day, uf_ymd out[2])
{
    UF_BEGIN(c, err);
    int kind, cnt = 0;
    ll k, s, o, base, frm, e;
    uf_ymd a, b;
    need_enum(&c, first_day, 0, 1);
    k = parse_period(&c, term, &kind);
    s = ord_of(&c, start);
    o = ord_of(&c, on);
    base = first_base(&c, s, first_day);
    if (o < s) uf_invalid_msg_code(&c, UF_DATES_TERMS_E_ON_BEFORE_START, NULL, "調べる日が開始日より前です");
    frm = s;
    e = period_end(&c, base, kind, k);
    while (e < o) {
        frm = chk(&c, e + 1);
        e = period_end(&c, frm, kind, k);
        cnt++;
        if (cnt > RENEW_LIMIT) uf_range_msg_code(&c, UF_DATES_TERMS_E_TOO_MANY_RENEWALS, "更新の回数が 10000 を超えます");
    }
    a = date_of(&c, frm);
    b = date_of(&c, e);
    out[0] = a;
    out[1] = b;
    return UF_END(c, err);
}

int uf_dates_terms_current_term(uf_err *err, uf_ymd start, const char *term, uf_ymd on, int first_day, uf_ymd out[2])
{
    int rc = uf_dates_terms_current_term_body(err, start, term, on, first_day, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_CURRENT_TERM, "dsdi", term, (int)first_day);
    return rc;
}

static int uf_dates_terms_notice_deadline_body(uf_err *err, uf_ymd base, const char *notice, int end_mode, const char *calendar, int adjust, uf_ymd *out)
{
    UF_BEGIN(c, err);
    int kind;
    ll n, b, d;
    const uf_cal_def *cal;
    uf_ymd r;
    need_enum(&c, end_mode, 0, 2);
    need_enum(&c, adjust, 0, 4);
    n = parse_period(&c, notice, &kind);
    cal = load_cal(&c, calendar);
    b = ord_of(&c, base);
    d = kind == 'd' ? chk(&c, b - n) : add_months_ord(&c, b, -n, end_mode);
    r = date_of(&c, adjust_day(&c, cal, d, adjust));
    *out = r;
    uf_free((void *)cal);
    return UF_END(c, err);
}

int uf_dates_terms_notice_deadline(uf_err *err, uf_ymd base, const char *notice, int end_mode, const char *calendar,
                                   int adjust, uf_ymd *out)
{
    int rc = uf_dates_terms_notice_deadline_body(err, base, notice, end_mode, calendar, adjust, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_NOTICE_DEADLINE, "dsisi", notice, (int)end_mode, calendar, (int)adjust);
    return rc;
}

/* ======================================================================
 * 日割り
 * ====================================================================== */

/* 金額・期間の検査。同じ月の中の期間の年月と、開始日・終了日の「日」を返す */
static void prorate_args(uf_ctx *c, ll amount, ll a, ll b, ll *y, int *m, int *da, int *db)
{
    int mb;
    ll yb;
    if (amount < 0) uf_invalid_msg_code(c, UF_DATES_TERMS_E_NEGATIVE_AMOUNT, NULL, "金額が負です");
    if (amount > AMOUNT_MAX) uf_range_msg_code(c, UF_DATES_TERMS_E_AMOUNT_TOO_LARGE, "金額は 10^12 までです");
    if (a > b) uf_invalid_msg_code(c, UF_DATES_CALC_E_END_BEFORE_START, NULL, "開始が終了より後です");
    *y = from_ord_y(a, m, da);
    yb = from_ord_y(b, &mb, db);
    if (*y != yb || *m != mb) uf_invalid_msg_code(c, UF_DATES_TERMS_E_NOT_SAME_MONTH, NULL, "開始と終了は同じ月です");
}

static int uf_dates_terms_prorate_body(uf_err *err, long long amount, uf_ymd from, uf_ymd to, int basis, int mode, long long *out)
{
    UF_BEGIN(c, err);
    ll a, b, y, days, r;
    int m, da, db, dm;
    need_enum(&c, basis, 0, 1);
    need_enum(&c, mode, 0, 3);
    a = ord_of(&c, from);
    b = ord_of(&c, to);
    prorate_args(&c, amount, a, b, &y, &m, &da, &db);
    dm = uf_calc_dim(y, m);
    if (da == 1 && db == dm) {
        *out = amount;
        return UF_END(c, err);
    }
    days = b - a + 1;
    if (basis == 0) r = uf_bz_round_div(&c, amount * days, dm, mode);
    else r = uf_bz_round_div(&c, amount * (days < 30 ? days : 30), 30, mode);
    *out = r;
    return UF_END(c, err);
}

int uf_dates_terms_prorate(uf_err *err, long long amount, uf_ymd from, uf_ymd to, int basis, int mode, long long *out)
{
    int rc = uf_dates_terms_prorate_body(err, amount, from, to, basis, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_PRORATE, "lddii", (long long)amount, (int)basis, (int)mode);
    return rc;
}

static int uf_dates_terms_prorate_business_body(uf_err *err, long long amount, uf_ymd from, uf_ymd to, const char *calendar, int mode, long long *out)
{
    UF_BEGIN(c, err);
    ll a, b, y, first, last, den = 0, num = 0, n, r;
    int m, da, db;
    const uf_cal_def *cal;
    need_enum(&c, mode, 0, 3);
    a = ord_of(&c, from);
    b = ord_of(&c, to);
    prorate_args(&c, amount, a, b, &y, &m, &da, &db);
    cal = load_cal(&c, calendar);
    first = to_ord(y, m, 1);
    last = to_ord(y, m, uf_calc_dim(y, m));
    for (n = first; n <= last; n++) if (is_bd(&c, cal, n)) den++;
    if (den == 0) uf_invalid_msg_code(&c, UF_DATES_TERMS_E_NO_BUSINESS_DAY_IN_MONTH, NULL, "その月に営業日がありません");
    for (n = a; n <= b; n++) if (is_bd(&c, cal, n)) num++;
    r = uf_bz_round_div(&c, amount * num, den, mode);
    *out = r;
    uf_free((void *)cal);
    return UF_END(c, err);
}

int uf_dates_terms_prorate_business(uf_err *err, long long amount, uf_ymd from, uf_ymd to, const char *calendar,
                                    int mode, long long *out)
{
    int rc = uf_dates_terms_prorate_business_body(err, amount, from, to, calendar, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_PRORATE_BUSINESS, "lddsi", (long long)amount, calendar, (int)mode);
    return rc;
}

/* ======================================================================
 * 繰り返しの予定
 * ====================================================================== */

enum { T_DAILY, T_WEEKLY, T_MDAY, T_MEND, T_MNTH, T_MBD, T_YEARLY };

typedef struct {
    int typ, itv, include, adjust, clip;   /* clip: short=clip なら 1 */
    int nwd, wds[7];
    int weekday, day, nth, month;
} rule_t;

static const char *const WD[7] = {"mon", "tue", "wed", "thu", "fri", "sat", "sun"};

static int wd_index(const char *s)
{
    int i;
    if (!s) return -1;
    for (i = 0; i < 7; i++) if (!strcmp(s, WD[i])) return i;
    return -1;
}

static int in_list(const char *const *l, const char *s)
{
    for (; *l; l++) if (!strcmp(*l, s)) return 1;
    return 0;
}

static rule_t parse_rule(uf_ctx *c, const char *text)
{
    static const char *const allowed[] = {"adjust", "day", "include", "interval", "month", "nth", "short", "type", "weekday", NULL};
    static const char *const names[] = {"daily", "weekly", "monthly_day", "monthly_end", "monthly_nth", "monthly_bd", "yearly"};
    static const int imax[] = {3700, 520, 120, 120, 120, 120, 100};
    static const char *const keys_daily[] = {"interval", NULL};
    static const char *const keys_weekly[] = {"interval", "weekday", NULL};
    static const char *const keys_mday[] = {"interval", "day", "short", NULL};
    static const char *const keys_mend[] = {"interval", NULL};
    static const char *const keys_mnth[] = {"interval", "nth", "weekday", NULL};
    static const char *const keys_mbd[] = {"interval", "nth", NULL};
    static const char *const keys_yearly[] = {"interval", "month", "day", "short", NULL};
    static const char *const *const keys[] = {keys_daily, keys_weekly, keys_mday, keys_mend, keys_mnth, keys_mbd, keys_yearly};
    static const char *const common[] = {"type", "include", "adjust", NULL};
    uf_spec *sp = uf_spec_parse(c, text, allowed, NULL, NULL);
    const char *typ = uf_spec_get(sp, "type");
    rule_t r;
    int t = -1, i;
    memset(&r, 0, sizeof r);
    if (typ) for (i = 0; i < 7; i++) if (!strcmp(typ, names[i])) t = i;
    if (t < 0) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "type");
    for (i = 0; i < (int)sp->n; i++)
        if (!in_list(common, sp->names[i]) && !in_list(keys[t], sp->names[i])) uf_invalid_code(c, UF_DATES_TERMS_E_SPEC_KEY_NOT_ALLOWED, sp->names[i]);
    r.typ = t;
    r.itv = (int)spec_i(c, sp, "interval", 1, imax[t], 1, 1);
    r.include = (int)spec_i(c, sp, "include", 0, 1, 1, 0);
    r.adjust = (int)spec_i(c, sp, "adjust", 0, 4, 1, 0);
    if (in_list(keys[t], "short")) {
        const char *sh = uf_spec_get(sp, "short");
        if (!sh) sh = "clip";
        if (strcmp(sh, "clip") && strcmp(sh, "skip")) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "short");
        r.clip = !strcmp(sh, "clip");
    }
    if (t == T_WEEKLY) {
        const char *w = uf_spec_get(sp, "weekday"), *p;
        int mask = 0;
        if (!w) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "weekday");
        p = w;
        for (;;) {
            const char *e = strchr(p, ',');
            size_t len = e ? (size_t)(e - p) : strlen(p);
            char *tok = uf_strndup(c, p, len);
            int k = wd_index(tok);
            if (k < 0) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "weekday");
            mask |= 1 << k;
            if (!e) break;
            p = e + 1;
        }
        for (i = 0; i < 7; i++) if (mask & (1 << i)) r.wds[r.nwd++] = i + 1;
    }
    if (t == T_MDAY) r.day = (int)spec_i(c, sp, "day", 1, 31, 0, 0);
    if (t == T_MNTH) {
        r.nth = (int)spec_i(c, sp, "nth", -5, 5, 0, 0);
        if (r.nth == 0) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "nth");
        i = wd_index(uf_spec_get(sp, "weekday"));
        if (i < 0) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "weekday");
        r.weekday = i + 1;
    }
    if (t == T_MBD) {
        r.nth = (int)spec_i(c, sp, "nth", -23, 23, 0, 0);
        if (r.nth == 0) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "nth");
    }
    if (t == T_YEARLY) {
        r.month = (int)spec_i(c, sp, "month", 1, 12, 0, 0);
        r.day = (int)spec_i(c, sp, "day", 1, 31, 0, 0);
        if (r.day > uf_calc_dim(2000, r.month)) uf_invalid_code(c, UF_DATES_TERMS_E_BAD_RULE, "day");
    }
    return r;
}

/* カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める */
typedef struct { const uf_cal_def *cal; ll n; } budget_t;

static int bg_bd(uf_ctx *c, budget_t *b, ll d)
{
    b->n++;
    if (b->n > REC_BD_BUDGET) uf_range_msg_code(c, UF_DATES_TERMS_E_SEARCH_TOO_WIDE, "カレンダーを調べる回数が多すぎます");
    return is_bd(c, b->cal, d);
}

static ll bg_step(uf_ctx *c, budget_t *b, ll d, int dir)
{
    ll cur = d;
    int i;
    for (i = 0; i < UF_LIST_LIMIT; i++) {
        cur += dir;
        if (cur < MIN_ORD || cur > MAX_ORD) uf_range_code(c, UF_DATE_E_DATE_OUT_OF_RANGE);
        if (bg_bd(c, b, cur)) return cur;
    }
    uf_range_code(c, UF_DATES_CALENDAR_E_NO_BUSINESS_DAY_IN_LIMIT);
}

static ll bg_adjust(uf_ctx *c, budget_t *b, ll d, int mode)
{
    ll f, p;
    if (mode == 0 || bg_bd(c, b, d)) return d;
    if (mode == 1) return bg_step(c, b, d, 1);
    if (mode == 2) return bg_step(c, b, d, -1);
    if (mode == 3) {
        f = bg_step(c, b, d, 1);
        return same_ym(f, d) ? f : bg_step(c, b, d, -1);
    }
    p = bg_step(c, b, d, -1);
    return same_ym(p, d) ? p : bg_step(c, b, d, 1);
}

/* y 年 m 月の第 k 営業日（k < 0 は後ろから）。無ければ 0 */
static int bg_nth_bd(uf_ctx *c, budget_t *b, ll y, int m, int k, ll *out)
{
    ll first = to_ord(y, m, 1), cnt = 0, want = k < 0 ? -k : k;
    int dm = uf_calc_dim(y, m), i;
    for (i = 0; i < dm; i++) {
        ll d = k < 0 ? first + dm - 1 - i : first + i;
        if (bg_bd(c, b, d)) {
            cnt++;
            if (cnt == want) { *out = d; return 1; }
        }
    }
    return 0;
}

/* 元の予定の日を昇順に出す（Python 版の generator と同じ順で数える） */
typedef struct {
    ll anchor, lo, k, w0, base, ay, idx0;
    int scans, started, in_week, wi, am;
} cit_t;

static ll max_ll(ll a, ll b) { return a > b ? a : b; }

static int cand_next(uf_ctx *c, const rule_t *r, cit_t *it, budget_t *bg, ll *out)
{
    ll itv = r->itv;
    if (r->typ == T_DAILY) {
        ll cc;
        if (!it->started) { it->started = 1; it->k = max_ll(0, -uf_floor_div(it->anchor - it->lo, itv)); }
        cc = it->anchor + it->k * itv;
        if (cc > MAX_ORD) return 0;
        it->k++;
        *out = cc;
        return 1;
    }
    if (r->typ == T_WEEKLY) {
        ll stp = 7 * itv;
        if (!it->started) {
            it->started = 1;
            it->w0 = it->anchor - (uf_calc_iso_wd((long)it->anchor) - 1);
            it->k = max_ll(0, uf_floor_div(it->lo - it->w0, stp));
        }
        for (;;) {
            if (!it->in_week) {
                it->base = it->w0 + it->k * stp;
                if (it->base > MAX_ORD) return 0;
                it->in_week = 1;
                it->wi = 0;
            }
            while (it->wi < r->nwd) {
                ll cc = it->base + r->wds[it->wi++] - 1;
                if (cc >= it->anchor && cc >= it->lo) {
                    if (cc > MAX_ORD) return 0;
                    *out = cc;
                    return 1;
                }
            }
            it->in_week = 0;
            it->k++;
        }
    }
    if (!it->started) {
        int ly_m, ly_d;
        ll ly;
        it->started = 1;
        it->ay = from_ord_y(it->anchor, &it->am, &ly_d);
        ly = from_ord_y(it->lo, &ly_m, &ly_d);
        if (r->typ == T_YEARLY) {
            it->k = max_ll(0, uf_floor_div(ly - it->ay, itv));
        } else {
            it->idx0 = it->ay * 12 + it->am - 1;
            it->k = max_ll(0, uf_floor_div(ly * 12 + ly_m - 1 - it->idx0, itv));
        }
    }
    for (;;) {
        ll y, cc = -1;
        int m, dm, have = 0;
        if (r->typ == T_YEARLY) {
            y = it->ay + it->k * itv;
            m = r->month;
        } else {
            ll idx = it->idx0 + it->k * itv;
            y = uf_floor_div(idx, 12);
            m = (int)uf_floor_mod(idx, 12) + 1;
        }
        if (y > 9999) return 0;
        it->scans++;
        if (it->scans > REC_SCAN_LIMIT) uf_range_msg_code(c, UF_DATES_TERMS_E_SEARCH_TOO_WIDE, "探す範囲が広すぎます");
        dm = uf_calc_dim(y, m);
        switch (r->typ) {
        case T_YEARLY:
            if (r->day <= dm) { cc = to_ord(y, m, r->day); have = 1; }
            else if (r->clip) { cc = to_ord(y, m, dm); have = 1; }
            break;
        case T_MDAY:
            if (r->day <= dm) { cc = to_ord(y, m, r->day); have = 1; }
            else if (r->clip) { cc = to_ord(y, m, dm); have = 1; }
            break;
        case T_MEND:
            cc = to_ord(y, m, dm); have = 1;
            break;
        case T_MNTH: {
            ll day;
            if (r->nth > 0) {
                ll first = to_ord(y, m, 1);
                day = 1 + uf_floor_mod(r->weekday - uf_calc_iso_wd((long)first), 7) + (ll)(r->nth - 1) * 7;
            } else {
                ll last = to_ord(y, m, dm);
                day = dm - uf_floor_mod(uf_calc_iso_wd((long)last) - r->weekday, 7) - (ll)(-r->nth - 1) * 7;
            }
            if (day >= 1 && day <= dm) { cc = to_ord(y, m, (int)day); have = 1; }
            break; }
        default:
            have = bg_nth_bd(c, bg, y, m, r->nth, &cc);
            break;
        }
        it->k++;
        if (have && cc >= it->anchor && cc >= it->lo) { *out = cc; return 1; }
    }
}

static int uf_dates_terms_recur_next_body(uf_err *err, const char *rule, uf_ymd anchor, uf_ymd from_date, int n, const char *calendar,
                              uf_ymd **out, size_t *nout)
{
    UF_BEGIN(c, err);
    rule_t r;
    budget_t bg;
    cit_t it;
    ll a, f, lo, raw_lo, last = 0, cand;
    ll *ords;
    size_t cnt = 0;
    *out = NULL;
    *nout = 0;
    r = parse_rule(&c, rule);
    if (n < 1) uf_invalid_msg_code(&c, UF_DATES_TERMS_E_BAD_COUNT, NULL, "個数は 1 以上です");
    if (n > LIST_LIMIT) uf_range_msg_code(&c, UF_BIZCORE_E_TOO_MANY_ITEMS, "個数は 3700 までです");
    bg.cal = load_cal(&c, calendar);
    bg.n = 0;
    a = ord_of(&c, anchor);
    f = ord_of(&c, from_date);
    lo = max_ll(a, f + (r.include ? 0 : 1));
    raw_lo = max_ll(a, lo - REC_BACK);
    memset(&it, 0, sizeof it);
    it.anchor = a;
    it.lo = raw_lo;
    ords = (ll *)uf_alloc(&c, (size_t)n * sizeof(ll));
    while (cand_next(&c, &r, &it, &bg, &cand)) {
        ll adj = bg_adjust(&c, &bg, cand, r.adjust);
        if (adj <= last) continue;
        last = adj;
        if (adj >= lo) {
            ords[cnt++] = adj;
            if (cnt == (size_t)n) {
                *out = ymd_list(&c, ords, cnt);
                *nout = cnt;
                uf_free((void *)bg.cal);
                return UF_END(c, err);
            }
        }
    }
    uf_range_msg_code(&c, UF_DATE_E_DATE_OUT_OF_RANGE, "予定が 9999-12-31 までに足りません");
}

int uf_dates_terms_recur_next(uf_err *err, const char *rule, uf_ymd anchor, uf_ymd from_date, int n,
                              const char *calendar, uf_ymd **out, size_t *nout)
{
    int rc = uf_dates_terms_recur_next_body(err, rule, anchor, from_date, n, calendar, out, nout);
    if (rc < 0) UF_LOOK_ERR(err, UF_DATES_TERMS_LOOK_TERMS_RECUR_NEXT, "sddis", rule, (int)n, calendar);
    return rc;
}
