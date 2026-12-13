      *****************************************************************
      * UFZENGIN  全銀カナ（口座名義・依頼人名用の半角カナ）にする
      *   CALL 'UFZENGIN' USING 入力 X(4096) 入力バイト数 S9(9) ext 9
      *                         出力 X(4096) 出力欄の大きさ S9(9)
      *                         出力バイト数 S9(9) 誤り位置 S9(9)
      *                         rc S9(4)
      *   入力は Shift_JIS(CP932)、出力は JIS X 0201 の 1 バイト文字。
      *   ext=1 なら ￥ ＼ / ｢ ｣ も通す（銀行によっては使えない）。
      *   出力の余りは空白で埋める。
      *   rc  0 正常 / -1 入力・出力欄の大きさが 0~4096 でない
      *       -2 全銀で使えない文字（誤り位置 = 文字位置 0 始まり）
      *       -3 出力欄が足りない / -4 不正な Shift_JIS のバイト並び
      *   誤り位置は rc が -2 / -4 のときだけ意味がある（他は -1）。
      *   規則は Java 版 Zengin.toZengin と同じ。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFZENGIN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-FROM             PIC S9(9) VALUE 1.
       01  WS-TO               PIC S9(9).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-EXT              PIC 9.
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-ERRPOS           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-EXT LK-OUT LK-SIZE
                                LK-OUTLEN LK-ERRPOS LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           MOVE -1 TO LK-ERRPOS
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES WS-N
                                LK-ERRPOS LK-RC
           IF LK-RC = 0
               COMPUTE WS-TO = WS-N + 1
               CALL 'UFZGRNG' USING WS-CODES WS-FROM WS-TO LK-EXT
                                    LK-OUT LK-SIZE LK-OUTLEN
                                    LK-ERRPOS LK-RC
           END-IF
           IF LK-RC NOT = 0
               MOVE 0 TO LK-OUTLEN
               IF LK-SIZE > 0
                   MOVE SPACES TO LK-OUT (1:LK-SIZE)
               END-IF
           END-IF
           GOBACK.
