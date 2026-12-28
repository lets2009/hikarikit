      *****************************************************************
      * UFDCALC  日付の計算（dates_calc）。曜日・足し引き・差・月と年・
      *          週・年度と四半期・期間・検査・元号・干支・学年
      *   CALL 'UFDCALC' USING UF-DCP    （COPY UFDCPRM）
      *   DCP-FN に関数の番号を入れる（結果は DCP-RI・DCP-RD・DCP-RS・
      *   DCP-RF・DCP-LD・DCP-ROW。誤りは DCP-RC。UFDCPRM.cpy を見る）。
      *
      *   番号 関数                  引数                 結果
      *     1 weekday                D1 I1(style)         RI1
      *     2 weekday_name           D1 I1(style)         RS
      *     3 is_weekend             D1                   RF
      *     4 next_weekday           D1 I1(曜日) I2(含む)  RD
      *     5 prev_weekday           同上                  RD
      *     6 nth_weekday            I1(年) I2(月) I3(n) I4(曜日)  RD
      *     7 add_days               D1 I1                RD
      *     8 add_weeks              D1 I1                RD
      *     9 add_months             D1 I1 I2(月末の扱い)   RD
      *    10 add_years              D1 I1 I2(2/29)        RD
      *    11 add_ymd                D1 I1(年) I2(月) I3(日) I4(扱い) RD
      *    12 diff_days  13 diff_weeks  14 diff_months
      *    15 diff_years            D1 D2                RI1
      *    16 diff_ymd              D1 D2                RI1~RI3
      *    17 first_of_month  18 end_of_month  D1        RD
      *    19 days_in_month         I1(年) I2(月)         RI1
      *    20 is_leap_year          I1                   RF
      *    21 day_of_year           D1                   RI1
      *    22 add_year_month        S1(年月) I1           RS
      *    23 diff_year_month       S1 S2                RI1
      *    24 list_year_months      S1 S2                RN・C1
      *    25 week_start  26 week_end   D1 I1(始まり)     RD
      *    27 iso_week  28 iso_week_year  D1             RI1
      *    29 week_of_month         D1 I1                RI1
      *    30 fiscal_year           D1 I1(始まりの月)     RI1
      *    31 fiscal_year_start  32 fiscal_year_end  I1 I2  RD
      *    33 fiscal_quarter  36 fiscal_half  D1 I1      RI1
      *    34 quarter_start  35 quarter_end  D1 I1       RD
      *    37 overlaps              D1 D2 D3 D4          RF
      *    38 overlap_days          D1 D2 D3 D4          RI1
      *    39 list_days             D1 D2 I1(曜日の和)    RN・LD
      *    40 is_valid_date         S1                   RF
      *    41 era_of  D1 → RS    42 era_year  D1 → RI1
      *    43 eras  → RN・C1~C4
      *    44 to_seireki            S1(元号) I1(年)       RI1
      *    45 eto_of_year           I1                   RS
      *    46 eto_of_day            D1                   RS
      *    47 school_grade          D1(生年月日) D2(基準日) RI1
      *    48 year_from_code        S1(GYY) I1(rule)      RI1
      *    49 from_code             S1(GYYMMDD) I1(rule)  RD
      *    50 to_code               D1 I1(rule)           RS
      *    51 format_with_rule      D1 I1(style) I2(rule) RS
      *    52 code_to_ymd           S1(GYYMMDD) I1(rule)  RS(8)
      *    53 ymd_to_code           S1(YYYYMMDD) I1(rule) RS(7)
      *   元号の番号は 1 明治~5 令和。rule は 0 法律どおり・1 年度で切り替え。
      *   日付は 0001-01-01~9999-12-31（外は -1）。存在しない日は -2。
      *   列挙の番号の誤りは -2。文字は CP932。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001 HK-CALC-0003 HK-CALC-0005 HK-CALC-0006
      *       HK-CALC-0007 HK-CALC-0004 HK-CALC-0008 HK-CALC-0010 HK-CALC-0011
      *       HK-CALC-0012 HK-DATE-0007 HK-COM-0002 HK-CALC-0002 HK-DATE-0004
      *       HK-CALC-0014
      *   rc -1 : HK-DATE-0011 HK-DATE-0002 HK-CALC-0009 HK-DATE-0003
      *   rc -4 : HK-CALC-0013
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDCALC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-SAVE-ERR         PIC X(16).
       COPY UFDCKJ.
       01  WS-N1               PIC S9(9).
       01  WS-N2               PIC S9(9).
       01  WS-N3               PIC S9(9).
       01  WS-N4               PIC S9(9).
       01  WS-NN               PIC S9(9).
       01  WS-RES              PIC S9(9).
       01  WS-A                PIC S9(18).
       01  WS-B                PIC S9(18).
       01  WS-T                PIC S9(18).
       01  WS-K                PIC S9(18).
       01  WS-DAYS             PIC S9(18).
       01  WS-Q                PIC S9(18).
       01  WS-MODE             PIC S9(18).
       01  WS-WD               PIC S9(4).
       01  WS-WD2              PIC S9(4).
       01  WS-OFF              PIC S9(4).
       01  WS-DELTA            PIC S9(4).
       01  WS-FY               PIC S9(9).
       01  WS-FM               PIC S9(4).
       01  WS-FD               PIC S9(4).
       01  WS-Y                PIC S9(9).
       01  WS-M                PIC S9(4).
       01  WS-D                PIC S9(4).
       01  WS-Y2               PIC S9(9).
       01  WS-M2               PIC S9(4).
       01  WS-D2               PIC S9(4).
       01  WS-DM               PIC S9(4).
       01  WS-DM2              PIC S9(4).
       01  WS-P1               PIC 9(8).
       01  WS-PY               PIC 9(4).
       01  WS-PM               PIC 9(2).
       01  WS-PD               PIC 9(2).
       01  WS-YA               PIC S9(9).
       01  WS-MA               PIC S9(4).
       01  WS-YB               PIC S9(9).
       01  WS-MB               PIC S9(4).
       01  WS-RC               PIC S9(4).
       01  WS-I                PIC 9(6).
       01  WS-J                PIC 9(6).
       01  WS-SM               PIC S9(4).
       01  WS-KQ               PIC S9(4).
       01  WS-FMT-Y            PIC 9(4).
       01  WS-FMT-M            PIC 9(2).
       01  WS-FMT-D            PIC 9(2).
       01  WS-DT               PIC 9(8).
       01  WS-CODE             PIC 9(5).
       01  WS-LEAP             PIC 9.
       01  WS-SIGN             PIC S9(1).
       01  WS-CNT              PIC S9(9).
       01  WS-A-ORD            PIC S9(9).
       01  WS-B-ORD            PIC S9(9).
       01  WS-A-NN             PIC S9(9).
       01  WS-OK               PIC 9.
       01  WS-TOK              PIC X(8).
       01  WS-TOKL             PIC 9(2).
       01  WS-B1               PIC 9(3).
       01  WS-LEAD             PIC 9(3).
       01  WS-TRAIL            PIC 9(3).
       01  WS-EY               PIC S9(9).
       01  WS-ERA-IDX          PIC 9.
       01  WS-G                PIC 9.
       01  WS-GI               PIC 9.
       01  WS-YY               PIC 9(2).
       01  WS-RULE             PIC 9.
       01  WS-W                PIC 9.
       01  WS-FIRST            PIC S9(9).
       01  WS-LAST             PIC S9(9).
       01  WS-HASLAST          PIC 9.
       01  WS-GY               PIC S9(9).
       01  WS-FFY              PIC S9(9).
       01  WS-SAVN             PIC S9(9).
       01  WS-STYLE            PIC 9.
       01  WS-PN               PIC S9(9).
       01  WS-PADF             PIC 9.
       01  WS-DG               PIC 9.
       01  WS-DGX REDEFINES WS-DG PIC X.
       01  WS-PR               PIC 9.
       01  WS-ERA-T.
           05  FILLER          PIC S9(9) VALUE 681932.
           05  FILLER          PIC S9(9) VALUE 698189.
           05  FILLER          PIC S9(9) VALUE 703450.
           05  FILLER          PIC S9(9) VALUE 726110.
           05  FILLER          PIC S9(9) VALUE 737180.
       01  WS-ERA-START REDEFINES WS-ERA-T.
           05  WS-ERA-S        PIC S9(9) OCCURS 5 TIMES.
       01  WS-ERA-E.
           05  FILLER          PIC S9(9) VALUE 698188.
           05  FILLER          PIC S9(9) VALUE 703449.
           05  FILLER          PIC S9(9) VALUE 726109.
           05  FILLER          PIC S9(9) VALUE 737179.
           05  FILLER          PIC S9(9) VALUE 0.
       01  WS-ERA-END REDEFINES WS-ERA-E.
           05  WS-ERA-L        PIC S9(9) OCCURS 5 TIMES.
       01  WS-ERA-LET          PIC X(5) VALUE "MTSHR".
       01  WS-ERA-SY.
           05  FILLER          PIC 9(4) VALUE 1868.
           05  FILLER          PIC 9(4) VALUE 1912.
           05  FILLER          PIC 9(4) VALUE 1926.
           05  FILLER          PIC 9(4) VALUE 1989.
           05  FILLER          PIC 9(4) VALUE 2019.
       01  WS-ERA-SYT REDEFINES WS-ERA-SY.
           05  WS-ERA-SYR      PIC 9(4) OCCURS 5 TIMES.
       01  WS-ERA-EY.
           05  FILLER          PIC 9(4) VALUE 1912.
           05  FILLER          PIC 9(4) VALUE 1926.
           05  FILLER          PIC 9(4) VALUE 1989.
           05  FILLER          PIC 9(4) VALUE 2019.
           05  FILLER          PIC 9(4) VALUE 0.
       01  WS-ERA-EYT REDEFINES WS-ERA-EY.
           05  WS-ERA-EYR      PIC 9(4) OCCURS 5 TIMES.
       01  WS-LETTER           PIC X.
       01  WS-WDE-V.
           05  FILLER          PIC X(3) VALUE "Mon".
           05  FILLER          PIC X(3) VALUE "Tue".
           05  FILLER          PIC X(3) VALUE "Wed".
           05  FILLER          PIC X(3) VALUE "Thu".
           05  FILLER          PIC X(3) VALUE "Fri".
           05  FILLER          PIC X(3) VALUE "Sat".
           05  FILLER          PIC X(3) VALUE "Sun".
       01  WS-WDE3 REDEFINES WS-WDE-V.
           05  WS-WDE3-E       PIC X(3) OCCURS 7 TIMES.
       01  WS-WDL-V.
           05  FILLER          PIC X(9) VALUE "Monday".
           05  FILLER          PIC X(9) VALUE "Tuesday".
           05  FILLER          PIC X(9) VALUE "Wednesday".
           05  FILLER          PIC X(9) VALUE "Thursday".
           05  FILLER          PIC X(9) VALUE "Friday".
           05  FILLER          PIC X(9) VALUE "Saturday".
           05  FILLER          PIC X(9) VALUE "Sunday".
       01  WS-WDL REDEFINES WS-WDL-V.
           05  WS-WDL-E        PIC X(9) OCCURS 7 TIMES.
       01  WS-WDLL-V.
           05  FILLER          PIC 9 VALUE 6.
           05  FILLER          PIC 9 VALUE 7.
           05  FILLER          PIC 9 VALUE 9.
           05  FILLER          PIC 9 VALUE 8.
           05  FILLER          PIC 9 VALUE 6.
           05  FILLER          PIC 9 VALUE 8.
           05  FILLER          PIC 9 VALUE 6.
       01  WS-WDLL REDEFINES WS-WDLL-V.
           05  WS-WDLL-E       PIC 9 OCCURS 7 TIMES.
       LINKAGE SECTION.
       COPY UFDCPRM.
       PROCEDURE DIVISION USING UF-DCP.
       MAIN-PARA.
           MOVE 0 TO DCP-RC
           MOVE 0 TO DCP-RF
           MOVE 0 TO DCP-RN
           MOVE 0 TO DCP-RD
           MOVE 0 TO DCP-RSL
           MOVE SPACES TO DCP-RS
           GO TO F-01 F-02 F-03 F-04 F-05 F-06 F-07 F-08 F-09 F-10
                 F-11 F-12 F-13 F-14 F-15 F-16 F-17 F-18 F-19 F-20
                 F-21 F-22 F-23 F-24 F-25 F-26 F-27 F-28 F-29 F-30
                 F-31 F-32 F-33 F-34 F-35 F-36 F-37 F-38 F-39 F-40
                 F-41 F-42 F-43 F-44 F-45 F-46 F-47 F-48 F-49 F-50 F-51
                 F-52 F-53
                 DEPENDING ON DCP-FN
           MOVE -9 TO DCP-RC
           GOBACK.

      *---------------------------------------------------------------
      * 曜日
      *---------------------------------------------------------------
       F-01.
           PERFORM P-ORD1
           PERFORM P-WD1
           IF DCP-I (1) = 0
               MOVE WS-WD TO DCP-RI (1)
           ELSE
               IF DCP-I (1) = 1
                   COMPUTE DCP-RI (1) = FUNCTION MOD (WS-WD, 7)
               ELSE
                   MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
               END-IF
           END-IF
           GOBACK.

       F-02.
           PERFORM P-ORD1
           PERFORM P-WD1
           EVALUATE DCP-I (1)
           WHEN 0
               MOVE KJ-WDK-C (WS-WD) TO WS-CODE
               PERFORM P-PUTCODE
           WHEN 1
               MOVE KJ-WDK-C (WS-WD) TO WS-CODE
               PERFORM P-PUTCODE
               MOVE KS-YOBI TO DCP-RS (DCP-RSL + 1:KS-YOBI-L)
               ADD KS-YOBI-L TO DCP-RSL
           WHEN 2
               MOVE WS-WDE3-E (WS-WD) TO DCP-RS (1:3)
               MOVE 3 TO DCP-RSL
           WHEN 3
               MOVE WS-WDL-E (WS-WD) TO DCP-RS (1:9)
               MOVE WS-WDLL-E (WS-WD) TO DCP-RSL
           WHEN OTHER
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
           END-EVALUATE
           GOBACK.

       F-03.
           PERFORM P-ORD1
           PERFORM P-WD1
           IF WS-WD >= 6
               MOVE 1 TO DCP-RF
           END-IF
           GOBACK.

       F-04.
           PERFORM P-ORD1
           IF DCP-I (1) < 1 OR DCP-I (1) > 7
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-WD1
           COMPUTE WS-DELTA = FUNCTION MOD (DCP-I (1) - WS-WD, 7)
           IF WS-DELTA = 0 AND DCP-I (2) = 0
               MOVE 7 TO WS-DELTA
           END-IF
           COMPUTE WS-NN = WS-N1 + WS-DELTA
           PERFORM P-OUTORD
           GOBACK.

       F-05.
           PERFORM P-ORD1
           IF DCP-I (1) < 1 OR DCP-I (1) > 7
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-WD1
           COMPUTE WS-DELTA = FUNCTION MOD (WS-WD - DCP-I (1), 7)
           IF WS-DELTA = 0 AND DCP-I (2) = 0
               MOVE 7 TO WS-DELTA
           END-IF
           COMPUTE WS-NN = WS-N1 - WS-DELTA
           PERFORM P-OUTORD
           GOBACK.

       F-06.
           IF DCP-I (2) < 1 OR DCP-I (2) > 12
               MOVE "HK-CALC-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF DCP-I (4) < 1 OR DCP-I (4) > 7 OR DCP-I (3) = 0
              OR DCP-I (3) > 5 OR DCP-I (3) < -5
               MOVE "HK-CALC-0005" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF DCP-I (1) < 1 OR DCP-I (1) > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-Y
           MOVE DCP-I (2) TO WS-M
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           MOVE WS-NN TO WS-N1
           PERFORM P-DIM
           COMPUTE WS-WD = FUNCTION MOD (WS-N1 - 1, 7) + 1
           IF DCP-I (3) > 0
               COMPUTE WS-A = 1 + FUNCTION MOD (DCP-I (4) - WS-WD, 7)
                   + 7 * (DCP-I (3) - 1)
           ELSE
               COMPUTE WS-WD2 = FUNCTION MOD (WS-N1 + WS-DM - 2, 7) + 1
               COMPUTE WS-A = WS-DM
                   - FUNCTION MOD (WS-WD2 - DCP-I (4), 7)
                   - 7 * (0 - DCP-I (3) - 1)
           END-IF
           IF WS-A < 1 OR WS-A > WS-DM
               MOVE "HK-CALC-0006" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE DCP-RD = WS-Y * 10000 + WS-M * 100 + WS-A
           GOBACK.

      *---------------------------------------------------------------
      * 足し引き
      *---------------------------------------------------------------
       F-07.
           PERFORM P-ORD1
           IF DCP-I (1) > 3652059 OR DCP-I (1) < -3652059
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-NN = WS-N1 + DCP-I (1)
           PERFORM P-OUTORD
           GOBACK.

       F-08.
           PERFORM P-ORD1
           IF DCP-I (1) > 3652059 OR DCP-I (1) < -3652059
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-NN = WS-N1 + 7 * DCP-I (1)
           PERFORM P-OUTORD
           GOBACK.

       F-09.
           PERFORM P-ORD1
           MOVE WS-N1 TO WS-NN
           MOVE DCP-I (1) TO WS-K
           MOVE DCP-I (2) TO WS-MODE
           PERFORM P-ADDM
           MOVE WS-RES TO WS-NN
           PERFORM P-OUTORD
           GOBACK.

       F-10.
           PERFORM P-ORD1
           IF DCP-I (2) NOT = 0 AND DCP-I (2) NOT = 1
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF DCP-I (1) > 20000 OR DCP-I (1) < -20000
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-FY TO WS-Y
           COMPUTE WS-Y2 = WS-Y + DCP-I (1)
           IF WS-Y2 < 1 OR WS-Y2 > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-FM TO WS-M
           MOVE WS-FD TO WS-D
           MOVE WS-Y2 TO WS-Y
           IF WS-M = 2 AND WS-D = 29
               PERFORM P-LEAPY
               IF WS-LEAP = 0
                   IF DCP-I (2) = 0
                       MOVE 28 TO WS-D
                   ELSE
                       MOVE 3 TO WS-M
                       MOVE 1 TO WS-D
                   END-IF
               END-IF
           END-IF
           COMPUTE DCP-RD = WS-Y * 10000 + WS-M * 100 + WS-D
           GOBACK.

       F-11.
           PERFORM P-ORD1
           MOVE DCP-I (1) TO WS-A
           IF WS-A > 1000000000000
               MOVE 1000000000000 TO WS-A
           END-IF
           IF WS-A < -1000000000000
               MOVE -1000000000000 TO WS-A
           END-IF
           MOVE DCP-I (2) TO WS-B
           IF WS-B > 1000000000000000
               MOVE 1000000000000000 TO WS-B
           END-IF
           IF WS-B < -1000000000000000
               MOVE -1000000000000000 TO WS-B
           END-IF
           MOVE DCP-I (3) TO WS-DAYS
           IF WS-DAYS > 7304118
               MOVE 7304118 TO WS-DAYS
           END-IF
           IF WS-DAYS < -7304118
               MOVE -7304118 TO WS-DAYS
           END-IF
           COMPUTE WS-K = WS-A * 12 + WS-B
           MOVE WS-N1 TO WS-NN
           MOVE DCP-I (4) TO WS-MODE
           PERFORM P-ADDM
           COMPUTE WS-NN = WS-RES + WS-DAYS
           PERFORM P-OUTORD
           GOBACK.

      *---------------------------------------------------------------
      * 差
      *---------------------------------------------------------------
       F-12.
           PERFORM P-ORD12
           COMPUTE DCP-RI (1) = WS-N2 - WS-N1
           GOBACK.

       F-13.
           PERFORM P-ORD12
           COMPUTE WS-A = WS-N2 - WS-N1
           DIVIDE WS-A BY 7 GIVING DCP-RI (1)
           GOBACK.

       F-14.
           PERFORM P-ORD12
           MOVE WS-N1 TO WS-A-ORD
           MOVE WS-N2 TO WS-B-ORD
           PERFORM P-DIFFM
           MOVE WS-A TO DCP-RI (1)
           GOBACK.

       F-15.
           PERFORM P-ORD12
           MOVE WS-N1 TO WS-A-ORD
           MOVE WS-N2 TO WS-B-ORD
           PERFORM P-DIFFM
           DIVIDE WS-A BY 12 GIVING DCP-RI (1)
           GOBACK.

       F-16.
           PERFORM P-ORD12
           IF WS-N2 < WS-N1
               MOVE "HK-CALC-0007" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-N1 TO WS-A-ORD
           MOVE WS-N2 TO WS-B-ORD
           PERFORM P-DIFFM
           MOVE WS-A TO WS-K
           MOVE WS-N1 TO WS-NN
           MOVE 0 TO WS-MODE
           PERFORM P-ADDM
           DIVIDE WS-K BY 12 GIVING DCP-RI (1) REMAINDER DCP-RI (2)
           COMPUTE DCP-RI (3) = WS-N2 - WS-RES
           GOBACK.

      *---------------------------------------------------------------
      * 月・年
      *---------------------------------------------------------------
       F-17.
           PERFORM P-ORD1
           COMPUTE DCP-RD = DCP-D (1) - FUNCTION MOD (DCP-D (1), 100)
               + 1
           GOBACK.

       F-18.
           PERFORM P-ORD1
           MOVE WS-FY TO WS-Y
           MOVE WS-FM TO WS-M
           PERFORM P-DIM
           COMPUTE DCP-RD = DCP-D (1) - FUNCTION MOD (DCP-D (1), 100)
               + WS-DM
           GOBACK.

       F-19.
           IF DCP-I (2) < 1 OR DCP-I (2) > 12
               MOVE "HK-CALC-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF DCP-I (1) < 1 OR DCP-I (1) > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-Y
           MOVE DCP-I (2) TO WS-M
           PERFORM P-DIM
           MOVE WS-DM TO DCP-RI (1)
           GOBACK.

       F-20.
           IF DCP-I (1) < 1 OR DCP-I (1) > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-Y
           PERFORM P-LEAPY
           MOVE WS-LEAP TO DCP-RF
           GOBACK.

       F-21.
           PERFORM P-ORD1
           MOVE WS-FY TO WS-Y
           MOVE 1 TO WS-M
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           COMPUTE DCP-RI (1) = WS-N1 - WS-NN + 1
           GOBACK.

       F-22.
           PERFORM P-PARSEYM1
           MOVE WS-FY TO WS-YA
           MOVE WS-FM TO WS-MA
           MOVE DCP-I (1) TO WS-K
           PERFORM P-YMADD
           MOVE WS-YB TO WS-FMT-Y
           MOVE WS-MB TO WS-FMT-M
           PERFORM P-PUTYM
           GOBACK.

       F-23.
           PERFORM P-PARSEYM1
           MOVE WS-FY TO WS-Y
           MOVE WS-FM TO WS-M
           PERFORM P-PARSEYM2
           COMPUTE DCP-RI (1) = (WS-FY * 12 + WS-FM)
               - (WS-Y * 12 + WS-M)
           GOBACK.

       F-24.
           PERFORM P-PARSEYM1
           MOVE WS-FY TO WS-Y
           MOVE WS-FM TO WS-M
           PERFORM P-PARSEYM2
           COMPUTE WS-A = (WS-FY * 12 + WS-FM)
               - (WS-Y * 12 + WS-M) + 1
           IF WS-A <= 0
               GOBACK
           END-IF
           IF WS-A > 3700
               MOVE "HK-CALC-0009" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-A TO DCP-RN
           MOVE WS-Y TO WS-YA
           MOVE WS-M TO WS-MA
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > DCP-RN
               COMPUTE WS-K = WS-I - 1
               PERFORM P-YMADD
               MOVE SPACES TO DCP-ROW (WS-I)
               MOVE WS-YB TO WS-FMT-Y
               MOVE WS-MB TO WS-FMT-M
               STRING WS-FMT-Y "-" WS-FMT-M DELIMITED BY SIZE
                   INTO DCP-C1 (WS-I)
           END-PERFORM
           GOBACK.

      *---------------------------------------------------------------
      * 週
      *---------------------------------------------------------------
       F-25.
           PERFORM P-ORD1
           MOVE WS-N1 TO WS-NN
           PERFORM P-WEEKOFF
           COMPUTE WS-NN = WS-N1 - WS-OFF
           PERFORM P-OUTORD
           GOBACK.

       F-26.
           PERFORM P-ORD1
           MOVE WS-N1 TO WS-NN
           PERFORM P-WEEKOFF
           COMPUTE WS-NN = WS-N1 - WS-OFF + 6
           PERFORM P-OUTORD
           GOBACK.

       F-27.
           PERFORM P-ORD1
           PERFORM P-WD1
           COMPUTE WS-NN = WS-N1 - WS-WD + 4
           PERFORM P-FROM
           MOVE 1 TO WS-M
           MOVE 1 TO WS-D
           MOVE WS-FY TO WS-Y
           MOVE WS-NN TO WS-N2
           PERFORM P-TOORD
           COMPUTE WS-A = WS-N2 - WS-NN
           DIVIDE WS-A BY 7 GIVING WS-Q
           COMPUTE DCP-RI (1) = WS-Q + 1
           GOBACK.

       F-28.
           PERFORM P-ORD1
           PERFORM P-WD1
           COMPUTE WS-NN = WS-N1 - WS-WD + 4
           PERFORM P-FROM
           MOVE WS-FY TO DCP-RI (1)
           GOBACK.

       F-29.
           PERFORM P-ORD1
           MOVE WS-FY TO WS-Y
           MOVE WS-FM TO WS-M
           MOVE WS-FD TO WS-D2
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           PERFORM P-WEEKOFF
           COMPUTE WS-A = WS-OFF + WS-D2 - 1
           DIVIDE WS-A BY 7 GIVING WS-Q
           COMPUTE DCP-RI (1) = WS-Q + 1
           GOBACK.

      *---------------------------------------------------------------
      * 年度・四半期
      *---------------------------------------------------------------
       F-30.
           PERFORM P-ORD1
           PERFORM P-NEEDSM
           IF WS-FM >= WS-SM
               MOVE WS-FY TO DCP-RI (1)
           ELSE
               COMPUTE DCP-RI (1) = WS-FY - 1
           END-IF
           GOBACK.

       F-31.
           IF DCP-I (2) < 1 OR DCP-I (2) > 12
               MOVE "HK-CALC-0004" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-NEEDFY
           COMPUTE DCP-RD = DCP-I (1) * 10000 + DCP-I (2) * 100 + 1
           GOBACK.

       F-32.
           IF DCP-I (2) < 1 OR DCP-I (2) > 12
               MOVE "HK-CALC-0004" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-NEEDFY
           IF DCP-I (2) = 1
               COMPUTE DCP-RD = DCP-I (1) * 10000 + 1231
               GOBACK
           END-IF
           IF DCP-I (1) + 1 > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-Y
           ADD 1 TO WS-Y
           MOVE DCP-I (2) TO WS-M
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           COMPUTE WS-NN = WS-NN - 1
           PERFORM P-OUTORD
           GOBACK.

       F-33.
           PERFORM P-ORD1
           PERFORM P-NEEDSM
           COMPUTE WS-KQ = FUNCTION MOD (WS-FM - WS-SM, 12)
           DIVIDE WS-KQ BY 3 GIVING WS-Q
           COMPUTE DCP-RI (1) = WS-Q + 1
           GOBACK.

       F-34.
           PERFORM P-ORD1
           PERFORM P-NEEDSM
           COMPUTE WS-KQ = FUNCTION MOD (WS-FM - WS-SM, 12)
           MOVE WS-FY TO WS-YA
           MOVE WS-FM TO WS-MA
           COMPUTE WS-K = 0 - FUNCTION MOD (WS-KQ, 3)
           PERFORM P-YMADD
           MOVE WS-YB TO WS-Y
           MOVE WS-MB TO WS-M
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           PERFORM P-OUTORD
           GOBACK.

       F-35.
           PERFORM P-ORD1
           PERFORM P-NEEDSM
           COMPUTE WS-KQ = FUNCTION MOD (WS-FM - WS-SM, 12)
           MOVE WS-FY TO WS-YA
           MOVE WS-FM TO WS-MA
           COMPUTE WS-K = 3 - FUNCTION MOD (WS-KQ, 3)
           PERFORM P-YMADD
           MOVE WS-YB TO WS-Y
           MOVE WS-MB TO WS-M
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           COMPUTE WS-NN = WS-NN - 1
           PERFORM P-OUTORD
           GOBACK.

       F-36.
           PERFORM P-ORD1
           PERFORM P-NEEDSM
           COMPUTE WS-KQ = FUNCTION MOD (WS-FM - WS-SM, 12)
           IF WS-KQ < 6
               MOVE 1 TO DCP-RI (1)
           ELSE
               MOVE 2 TO DCP-RI (1)
           END-IF
           GOBACK.

      *---------------------------------------------------------------
      * 期間
      *---------------------------------------------------------------
       F-37.
           PERFORM P-ORD4
           IF WS-N1 > WS-N2 OR WS-N3 > WS-N4
               MOVE "HK-CALC-0008" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-N1 TO WS-A
           IF WS-N3 > WS-A
               MOVE WS-N3 TO WS-A
           END-IF
           MOVE WS-N2 TO WS-B
           IF WS-N4 < WS-B
               MOVE WS-N4 TO WS-B
           END-IF
           IF WS-A <= WS-B
               MOVE 1 TO DCP-RF
           END-IF
           GOBACK.

       F-38.
           PERFORM P-ORD4
           IF WS-N1 > WS-N2 OR WS-N3 > WS-N4
               MOVE "HK-CALC-0008" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-N1 TO WS-A
           IF WS-N3 > WS-A
               MOVE WS-N3 TO WS-A
           END-IF
           MOVE WS-N2 TO WS-B
           IF WS-N4 < WS-B
               MOVE WS-N4 TO WS-B
           END-IF
           COMPUTE DCP-RI (1) = WS-B - WS-A + 1
           IF DCP-RI (1) < 0
               MOVE 0 TO DCP-RI (1)
           END-IF
           GOBACK.

       F-39.
           PERFORM P-ORD12
           IF DCP-I (1) < 1 OR DCP-I (1) > 127
               MOVE "HK-CALC-0010" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE 0 TO DCP-RN
           PERFORM VARYING WS-NN FROM WS-N1 BY 1 UNTIL WS-NN > WS-N2
               COMPUTE WS-WD = FUNCTION MOD (WS-NN - 1, 7)
               COMPUTE WS-A = 2 ** WS-WD
               COMPUTE WS-B = FUNCTION MOD
                   (FUNCTION INTEGER (DCP-I (1) / WS-A), 2)
               IF WS-B = 1
                   ADD 1 TO DCP-RN
                   IF DCP-RN > 3700
                       MOVE 0 TO DCP-RN
                       MOVE "HK-CALC-0009" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO DCP-RC
                       GOBACK
                   END-IF
                   CALL 'UFDCDAT' USING WS-NN DCP-LD (DCP-RN) WS-RC
               END-IF
           END-PERFORM
           GOBACK.

       F-40.
           MOVE UF-LAST-ERROR-CODE TO WS-SAVE-ERR
           PERFORM P-PARSEISO
           MOVE WS-SAVE-ERR TO UF-LAST-ERROR-CODE
           IF WS-OK = 1
               MOVE 1 TO DCP-RF
           END-IF
           GOBACK.

      *---------------------------------------------------------------
      * 暦の周辺
      *---------------------------------------------------------------
       F-41.
           PERFORM P-ORD1
           PERFORM P-ERAOF
           MOVE KS-ERA-E (WS-ERA-IDX) (1:4) TO DCP-RS (1:4)
           MOVE 4 TO DCP-RSL
           GOBACK.

       F-42.
           PERFORM P-ORD1
           PERFORM P-ERAOF
           MOVE WS-EY TO DCP-RI (1)
           GOBACK.

       F-43.
           MOVE 5 TO DCP-RN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               MOVE SPACES TO DCP-ROW (WS-I)
               MOVE KS-ERA-E (WS-I) (1:4) TO DCP-C1 (WS-I) (1:4)
               MOVE WS-ERA-LET (WS-I:1) TO DCP-C2 (WS-I) (1:1)
               PERFORM P-ERASET
           END-PERFORM
           GOBACK.

       F-44.
           PERFORM P-ERABYNAME
           IF WS-OK = 0 OR DCP-I (1) < 1
               MOVE "HK-CALC-0011" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-B
           IF WS-B > 100000
               MOVE 100000 TO WS-B
           END-IF
           COMPUTE WS-A = WS-ERA-SYR (WS-ERA-IDX) + WS-B - 1
           IF WS-ERA-L (WS-ERA-IDX) > 0
               IF WS-A > WS-ERA-EYR (WS-ERA-IDX)
                   MOVE "HK-CALC-0012" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
           END-IF
           IF WS-A < 1873 OR WS-A > 2099
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-A TO DCP-RI (1)
           GOBACK.

       F-45.
           IF DCP-I (1) < 1 OR DCP-I (1) > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-A = FUNCTION MOD (DCP-I (1) - 4, 60)
           PERFORM P-PUTETO
           GOBACK.

       F-46.
           PERFORM P-ORD1
           COMPUTE WS-A = FUNCTION MOD (WS-N1 + 1721425 + 49, 60)
           PERFORM P-PUTETO
           GOBACK.

       F-47.
           PERFORM P-ORD12
           IF WS-N2 < WS-N1
               MOVE "HK-DATE-0007" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-D (1) TO WS-P1
           DIVIDE WS-P1 BY 10000 GIVING WS-Y REMAINDER WS-A
           DIVIDE WS-A BY 100 GIVING WS-M REMAINDER WS-D
           MOVE DCP-D (2) TO WS-P1
           DIVIDE WS-P1 BY 10000 GIVING WS-Y2 REMAINDER WS-A
           DIVIDE WS-A BY 100 GIVING WS-M2 REMAINDER WS-D2
           IF WS-M2 >= 4
               MOVE WS-Y2 TO WS-FY
           ELSE
               COMPUTE WS-FY = WS-Y2 - 1
           END-IF
           IF WS-M < 4 OR (WS-M = 4 AND WS-D <= 1)
               COMPUTE WS-EY = WS-Y + 6
           ELSE
               COMPUTE WS-EY = WS-Y + 7
           END-IF
           COMPUTE WS-A = WS-FY - WS-EY + 1
           IF WS-A < 1
               MOVE 0 TO DCP-RI (1)
           ELSE
               IF WS-A > 12
                   MOVE 13 TO DCP-RI (1)
               ELSE
                   MOVE WS-A TO DCP-RI (1)
               END-IF
           END-IF
           GOBACK.

      *---------------------------------------------------------------
      * 元号の番号つきの和暦
      *---------------------------------------------------------------
       F-48.
           MOVE 3 TO WS-W
           PERFORM P-SPLITCODE
           PERFORM P-NEEDRULE1
           PERFORM P-CODEYEAR
           MOVE WS-GY TO DCP-RI (1)
           GOBACK.

       F-49.
           PERFORM P-FROMCODE
           GOBACK.

       F-50.
           PERFORM P-TOCODE
           GOBACK.

       F-51.
           PERFORM P-ORD1
           PERFORM P-ERARANGE
           IF DCP-I (1) < 0 OR DCP-I (1) > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-STYLE
           IF DCP-I (2) NOT = 0 AND DCP-I (2) NOT = 1
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (2) TO WS-RULE
           MOVE WS-N1 TO WS-NN
           PERFORM P-ERAIDX
           PERFORM P-ERAYEAR
           MOVE 0 TO DCP-RSL
           MOVE 0 TO WS-PADF
           IF WS-STYLE < 2
               MOVE KS-ERA-E (WS-GI) (1:4) TO DCP-RS (1:4)
               MOVE 4 TO DCP-RSL
               IF WS-STYLE = 0 AND WS-EY = 1
                   MOVE KJ-GAN TO WS-CODE
                   PERFORM P-PUTCODE
               ELSE
                   MOVE WS-EY TO WS-PN
                   PERFORM P-PUTNUM
               END-IF
               MOVE KJ-NEN TO WS-CODE
               PERFORM P-PUTCODE
               MOVE WS-FM TO WS-PN
               PERFORM P-PUTNUM
               MOVE KJ-GATSU TO WS-CODE
               PERFORM P-PUTCODE
               MOVE WS-FD TO WS-PN
               PERFORM P-PUTNUM
               MOVE KJ-NICHI TO WS-CODE
               PERFORM P-PUTCODE
           ELSE
               MOVE WS-ERA-LET (WS-GI:1) TO DCP-RS (1:1)
               MOVE 1 TO DCP-RSL
               IF WS-STYLE = 3
                   MOVE 1 TO WS-PADF
               END-IF
               MOVE WS-EY TO WS-PN
               PERFORM P-PUTNUM
               MOVE "." TO DCP-RS (DCP-RSL + 1:1)
               ADD 1 TO DCP-RSL
               MOVE WS-FM TO WS-PN
               PERFORM P-PUTNUM
               MOVE "." TO DCP-RS (DCP-RSL + 1:1)
               ADD 1 TO DCP-RSL
               MOVE WS-FD TO WS-PN
               PERFORM P-PUTNUM
           END-IF
           GOBACK.

       F-52.
           PERFORM P-FROMCODE
           MOVE DCP-RD TO DCP-RS (1:8)
           MOVE 8 TO DCP-RSL
           GOBACK.

       F-53.
           IF DCP-S1L NOT = 8
               MOVE "HK-CALC-0013" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           IF DCP-S1 (1:8) IS NOT NUMERIC
               MOVE "HK-CALC-0013" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-S1 (1:4) TO WS-Y
           MOVE DCP-S1 (5:2) TO WS-M
           MOVE DCP-S1 (7:2) TO WS-D
           IF WS-Y < 1 OR WS-M < 1 OR WS-M > 12
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-DIM
           IF WS-D < 1 OR WS-D > WS-DM
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE DCP-D (1) = WS-Y * 10000 + WS-M * 100 + WS-D
           PERFORM P-TOCODE
           GOBACK.

      *===============================================================
      * 部品
      *===============================================================
      *    D1 → WS-N1（通日）と WS-FY・WS-FM・WS-FD。誤りは戻る
       P-ORD1.
           CALL 'UFDCORD' USING DCP-D (1) WS-N1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           MOVE DCP-D (1) TO WS-P1
           DIVIDE WS-P1 BY 10000 GIVING WS-FY REMAINDER WS-A
           DIVIDE WS-A BY 100 GIVING WS-FM REMAINDER WS-FD.

       P-ORD12.
           PERFORM P-ORD1
           CALL 'UFDCORD' USING DCP-D (2) WS-N2 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF.

       P-ORD4.
           PERFORM P-ORD12
           CALL 'UFDCORD' USING DCP-D (3) WS-N3 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           CALL 'UFDCORD' USING DCP-D (4) WS-N4 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF.

      *    WS-N1 の ISO の曜日（1=月~7=日）→ WS-WD
       P-WD1.
           COMPUTE WS-WD = FUNCTION MOD (WS-N1 - 1, 7) + 1.

      *    WS-NN（通日）を結果の日付 RD にする（範囲外は -1）
       P-OUTORD.
           CALL 'UFDCDAT' USING WS-NN DCP-RD DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF.

      *    WS-NN（通日）→ WS-FY・WS-FM・WS-FD（範囲の外は -1）
       P-FROM.
           CALL 'UFDCDAT' USING WS-NN WS-P1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           DIVIDE WS-P1 BY 10000 GIVING WS-FY REMAINDER WS-A
           DIVIDE WS-A BY 100 GIVING WS-FM REMAINDER WS-FD.

      *    WS-Y・WS-M・WS-D（正しい日）→ WS-NN（通日）
       P-TOORD.
           COMPUTE WS-P1 = WS-Y * 10000 + WS-M * 100 + WS-D
           CALL 'UFDCORD' USING WS-P1 WS-NN WS-RC.

      *    WS-Y・WS-M → WS-DM（その月の日数）
       P-DIM.
           MOVE WS-Y TO WS-PY
           MOVE WS-M TO WS-PM
           CALL 'UFDIM' USING WS-PY WS-PM WS-PD WS-RC
           MOVE WS-PD TO WS-DM.

      *    WS-Y がうるう年なら WS-LEAP=1
       P-LEAPY.
           MOVE 0 TO WS-LEAP
           IF (FUNCTION MOD (WS-Y, 4) = 0
               AND FUNCTION MOD (WS-Y, 100) NOT = 0)
              OR FUNCTION MOD (WS-Y, 400) = 0
               MOVE 1 TO WS-LEAP
           END-IF.

      *    WS-YA・WS-MA に WS-K か月を足して WS-YB・WS-MB（範囲外は -1）
       P-YMADD.
           IF WS-K > 200000 OR WS-K < -200000
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-T = WS-YA * 12 + WS-MA - 1 + WS-K
           COMPUTE WS-YB = FUNCTION INTEGER (WS-T / 12)
           COMPUTE WS-MB = WS-T - WS-YB * 12 + 1
           IF WS-YB < 1 OR WS-YB > 9999
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF.

      *    通日 WS-NN に WS-K か月を足す（月末の扱いは WS-MODE）→ WS-RES
      *    結果の通日は範囲の検査をしない
       P-ADDM.
           IF WS-MODE NOT = 0 AND WS-MODE NOT = 1 AND WS-MODE NOT = 2
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-FROM
           MOVE WS-FY TO WS-Y
           MOVE WS-FM TO WS-M
           MOVE WS-FD TO WS-D
           PERFORM P-DIM
           MOVE WS-DM TO WS-DM2
           MOVE WS-Y TO WS-YA
           MOVE WS-M TO WS-MA
           PERFORM P-YMADD
           MOVE WS-YB TO WS-Y
           MOVE WS-MB TO WS-M
           PERFORM P-DIM
           MOVE WS-FD TO WS-D
           IF WS-MODE = 1 AND WS-D > WS-DM
               MOVE WS-DM TO WS-D2
               MOVE WS-DM TO WS-D
               PERFORM P-TOORD
               COMPUTE WS-RES = WS-NN + (WS-FD - WS-D2)
           ELSE
               IF WS-MODE = 2 AND WS-FD = WS-DM2
                   MOVE WS-DM TO WS-D
               ELSE
                   IF WS-D > WS-DM
                       MOVE WS-DM TO WS-D
                   END-IF
               END-IF
               PERFORM P-TOORD
               MOVE WS-NN TO WS-RES
           END-IF.

      *    満の月数（WS-A-ORD から WS-B-ORD。後ろなら符号を逆に）→ WS-A
       P-DIFFM.
           MOVE 1 TO WS-SIGN
           IF WS-B-ORD < WS-A-ORD
               MOVE WS-A-ORD TO WS-NN
               MOVE WS-B-ORD TO WS-A-ORD
               MOVE WS-NN TO WS-B-ORD
               MOVE -1 TO WS-SIGN
           END-IF
           MOVE WS-A-ORD TO WS-NN
           PERFORM P-FROM
           MOVE WS-FY TO WS-Y
           MOVE WS-FM TO WS-M
           MOVE WS-B-ORD TO WS-NN
           PERFORM P-FROM
           COMPUTE WS-CNT = (WS-FY * 12 + WS-FM) - (WS-Y * 12 + WS-M)
           MOVE WS-CNT TO WS-K
           MOVE WS-A-ORD TO WS-NN
           MOVE 0 TO WS-MODE
           PERFORM P-ADDM
           IF WS-RES > WS-B-ORD
               SUBTRACT 1 FROM WS-CNT
           END-IF
           COMPUTE WS-A = WS-CNT * WS-SIGN.

      *    週の始まり（I1）から何日たっているか → WS-OFF（WS-N1 の日）
       P-WEEKOFF.
           IF DCP-I (1) NOT = 0 AND DCP-I (1) NOT = 1
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-WD = FUNCTION MOD (WS-NN - 1, 7) + 1
           IF DCP-I (1) = 0
               COMPUTE WS-OFF = WS-WD - 1
           ELSE
               COMPUTE WS-OFF = FUNCTION MOD (WS-WD, 7)
           END-IF.

      *    年度の始まりの月 I1 の検査 → WS-SM
       P-NEEDSM.
           IF DCP-I (1) < 1 OR DCP-I (1) > 12
               MOVE "HK-CALC-0004" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-SM.

       P-NEEDFY.
           IF DCP-I (1) < 1 OR DCP-I (1) > 9999
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF.

      *    年月 S1（"YYYY-MM"）を読む → WS-FY・WS-FM
       P-PARSEYM1.
           MOVE 0 TO WS-OK
           IF DCP-S1L = 7
               PERFORM P-YMCHK1
           END-IF
           IF WS-OK = 0
               MOVE "HK-CALC-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-S1 (1:4) TO WS-PY
           MOVE DCP-S1 (6:2) TO WS-PM
           IF WS-PM < 1 OR WS-PM > 12
               MOVE "HK-CALC-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-PY < 1
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-PY TO WS-FY
           MOVE WS-PM TO WS-FM.

       P-YMCHK1.
           MOVE 1 TO WS-OK
           IF DCP-S1 (5:1) NOT = "-"
               MOVE 0 TO WS-OK
           END-IF
           IF DCP-S1 (1:4) IS NOT NUMERIC
               MOVE 0 TO WS-OK
           END-IF
           IF DCP-S1 (6:2) IS NOT NUMERIC
               MOVE 0 TO WS-OK
           END-IF.

      *    S2 の年月を読む → WS-FY・WS-FM（S1 と同じ決まり）
       P-PARSEYM2.
           MOVE 0 TO WS-OK
           IF DCP-S2L = 7
               MOVE 1 TO WS-OK
               IF DCP-S2 (5:1) NOT = "-"
                   MOVE 0 TO WS-OK
               END-IF
               IF DCP-S2 (1:4) IS NOT NUMERIC
                   MOVE 0 TO WS-OK
               END-IF
               IF DCP-S2 (6:2) IS NOT NUMERIC
                   MOVE 0 TO WS-OK
               END-IF
           END-IF
           IF WS-OK = 0
               MOVE "HK-CALC-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-S2 (1:4) TO WS-PY
           MOVE DCP-S2 (6:2) TO WS-PM
           IF WS-PM < 1 OR WS-PM > 12
               MOVE "HK-CALC-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-PY < 1
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-PY TO WS-FY
           MOVE WS-PM TO WS-FM.

      *    "YYYY-MM"（WS-FMT-Y・WS-FMT-M）を結果の文字列に
       P-PUTYM.
           STRING WS-FMT-Y "-" WS-FMT-M DELIMITED BY SIZE
               INTO DCP-RS
           MOVE 7 TO DCP-RSL.

      *    S1 が "YYYY-MM-DD" の実在する日なら WS-OK=1
       P-PARSEISO.
           MOVE 0 TO WS-OK
           IF DCP-S1L = 10
               IF DCP-S1 (5:1) = "-" AND DCP-S1 (8:1) = "-"
                  AND DCP-S1 (1:4) IS NUMERIC
                  AND DCP-S1 (6:2) IS NUMERIC
                  AND DCP-S1 (9:2) IS NUMERIC
                   MOVE DCP-S1 (1:4) TO WS-PY
                   MOVE DCP-S1 (6:2) TO WS-PM
                   MOVE DCP-S1 (9:2) TO WS-PD
                   COMPUTE WS-P1 = WS-PY * 10000 + WS-PM * 100 + WS-PD
                   CALL 'UFDCORD' USING WS-P1 WS-N1 WS-RC
                   IF WS-RC = 0
                       MOVE 1 TO WS-OK
                   END-IF
               END-IF
           END-IF.

      *    WS-N1 の元号 → WS-ERA-IDX・WS-EY（元号の年）
       P-ERAOF.
           IF WS-N1 < 683735 OR WS-N1 > 766644
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE 5 TO WS-ERA-IDX
           PERFORM UNTIL WS-N1 >= WS-ERA-S (WS-ERA-IDX)
               SUBTRACT 1 FROM WS-ERA-IDX
           END-PERFORM
           COMPUTE WS-EY = WS-FY - WS-ERA-SYR (WS-ERA-IDX) + 1.

      *    S1 の元号（令和・R・令）→ WS-ERA-IDX（見つかれば WS-OK=1）
       P-ERABYNAME.
           MOVE 0 TO WS-OK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               IF DCP-S1L = 4
                   IF DCP-S1 (1:4) = KS-ERA-E (WS-I) (1:4)
                       MOVE 1 TO WS-OK
                   END-IF
               END-IF
               IF DCP-S1L = 2
                   COMPUTE WS-LEAD = FUNCTION ORD (DCP-S1 (1:1)) - 1
                   COMPUTE WS-TRAIL = FUNCTION ORD (DCP-S1 (2:1)) - 1
                   COMPUTE WS-CODE = WS-LEAD * 256 + WS-TRAIL
                   IF WS-CODE = KJ-ERA1-C (WS-I)
                       MOVE 1 TO WS-OK
                   END-IF
               END-IF
               IF DCP-S1L = 1
                   MOVE FUNCTION UPPER-CASE (DCP-S1 (1:1)) TO WS-LETTER
                   IF WS-LETTER = WS-ERA-LET (WS-I:1)
                       MOVE 1 TO WS-OK
                   END-IF
               END-IF
               IF WS-OK = 1
                   MOVE WS-I TO WS-ERA-IDX
                   MOVE 6 TO WS-I
               END-IF
           END-PERFORM.

      *    S1（GYYMMDD）と I1（rule）→ 日付 RD
       P-FROMCODE.
           MOVE 7 TO WS-W
           PERFORM P-SPLITCODE
           PERFORM P-NEEDRULE1
           PERFORM P-CODEYEAR
           MOVE WS-GY TO WS-Y
           MOVE DCP-S1 (4:2) TO WS-M
           MOVE DCP-S1 (6:2) TO WS-D
           IF WS-M < 1 OR WS-M > 12
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-DIM
           IF WS-D < 1 OR WS-D > WS-DM
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-TOORD
           PERFORM P-ERAIDX
           IF WS-GI NOT = WS-G
               MOVE "HK-DATE-0004" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-OUTORD.

      *    D(1) と I1（rule）→ 7 けた GYYMMDD を RS に
       P-TOCODE.
           PERFORM P-ORD1
           PERFORM P-ERARANGE
           PERFORM P-NEEDRULE1
           MOVE WS-N1 TO WS-NN
           PERFORM P-ERAIDX
           PERFORM P-ERAYEAR
           MOVE WS-GI TO WS-DG
           MOVE WS-DGX TO DCP-RS (1:1)
           MOVE 1 TO DCP-RSL
           MOVE 1 TO WS-PADF
           MOVE WS-EY TO WS-PN
           PERFORM P-PUTNUM
           MOVE WS-FM TO WS-PN
           PERFORM P-PUTNUM
           MOVE WS-FD TO WS-PN
           PERFORM P-PUTNUM.

      *    S1（長さ S1L）が半角数字 WS-W けたか確かめ、WS-G（元号の番号）・
      *    WS-YY（年）に入れる。けた・文字の誤りは -4、番号・年の誤りは -2
       P-SPLITCODE.
           IF DCP-S1L NOT = WS-W
               MOVE "HK-CALC-0013" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           IF DCP-S1 (1:WS-W) IS NOT NUMERIC
               MOVE "HK-CALC-0013" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-S1 (1:1) TO WS-G
           MOVE DCP-S1 (2:2) TO WS-YY
           IF WS-G < 1 OR WS-G > 5 OR WS-YY < 1
               MOVE "HK-CALC-0014" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF.

      *    I1 が rule（0 か 1）か確かめ、WS-RULE に入れる
       P-NEEDRULE1.
           IF DCP-I (1) NOT = 0 AND DCP-I (1) NOT = 1
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-RULE.

      *    WS-NN（通日）→ WS-FFY（それ以後に始まる最初の年度の年）
       P-FFY.
           PERFORM P-FROM
           IF WS-FM < 4 OR (WS-FM = 4 AND WS-FD <= 1)
               MOVE WS-FY TO WS-FFY
           ELSE
               COMPUTE WS-FFY = WS-FY + 1
           END-IF.

      *    WS-G・WS-YY・WS-RULE → WS-GY（西暦の年）。
      *    その元号に無い年は -2、1873~2099 年の外は -1
       P-CODEYEAR.
           MOVE WS-ERA-SYR (WS-G) TO WS-FIRST
           MOVE 0 TO WS-HASLAST
           IF WS-RULE = 0
               IF WS-ERA-L (WS-G) > 0
                   MOVE 1 TO WS-HASLAST
                   MOVE WS-ERA-EYR (WS-G) TO WS-LAST
               END-IF
           ELSE
               MOVE WS-ERA-S (WS-G) TO WS-NN
               PERFORM P-FFY
               MOVE WS-FFY TO WS-FIRST
               IF WS-G < 5
                   MOVE 1 TO WS-HASLAST
                   MOVE WS-ERA-S (WS-G + 1) TO WS-NN
                   PERFORM P-FFY
                   MOVE WS-FFY TO WS-LAST
               END-IF
           END-IF
           COMPUTE WS-GY = WS-ERA-SYR (WS-G) + WS-YY - 1
           IF WS-GY < WS-FIRST
               MOVE "HK-CALC-0012" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-HASLAST = 1 AND WS-GY > WS-LAST
               MOVE "HK-CALC-0012" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-GY < 1873 OR WS-GY > 2099
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF.

      *    WS-N1（通日）が 1873-01-01~2099-12-31 の外なら -1
       P-ERARANGE.
           IF WS-N1 < 683735 OR WS-N1 > 766644
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF.

      *    WS-NN（通日）→ WS-GI（元号の番号 1~5）。WS-RULE が 1 なら年度の初日の元号。
      *    WS-NN は変えない
       P-ERAIDX.
           MOVE WS-NN TO WS-SAVN
           IF WS-RULE = 1
               PERFORM P-FROM
               MOVE WS-FY TO WS-Y
               IF WS-FM < 4
                   SUBTRACT 1 FROM WS-Y
               END-IF
               MOVE 4 TO WS-M
               MOVE 1 TO WS-D
               PERFORM P-TOORD
           END-IF
           MOVE 5 TO WS-GI
           PERFORM UNTIL WS-GI = 1 OR WS-NN >= WS-ERA-S (WS-GI)
               SUBTRACT 1 FROM WS-GI
           END-PERFORM
           MOVE WS-SAVN TO WS-NN.

      *    WS-NN（通日）と WS-GI → WS-FY・WS-FM・WS-FD と元号の年 WS-EY
       P-ERAYEAR.
           PERFORM P-FROM
           COMPUTE WS-EY = WS-FY - WS-ERA-SYR (WS-GI) + 1.

      *    WS-PN（0~99）の数字を結果の文字列 RS の後ろに足す。
      *    WS-PADF が 1 なら 2 けたにそろえる
       P-PUTNUM.
           IF WS-PN > 9
               DIVIDE WS-PN BY 10 GIVING WS-DG REMAINDER WS-PR
               MOVE WS-DGX TO DCP-RS (DCP-RSL + 1:1)
               ADD 1 TO DCP-RSL
               MOVE WS-PR TO WS-DG
           ELSE
               IF WS-PADF = 1
                   MOVE "0" TO DCP-RS (DCP-RSL + 1:1)
                   ADD 1 TO DCP-RSL
               END-IF
               MOVE WS-PN TO WS-DG
           END-IF
           MOVE WS-DGX TO DCP-RS (DCP-RSL + 1:1)
           ADD 1 TO DCP-RSL.

      *    干支（WS-A = 0~59 番目）を結果の文字列に
       P-PUTETO.
           COMPUTE WS-J = FUNCTION MOD (WS-A, 10) + 1
           MOVE KS-STEM-E (WS-J) TO DCP-RS (1:2)
           COMPUTE WS-J = FUNCTION MOD (WS-A, 12) + 1
           MOVE KS-BRANCH-E (WS-J) TO DCP-RS (3:2)
           MOVE 4 TO DCP-RSL.

      *    文字の符号 WS-CODE を結果の文字列 RS の後ろに足す
       P-PUTCODE.
           IF WS-CODE < 256
               COMPUTE WS-B1 = WS-CODE + 1
               MOVE FUNCTION CHAR (WS-B1) TO DCP-RS (DCP-RSL + 1:1)
               ADD 1 TO DCP-RSL
           ELSE
               DIVIDE WS-CODE BY 256 GIVING WS-LEAD REMAINDER WS-TRAIL
               COMPUTE WS-B1 = WS-LEAD + 1
               MOVE FUNCTION CHAR (WS-B1) TO DCP-RS (DCP-RSL + 1:1)
               COMPUTE WS-B1 = WS-TRAIL + 1
               MOVE FUNCTION CHAR (WS-B1) TO DCP-RS (DCP-RSL + 2:1)
               ADD 2 TO DCP-RSL
           END-IF.

      *    表の行 WS-I の 3 列目・4 列目（元号の初日・末日）
       P-ERASET.
           MOVE SPACES TO DCP-C3 (WS-I)
           MOVE SPACES TO DCP-C4 (WS-I)
           MOVE WS-ERA-S (WS-I) TO WS-NN
           PERFORM P-FROM
           MOVE WS-FY TO WS-FMT-Y
           MOVE WS-FM TO WS-FMT-M
           MOVE WS-FD TO WS-FMT-D
           STRING WS-FMT-Y "-" WS-FMT-M "-" WS-FMT-D
               DELIMITED BY SIZE INTO DCP-C3 (WS-I)
           IF WS-ERA-L (WS-I) > 0
               MOVE WS-ERA-L (WS-I) TO WS-NN
               PERFORM P-FROM
               MOVE WS-FY TO WS-FMT-Y
               MOVE WS-FM TO WS-FMT-M
               MOVE WS-FD TO WS-FMT-D
               STRING WS-FMT-Y "-" WS-FMT-M "-" WS-FMT-D
                   DELIMITED BY SIZE INTO DCP-C4 (WS-I)
           END-IF.

