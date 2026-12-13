      *****************************************************************
      * UFDIM  その月の日数
      *   CALL 'UFDIM' USING 年 9(4) 月 9(2) 日数 9(2) 戻り S9(4)
      *   月が 1~12 でなければ -2（INVALID）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDIM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-DAYS-V.
           05  FILLER          PIC X(24)
               VALUE "312831303130313130313031".
       01  WS-DAYS REDEFINES WS-DAYS-V.
           05  WS-DAYS-TBL     PIC 9(2) OCCURS 12 TIMES.
       01  WS-Q                PIC 9(5).
       01  WS-R4               PIC 9(5).
       01  WS-R100             PIC 9(5).
       01  WS-R400             PIC 9(5).
       LINKAGE SECTION.
       01  LK-YEAR             PIC 9(4).
       01  LK-MONTH            PIC 9(2).
       01  LK-DAYS             PIC 9(2).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-YEAR LK-MONTH LK-DAYS LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-DAYS
           IF LK-MONTH < 1 OR LK-MONTH > 12
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE 0 TO LK-RC
           MOVE WS-DAYS-TBL (LK-MONTH) TO LK-DAYS
           IF LK-MONTH = 2
               DIVIDE LK-YEAR BY 4 GIVING WS-Q REMAINDER WS-R4
               DIVIDE LK-YEAR BY 100 GIVING WS-Q REMAINDER WS-R100
               DIVIDE LK-YEAR BY 400 GIVING WS-Q REMAINDER WS-R400
               IF (WS-R4 = 0 AND WS-R100 NOT = 0) OR WS-R400 = 0
                   MOVE 29 TO LK-DAYS
               END-IF
           END-IF
           GOBACK.
