      *****************************************************************
      * UFTOZEN  半角 → 全角（Shift_JIS のまま）
      *   CALL 'UFTOZEN' USING 入力 X(4096) 入力バイト数 S9(9) flags 9(2)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   flags: 1=英数字 2=記号 4=空白 8=カナ（15=全部、足し合わせる）
      *   ｶﾞ → ガ のように濁点・半濁点は 1 文字にまとめる（まとめられない
      *   ものは ア゛ のように濁点だけの全角にする）。出力の余りは空白。
      *   Shift_JIS に無い全角になるもの（濁点つきのワ・ヲ＝ﾜﾞ ｦﾞ）は半角のまま。
      *   rc  0 正常 / -1 大きさが 0~4096 でない / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 Kana.toZenkaku と同じ。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFTOZEN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFTXTZK.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-K                PIC S9(9).
       01  WS-C                PIC 9(5).
       01  WS-OUTC             PIC 9(5).
       01  WS-POS              PIC S9(9).
       01  WS-FLAG-TBL.
           05  WS-FLAG         PIC 9 OCCURS 4 TIMES.
       01  WS-Q                PIC 9(2).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-FLAGS            PIC 9(2).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-FLAGS LK-OUT LK-SIZE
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
               PERFORM SPLIT-FLAGS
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

       SPLIT-FLAGS.
           MOVE LK-FLAGS TO WS-Q
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 4
               COMPUTE WS-FLAG (WS-K) = FUNCTION MOD (WS-Q, 2)
               COMPUTE WS-Q = FUNCTION INTEGER (WS-Q / 2)
           END-PERFORM.

      *    WS-CODE(WS-I) を変換して足す。濁点を取り込んだら WS-I を進める
       CONVERT-ONE.
           MOVE WS-CODE (WS-I) TO WS-C
           MOVE WS-C TO WS-OUTC
           IF WS-C < 256
               COMPUTE WS-K = WS-C + 1
               IF UF-ZK-CLS (WS-K) NOT = 0
                  AND UF-ZK-FULL (WS-K) NOT = 0
                  AND WS-FLAG (UF-ZK-CLS (WS-K)) = 1
                   MOVE UF-ZK-FULL (WS-K) TO WS-OUTC
                   IF UF-ZK-CLS (WS-K) = 4
                       PERFORM COMBINE-MARK
                   END-IF
               END-IF
           END-IF
           CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN WS-OUTC
                                LK-RC.

      *    次が濁点(222)・半濁点(223)で、1 文字にまとめられるなら
      *    まとめる（ﾞ ﾟ 自身は 1 文字にならないので対象外）
       COMBINE-MARK.
           IF WS-C < 222 AND WS-I < WS-N
               IF WS-CODE (WS-I + 1) = 222
                  AND UF-ZK-DAKU (WS-K) NOT = 0
                   MOVE UF-ZK-DAKU (WS-K) TO WS-OUTC
                   ADD 1 TO WS-I
               ELSE
                   IF WS-CODE (WS-I + 1) = 223
                      AND UF-ZK-HAND (WS-K) NOT = 0
                       MOVE UF-ZK-HAND (WS-K) TO WS-OUTC
                       ADD 1 TO WS-I
                   END-IF
               END-IF
           END-IF.
