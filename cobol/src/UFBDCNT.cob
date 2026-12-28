      *****************************************************************
      * UFBDCNT  営業日数（両端を含む）
      *   CALL 'UFBDCNT' USING UF-CAL 開始 9(8) 終了 9(8)
      *                        日数 S9(9) 戻り S9(4)
      *   開始が終了より後なら負の数（Excel の NETWORKDAYS と同じ）。
      *   0001-01-01~9999-12-31 の全期間でも 1 日ずつは数えない
      *   （曜日の回数・年末年始の日・祝日の表の年・会社の休みだけを
      *   数えるので、長い期間でも速い）。
      *   祝日を休みにする設定で、祝日の表（1955~2099 年）の外に
      *   土日・年末年始で決まらない日があれば -1（RANGE）。
      *   結果は 1 日ずつ判定したもの（UFBDAY）と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFBDCNT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-FA               PIC 9(8).
       01  WS-FB               PIC 9(8).
       01  WS-A                PIC S9(9).
       01  WS-B                PIC S9(9).
       01  WS-T                PIC S9(9).
       01  WS-YA               PIC 9(4).
       01  WS-YB               PIC 9(4).
       01  WS-SIGN             PIC S9.
       01  WS-F                PIC 9(3).
       01  WS-Q                PIC 9(3).
       01  WS-B-SAT            PIC 9.
       01  WS-B-SUN            PIC 9.
       01  WS-B-HOL            PIC 9.
       01  WS-B-YE             PIC 9.
       01  WS-B-BANK           PIC 9.
       01  WS-RC2              PIC S9(4).
       01  WS-CNT              PIC S9(9).
       01  WS-N                PIC S9(9).
      *    UNDEC の引数と結果
       01  WS-ULO              PIC S9(9).
       01  WS-UHI              PIC S9(9).
       01  WS-UYL              PIC 9(4).
       01  WS-UYH              PIC 9(4).
       01  WS-UN               PIC S9(9).
       01  WS-EXCL             PIC S9(9).
       01  WS-WLO              PIC S9(9).
       01  WS-WHI              PIC S9(9).
       01  WS-WD               PIC 9.
       01  WS-W1               PIC S9(9).
       01  WS-W2               PIC S9(9).
       01  WS-CY               PIC 9(5).
       01  WS-Y1               PIC S9(9).
       01  WS-Q4               PIC S9(9).
       01  WS-Q100             PIC S9(9).
       01  WS-Q400             PIC S9(9).
       01  WS-JAN1             PIC S9(9).
       01  WS-NXT1             PIC S9(9).
       01  WS-K                PIC 9.
       01  WS-O                PIC S9(9).
       01  WS-MOD7             PIC 9.
      *    判定する 1 日
       01  WS-DY               PIC 9(4).
       01  WS-DM               PIC 9(2).
       01  WS-DD               PIC 9(2).
       01  WS-DDATE            PIC 9(8).
       01  WS-DEC              PIC 9.
       01  WS-HF               PIC 9.
       01  WS-DIM              PIC 9(2).
       01  WS-CM               PIC 9(2).
       01  WS-CD               PIC 9(2).
       01  WS-I                PIC 9(4).
       01  WS-J                PIC 9(4).
       01  WS-DUP              PIC 9.
       01  WS-EY               PIC 9(4).
       01  WS-TBL-LO           PIC S9(9).
       01  WS-TBL-HI           PIC S9(9).
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-FROM             PIC 9(8).
       01  LK-TO               PIC 9(8).
       01  LK-COUNT            PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-FROM LK-TO LK-COUNT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-COUNT
           CALL 'UFDVALID' USING LK-FROM LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFDVALID' USING LK-TO LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE 1 TO WS-SIGN
           IF LK-FROM > LK-TO
               MOVE LK-TO TO WS-FA
               MOVE LK-FROM TO WS-FB
               MOVE -1 TO WS-SIGN
           ELSE
               MOVE LK-FROM TO WS-FA
               MOVE LK-TO TO WS-FB
           END-IF
           CALL 'UFDCORD' USING WS-FA WS-A WS-RC2
           CALL 'UFDCORD' USING WS-FB WS-B WS-RC2
           DIVIDE WS-FA BY 10000 GIVING WS-YA
           DIVIDE WS-FB BY 10000 GIVING WS-YB
      *    フラグを 1 ビットずつ取り出す（2 で割った余り）
           MOVE UF-CAL-FLAGS TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-SAT
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-SUN
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-HOL
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-YE
           MOVE WS-Q TO WS-F
           DIVIDE WS-F BY 2 GIVING WS-Q REMAINDER WS-B-BANK
      *    祝日の表の年（1955-01-01~2099-12-31）の通日
           MOVE 19550101 TO WS-DDATE
           CALL 'UFDCORD' USING WS-DDATE WS-TBL-LO WS-RC2
           MOVE 20991231 TO WS-DDATE
           CALL 'UFDCORD' USING WS-DDATE WS-TBL-HI WS-RC2
      *    祝日を見る設定で、表の外に土日・年末年始で決まらない日があれば RANGE
           IF WS-B-HOL = 1
               IF WS-A < WS-TBL-LO
                   MOVE WS-A TO WS-ULO
                   COMPUTE WS-UHI = WS-TBL-LO - 1
                   IF WS-B < WS-UHI
                       MOVE WS-B TO WS-UHI
                   END-IF
                   MOVE WS-YA TO WS-UYL
                   IF WS-YB < 1954
                       MOVE WS-YB TO WS-UYH
                   ELSE
                       MOVE 1954 TO WS-UYH
                   END-IF
                   PERFORM UNDEC
                   IF WS-UN > 0
                       MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO LK-RC
                       GOBACK
                   END-IF
               END-IF
               IF WS-B > WS-TBL-HI
                   COMPUTE WS-ULO = WS-TBL-HI + 1
                   IF WS-A > WS-ULO
                       MOVE WS-A TO WS-ULO
                   END-IF
                   MOVE WS-B TO WS-UHI
                   IF WS-YA > 2100
                       MOVE WS-YA TO WS-UYL
                   ELSE
                       MOVE 2100 TO WS-UYL
                   END-IF
                   MOVE WS-YB TO WS-UYH
                   PERFORM UNDEC
                   IF WS-UN > 0
                       MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO LK-RC
                       GOBACK
                   END-IF
               END-IF
           END-IF
      *    土日・年末年始・銀行の休みで決まらない日の数
           MOVE WS-A TO WS-ULO
           MOVE WS-B TO WS-UHI
           MOVE WS-YA TO WS-UYL
           MOVE WS-YB TO WS-UYH
           PERFORM UNDEC
           MOVE WS-UN TO WS-CNT
      *    祝日の表の年は、1 日ずつ祝日を引く
           IF WS-B-HOL = 1 AND WS-A <= WS-TBL-HI AND WS-B >= WS-TBL-LO
               PERFORM HOLIDAYS-IN-TABLE
           END-IF
      *    会社独自の休み（重複は 1 回だけ）
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > UF-CAL-NEXTRA
               MOVE 0 TO WS-DUP
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J >= WS-I
                   IF UF-CAL-EXTRA (WS-J) = UF-CAL-EXTRA (WS-I)
                       MOVE 1 TO WS-DUP
                   END-IF
               END-PERFORM
               IF WS-DUP = 0
                   MOVE UF-CAL-EXTRA (WS-I) TO WS-DDATE
                   IF WS-DDATE >= WS-FA AND WS-DDATE <= WS-FB
                       PERFORM EXTRA-DAY
                   END-IF
               END-IF
           END-PERFORM
           COMPUTE LK-COUNT = WS-CNT * WS-SIGN
           MOVE 0 TO LK-RC
           GOBACK.

      *    WS-ULO~WS-UHI（通日。年は WS-UYL~WS-UYH）のうち、
      *    土日・年末年始・銀行の休みで決まらない日の数を WS-UN に
       UNDEC.
           COMPUTE WS-UN = WS-UHI - WS-ULO + 1
           IF WS-UN < 0
               MOVE 0 TO WS-UN
           END-IF
           IF WS-UN = 0
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-EXCL
           IF WS-B-SAT = 1
               MOVE 6 TO WS-K
               PERFORM COUNT-WEEKDAY
           END-IF
           IF WS-B-SUN = 1
               MOVE 0 TO WS-K
               PERFORM COUNT-WEEKDAY
           END-IF
           IF WS-B-YE = 1 OR WS-B-BANK = 1
               PERFORM VARYING WS-CY FROM WS-UYL BY 1
                       UNTIL WS-CY > WS-UYH
                   COMPUTE WS-Y1 = WS-CY - 1
                   DIVIDE WS-Y1 BY 4 GIVING WS-Q4
                   DIVIDE WS-Y1 BY 100 GIVING WS-Q100
                   DIVIDE WS-Y1 BY 400 GIVING WS-Q400
                   COMPUTE WS-JAN1 = WS-Y1 * 365 + WS-Q4 - WS-Q100
                       + WS-Q400 + 1
      *            翌年の 1/1（その前日が 12/31）
                   COMPUTE WS-NXT1 = WS-JAN1 + 365
                   IF FUNCTION MOD (WS-CY, 4) = 0
                      AND (FUNCTION MOD (WS-CY, 100) NOT = 0
                           OR FUNCTION MOD (WS-CY, 400) = 0)
                       ADD 1 TO WS-NXT1
                   END-IF
      *            1/1・1/2・1/3
                   PERFORM VARYING WS-K FROM 0 BY 1 UNTIL WS-K > 2
                       COMPUTE WS-O = WS-JAN1 + WS-K
                       PERFORM SPECIAL-ONE
                   END-PERFORM
      *            12/31（銀行・年末年始）
                   COMPUTE WS-O = WS-NXT1 - 1
                   PERFORM SPECIAL-ONE
      *            12/29・12/30（年末年始だけ）
                   IF WS-B-YE = 1
                       COMPUTE WS-O = WS-NXT1 - 2
                       PERFORM SPECIAL-ONE
                       COMPUTE WS-O = WS-NXT1 - 3
                       PERFORM SPECIAL-ONE
                   END-IF
               END-PERFORM
           END-IF
           COMPUTE WS-UN = WS-UN - WS-EXCL.

      *    通日 WS-O が範囲内で、土日の休みで決まっていなければ休みに足す
       SPECIAL-ONE.
           IF WS-O >= WS-ULO AND WS-O <= WS-UHI
               COMPUTE WS-MOD7 = FUNCTION MOD (WS-O, 7)
               IF NOT (WS-B-SAT = 1 AND WS-MOD7 = 6)
                  AND NOT (WS-B-SUN = 1 AND WS-MOD7 = 0)
                   ADD 1 TO WS-EXCL
               END-IF
           END-IF.

      *    WS-ULO~WS-UHI にある曜日 WS-K（0=日 … 6=土）の日の数を
      *    WS-EXCL に足す。通日 n の曜日は n を 7 で割った余り
       COUNT-WEEKDAY.
           COMPUTE WS-W1 = (WS-UHI - WS-K + 7) / 7
           COMPUTE WS-W2 = (WS-ULO - 1 - WS-K + 7) / 7
           COMPUTE WS-EXCL = WS-EXCL + WS-W1 - WS-W2.

      *    祝日の表の年（1955~2099）の日を 1 日ずつ見て、
      *    休みで決まっていない祝日を数から引く
       HOLIDAYS-IN-TABLE.
           MOVE WS-FA TO WS-DDATE
           IF WS-DDATE < 19550101
               MOVE 19550101 TO WS-DDATE
           END-IF
           DIVIDE WS-DDATE BY 10000 GIVING WS-DY REMAINDER WS-T
           DIVIDE WS-T BY 100 GIVING WS-DM REMAINDER WS-DD
      *    開始日の通日と曜日
           CALL 'UFDCORD' USING WS-DDATE WS-O WS-RC2
           MOVE WS-FB TO WS-EY
           MOVE 0 TO WS-N
           PERFORM UNTIL WS-DDATE > WS-FB OR WS-DDATE > 20991231
               COMPUTE WS-MOD7 = FUNCTION MOD (WS-O, 7)
               MOVE 0 TO WS-DEC
               IF WS-B-SAT = 1 AND WS-MOD7 = 6
                   MOVE 1 TO WS-DEC
               END-IF
               IF WS-B-SUN = 1 AND WS-MOD7 = 0
                   MOVE 1 TO WS-DEC
               END-IF
               IF WS-B-YE = 1
                  AND ((WS-DM = 12 AND WS-DD >= 29)
                       OR (WS-DM = 1 AND WS-DD <= 3))
                   MOVE 1 TO WS-DEC
               END-IF
               IF WS-B-BANK = 1
                  AND ((WS-DM = 12 AND WS-DD = 31)
                       OR (WS-DM = 1 AND WS-DD <= 3))
                   MOVE 1 TO WS-DEC
               END-IF
               IF WS-DEC = 0
                   CALL 'UFISHOLI' USING WS-DDATE WS-HF WS-RC2
                   IF WS-HF = 1
                       SUBTRACT 1 FROM WS-CNT
                   END-IF
               END-IF
      *        翌日へ
               ADD 1 TO WS-O
               CALL 'UFDIM' USING WS-DY WS-DM WS-DIM WS-RC2
               IF WS-DD >= WS-DIM
                   MOVE 1 TO WS-DD
                   IF WS-DM = 12
                       MOVE 1 TO WS-DM
                       ADD 1 TO WS-DY
                   ELSE
                       ADD 1 TO WS-DM
                   END-IF
               ELSE
                   ADD 1 TO WS-DD
               END-IF
               COMPUTE WS-DDATE = WS-DY * 10000 + WS-DM * 100 + WS-DD
           END-PERFORM.

      *    会社独自の休み WS-DDATE（開始~終了の中）。休みで決まっていない
      *    営業日で、祝日でもなければ数から引く
       EXTRA-DAY.
           DIVIDE WS-DDATE BY 10000 GIVING WS-DY REMAINDER WS-T
           DIVIDE WS-T BY 100 GIVING WS-DM REMAINDER WS-DD
           CALL 'UFDCORD' USING WS-DDATE WS-O WS-RC2
           COMPUTE WS-MOD7 = FUNCTION MOD (WS-O, 7)
           MOVE 0 TO WS-DEC
           IF WS-B-SAT = 1 AND WS-MOD7 = 6
               MOVE 1 TO WS-DEC
           END-IF
           IF WS-B-SUN = 1 AND WS-MOD7 = 0
               MOVE 1 TO WS-DEC
           END-IF
           IF WS-B-YE = 1
              AND ((WS-DM = 12 AND WS-DD >= 29)
                   OR (WS-DM = 1 AND WS-DD <= 3))
               MOVE 1 TO WS-DEC
           END-IF
           IF WS-B-BANK = 1
              AND ((WS-DM = 12 AND WS-DD = 31)
                   OR (WS-DM = 1 AND WS-DD <= 3))
               MOVE 1 TO WS-DEC
           END-IF
           IF WS-DEC = 0 AND WS-B-HOL = 1
              AND WS-DY >= 1955 AND WS-DY <= 2099
               CALL 'UFISHOLI' USING WS-DDATE WS-HF WS-RC2
               IF WS-HF = 1
                   MOVE 1 TO WS-DEC
               END-IF
           END-IF
           IF WS-DEC = 0
               SUBTRACT 1 FROM WS-CNT
           END-IF.
