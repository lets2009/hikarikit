      *****************************************************************
      * UFNYTRM  名寄せ: 符号の並びの前後の空白を取り除く（下請け）
      *   CALL 'UFNYTRM' USING 符号表 9(5) OCCURS 25000 字数 S9(9)
      *   空白 = SPACE の字（空白・タブ・改行・全角空白など）。
      *   符号表を直接書き換える。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYTRM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-A                PIC S9(9).
       01  WS-B                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-LN               PIC S9(4).
       01  WS-LT.
           05  WS-LTO          PIC 9(5) OCCURS 6 TIMES.
       LINKAGE SECTION.
       01  LK-CODES-G.
           05  LK-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  LK-N                PIC S9(9).
       PROCEDURE DIVISION USING LK-CODES-G LK-N.
       MAIN-PARA.
           MOVE 1 TO WS-A
           MOVE 0 TO WS-LN
           PERFORM UNTIL WS-A > LK-N OR WS-LN < 0
               CALL 'UFNYLKP' USING "X" LK-CODE (WS-A) WS-LN WS-LT
               IF WS-LN >= 0
                   ADD 1 TO WS-A
               END-IF
           END-PERFORM
           MOVE LK-N TO WS-B
           MOVE 0 TO WS-LN
           PERFORM UNTIL WS-B < WS-A OR WS-LN < 0
               CALL 'UFNYLKP' USING "X" LK-CODE (WS-B) WS-LN WS-LT
               IF WS-LN >= 0
                   SUBTRACT 1 FROM WS-B
               END-IF
           END-PERFORM
           IF WS-A > 1 AND WS-B >= WS-A
               PERFORM VARYING WS-I FROM WS-A BY 1 UNTIL WS-I > WS-B
                   MOVE LK-CODE (WS-I) TO LK-CODE (WS-I - WS-A + 1)
               END-PERFORM
           END-IF
           IF WS-B >= WS-A
               COMPUTE LK-N = WS-B - WS-A + 1
           ELSE
               MOVE 0 TO LK-N
           END-IF
           GOBACK.
