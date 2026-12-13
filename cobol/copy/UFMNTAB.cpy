      *****************************************************************
      * UFMNTAB  インボイス（UFMNINV）に渡す表
      *   明細の表 UF-INV-LINES は 500 行まで（UF-INV-MAXLINE）。
      *   結果の表 UF-INV-RESULT は税率 0~100 の 101 行まで。
      *   呼び出す側は WORKING-STORAGE SECTION に COPY する。
      *****************************************************************
       01  UF-INV-MAXLINE          PIC S9(4) VALUE 500.
       01  UF-INV-LINES.
           05  UF-INV-LINE         OCCURS 500 TIMES.
               10  UF-INV-RATE     PIC 9(3).
               10  UF-INV-AMOUNT   PIC S9(15).
       01  UF-INV-RESULT.
           05  UF-INV-RES          OCCURS 101 TIMES.
               10  UF-INV-RRATE    PIC 9(3).
               10  UF-INV-RNET     PIC S9(16).
               10  UF-INV-RTAX     PIC S9(16).
               10  UF-INV-RGROSS   PIC S9(16).
