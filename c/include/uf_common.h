/*
 * JP Hikari Kit 共通の定義（C 版）
 *
 * エラー番号を日付モジュール（uf_date.h）と文字モジュール（uf_text.h）で共有する。
 * どちらのヘッダからも include され、重複しても問題ない。
 */
#ifndef UF_COMMON_H
#define UF_COMMON_H

/* ---- エラー番号 ---------------------------------------------------- */
#define UF_OK            0
#define UF_ERR_RANGE    -1  /* 対応範囲の外 */
#define UF_ERR_INVALID  -2  /* 存在しない日付・不正な引数・使えない文字 */
#define UF_ERR_BUFFER   -3  /* 出力用のバッファが小さい */
#define UF_ERR_PARSE    -4  /* 文字列を読み取れない（不正な UTF-8 を含む） */
#define UF_ERR_PROTOCOL -5  /* 表の引数の列の数が決まった形と違う（拡充の新しいモジュール。docs/boundary-rules.md §2.1） */
#define UF_ERR_NOMEM    -6  /* メモリが足りない */

#endif /* UF_COMMON_H */
