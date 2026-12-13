      *****************************************************************
      * UFMNCOM  3 桁区切り（-1234567 → -1,234,567）
      *   CALL 'UFMNCOM' USING 数 S9(18)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   出力は ASCII（Shift_JIS でも同じバイト）。余りは空白で埋める。
      *   rc  0 正常 / -1 出力欄の大きさが 0~4096 でない
      *       -3 出力欄が足りない
      *   規則は Java 版 KanjiNumbers.withCommas。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNCOM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ABS              PIC 9(18).
       01  WS-ABS-X REDEFINES WS-ABS PIC X(18).
       01  WS-BUF              PIC X(30).
       01  WS-LEN              PIC S9(4).
       01  WS-FIRST            PIC S9(4).
       01  WS-I                PIC S9(4).
       01  WS-LEFT             PIC S9(4).
       01  WS-DUM              PIC S9(4).
       01  WS-MOD              PIC S9(4).
       LINKAGE SECTION.
       01  LK-NUM              PIC S9(18).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-NUM LK-OUT LK-SIZE LK-OUTLEN
                                LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           IF LK-NUM < 0
               COMPUTE WS-ABS = 0 - LK-NUM
           ELSE
               MOVE LK-NUM TO WS-ABS
           END-IF
      *    先頭の 0 を飛ばす（0 は 1 桁残す）
           MOVE 1 TO WS-FIRST
           PERFORM UNTIL WS-FIRST = 18
                         OR WS-ABS-X (WS-FIRST:1) NOT = "0"
               ADD 1 TO WS-FIRST
           END-PERFORM
           MOVE SPACES TO WS-BUF
           MOVE 0 TO WS-LEN
           IF LK-NUM < 0
               ADD 1 TO WS-LEN
               MOVE "-" TO WS-BUF (WS-LEN:1)
           END-IF
           PERFORM VARYING WS-I FROM WS-FIRST BY 1 UNTIL WS-I > 18
               COMPUTE WS-LEFT = 19 - WS-I
               IF WS-I > WS-FIRST
                   DIVIDE WS-LEFT BY 3 GIVING WS-DUM REMAINDER WS-MOD
                   IF WS-MOD = 0
                       ADD 1 TO WS-LEN
                       MOVE "," TO WS-BUF (WS-LEN:1)
                   END-IF
               END-IF
               ADD 1 TO WS-LEN
               MOVE WS-ABS-X (WS-I:1) TO WS-BUF (WS-LEN:1)
           END-PERFORM
           IF WS-LEN > LK-SIZE
               MOVE -3 TO LK-RC
               GOBACK
           END-IF
           MOVE WS-BUF (1:WS-LEN) TO LK-OUT (1:WS-LEN)
           MOVE WS-LEN TO LK-OUTLEN
           MOVE 0 TO LK-RC
           GOBACK.
