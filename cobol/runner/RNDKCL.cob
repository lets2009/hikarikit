      *****************************************************************
      * RNDKCL dates_calendar 会社のカレンダー・祝日の一覧（UFDKCAL・UFDKHOL） の実行役
      *   関数の表（id・呼ぶプログラム・番号・引数の並び・戻り値）を
      *   持ち、引数の読み取りと戻り値の書き出しは RNDLIB.cob の RNDARG・RNDOUT が行う。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNDKCL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-T-V.
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.normalize".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 1.
           05  FILLER          PIC X(8) VALUE "c".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.is_business_day".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 2.
           05  FILLER          PIC X(8) VALUE "dc".
           05  FILLER          PIC X(2) VALUE "B".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.closed_reason".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 3.
           05  FILLER          PIC X(8) VALUE "dc".
           05  FILLER          PIC X(2) VALUE "N".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.next_business_day".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 4.
           05  FILLER          PIC X(8) VALUE "dc".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.prev_business_day".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 5.
           05  FILLER          PIC X(8) VALUE "dc".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.add_business_days".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 6.
           05  FILLER          PIC X(8) VALUE "dic".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.adjust".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 7.
           05  FILLER          PIC X(8) VALUE "dec".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.count_business_days".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 8.
           05  FILLER          PIC X(8) VALUE "ddc".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.list_business_days".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 9.
           05  FILLER          PIC X(8) VALUE "ddc".
           05  FILLER          PIC X(2) VALUE "L".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.list_closed_days".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 10.
           05  FILLER          PIC X(8) VALUE "ddc".
           05  FILLER          PIC X(2) VALUE "T2".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.business_days_in_month".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 11.
           05  FILLER          PIC X(8) VALUE "iic".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.nth_business_day".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 12.
           05  FILLER          PIC X(8) VALUE "iiic".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.last_business_day".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 13.
           05  FILLER          PIC X(8) VALUE "iic".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.add_business_minutes".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 14.
           05  FILLER          PIC X(8) VALUE "sihc".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.calendar.business_minutes_between".
           05  FILLER          PIC 9 VALUE 3.
           05  FILLER          PIC 9(3) VALUE 15.
           05  FILLER          PIC X(8) VALUE "sshc".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.holidays.list_year".
           05  FILLER          PIC 9 VALUE 4.
           05  FILLER          PIC 9(3) VALUE 1.
           05  FILLER          PIC X(8) VALUE "i".
           05  FILLER          PIC X(2) VALUE "T2".
           05  FILLER          PIC X(64)
               VALUE "dates.holidays.list_range".
           05  FILLER          PIC 9 VALUE 4.
           05  FILLER          PIC 9(3) VALUE 2.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "T2".
           05  FILLER          PIC X(64)
               VALUE "dates.holidays.next_holiday".
           05  FILLER          PIC 9 VALUE 4.
           05  FILLER          PIC 9(3) VALUE 3.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "T2".
       01  WS-T REDEFINES WS-T-V.
           05  WS-E            OCCURS 18 TIMES.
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
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 18
                   CALL 'RNLID' USING RN-CTX WS-E-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "N" TO RN-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 18
               IF RN-FN = WS-E-ID (WS-I)
                   MOVE "Y" TO RN-FOUND
                   CALL 'RNDARG' USING RN-CTX UF-DCP
                       WS-E-SPEC (WS-I)
                   IF RN-RES = 0
                       MOVE WS-E-FN (WS-I) TO DCP-FN
                       IF WS-E-MOD (WS-I) = 3
                           CALL 'UFDKCAL' USING UF-DCP
                       ELSE
                           CALL 'UFDKHOL' USING UF-DCP
                       END-IF
                       CALL 'RNDOUT' USING RN-CTX UF-DCP
                           WS-E-KIND (WS-I)
                   END-IF
                   GOBACK
               END-IF
           END-PERFORM
           GOBACK.
