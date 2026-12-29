// 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/** spec の書き方が不正です */
export const SPEC_SYNTAX = 'HK-DOITSU-0001';

/** spec の名前が不正です */
export const BAD_SPEC_NAME = 'HK-DOITSU-0002';

/** spec に fields がありません */
export const MISSING_FIELDS = 'HK-DOITSU-0003';

/** fields の書き方が不正です */
export const BAD_FIELDS = 'HK-DOITSU-0004';

/** fields が多すぎます */
export const TOO_MANY_FIELDS = 'HK-DOITSU-0005';

/** threshold が 1〜100 の外です */
export const BAD_THRESHOLD = 'HK-DOITSU-0006';

/** block の書き方が不正です */
export const BAD_BLOCK = 'HK-DOITSU-0007';

/** block が多すぎます */
export const TOO_MANY_BLOCKS = 'HK-DOITSU-0008';

/** max_pairs が 1〜10000000 の外です */
export const BAD_MAX_PAIRS = 'HK-DOITSU-0009';

/** 比べる組の数が上限を超えています */
export const TOO_MANY_PAIRS = 'HK-DOITSU-0010';

/** 列の番号が表の幅を超えています */
export const COLUMN_BEYOND_WIDTH = 'HK-DOITSU-0011';

// エラーの文に足す引数の指定（内部用。com_error_detail の lookAt に渡す。公開しない）
export const LOOK_SCORE_PAIR = 'a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2';
export const LOOK_CLUSTER_GROUP = 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
export const LOOK_CLUSTER_PAIRS = 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
