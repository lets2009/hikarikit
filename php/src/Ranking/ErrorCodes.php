<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Ranking;

/** 順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 表の行の列が足りません */
    public const ROW_TOO_SHORT = 'HK-RANK-0001';

    /** 上位の件数が負です */
    public const TOP_N_NEGATIVE = 'HK-RANK-0002';

    /** 百分率の小数点以下が 2 桁を超えています */
    public const PERCENT_TOO_MANY_DECIMALS = 'HK-RANK-0003';

    /** ABC 分析の境目が正しくありません */
    public const BAD_ABC_BOUNDARY = 'HK-RANK-0004';

    /** 金額が負です */
    public const NEGATIVE_AMOUNT = 'HK-RANK-0005';

    /** 金額の合計が 0 です */
    public const TOTAL_ZERO = 'HK-RANK-0006';

    /** ABC 分析の結果の形ではありません */
    public const BAD_CLASSIFY_RESULT = 'HK-RANK-0007';

    /** 累積構成比が正しくありません */
    public const BAD_PARETO_PERCENT = 'HK-RANK-0008';

    /** 上位の件数が多すぎます */
    public const TOP_N_TOO_LARGE = 'HK-RANK-0009';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_RANK_RANK = 'values,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2';

    /** @internal */
    public const LOOK_RANK_RANK_TABLE = 'table,order=,ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=1.2 HK-RANK-0001=0';

    /** @internal */
    public const LOOK_RANK_TOP_N = 'table,n=,order=,with_ties=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0002=1 HK-RANK-0009=1';

    /** @internal */
    public const LOOK_RANK_PERCENT_RANK = 'values,value,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3';

    /** @internal */
    public const LOOK_RANK_DEVIATION_SCORE = 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';

    /** @internal */
    public const LOOK_ABC_CLASSIFY = 'table,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-RANK-0001=0 HK-RANK-0005=0';

    /** @internal */
    public const LOOK_ABC_SUMMARY = 'result,digits=,mode=|HK-BIZ-0002=0 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2 HK-RANK-0001=0 HK-RANK-0007=0';

    /** @internal */
    public const LOOK_ABC_PARETO_COUNT = 'values,pct|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-RANK-0005=0 HK-RANK-0008=1';
}
