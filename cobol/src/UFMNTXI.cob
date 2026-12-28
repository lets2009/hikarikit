      *****************************************************************
      * UFMNTXI  内税（税込金額に含まれる消費税と税抜金額を求める）
      *   CALL 'UFMNTXI' USING 税込金額 S9(15) 税率 9(3) 方法 9
      *                        消費税 S9(15) 税抜金額 S9(15) rc S9(4)
      *   消費税 = 税込金額 × 税率 ÷ (100 + 税率) を端数処理。
      *   税抜金額 = 税込金額 - 消費税。
      *   金額は絶対値 1,000 兆円未満、税率は 0~100。
      *   rc  0 正常 / -1 税率が 0~100 でない / -2 方法が 0~3 でない
      *   エラーのとき 消費税・税抜金額 は 0。規則は Java 版 Tax.taxInGross。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001
      *   rc -1 : HK-MONEY-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNTXI.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-NUM              PIC S9(18).
       01  WS-DEN              PIC S9(18).
       01  WS-TAX              PIC S9(18).
       LINKAGE SECTION.
       01  LK-GROSS            PIC S9(15).
       01  LK-RATE             PIC 9(3).
       01  LK-MODE             PIC 9.
       01  LK-TAX              PIC S9(15).
       01  LK-NET              PIC S9(15).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-GROSS LK-RATE LK-MODE LK-TAX
                                LK-NET LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-TAX
           MOVE 0 TO LK-NET
      *    判定の順は手本（Python）と同じ: 端数処理の指定 → 税率
           IF LK-MODE > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-RATE > 100
               MOVE "HK-MONEY-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-NUM = LK-GROSS * LK-RATE
           COMPUTE WS-DEN = 100 + LK-RATE
           CALL 'UFMNRND' USING WS-NUM WS-DEN LK-MODE WS-TAX LK-RC
           IF LK-RC = 0
               MOVE WS-TAX TO LK-TAX
               COMPUTE LK-NET = LK-GROSS - LK-TAX
           END-IF
           GOBACK.
