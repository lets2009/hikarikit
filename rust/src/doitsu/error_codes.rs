//! 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// spec の書き方が不正です
pub const SPEC_SYNTAX: &str = "HK-DOITSU-0001";

/// spec の名前が不正です
pub const BAD_SPEC_NAME: &str = "HK-DOITSU-0002";

/// spec に fields がありません
pub const MISSING_FIELDS: &str = "HK-DOITSU-0003";

/// fields の書き方が不正です
pub const BAD_FIELDS: &str = "HK-DOITSU-0004";

/// fields が多すぎます
pub const TOO_MANY_FIELDS: &str = "HK-DOITSU-0005";

/// threshold が 1〜100 の外です
pub const BAD_THRESHOLD: &str = "HK-DOITSU-0006";

/// block の書き方が不正です
pub const BAD_BLOCK: &str = "HK-DOITSU-0007";

/// block が多すぎます
pub const TOO_MANY_BLOCKS: &str = "HK-DOITSU-0008";

/// max_pairs が 1〜10000000 の外です
pub const BAD_MAX_PAIRS: &str = "HK-DOITSU-0009";

/// 比べる組の数が上限を超えています
pub const TOO_MANY_PAIRS: &str = "HK-DOITSU-0010";

/// 列の番号が表の幅を超えています
pub const COLUMN_BEYOND_WIDTH: &str = "HK-DOITSU-0011";
