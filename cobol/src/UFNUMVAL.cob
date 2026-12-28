      *****************************************************************
      * UFNUMVAL  番号として正しいかの検査（形式だけ。実在は分からない）
      *   CALL 'UFNUMVAL' USING 種類 9 入力 X(4096) 桁数 S9(9)
      *                         結果 9 rc S9(4)
      *   種類: 1=個人番号（12 桁） 2=法人番号（13 桁）
      *         3=インボイス登録番号（T + 13 桁。T は半角大文字のみ）
      *         4=GTIN（8・12・13・14 桁） 5=Luhn（2 桁以上）
      *   結果: 1=正しい / 0=正しくない（桁数違い・数字以外を含む）
      *   入力の空白やハイフンは取り除かない（先に UFNUMNRM を通す）。
      *   rc  0 正常 / -1 種類か桁数の範囲が不正（桁数が 0~4096 でない）
      *   規則は Java 版 CheckDigits.isValid* と同じ。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNUMVAL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-SAVE-ERR         PIC X(16).
       01  WS-CK               PIC 9.
       01  WS-OFF              PIC S9(9).
       01  WS-BLEN             PIC S9(9).
       01  WS-DIGIT            PIC 9.
       01  WS-RC2              PIC S9(4).
       01  WS-LASTP            PIC S9(9).
       01  WS-CHKP             PIC S9(9).
       LINKAGE SECTION.
       01  LK-KIND             PIC 9.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-RES              PIC 9.
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-KIND LK-IN LK-LEN LK-RES LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RES
           MOVE 0 TO LK-RC
           IF LK-KIND < 1 OR LK-KIND > 5 OR LK-LEN < 0 OR LK-LEN > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
      *    WS-OFF = 本体の先頭の前の位置、WS-BLEN = 本体の桁数、
      *    WS-CHKP = 検査用数字の位置（0 なら形が合わない）
           MOVE 0 TO WS-CHKP
           EVALUATE LK-KIND
           WHEN 1
               IF LK-LEN = 12
                   MOVE 1 TO WS-CK
                   MOVE 0 TO WS-OFF
                   MOVE 11 TO WS-BLEN
                   MOVE 12 TO WS-CHKP
               END-IF
           WHEN 2
               IF LK-LEN = 13
                   MOVE 2 TO WS-CK
                   MOVE 1 TO WS-OFF
                   MOVE 12 TO WS-BLEN
                   MOVE 1 TO WS-CHKP
               END-IF
           WHEN 3
               IF LK-LEN = 14 AND LK-IN (1:1) = "T"
                   MOVE 2 TO WS-CK
                   MOVE 2 TO WS-OFF
                   MOVE 12 TO WS-BLEN
                   MOVE 2 TO WS-CHKP
               END-IF
           WHEN 4
               IF LK-LEN = 8 OR LK-LEN = 12 OR LK-LEN = 13
                  OR LK-LEN = 14
                   MOVE 3 TO WS-CK
                   MOVE 0 TO WS-OFF
                   COMPUTE WS-BLEN = LK-LEN - 1
                   MOVE LK-LEN TO WS-CHKP
               END-IF
           WHEN 5
               IF LK-LEN >= 2
                   MOVE 4 TO WS-CK
                   MOVE 0 TO WS-OFF
                   COMPUTE WS-BLEN = LK-LEN - 1
                   MOVE LK-LEN TO WS-CHKP
               END-IF
           END-EVALUATE
           IF WS-CHKP = 0
               GOBACK
           END-IF
           IF LK-IN (WS-CHKP:1) NOT NUMERIC
               GOBACK
           END-IF
           IF LK-KIND = 2 OR LK-KIND = 3
               COMPUTE WS-LASTP = WS-OFF + 1
           ELSE
               MOVE 1 TO WS-LASTP
           END-IF
           MOVE UF-LAST-ERROR-CODE TO WS-SAVE-ERR
           CALL 'UFCHKDIG' USING WS-CK LK-IN (WS-LASTP:WS-BLEN)
                                 WS-BLEN WS-DIGIT WS-RC2
           MOVE WS-SAVE-ERR TO UF-LAST-ERROR-CODE
           IF WS-RC2 = 0
              AND WS-DIGIT = FUNCTION NUMVAL (LK-IN (WS-CHKP:1))
               MOVE 1 TO LK-RES
           END-IF
           GOBACK.
