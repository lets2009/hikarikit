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
 * - 失敗の文の末尾に付く「（引数 amount: 負の数）」は、uf_last_error_detail() で取れる（どの引数が、どんな値の形だったか。
 *   金額・日付・文字列は個人情報になり得るので値は書かず、形（負の数・12 文字など）だけ。区分の番号・日数・桁数などは値を書く）。
 *   uf_err を受け取る関数では、uf_err の文（msg）の末尾にも同じ文が付く。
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

/* 直前の失敗の「（引数 名前: 形）」だけ（UTF-8）。付かない失敗・失敗が無いときは空の文字列 ""（NULL は返さない）。
 * 返した文字列は次にこの関数群を呼ぶまで有効で、解放しない。番号と同じく、戻り値が負のときだけ、次の関数を呼ぶ前に読むこと */
const char *uf_last_error_detail(void);

/* 番号と「（引数 …）」を消す */
void uf_clear_error(void);

/* 内部用: 番号を控えて rc をそのまま返す（「（引数 …）」は空にする）。code は消えない文字列（定数）だけ */
int uf_fail(int rc, const char *code);

#ifdef __cplusplus
}
#endif

#endif /* UF_ERROR_H */
