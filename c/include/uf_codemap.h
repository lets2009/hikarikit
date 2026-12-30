/*
 * JP Hikari Kit コード変換表モジュール（C 版）  codemap
 *
 * 旧コード → 新コードの変換表の適用（ゆれの吸収・見つからないとき・1 対多の扱い）、検査（空・重複・1 対多・循環・連鎖）、
 * ひっくり返す・つなぐ。手本は Python 版 python/hikarikit/codemap/、説明書は 説明書_データ移行モジュール.md、共通の正解表は tests/vectors/codemap_*.tsv。
 * 依存: bizcore・migrate（内部の部品 uf_mg_*）。
 *
 * - 作りの考え方（戻り値・エラーの場所 err・確保して返すものの解放）は uf_bizcore.h の冒頭。
 * - 関数名は関数の id（codemap.map.apply）の . を _ にして uf_ を付ける（uf_codemap_map_apply）。
 * - 変換表は「旧|新」の 2 列以上の行の表（足りない行は !INVALID@map:行）。オプションは 名前=値;…（spec）。
 * - 文字列は uf_free、表は uf_rows_free、文字列の一覧（uf_row）は uf_row_free（uf_lists.h）で解放する。失敗したときは何も確保されない。
 */
#ifndef UF_CODEMAP_H
#define UF_CODEMAP_H

#include <stddef.h>

#include "uf_bizcore.h"
#include "uf_migrate.h"

#ifdef __cplusplus
extern "C" {
#endif

/* 変換表のキーのゆれをそろえる（fold 0〜7: 1 前後の空白・2 全角→半角・4 英大→小） */
int uf_codemap_map_normalize_key(uf_err *err, const char *code, int fold, char **out);
/* 旧コードを新コードに変える（missing 0 誤り・1 そのまま・2 空・3 default=値。dup 0 誤り・1 最初・2 最後） */
int uf_codemap_map_apply(uf_err *err, const char *code, const uf_rows *mp, const char *options, char **out);
/* コードの一覧をまとめて変える（誤りは !INVALID@何番目） */
int uf_codemap_map_apply_all(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options, uf_row *out);
/* 表の 1 列のコードを変える（誤りは !INVALID@行:列） */
int uf_codemap_map_apply_column(uf_err *err, const uf_rows *table, int col, const uf_rows *mp, const char *options, uf_rows *out);
/* 変換表の誤り 行|旧|新|番号|理由（番号 1 旧が空・2 新が空・3 重複・4 1 対多・5 旧＝新・6 循環・7 連鎖） */
int uf_codemap_map_check(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out);
int uf_codemap_map_find_cycles(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out);
int uf_codemap_map_many_to_one(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out);
int uf_codemap_map_one_to_many(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out);
int uf_codemap_map_invert(uf_err *err, const uf_rows *mp, const char *options, uf_rows *out);
/* 変換表に無いコード（抜け）／使われていない旧コード */
int uf_codemap_map_unmapped(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options, uf_row *out);
int uf_codemap_map_unused(uf_err *err, char *const *codes, size_t n, const uf_rows *mp, const char *options, uf_row *out);
/* 2 つの変換表をつなぐ（旧→中間→新） */
int uf_codemap_map_compose(uf_err *err, const uf_rows *a, const uf_rows *b, const char *options, uf_rows *out);

#ifdef __cplusplus
}
#endif

#endif /* UF_CODEMAP_H */
