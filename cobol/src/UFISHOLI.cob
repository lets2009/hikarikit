      *****************************************************************
      * UFISHOLI  祝日・休日か
      *   CALL 'UFISHOLI' USING 日付 9(8) 結果 9 戻り S9(4)
      *   結果 1=祝日・休日 0=そうでない。範囲外 -1、不正な日付 -2
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFISHOLI.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-NAME             PIC X(40).
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-FLAG             PIC 9.
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-FLAG LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-FLAG
           CALL 'UFHOLNAM' USING LK-DATE WS-NAME LK-RC
           IF LK-RC = 0 AND WS-NAME NOT = SPACES
               MOVE 1 TO LK-FLAG
           END-IF
           GOBACK.
