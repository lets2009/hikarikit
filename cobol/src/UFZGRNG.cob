      *****************************************************************
      * UFZGRNG  コード表の一部を全銀カナ（JIS X 0201）にして出力欄へ足す
      *   CALL 'UFZGRNG' USING コード表 開始 S9(9) 終わり S9(9) ext 9
      *                        出力欄 X(4096) 出力欄の大きさ S9(9)
      *                        出力の長さ S9(9) 誤り位置 S9(9) rc S9(4)
      *   範囲は [開始, 終わり)（1 始まりの添字）。誤り位置は 0 始まりの
      *   文字位置（= 添字 - 1）。
      *   rc  0 正常 / -2 全銀で使えない文字 / -3 出力欄が足りない
      *   UFZENGIN と UFZGNAME の下請け。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-TEXT-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFZGRNG.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFTXTZG.
       01  WS-I                PIC S9(9).
       01  WS-LO               PIC S9(9).
       01  WS-HI               PIC S9(9).
       01  WS-MID              PIC S9(9).
       01  WS-FOUND            PIC S9(9).
       01  WS-CODE             PIC 9(5).
       LINKAGE SECTION.
       01  LK-CODES.
           05  LK-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  LK-FROM             PIC S9(9).
       01  LK-TO               PIC S9(9).
       01  LK-EXT              PIC 9.
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-ERRPOS           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-CODES LK-FROM LK-TO LK-EXT LK-OUT
                                LK-SIZE LK-OUTLEN LK-ERRPOS LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RC
           MOVE LK-FROM TO WS-I
           PERFORM UNTIL WS-I >= LK-TO OR LK-RC NOT = 0
               MOVE LK-CODE (WS-I) TO WS-CODE
               PERFORM FIND-CODE
               IF WS-FOUND = 0
                  OR (UF-ZG-EXT (WS-FOUND) = 1 AND LK-EXT = 0)
                   COMPUTE LK-ERRPOS = WS-I - 1
                   MOVE "HK-TEXT-0001" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO LK-RC
               ELSE
                   MOVE UF-ZG-B1 (WS-FOUND) TO WS-CODE
                   CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN
                                        WS-CODE LK-RC
                   IF LK-RC = 0 AND UF-ZG-B2 (WS-FOUND) NOT = 0
                       MOVE UF-ZG-B2 (WS-FOUND) TO WS-CODE
                       CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN
                                            WS-CODE LK-RC
                   END-IF
               END-IF
               ADD 1 TO WS-I
           END-PERFORM
           GOBACK.

      *    表を 2 分探索して WS-CODE の行番号を WS-FOUND に（無ければ 0）
       FIND-CODE.
           MOVE 0 TO WS-FOUND
           MOVE 1 TO WS-LO
           MOVE UF-ZG-COUNT TO WS-HI
           PERFORM UNTIL WS-LO > WS-HI OR WS-FOUND NOT = 0
               COMPUTE WS-MID = (WS-LO + WS-HI) / 2
               EVALUATE TRUE
               WHEN UF-ZG-CODE (WS-MID) = WS-CODE
                   MOVE WS-MID TO WS-FOUND
               WHEN UF-ZG-CODE (WS-MID) < WS-CODE
                   COMPUTE WS-LO = WS-MID + 1
               WHEN OTHER
                   COMPUTE WS-HI = WS-MID - 1
               END-EVALUATE
           END-PERFORM.
