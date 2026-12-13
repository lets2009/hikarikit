      *****************************************************************
      * RNDTXT dates_text 日付の読み書き（UFDTEXT） の実行役
      *   関数の表（id・呼ぶプログラム・番号・引数の並び・戻り値）を
      *   持ち、引数の読み取りと戻り値の書き出しは RNDLIB.cob の RNDARG・RNDOUT が行う。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNDTXT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-T-V.
           05  FILLER          PIC X(64)
               VALUE "dates.text.parse_date".
           05  FILLER          PIC 9 VALUE 2.
           05  FILLER          PIC 9(3) VALUE 1.
           05  FILLER          PIC X(8) VALUE "s".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.text.format_date".
           05  FILLER          PIC 9 VALUE 2.
           05  FILLER          PIC 9(3) VALUE 2.
           05  FILLER          PIC X(8) VALUE "ds".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.text.format_range".
           05  FILLER          PIC 9 VALUE 2.
           05  FILLER          PIC 9(3) VALUE 3.
           05  FILLER          PIC X(8) VALUE "dde".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.text.parse_year_month".
           05  FILLER          PIC 9 VALUE 2.
           05  FILLER          PIC 9(3) VALUE 4.
           05  FILLER          PIC X(8) VALUE "s".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.text.format_year_month".
           05  FILLER          PIC 9 VALUE 2.
           05  FILLER          PIC 9(3) VALUE 5.
           05  FILLER          PIC X(8) VALUE "se".
           05  FILLER          PIC X(2) VALUE "S".
       01  WS-T REDEFINES WS-T-V.
           05  WS-E            OCCURS 5 TIMES.
               10  WS-E-ID     PIC X(64).
               10  WS-E-MOD    PIC 9.
               10  WS-E-FN     PIC 9(3).
               10  WS-E-SPEC   PIC X(8).
               10  WS-E-KIND   PIC X(2).
       COPY UFDCPRM.
       01  WS-I                PIC 9(4).
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           IF RN-OP = "L"
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
                   CALL 'RNLID' USING RN-CTX WS-E-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "N" TO RN-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               IF RN-FN = WS-E-ID (WS-I)
                   MOVE "Y" TO RN-FOUND
                   CALL 'RNDARG' USING RN-CTX UF-DCP
                       WS-E-SPEC (WS-I)
                   IF RN-RES = 0
                       MOVE WS-E-FN (WS-I) TO DCP-FN
                       CALL 'UFDTEXT' USING UF-DCP
                       CALL 'RNDOUT' USING RN-CTX UF-DCP
                           WS-E-KIND (WS-I)
                   END-IF
                   GOBACK
               END-IF
           END-PERFORM
           GOBACK.
