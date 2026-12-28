/* 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_REPORT_ERRORS_H
#define UF_REPORT_ERRORS_H

/* 列番号の指定が不正です */
#define UF_REPORT_E_BAD_COLUMN_LIST "HK-REPORT-0001"
/* 行の列数がそろっていません */
#define UF_REPORT_E_RAGGED_ROWS "HK-REPORT-0002"
/* 列がありません */
#define UF_REPORT_E_NO_COLUMNS "HK-REPORT-0003"
/* 列番号が列数を超えています */
#define UF_REPORT_E_COLUMN_OUT_OF_TABLE "HK-REPORT-0004"
/* キーが多すぎます */
#define UF_REPORT_E_TOO_MANY_KEYS "HK-REPORT-0005"
/* 見出しの列の指定が不正です */
#define UF_REPORT_E_BAD_LABEL_COLUMN "HK-REPORT-0006"
/* キーの列は合計できません */
#define UF_REPORT_E_SUM_KEY_OVERLAP "HK-REPORT-0007"
/* 合計の列は 1 つです */
#define UF_REPORT_E_BAD_SUM_COUNT "HK-REPORT-0008"
/* キーの数より大きい段の見出しです */
#define UF_REPORT_E_BAD_LEVEL_LABEL "HK-REPORT-0009"
/* 行の種類が不正です */
#define UF_REPORT_E_BAD_ROW_KIND "HK-REPORT-0010"
/* 見出しの行数が多すぎます */
#define UF_REPORT_E_HEAD_TOO_LARGE "HK-REPORT-0011"
/* 1 ページの行数が 1 未満です */
#define UF_REPORT_E_PER_PAGE_TOO_SMALL "HK-REPORT-0012"
/* 1 ページの行数が多すぎます */
#define UF_REPORT_E_PER_PAGE_TOO_LARGE "HK-REPORT-0013"
/* 件数が違います */
#define UF_REPORT_E_COUNT_MISMATCH "HK-REPORT-0014"
/* ページ番号の並びが不正です */
#define UF_REPORT_E_BAD_PAGE_NUMBERS "HK-REPORT-0015"
/* 制御文字は幅を決められません */
#define UF_REPORT_E_CONTROL_CHAR "HK-REPORT-0016"
/* 幅の指定が範囲の外です */
#define UF_REPORT_E_BAD_WIDTH "HK-REPORT-0017"
/* 幅に入りません */
#define UF_REPORT_E_TEXT_TOO_WIDE "HK-REPORT-0018"

#endif
