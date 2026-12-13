      *****************************************************************
      * UFBDADD  n 営業日後（負なら前）
      *   CALL 'UFBDADD' USING UF-CAL 日付 9(8) n S9(9)
      *                        結果 9(8) 戻り S9(4)
      *   起点の日は数えない。n=0 なら起点をそのまま返す
      *   （Excel の WORKDAY と同じ）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFBDADD.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CUR              PIC 9(8).
       01  WS-STEP             PIC S9(1).
       01  WS-CNT              PIC 9(9).
       01  WS-I                PIC 9(9).
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-DATE             PIC 9(8).
       01  LK-N                PIC S9(9).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-DATE LK-N LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-N >= 0
               MOVE 1 TO WS-STEP
               MOVE LK-N TO WS-CNT
           ELSE
               MOVE -1 TO WS-STEP
               COMPUTE WS-CNT = 0 - LK-N
           END-IF
           MOVE LK-DATE TO WS-CUR
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-CNT
               CALL 'UFBDSTEP' USING UF-CAL WS-CUR WS-STEP LK-RC
               IF LK-RC NOT = 0
                   GOBACK
               END-IF
           END-PERFORM
           MOVE WS-CUR TO LK-OUT
           MOVE 0 TO LK-RC
           GOBACK.
