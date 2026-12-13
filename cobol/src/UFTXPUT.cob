      *****************************************************************
      * UFTXPUT  出力欄の末尾に Shift_JIS の 1 文字を足す
      *   CALL 'UFTXPUT' USING 出力欄 X(4096) 出力欄の大きさ S9(9)
      *                        出力の長さ S9(9)（足した分だけ増える）
      *                        コード 9(5) rc S9(4)
      *   コードが 256 未満なら 1 バイト、以上なら 2 バイト。
      *   rc  0 正常 / -3 出力欄が足りない（何も足さない）
      *   他の文字モジュールの下請け。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFTXPUT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-HI               PIC 9(3).
       01  WS-LO               PIC 9(3).
       LINKAGE SECTION.
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-CODE             PIC 9(5).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-OUT LK-SIZE LK-OUTLEN LK-CODE
                                LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RC
           IF LK-CODE < 256
               IF LK-OUTLEN + 1 > LK-SIZE
                   MOVE -3 TO LK-RC
                   GOBACK
               END-IF
               ADD 1 TO LK-OUTLEN
               MOVE FUNCTION CHAR (LK-CODE + 1)
                   TO LK-OUT (LK-OUTLEN:1)
           ELSE
               IF LK-OUTLEN + 2 > LK-SIZE
                   MOVE -3 TO LK-RC
                   GOBACK
               END-IF
               DIVIDE LK-CODE BY 256 GIVING WS-HI REMAINDER WS-LO
               ADD 1 TO LK-OUTLEN
               MOVE FUNCTION CHAR (WS-HI + 1) TO LK-OUT (LK-OUTLEN:1)
               ADD 1 TO LK-OUTLEN
               MOVE FUNCTION CHAR (WS-LO + 1) TO LK-OUT (LK-OUTLEN:1)
           END-IF
           GOBACK.
