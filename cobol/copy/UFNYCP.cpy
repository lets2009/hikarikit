      *****************************************************************
      * UFNYCP  company_parts の戻り（UFNYCPT が埋める）
      *   UF-NY-P-TYPE  法人格の種類の番号（0 = なし。
      *                 tests/vectors/nayose_table_corp.tsv の id）
      *   UF-NY-P-POS   位置 0 = なし / 1 = 前 / 2 = 後
      *   UF-NY-P-LEN   本体のバイト数
      *   UF-NY-P-BODY  本体（Shift_JIS。COMPAT・WIDTH・KANJI をかけ、
      *                 前後の空白を取り除いた形。余りは空白）
      *****************************************************************
       01  UF-NY-PARTS.
           05  UF-NY-P-TYPE        PIC 9(2).
           05  UF-NY-P-POS         PIC 9(1).
           05  UF-NY-P-LEN         PIC S9(9).
           05  UF-NY-P-BODY        PIC X(4096).
