      *****************************************************************
      * UFDCDIM  その月の日数（dates_calc の部品。1~9999 年）
      *   CALL 'UFDCDIM' USING 年 9(4) 月 9(2) 日数 9(2) 戻り S9(4)
      *   月が 1~12 でなければ -2（INVALID）。dates_calendar が使う
      *   （日付モジュールの UFDIM と同じ結果。依存を dates_calc に
      *   閉じるために持つ）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDCDIM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-DAYS-V.
           05  FILLER          PIC X(24)
               VALUE "312831303130313130313031".
       01  WS-DAYS REDEFINES WS-DAYS-V.
           05  WS-DAYS-TBL     PIC 9(2) OCCURS 12 TIMES.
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
               IF (FUNCTION MOD (LK-YEAR, 4) = 0
                   AND FUNCTION MOD (LK-YEAR, 100) NOT = 0)
                  OR FUNCTION MOD (LK-YEAR, 400) = 0
                   MOVE 29 TO LK-DAYS
               END-IF
           END-IF
           GOBACK.
