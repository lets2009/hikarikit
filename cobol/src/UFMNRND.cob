      *****************************************************************
      * UFMNRND  端数処理（分子 ÷ 分母を整数にする）
      *   CALL 'UFMNRND' USING 分子 S9(18) 分母 S9(18) 方法 9
      *                        結果 S9(18) rc S9(4)
      *   方法 0=切り捨て（0 に近いほうへ。-1.5 → -1）
      *        1=四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
      *        2=切り上げ（0 から遠いほうへ。-1.2 → -2）
      *        3=銀行型（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
      *   負の数は 0 を中心に対称（絶対値で丸めて符号を戻す）。
      *   ROUNDED 句は使わず、商と余りから決める（方言に左右されない）。
      *   rc  0 正常 / -2 分母が 0 以下・方法が 0~3 でない
      *   規則は Java 版 Tax.round と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001 HK-MONEY-0003
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNRND.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-A                PIC S9(18).
       01  WS-Q                PIC S9(18).
       01  WS-R                PIC S9(18).
       01  WS-HALF             PIC S9(18).
       01  WS-Q2               PIC S9(18).
       01  WS-ODD              PIC S9(18).
       01  WS-UP               PIC X.
       LINKAGE SECTION.
       01  LK-NUM              PIC S9(18).
       01  LK-DEN              PIC S9(18).
       01  LK-MODE             PIC 9.
       01  LK-RESULT           PIC S9(18).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-NUM LK-DEN LK-MODE LK-RESULT
                                LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RESULT
      *    判定の順は手本（Python）と同じ: 端数処理の指定 → 割る数
           IF LK-MODE > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-DEN <= 0
               MOVE "HK-MONEY-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-NUM < 0
               COMPUTE WS-A = 0 - LK-NUM
           ELSE
               MOVE LK-NUM TO WS-A
           END-IF
           DIVIDE WS-A BY LK-DEN GIVING WS-Q REMAINDER WS-R
           COMPUTE WS-HALF = LK-DEN - WS-R
           MOVE "N" TO WS-UP
           EVALUATE LK-MODE
           WHEN 0
               CONTINUE
           WHEN 1
      *        2 * 余り >= 分母（桁あふれしない書き方）
               IF WS-R >= WS-HALF
                   MOVE "Y" TO WS-UP
               END-IF
           WHEN 2
               IF WS-R > 0
                   MOVE "Y" TO WS-UP
               END-IF
           WHEN 3
               DIVIDE WS-Q BY 2 GIVING WS-Q2 REMAINDER WS-ODD
               IF WS-R > WS-HALF
                   MOVE "Y" TO WS-UP
               END-IF
               IF WS-R = WS-HALF AND WS-ODD = 1
                   MOVE "Y" TO WS-UP
               END-IF
           END-EVALUATE
           IF WS-UP = "Y"
               ADD 1 TO WS-Q
           END-IF
           IF LK-NUM < 0
               COMPUTE LK-RESULT = 0 - WS-Q
           ELSE
               MOVE WS-Q TO LK-RESULT
           END-IF
           MOVE 0 TO LK-RC
           GOBACK.
