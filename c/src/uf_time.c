/*
 * JP Hikari Kit 時刻モジュール（C 版）  time
 * 使い方は include/uf_time.h。手本は Python 版 python/hikarikit/time/。
 */
#include "uf_time.h"

#include <string.h>

#include "uf_dates_calc.h"
#include "uf_bizcore_errors.h"
#include "uf_com_errors.h"
#include "uf_time_errors.h"
#include "uf_look.h"
#include "uf_time_look.h"

#define CLOCK_MAX 2879
#define CLOCK_ADD_LIMIT 10000000LL
#define DUR_MAX 5999999LL
#define SEC_MAX ((DUR_MAX + 1) * 60 - 1)
#define DT_ADD_LIMIT 10000000000LL

/* 全角英数を半角にして、前後の空白（スペース・タブ・CR・LF）を取る */
static char *read_text(uf_ctx *c, const char *text)
{
    char *s = uf_fullwidth_to_half(c, text);
    size_t a = 0, b = strlen(s);
    while (a < b && strchr(" \t\r\n", s[a])) a++;
    while (b > a && strchr(" \t\r\n", s[b - 1])) b--;
    return uf_strndup(c, s + a, b - a);
}

/* s の先頭 n 文字（n >= 1）が ASCII の 0〜9 だけか */
static int digs(const char *s, size_t n)
{
    size_t i;
    if (n == 0) return 0;
    for (i = 0; i < n; i++) if (s[i] < '0' || s[i] > '9') return 0;
    return 1;
}

static long long to_num(const char *s, size_t n)
{
    long long v = 0;
    size_t i;
    for (i = 0; i < n; i++) v = v * 10 + (s[i] - '0');
    return v;
}

static int ends_with(const char *s, size_t n, const char *suf)
{
    size_t k = strlen(suf);
    return n >= k && memcmp(s + n - k, suf, k) == 0;
}

static int clock_minutes(uf_ctx *c, const char *text)
{
    long long h, m;
    if (strlen(text) != 5 || text[2] != ':' || !digs(text, 2) || !digs(text + 3, 2))
        uf_invalid_msg_code(c, UF_TIME_E_CLOCK_FORMAT, NULL, "HH:MM の形ではありません");
    h = to_num(text, 2);
    m = to_num(text + 3, 2);
    if (m > 59) uf_invalid_msg_code(c, UF_TIME_E_MINUTE_OVER_59, NULL, "分は 00〜59 です");
    if (h > 47) uf_range_msg_code(c, UF_TIME_E_CLOCK_HOUR_OUT_OF_RANGE, "時は 00〜47 です");
    return (int)(h * 60 + m);
}

static char *format_clock(uf_ctx *c, long long t)
{
    return uf_sprintf(c, "%02lld:%02lld", t / 60, t % 60);
}

static int uf_time_clock_parse_body(uf_err *err, const char *text, char **out)
{
    UF_BEGIN(c, err);
    char *s;
    int ampm = -1;
    long long hh, m;
    const char *colon, *ji;
    *out = NULL;
    s = read_text(&c, text);
    if (strncmp(s, "午前", strlen("午前")) == 0) { ampm = 0; s += strlen("午前"); }
    else if (strncmp(s, "午後", strlen("午後")) == 0) { ampm = 1; s += strlen("午後"); }
    colon = strchr(s, ':');
    ji = strstr(s, "時");
    if (colon) {
        size_t hl = (size_t)(colon - s);
        const char *mm = colon + 1;
        if (!(hl >= 1 && hl <= 2 && digs(s, hl) && strlen(mm) == 2 && digs(mm, 2))) uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
        hh = to_num(s, hl);
        m = to_num(mm, 2);
    } else if (ji) {
        size_t hl = (size_t)(ji - s), rl;
        const char *rest = ji + strlen("時");
        if (!(hl >= 1 && hl <= 2 && digs(s, hl))) uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
        hh = to_num(s, hl);
        rl = strlen(rest);
        if (rl == 0) m = 0;
        else if (strcmp(rest, "半") == 0) m = 30;
        else if (ends_with(rest, rl, "分") && rl - strlen("分") >= 1 && rl - strlen("分") <= 2 && digs(rest, rl - strlen("分")))
            m = to_num(rest, rl - strlen("分"));
        else uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
    } else if (strlen(s) == 4 && digs(s, 4) && ampm < 0) {
        hh = to_num(s, 2);
        m = to_num(s + 2, 2);
    } else {
        uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
    }
    if (m > 59) uf_invalid_msg_code(&c, UF_TIME_E_MINUTE_OVER_59, NULL, "分は 00〜59 です");
    if (ampm >= 0) {
        if (hh > 11) uf_invalid_msg_code(&c, UF_TIME_E_BAD_AMPM_HOUR, NULL, "午前・午後は 0〜11 時です");
        hh += 12 * ampm;
    } else if (hh > 47) {
        uf_range_msg_code(&c, UF_TIME_E_CLOCK_HOUR_OUT_OF_RANGE, "時は 00〜47 です");
    }
    *out = uf_xstrdup(&c, format_clock(&c, hh * 60 + m));
    return UF_END(c, err);
}

int uf_time_clock_parse(uf_err *err, const char *text, char **out)
{
    int rc = uf_time_clock_parse_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_PARSE, "s", text);
    return rc;
}

static int uf_time_clock_format_body(uf_err *err, const char *time, int style, char **out)
{
    UF_BEGIN(c, err);
    int t, h, m;
    char *r;
    *out = NULL;
    if (style < 0 || style > 4) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "書き方の番号が不正です");
    t = clock_minutes(&c, time);
    h = t / 60;
    m = t % 60;
    switch (style) {
    case 0: r = uf_sprintf(&c, "%02d:%02d", h, m); break;
    case 1: r = uf_sprintf(&c, "%d:%02d", h, m); break;
    case 2: r = uf_sprintf(&c, "%d時%d分", h, m); break;
    case 3:
        if (m == 0) r = uf_sprintf(&c, "%d時", h);
        else if (m == 30) r = uf_sprintf(&c, "%d時半", h);
        else r = uf_sprintf(&c, "%d時%d分", h, m);
        break;
    default:
        if (h >= 24) uf_range_msg_code(&c, UF_TIME_E_AMPM_NOT_ALLOWED, "午前・午後は 24 時未満だけです");
        r = uf_sprintf(&c, "%s%d時%d分", h < 12 ? "午前" : "午後", h % 12, m);
        break;
    }
    *out = uf_xstrdup(&c, r);
    return UF_END(c, err);
}

int uf_time_clock_format(uf_err *err, const char *time, int style, char **out)
{
    int rc = uf_time_clock_format_body(err, time, style, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_FORMAT, "si", time, (int)style);
    return rc;
}

static int uf_time_clock_to_minutes_body(uf_err *err, const char *time, int *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    *out = clock_minutes(&c, time);
    return UF_END(c, err);
}

int uf_time_clock_to_minutes(uf_err *err, const char *time, int *out)
{
    int rc = uf_time_clock_to_minutes_body(err, time, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_TO_MINUTES, "s", time);
    return rc;
}

static int uf_time_clock_from_minutes_body(uf_err *err, long long minutes, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    if (minutes < 0 || minutes > CLOCK_MAX) uf_range_msg_code(&c, UF_TIME_E_CLOCK_RESULT_OUT_OF_RANGE, "分は 0〜2879 です");
    *out = uf_xstrdup(&c, format_clock(&c, minutes));
    return UF_END(c, err);
}

int uf_time_clock_from_minutes(uf_err *err, long long minutes, char **out)
{
    int rc = uf_time_clock_from_minutes_body(err, minutes, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_FROM_MINUTES, "l", (long long)minutes);
    return rc;
}

static int uf_time_clock_diff_minutes_body(uf_err *err, const char *from_time, const char *to_time, int overnight, int *out)
{
    UF_BEGIN(c, err);
    int x, y;
    *out = 0;
    x = clock_minutes(&c, from_time);
    y = clock_minutes(&c, to_time);
    if (y < x) {
        if (!overnight) uf_invalid_msg_code(&c, UF_TIME_E_TIME_PERIOD_REVERSED, NULL, "終了が開始より前です");
        *out = y + 1440 - x;
    } else {
        *out = y - x;
    }
    return UF_END(c, err);
}

int uf_time_clock_diff_minutes(uf_err *err, const char *from_time, const char *to_time, int overnight, int *out)
{
    int rc = uf_time_clock_diff_minutes_body(err, from_time, to_time, overnight, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_DIFF_MINUTES, "ssB", from_time, to_time, (int)overnight);
    return rc;
}

static int uf_time_clock_add_minutes_body(uf_err *err, const char *time, long long minutes, char **out)
{
    UF_BEGIN(c, err);
    long long r;
    int t;
    *out = NULL;
    t = clock_minutes(&c, time);
    if (minutes > CLOCK_ADD_LIMIT || minutes < -CLOCK_ADD_LIMIT) uf_range_msg_code(&c, UF_TIME_E_ADD_MINUTES_TOO_LARGE, "分が大きすぎます");
    r = t + minutes;
    if (r < 0 || r > CLOCK_MAX) uf_range_msg_code(&c, UF_TIME_E_CLOCK_RESULT_OUT_OF_RANGE, "結果が 00:00〜47:59 の外です");
    *out = uf_xstrdup(&c, format_clock(&c, r));
    return UF_END(c, err);
}

int uf_time_clock_add_minutes(uf_err *err, const char *time, long long minutes, char **out)
{
    int rc = uf_time_clock_add_minutes_body(err, time, minutes, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_ADD_MINUTES, "sl", time, (long long)minutes);
    return rc;
}

static int uf_time_clock_overlap_minutes_body(uf_err *err, const char *a_from, const char *a_to, const char *b_from, const char *b_to, int *out)
{
    UF_BEGIN(c, err);
    int x1, x2, y1, y2, hi, lo;
    *out = 0;
    x1 = clock_minutes(&c, a_from);
    x2 = clock_minutes(&c, a_to);
    y1 = clock_minutes(&c, b_from);
    y2 = clock_minutes(&c, b_to);
    if (x1 > x2 || y1 > y2) uf_invalid_msg_code(&c, UF_TIME_E_TIME_PERIOD_REVERSED, NULL, "開始が終了より後です");
    hi = x2 < y2 ? x2 : y2;
    lo = x1 > y1 ? x1 : y1;
    *out = hi - lo > 0 ? hi - lo : 0;
    return UF_END(c, err);
}

int uf_time_clock_overlap_minutes(uf_err *err, const char *a_from, const char *a_to, const char *b_from,
                                  const char *b_to, int *out)
{
    int rc = uf_time_clock_overlap_minutes_body(err, a_from, a_to, b_from, b_to, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_CLOCK_OVERLAP_MINUTES, "ssss", a_from, a_to, b_from, b_to);
    return rc;
}

/* ---- 時間 ---- */

/* 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に RANGE） */
static long long duration_minutes(uf_ctx *c, const char *text)
{
    char *s = read_text(c, text);
    size_t n = strlen(s);
    const char *colon = strchr(s, ':'), *jk;
    if (colon) {
        size_t hl = (size_t)(colon - s);
        const char *mm = colon + 1;
        if (!(hl >= 1 && hl <= 5 && digs(s, hl) && strlen(mm) == 2 && digs(mm, 2))) uf_parse_code(c, UF_TIME_E_UNREADABLE, "読み取れません");
        if (to_num(mm, 2) > 59) uf_invalid_msg_code(c, UF_TIME_E_MINUTE_OVER_59, NULL, "分は 00〜59 です");
        return to_num(s, hl) * 60 + to_num(mm, 2);
    }
    jk = strstr(s, "時間");
    if (jk) {
        size_t hpn = (size_t)(jk - s), rl;
        const char *rest = jk + strlen("時間");
        const char *dot = memchr(s, '.', hpn);
        long long h;
        rl = strlen(rest);
        if (dot) {
            size_t ipn = (size_t)(dot - s), fpn = hpn - ipn - 1;
            long long d = 1, num;
            size_t i;
            if (rl != 0 || !digs(s, ipn) || ipn > 5 || !digs(dot + 1, fpn)) uf_parse_code(c, UF_TIME_E_UNREADABLE, "読み取れません");
            if (fpn > 4) uf_invalid_msg_code(c, UF_BIZCORE_E_TOO_MANY_DECIMALS, NULL, "小数点以下は 4 桁までです");
            for (i = 0; i < fpn; i++) d *= 10;
            num = (to_num(s, ipn) * d + to_num(dot + 1, fpn)) * 60;
            if (num % d != 0) uf_invalid_msg_code(c, UF_TIME_E_NOT_WHOLE_MINUTE, NULL, "分で割り切れません（丸めるなら from_decimal）");
            return num / d;
        }
        if (!(digs(s, hpn) && hpn <= 5)) uf_parse_code(c, UF_TIME_E_UNREADABLE, "読み取れません");
        h = to_num(s, hpn);
        if (rl == 0) return h * 60;
        if (strcmp(rest, "半") == 0) return h * 60 + 30;
        if (ends_with(rest, rl, "分") && rl - strlen("分") >= 1 && rl - strlen("分") <= 2 && digs(rest, rl - strlen("分"))) {
            long long m = to_num(rest, rl - strlen("分"));
            if (m > 59) uf_invalid_msg_code(c, UF_TIME_E_MINUTE_OVER_59, NULL, "分は 0〜59 です");
            return h * 60 + m;
        }
        uf_parse_code(c, UF_TIME_E_UNREADABLE, "読み取れません");
    }
    if (ends_with(s, n, "分") && n - strlen("分") >= 1 && n - strlen("分") <= 7 && digs(s, n - strlen("分"))) {
        long long v = to_num(s, n - strlen("分"));
        if (v > DUR_MAX) uf_range_msg_code(c, UF_TIME_E_DURATION_OUT_OF_RANGE, "時間が大きすぎます");
        return v;
    }
    uf_parse_code(c, UF_TIME_E_UNREADABLE, "読み取れません");
}

static int uf_time_duration_parse_body(uf_err *err, const char *text, int *out)
{
    UF_BEGIN(c, err);
    long long v;
    *out = 0;
    v = duration_minutes(&c, text);
    if (v > DUR_MAX) uf_range_msg_code(&c, UF_TIME_E_DURATION_OUT_OF_RANGE, "時間が大きすぎます");
    *out = (int)v;
    return UF_END(c, err);
}

int uf_time_duration_parse(uf_err *err, const char *text, int *out)
{
    int rc = uf_time_duration_parse_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_PARSE, "s", text);
    return rc;
}

static int uf_time_duration_format_body(uf_err *err, long long minutes, int style, char **out)
{
    UF_BEGIN(c, err);
    long long h, m;
    char *r;
    *out = NULL;
    if (style < 0 || style > 3) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "書き方の番号が不正です");
    if (minutes < 0 || minutes > DUR_MAX) uf_range_msg_code(&c, UF_TIME_E_DURATION_OUT_OF_RANGE, "分は 0〜5999999 です");
    h = minutes / 60;
    m = minutes % 60;
    if (style == 0) r = uf_sprintf(&c, "%lld:%02lld", h, m);
    else if (style == 1) r = uf_sprintf(&c, "%02lld:%02lld", h, m);
    else if (style == 2) r = uf_sprintf(&c, "%lld時間%lld分", h, m);
    else if (h == 0) r = uf_sprintf(&c, "%lld分", m);
    else if (m == 0) r = uf_sprintf(&c, "%lld時間", h);
    else r = uf_sprintf(&c, "%lld時間%lld分", h, m);
    *out = uf_xstrdup(&c, r);
    return UF_END(c, err);
}

int uf_time_duration_format(uf_err *err, long long minutes, int style, char **out)
{
    int rc = uf_time_duration_format_body(err, minutes, style, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_FORMAT, "li", (long long)minutes, (int)style);
    return rc;
}

static int uf_time_duration_to_decimal_body(uf_err *err, long long minutes, int digits, int mode, char **out)
{
    UF_BEGIN(c, err);
    long long d = 1, v;
    int i;
    char *r;
    *out = NULL;
    uf_check_round_mode(&c, mode, 0);
    if (digits < 0 || digits > 4) uf_invalid_msg_code(&c, UF_TIME_E_BAD_DECIMAL_DIGITS, NULL, "桁数は 0〜4 です");
    if (minutes < 0 || minutes > DUR_MAX) uf_range_msg_code(&c, UF_TIME_E_DURATION_OUT_OF_RANGE, "分は 0〜5999999 です");
    for (i = 0; i < digits; i++) d *= 10;
    v = uf_bz_round_div(&c, minutes * d, 60, mode);
    if (digits == 0) r = uf_sprintf(&c, "%lld", v);
    else r = uf_sprintf(&c, "%lld.%0*lld", v / d, digits, v % d);
    *out = uf_xstrdup(&c, r);
    return UF_END(c, err);
}

int uf_time_duration_to_decimal(uf_err *err, long long minutes, int digits, int mode, char **out)
{
    int rc = uf_time_duration_to_decimal_body(err, minutes, digits, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_TO_DECIMAL, "lii", (long long)minutes, (int)digits, (int)mode);
    return rc;
}

static int uf_time_duration_from_decimal_body(uf_err *err, const char *text, int mode, int *out)
{
    UF_BEGIN(c, err);
    char *s;
    const char *dot;
    size_t ipn, fpn;
    long long d = 1, v, ip, fp;
    size_t i;
    *out = 0;
    uf_check_round_mode(&c, mode, 0);
    s = read_text(&c, text);
    dot = strchr(s, '.');
    ipn = dot ? (size_t)(dot - s) : strlen(s);
    fpn = dot ? strlen(dot + 1) : 0;
    if (!digs(s, ipn) || (dot && !digs(dot + 1, fpn))) uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
    if (fpn > 4) uf_invalid_msg_code(&c, UF_BIZCORE_E_TOO_MANY_DECIMALS, NULL, "小数点以下は 4 桁までです");
    if (ipn > 5) uf_range_msg_code(&c, UF_TIME_E_DURATION_OUT_OF_RANGE, "時間が大きすぎます");
    for (i = 0; i < fpn; i++) d *= 10;
    ip = to_num(s, ipn);
    fp = dot ? to_num(dot + 1, fpn) : 0;
    v = uf_bz_round_div(&c, (ip * d + fp) * 60, d, mode);
    *out = (int)v;
    return UF_END(c, err);
}

int uf_time_duration_from_decimal(uf_err *err, const char *text, int mode, int *out)
{
    int rc = uf_time_duration_from_decimal_body(err, text, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_FROM_DECIMAL, "si", text, (int)mode);
    return rc;
}

static int uf_time_duration_hms_to_seconds_body(uf_err *err, const char *text, int *out)
{
    UF_BEGIN(c, err);
    char *s;
    const char *c1, *c2;
    size_t hl;
    *out = 0;
    s = read_text(&c, text);
    c1 = strchr(s, ':');
    c2 = c1 ? strchr(c1 + 1, ':') : NULL;
    if (!c1 || !c2 || strchr(c2 + 1, ':')) uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
    hl = (size_t)(c1 - s);
    if (!(hl >= 1 && hl <= 5 && digs(s, hl) && (size_t)(c2 - c1 - 1) == 2 && digs(c1 + 1, 2) && strlen(c2 + 1) == 2 && digs(c2 + 1, 2)))
        uf_parse_code(&c, UF_TIME_E_UNREADABLE, "読み取れません");
    if (to_num(c1 + 1, 2) > 59 || to_num(c2 + 1, 2) > 59) uf_invalid_msg_code(&c, UF_TIME_E_MINUTE_OVER_59, NULL, "分・秒は 00〜59 です");
    *out = (int)(to_num(s, hl) * 3600 + to_num(c1 + 1, 2) * 60 + to_num(c2 + 1, 2));
    return UF_END(c, err);
}

int uf_time_duration_hms_to_seconds(uf_err *err, const char *text, int *out)
{
    int rc = uf_time_duration_hms_to_seconds_body(err, text, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_HMS_TO_SECONDS, "s", text);
    return rc;
}

static int uf_time_duration_seconds_to_hms_body(uf_err *err, long long seconds, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    if (seconds < 0 || seconds > SEC_MAX) uf_range_msg_code(&c, UF_TIME_E_DURATION_OUT_OF_RANGE, "秒は 0〜359999999 です");
    *out = uf_xstrdup(&c, uf_sprintf(&c, "%lld:%02lld:%02lld", seconds / 3600, seconds / 60 % 60, seconds % 60));
    return UF_END(c, err);
}

int uf_time_duration_seconds_to_hms(uf_err *err, long long seconds, char **out)
{
    int rc = uf_time_duration_seconds_to_hms_body(err, seconds, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_SECONDS_TO_HMS, "l", (long long)seconds);
    return rc;
}

static int uf_time_duration_round_minutes_body(uf_err *err, long long minutes, int unit, int mode, long long *out)
{
    UF_BEGIN(c, err);
    *out = 0;
    uf_check_round_mode(&c, mode, 0);
    if (unit < 1 || unit > 1440) uf_invalid_msg_code(&c, UF_TIME_E_BAD_ROUND_UNIT, NULL, "単位は 1〜1440 分です");
    if (minutes < 0 || minutes > DUR_MAX) uf_range_msg_code(&c, UF_TIME_E_DURATION_OUT_OF_RANGE, "分は 0〜5999999 です");
    *out = uf_bz_round_div(&c, minutes, unit, mode) * unit;
    return UF_END(c, err);
}

int uf_time_duration_round_minutes(uf_err *err, long long minutes, int unit, int mode, long long *out)
{
    int rc = uf_time_duration_round_minutes_body(err, minutes, unit, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DURATION_ROUND_MINUTES, "lii", (long long)minutes, (int)unit, (int)mode);
    return rc;
}

/* ---- 日時 ---- */

/* "YYYY-MM-DD HH:MM"（時は 00〜23）→ 0001-01-01 00:00 からの分 */
static long long parse_dt(uf_ctx *c, const char *s)
{
    char date[64];
    const char *r = uf_utf8_skip(s, 10);   /* 長さはコードポイントで数える（手本と同じ。日付の所に全角があっても形の判定は先に通る） */
    size_t dl = (size_t)(r - s);
    long ord;
    long long h, m;
    if (uf_utf8_len(s) != 16 || strlen(r) != 6 || r[0] != ' ' || r[3] != ':' || !digs(r + 1, 2) || !digs(r + 4, 2))
        uf_invalid_msg_code(c, UF_TIME_E_DATETIME_FORMAT, NULL, "YYYY-MM-DD HH:MM の形ではありません");
    memcpy(date, s, dl);
    date[dl] = '\0';
    uf_chk(c, uf_calc_parse_iso(date, &ord));
    h = to_num(r + 1, 2);
    m = to_num(r + 4, 2);
    if (h > 23 || m > 59) uf_invalid_msg_code(c, UF_TIME_E_BAD_DATETIME_TIME, NULL, "時刻が不正です");
    return (long long)ord * 1440 + h * 60 + m;
}

static int uf_time_datetime_add_minutes_body(uf_err *err, const char *datetime, long long minutes, char **out)
{
    UF_BEGIN(c, err);
    long long t, n, hm;
    char date[11];
    *out = NULL;
    t = parse_dt(&c, datetime);
    if (minutes > DT_ADD_LIMIT || minutes < -DT_ADD_LIMIT) uf_range_msg_code(&c, UF_TIME_E_ADD_MINUTES_TOO_LARGE, "分が大きすぎます");
    t += minutes;
    n = uf_floor_div(t, 1440);
    hm = uf_floor_mod(t, 1440);
    if (n < UF_CALC_MIN_ORD || n > UF_CALC_MAX_ORD) uf_range_msg_code(&c, UF_TIME_E_DATETIME_OUT_OF_RANGE, "日時が範囲の外です");
    uf_calc_fmt_date((long)n, date);
    *out = uf_xstrdup(&c, uf_sprintf(&c, "%s %02lld:%02lld", date, hm / 60, hm % 60));
    return UF_END(c, err);
}

int uf_time_datetime_add_minutes(uf_err *err, const char *datetime, long long minutes, char **out)
{
    int rc = uf_time_datetime_add_minutes_body(err, datetime, minutes, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DATETIME_ADD_MINUTES, "sl", datetime, (long long)minutes);
    return rc;
}

static int uf_time_datetime_diff_minutes_body(uf_err *err, const char *from_datetime, const char *to_datetime, long long *out)
{
    UF_BEGIN(c, err);
    long long a, b;
    *out = 0;
    a = parse_dt(&c, from_datetime);
    b = parse_dt(&c, to_datetime);
    *out = b - a;
    return UF_END(c, err);
}

int uf_time_datetime_diff_minutes(uf_err *err, const char *from_datetime, const char *to_datetime, long long *out)
{
    int rc = uf_time_datetime_diff_minutes_body(err, from_datetime, to_datetime, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_TIME_LOOK_DATETIME_DIFF_MINUTES, "ss", from_datetime, to_datetime);
    return rc;
}
