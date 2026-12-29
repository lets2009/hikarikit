package com.mileagetechno.hikarikit.report

/** 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object ReportErrorCodes {
    /** 列番号の指定が不正です */
    const val BAD_COLUMN_LIST = "HK-REPORT-0001"

    /** 行の列数がそろっていません */
    const val RAGGED_ROWS = "HK-REPORT-0002"

    /** 列がありません */
    const val NO_COLUMNS = "HK-REPORT-0003"

    /** 列番号が列数を超えています */
    const val COLUMN_OUT_OF_TABLE = "HK-REPORT-0004"

    /** キーが多すぎます */
    const val TOO_MANY_KEYS = "HK-REPORT-0005"

    /** 見出しの列の指定が不正です */
    const val BAD_LABEL_COLUMN = "HK-REPORT-0006"

    /** キーの列は合計できません */
    const val SUM_KEY_OVERLAP = "HK-REPORT-0007"

    /** 合計の列は 1 つです */
    const val BAD_SUM_COUNT = "HK-REPORT-0008"

    /** キーの数より大きい段の見出しです */
    const val BAD_LEVEL_LABEL = "HK-REPORT-0009"

    /** 行の種類が不正です */
    const val BAD_ROW_KIND = "HK-REPORT-0010"

    /** 見出しの行数が多すぎます */
    const val HEAD_TOO_LARGE = "HK-REPORT-0011"

    /** 1 ページの行数が 1 未満です */
    const val PER_PAGE_TOO_SMALL = "HK-REPORT-0012"

    /** 1 ページの行数が多すぎます */
    const val PER_PAGE_TOO_LARGE = "HK-REPORT-0013"

    /** 件数が違います */
    const val COUNT_MISMATCH = "HK-REPORT-0014"

    /** ページ番号の並びが不正です */
    const val BAD_PAGE_NUMBERS = "HK-REPORT-0015"

    /** 制御文字は幅を決められません */
    const val CONTROL_CHAR = "HK-REPORT-0016"

    /** 幅の指定が範囲の外です */
    const val BAD_WIDTH = "HK-REPORT-0017"

    /** 幅に入りません */
    const val TEXT_TOO_WIDE = "HK-REPORT-0018"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    internal const val LOOK_BREAK_INSERT_TOTALS = "table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1"
    internal const val LOOK_BREAK_BREAK_LEVELS = "table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1"
    internal const val LOOK_BREAK_RUNNING_TOTAL = "table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1"
    internal const val LOOK_PAGE_BREAKS = "kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1"
    internal const val LOOK_PAGE_NUMBERS = "kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1"
    internal const val LOOK_PAGE_CARRY = "amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1"
    internal const val LOOK_FORMAT_BLANK_REPEATS = "table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0"
    internal const val LOOK_FORMAT_DISPLAY_WIDTH = "text|HK-REPORT-0016=0"
    internal const val LOOK_FORMAT_FIT = "text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1"
    internal const val LOOK_FORMAT_AMOUNT = "value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1"
}
