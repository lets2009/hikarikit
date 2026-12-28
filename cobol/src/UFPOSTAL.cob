      *****************************************************************
      * UFPOSTAL  郵便番号を 123-4567 の形にする（Shift_JIS のまま）
      *   CALL 'UFPOSTAL' USING 入力 X(4096) 入力バイト数 S9(9)
      *                         出力 X(4096) 出力欄の大きさ S9(9)
      *                         出力バイト数 S9(9) rc S9(4)
      *   先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
      *   7 桁でなければエラー（実在するかは確かめない）。
      *   rc  0 正常（出力は 8 バイト） / -1 大きさが 0~4096 でない
      *       -2 整形できない番号 / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   出力の余りは空白で埋める。規則は Java 版
      *   PhoneNumbers.formatPostalCode と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NUM-0005
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFPOSTAL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-FIRST            PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-C                PIC 9(5).
       01  WS-D                PIC X(8).
       01  WS-DN               PIC S9(4).
       01  WS-BAD              PIC X.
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
               PERFORM COLLECT-DIGITS
               IF WS-BAD = "Y" OR WS-DN NOT = 7
                   MOVE "HK-NUM-0005" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO LK-RC
               ELSE
                   IF LK-SIZE < 8
                       MOVE -3 TO LK-RC
                   ELSE
                       MOVE WS-D (1:3) TO LK-OUT (1:3)
                       MOVE "-" TO LK-OUT (4:1)
                       MOVE WS-D (4:4) TO LK-OUT (5:4)
                       MOVE 8 TO LK-OUTLEN
                   END-IF
               END-IF
           END-IF
           GOBACK.

      *    先頭の空白を飛ばし、〒（33191）を 1 つだけ飛ばして、残りの
      *    空白・ハイフン類を捨てながら数字を WS-D に集める
      *    32=空白 33088=全角空白 45=- 33117=全角ハイフン 33115=長音
      *    33116=ダッシュ 33148=全角マイナス 33359~33368=全角数字
       COLLECT-DIGITS.
           MOVE "N" TO WS-BAD
           MOVE SPACES TO WS-D
           MOVE 0 TO WS-DN
           MOVE 1 TO WS-FIRST
           PERFORM UNTIL WS-FIRST > WS-N
                   OR (WS-CODE (WS-FIRST) NOT = 32
                       AND WS-CODE (WS-FIRST) NOT = 33088)
               ADD 1 TO WS-FIRST
           END-PERFORM
           IF WS-FIRST <= WS-N AND WS-CODE (WS-FIRST) = 33191
               ADD 1 TO WS-FIRST
           END-IF
           PERFORM VARYING WS-I FROM WS-FIRST BY 1
                   UNTIL WS-I > WS-N OR WS-BAD = "Y"
               MOVE WS-CODE (WS-I) TO WS-C
               EVALUATE TRUE
               WHEN WS-C >= 48 AND WS-C <= 57
                   PERFORM ADD-CHAR
               WHEN WS-C >= 33359 AND WS-C <= 33368
                   COMPUTE WS-C = WS-C - 33359 + 48
                   PERFORM ADD-CHAR
               WHEN WS-C = 32 OR WS-C = 45 OR WS-C = 33088
                 OR WS-C = 33117 OR WS-C = 33115 OR WS-C = 33116
                 OR WS-C = 33148
                   CONTINUE
               WHEN OTHER
                   MOVE "Y" TO WS-BAD
               END-EVALUATE
           END-PERFORM.

       ADD-CHAR.
           IF WS-DN >= 7
               MOVE "Y" TO WS-BAD
           ELSE
               ADD 1 TO WS-DN
               MOVE FUNCTION CHAR (WS-C + 1) TO WS-D (WS-DN:1)
           END-IF.
