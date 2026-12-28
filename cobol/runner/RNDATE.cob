      *****************************************************************
      * RNDATE  日付モジュールの実行役（dates.*）
      *   和暦・祝日・営業日・年齢。日付モジュールのサブプログラムは
      *   元号や祝日名を UTF-8 で扱うので、境界で CP932 と変換する
      *   （RNU8TBL.cpy）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNDATE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFCAL.
       COPY RNU8TBL.
       01  WS-IDS-V.
           05  FILLER  PIC X(64) VALUE "dates.wareki.format".
           05  FILLER  PIC X(64) VALUE "dates.wareki.parse".
           05  FILLER  PIC X(64) VALUE "dates.holidays.name_of".
           05  FILLER  PIC X(64) VALUE "dates.holidays.is_holiday".
           05  FILLER  PIC X(64)
               VALUE "dates.business_calendar.is_business_day".
           05  FILLER  PIC X(64)
               VALUE "dates.business_calendar.add_business_days".
           05  FILLER  PIC X(64) VALUE "dates.business_calendar.adjust".
           05  FILLER  PIC X(64)
               VALUE "dates.business_calendar.count_business_days".
           05  FILLER  PIC X(64)
               VALUE "dates.business_calendar.payment_date".
           05  FILLER  PIC X(64)
             VALUE "dates.business_calendar.nth_business_day_of_month".
           05  FILLER  PIC X(64) VALUE "dates.ages.age".
           05  FILLER  PIC X(64) VALUE "dates.ages.school_entry_year".
       01  WS-IDS REDEFINES WS-IDS-V.
           05  WS-ID           PIC X(64) OCCURS 12 TIMES.
       01  WS-I                PIC 9(4).
       01  WS-RC               PIC S9(4).
       01  WS-V                PIC S9(18).
       01  WS-DATE             PIC 9(8).
       01  WS-DATE2            PIC 9(8).
       01  WS-OUTD             PIC 9(8).
       01  WS-FLAG             PIC 9.
       01  WS-STYLE            PIC 9.
       01  WS-MODE             PIC 9.
       01  WS-N9               PIC S9(9).
       01  WS-CLOSE            PIC S9(4).
       01  WS-MON              PIC S9(4).
       01  WS-PAYD             PIC S9(4).
       01  WS-YEAR4            PIC 9(4).
       01  WS-MONTH2           PIC 9(2).
       01  WS-NTH              PIC S9(4).
       01  WS-AGE              PIC S9(4).
       01  WS-SYEAR            PIC 9(5).
       01  WS-TXT32            PIC X(32).
       01  WS-NAME40           PIC X(40).
       01  WS-BUF              PIC X(4096).
       01  WS-BLEN             PIC S9(9).
       01  WS-U128             PIC X(128).
       01  WS-SB               PIC X(512).
       01  WS-SBL              PIC S9(9).
       01  WS-UL               PIC 9(4).
       01  WS-J                PIC 9(4).
       01  WS-P                PIC 9(4).
       01  WS-C                PIC X.
       01  WS-FND              PIC 9.
       01  WS-K                PIC X.
       01  WS-SPEC10           PIC X(3) VALUE "S10".
       01  WS-V2               PIC S9(18).
       01  WS-V3               PIC S9(18).
       01  WS-V4               PIC S9(18).
       01  WS-V5               PIC S9(18).
       01  WS-SPEC15           PIC X(3) VALUE "S15".
       01  WS-SPEC09           PIC X(3) VALUE "S09".
       01  WS-SPEC04           PIC X(3) VALUE "S04".
       01  WS-SPEC02           PIC X(3) VALUE "U02".
       01  WS-SPEC04U          PIC X(3) VALUE "U04".
       01  WS-SPEC01           PIC X(3) VALUE "U01".
       01  WS-MODE-S           PIC X VALUE "S".
       01  WS-SIZE4096         PIC X(4) VALUE "4096".
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           IF RN-OP = "L"
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
                   CALL 'RNLID' USING RN-CTX WS-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "Y" TO RN-FOUND
           EVALUATE RN-FN
           WHEN "dates.wareki.format"
               PERFORM F-WAREKI-FORMAT
           WHEN "dates.wareki.parse"
               PERFORM F-WAREKI-PARSE
           WHEN "dates.holidays.name_of"
               PERFORM F-HOL-NAME
           WHEN "dates.holidays.is_holiday"
               PERFORM F-HOL-IS
           WHEN "dates.business_calendar.is_business_day"
               PERFORM F-BD-IS
           WHEN "dates.business_calendar.add_business_days"
               PERFORM F-BD-ADD
           WHEN "dates.business_calendar.adjust"
               PERFORM F-BD-ADJUST
           WHEN "dates.business_calendar.count_business_days"
               PERFORM F-BD-COUNT
           WHEN "dates.business_calendar.payment_date"
               PERFORM F-BD-PAYMENT
           WHEN "dates.business_calendar.nth_business_day_of_month"
               PERFORM F-BD-NTH
           WHEN "dates.ages.age"
               PERFORM F-AGE
           WHEN "dates.ages.school_entry_year"
               PERFORM F-SCHOOL
           WHEN OTHER
               MOVE "N" TO RN-FOUND
           END-EVALUATE
           GOBACK.

       F-WAREKI-FORMAT.
           CALL 'RNARGC' USING RN-CTX "20"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC10
           IF RN-RES = 0 AND (WS-V < 0 OR WS-V > 3)
               MOVE "I" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
               CALL 'RNWHY' USING RN-CTX "HK-COM-0001     "
           END-IF
           IF RN-RES = 0
               MOVE WS-V TO WS-STYLE
               CALL 'UFWARFMT' USING WS-DATE WS-STYLE WS-TXT32 WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               MOVE WS-TXT32 TO WS-NAME40
               PERFORM U8-TO-SJIS
               CALL 'RNOSTR' USING RN-CTX WS-SB WS-SBL
           END-IF.

       F-WAREKI-PARSE.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-BUF WS-BLEN WS-SIZE4096
           IF RN-RES = 0
               PERFORM SJIS-TO-U8
           END-IF
           IF RN-RES = 0
               CALL 'UFWARPRS' USING WS-U128 WS-OUTD WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNODAT' USING RN-CTX WS-OUTD
           END-IF.

       F-HOL-NAME.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           IF RN-RES = 0
               CALL 'UFHOLNAM' USING WS-DATE WS-NAME40 WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               IF WS-NAME40 = SPACES
                   CALL 'RNONUL' USING RN-CTX
               ELSE
                   PERFORM U8-TO-SJIS
                   CALL 'RNOSTR' USING RN-CTX WS-SB WS-SBL
               END-IF
           END-IF.

       F-HOL-IS.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           IF RN-RES = 0
               CALL 'UFISHOLI' USING WS-DATE WS-FLAG WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNOBOL' USING RN-CTX WS-FLAG
           END-IF.

       F-BD-IS.
           CALL 'RNARGC' USING RN-CTX "30"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNACAL' USING RN-CTX "2" "3" UF-CAL
           IF RN-RES = 0
               CALL 'UFBDAY' USING UF-CAL WS-DATE WS-FLAG WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNOBOL' USING RN-CTX WS-FLAG
           END-IF.

       F-BD-ADD.
           CALL 'RNARGC' USING RN-CTX "40"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC10
           CALL 'RNACAL' USING RN-CTX "3" "4" UF-CAL
      *    9 桁に入らない n は、数え終わる前に範囲外か休み続きで終わるので丸める
           IF WS-V > 999999999
               MOVE 999999999 TO WS-V
           END-IF
           IF WS-V < -999999999
               MOVE -999999999 TO WS-V
           END-IF
           IF RN-RES = 0
               MOVE WS-V TO WS-N9
               CALL 'UFBDADD' USING UF-CAL WS-DATE WS-N9 WS-OUTD WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNODAT' USING RN-CTX WS-OUTD
           END-IF.

       F-BD-ADJUST.
           CALL 'RNARGC' USING RN-CTX "40"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC10
           CALL 'RNACAL' USING RN-CTX "3" "4" UF-CAL
           IF RN-RES = 0 AND (WS-V < 0 OR WS-V > 4)
               MOVE "I" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
               CALL 'RNWHY' USING RN-CTX "HK-COM-0001     "
           END-IF
           IF RN-RES = 0
               MOVE WS-V TO WS-MODE
               CALL 'UFBDADJ' USING UF-CAL WS-DATE WS-MODE WS-OUTD
                                    WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNODAT' USING RN-CTX WS-OUTD
           END-IF.

       F-BD-COUNT.
           CALL 'RNARGC' USING RN-CTX "40"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNADAT' USING RN-CTX "2" WS-DATE2
           CALL 'RNACAL' USING RN-CTX "3" "4" UF-CAL
           IF RN-RES = 0
               CALL 'UFBDCNT' USING UF-CAL WS-DATE WS-DATE2 WS-N9
                                    WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               MOVE WS-N9 TO WS-V
               CALL 'RNOINT' USING RN-CTX WS-V
           END-IF.

       F-BD-PAYMENT.
           CALL 'RNARGC' USING RN-CTX "70"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC10
           MOVE WS-V TO WS-V2
           CALL 'RNAINT' USING RN-CTX "3" WS-V WS-SPEC10
           MOVE WS-V TO WS-V3
           CALL 'RNAINT' USING RN-CTX "4" WS-V WS-SPEC10
           MOVE WS-V TO WS-V4
           CALL 'RNAINT' USING RN-CTX "5" WS-V WS-SPEC10
           MOVE WS-V TO WS-V5
           CALL 'RNACAL' USING RN-CTX "6" "7" UF-CAL
      *    列挙の番号が先（寄せ方は 0~4）
           IF RN-RES = 0 AND (WS-V5 < 0 OR WS-V5 > 4)
               MOVE "I" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
               CALL 'RNWHY' USING RN-CTX "HK-COM-0001     "
           END-IF
      *    4 桁に入らない締め日・月数・支払日は、結果が同じ（9999 以上は
      *    月末・120 超は !INVALID・負は !INVALID）になる値に丸める
           IF WS-V2 > 9999
               MOVE 9999 TO WS-V2
           END-IF
           IF WS-V2 < -9999
               MOVE -9999 TO WS-V2
           END-IF
           IF WS-V3 > 9999
               MOVE 9999 TO WS-V3
           END-IF
           IF WS-V3 < -9999
               MOVE -9999 TO WS-V3
           END-IF
           IF WS-V4 > 9999
               MOVE 9999 TO WS-V4
           END-IF
           IF WS-V4 < -9999
               MOVE -9999 TO WS-V4
           END-IF
           IF RN-RES = 0
               MOVE WS-V2 TO WS-CLOSE
               MOVE WS-V3 TO WS-MON
               MOVE WS-V4 TO WS-PAYD
               MOVE WS-V5 TO WS-MODE
               CALL 'UFPAYDT' USING UF-CAL WS-DATE WS-CLOSE WS-MON
                                    WS-PAYD WS-MODE WS-OUTD WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNODAT' USING RN-CTX WS-OUTD
           END-IF.

       F-BD-NTH.
           CALL 'RNARGC' USING RN-CTX "50"
           CALL 'RNAINT' USING RN-CTX "1" WS-V2 WS-SPEC10
           CALL 'RNAINT' USING RN-CTX "2" WS-V3 WS-SPEC10
           CALL 'RNAINT' USING RN-CTX "3" WS-V4 WS-SPEC10
           CALL 'RNACAL' USING RN-CTX "4" "5" UF-CAL
      *    n=0・月の誤りの !INVALID が先、次に年が 1~9999 の外の !RANGE
           IF RN-RES = 0
               IF WS-V4 = 0 OR WS-V3 < 1 OR WS-V3 > 12
                   MOVE "I" TO WS-K
                   CALL 'RNFAIL' USING RN-CTX WS-K
                   CALL 'RNWHY' USING RN-CTX "HK-DATE-0010    "
               ELSE
                   IF WS-V2 < 1 OR WS-V2 > 9999
                       MOVE "R" TO WS-K
                       CALL 'RNFAIL' USING RN-CTX WS-K
                       CALL 'RNWHY' USING RN-CTX "HK-DATE-0011    "
                   END-IF
               END-IF
           END-IF
           IF WS-V4 > 9999
               MOVE 9999 TO WS-V4
           END-IF
           IF WS-V4 < -9999
               MOVE -9999 TO WS-V4
           END-IF
           IF RN-RES = 0
               MOVE WS-V2 TO WS-YEAR4
               MOVE WS-V3 TO WS-MONTH2
               MOVE WS-V4 TO WS-NTH
               CALL 'UFBDNTH' USING UF-CAL WS-YEAR4 WS-MONTH2 WS-NTH
                                    WS-OUTD WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               CALL 'RNODAT' USING RN-CTX WS-OUTD
           END-IF.

       F-AGE.
           CALL 'RNARGC' USING RN-CTX "20"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           CALL 'RNADAT' USING RN-CTX "2" WS-DATE2
           IF RN-RES = 0
               CALL 'UFAGE' USING WS-DATE WS-DATE2 WS-AGE WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               MOVE WS-AGE TO WS-V
               CALL 'RNOINT' USING RN-CTX WS-V
           END-IF.

       F-SCHOOL.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNADAT' USING RN-CTX "1" WS-DATE
           IF RN-RES = 0
               CALL 'UFSCHENT' USING WS-DATE WS-SYEAR WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF
           IF RN-RES = 0
               MOVE WS-SYEAR TO WS-V
               CALL 'RNOINT' USING RN-CTX WS-V
           END-IF.

      *    WS-NAME40（UTF-8・後ろは空白）→ WS-SB・WS-SBL（CP932）
       U8-TO-SJIS.
           MOVE 40 TO WS-UL
           PERFORM UNTIL WS-UL = 0 OR WS-NAME40 (WS-UL:1) NOT = SPACE
               SUBTRACT 1 FROM WS-UL
           END-PERFORM
           MOVE 0 TO WS-SBL
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-P > WS-UL
               IF WS-NAME40 (WS-P:1) < X"80"
                   ADD 1 TO WS-SBL
                   MOVE WS-NAME40 (WS-P:1) TO WS-SB (WS-SBL:1)
                   ADD 1 TO WS-P
               ELSE
                   MOVE 0 TO WS-FND
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > RN-CVT-N OR WS-FND = 1
                       IF WS-P + 2 <= WS-UL
                          AND RN-CV-U (WS-J) = WS-NAME40 (WS-P:3)
                           MOVE 1 TO WS-FND
                           ADD 1 TO WS-SBL
                           MOVE RN-CV-S (WS-J) (1:1)
                               TO WS-SB (WS-SBL:1)
                           ADD 1 TO WS-SBL
                           MOVE RN-CV-S (WS-J) (2:1)
                               TO WS-SB (WS-SBL:1)
                       END-IF
                   END-PERFORM
                   IF WS-FND = 0
                       MOVE "X" TO WS-K
                       CALL 'RNFAIL' USING RN-CTX WS-K
                       MOVE WS-UL TO WS-P
                   END-IF
                   ADD 3 TO WS-P
               END-IF
           END-PERFORM.

      *    WS-BUF（CP932・長さ WS-BLEN）→ WS-U128（UTF-8・空白埋め）
       SJIS-TO-U8.
           MOVE SPACES TO WS-U128
           MOVE 0 TO WS-UL
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-P > WS-BLEN OR RN-RES NOT = 0
               MOVE WS-BUF (WS-P:1) TO WS-C
               IF (WS-C >= X"81" AND WS-C <= X"9F")
                  OR (WS-C >= X"E0" AND WS-C <= X"FC")
                   MOVE 0 TO WS-FND
                   IF WS-P < WS-BLEN
                       PERFORM VARYING WS-J FROM 1 BY 1
                               UNTIL WS-J > RN-CVT-N OR WS-FND = 1
                           IF RN-CV-S (WS-J) = WS-BUF (WS-P:2)
                               MOVE 1 TO WS-FND
                               IF WS-UL + 3 > 128
                                   MOVE "U" TO WS-K
                                   CALL 'RNFAIL' USING RN-CTX WS-K
                               ELSE
                                   MOVE RN-CV-U (WS-J)
                                       TO WS-U128 (WS-UL + 1:3)
                                   ADD 3 TO WS-UL
                               END-IF
                           END-IF
                       END-PERFORM
                   END-IF
                   IF WS-FND = 0
                       PERFORM PUT-QUESTION
                   END-IF
                   ADD 2 TO WS-P
               ELSE
                   IF WS-C < X"80"
                       IF WS-UL + 1 > 128
                           MOVE "U" TO WS-K
                           CALL 'RNFAIL' USING RN-CTX WS-K
                       ELSE
                           ADD 1 TO WS-UL
                           MOVE WS-C TO WS-U128 (WS-UL:1)
                       END-IF
                   ELSE
                       PERFORM PUT-QUESTION
                   END-IF
                   ADD 1 TO WS-P
               END-IF
           END-PERFORM.

      *    表にない文字は「?」にする（和暦として読めない文字）
       PUT-QUESTION.
           IF WS-UL + 1 > 128
               MOVE "U" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
           ELSE
               ADD 1 TO WS-UL
               MOVE "?" TO WS-U128 (WS-UL:1)
           END-IF.
       END PROGRAM RNDATE.

      *---------------------------------------------------------------
      * RNACAL  営業日カレンダー UF-CAL を作る（flags と closed_days）
      *   UF-CAL（copy/UFCAL.cpy）は日付モジュールのものなので、ここに置く
      *   flags は 32 ビットの並びとして受け、定義の無いビット
      *   （負の数の上位ビットを含む）は無視する（下位 5 ビットだけ使う）。
      *   closed_days は date の list。要素は左から 1 つずつ
      *   形（!PROTOCOL）→ 存在（!INVALID）の順に確かめる。
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNACAL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-V                PIC S9(18).
       01  WS-SPEC             PIC X(3) VALUE "S10".
       01  WS-P                PIC 9(6).
       01  WS-E                PIC 9(6).
       01  WS-Q                PIC 9(6).
       01  WS-K                PIC X.
       01  WS-D                PIC 9(8).
       01  WS-BS               PIC 9.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-FIDX             PIC X.
       01  LK-CIDX             PIC X.
       COPY UFCAL.
       PROCEDURE DIVISION USING RN-CTX LK-FIDX LK-CIDX UF-CAL.
       MAIN-PARA.
           MOVE 0 TO UF-CAL-FLAGS
           MOVE 0 TO UF-CAL-NEXTRA
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           CALL 'RNAINT' USING RN-CTX LK-FIDX WS-V WS-SPEC
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           COMPUTE UF-CAL-FLAGS = FUNCTION MOD (WS-V, 32)
           MOVE LK-CIDX TO WS-X
           IF WS-X > RN-NARGS
               GOBACK
           END-IF
           IF RN-ALEN (WS-X) = 0
               GOBACK
           END-IF
           MOVE RN-AOFF (WS-X) TO WS-P
           COMPUTE WS-E = WS-P + RN-ALEN (WS-X)
      *    WS-E は最後の次の位置。要素は | 区切り（\ の次の 1 文字は
      *    区切りに見ない）。要素はどれも 10 バイトの日付
           PERFORM UNTIL WS-P > WS-E OR RN-RES NOT = 0
               MOVE WS-P TO WS-Q
               MOVE 0 TO WS-BS
               PERFORM UNTIL WS-Q >= WS-E
                   IF RN-LINE (WS-Q:1) = "|"
                       EXIT PERFORM
                   END-IF
                   IF RN-LINE (WS-Q:1) = "\"
                       MOVE 1 TO WS-BS
                       ADD 1 TO WS-Q
                   END-IF
                   ADD 1 TO WS-Q
               END-PERFORM
               IF WS-Q > WS-E
                   MOVE WS-E TO WS-Q
               END-IF
               IF WS-Q - WS-P NOT = 10 OR WS-BS = 1
                   MOVE "P" TO WS-K
                   CALL 'RNFAIL' USING RN-CTX WS-K
               ELSE
                   CALL 'RNPDAT' USING RN-CTX RN-LINE (WS-P:10) WS-D
                   IF RN-RES = 0
                       IF UF-CAL-NEXTRA >= 366
                           MOVE "U" TO WS-K
                           CALL 'RNFAIL' USING RN-CTX WS-K
                       ELSE
                           ADD 1 TO UF-CAL-NEXTRA
                           MOVE WS-D TO UF-CAL-EXTRA (UF-CAL-NEXTRA)
                       END-IF
                   END-IF
               END-IF
               COMPUTE WS-P = WS-Q + 1
           END-PERFORM
           GOBACK.
       END PROGRAM RNACAL.
