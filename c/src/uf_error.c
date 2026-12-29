/* JP Hikari Kit エラー番号（C 版）。仕様は include/uf_error.h。「（引数 …）」の部品は src/uf_look.h */
#include "uf_error.h"
#include "uf_look.h"

#include <stdarg.h>
#include <stdio.h>
#include <string.h>

#if defined(__GNUC__) || defined(__clang__)
#define UF_THREAD __thread
#elif defined(_MSC_VER)
#define UF_THREAD __declspec(thread)
#elif defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
#define UF_THREAD _Thread_local
#else
#define UF_THREAD
#endif

#define DETAIL_MAX 256   /* 「（引数 …）」の置き場。はみ出すときは「、」の区切りで切って「）」で閉じる */
#define LOOK_MAX 32      /* 1 つの関数の引数の数の上限 */

static UF_THREAD const char *last_code = NULL;
static UF_THREAD char last_detail[DETAIL_MAX];

const char *uf_last_error_code(void) { return last_code; }

const char *uf_last_error_detail(void) { return last_detail; }

void uf_clear_error(void)
{
    last_code = NULL;
    last_detail[0] = '\0';
}

int uf_fail(int rc, const char *code)
{
    last_code = code;
    last_detail[0] = '\0';
    return rc;
}

/* ---- 見る引数（エラーのときだけ動く。エラーの起きないときの速さには関わらない） ---- */

typedef struct { char type; long long v; const char *s; size_t n; } look_val;

/* 値の書き方（docs/error-detail.md）。show が真なら値、偽なら形だけ */
static void shape(char *out, size_t cap, const look_val *x, int show)
{
    switch (x->type) {
    case 'l': case 'i': {
        unsigned long long m;
        int digits = 1;
        if (show) { snprintf(out, cap, "%lld", x->v); return; }
        if (x->v < 0) { snprintf(out, cap, "負の数"); return; }
        if (x->v == 0) { snprintf(out, cap, "0"); return; }
        for (m = (unsigned long long)x->v; m >= 10; m /= 10) digits++;
        snprintf(out, cap, "%d 桁の数", digits);
        return;
    }
    case 'B':
        snprintf(out, cap, "%s", show ? (x->v ? "true" : "false") : "値");
        return;
    case 's': {
        size_t n = 0;
        const unsigned char *p = (const unsigned char *)x->s;
        if (!p) { snprintf(out, cap, "値なし"); return; }
        if (!*p) { snprintf(out, cap, "空の文字列"); return; }
        for (; *p; p++) if ((*p & 0xC0) != 0x80) n++;   /* UTF-8 の続きのバイトは数えない（コードポイント） */
        snprintf(out, cap, "%lu 文字", (unsigned long)n);
        return;
    }
    case 'd': snprintf(out, cap, "日付"); return;
    case 'n': snprintf(out, cap, "%lu 件", (unsigned long)x->n); return;
    case 'b': snprintf(out, cap, "%lu バイト", (unsigned long)x->n); return;
    default: snprintf(out, cap, "値"); return;
    }
}

/* 「（引数 a: 形、b: 形）」を out（cap バイト）に書く。入りきらない分は「、」の区切りで落とす。1 つも入らなければ空 */
static void build(char *out, size_t cap, const char *const *nm, const size_t *nl, const int *show, const look_val *vals,
                  const int *idx, int nidx)
{
    static const char head[] = "（引数 ", sep[] = "、", tail[] = "）";
    size_t len = sizeof head - 1;
    int i, added = 0;
    if (cap < sizeof head + sizeof tail) { if (cap) out[0] = '\0'; return; }
    memcpy(out, head, len);
    for (i = 0; i < nidx; i++) {
        char sh[48];
        size_t add, k = (size_t)idx[i], slen = 0;
        if (show[k] < 0) { sh[0] = '\0'; }   /* 名前だけを書く引数 */
        else { shape(sh, sizeof sh, &vals[k], show[k]); slen = strlen(sh) + 2; }   /* ": " */
        add = nl[k] + slen + (added ? sizeof sep - 1 : 0);
        if (len + add + (sizeof tail - 1) + 1 > cap) break;
        if (added) { memcpy(out + len, sep, sizeof sep - 1); len += sizeof sep - 1; }
        memcpy(out + len, nm[k], nl[k]);
        len += nl[k];
        if (slen) { out[len++] = ':'; out[len++] = ' '; memcpy(out + len, sh, slen - 2); len += slen - 2; }
        added++;
    }
    if (!added) { out[0] = '\0'; return; }
    memcpy(out + len, tail, sizeof tail);
}

void uf_look_apply(char *msg, size_t cap, const char *code, const char *where, const char *spec, const char *types, ...)
{
    const char *bar = strchr(spec, '|'), *p;
    const char *nm[LOOK_MAX];
    size_t nl[LOOK_MAX];
    int show[LOOK_MAX], idx[LOOK_MAX], nidx = 0, nn = 0, i;
    look_val vals[LOOK_MAX];
    va_list ap;
    char detail[DETAIL_MAX];
    size_t clen;
    last_detail[0] = '\0';
    if (!code || !bar) return;
    /* 引数の値を、型の印の順に読む */
    memset(vals, 0, sizeof vals);
    va_start(ap, types);
    for (i = 0; types[i] && i < LOOK_MAX; i++) {
        vals[i].type = types[i];
        switch (types[i]) {
        case 'l': vals[i].v = va_arg(ap, long long); break;
        case 'i': case 'B': vals[i].v = va_arg(ap, int); break;
        case 's': vals[i].s = va_arg(ap, const char *); break;
        case 'P': {   /* long long へのポインタ。NULL は値なし */
            const long long *q = va_arg(ap, const long long *);
            if (q) { vals[i].type = 'l'; vals[i].v = *q; } else { vals[i].type = 's'; vals[i].s = NULL; }
            break;
        }
        case 'n': case 'b': vals[i].n = va_arg(ap, size_t); break;
        default: break;   /* d は値を取らない */
        }
    }
    va_end(ap);
    /* 名前の並び（| の左） */
    for (p = spec; p < bar && nn < LOOK_MAX;) {
        const char *q = p;
        size_t len;
        while (q < bar && *q != ',') q++;
        len = (size_t)(q - p);
        show[nn] = 0;
        if (len && (p[len - 1] == '=' || p[len - 1] == '-')) { show[nn] = p[len - 1] == '=' ? 1 : -1; len--; }
        nm[nn] = p;
        nl[nn] = len;
        nn++;
        p = q < bar ? q + 1 : q;
    }
    /* 番号に対応する見る引数（| の右。「HK-…=0.1」を空白でつないだもの） */
    clen = strlen(code);
    for (p = bar + 1; *p;) {
        const char *q = p;
        while (*q && *q != ' ') q++;
        if ((size_t)(q - p) > clen && strncmp(p, code, clen) == 0 && p[clen] == '=') {
            const char *r = p + clen + 1;
            while (r < q && nidx < LOOK_MAX) {
                int k = 0;
                while (r < q && *r >= '0' && *r <= '9') k = k * 10 + (*r++ - '0');
                if (k < nn) idx[nidx++] = k;
                if (r < q && *r == '.') r++; else break;
            }
            break;
        }
        p = *q ? q + 1 : q;
    }
    /* 候補が 2 つ以上で、エラーの場所（: の前）が候補の引数の名前なら、その 1 つだけにする */
    if (where && nidx > 1) {
        const char *c = strchr(where, ':');
        size_t wl = c ? (size_t)(c - where) : strlen(where);
        int keep[LOOK_MAX], nk = 0;
        for (i = 0; i < nidx; i++)
            if (nl[idx[i]] == wl && strncmp(nm[idx[i]], where, wl) == 0) keep[nk++] = idx[i];
        if (nk) { memcpy(idx, keep, (size_t)nk * sizeof *idx); nidx = nk; }
    }
    if (msg && cap) {   /* 内側の公開の関数が付けた文は、いちばん外側の引数で書き直す */
        static const char at[] = "（引数 ";
        char *cut = strstr(msg, at);
        size_t used;
        if (cut) *cut = '\0';
        used = strlen(msg);
        if (nidx && used < cap) {
            build(msg + used, cap - used, nm, nl, show, vals, idx, nidx);
        }
    }
    if (nidx) build(detail, sizeof detail, nm, nl, show, vals, idx, nidx); else detail[0] = '\0';
    memcpy(last_detail, detail, strlen(detail) + 1);
}
