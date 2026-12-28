      *****************************************************************
      * UFMNINV  インボイス（適格請求書）の消費税
      *   CALL 'UFMNINV' USING 明細数 S9(4) 明細の表 内税フラグ 9
      *                        方法 9 結果数 S9(4) 結果の表 rc S9(4)
      *   明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ
      *   端数処理する。結果は税率の大きい順（10% → 8% → 0%）。
      *   明細の表・結果の表の形は copy/UFMNTAB.cpy（呼び出す側が COPY）。
      *     明細   1 行 = 税率 9(3) + 金額 S9(15)    最大 500 行
      *     結果   1 行 = 税率 9(3) + 税抜合計 S9(16)
      *                   + 消費税 S9(16) + 税込合計 S9(16)
      *                                            最大 101 行（税率 0~100）
      *   内税フラグ 0=明細の金額は税抜 / 1=明細の金額は税込
      *   方法は UFMNRND と同じ（0 切り捨て 1 四捨五入 2 切り上げ 3 銀行型）。
      *   rc  0 正常 / -1 明細数が 0~500 でない・税率が 0~100 でない・
      *       税率ごとの合計が絶対値 1,000 兆円以上 / -2 内税フラグ・
      *       方法が不正。エラーのとき結果数は 0。
      *   規則は Java 版 Tax.invoice と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001
      *   rc -1 : HK-MONEY-0002 HK-MONEY-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNINV.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-TOTALS.
           05  WS-TOT          PIC S9(18) OCCURS 101 TIMES.
       01  WS-USEDS.
           05  WS-USED         PIC X OCCURS 101 TIMES.
       01  WS-I                PIC S9(4).
       01  WS-X                PIC S9(4).
       01  WS-T                PIC S9(18).
       01  WS-NUM              PIC S9(18).
       01  WS-DEN              PIC S9(18).
       01  WS-TAX              PIC S9(18).
       01  WS-RATE             PIC 9(3).
       01  WS-LIMIT            PIC S9(18) VALUE 1000000000000000.
       LINKAGE SECTION.
       01  LK-COUNT            PIC S9(4).
       01  LK-LINES.
           05  LK-LINE         OCCURS 500 TIMES.
               10  LK-RATE     PIC 9(3).
               10  LK-AMOUNT   PIC S9(15).
       01  LK-INCL             PIC 9.
       01  LK-MODE             PIC 9.
       01  LK-RCOUNT           PIC S9(4).
       01  LK-RESULT.
           05  LK-RES          OCCURS 101 TIMES.
               10  LK-RRATE    PIC 9(3).
               10  LK-RNET     PIC S9(16).
               10  LK-RTAX     PIC S9(16).
               10  LK-RGROSS   PIC S9(16).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-COUNT LK-LINES LK-INCL LK-MODE
                                LK-RCOUNT LK-RESULT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RCOUNT
           IF LK-COUNT < 0 OR LK-COUNT > 500
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-INCL > 1 OR LK-MODE > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           PERFORM VARYING WS-X FROM 1 BY 1 UNTIL WS-X > 101
               MOVE 0 TO WS-TOT (WS-X)
               MOVE "N" TO WS-USED (WS-X)
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-COUNT
               IF LK-RATE (WS-I) > 100
                   MOVE "HK-MONEY-0002" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO LK-RC
                   GOBACK
               END-IF
               COMPUTE WS-X = LK-RATE (WS-I) + 1
               ADD LK-AMOUNT (WS-I) TO WS-TOT (WS-X)
               MOVE "Y" TO WS-USED (WS-X)
           END-PERFORM
      *    合計の範囲検査を先にして、エラーなら何も返さない
           PERFORM VARYING WS-X FROM 1 BY 1 UNTIL WS-X > 101
               IF WS-USED (WS-X) = "Y"
                   IF WS-TOT (WS-X) <= (0 - WS-LIMIT)
                      OR WS-TOT (WS-X) >= WS-LIMIT
                       MOVE "HK-MONEY-0001" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO LK-RC
                       GOBACK
                   END-IF
               END-IF
           END-PERFORM
           MOVE 0 TO LK-RC
      *    税率の大きい順（100 → 0）に 1 回ずつ端数処理
           PERFORM VARYING WS-X FROM 101 BY -1 UNTIL WS-X < 1
               IF WS-USED (WS-X) = "Y"
                   COMPUTE WS-RATE = WS-X - 1
                   MOVE WS-TOT (WS-X) TO WS-T
                   IF LK-INCL = 1
                       COMPUTE WS-NUM = WS-T * WS-RATE
                       COMPUTE WS-DEN = 100 + WS-RATE
                   ELSE
                       COMPUTE WS-NUM = WS-T * WS-RATE
                       MOVE 100 TO WS-DEN
                   END-IF
                   CALL 'UFMNRND' USING WS-NUM WS-DEN LK-MODE
                                        WS-TAX LK-RC
                   ADD 1 TO LK-RCOUNT
                   MOVE WS-RATE TO LK-RRATE (LK-RCOUNT)
                   MOVE WS-TAX TO LK-RTAX (LK-RCOUNT)
                   IF LK-INCL = 1
                       COMPUTE LK-RNET (LK-RCOUNT) = WS-T - WS-TAX
                       MOVE WS-T TO LK-RGROSS (LK-RCOUNT)
                   ELSE
                       MOVE WS-T TO LK-RNET (LK-RCOUNT)
                       COMPUTE LK-RGROSS (LK-RCOUNT) = WS-T + WS-TAX
                   END-IF
               END-IF
           END-PERFORM
           MOVE 0 TO LK-RC
           GOBACK.
