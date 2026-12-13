      *****************************************************************
      * UFTXDEC  Shift_JIS(CP932) の文字列を 1 文字ごとのコードに分ける
      *   CALL 'UFTXDEC' USING 文字列 X(4096) バイト数 S9(9)
      *                        コード表 9(5) OCCURS 4096 文字数 S9(9)
      *                        誤り位置 S9(9) rc S9(4)
      *   コード = 1 バイト文字ならバイトの値、2 バイト文字なら
      *            先頭バイト * 256 + 2 バイト目。
      *   rc  0 正常 / -1 バイト数が 0~4096 でない
      *       -4 不正なバイト並び（誤り位置 = その文字の位置 0 始まり）
      *   他の文字モジュールの下請け（利用者が直接呼んでもよい）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFTXDEC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-POS              PIC S9(9).
       01  WS-B1               PIC S9(4).
       01  WS-B2               PIC S9(4).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-CODES.
           05  LK-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  LK-N                PIC S9(9).
       01  LK-ERRPOS           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-CODES LK-N
                                LK-ERRPOS LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-N
           MOVE -1 TO LK-ERRPOS
           MOVE 0 TO LK-RC
           IF LK-LEN < 0 OR LK-LEN > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           MOVE 1 TO WS-POS
           PERFORM UNTIL WS-POS > LK-LEN OR LK-RC NOT = 0
               COMPUTE WS-B1 = FUNCTION ORD (LK-IN (WS-POS:1)) - 1
               IF WS-B1 < 128 OR (WS-B1 > 160 AND WS-B1 < 224)
                   ADD 1 TO LK-N
                   MOVE WS-B1 TO LK-CODE (LK-N)
                   ADD 1 TO WS-POS
               ELSE
                   IF (WS-B1 > 128 AND WS-B1 < 160)
                      OR (WS-B1 > 223 AND WS-B1 < 253)
                       PERFORM TWO-BYTE
                   ELSE
                       MOVE LK-N TO LK-ERRPOS
                       MOVE -4 TO LK-RC
                   END-IF
               END-IF
           END-PERFORM
           IF LK-RC NOT = 0
               MOVE 0 TO LK-N
           END-IF
           GOBACK.

       TWO-BYTE.
           IF WS-POS >= LK-LEN
               MOVE LK-N TO LK-ERRPOS
               MOVE -4 TO LK-RC
           ELSE
               COMPUTE WS-B2 = FUNCTION ORD (LK-IN (WS-POS + 1:1)) - 1
               IF (WS-B2 > 63 AND WS-B2 < 127)
                  OR (WS-B2 > 127 AND WS-B2 < 253)
                   ADD 1 TO LK-N
                   COMPUTE LK-CODE (LK-N) = WS-B1 * 256 + WS-B2
                   ADD 2 TO WS-POS
               ELSE
                   MOVE LK-N TO LK-ERRPOS
                   MOVE -4 TO LK-RC
               END-IF
           END-IF.
