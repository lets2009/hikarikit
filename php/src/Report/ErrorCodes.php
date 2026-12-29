<?php

declare(strict_types=1);

namespace MileageTechno\HikariKit\Report;

/** 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
final class ErrorCodes
{
    private function __construct()
    {
    }

    /** 列番号の指定が不正です */
    public const BAD_COLUMN_LIST = 'HK-REPORT-0001';

    /** 行の列数がそろっていません */
    public const RAGGED_ROWS = 'HK-REPORT-0002';

    /** 列がありません */
    public const NO_COLUMNS = 'HK-REPORT-0003';

    /** 列番号が列数を超えています */
    public const COLUMN_OUT_OF_TABLE = 'HK-REPORT-0004';

    /** キーが多すぎます */
    public const TOO_MANY_KEYS = 'HK-REPORT-0005';

    /** 見出しの列の指定が不正です */
    public const BAD_LABEL_COLUMN = 'HK-REPORT-0006';

    /** キーの列は合計できません */
    public const SUM_KEY_OVERLAP = 'HK-REPORT-0007';

    /** 合計の列は 1 つです */
    public const BAD_SUM_COUNT = 'HK-REPORT-0008';

    /** キーの数より大きい段の見出しです */
    public const BAD_LEVEL_LABEL = 'HK-REPORT-0009';

    /** 行の種類が不正です */
    public const BAD_ROW_KIND = 'HK-REPORT-0010';

    /** 見出しの行数が多すぎます */
    public const HEAD_TOO_LARGE = 'HK-REPORT-0011';

    /** 1 ページの行数が 1 未満です */
    public const PER_PAGE_TOO_SMALL = 'HK-REPORT-0012';

    /** 1 ページの行数が多すぎます */
    public const PER_PAGE_TOO_LARGE = 'HK-REPORT-0013';

    /** 件数が違います */
    public const COUNT_MISMATCH = 'HK-REPORT-0014';

    /** ページ番号の並びが不正です */
    public const BAD_PAGE_NUMBERS = 'HK-REPORT-0015';

    /** 制御文字は幅を決められません */
    public const CONTROL_CHAR = 'HK-REPORT-0016';

    /** 幅の指定が範囲の外です */
    public const BAD_WIDTH = 'HK-REPORT-0017';

    /** 幅に入りません */
    public const TEXT_TOO_WIDE = 'HK-REPORT-0018';

    // エラーの文に足す引数の指定（内部用。ComErrorDetail::look に渡す）

    /** @internal */
    public const LOOK_BREAK_INSERT_TOTALS = 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1';

    /** @internal */
    public const LOOK_BREAK_BREAK_LEVELS = 'table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1';

    /** @internal */
    public const LOOK_BREAK_RUNNING_TOTAL = 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1';

    /** @internal */
    public const LOOK_PAGE_BREAKS = 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1';

    /** @internal */
    public const LOOK_PAGE_NUMBERS = 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1';

    /** @internal */
    public const LOOK_PAGE_CARRY = 'amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1';

    /** @internal */
    public const LOOK_FORMAT_BLANK_REPEATS = 'table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0';

    /** @internal */
    public const LOOK_FORMAT_DISPLAY_WIDTH = 'text|HK-REPORT-0016=0';

    /** @internal */
    public const LOOK_FORMAT_FIT = 'text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1';

    /** @internal */
    public const LOOK_FORMAT_AMOUNT = 'value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1';
}
