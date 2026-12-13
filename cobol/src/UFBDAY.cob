      *****************************************************************
      * UFBDAY  営業日か
      *   CALL 'UFBDAY' USING UF-CAL 日付 9(8) 結果 9 戻り S9(4)
      *   結果 1=営業日 0=休み。UF-CAL は copy/UFCAL.cpy。
      *   祝日を休みにする設定で 1955~2099 年の外なら -1（RANGE）。
      *   不正な日付は -2。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFBDAY.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-F                PIC 9(3).
       01  WS-Q                PIC 9(3).
       01  WS-B-SAT            PIC 9.
       01  WS-B-SUN            PIC 9.
       01  WS-B-HOL            PIC 9.
       01  WS-B-YE             PIC 9.
       01  WS-B-BANK           PIC 9.
       01  WS-W                PIC 9.
       01  WS-MD               PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-H                PIC 9.
       01  WS-I                PIC 9(4).
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-DATE             PIC 9(8).
       01  LK-FLAG             PIC 9.
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-DATE LK-FLAG LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-FLAG
           CALL 'UFWDAY' USING LK-DATE WS-W LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
      *    フラグを 1 ビットずつ取り出す（2 で割った余り）
           MOVE UF-CAL-FLAGS TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-SAT
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-SUN
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-HOL
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-YE
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-BANK

           DIVIDE LK-DATE BY 10000 GIVING WS-I REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D

           IF WS-B-SAT = 1 AND WS-W = 6
               GOBACK
           END-IF
           IF WS-B-SUN = 1 AND WS-W = 0
               GOBACK
           END-IF
           IF WS-B-YE = 1
              AND ((WS-M = 12 AND WS-D >= 29)
                   OR (WS-M = 1 AND WS-D <= 3))
               GOBACK
           END-IF
           IF WS-B-BANK = 1
              AND ((WS-M = 12 AND WS-D = 31)
                   OR (WS-M = 1 AND WS-D <= 3))
               GOBACK
           END-IF
           IF WS-B-HOL = 1
               CALL 'UFISHOLI' USING LK-DATE WS-H LK-RC
               IF LK-RC NOT = 0
                   GOBACK
               END-IF
               IF WS-H = 1
                   GOBACK
               END-IF
           END-IF
      *    会社独自の休み
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > UF-CAL-NEXTRA
               IF UF-CAL-EXTRA (WS-I) = LK-DATE
                   GOBACK
               END-IF
           END-PERFORM
           MOVE 1 TO LK-FLAG
           GOBACK.
