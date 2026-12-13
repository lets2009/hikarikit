/*
 * JP Hikari Kit 文字モジュール（C 版）
 *
 *   全角⇔半角 / ひらがな⇔カタカナ / 全銀フォーマット用の半角カナ / 口座名義の略語 / CP932
 *
 * - C99。標準ライブラリだけで動く。スレッド安全（内部に状態を持たない）。メモリの確保もしない。
 * - 文字列はすべて UTF-8（NUL 終端）。不正な UTF-8（途中で切れた列・過長表現・サロゲート・
 *   U+10FFFF 超え）を含む入力は、出力を作る前に UF_ERR_PARSE で断る。
 * - 出力は呼び出し側のバッファ（out, outsize）に書く。終端の '\0' を含めて入らなければ UF_ERR_BUFFER。
 *   outsize が 1 以上なら、失敗したときも out は必ず '\0' で終わる（中身は途中まで／空）。
 * - 位置はすべて「入力のコードポイント位置（0 始まり）」。サロゲートペア相当の 4 バイト文字も 1 と数える。
 * - 変換の対象でない文字（漢字など）はそのまま残す。4 バイト文字（𠮷 など）も壊さない。
 */
#ifndef UF_TEXT_H
#define UF_TEXT_H

#include <stddef.h>

#include "uf_common.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ---- 全角⇔半角・ひらがな⇔カタカナ ----------------------------------- */

#define UF_KANA_ALNUM   1  /* 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9） */
#define UF_KANA_SYMBOL  2  /* 英数字以外の記号（！-～ ⇔ !-~。コード位置で対応） */
#define UF_KANA_SPACE   4  /* 空白（全角空白 U+3000 ⇔ 半角空白） */
#define UF_KANA_KANA    8  /* カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ） */
#define UF_KANA_ALL    15  /* 全部 */

/* 全角 → 半角。flags は UF_KANA_* の組み合わせ。濁点つきの全角カナは半角 2 文字になる。
 * 戻り値: UF_OK / UF_ERR_PARSE / UF_ERR_BUFFER / UF_ERR_INVALID（in か out が NULL） */
int uf_to_hankaku(const char *in, int flags, char *out, size_t outsize);

/* 半角 → 全角。flags は同上。ｶﾞ のような 2 文字は 1 文字（ガ）にまとめる */
int uf_to_zenkaku(const char *in, int flags, char *out, size_t outsize);

/* ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない */
int uf_hiragana_to_katakana(const char *in, char *out, size_t outsize);

/* カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま */
int uf_katakana_to_hiragana(const char *in, char *out, size_t outsize);

/* ---- 全銀フォーマット ------------------------------------------------ */

/* 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名用の半角カナにする。
 * 使える文字: 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
 * ext が 0 以外なら EDI 情報などで使える \（円記号）/ ｢ ｣ も通す。
 *   - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
 *   - 小さい字は大きい字に（ｯ → ﾂ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
 *   - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
 * 使えない文字（漢字・、 。 , & など）があれば UF_ERR_INVALID を返し、
 * *err_pos（NULL 可）に最初の使えない文字の位置を入れる。それ以外のエラーでは *err_pos は変えない。 */
int uf_zengin(const char *in, int ext, char *out, size_t outsize, size_t *err_pos);

/* uf_zengin の結果を JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列にして返す。
 * 長さは *len（NULL 可）に入る。バイト列は '\0' で終わらせない（outsize が長さちょうどでもよい）。
 * 余裕があれば末尾に '\0' を 1 つ付けるが、長さには含めない。入らなければ UF_ERR_BUFFER。 */
int uf_zengin_bytes(const char *in, int ext, unsigned char *out, size_t outsize,
                    size_t *len, size_t *err_pos);

/* 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、
 * 残りは全銀カナにする。
 *   株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
 *   ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
 * 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
 * 略語に隣り合う空白と、前後の空白は取り除く。
 * 同じ種類の略語が 2 回出たら UF_ERR_INVALID（*err_pos は 2 回目の位置）。
 * 漢字の名称（商事 など）が残っていても UF_ERR_INVALID（名称部分はカナで渡す）。 */
int uf_zengin_account_name(const char *in, int ext, char *out, size_t outsize, size_t *err_pos);

/* 略語の種類 */
enum uf_abbr_category {
    UF_ABBR_CORP     = 0, /* 法人略語（株式会社 → ｶ など）。かっこを付ける */
    UF_ABBR_OFFICE   = 1, /* 営業所略語（営業所 → ｴｲ など）。かっこを付ける */
    UF_ABBR_BUSINESS = 2  /* 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない */
};

/* 略語表の 1 行。文字列は静的領域にあり、解放しない */
typedef struct uf_abbreviation {
    int         category; /* enum uf_abbr_category */
    const char *name;     /* 正式名称（漢字・UTF-8） */
    const char *kana;     /* 略語（半角カナ・UTF-8） */
} uf_abbreviation;

#define UF_ZENGIN_ABBREVIATION_COUNT 64

/* 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）。*count（NULL 可）に件数を返す */
const uf_abbreviation *uf_zengin_abbreviations(size_t *count);

/* 正式名称（漢字）から略語を探す。完全一致のみ。無ければ NULL */
const uf_abbreviation *uf_zengin_find_abbreviation(const char *name);

/* ---- CP932 ----------------------------------------------------------- */
/* 「表せる」とは、Shift_JIS(CP932) で保存して読み戻しても同じ文字に戻ること。
 * 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Windows で読み戻すと ～ や － に化けるので
 * 「表せない」として扱い、uf_cp932_safe で化けない字に置き換えられる。 */

/* そのコードポイントを CP932 で表せるなら 1。範囲外（負・U+FFFF 超え）は 0 */
int uf_cp932_is_char(int codepoint);

/* CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）を返す。
 * 全部表せるなら -1。不正な UTF-8 なら UF_ERR_PARSE（-4）。
 * ※ -1 は「見つからない」であり、エラーではない（UF_ERR_RANGE とは無関係）。
 * 全部表せるかだけ知りたいときは uf_cp932_find(s) == -1。 */
long uf_cp932_find(const char *in);

/* 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える */
int uf_cp932_safe(const char *in, char *out, size_t outsize);

#ifdef __cplusplus
}
#endif

#endif /* UF_TEXT_H */
