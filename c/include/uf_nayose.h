/*
 * JP Hikari Kit 名寄せモジュール（C 版）
 *
 *   名寄せ・突合・入金消込の土台になる「ゆれをそろえる」処理（第 1 段：正規化）。手順は ../説明書_名寄せモジュール.md。
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（グローバルな状態を持たない）。
 *   内部の作業用に malloc を使い、戻る前に必ず free する（呼び出し側が解放するものはない）。
 *   確保に失敗したときは UF_ERR_BUFFER を返す。
 * - 文字列はすべて UTF-8（NUL 終端）。不正な UTF-8（途中で切れた列・過長表現・サロゲート・U+10FFFF 超え）を
 *   含む入力は UF_ERR_PARSE で断る。位置・長さは文字（コードポイント）で数える。𠮷 などの 4 バイト文字も 1 文字。
 * - 出力は呼び出し側のバッファ（out, outsize）に書く。終端の '\0' を含めて入らなければ UF_ERR_BUFFER。
 *   outsize が 1 以上なら、失敗したときも out は必ず '\0' で終わる（空になる）。
 *   必要な大きさの目安: 1 文字は最大 18 文字に増える（㍿・㌀ など）ので、入力のバイト数 × 8 + 1 あれば足りる。
 * - flags が 0〜255 の外、corp_mode が 0〜2 の外、ポインタが NULL のときは UF_ERR_INVALID。
 * - 外部のライブラリも、C ライブラリの正規化機能も使わない。表は uf_nayose_table.c に埋め込み
 *   （tools/embed_nayose_c.py が生成。手で編集しない）。
 */
#ifndef UF_NAYOSE_H
#define UF_NAYOSE_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* flags（足し合わせて指定する） */
#define UF_NAYOSE_WIDTH       1   /* 英数字・記号は半角、カナは全角。ｶﾞ → ガ */
#define UF_NAYOSE_COMPAT      2   /* 囲み文字・単位記号・互換漢字などを分解（㈱ → (株)） */
#define UF_NAYOSE_KANJI       4   /* 旧字体・異体字を標準の字に */
#define UF_NAYOSE_SPACE       8   /* 空白を取り除く */
#define UF_NAYOSE_CASE       16   /* 英字を大文字に */
#define UF_NAYOSE_HYPHEN     32   /* ハイフン・長音・ダッシュの類を 1 種類に */
#define UF_NAYOSE_SYMBOL     64   /* 中黒・読点・括弧などを取り除く */
#define UF_NAYOSE_KANA_LOOSE 128  /* カナのゆれを吸収（濁点を外す・小書きを大書きに・長音を取る） */
#define UF_NAYOSE_STANDARD   63   /* WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN */
#define UF_NAYOSE_LOOSE     255   /* 全部 */

/* corp_mode */
#define UF_NAYOSE_CORP_KEEP   0   /* 法人格はそのまま */
#define UF_NAYOSE_CORP_REMOVE 1   /* 取り除く */
#define UF_NAYOSE_CORP_UNIFY  2   /* 種類ごとの正式名にそろえる */

/* company_parts の position */
#define UF_NAYOSE_POS_NONE  0
#define UF_NAYOSE_POS_FRONT 1
#define UF_NAYOSE_POS_BACK  2

/* 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE */
int uf_nayose_normalize_text(const char *in, int flags, char *out, size_t outsize);

/* 旧字体・異体字を標準の字に置き換えるだけ（flags なし） */
int uf_nayose_standard_kanji(const char *in, char *out, size_t outsize);

/* 法人格の種類（*type、0=なし。番号は tests/vectors/nayose_table_corp.tsv の id）・位置（*position）・
 * 本体（body, bodysize）を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。
 * type・position は NULL でもよい。 */
int uf_nayose_company_parts(const char *in, int *type, int *position, char *body, size_t bodysize);

/* 会社・法人名。corp_mode が 1・2 のときは検出のために先に COMPAT・WIDTH・KANJI をかける */
int uf_nayose_normalize_company(const char *in, int flags, int corp_mode, char *out, size_t outsize);

/* 個人の氏名（前後の空白を取り除いてから normalize_text） */
int uf_nayose_normalize_person(const char *in, int flags, char *out, size_t outsize);

/* 読みのカナ（ひらがな → カタカナ、WIDTH は必ず行う） */
int uf_nayose_normalize_kana(const char *in, int flags, char *out, size_t outsize);

/* 住所（COMPAT・WIDTH・HYPHEN は必ず行う。漢数字・丁目番地号・ヶ・ノ をそろえる） */
int uf_nayose_normalize_address(const char *in, int flags, char *out, size_t outsize);

#ifdef __cplusplus
}
#endif

#endif /* UF_NAYOSE_H */
