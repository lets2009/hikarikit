      *****************************************************************
      * UFKATHIR  カタカナ → ひらがな（Shift_JIS のまま）
      *   CALL 'UFKATHIR' USING 入力 X(4096) 入力バイト数 S9(9)
      *                         出力 X(4096) 出力欄の大きさ S9(9)
      *                         出力バイト数 S9(9) rc S9(4)
      *   ァ~ン と ヽヾ が対象。濁点つきのワ行・半角カナはそのまま。
      *   ヴ ヵ ヶ は Shift_JIS に対応するひらがなが無いのでそのまま。
      *   出力の余りは空白で埋める。
      *   rc  0 正常 / -1 大きさが 0~4096 でない / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 Kana.katakanaToHiragana と同じ。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFKATHIR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFTXTHV.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-K                PIC S9(9).
       01  WS-OUTC             PIC 9(5).
       01  WS-POS              PIC S9(9).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-OUT LK-SIZE
                                LK-OUTLEN LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES WS-N
                                WS-POS LK-RC
           IF LK-RC = 0
               MOVE 1 TO WS-I
               PERFORM UNTIL WS-I > WS-N OR LK-RC NOT = 0
                   MOVE WS-CODE (WS-I) TO WS-OUTC
                   IF WS-OUTC > 255
                       PERFORM VARYING WS-K FROM 1 BY 1
                           UNTIL WS-K > UF-HV-COUNT
                           IF UF-HV-KATA (WS-K) = WS-OUTC
                               MOVE UF-HV-HIRA (WS-K) TO WS-OUTC
                               MOVE UF-HV-COUNT TO WS-K
                           END-IF
                       END-PERFORM
                   END-IF
                   CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN
                                        WS-OUTC LK-RC
                   ADD 1 TO WS-I
               END-PERFORM
           END-IF
           IF LK-RC NOT = 0
               MOVE 0 TO LK-OUTLEN
               IF LK-SIZE > 0
                   MOVE SPACES TO LK-OUT (1:LK-SIZE)
               END-IF
           END-IF
           GOBACK.
