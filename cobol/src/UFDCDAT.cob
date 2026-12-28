      *****************************************************************
      * UFDCDAT  通日 → 日付（UFDCORD の逆）
      *   CALL 'UFDCDAT' USING 通日 S9(9) 日付 9(8) 戻り S9(4)
      *   1~3652059 の外は -1（RANGE）。dates_calc の部品
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDCDAT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-N0               PIC S9(9).
       01  WS-Q400             PIC S9(9).
       01  WS-Q100             PIC S9(9).
       01  WS-Q4               PIC S9(9).
       01  WS-Q1               PIC S9(9).
       01  WS-R                PIC S9(9).
       01  WS-Y                PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-DIM              PIC 9(2).
       01  WS-RC               PIC S9(4).
       LINKAGE SECTION.
       01  LK-ORD              PIC S9(9).
       01  LK-DATE             PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-ORD LK-DATE LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-DATE
           MOVE 0 TO LK-RC
           IF LK-ORD < 1 OR LK-ORD > 3652059
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-N0 = LK-ORD - 1
           DIVIDE WS-N0 BY 146097 GIVING WS-Q400 REMAINDER WS-R
           DIVIDE WS-R BY 36524 GIVING WS-Q100
           IF WS-Q100 > 3
               MOVE 3 TO WS-Q100
           END-IF
           COMPUTE WS-R = WS-R - WS-Q100 * 36524
           DIVIDE WS-R BY 1461 GIVING WS-Q4 REMAINDER WS-R
           DIVIDE WS-R BY 365 GIVING WS-Q1
           IF WS-Q1 > 3
               MOVE 3 TO WS-Q1
           END-IF
           COMPUTE WS-R = WS-R - WS-Q1 * 365
           COMPUTE WS-Y = WS-Q400 * 400 + WS-Q100 * 100 + WS-Q4 * 4
               + WS-Q1 + 1
           MOVE 1 TO WS-M
           CALL 'UFDIM' USING WS-Y WS-M WS-DIM WS-RC
           PERFORM UNTIL WS-R < WS-DIM
               SUBTRACT WS-DIM FROM WS-R
               ADD 1 TO WS-M
               CALL 'UFDIM' USING WS-Y WS-M WS-DIM WS-RC
           END-PERFORM
           COMPUTE LK-DATE = WS-Y * 10000 + WS-M * 100 + WS-R + 1
           MOVE 0 TO LK-RC
           GOBACK.
