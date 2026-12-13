      *****************************************************************
      * UFNYKNJ  名寄せ: 旧字体・異体字を標準の字に（standard_kanji）
      *   CALL 'UFNYKNJ' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   置き換えだけを行う（幅・互換・空白などはしない）。
      *   rc  0 正常 / -1 大きさが 0~4096 でない / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   CP932 に標準の字がある旧字体だけが対象（表は UFNYTAB.cpy）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYKNJ.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CODES-G.
           05  WS-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-LN               PIC S9(4).
       01  WS-LT.
           05  WS-LTO          PIC 9(5) OCCURS 6 TIMES.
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
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES-G WS-N WS-POS
                                LK-RC
           IF LK-RC = 0
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
                   IF WS-CODE (WS-I) > 255
                       CALL 'UFNYLKP' USING "K" WS-CODE (WS-I) WS-LN
                                            WS-LT
                       IF WS-LN >= 0
                           MOVE WS-LTO (1) TO WS-CODE (WS-I)
                       END-IF
                   END-IF
               END-PERFORM
               CALL 'UFNYEMT' USING WS-CODES-G WS-N LK-OUT LK-SIZE
                                    LK-OUTLEN LK-RC
           END-IF
           GOBACK.
