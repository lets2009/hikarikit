/* 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/） */
#ifndef UF_DELTA_ERRORS_H
#define UF_DELTA_ERRORS_H

/* 比べる列がキーの列と重なっています */
#define UF_DELTA_E_COLS_OVERLAP_KEY "HK-DELTA-0001"
/* 同じキーの行があります */
#define UF_DELTA_E_DUPLICATE_KEY "HK-DELTA-0002"

#endif
