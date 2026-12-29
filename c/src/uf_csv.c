/*
 * JP Hikari Kit CSV・TSV・Excel のセル番地モジュール（C 版）  csv
 * 使い方は include/uf_csv.h。手本は Python 版 python/hikarikit/csv/。
 */
#include "uf_csv.h"

#include <stdlib.h>
#include <string.h>
#include "uf_com_errors.h"
#include "uf_csv_errors.h"
#include "uf_look.h"
#include "uf_csv_look.h"

#define MAX_COL 16384
#define MAX_ROW 1048576
#define MAX_RECORDS 1000000

static const char BOM[] = "\xEF\xBB\xBF";

static char delim_ch(uf_ctx *c, int d)
{
    switch (d) {
    case 0: return ',';
    case 1: return '\t';
    case 2: return ';';
    case 3: return '|';
    default: uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "区切りの番号が不正です");
    }
}

static int is_digits(const char *s, size_t n)
{
    size_t i;
    if (n == 0) return 0;
    for (i = 0; i < n; i++) if (s[i] < '0' || s[i] > '9') return 0;
    return 1;
}

static int is_plain_number(const char *s)
{
    const char *t = s[0] == '-' ? s + 1 : s, *dot;
    if (*t == '\0') return 0;
    dot = strchr(t, '.');
    if (dot) return is_digits(t, (size_t)(dot - t)) && is_digits(dot + 1, strlen(dot + 1));
    return is_digits(t, strlen(t));
}

/* 項目を書く。mode の誤りは項目を書くときに INVALID */
static void quote_into(uf_ctx *c, uf_sb *b, const char *s, char d, int mode)
{
    int need;
    const char *p;
    if (mode != 0 && mode != 1 && mode != 2) uf_invalid_msg_code(c, UF_COM_E_BAD_ENUM, NULL, "引用の番号が不正です");
    need = strchr(s, d) != NULL || strchr(s, '"') != NULL || strchr(s, '\r') != NULL || strchr(s, '\n') != NULL;
    if (*s == '\0' && d == '\0') need = 1;   /* 到達しない（d は ASCII の区切り） */
    if (mode == 1) need = 1;
    else if (mode == 2) need = need || !(*s == '\0' || is_plain_number(s));
    if (!need) {
        uf_sb_put(c, b, s);
        return;
    }
    uf_sb_putc(c, b, '"');
    for (p = s; *p; p++) {
        if (*p == '"') uf_sb_putc(c, b, '"');
        uf_sb_putc(c, b, *p);
    }
    uf_sb_putc(c, b, '"');
}

/* ---- 読み取り ---- */

typedef struct { char **v; size_t n, cap; } fields;

static void fields_add(uf_ctx *c, fields *f, char *s)
{
    if (f->n == f->cap) f->v = (char **)uf_grow(c, f->v, &f->cap, f->n + 1, sizeof(char *));
    f->v[f->n++] = s;
}

/* text → 行の表（tb）。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字 */
static void parse_records(uf_ctx *c, const char *text, char d, uf_tb *tb)
{
    size_t i = 0, n = strlen(text);
    while (i < n) {
        fields row;
        memset(&row, 0, sizeof row);
        for (;;) {
            if (i < n && text[i] == '"') {
                uf_sb buf;
                uf_sb_init(c, &buf);
                i++;
                for (;;) {
                    if (i >= n) uf_parse_code(c, UF_CSV_E_UNCLOSED_QUOTE, "引用符が閉じていません");
                    if (text[i] == '"') {
                        if (i + 1 < n && text[i + 1] == '"') {
                            uf_sb_putc(c, &buf, '"');
                            i += 2;
                            continue;
                        }
                        i++;
                        break;
                    }
                    uf_sb_putc(c, &buf, text[i]);
                    i++;
                }
                fields_add(c, &row, uf_strdup(c, uf_sb_str(c, &buf)));
                if (i < n && text[i] != d && text[i] != '\r' && text[i] != '\n')
                    uf_parse_code(c, UF_CSV_E_TEXT_AFTER_QUOTE, "閉じ引用符のあとに余計な文字があります");
            } else {
                size_t j = i;
                while (j < n && text[j] != d && text[j] != '\r' && text[j] != '\n') j++;
                fields_add(c, &row, uf_strndup(c, text + i, j - i));
                i = j;
            }
            if (i < n && text[i] == d) {
                i++;
                if (i >= n) {
                    fields_add(c, &row, uf_strdup(c, ""));
                    break;
                }
                continue;
            }
            break;
        }
        uf_tb_add(c, tb, row.v, row.n);
        if (tb->n > MAX_RECORDS) uf_range_msg_code(c, UF_CSV_E_TOO_MANY_RECORDS, "行が多すぎます");
        if (i < n) {
            if (text[i] == '\r') i += (i + 1 < n && text[i + 1] == '\n') ? 2 : 1;
            else i++;
        }
    }
}

static void sheet_parse(uf_ctx *c, const char *text, int delim, int bom, uf_tb *tb)
{
    char d = delim_ch(c, delim);
    if (bom && strncmp(text, BOM, 3) == 0) text += 3;
    uf_tb_init(tb);
    parse_records(c, text, d, tb);
}

/* ---- 1 件の読み書き ---- */

static int uf_csv_line_quote_field_body(uf_err *err, const char *s, int delim, int mode, char **out)
{
    UF_BEGIN(c, err);
    uf_sb b;
    char d;
    *out = NULL;
    d = delim_ch(&c, delim);
    uf_sb_init(&c, &b);
    quote_into(&c, &b, s, d, mode);
    *out = uf_xstrdup(&c, uf_sb_str(&c, &b));
    return UF_END(c, err);
}

int uf_csv_line_quote_field(uf_err *err, const char *s, int delim, int mode, char **out)
{
    int rc = uf_csv_line_quote_field_body(err, s, delim, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_LINE_QUOTE_FIELD, "sii", s, (int)delim, (int)mode);
    return rc;
}

int uf_csv_line_neutralize_formula(uf_err *err, const char *s, int allow_numbers, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    if (s[0] != '\0' && strchr("=+-@\t\r", s[0]) != NULL && !(allow_numbers && is_plain_number(s)))
        *out = uf_xstrdup(&c, uf_sprintf(&c, "'%s", s));
    else
        *out = uf_xstrdup(&c, s);
    return UF_END(c, err);
}

static int uf_csv_line_parse_record_body(uf_err *err, const char *text, int delim, uf_rows *out)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    char d;
    out->rows = NULL;
    out->n = 0;
    d = delim_ch(&c, delim);
    uf_tb_init(&tb);
    parse_records(&c, text, d, &tb);
    if (tb.n != 1) uf_parse_code(&c, UF_CSV_E_NOT_ONE_RECORD, "1 件ではありません");
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_csv_line_parse_record(uf_err *err, const char *text, int delim, uf_rows *out)
{
    int rc = uf_csv_line_parse_record_body(err, text, delim, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_LINE_PARSE_RECORD, "si", text, (int)delim);
    return rc;
}

static void join_row(uf_ctx *c, uf_sb *b, const uf_row *r, char d, int mode)
{
    size_t j;
    for (j = 0; j < r->n; j++) {
        if (j) uf_sb_putc(c, b, d);
        quote_into(c, b, r->cells[j], d, mode);
    }
}

static int uf_csv_line_format_record_body(uf_err *err, const uf_rows *table, int delim, int mode, char **out)
{
    UF_BEGIN(c, err);
    uf_sb b;
    char d;
    *out = NULL;
    d = delim_ch(&c, delim);
    if (table->n != 1) uf_invalid_msg_code(&c, UF_CSV_E_NOT_ONE_ROW, NULL, "1 行ではありません");
    uf_sb_init(&c, &b);
    join_row(&c, &b, &table->rows[0], d, mode);
    *out = uf_xstrdup(&c, uf_sb_str(&c, &b));
    return UF_END(c, err);
}

int uf_csv_line_format_record(uf_err *err, const uf_rows *table, int delim, int mode, char **out)
{
    int rc = uf_csv_line_format_record_body(err, table, delim, mode, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_LINE_FORMAT_RECORD, "nii", (table ? table->n : (size_t)0), (int)delim, (int)mode);
    return rc;
}

/* ---- CSV 全体 ---- */

static int uf_csv_sheet_parse_body(uf_err *err, const char *text, int delim, int bom, uf_rows *out)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    out->rows = NULL;
    out->n = 0;
    sheet_parse(&c, text, delim, bom, &tb);
    uf_rows_out(&c, &tb, out);
    return UF_END(c, err);
}

int uf_csv_sheet_parse(uf_err *err, const char *text, int delim, int bom, uf_rows *out)
{
    int rc = uf_csv_sheet_parse_body(err, text, delim, bom, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_SHEET_PARSE, "siB", text, (int)delim, (int)bom);
    return rc;
}

static int uf_csv_sheet_format_body(uf_err *err, const uf_rows *table, int delim, int newline, int mode, int flags, char **out)
{
    UF_BEGIN(c, err);
    uf_sb b;
    char d;
    const char *nl;
    size_t i;
    *out = NULL;
    d = delim_ch(&c, delim);
    if (newline < 0 || newline > 2) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "改行の番号が不正です");
    if (flags < 0 || flags > 3) uf_invalid_msg_code(&c, UF_CSV_E_BAD_FLAGS, NULL, "flags が不正です");
    nl = newline == 0 ? "\r\n" : newline == 1 ? "\n" : "\r";
    uf_sb_init(&c, &b);
    if (flags & 1) uf_sb_put(&c, &b, BOM);
    for (i = 0; i < table->n; i++) {
        if (i) uf_sb_put(&c, &b, nl);
        join_row(&c, &b, &table->rows[i], d, mode);
    }
    if ((flags & 2) && table->n) uf_sb_put(&c, &b, nl);
    *out = uf_xstrdup(&c, uf_sb_str(&c, &b));
    return UF_END(c, err);
}

int uf_csv_sheet_format(uf_err *err, const uf_rows *table, int delim, int newline, int mode, int flags, char **out)
{
    int rc = uf_csv_sheet_format_body(err, table, delim, newline, mode, flags, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_SHEET_FORMAT, "niiii", (table ? table->n : (size_t)0), (int)delim, (int)newline, (int)mode, (int)flags);
    return rc;
}

int uf_csv_sheet_detect_delimiter(uf_err *err, const char *text, int *out)
{
    UF_BEGIN(c, err);
    static const char DS[4] = {',', '\t', ';', '|'};
    long long counts[4] = {0, 0, 0, 0};
    int inq = 0, best = 0, k;
    size_t i = 0, n;
    *out = 0;
    if (strncmp(text, BOM, 3) == 0) text += 3;
    n = strlen(text);
    while (i < n) {
        char ch = text[i];
        if (ch == '"') {
            if (inq && i + 1 < n && text[i + 1] == '"') { i += 2; continue; }
            inq = !inq;
        } else if (!inq) {
            if (ch == '\r' || ch == '\n') {
                if (counts[0] || counts[1] || counts[2] || counts[3]) break;
            } else {
                for (k = 0; k < 4; k++) if (ch == DS[k]) counts[k]++;
            }
        }
        i++;
    }
    for (k = 1; k < 4; k++) if (counts[k] > counts[best]) best = k;
    *out = best;
    return UF_END(c, err);
}

static int uf_csv_sheet_record_count_body(uf_err *err, const char *text, int delim, long long *out)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    *out = 0;
    sheet_parse(&c, text, delim, 1, &tb);
    *out = (long long)tb.n;
    return UF_END(c, err);
}

int uf_csv_sheet_record_count(uf_err *err, const char *text, int delim, long long *out)
{
    int rc = uf_csv_sheet_record_count_body(err, text, delim, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_SHEET_RECORD_COUNT, "si", text, (int)delim);
    return rc;
}

static int uf_csv_sheet_column_counts_body(uf_err *err, const char *text, int delim, long long **out, size_t *n)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    size_t i;
    long long *p;
    *out = NULL;
    *n = 0;
    sheet_parse(&c, text, delim, 1, &tb);
    p = (long long *)uf_xalloc(&c, (tb.n ? tb.n : 1) * sizeof(long long));
    for (i = 0; i < tb.n; i++) p[i] = (long long)tb.rows[i].n;
    *out = p;
    *n = tb.n;
    return UF_END(c, err);
}

int uf_csv_sheet_column_counts(uf_err *err, const char *text, int delim, long long **out, size_t *n)
{
    int rc = uf_csv_sheet_column_counts_body(err, text, delim, out, n);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_SHEET_COLUMN_COUNTS, "si", text, (int)delim);
    return rc;
}

static int uf_csv_sheet_check_columns_body(uf_err *err, const char *text, int delim, long long expected, long long *out)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    size_t i;
    long long want;
    *out = 0;
    if (expected < 0) uf_invalid_msg_code(&c, UF_CSV_E_NEGATIVE_COLUMN_COUNT, NULL, "項目の数が負です");
    sheet_parse(&c, text, delim, 1, &tb);
    if (tb.n == 0) return UF_END(c, err);
    want = expected == 0 ? (long long)tb.rows[0].n : expected;
    for (i = 0; i < tb.n; i++) {
        if ((long long)tb.rows[i].n != want) {
            *out = (long long)i + 1;
            break;
        }
    }
    return UF_END(c, err);
}

int uf_csv_sheet_check_columns(uf_err *err, const char *text, int delim, long long expected, long long *out)
{
    int rc = uf_csv_sheet_check_columns_body(err, text, delim, expected, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_SHEET_CHECK_COLUMNS, "sil", text, (int)delim, (long long)expected);
    return rc;
}

static int uf_csv_sheet_get_cell_body(uf_err *err, const char *text, int delim, long long row, long long col, char **out)
{
    UF_BEGIN(c, err);
    uf_tb tb;
    *out = NULL;
    if (row < 1 || col < 1) uf_invalid_msg_code(&c, UF_CSV_E_ROW_COL_TOO_SMALL, NULL, "行・列は 1 以上です");
    sheet_parse(&c, text, delim, 1, &tb);
    if ((unsigned long long)row <= tb.n && (unsigned long long)col <= tb.rows[row - 1].n)
        *out = uf_xstrdup(&c, tb.rows[row - 1].cells[col - 1]);
    return UF_END(c, err);
}

int uf_csv_sheet_get_cell(uf_err *err, const char *text, int delim, long long row, long long col, char **out)
{
    int rc = uf_csv_sheet_get_cell_body(err, text, delim, row, col, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_SHEET_GET_CELL, "sill", text, (int)delim, (long long)row, (long long)col);
    return rc;
}

/* ---- Excel の列名・セル番地 ---- */

static int is_letter(char ch) { return (ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z'); }

static long long col_num(uf_ctx *c, const char *letters, size_t n)
{
    long long v = 0;
    size_t i;
    for (i = 0; i < n; i++) {
        char ch = letters[i];
        v = v * 26 + ((ch >= 'a' ? ch - 'a' + 'A' : ch) - 64);
        if (v > MAX_COL) uf_range_msg_code(c, UF_CSV_E_COLUMN_BEYOND_XFD, "列が XFD を超えています");
    }
    return v;
}

static char *col_name(uf_ctx *c, long long n)
{
    char buf[16];
    int len = 0, i;
    char *s;
    if (n < 1) uf_invalid_msg_code(c, UF_CSV_E_COLUMN_NUMBER_TOO_SMALL, NULL, "列番号は 1 以上です");
    if (n > MAX_COL) uf_range_msg_code(c, UF_CSV_E_COLUMN_BEYOND_XFD, "列番号が 16384 を超えています");
    while (n > 0) {
        long long r = (n - 1) % 26;
        n = (n - 1) / 26;
        buf[len++] = (char)('A' + r);
    }
    s = (char *)uf_alloc(c, (size_t)len + 1);
    for (i = 0; i < len; i++) s[i] = buf[len - 1 - i];
    return s;
}

static void parse_ref(uf_ctx *c, const char *s, long long *col, long long *row)
{
    size_t i = 0, j, n = strlen(s), dn;
    const char *digits;
    if (s[0] == '$') i = 1;
    j = i;
    while (j < n && is_letter(s[j])) j++;
    if (j == i) uf_invalid_msg_code(c, UF_CSV_E_BAD_COLUMN_NAME, NULL, "列の英字がありません");
    {
        size_t le = j;
        if (j < n && s[j] == '$') j++;
        digits = s + j;
        dn = strlen(digits);
        if (dn == 0 || !is_digits(digits, dn) || digits[0] == '0') uf_invalid_msg_code(c, UF_CSV_E_BAD_ROW_NUMBER, NULL, "行番号が不正です");
        *col = col_num(c, s + i, le - i);
    }
    if (dn > 7 || atoll(digits) > MAX_ROW) uf_range_msg_code(c, UF_CSV_E_ROW_BEYOND_LIMIT, "行が 1048576 を超えています");
    *row = atoll(digits);
}

static int uf_csv_cell_column_to_number_body(uf_err *err, const char *letters, int *out)
{
    UF_BEGIN(c, err);
    size_t i, n = strlen(letters);
    *out = 0;
    if (n == 0) uf_invalid_msg_code(&c, UF_CSV_E_BAD_COLUMN_NAME, NULL, "列名ではありません");
    for (i = 0; i < n; i++) if (!is_letter(letters[i])) uf_invalid_msg_code(&c, UF_CSV_E_BAD_COLUMN_NAME, NULL, "列名ではありません");
    *out = (int)col_num(&c, letters, n);
    return UF_END(c, err);
}

int uf_csv_cell_column_to_number(uf_err *err, const char *letters, int *out)
{
    int rc = uf_csv_cell_column_to_number_body(err, letters, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_CELL_COLUMN_TO_NUMBER, "s", letters);
    return rc;
}

static int uf_csv_cell_number_to_column_body(uf_err *err, long long n, char **out)
{
    UF_BEGIN(c, err);
    *out = NULL;
    *out = uf_xstrdup(&c, col_name(&c, n));
    return UF_END(c, err);
}

int uf_csv_cell_number_to_column(uf_err *err, long long n, char **out)
{
    int rc = uf_csv_cell_number_to_column_body(err, n, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_CELL_NUMBER_TO_COLUMN, "l", (long long)n);
    return rc;
}

static int uf_csv_cell_parse_ref_body(uf_err *err, const char *ref, long long out[2])
{
    UF_BEGIN(c, err);
    out[0] = out[1] = 0;
    parse_ref(&c, ref, &out[0], &out[1]);
    return UF_END(c, err);
}

int uf_csv_cell_parse_ref(uf_err *err, const char *ref, long long out[2])
{
    int rc = uf_csv_cell_parse_ref_body(err, ref, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_CELL_PARSE_REF, "s", ref);
    return rc;
}

static int uf_csv_cell_format_ref_body(uf_err *err, long long col, long long row, int absolute, char **out)
{
    UF_BEGIN(c, err);
    char *name;
    *out = NULL;
    if (absolute < 0 || absolute > 3) uf_invalid_msg_code(&c, UF_COM_E_BAD_ENUM, NULL, "絶対参照の番号が不正です");
    name = col_name(&c, col);
    if (row < 1) uf_invalid_msg_code(&c, UF_CSV_E_BAD_ROW_NUMBER, NULL, "行番号は 1 以上です");
    if (row > MAX_ROW) uf_range_msg_code(&c, UF_CSV_E_ROW_BEYOND_LIMIT, "行が 1048576 を超えています");
    *out = uf_xstrdup(&c, uf_sprintf(&c, "%s%s%s%lld", (absolute == 1 || absolute == 2) ? "$" : "", name,
                                     (absolute == 1 || absolute == 3) ? "$" : "", row));
    return UF_END(c, err);
}

int uf_csv_cell_format_ref(uf_err *err, long long col, long long row, int absolute, char **out)
{
    int rc = uf_csv_cell_format_ref_body(err, col, row, absolute, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_CELL_FORMAT_REF, "lli", (long long)col, (long long)row, (int)absolute);
    return rc;
}

static int uf_csv_cell_parse_range_body(uf_err *err, const char *ref, long long out[4])
{
    UF_BEGIN(c, err);
    const char *colon = strchr(ref, ':');
    char *a, *b;
    long long c1, r1, c2, r2;
    out[0] = out[1] = out[2] = out[3] = 0;
    if (colon && strchr(colon + 1, ':')) uf_invalid_msg_code(&c, UF_CSV_E_BAD_RANGE, NULL, "範囲の書き方が不正です");
    if (colon) {
        a = uf_strndup(&c, ref, (size_t)(colon - ref));
        b = uf_strdup(&c, colon + 1);
    } else {
        a = uf_strdup(&c, ref);
        b = a;
    }
    parse_ref(&c, a, &c1, &r1);
    parse_ref(&c, b, &c2, &r2);
    out[0] = c1 < c2 ? c1 : c2;
    out[1] = r1 < r2 ? r1 : r2;
    out[2] = c1 > c2 ? c1 : c2;
    out[3] = r1 > r2 ? r1 : r2;
    return UF_END(c, err);
}

int uf_csv_cell_parse_range(uf_err *err, const char *ref, long long out[4])
{
    int rc = uf_csv_cell_parse_range_body(err, ref, out);
    if (rc < 0) UF_LOOK_ERR(err, UF_CSV_LOOK_CELL_PARSE_RANGE, "s", ref);
    return rc;
}
