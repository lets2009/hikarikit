      *****************************************************************
      * UFDCPRM  日付の拡充（dates_calc・dates_text・dates_calendar・
      *          koyomi）のサブプログラムが共通で使う受け渡し領域
      *   CALL 'UFDCALC' USING UF-DCP    （dates_calc）
      *   CALL 'UFDTEXT' USING UF-DCP    （dates_text）
      *   CALL 'UFDKCAL' USING UF-DCP    （dates_calendar の会社のカレンダー）
      *   CALL 'UFDKHOL' USING UF-DCP    （dates_calendar の祝日の一覧）
      *   CALL 'UFKYOMI' USING UF-DCP    （koyomi）
      *   DCP-FN に関数の番号（各プログラムの先頭のコメント）を入れ、
      *   引数を DCP-I（整数）・DCP-D（日付 YYYYMMDD）・DCP-S1 など
      *   （文字は CP932）に入れて呼ぶ。結果は DCP-RI・DCP-RD・DCP-RS・
      *   DCP-RF・一覧は DCP-RN 個の DCP-LD・表は DCP-RN 行の DCP-ROW。
      *   DCP-RC は 0=成功 -1=RANGE -2=INVALID -4=PARSE。会社のカレンダー
      *   の定義の誤りは DCP-RC=-2 で、DCP-WSET=1 のとき場所が
      *   DCP-WHERE（先頭の DCP-WLEN バイト）に入る。
      *****************************************************************
       01  UF-DCP.
           05  DCP-FN              PIC 9(3).
           05  DCP-RC              PIC S9(4).
           05  DCP-WSET            PIC 9.
           05  DCP-WLEN            PIC 9(4).
           05  DCP-WHERE           PIC X(4200).
           05  DCP-I               PIC S9(18) OCCURS 5 TIMES.
           05  DCP-D               PIC 9(8) OCCURS 4 TIMES.
           05  DCP-S1              PIC X(1024).
           05  DCP-S1L             PIC 9(5).
           05  DCP-S2              PIC X(1024).
           05  DCP-S2L             PIC 9(5).
           05  DCP-S3              PIC X(256).
           05  DCP-S3L             PIC 9(5).
           05  DCP-CAL             PIC X(4096).
           05  DCP-CALL            PIC 9(5).
           05  DCP-RI              PIC S9(18) OCCURS 4 TIMES.
           05  DCP-RD              PIC 9(8).
           05  DCP-RS              PIC X(4096).
           05  DCP-RSL             PIC 9(5).
           05  DCP-RF              PIC 9.
           05  DCP-RN              PIC 9(5).
           05  DCP-LD              PIC 9(8) OCCURS 3701 TIMES.
           05  DCP-ROW             OCCURS 3701 TIMES.
               10  DCP-C1          PIC X(24).
               10  DCP-C2          PIC X(48).
               10  DCP-C3          PIC X(12).
               10  DCP-C4          PIC X(12).
