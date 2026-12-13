      *****************************************************************
      * UFNUMNRM  番号の正規化（Shift_JIS のまま）
      *   CALL 'UFNUMNRM' USING 入力 X(4096) 入力バイト数 S9(9)
      *                         出力 X(4096) 出力欄の大きさ S9(9)
      *                         出力バイト数 S9(9) rc S9(4)
      *   全角の数字・英字（2 バイト）を半角にし、空白（半角・全角）と
      *   ハイフン類（- 全角ハイフン ダッシュ 長音 など）を取り除く。
      *   その他の文字はそのまま。出力の余りは空白で埋める。
      *   rc  0 正常 / -1 大きさが 0~4096 でない / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 CheckDigits.normalize と同じ。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNUMNRM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-C                PIC 9(5).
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
                   PERFORM CONVERT-ONE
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

      *    コードの意味（Shift_JIS）
      *    32=空白 45=- 33088(8140)=全角空白 33117(815D)=全角ハイフン
      *    33115(815B)=長音 33116(815C)=ダッシュ 33148(817C)=全角マイナス
      *    33359~33368=全角数字 33376~33401=全角大文字
      *    33409~33434=全角小文字
       CONVERT-ONE.
           MOVE WS-CODE (WS-I) TO WS-C
           EVALUATE TRUE
           WHEN WS-C = 32 OR WS-C = 45 OR WS-C = 33088
             OR WS-C = 33117 OR WS-C = 33115 OR WS-C = 33116
             OR WS-C = 33148
               CONTINUE
           WHEN WS-C >= 33359 AND WS-C <= 33368
               COMPUTE WS-C = WS-C - 33359 + 48
               PERFORM PUT-ONE
           WHEN WS-C >= 33376 AND WS-C <= 33401
               COMPUTE WS-C = WS-C - 33376 + 65
               PERFORM PUT-ONE
           WHEN WS-C >= 33409 AND WS-C <= 33434
               COMPUTE WS-C = WS-C - 33409 + 97
               PERFORM PUT-ONE
           WHEN OTHER
               PERFORM PUT-ONE
           END-EVALUATE.

       PUT-ONE.
           CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN WS-C LK-RC.
