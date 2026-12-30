      *****************************************************************
      * UFNYCPC  名寄せ: 法人格を探す（符号の並びのまま。下請け）
      *   CALL 'UFNYCPC' USING 符号表 9(5) OCCURS 25000 字数 S9(9)
      *                        種類 9(2) 位置 9(1)
      *                        本体の符号表 字数 S9(9) rc S9(4)
      *   入力の符号表は書き換わる。規則は 説明書_名寄せモジュール.md の 2.3。
      *   rc  0 正常 / -3 途中の字数が 25000 を超えた
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYCPC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFNYCRP.
       01  WS-F7               PIC S9(4) VALUE 7.
       01  WS-V                PIC S9(9).
       01  WS-K                PIC S9(9).
       01  WS-L                PIC S9(9).
       01  WS-OFF              PIC S9(9).
       01  WS-BESTLEN          PIC S9(9).
       01  WS-BESTID           PIC 9(2).
       01  WS-OK               PIC X.
       LINKAGE SECTION.
       01  LK-CODES-G.
           05  LK-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  LK-N                PIC S9(9).
       01  LK-TYPE             PIC 9(2).
       01  LK-POS              PIC 9(1).
       01  LK-BODY-G.
           05  LK-BODY         PIC 9(5) OCCURS 25000 TIMES.
       01  LK-BN               PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-CODES-G LK-N LK-TYPE LK-POS
                                LK-BODY-G LK-BN LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-TYPE
           MOVE 0 TO LK-POS
           MOVE 0 TO LK-BN
           CALL 'UFNYNRM' USING LK-CODES-G LK-N WS-F7 LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           CALL 'UFNYTRM' USING LK-CODES-G LK-N
           MOVE -1 TO WS-BESTLEN
           MOVE 0 TO WS-BESTID
      *    前から先に（正式名・略記 A と 全銀の前の形 F）
           PERFORM VARYING WS-V FROM 1 BY 1 UNTIL WS-V > UF-NY-CV-COUNT
               IF UF-NY-CV-POS (WS-V) = "A" OR UF-NY-CV-POS (WS-V) = "F"
                   MOVE 0 TO WS-OFF
                   PERFORM CHECK-ONE
               END-IF
           END-PERFORM
           IF WS-BESTLEN >= 0
               MOVE WS-BESTID TO LK-TYPE
               MOVE 1 TO LK-POS
               PERFORM VARYING WS-K FROM WS-BESTLEN BY 1
                   UNTIL WS-K >= LK-N
                   ADD 1 TO LK-BN
                   MOVE LK-CODE (WS-K + 1) TO LK-BODY (LK-BN)
               END-PERFORM
           ELSE
      *        後ろ（A と 全銀の後ろの形 B）
               PERFORM VARYING WS-V FROM 1 BY 1
                   UNTIL WS-V > UF-NY-CV-COUNT
                   IF UF-NY-CV-POS (WS-V) = "A"
                      OR UF-NY-CV-POS (WS-V) = "B"
                       COMPUTE WS-OFF = LK-N - UF-NY-CV-LEN (WS-V)
                       PERFORM CHECK-ONE
                   END-IF
               END-PERFORM
               IF WS-BESTLEN >= 0
                   MOVE WS-BESTID TO LK-TYPE
                   MOVE 2 TO LK-POS
                   COMPUTE WS-L = LK-N - WS-BESTLEN
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-L
                       ADD 1 TO LK-BN
                       MOVE LK-CODE (WS-K) TO LK-BODY (LK-BN)
                   END-PERFORM
               ELSE
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > LK-N
                       ADD 1 TO LK-BN
                       MOVE LK-CODE (WS-K) TO LK-BODY (LK-BN)
                   END-PERFORM
               END-IF
           END-IF
           CALL 'UFNYTRM' USING LK-BODY-G LK-BN
           GOBACK.

      *    表の WS-V 行目が、符号表の WS-OFF 字目の次から合うか。
      *    合えば、より長い（同じ長さなら番号が小さい）ものを残す
       CHECK-ONE.
           IF UF-NY-CV-LEN (WS-V) <= LK-N AND WS-OFF >= 0
               MOVE "Y" TO WS-OK
               PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > UF-NY-CV-LEN (WS-V) OR WS-OK = "N"
                   IF LK-CODE (WS-OFF + WS-K)
                      NOT = UF-NY-CV-CODE (WS-V WS-K)
                       MOVE "N" TO WS-OK
                   END-IF
               END-PERFORM
               IF WS-OK = "Y"
                   IF UF-NY-CV-LEN (WS-V) > WS-BESTLEN
                      OR (UF-NY-CV-LEN (WS-V) = WS-BESTLEN
                          AND UF-NY-CV-ID (WS-V) < WS-BESTID)
                       MOVE UF-NY-CV-LEN (WS-V) TO WS-BESTLEN
                       MOVE UF-NY-CV-ID (WS-V) TO WS-BESTID
                   END-IF
               END-IF
           END-IF.
