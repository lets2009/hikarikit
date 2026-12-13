      *****************************************************************
      * UFTOHAN  全角 → 半角（Shift_JIS のまま）
      *   CALL 'UFTOHAN' USING 入力 X(4096) 入力バイト数 S9(9) flags 9(2)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   flags: 1=英数字 2=記号 4=空白 8=カナ（15=全部、足し合わせる）
      *   ガ → ｶﾞ のように濁点つきは 2 バイトになる。対象でない文字
      *   （漢字など）はそのまま。出力の余りは空白で埋める。
      *   rc  0 正常 / -1 大きさが 0~4096 でない / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 Kana.toHankaku と同じ。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFTOHAN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFTXTTH.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-LO               PIC S9(9).
       01  WS-HI               PIC S9(9).
       01  WS-MID              PIC S9(9).
       01  WS-FOUND            PIC S9(9).
       01  WS-C                PIC 9(5).
       01  WS-POS              PIC S9(9).
       01  WS-OKF              PIC X.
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

      *    flags をビットに分ける（WS-FLAG(1)=英数字 … (4)=カナ）
       SPLIT-FLAGS.
           MOVE LK-FLAGS TO WS-Q
           PERFORM VARYING WS-LO FROM 1 BY 1 UNTIL WS-LO > 4
               COMPUTE WS-FLAG (WS-LO) = FUNCTION MOD (WS-Q, 2)
               COMPUTE WS-Q = FUNCTION INTEGER (WS-Q / 2)
           END-PERFORM.

       CONVERT-ONE.
           MOVE WS-CODE (WS-I) TO WS-C
           MOVE 0 TO WS-FOUND
           IF WS-C > 255
               PERFORM FIND-CODE
           END-IF
           MOVE "N" TO WS-OKF
           IF WS-FOUND NOT = 0
               IF WS-FLAG (UF-TH-KIND (WS-FOUND)) = 1
                   MOVE "Y" TO WS-OKF
               END-IF
           END-IF
           IF WS-OKF = "Y"
               MOVE UF-TH-B1 (WS-FOUND) TO WS-C
               CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN WS-C
                                    LK-RC
               IF LK-RC = 0 AND UF-TH-B2 (WS-FOUND) NOT = 0
                   MOVE UF-TH-B2 (WS-FOUND) TO WS-C
                   CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN WS-C
                                        LK-RC
               END-IF
           ELSE
               CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN WS-C
                                    LK-RC
           END-IF.

      *    表を 2 分探索して WS-C の行番号を WS-FOUND に（無ければ 0）
       FIND-CODE.
           MOVE 1 TO WS-LO
           MOVE UF-TH-COUNT TO WS-HI
           PERFORM UNTIL WS-LO > WS-HI OR WS-FOUND NOT = 0
               COMPUTE WS-MID = (WS-LO + WS-HI) / 2
               EVALUATE TRUE
               WHEN UF-TH-CODE (WS-MID) = WS-C
                   MOVE WS-MID TO WS-FOUND
               WHEN UF-TH-CODE (WS-MID) < WS-C
                   COMPUTE WS-LO = WS-MID + 1
               WHEN OTHER
                   COMPUTE WS-HI = WS-MID - 1
               END-EVALUATE
           END-PERFORM.
