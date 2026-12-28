      *****************************************************************
      * UFHOLNAM  祝日・休日の名称（内閣府の表と同じ表記）
      *   CALL 'UFHOLNAM' USING 日付 9(8) 名称 X(40) 戻り S9(4)
      *   祝日なら名称、そうでなければ空白（戻りは 0）。
      *   1955~2099 年の外は -1（RANGE）、存在しない日は -2。
      *   振替休日・国民の休日は「休日」。
      *   名称はソースの文字コードのまま返す（UTF-8 版は UTF-8、cobol/sjis/ 版は Shift_JIS）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFHOLNAM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-YEAR             PIC 9(4).
       01  WS-S                PIC S9(9).
       01  WS-K                PIC S9(9).
       01  WS-TD               PIC 9(8).
       01  WS-RC2              PIC S9(4).
       01  WS-KD               PIC 9(8).
       01  WS-KY               PIC 9(4).
       01  WS-S1973            PIC S9(9).
       01  WS-S1985            PIC S9(9).
       01  WS-S2007            PIC S9(9).
       01  WS-TN               PIC X(40).
       01  WS-TN2              PIC X(40).
       01  WS-STOP             PIC X.
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-NAME             PIC X(40).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-NAME LK-RC.
       MAIN-PARA.
           MOVE SPACES TO LK-NAME
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           COMPUTE WS-YEAR = LK-DATE / 10000
           IF WS-YEAR < 1955 OR WS-YEAR > 2099
               MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFNATHOL' USING LK-DATE LK-NAME
           IF LK-NAME NOT = SPACES
               GOBACK
           END-IF
           CALL 'UFDCORD' USING LK-DATE WS-S WS-RC2
           MOVE 19730412 TO WS-TD
           CALL 'UFDCORD' USING WS-TD WS-S1973 WS-RC2
           MOVE 19851227 TO WS-TD
           CALL 'UFDCORD' USING WS-TD WS-S1985 WS-RC2
           MOVE 20070101 TO WS-TD
           CALL 'UFDCORD' USING WS-TD WS-S2007 WS-RC2

      *    振替休日（2007 年以降）：日曜の祝日のあとの、最初の祝日でない日
           IF WS-S >= WS-S2007 + 1
               COMPUTE WS-K = WS-S - 1
               MOVE "N" TO WS-STOP
               PERFORM UNTIL WS-STOP = "Y"
                   PERFORM NAT-OF-SERIAL
                   IF WS-TN = SPACES
                       MOVE "Y" TO WS-STOP
                   ELSE
                       IF FUNCTION MOD (WS-K, 7) = 0
                          AND WS-K >= WS-S2007
                           MOVE "休日" TO LK-NAME
                           GOBACK
                       END-IF
                       SUBTRACT 1 FROM WS-K
                   END-IF
               END-PERFORM
           END-IF

      *    振替休日（~2006 年）：日曜の祝日の翌日
           IF WS-S - 1 >= WS-S1973 AND WS-S - 1 < WS-S2007
               COMPUTE WS-K = WS-S - 1
               IF FUNCTION MOD (WS-K, 7) = 0
                   PERFORM NAT-OF-SERIAL
                   IF WS-TN NOT = SPACES
                       MOVE "休日" TO LK-NAME
                       GOBACK
                   END-IF
               END-IF
           END-IF

      *    国民の休日：前日と翌日がともに祝日
           IF WS-S >= WS-S1985
               COMPUTE WS-K = WS-S - 1
               PERFORM NAT-OF-SERIAL
               MOVE WS-TN TO WS-TN2
               COMPUTE WS-K = WS-S + 1
               PERFORM NAT-OF-SERIAL
               IF WS-TN2 NOT = SPACES AND WS-TN NOT = SPACES
                   IF WS-S >= WS-S2007 OR FUNCTION MOD (WS-S, 7) NOT = 0
                       MOVE "休日" TO LK-NAME
                   END-IF
               END-IF
           END-IF
           GOBACK.

      *    通算日 WS-K の国民の祝日名 → WS-TN（範囲外は空白）
       NAT-OF-SERIAL.
           MOVE SPACES TO WS-TN
           CALL 'UFDCDAT' USING WS-K WS-KD WS-RC2
           COMPUTE WS-KY = WS-KD / 10000
           IF WS-KY >= 1955 AND WS-KY <= 2099
               CALL 'UFNATHOL' USING WS-KD WS-TN
           END-IF.
