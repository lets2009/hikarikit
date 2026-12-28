/*
 * JP Hikari Kit エラー番号（C 版）
 *
 * 関数が負の値（UF_ERR_…）を返したあとに uf_last_error_code() を呼ぶと、理由ごとの番号（"HK-LAW-0012" など）が分かる。
 * 番号の一覧は docs/error-codes.md。
 *
 *   if (uf_court_suit_fee(amount, UF_COURT_NEW_PAPER, 1, &fee) < 0)
 *       fprintf(stderr, "%s\n", uf_last_error_code());
 *
 * - errno と同じ考え方で、スレッドごとに直前の失敗を 1 つだけ持つ。成功した呼び出しでは変わらない。
 *   戻り値が負のときだけ、次の関数を呼ぶ前に読むこと。
 * - まだ番号の付いていない関数の失敗では変わらない。混ざらないように、呼ぶ前に uf_clear_error() を呼ぶと確実
 *   （番号が無ければ NULL になる）。
 * - スレッドごとの変数を持たないコンパイラでは、全体で 1 つになる（戻り値には影響しない）。
 */
#ifndef UF_ERROR_H
#define UF_ERROR_H

#include "uf_com_errors.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 直前の失敗の番号。無ければ NULL。返した文字列は解放しない */
const char *uf_last_error_code(void);

/* 番号を消す */
void uf_clear_error(void);

/* 内部用: 番号を控えて rc をそのまま返す。code は消えない文字列（定数）だけ */
int uf_fail(int rc, const char *code);

#ifdef __cplusplus
}
#endif

#endif /* UF_ERROR_H */
