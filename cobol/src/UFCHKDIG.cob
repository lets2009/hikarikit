      *****************************************************************
      * UFCHKDIG  検査用数字（チェックデジット）の計算
      *   CALL 'UFCHKDIG' USING 種類 9 本体 X(4096) 本体の桁数 S9(9)
      *                         検査用数字 9 rc S9(4)
      *   種類: 1=個人番号（本体 11 桁）
      *         2=法人番号（基礎番号 12 桁）
      *         3=GTIN（JAN など。検査用数字を除いて 7・11・12・13 桁）
      *         4=Luhn（クレジットカードなど。1 桁以上）
      *   本体は半角数字だけ（正規化は先に UFNUMNRM で）。
      *   rc  0 正常 / -1 種類か桁数の範囲が不正（桁数が 0~4096 でない）
      *       -2 本体が不正（桁数違い・数字以外。Java 版の !INVALID）
      *   不正のとき検査用数字は 0。規則は Java 版 CheckDigits と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NUM-0001 HK-NUM-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFCHKDIG.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-N                PIC S9(9).
       01  WS-P                PIC S9(9).
       01  WS-X                PIC S9(9).
       01  WS-W                PIC S9(9).
       01  WS-SUM              PIC S9(9).
       01  WS-R                PIC S9(9).
       01  WS-ODD              PIC S9(9).
       LINKAGE SECTION.
       01  LK-KIND             PIC 9.
       01  LK-BODY             PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-DIGIT            PIC 9.
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-KIND LK-BODY LK-LEN LK-DIGIT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-DIGIT
           MOVE 0 TO LK-RC
           IF LK-KIND < 1 OR LK-KIND > 4 OR LK-LEN < 0 OR LK-LEN > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           PERFORM CHECK-SHAPE
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           MOVE 0 TO WS-SUM
           PERFORM VARYING WS-N FROM 1 BY 1 UNTIL WS-N > LK-LEN
               COMPUTE WS-P = LK-LEN + 1 - WS-N
               COMPUTE WS-X = FUNCTION ORD (LK-BODY (WS-P:1)) - 49
               DIVIDE WS-N BY 2 GIVING WS-R REMAINDER WS-ODD
               EVALUATE LK-KIND
               WHEN 1
                   IF WS-N <= 6
                       COMPUTE WS-W = WS-N + 1
                   ELSE
                       COMPUTE WS-W = WS-N - 5
                   END-IF
                   COMPUTE WS-SUM = WS-SUM + WS-X * WS-W
               WHEN 2
                   COMPUTE WS-W = 2 - WS-ODD
                   COMPUTE WS-SUM = WS-SUM + WS-X * WS-W
               WHEN 3
                   COMPUTE WS-W = 1 + 2 * WS-ODD
                   COMPUTE WS-SUM = WS-SUM + WS-X * WS-W
               WHEN 4
                   IF WS-ODD = 1
                       COMPUTE WS-X = WS-X * 2
                       IF WS-X > 9
                           COMPUTE WS-X = WS-X - 9
                       END-IF
                   END-IF
                   COMPUTE WS-SUM = WS-SUM + WS-X
               END-EVALUATE
           END-PERFORM
           EVALUATE LK-KIND
           WHEN 1
               DIVIDE WS-SUM BY 11 GIVING WS-R REMAINDER WS-X
               IF WS-X <= 1
                   MOVE 0 TO LK-DIGIT
               ELSE
                   COMPUTE LK-DIGIT = 11 - WS-X
               END-IF
           WHEN 2
               DIVIDE WS-SUM BY 9 GIVING WS-R REMAINDER WS-X
               COMPUTE LK-DIGIT = 9 - WS-X
           WHEN OTHER
               DIVIDE WS-SUM BY 10 GIVING WS-R REMAINDER WS-X
               COMPUTE LK-DIGIT = FUNCTION MOD (10 - WS-X, 10)
           END-EVALUATE
           GOBACK.

      *    桁数と、半角数字だけかを見る（だめなら rc -2）
       CHECK-SHAPE.
           IF LK-LEN < 1
               MOVE -2 TO LK-RC
           END-IF
           PERFORM VARYING WS-N FROM 1 BY 1 UNTIL WS-N > LK-LEN
               IF LK-BODY (WS-N:1) NOT NUMERIC
                   MOVE -2 TO LK-RC
               END-IF
           END-PERFORM
           IF LK-RC NOT = 0
               MOVE "HK-NUM-0001" TO UF-LAST-ERROR-CODE
           ELSE
               EVALUATE LK-KIND
               WHEN 1
                   IF LK-LEN NOT = 11
                       MOVE "HK-NUM-0001" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO LK-RC
                   END-IF
               WHEN 2
                   IF LK-LEN NOT = 12
                       MOVE "HK-NUM-0001" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO LK-RC
                   END-IF
               WHEN 3
                   IF LK-LEN NOT = 7 AND LK-LEN NOT = 11
                      AND LK-LEN NOT = 12 AND LK-LEN NOT = 13
                       MOVE "HK-NUM-0002" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO LK-RC
                   END-IF
               WHEN 4
                   IF LK-LEN < 1
                       MOVE "HK-NUM-0001" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO LK-RC
                   END-IF
               END-EVALUATE
           END-IF.
