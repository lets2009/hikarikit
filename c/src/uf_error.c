/* JP Hikari Kit エラー番号（C 版）。仕様は include/uf_error.h */
#include "uf_error.h"

#include <stddef.h>

#if defined(__GNUC__) || defined(__clang__)
#define UF_THREAD __thread
#elif defined(_MSC_VER)
#define UF_THREAD __declspec(thread)
#elif defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
#define UF_THREAD _Thread_local
#else
#define UF_THREAD
#endif

static UF_THREAD const char *last_code = NULL;

const char *uf_last_error_code(void) { return last_code; }

void uf_clear_error(void) { last_code = NULL; }

int uf_fail(int rc, const char *code)
{
    last_code = code;
    return rc;
}
