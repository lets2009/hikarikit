      *****************************************************************
      * UFSCHENT  小学校に入学する年（その年の 4 月に入学）
      *   CALL 'UFSCHENT' USING 生年月日 9(8) 入学年 9(5) 戻り S9(4)
      *   4/2~翌年 4/1 生まれが同じ学年。4/1 生まれは前の学年。
      *   答えは年の数なので、9999 年生まれの 10005・10006 も返す。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFSCHENT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-BY               PIC 9(4).
       01  WS-BMD              PIC 9(4).
       LINKAGE SECTION.
       01  LK-BIRTH            PIC 9(8).
       01  LK-YEAR             PIC 9(5).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-BIRTH LK-YEAR LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-YEAR
           CALL 'UFDVALID' USING LK-BIRTH LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           DIVIDE LK-BIRTH BY 10000 GIVING WS-BY REMAINDER WS-BMD
           IF WS-BMD <= 401
               COMPUTE LK-YEAR = WS-BY + 6
           ELSE
               COMPUTE LK-YEAR = WS-BY + 7
           END-IF
           MOVE 0 TO LK-RC
           GOBACK.
