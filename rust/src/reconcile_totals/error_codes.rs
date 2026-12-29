//! 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 空のセルがあります
pub const BLANK_NUMBER: &str = "HK-RECON-0001";

/// コントロールトータルの指定が不正です
pub const BAD_CONTROL_SPEC: &str = "HK-RECON-0002";

/// 行の列数が多すぎます
pub const ROW_TOO_WIDE: &str = "HK-RECON-0003";

/// コントロールトータルの列が数字ではありません
pub const BAD_TOTAL_COLUMN: &str = "HK-RECON-0004";

/// 区間の行数が 1 未満です
pub const BAD_BLOCK_SIZE: &str = "HK-RECON-0005";

/// 区間の行数が多すぎます
pub const BLOCK_SIZE_TOO_LARGE: &str = "HK-RECON-0006";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_COLUMN_HASH: &str = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_COLUMN_HASH_ORDERED: &str = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_ROW_HASH: &str = "cells,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_TABLE_HASH: &str = "table,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_TABLE_HASH_ORDERED: &str = "table,options|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-MIG-0001=1 HK-MIG-0007=0 HK-MIG-0025=0";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_COLUMN_SUM: &str = "table,col=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0003=1 HK-MIG-0004=1 HK-MIG-0007=0 HK-MIG-0025=0.2";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_GROUP_TOTALS: &str = "table,key=,value,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-MIG-0003=1.2 HK-MIG-0004=1.2 HK-MIG-0007=0 HK-MIG-0025=0";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_CONTROL_TOTALS: &str = "table,spec,options|HK-BIZ-0005=2 HK-BIZ-0017=1.2 HK-BIZ-0018=1.2 HK-MIG-0025=0.2 HK-RECON-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_COMPARE_TOTALS: &str = "before,after|HK-RECON-0004=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_UNMATCHED_ROWS: &str = "before,after,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2";
#[allow(dead_code)]
pub(crate) const LOOK_TOTAL_BLOCK_HASHES: &str = "table,size=,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-MIG-0001=2 HK-RECON-0005=1 HK-RECON-0006=1";
