/*
 * JP Hikari Kit 差分の抽出モジュール（C 版）  delta
 *
 * 前後の 2 つの表をキーで突き合わせて、追加（A）・削除（D）・変更（C。変わった列ごと）・変更なし（U）を抽出する。
 * 手本は Python 版 python/hikarikit/delta/、説明書は 説明書_データ移行モジュール.md（5.）、共通の正解表は tests/vectors/delta_*.tsv。
 * 依存: bizcore・migrate（内部の部品 uf_mg_*）。
 *
 * - 作りの考え方（戻り値・エラーの場所 err・確保して返すものの解放）は uf_bizcore.h の冒頭。
 * - 関数名は関数の id（delta.diff.diff）の . を _ にして uf_ を付ける（uf_delta_diff_diff）。
 * - spec: key=1,2（キーの列。必須・20 列まで）・cols=3,4（比べる列。既定はキー以外の全列）・header=1・dupkey（同じキーが重複したとき
 *   0 誤り !INVALID@before:行／after:行・1 最初・2 最後）・trim=1・num=3（数として比べる列）。
 * - キーは文字としてコードポイント順に並べて比べる（キーの並べ替えとマージ。O(n log n)）。
 * - 表は uf_rows_free で解放する。失敗したときは何も確保されない（出力は NULL・0 になる）。
 */
#ifndef UF_DELTA_H
#define UF_DELTA_H

#include <stddef.h>

#include "uf_bizcore.h"
#include "uf_migrate.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 差分の行 種別|列|前の値|後の値|キー…（A 追加・D 削除は列が 0・値が空。C 変更は変わった列ごとに 1 行） */
int uf_delta_diff_diff(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out);
/* 追加された行（後の表の行）・削除された行（前の表の行）・変更された行（後の姿） */
int uf_delta_diff_added(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out);
int uf_delta_diff_deleted(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out);
int uf_delta_diff_changed_rows(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out);
/* 列ごとの変更の件数 列|件数 */
int uf_delta_diff_changed_columns(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, uf_rows *out);
/* 追加・変更・削除・変更なしの件数（out[0..3]） */
int uf_delta_diff_summary(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, long long out[4]);
/* 差分が無いか（*out は 1 か 0） */
int uf_delta_diff_is_same(uf_err *err, const uf_rows *before, const uf_rows *after, const char *spec, int *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_DELTA_H */
