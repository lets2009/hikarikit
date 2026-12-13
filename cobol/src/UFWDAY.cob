      *****************************************************************
      * UFWDAY  曜日
      *   CALL 'UFWDAY' USING 日付 9(8) 曜日 9 戻り S9(4)
      *   曜日 0=日 1=月 … 6=土
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFWDAY.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-SER              PIC S9(9).
       01  WS-RC2              PIC S9(4).
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-WDAY             PIC 9.
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-WDAY LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-WDAY
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
      *    通日 1 = 0001-01-01 は月曜なので、7 で割った余りが曜日
           CALL 'UFDCORD' USING LK-DATE WS-SER WS-RC2
           COMPUTE LK-WDAY = FUNCTION MOD (WS-SER, 7)
           GOBACK.
