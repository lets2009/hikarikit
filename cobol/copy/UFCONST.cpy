      *****************************************************************
      * UFCONST  JP Hikari Kit 日付モジュール 定数
      *   戻りコード・休みのビット値・書式・寄せ方
      *   WORKING-STORAGE SECTION に COPY して使う。
      *****************************************************************
       01  UF-CONST.
      *    戻りコード
           05  UF-OK               PIC S9(4) VALUE 0.
           05  UF-ERR-RANGE        PIC S9(4) VALUE -1.
           05  UF-ERR-INVALID      PIC S9(4) VALUE -2.
           05  UF-ERR-BUFFER       PIC S9(4) VALUE -3.
           05  UF-ERR-PARSE        PIC S9(4) VALUE -4.
      *    休みの組み合わせ（足し合わせて UF-CAL-FLAGS に入れる）
           05  UF-OFF-SAT          PIC 9(3) VALUE 1.
           05  UF-OFF-SUN          PIC 9(3) VALUE 2.
           05  UF-OFF-HOLIDAY      PIC 9(3) VALUE 4.
           05  UF-OFF-YEAREND      PIC 9(3) VALUE 8.
           05  UF-OFF-BANK         PIC 9(3) VALUE 16.
           05  UF-CAL-STANDARD     PIC 9(3) VALUE 7.
           05  UF-CAL-GOVERNMENT   PIC 9(3) VALUE 15.
           05  UF-CAL-BANK         PIC 9(3) VALUE 23.
      *    元号
           05  UF-ERA-MEIJI        PIC 9 VALUE 1.
           05  UF-ERA-TAISHO       PIC 9 VALUE 2.
           05  UF-ERA-SHOWA        PIC 9 VALUE 3.
           05  UF-ERA-HEISEI       PIC 9 VALUE 4.
           05  UF-ERA-REIWA        PIC 9 VALUE 5.
      *    和暦の書式
           05  UF-WAREKI-KANJI     PIC 9 VALUE 0.
           05  UF-WAREKI-KANJI-NUM PIC 9 VALUE 1.
           05  UF-WAREKI-ALPHA     PIC 9 VALUE 2.
           05  UF-WAREKI-ALPHA-PAD PIC 9 VALUE 3.
      *    日付の寄せ方
           05  UF-ADJ-NONE         PIC 9 VALUE 0.
           05  UF-ADJ-FOLLOWING    PIC 9 VALUE 1.
           05  UF-ADJ-PRECEDING    PIC 9 VALUE 2.
           05  UF-ADJ-MOD-FOLLOW   PIC 9 VALUE 3.
           05  UF-ADJ-MOD-PRECED   PIC 9 VALUE 4.
