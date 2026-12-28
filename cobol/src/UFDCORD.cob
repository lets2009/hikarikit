      *****************************************************************
      * UFDCORD  日付 → 通日（0001-01-01 を 1 とする。先発グレゴリオ暦）
      *   CALL 'UFDCORD' USING 日付 9(8) 通日 S9(9) 戻り S9(4)
      *   存在しない日（0000 年・13 月・2/30 など）は -2（INVALID）
      *   0001-01-01~9999-12-31 は 1~3652059。dates_calc の部品
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDCORD.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-Y                PIC 9(4).
       01  WS-MD               PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-DIM              PIC 9(2).
       01  WS-RC               PIC S9(4).
       01  WS-FEB              PIC 9(2) VALUE 2.
       01  WS-Y1               PIC 9(4).
       01  WS-Q4               PIC 9(4).
       01  WS-Q100             PIC 9(4).
       01  WS-Q400             PIC 9(4).
       01  WS-CUM-V.
           05  FILLER          PIC X(36)
               VALUE "000031059090120151181212243273304334".
       01  WS-CUM REDEFINES WS-CUM-V.
           05  WS-CUMN         PIC 9(3) OCCURS 12 TIMES.
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-ORD              PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-ORD LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-ORD
           MOVE 0 TO LK-RC
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
           IF WS-Y < 1 OR WS-M < 1 OR WS-M > 12 OR WS-D < 1
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFDIM' USING WS-Y WS-M WS-DIM WS-RC
           IF WS-D > WS-DIM
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-Y1 = WS-Y - 1
           DIVIDE WS-Y1 BY 4 GIVING WS-Q4
           DIVIDE WS-Y1 BY 100 GIVING WS-Q100
           DIVIDE WS-Y1 BY 400 GIVING WS-Q400
           COMPUTE LK-ORD = WS-Y1 * 365 + WS-Q4 - WS-Q100 + WS-Q400
               + WS-CUMN (WS-M) + WS-D
           IF WS-M > 2
               CALL 'UFDIM' USING WS-Y WS-FEB WS-DIM WS-RC
               IF WS-DIM = 29
                   ADD 1 TO LK-ORD
               END-IF
           END-IF
           GOBACK.
