      *****************************************************************
      * UFDKCAL  会社のカレンダー（dates_calendar）。文字で書いた定義
      *          （base=std;weekly=wed;dates=…）から営業日を数える・
      *          探す・動かす / 営業時間で期限を求める
      *   CALL 'UFDKCAL' USING UF-DCP    （COPY UFDCPRM）
      *   カレンダーの定義は DCP-CAL（長さ DCP-CALL）に入れる。
      *   定義の誤りは DCP-RC=-2 で、DCP-WSET=1 と場所 DCP-WHERE。
      *   定義の読み取りは関数の先頭で 1 回だけ。
      *
      *   番号 関数                    引数                  結果
      *     1 normalize                CAL                   RS
      *     2 is_business_day          D1 CAL                RF
      *     3 closed_reason            D1 CAL                RF(休み=1)・RS
      *     4 next_business_day        D1 CAL                RD
      *     5 prev_business_day        D1 CAL                RD
      *     6 add_business_days        D1 I1(n) CAL          RD
      *     7 adjust                   D1 I1(mode 0~4) CAL   RD
      *     8 count_business_days      D1 D2 CAL             RI1
      *     9 list_business_days       D1 D2 CAL             RN・LD
      *    10 list_closed_days         D1 D2 CAL             RN・C1(日付)C2(理由)
      *    11 business_days_in_month   I1(年) I2(月) CAL     RI1
      *    12 nth_business_day         I1 I2 I3(n) CAL       RD
      *    13 last_business_day        I1 I2 CAL             RD
      *    14 add_business_minutes     S1(日時) I1(分) S3(営業時間) CAL  RS
      *    15 business_minutes_between S1 S2 S3 CAL          RI1
      *   祝日を使う定義は 1955~2099 年だけ（外は -1）。営業日を探すのは
      *   3,700 日まで（見つからなければ -1）。一覧は 3,700 個まで。
      *   定義の数が表の上限（yearly・dates・work は各 400 個）を超える
      *   と -5（対応外）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001 HK-CAL-0009 HK-CALC-0003 HK-DATE-0010 HK-DATE-0012
      *       HK-CAL-0007 HK-CAL-0008 HK-CALC-0001
      *   rc -1 : HK-CALC-0009 HK-DATE-0001 HK-DATE-0002 HK-CAL-0010
      *       HK-DATE-0011
      *   rc -2（定義の読み取り。場所は DCP-WHERE）: HK-CAL-0001
      *       HK-CAL-0002 HK-CAL-0003 HK-CAL-0004 HK-CAL-0005
      *       HK-CAL-0006 HK-CAL-0007 HK-CAL-0008
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDKCAL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFDCKJ.
       01  WS-S                PIC X(4100).
       01  WS-SL               PIC 9(5).
       01  WS-P                PIC S9(5).
       01  WS-E                PIC S9(5).
       01  WS-EQ               PIC S9(5).
       01  WS-SEGL             PIC S9(5).
       01  WS-NAMEL            PIC S9(5).
       01  WS-VS               PIC S9(5).
       01  WS-VL               PIC S9(5).
       01  WS-K                PIC S9(5).
       01  WS-Q                PIC S9(5).
       01  WS-I                PIC S9(9).
       01  WS-J                PIC S9(9).
       01  WS-IS               PIC S9(5).
       01  WS-IE               PIC S9(5).
       01  WS-IDX              PIC S9(5).
       01  WS-L                PIC S9(5).
       01  WS-DD               PIC S9(5).
       01  WS-OK               PIC 9.
       01  WS-HMCODE           PIC X(16).
       01  WS-LEAD             PIC 9(4).
       01  WS-TRAIL            PIC 9(4).
       01  WS-B1               PIC 9(4).
       01  WS-WNAME            PIC X(4100).
       01  WS-WNL              PIC 9(4).
       01  WS-WIDX             PIC 9(4).
       01  WS-IDXED            PIC 9(4).
       01  WS-CAL-BASE         PIC 9.
       01  WS-CAL-HOL          PIC 9.
       01  WS-SEEN-T.
           05  WS-SEEN         PIC 9 OCCURS 7 TIMES.
       01  WS-WEEKLY-T.
           05  WS-WEEKLY       PIC 9 OCCURS 7 TIMES.
       01  WS-NTH-T.
           05  WS-NTH          PIC 9 OCCURS 70 TIMES.
       01  WS-NNTH             PIC 9(3).
       01  WS-YR-T.
           05  WS-YR           OCCURS 400 TIMES.
               10  WS-YRA      PIC 9(4).
               10  WS-YRB      PIC 9(4).
       01  WS-NYR              PIC 9(4).
       01  WS-DT-T.
           05  WS-DTR          OCCURS 400 TIMES.
               10  WS-DTA      PIC S9(9).
               10  WS-DTB      PIC S9(9).
       01  WS-NDT              PIC 9(4).
       01  WS-WK-T.
           05  WS-WKR          OCCURS 400 TIMES.
               10  WS-WKA      PIC S9(9).
               10  WS-WKB      PIC S9(9).
       01  WS-NWK              PIC 9(4).
       01  WS-USEHOL           PIC 9.
       01  WS-RA               PIC S9(9).
       01  WS-RB               PIC S9(9).
       01  WS-KEYA             PIC S9(18).
       01  WS-KEYB             PIC S9(18).
       01  WS-POS              PIC S9(5).
       01  WS-INS              PIC S9(5).
       01  WS-MA               PIC 9(4).
       01  WS-MB               PIC 9(4).
       01  WS-N                PIC S9(9).
       01  WS-N1               PIC S9(9).
       01  WS-N2               PIC S9(9).
       01  WS-NN               PIC S9(9).
       01  WS-CUR              PIC S9(9).
       01  WS-DIRN             PIC S9.
       01  WS-RES              PIC S9(9).
       01  WS-Y                PIC S9(9).
       01  WS-M                PIC S9(4).
       01  WS-D                PIC S9(4).
       01  WS-Y0               PIC S9(9).
       01  WS-M0               PIC S9(4).
       01  WS-WD               PIC S9(4).
       01  WS-DIM              PIC S9(4).
       01  WS-MD               PIC S9(5).
       01  WS-P1               PIC 9(8).
       01  WS-A                PIC S9(18).
       01  WS-RC               PIC S9(4).
       01  WS-CLOSED           PIC 9.
       01  WS-RCODE            PIC 9.
       01  WS-RNN              PIC S9(4).
       01  WS-RW               PIC S9(4).
       01  WS-HNAME            PIC X(40).
       01  WS-HLEN             PIC 9(3).
       01  WS-KK               PIC S9(4).
       01  WS-BACK             PIC S9(4).
       01  WS-FY               PIC 9(4).
       01  WS-FM               PIC 9(2).
       01  WS-FD               PIC 9(2).
       01  WS-NUMV             PIC S9(9).
       01  WS-WID              PIC 9.
       01  WS-NED              PIC 9(9).
       01  WS-W                PIC S9(5).
       01  WS-CODE             PIC 9(5).
       01  WS-CNT              PIC S9(9).
       01  WS-SIGN             PIC S9.
       01  WS-WANT             PIC S9(18).
       01  WS-REMAIN           PIC S9(18).
       01  WS-MODE             PIC S9(18).
       01  WS-BD               PIC 9.
       01  WS-DAY              PIC S9(9).
       01  WS-T                PIC S9(9).
       01  WS-TA               PIC S9(9).
       01  WS-TB               PIC S9(9).
       01  WS-NP               PIC 9(3).
       01  WS-PER-T.
           05  WS-PER          OCCURS 30 TIMES.
               10  WS-PS       PIC 9(5).
               10  WS-PE       PIC 9(5).
       01  WS-HM               PIC S9(5).
       01  WS-HMS              PIC X(5).
       01  WS-ALLOW24          PIC 9.
       01  WS-DTN              PIC S9(9).
       01  WS-DTM              PIC S9(5).
       01  WS-DTSTR            PIC X(16).
       01  WS-DTSRC            PIC X(32).
       01  WS-CC               PIC 9(3).
       01  WS-CI               PIC 9(3).
       01  WS-P11              PIC 9(3).
       01  WS-LO               PIC S9(5).
       01  WS-HI               PIC S9(5).
       01  WS-START            PIC S9(5).
       01  WS-LAST-T           PIC 9.
       01  WS-WDL-V.
           05  FILLER          PIC X(3) VALUE "mon".
           05  FILLER          PIC X(3) VALUE "tue".
           05  FILLER          PIC X(3) VALUE "wed".
           05  FILLER          PIC X(3) VALUE "thu".
           05  FILLER          PIC X(3) VALUE "fri".
           05  FILLER          PIC X(3) VALUE "sat".
           05  FILLER          PIC X(3) VALUE "sun".
       01  WS-WDLT REDEFINES WS-WDL-V.
           05  WS-WDN          PIC X(3) OCCURS 7 TIMES.
       01  WS-NAMES-V.
           05  FILLER          PIC X(8) VALUE "base".
           05  FILLER          PIC X(8) VALUE "weekly".
           05  FILLER          PIC X(8) VALUE "nth".
           05  FILLER          PIC X(8) VALUE "yearly".
           05  FILLER          PIC X(8) VALUE "holiday".
           05  FILLER          PIC X(8) VALUE "dates".
           05  FILLER          PIC X(8) VALUE "work".
       01  WS-NAMES REDEFINES WS-NAMES-V.
           05  WS-NAME         PIC X(8) OCCURS 7 TIMES.
       01  WS-BASES-V.
           05  FILLER          PIC X(4) VALUE "none".
           05  FILLER          PIC X(4) VALUE "std ".
           05  FILLER          PIC X(4) VALUE "bank".
           05  FILLER          PIC X(4) VALUE "gov ".
       01  WS-BASES REDEFINES WS-BASES-V.
           05  WS-BASEN        PIC X(4) OCCURS 4 TIMES.
       01  WS-FOUND            PIC 9.
       01  WS-BA               PIC S9(9).
       01  WS-BB               PIC S9(9).
       01  WS-Z                PIC S9(5).
       01  WS-Z2               PIC S9(5).
       01  WS-FOUND-B          PIC 9.
       01  WS-HAS2             PIC 9.
       01  WS-DOT              PIC S9(5).
       01  WS-S1               PIC S9(5).
       01  WS-S2               PIC S9(5).
       01  WS-L1               PIC S9(5).
       01  WS-L2               PIC S9(5).
       01  WS-PS1              PIC S9(5).
       01  WS-PL1              PIC S9(5).
       01  WS-MDK              PIC 9(4).
       01  WS-FIRSTP           PIC 9.
       01  WS-FIRSTI           PIC 9.
       01  WS-SC               PIC S9(9).
       01  WS-SI               PIC S9(5).
       01  WS-NN2              PIC S9(9).
       01  WS-YM1              PIC S9(9).
       01  WS-YM2              PIC S9(9).
       01  WS-TXT              PIC X(12).
       01  WS-TXL              PIC 9(2).
       LINKAGE SECTION.
       COPY UFDCPRM.
       PROCEDURE DIVISION USING UF-DCP.
       MAIN-PARA.
           MOVE 0 TO DCP-RC
           MOVE 0 TO DCP-RF
           MOVE 0 TO DCP-RN
           MOVE 0 TO DCP-RD
           MOVE 0 TO DCP-RSL
           MOVE 0 TO DCP-WSET
           MOVE 0 TO DCP-WLEN
           MOVE SPACES TO DCP-RS
           GO TO F-01 F-02 F-03 F-04 F-05 F-06 F-07 F-08 F-09 F-10
                 F-11 F-12 F-13 F-14 F-15 DEPENDING ON DCP-FN
           MOVE -9 TO DCP-RC
           GOBACK.

      *---------------------------------------------------------------
       F-01.
           PERFORM P-PARSE
           PERFORM P-NORMTEXT
           GOBACK.

       F-02.
           PERFORM P-ORD1
           PERFORM P-PARSE
           MOVE WS-N1 TO WS-N
           PERFORM P-CLOSED THRU P-CLOSED-X
           IF WS-CLOSED = 0
               MOVE 1 TO DCP-RF
           END-IF
           GOBACK.

       F-03.
           PERFORM P-ORD1
           PERFORM P-PARSE
           MOVE WS-N1 TO WS-N
           PERFORM P-CLOSED THRU P-CLOSED-X
           IF WS-CLOSED = 1
               MOVE 1 TO DCP-RF
               PERFORM P-REASON
           END-IF
           GOBACK.

       F-04.
           PERFORM P-ORD1
           PERFORM P-PARSE
           MOVE WS-N1 TO WS-CUR
           MOVE 1 TO WS-DIRN
           PERFORM P-STEP THRU P-STEP-X
           MOVE WS-RES TO WS-NN
           PERFORM P-OUTORD
           GOBACK.

       F-05.
           PERFORM P-ORD1
           PERFORM P-PARSE
           MOVE WS-N1 TO WS-CUR
           MOVE -1 TO WS-DIRN
           PERFORM P-STEP THRU P-STEP-X
           MOVE WS-RES TO WS-NN
           PERFORM P-OUTORD
           GOBACK.

       F-06.
           PERFORM P-ORD1
           PERFORM P-PARSE
           IF DCP-I (1) >= 0
               MOVE 1 TO WS-DIRN
               MOVE DCP-I (1) TO WS-WANT
           ELSE
               MOVE -1 TO WS-DIRN
               COMPUTE WS-WANT = 0 - DCP-I (1)
           END-IF
           MOVE WS-N1 TO WS-CUR
           PERFORM VARYING WS-CNT FROM 1 BY 1 UNTIL WS-CNT > WS-WANT
               PERFORM P-STEP THRU P-STEP-X
               MOVE WS-RES TO WS-CUR
      *        日付の範囲（通日 1〜約 365 万）を出たら、これ以上数えても
      *        範囲外のまま（巨大な日数で何十億回も回らないように打ち切る）
               IF WS-CUR > 4000000 OR WS-CUR < -1000000
                   MOVE WS-WANT TO WS-CNT
               END-IF
           END-PERFORM
           MOVE WS-CUR TO WS-NN
           PERFORM P-OUTORD
           GOBACK.

       F-07.
           PERFORM P-ORD1
           IF DCP-I (1) < 0 OR DCP-I (1) > 4
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-PARSE
           MOVE DCP-I (1) TO WS-MODE
           MOVE WS-N1 TO WS-NN
           IF WS-MODE NOT = 0
               MOVE WS-N1 TO WS-N
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 1
                   PERFORM P-ADJUST
               END-IF
           END-IF
           PERFORM P-OUTORD
           GOBACK.

       F-08.
           PERFORM P-ORD1
           PERFORM P-ORD2
           PERFORM P-PARSE
           MOVE 1 TO WS-SIGN
           MOVE WS-N1 TO WS-TA
           MOVE WS-N2 TO WS-TB
           IF WS-TA > WS-TB
               MOVE WS-N2 TO WS-TA
               MOVE WS-N1 TO WS-TB
               MOVE -1 TO WS-SIGN
           END-IF
           MOVE 0 TO WS-CNT
           PERFORM VARYING WS-N FROM WS-TA BY 1 UNTIL WS-N > WS-TB
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 0
                   ADD 1 TO WS-CNT
               END-IF
           END-PERFORM
           COMPUTE DCP-RI (1) = WS-CNT * WS-SIGN
           GOBACK.

       F-09.
           PERFORM P-ORD1
           PERFORM P-ORD2
           PERFORM P-PARSE
           MOVE 0 TO DCP-RN
           PERFORM VARYING WS-N FROM WS-N1 BY 1 UNTIL WS-N > WS-N2
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 0
                   ADD 1 TO DCP-RN
                   IF DCP-RN > 3700
                       MOVE 0 TO DCP-RN
                       MOVE "HK-CALC-0009" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO DCP-RC
                       GOBACK
                   END-IF
                   CALL 'UFDCDAT' USING WS-N DCP-LD (DCP-RN) WS-RC
               END-IF
           END-PERFORM
           GOBACK.

       F-10.
           PERFORM P-ORD1
           PERFORM P-ORD2
           PERFORM P-PARSE
           MOVE 0 TO DCP-RN
           PERFORM VARYING WS-N FROM WS-N1 BY 1 UNTIL WS-N > WS-N2
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 1
                   ADD 1 TO DCP-RN
                   IF DCP-RN > 3700
                       MOVE 0 TO DCP-RN
                       MOVE "HK-CALC-0009" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO DCP-RC
                       GOBACK
                   END-IF
                   MOVE DCP-RN TO WS-I
                   MOVE SPACES TO DCP-ROW (WS-I)
                   MOVE WS-N TO WS-NN
                   PERFORM P-FROM
                   STRING WS-FY "-" WS-FM "-" WS-FD DELIMITED BY SIZE
                       INTO DCP-C1 (WS-I)
                   PERFORM P-REASON
                   MOVE DCP-RS (1:DCP-RSL) TO DCP-C2 (WS-I)
               END-IF
           END-PERFORM
           MOVE 0 TO DCP-RSL
           GOBACK.

       F-11.
           PERFORM P-PARSE
           PERFORM P-MONTH
           MOVE 0 TO WS-CNT
           PERFORM VARYING WS-I FROM 0 BY 1 UNTIL WS-I >= WS-DIM
               COMPUTE WS-N = WS-N1 + WS-I
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 0
                   ADD 1 TO WS-CNT
               END-IF
           END-PERFORM
           MOVE WS-CNT TO DCP-RI (1)
           GOBACK.

       F-12.
           PERFORM P-PARSE
           MOVE DCP-I (3) TO WS-A
           PERFORM P-NTHBD
           GOBACK.

       F-13.
           PERFORM P-PARSE
           MOVE -1 TO WS-A
           PERFORM P-NTHBD
           GOBACK.

       F-14.
           PERFORM P-DT1
           IF DCP-I (1) < 0
               MOVE "HK-CAL-0009" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-HOURS
           PERFORM P-PARSE
           MOVE WS-DTN TO WS-DAY
           MOVE WS-DTM TO WS-T
           MOVE WS-DTN TO WS-N
           PERFORM P-CLOSED THRU P-CLOSED-X
           IF WS-CLOSED = 1
               MOVE WS-DAY TO WS-CUR
               MOVE 1 TO WS-DIRN
               PERFORM P-STEP THRU P-STEP-X
               MOVE WS-RES TO WS-DAY
               MOVE 0 TO WS-T
           END-IF
           MOVE DCP-I (1) TO WS-REMAIN
           MOVE 0 TO WS-LAST-T
           PERFORM UNTIL WS-LAST-T = 1
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-NP
                         OR WS-LAST-T = 1
                   IF WS-PE (WS-K) > WS-T
                       IF WS-PS (WS-K) > WS-T
                           MOVE WS-PS (WS-K) TO WS-START
                       ELSE
                           MOVE WS-T TO WS-START
                       END-IF
                       COMPUTE WS-A = WS-PE (WS-K) - WS-START
                       IF WS-REMAIN <= WS-A
                           COMPUTE WS-A = WS-START + WS-REMAIN
                           PERFORM P-PUTDT
                           MOVE 1 TO WS-LAST-T
                       ELSE
                           SUBTRACT WS-A FROM WS-REMAIN
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-LAST-T = 0
                   MOVE WS-DAY TO WS-CUR
                   MOVE 1 TO WS-DIRN
                   PERFORM P-STEP THRU P-STEP-X
                   MOVE WS-RES TO WS-DAY
                   MOVE 0 TO WS-T
               END-IF
           END-PERFORM
           GOBACK.

       F-15.
           PERFORM P-DT1
           MOVE WS-DTN TO WS-BA
           MOVE WS-DTM TO WS-LO
           PERFORM P-DT2
           MOVE WS-DTN TO WS-BB
           MOVE WS-DTM TO WS-HI
           PERFORM P-HOURS
           PERFORM P-PARSE
           MOVE 1 TO WS-SIGN
           IF WS-BA > WS-BB OR (WS-BA = WS-BB AND WS-LO > WS-HI)
               MOVE WS-BA TO WS-T
               MOVE WS-LO TO WS-W
               MOVE WS-BB TO WS-BA
               MOVE WS-HI TO WS-LO
               MOVE WS-T TO WS-BB
               MOVE WS-W TO WS-HI
               MOVE -1 TO WS-SIGN
           END-IF
           MOVE 0 TO WS-CNT
           PERFORM VARYING WS-N FROM WS-BA BY 1 UNTIL WS-N > WS-BB
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 0
                   MOVE 0 TO WS-MA
                   MOVE 1440 TO WS-MB
                   IF WS-N = WS-BA
                       MOVE WS-LO TO WS-MA
                   END-IF
                   IF WS-N = WS-BB
                       MOVE WS-HI TO WS-MB
                   END-IF
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-NP
                       IF WS-PE (WS-K) < WS-MB
                           MOVE WS-PE (WS-K) TO WS-RA
                       ELSE
                           MOVE WS-MB TO WS-RA
                       END-IF
                       IF WS-PS (WS-K) > WS-MA
                           MOVE WS-PS (WS-K) TO WS-RB
                       ELSE
                           MOVE WS-MA TO WS-RB
                       END-IF
                       IF WS-RA > WS-RB
                           COMPUTE WS-CNT = WS-CNT + WS-RA - WS-RB
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM
           COMPUTE DCP-RI (1) = WS-CNT * WS-SIGN
           GOBACK.

      *===============================================================
      * 部品
      *===============================================================
      *    D1・D2 → WS-N1・WS-N2（通日）。誤りは戻る
       P-ORD1.
           CALL 'UFDCORD' USING DCP-D (1) WS-N1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF.

       P-ORD2.
           CALL 'UFDCORD' USING DCP-D (2) WS-N2 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF.

      *    WS-NN（通日）→ 結果の日付（範囲外は -1）
       P-OUTORD.
           CALL 'UFDCDAT' USING WS-NN DCP-RD DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF.

      *    WS-NN（通日）→ WS-FY・WS-FM・WS-FD
       P-FROM.
           CALL 'UFDCDAT' USING WS-NN WS-P1 WS-RC
           DIVIDE WS-P1 BY 10000 GIVING WS-FY REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-FM REMAINDER WS-FD.

      *    WS-Y・WS-M・WS-D → WS-NN（通日）
       P-TOORD.
           COMPUTE WS-P1 = WS-Y * 10000 + WS-M * 100 + WS-D
           CALL 'UFDCORD' USING WS-P1 WS-NN WS-RC.

      *    定義の誤りの場所（WS-WNAME の先頭 WS-WNL バイト・WS-WIDX）
      *    を入れて INVALID で戻る。WS-WIDX が 0 なら名前だけ
       P-BAD.
           MOVE SPACES TO DCP-WHERE
           MOVE 0 TO DCP-WLEN
           IF WS-WNL > 4100
               MOVE 4100 TO WS-WNL
           END-IF
           IF WS-WNL > 0
               MOVE WS-WNAME (1:WS-WNL) TO DCP-WHERE (1:WS-WNL)
           END-IF
           MOVE WS-WNL TO DCP-WLEN
           IF WS-WIDX > 0
               ADD 1 TO DCP-WLEN
               MOVE ":" TO DCP-WHERE (DCP-WLEN:1)
               MOVE WS-WIDX TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-NUMTOWHERE
           END-IF
           MOVE 1 TO DCP-WSET
           MOVE -2 TO DCP-RC
           GOBACK.

      *    WS-NUMV を 10 進にして DCP-WHERE の後ろに足す
       P-NUMTOWHERE.
           MOVE WS-NUMV TO WS-NED
           MOVE 1 TO WS-W
           PERFORM UNTIL WS-W >= 9 OR WS-NED (WS-W:1) NOT = "0"
               ADD 1 TO WS-W
           END-PERFORM
           COMPUTE WS-J = 10 - WS-W
           MOVE WS-NED (WS-W:WS-J) TO DCP-WHERE (DCP-WLEN + 1:WS-J)
           ADD WS-J TO DCP-WLEN.

      *---------------------------------------------------------------
      * 定義を読む
      *---------------------------------------------------------------
       P-PARSE.
           MOVE 0 TO WS-CAL-BASE
           MOVE 0 TO WS-CAL-HOL
           MOVE 0 TO WS-NNTH WS-NYR WS-NDT WS-NWK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 7
               MOVE 0 TO WS-SEEN (WS-I)
               MOVE 0 TO WS-WEEKLY (WS-I)
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 70
               MOVE 0 TO WS-NTH (WS-I)
           END-PERFORM
      *    空白（半角・タブ・改行・全角空白）を取り除く
           MOVE SPACES TO WS-S
           MOVE 0 TO WS-SL
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > DCP-CALL
               COMPUTE WS-LEAD = FUNCTION ORD (DCP-CAL (WS-I:1)) - 1
               IF ((WS-LEAD >= 129 AND WS-LEAD <= 159)
                   OR (WS-LEAD >= 224 AND WS-LEAD <= 252))
                  AND WS-I < DCP-CALL
                   COMPUTE WS-TRAIL =
                       FUNCTION ORD (DCP-CAL (WS-I + 1:1)) - 1
                   IF NOT (WS-LEAD = 129 AND WS-TRAIL = 64)
                       ADD 1 TO WS-SL
                       MOVE DCP-CAL (WS-I:2) TO WS-S (WS-SL:2)
                       ADD 1 TO WS-SL
                   END-IF
                   ADD 2 TO WS-I
               ELSE
                   IF WS-LEAD NOT = 32 AND WS-LEAD NOT = 9
                      AND WS-LEAD NOT = 10 AND WS-LEAD NOT = 13
                       ADD 1 TO WS-SL
                       MOVE DCP-CAL (WS-I:1) TO WS-S (WS-SL:1)
                   END-IF
                   ADD 1 TO WS-I
               END-IF
           END-PERFORM
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-P > WS-SL + 1
               MOVE WS-P TO WS-E
               PERFORM UNTIL WS-E > WS-SL OR WS-S (WS-E:1) = ";"
                   ADD 1 TO WS-E
               END-PERFORM
               COMPUTE WS-SEGL = WS-E - WS-P
               IF WS-SEGL > 0
                   PERFORM P-SEG
               END-IF
               COMPUTE WS-P = WS-E + 1
           END-PERFORM
           IF WS-CAL-BASE NOT = 0 OR WS-CAL-HOL = 1
               MOVE 1 TO WS-USEHOL
           ELSE
               MOVE 0 TO WS-USEHOL
           END-IF.

      *    1 つの区切り（WS-S の WS-P から WS-SEGL バイト）
       P-SEG.
           MOVE 0 TO WS-EQ
           PERFORM VARYING WS-I FROM WS-P BY 1
                   UNTIL WS-I >= WS-P + WS-SEGL OR WS-EQ > 0
               IF WS-S (WS-I:1) = "="
                   MOVE WS-I TO WS-EQ
               END-IF
           END-PERFORM
           IF WS-EQ > 0
               COMPUTE WS-NAMEL = WS-EQ - WS-P
               COMPUTE WS-VS = WS-EQ + 1
               COMPUTE WS-VL = WS-P + WS-SEGL - WS-EQ - 1
           ELSE
               MOVE WS-SEGL TO WS-NAMEL
               COMPUTE WS-VS = WS-P + WS-SEGL
               MOVE 0 TO WS-VL
           END-IF
           MOVE SPACES TO WS-WNAME
           IF WS-NAMEL > 0
               MOVE WS-S (WS-P:WS-NAMEL) TO WS-WNAME (1:WS-NAMEL)
           END-IF
           MOVE WS-NAMEL TO WS-WNL
           MOVE 0 TO WS-WIDX
           MOVE 0 TO WS-K
           PERFORM VARYING WS-Q FROM 1 BY 1 UNTIL WS-Q > 7
               IF WS-NAMEL = FUNCTION LENGTH (FUNCTION TRIM
                      (WS-NAME (WS-Q)))
                  AND WS-WNAME (1:WS-NAMEL) = WS-NAME (WS-Q)
                      (1:WS-NAMEL)
                   MOVE WS-Q TO WS-K
               END-IF
           END-PERFORM
           IF WS-K = 0
               MOVE "HK-CAL-0001" TO UF-LAST-ERROR-CODE
               PERFORM P-BAD
           END-IF
           IF WS-SEEN (WS-K) = 1
               MOVE "HK-CAL-0001" TO UF-LAST-ERROR-CODE
               PERFORM P-BAD
           END-IF
           MOVE 1 TO WS-SEEN (WS-K)
           IF WS-EQ = 0
               MOVE "HK-CAL-0002" TO UF-LAST-ERROR-CODE
               PERFORM P-BAD
           END-IF
           EVALUATE WS-K
           WHEN 1
               MOVE 0 TO WS-FOUND-B
               PERFORM VARYING WS-Q FROM 1 BY 1 UNTIL WS-Q > 4
                   IF WS-VL = FUNCTION LENGTH (FUNCTION TRIM
                          (WS-BASEN (WS-Q)))
                      AND WS-S (WS-VS:WS-VL) = WS-BASEN (WS-Q) (1:WS-VL)
                       COMPUTE WS-CAL-BASE = WS-Q - 1
                       MOVE 1 TO WS-FOUND-B
                   END-IF
               END-PERFORM
               IF WS-FOUND-B = 0
                   MOVE "HK-CAL-0003" TO UF-LAST-ERROR-CODE
                   PERFORM P-BAD
               END-IF
           WHEN 5
               IF WS-VL = 2 AND WS-S (WS-VS:2) = "jp"
                   MOVE 1 TO WS-CAL-HOL
               ELSE
                   IF WS-VL = 4 AND WS-S (WS-VS:4) = "none"
                       MOVE 0 TO WS-CAL-HOL
                   ELSE
                       MOVE "HK-CAL-0003" TO UF-LAST-ERROR-CODE
                       PERFORM P-BAD
                   END-IF
               END-IF
           WHEN OTHER
               IF WS-VL > 0
                   PERFORM P-ITEMS
               END-IF
           END-EVALUATE.

      *    値（WS-VS から WS-VL バイト）を , で分けて 1 つずつ読む
       P-ITEMS.
           MOVE WS-VS TO WS-IS
           MOVE 0 TO WS-IDX
           COMPUTE WS-L = WS-VS + WS-VL
           PERFORM UNTIL WS-IS > WS-L
               MOVE WS-IS TO WS-IE
               PERFORM UNTIL WS-IE >= WS-L OR WS-S (WS-IE:1) = ","
                   ADD 1 TO WS-IE
               END-PERFORM
      *        項目は WS-IS から WS-IE - 1（WS-IE が , か値の終わりの次）
               ADD 1 TO WS-IDX
               COMPUTE WS-DD = WS-IE - WS-IS
               PERFORM P-ITEM
               COMPUTE WS-IS = WS-IE + 1
           END-PERFORM.

      *    1 つの項目（WS-S の WS-IS から WS-DD バイト。WS-IDX 番目）
       P-ITEM.
           MOVE SPACES TO WS-WNAME
           MOVE WS-IDX TO WS-WIDX
           EVALUATE WS-K
           WHEN 2
               MOVE "weekly" TO WS-WNAME
               MOVE 6 TO WS-WNL
               MOVE 0 TO WS-OK
               IF WS-DD = 3
                   PERFORM VARYING WS-Q FROM 1 BY 1 UNTIL WS-Q > 7
                       IF WS-S (WS-IS:3) = WS-WDN (WS-Q)
                           MOVE 1 TO WS-WEEKLY (WS-Q)
                           MOVE 1 TO WS-OK
                       END-IF
                   END-PERFORM
               END-IF
               IF WS-OK = 0
                   MOVE "HK-CAL-0004" TO UF-LAST-ERROR-CODE
                   PERFORM P-BAD
               END-IF
           WHEN 3
               MOVE "nth" TO WS-WNAME
               MOVE 3 TO WS-WNL
               MOVE 0 TO WS-OK
               MOVE 0 TO WS-KK
               IF WS-DD = 4 OR WS-DD = 5
                   MOVE 0 TO WS-Q
                   PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 7
                       IF WS-S (WS-IS + WS-DD - 3:3) = WS-WDN (WS-W)
                           MOVE WS-W TO WS-Q
                       END-IF
                   END-PERFORM
                   IF WS-Q > 0
                       IF WS-DD = 4
                           IF WS-S (WS-IS:1) >= "1"
                              AND WS-S (WS-IS:1) <= "5"
                               MOVE WS-S (WS-IS:1) TO WS-B1
                               COMPUTE WS-KK = WS-B1 + 5
                               MOVE 1 TO WS-OK
                           END-IF
                       ELSE
                           IF WS-S (WS-IS:1) = "-"
                              AND WS-S (WS-IS + 1:1) >= "1"
                              AND WS-S (WS-IS + 1:1) <= "5"
                               MOVE WS-S (WS-IS + 1:1) TO WS-B1
                               COMPUTE WS-KK = 6 - WS-B1
                               MOVE 1 TO WS-OK
                           END-IF
                       END-IF
                   END-IF
               END-IF
               IF WS-OK = 0
                   MOVE "HK-CAL-0004" TO UF-LAST-ERROR-CODE
                   PERFORM P-BAD
               END-IF
               COMPUTE WS-J = (WS-Q - 1) * 10 + WS-KK
               IF WS-NTH (WS-J) = 0
                   MOVE 1 TO WS-NTH (WS-J)
                   ADD 1 TO WS-NNTH
               END-IF
           WHEN 4
               MOVE "yearly" TO WS-WNAME
               MOVE 6 TO WS-WNL
               PERFORM P-SPLIT
               PERFORM P-PARSEMD1
               MOVE WS-MDK TO WS-KEYA
               IF WS-HAS2 = 1
                   PERFORM P-PARSEMD2
                   MOVE WS-MDK TO WS-KEYB
               ELSE
                   MOVE WS-KEYA TO WS-KEYB
               END-IF
               PERFORM P-ADDYR THRU P-ADDYR-X
           WHEN OTHER
               IF WS-K = 6
                   MOVE "dates" TO WS-WNAME
                   MOVE 5 TO WS-WNL
               ELSE
                   MOVE "work" TO WS-WNAME
                   MOVE 4 TO WS-WNL
               END-IF
               PERFORM P-SPLIT
               PERFORM P-PARSEISO1
               MOVE WS-RA TO WS-TA
               IF WS-HAS2 = 1
                   PERFORM P-PARSEISO2
                   MOVE WS-RA TO WS-TB
               ELSE
                   MOVE WS-TA TO WS-TB
               END-IF
               IF WS-TA > WS-TB
                   MOVE "HK-CAL-0006" TO UF-LAST-ERROR-CODE
                   PERFORM P-BAD
               END-IF
               PERFORM P-ADDRNG THRU P-ADDRNG-X
           END-EVALUATE.

      *    項目を ".." で分ける → WS-HAS2・1 つめ（WS-IS・WS-L1）・
      *    2 つめ（WS-S2・WS-L2）。3 つ以上に分かれるなら誤り
       P-SPLIT.
           MOVE 0 TO WS-HAS2
           MOVE WS-IS TO WS-S1
           MOVE WS-DD TO WS-L1
           MOVE 0 TO WS-DOT
           PERFORM VARYING WS-W FROM WS-IS BY 1
                   UNTIL WS-W >= WS-IS + WS-DD - 1 OR WS-DOT > 0
               IF WS-S (WS-W:2) = ".."
                   MOVE WS-W TO WS-DOT
               END-IF
           END-PERFORM
           IF WS-DOT > 0
               MOVE 1 TO WS-HAS2
               COMPUTE WS-L1 = WS-DOT - WS-IS
               COMPUTE WS-S2 = WS-DOT + 2
               COMPUTE WS-L2 = WS-IS + WS-DD - WS-S2
               PERFORM VARYING WS-W FROM WS-S2 BY 1
                       UNTIL WS-W >= WS-S2 + WS-L2 - 1
                   IF WS-S (WS-W:2) = ".."
                       IF WS-K = 4
                           MOVE "HK-CAL-0005" TO UF-LAST-ERROR-CODE
                       ELSE
                           MOVE "HK-CAL-0006" TO UF-LAST-ERROR-CODE
                       END-IF
                       PERFORM P-BAD
                   END-IF
               END-PERFORM
           END-IF.

      *    MM-DD（1 つめ・2 つめ）→ WS-MDK（月 * 100 + 日）。誤りは P-BAD
       P-PARSEMD1.
           MOVE WS-S1 TO WS-PS1
           MOVE WS-L1 TO WS-PL1
           PERFORM P-PARSEMD.

       P-PARSEMD2.
           MOVE WS-S2 TO WS-PS1
           MOVE WS-L2 TO WS-PL1
           PERFORM P-PARSEMD.

       P-PARSEMD.
           MOVE 0 TO WS-OK
           IF WS-PL1 = 5
               IF WS-S (WS-PS1 + 2:1) = "-"
                  AND WS-S (WS-PS1:2) IS NUMERIC
                  AND WS-S (WS-PS1 + 3:2) IS NUMERIC
                   MOVE WS-S (WS-PS1:2) TO WS-MA
                   MOVE WS-S (WS-PS1 + 3:2) TO WS-MB
                   IF WS-MA >= 1 AND WS-MA <= 12 AND WS-MB >= 1
                       MOVE 2000 TO WS-Y
                       MOVE WS-MA TO WS-M
                       PERFORM P-DIM
                       IF WS-MB <= WS-DIM
                           MOVE 1 TO WS-OK
                       END-IF
                   END-IF
               END-IF
           END-IF
           IF WS-OK = 0
               MOVE "HK-CAL-0005" TO UF-LAST-ERROR-CODE
               PERFORM P-BAD
           END-IF
           COMPUTE WS-MDK = WS-MA * 100 + WS-MB.

      *    YYYY-MM-DD（1 つめ・2 つめ）→ WS-RA（通日）。誤りは P-BAD
       P-PARSEISO1.
           MOVE WS-S1 TO WS-PS1
           MOVE WS-L1 TO WS-PL1
           PERFORM P-PARSEISO.

       P-PARSEISO2.
           MOVE WS-S2 TO WS-PS1
           MOVE WS-L2 TO WS-PL1
           PERFORM P-PARSEISO.

       P-PARSEISO.
           MOVE 0 TO WS-OK
           IF WS-PL1 = 10
               IF WS-S (WS-PS1 + 4:1) = "-"
                  AND WS-S (WS-PS1 + 7:1) = "-"
                  AND WS-S (WS-PS1:4) IS NUMERIC
                  AND WS-S (WS-PS1 + 5:2) IS NUMERIC
                  AND WS-S (WS-PS1 + 8:2) IS NUMERIC
                   MOVE WS-S (WS-PS1:4) TO WS-FY
                   MOVE WS-S (WS-PS1 + 5:2) TO WS-FM
                   MOVE WS-S (WS-PS1 + 8:2) TO WS-FD
                   COMPUTE WS-P1 = WS-FY * 10000 + WS-FM * 100 + WS-FD
                   CALL 'UFDCORD' USING WS-P1 WS-RA WS-RC
                   IF WS-RC = 0
                       MOVE 1 TO WS-OK
                   END-IF
               END-IF
           END-IF
           IF WS-OK = 0
               MOVE "HK-CAL-0006" TO UF-LAST-ERROR-CODE
               PERFORM P-BAD
           END-IF.

      *    yearly の (WS-KEYA, WS-KEYB) を並べて足す（同じものは足さない）
       P-ADDYR.
           COMPUTE WS-KEYA = WS-KEYA * 10000 + WS-KEYB
           MOVE 1 TO WS-INS
           PERFORM UNTIL WS-INS > WS-NYR
               COMPUTE WS-KEYB = WS-YRA (WS-INS) * 10000
                   + WS-YRB (WS-INS)
               IF WS-KEYB >= WS-KEYA
                   EXIT PERFORM
               END-IF
               ADD 1 TO WS-INS
           END-PERFORM
           IF WS-INS <= WS-NYR
               IF WS-KEYB = WS-KEYA
                   GO TO P-ADDYR-X
               END-IF
           END-IF
           IF WS-NYR >= 400
               MOVE -5 TO DCP-RC
               GOBACK
           END-IF
           PERFORM VARYING WS-W FROM WS-NYR BY -1 UNTIL WS-W < WS-INS
               MOVE WS-YR (WS-W) TO WS-YR (WS-W + 1)
           END-PERFORM
           DIVIDE WS-KEYA BY 10000 GIVING WS-YRA (WS-INS)
               REMAINDER WS-YRB (WS-INS)
           ADD 1 TO WS-NYR.
       P-ADDYR-X.
           EXIT.

      *    dates（WS-K=6）か work の (WS-TA, WS-TB) を並べて足す
       P-ADDRNG.
           IF WS-K = 6
               MOVE WS-NDT TO WS-CNT
           ELSE
               MOVE WS-NWK TO WS-CNT
           END-IF
           MOVE 1 TO WS-INS
           MOVE 0 TO WS-FOUND
           PERFORM UNTIL WS-INS > WS-CNT OR WS-FOUND = 1
               IF WS-K = 6
                   MOVE WS-DTA (WS-INS) TO WS-RA
                   MOVE WS-DTB (WS-INS) TO WS-RB
               ELSE
                   MOVE WS-WKA (WS-INS) TO WS-RA
                   MOVE WS-WKB (WS-INS) TO WS-RB
               END-IF
               IF WS-RA > WS-TA OR (WS-RA = WS-TA AND WS-RB >= WS-TB)
                   MOVE 1 TO WS-FOUND
               ELSE
                   ADD 1 TO WS-INS
               END-IF
           END-PERFORM
           IF WS-FOUND = 1
               IF WS-RA = WS-TA AND WS-RB = WS-TB
                   GO TO P-ADDRNG-X
               END-IF
           END-IF
           IF WS-CNT >= 400
               MOVE -5 TO DCP-RC
               GOBACK
           END-IF
           IF WS-K = 6
               PERFORM VARYING WS-W FROM WS-CNT BY -1
                       UNTIL WS-W < WS-INS
                   MOVE WS-DTR (WS-W) TO WS-DTR (WS-W + 1)
               END-PERFORM
               MOVE WS-TA TO WS-DTA (WS-INS)
               MOVE WS-TB TO WS-DTB (WS-INS)
               ADD 1 TO WS-NDT
           ELSE
               PERFORM VARYING WS-W FROM WS-CNT BY -1
                       UNTIL WS-W < WS-INS
                   MOVE WS-WKR (WS-W) TO WS-WKR (WS-W + 1)
               END-PERFORM
               MOVE WS-TA TO WS-WKA (WS-INS)
               MOVE WS-TB TO WS-WKB (WS-INS)
               ADD 1 TO WS-NWK
           END-IF.
       P-ADDRNG-X.
           EXIT.

      *---------------------------------------------------------------
      * 決まった形の文字列（normalize）
      *---------------------------------------------------------------
       P-AP.
           MOVE WS-TXT (1:WS-TXL) TO DCP-RS (DCP-RSL + 1:WS-TXL)
           ADD WS-TXL TO DCP-RSL.

       P-SEMI.
           IF WS-FIRSTP = 1
               MOVE ";" TO WS-TXT
               MOVE 1 TO WS-TXL
               PERFORM P-AP
           END-IF
           MOVE 1 TO WS-FIRSTP.

       P-COMMA.
           IF WS-FIRSTI = 1
               MOVE "," TO WS-TXT
               MOVE 1 TO WS-TXL
               PERFORM P-AP
           END-IF
           MOVE 1 TO WS-FIRSTI.

      *    WS-NUMV を 10 進で足す（WS-WID 桁。0 は最小の桁）
       P-APNUM.
           MOVE WS-NUMV TO WS-NED
           MOVE 1 TO WS-Z
           IF WS-WID = 0
               PERFORM UNTIL WS-Z >= 9 OR WS-NED (WS-Z:1) NOT = "0"
                   ADD 1 TO WS-Z
               END-PERFORM
           ELSE
               COMPUTE WS-Z = 10 - WS-WID
           END-IF
           COMPUTE WS-Z2 = 10 - WS-Z
           MOVE WS-NED (WS-Z:WS-Z2) TO DCP-RS (DCP-RSL + 1:WS-Z2)
           ADD WS-Z2 TO DCP-RSL.

      *    WS-KEYA（月 * 100 + 日）を MM-DD で足す
       P-APMD.
           DIVIDE WS-KEYA BY 100 GIVING WS-NUMV REMAINDER WS-KK
           MOVE 2 TO WS-WID
           PERFORM P-APNUM
           MOVE "-" TO WS-TXT
           MOVE 1 TO WS-TXL
           PERFORM P-AP
           MOVE WS-KK TO WS-NUMV
           PERFORM P-APNUM.

      *    通日 WS-NN を YYYY-MM-DD で足す
       P-APDATE.
           PERFORM P-FROM
           MOVE WS-FY TO WS-NUMV
           MOVE 4 TO WS-WID
           PERFORM P-APNUM
           MOVE "-" TO WS-TXT
           MOVE 1 TO WS-TXL
           PERFORM P-AP
           MOVE WS-FM TO WS-NUMV
           MOVE 2 TO WS-WID
           PERFORM P-APNUM
           MOVE "-" TO WS-TXT
           MOVE 1 TO WS-TXL
           PERFORM P-AP
           MOVE WS-FD TO WS-NUMV
           PERFORM P-APNUM.

       P-NORMTEXT.
           MOVE 0 TO WS-FIRSTP
           MOVE 0 TO DCP-RSL
           IF WS-SEEN (1) = 1
               PERFORM P-SEMI
               MOVE "base=" TO WS-TXT
               MOVE 5 TO WS-TXL
               PERFORM P-AP
               MOVE WS-BASEN (WS-CAL-BASE + 1) TO WS-TXT
               MOVE FUNCTION LENGTH (FUNCTION TRIM
                   (WS-BASEN (WS-CAL-BASE + 1))) TO WS-TXL
               PERFORM P-AP
           END-IF
           MOVE 0 TO WS-FOUND
           PERFORM VARYING WS-Q FROM 1 BY 1 UNTIL WS-Q > 7
               IF WS-WEEKLY (WS-Q) = 1
                   MOVE 1 TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = 1
               PERFORM P-SEMI
               MOVE "weekly=" TO WS-TXT
               MOVE 7 TO WS-TXL
               PERFORM P-AP
               MOVE 0 TO WS-FIRSTI
               PERFORM VARYING WS-Q FROM 1 BY 1 UNTIL WS-Q > 7
                   IF WS-WEEKLY (WS-Q) = 1
                       PERFORM P-COMMA
                       MOVE WS-WDN (WS-Q) TO WS-TXT
                       MOVE 3 TO WS-TXL
                       PERFORM P-AP
                   END-IF
               END-PERFORM
           END-IF
           IF WS-NNTH > 0
               PERFORM P-SEMI
               MOVE "nth=" TO WS-TXT
               MOVE 4 TO WS-TXL
               PERFORM P-AP
               MOVE 0 TO WS-FIRSTI
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 70
                   IF WS-NTH (WS-J) = 1
                       PERFORM P-COMMA
                       COMPUTE WS-Q = (WS-J - 1) / 10 + 1
                       COMPUTE WS-KK = FUNCTION MOD (WS-J - 1, 10) + 1
                       IF WS-KK <= 5
                           MOVE "-" TO WS-TXT
                           MOVE 1 TO WS-TXL
                           PERFORM P-AP
                           COMPUTE WS-NUMV = 6 - WS-KK
                       ELSE
                           COMPUTE WS-NUMV = WS-KK - 5
                       END-IF
                       MOVE 0 TO WS-WID
                       PERFORM P-APNUM
                       MOVE WS-WDN (WS-Q) TO WS-TXT
                       MOVE 3 TO WS-TXL
                       PERFORM P-AP
                   END-IF
               END-PERFORM
           END-IF
           IF WS-NYR > 0
               PERFORM P-SEMI
               MOVE "yearly=" TO WS-TXT
               MOVE 7 TO WS-TXL
               PERFORM P-AP
               MOVE 0 TO WS-FIRSTI
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-NYR
                   PERFORM P-COMMA
                   MOVE WS-YRA (WS-J) TO WS-KEYA
                   PERFORM P-APMD
                   IF WS-YRA (WS-J) NOT = WS-YRB (WS-J)
                       MOVE ".." TO WS-TXT
                       MOVE 2 TO WS-TXL
                       PERFORM P-AP
                       MOVE WS-YRB (WS-J) TO WS-KEYA
                       PERFORM P-APMD
                   END-IF
               END-PERFORM
           END-IF
           IF WS-SEEN (5) = 1
               PERFORM P-SEMI
               IF WS-CAL-HOL = 1
                   MOVE "holiday=jp" TO WS-TXT
                   MOVE 10 TO WS-TXL
               ELSE
                   MOVE "holiday=none" TO WS-TXT
                   MOVE 12 TO WS-TXL
               END-IF
               PERFORM P-AP
           END-IF
           IF WS-NDT > 0
               PERFORM P-SEMI
               MOVE "dates=" TO WS-TXT
               MOVE 6 TO WS-TXL
               PERFORM P-AP
               MOVE 0 TO WS-FIRSTI
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-NDT
                   PERFORM P-COMMA
                   MOVE WS-DTA (WS-J) TO WS-NN
                   PERFORM P-APDATE
                   IF WS-DTA (WS-J) NOT = WS-DTB (WS-J)
                       MOVE ".." TO WS-TXT
                       MOVE 2 TO WS-TXL
                       PERFORM P-AP
                       MOVE WS-DTB (WS-J) TO WS-NN
                       PERFORM P-APDATE
                   END-IF
               END-PERFORM
           END-IF
           IF WS-NWK > 0
               PERFORM P-SEMI
               MOVE "work=" TO WS-TXT
               MOVE 5 TO WS-TXL
               PERFORM P-AP
               MOVE 0 TO WS-FIRSTI
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-NWK
                   PERFORM P-COMMA
                   MOVE WS-WKA (WS-J) TO WS-NN
                   PERFORM P-APDATE
                   IF WS-WKA (WS-J) NOT = WS-WKB (WS-J)
                       MOVE ".." TO WS-TXT
                       MOVE 2 TO WS-TXL
                       PERFORM P-AP
                       MOVE WS-WKB (WS-J) TO WS-NN
                       PERFORM P-APDATE
                   END-IF
               END-PERFORM
           END-IF.

      *---------------------------------------------------------------
      * 休みの判定
      *---------------------------------------------------------------
      *    WS-Y・WS-M → WS-DIM
       P-DIM.
           MOVE WS-Y TO WS-FY
           MOVE WS-M TO WS-FM
           CALL 'UFDCDIM' USING WS-FY WS-FM WS-FD WS-RC
           MOVE WS-FD TO WS-DIM.

      *    通日 WS-N が休みか → WS-CLOSED・WS-RCODE（理由の種類）
      *    WS-RNN・WS-RW（第 n ○曜）・WS-HNAME・WS-HLEN（祝日の名前）
      *    範囲外（祝日を使う定義の 1955~2099 年の外）は -1 で戻る
       P-CLOSED.
           MOVE 0 TO WS-CLOSED
           MOVE 0 TO WS-RCODE
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > WS-NWK
               IF WS-WKA (WS-W) <= WS-N AND WS-N <= WS-WKB (WS-W)
                   GO TO P-CLOSED-X
               END-IF
           END-PERFORM
           CALL 'UFDCDAT' USING WS-N WS-P1 WS-RC
           DIVIDE WS-P1 BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
           IF WS-USEHOL = 1 AND (WS-Y < 1955 OR WS-Y > 2099)
               MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-WD = FUNCTION MOD (WS-N - 1, 7) + 1
           IF WS-CAL-BASE NOT = 0
               IF WS-WD = 6
                   MOVE 1 TO WS-RCODE
                   GO TO P-CLOSED-Y
               END-IF
               IF WS-WD = 7
                   MOVE 2 TO WS-RCODE
                   GO TO P-CLOSED-Y
               END-IF
           END-IF
           IF WS-USEHOL = 1
               CALL 'UFDCHOL' USING WS-N WS-HNAME WS-HLEN WS-RC
               IF WS-HLEN > 0
                   MOVE 3 TO WS-RCODE
                   GO TO P-CLOSED-Y
               END-IF
           END-IF
           IF WS-CAL-BASE = 2
               IF (WS-M = 12 AND WS-D = 31) OR (WS-M = 1 AND WS-D <= 3)
                   MOVE 4 TO WS-RCODE
                   GO TO P-CLOSED-Y
               END-IF
           END-IF
           IF WS-CAL-BASE = 3
               IF (WS-M = 12 AND WS-D >= 29) OR (WS-M = 1 AND WS-D <= 3)
                   MOVE 4 TO WS-RCODE
                   GO TO P-CLOSED-Y
               END-IF
           END-IF
           IF WS-WEEKLY (WS-WD) = 1
               MOVE 5 TO WS-RCODE
               GO TO P-CLOSED-Y
           END-IF
           IF WS-NNTH > 0
               PERFORM P-DIM
               COMPUTE WS-KK = (WS-D - 1) / 7 + 1
               COMPUTE WS-BACK = (WS-DIM - WS-D) / 7 + 1
               PERFORM VARYING WS-Q FROM 1 BY 1 UNTIL WS-Q > 10
                   COMPUTE WS-J = (WS-WD - 1) * 10 + WS-Q
                   IF WS-NTH (WS-J) = 1 AND WS-RCODE = 0
                       IF WS-Q <= 5
                           COMPUTE WS-RNN = WS-Q - 6
                       ELSE
                           COMPUTE WS-RNN = WS-Q - 5
                       END-IF
                       IF WS-KK = WS-RNN OR WS-BACK = 0 - WS-RNN
                           MOVE 6 TO WS-RCODE
                           MOVE WS-WD TO WS-RW
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-RCODE = 6
                   GO TO P-CLOSED-Y
               END-IF
           END-IF
           COMPUTE WS-MDK = WS-M * 100 + WS-D
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > WS-NYR
               IF WS-YRA (WS-W) <= WS-YRB (WS-W)
                   IF WS-YRA (WS-W) <= WS-MDK
                      AND WS-MDK <= WS-YRB (WS-W)
                       MOVE 7 TO WS-RCODE
                   END-IF
               ELSE
                   IF WS-MDK >= WS-YRA (WS-W) OR WS-MDK <= WS-YRB (WS-W)
                       MOVE 7 TO WS-RCODE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-RCODE = 7
               GO TO P-CLOSED-Y
           END-IF
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > WS-NDT
               IF WS-DTA (WS-W) <= WS-N AND WS-N <= WS-DTB (WS-W)
                   MOVE 8 TO WS-RCODE
               END-IF
           END-PERFORM
           IF WS-RCODE = 8
               GO TO P-CLOSED-Y
           END-IF
           GO TO P-CLOSED-X.
       P-CLOSED-Y.
           MOVE 1 TO WS-CLOSED.
       P-CLOSED-X.
           EXIT.

      *    休みの理由 → 結果の文字列 RS
       P-REASON.
           MOVE 0 TO DCP-RSL
           MOVE SPACES TO DCP-RS
           EVALUATE WS-RCODE
           WHEN 1
               MOVE KS-SAT TO DCP-RS (1:KS-SAT-L)
               MOVE KS-SAT-L TO DCP-RSL
           WHEN 2
               MOVE KS-SUN TO DCP-RS (1:KS-SUN-L)
               MOVE KS-SUN-L TO DCP-RSL
           WHEN 3
               MOVE WS-HNAME (1:WS-HLEN) TO DCP-RS (1:WS-HLEN)
               MOVE WS-HLEN TO DCP-RSL
           WHEN 4
               MOVE KS-NEWYEAR TO DCP-RS (1:KS-NEWYEAR-L)
               MOVE KS-NEWYEAR-L TO DCP-RSL
           WHEN 5
               MOVE KS-WEEKLY TO DCP-RS (1:KS-WEEKLY-L)
               MOVE KS-WEEKLY-L TO DCP-RSL
           WHEN 6
               PERFORM P-REASON-NTH
           WHEN 7
               MOVE KS-YEARLY TO DCP-RS (1:KS-YEARLY-L)
               MOVE KS-YEARLY-L TO DCP-RSL
           WHEN 8
               MOVE KS-DATES TO DCP-RS (1:KS-DATES-L)
               MOVE KS-DATES-L TO DCP-RSL
           END-EVALUATE.

      *    第 n ○曜・最終○曜・後ろから第 n ○曜
       P-REASON-NTH.
           IF WS-RNN > 0
               MOVE KS-DAI TO DCP-RS (1:KS-DAI-L)
               MOVE KS-DAI-L TO DCP-RSL
               MOVE WS-RNN TO WS-NUMV
               PERFORM P-RNUM1
           ELSE
               IF WS-RNN = -1
                   MOVE KS-LAST TO DCP-RS (1:KS-LAST-L)
                   MOVE KS-LAST-L TO DCP-RSL
               ELSE
                   MOVE KS-BACK TO DCP-RS (1:KS-BACK-L)
                   MOVE KS-BACK-L TO DCP-RSL
                   COMPUTE WS-NUMV = 0 - WS-RNN
                   PERFORM P-RNUM1
               END-IF
           END-IF
           MOVE KJ-WDK-C (WS-RW) TO WS-CODE
           PERFORM P-RCODE
           MOVE KJ-YOU TO WS-CODE
           PERFORM P-RCODE.

       P-RNUM1.
           MOVE WS-NUMV TO WS-NED
           MOVE WS-NED (9:1) TO DCP-RS (DCP-RSL + 1:1)
           ADD 1 TO DCP-RSL.

       P-RCODE.
           DIVIDE WS-CODE BY 256 GIVING WS-LEAD REMAINDER WS-TRAIL
           COMPUTE WS-B1 = WS-LEAD + 1
           MOVE FUNCTION CHAR (WS-B1) TO DCP-RS (DCP-RSL + 1:1)
           COMPUTE WS-B1 = WS-TRAIL + 1
           MOVE FUNCTION CHAR (WS-B1) TO DCP-RS (DCP-RSL + 2:1)
           ADD 2 TO DCP-RSL.

      *    WS-CUR の次（WS-DIRN=1）か前（-1）の営業日 → WS-RES
      *    3,700 日探して無ければ -1
       P-STEP.
           MOVE WS-CUR TO WS-SC
           PERFORM VARYING WS-SI FROM 1 BY 1 UNTIL WS-SI > 3700
               COMPUTE WS-SC = WS-SC + WS-DIRN
               IF WS-SC < 1 OR WS-SC > 3652059
                   MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-SC TO WS-N
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 0
                   MOVE WS-SC TO WS-RES
                   GO TO P-STEP-X
               END-IF
           END-PERFORM
           MOVE "HK-CAL-0010" TO UF-LAST-ERROR-CODE
           MOVE -1 TO DCP-RC
           GOBACK.
       P-STEP-X.
           EXIT.

      *    寄せ方 WS-MODE（1~4）で、休みの WS-N1 を営業日に寄せる → WS-NN
       P-ADJUST.
           MOVE WS-N1 TO WS-CUR
           IF WS-MODE = 1 OR WS-MODE = 3
               MOVE 1 TO WS-DIRN
           ELSE
               MOVE -1 TO WS-DIRN
           END-IF
           PERFORM P-STEP THRU P-STEP-X
           MOVE WS-RES TO WS-NN
           IF WS-MODE >= 3
               MOVE WS-N1 TO WS-NN2
               MOVE WS-RES TO WS-NN
               PERFORM P-FROM
               COMPUTE WS-YM1 = WS-FY * 100 + WS-FM
               MOVE WS-N1 TO WS-NN
               PERFORM P-FROM
               COMPUTE WS-YM2 = WS-FY * 100 + WS-FM
               IF WS-YM1 = WS-YM2
                   MOVE WS-RES TO WS-NN
               ELSE
                   COMPUTE WS-DIRN = 0 - WS-DIRN
                   MOVE WS-N1 TO WS-CUR
                   PERFORM P-STEP THRU P-STEP-X
                   MOVE WS-RES TO WS-NN
               END-IF
           END-IF.

      *    年 I1・月 I2 の検査 → WS-N1（月初の通日）・WS-DIM
       P-MONTH.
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
           MOVE 1 TO WS-D
           PERFORM P-TOORD
           MOVE WS-NN TO WS-N1
           PERFORM P-DIM.

      *    月の WS-A 番目の営業日（負なら後ろから）→ 結果の日付
       P-NTHBD.
           IF WS-A = 0
               MOVE "HK-DATE-0010" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-MONTH
           IF WS-A < 0
               COMPUTE WS-WANT = 0 - WS-A
           ELSE
               MOVE WS-A TO WS-WANT
           END-IF
           MOVE 0 TO WS-CNT
           PERFORM VARYING WS-I FROM 0 BY 1 UNTIL WS-I >= WS-DIM
               IF WS-A < 0
                   COMPUTE WS-N = WS-N1 + WS-DIM - 1 - WS-I
               ELSE
                   COMPUTE WS-N = WS-N1 + WS-I
               END-IF
               PERFORM P-CLOSED THRU P-CLOSED-X
               IF WS-CLOSED = 0
                   ADD 1 TO WS-CNT
                   IF WS-CNT = WS-WANT
                       MOVE WS-N TO WS-NN
                       PERFORM P-OUTORD
                       GOBACK
                   END-IF
               END-IF
           END-PERFORM
           MOVE "HK-DATE-0012" TO UF-LAST-ERROR-CODE
           MOVE -2 TO DCP-RC
           GOBACK.

      *---------------------------------------------------------------
      * 営業時間・日時
      *---------------------------------------------------------------
      *    WS-HMS（"HH:MM"）→ WS-HM（分）。WS-ALLOW24=1 なら 24:00 も可
       P-HM.
           MOVE 0 TO WS-OK
           IF WS-HMS (3:1) = ":" AND WS-HMS (1:2) IS NUMERIC
              AND WS-HMS (4:2) IS NUMERIC
               MOVE WS-HMS (1:2) TO WS-MA
               MOVE WS-HMS (4:2) TO WS-MB
               IF WS-MB <= 59 AND WS-MA <= 24
                   IF WS-MA = 24
                       IF WS-MB = 0 AND WS-ALLOW24 = 1
                           MOVE 1 TO WS-OK
                       END-IF
                   ELSE
                       MOVE 1 TO WS-OK
                   END-IF
               END-IF
           END-IF
           IF WS-OK = 0
               MOVE WS-HMCODE TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-HM = WS-MA * 60 + WS-MB.

      *    営業時間 S3 → WS-PER（開始・終了の分）・WS-NP
       P-HOURS.
           IF DCP-S3L = 0
               MOVE "HK-CAL-0007" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE 0 TO WS-NP
           MOVE 1 TO WS-I
           MOVE 0 TO WS-FOUND
           PERFORM UNTIL WS-FOUND = 1
               IF DCP-S3L - WS-I + 1 < 11
                   MOVE "HK-CAL-0007" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               IF DCP-S3L - WS-I + 1 > 11
                   IF DCP-S3 (WS-I + 11:1) NOT = ","
                       MOVE "HK-CAL-0007" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO DCP-RC
                       GOBACK
                   END-IF
               END-IF
               IF DCP-S3 (WS-I + 5:1) NOT = "-"
                   MOVE "HK-CAL-0007" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               MOVE DCP-S3 (WS-I:5) TO WS-HMS
               MOVE 0 TO WS-ALLOW24
               MOVE "HK-CAL-0007" TO WS-HMCODE
               PERFORM P-HM
               MOVE WS-HM TO WS-RA
               MOVE DCP-S3 (WS-I + 6:5) TO WS-HMS
               MOVE 1 TO WS-ALLOW24
               MOVE "HK-CAL-0007" TO WS-HMCODE
               PERFORM P-HM
               MOVE WS-HM TO WS-RB
               IF WS-RA >= WS-RB
                   MOVE "HK-CAL-0007" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-NP > 0
                   IF WS-RA < WS-PE (WS-NP)
                       MOVE "HK-CAL-0007" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO DCP-RC
                       GOBACK
                   END-IF
               END-IF
               IF WS-NP >= 30
                   MOVE -5 TO DCP-RC
                   GOBACK
               END-IF
               ADD 1 TO WS-NP
               MOVE WS-RA TO WS-PS (WS-NP)
               MOVE WS-RB TO WS-PE (WS-NP)
               IF DCP-S3L - WS-I + 1 = 11
                   MOVE 1 TO WS-FOUND
               ELSE
                   ADD 12 TO WS-I
               END-IF
           END-PERFORM.

      *    日時 S1・S2（"YYYY-MM-DD HH:MM"）→ WS-DTN（通日）・WS-DTM（分）
       P-DT1.
           MOVE DCP-S1L TO WS-L
           MOVE DCP-S1 (1:32) TO WS-DTSRC
           PERFORM P-DT.

       P-DT2.
           MOVE DCP-S2L TO WS-L
           MOVE DCP-S2 (1:32) TO WS-DTSRC
           PERFORM P-DT.

       P-DT.
      *    長さは文字で数える（CP932 の 2 バイト文字は 1 文字）
           MOVE 0 TO WS-CC
           MOVE 0 TO WS-P11
           MOVE 1 TO WS-CI
           IF WS-L <= 32
               PERFORM UNTIL WS-CI > WS-L
                   ADD 1 TO WS-CC
                   IF WS-CC = 11
                       MOVE WS-CI TO WS-P11
                   END-IF
                   IF (WS-DTSRC (WS-CI:1) >= X"81"
                       AND WS-DTSRC (WS-CI:1) <= X"9F")
                      OR (WS-DTSRC (WS-CI:1) >= X"E0"
                          AND WS-DTSRC (WS-CI:1) <= X"FC")
                       ADD 2 TO WS-CI
                   ELSE
                       ADD 1 TO WS-CI
                   END-IF
               END-PERFORM
           END-IF
           MOVE 1 TO WS-OK
           IF WS-L > 32 OR WS-CC NOT = 16
               MOVE 0 TO WS-OK
           ELSE
               IF WS-DTSRC (WS-P11:1) NOT = SPACE
                   MOVE 0 TO WS-OK
               END-IF
           END-IF
           IF WS-OK = 0
               MOVE "HK-CAL-0008" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-DTSRC (1:16) TO WS-DTSTR
           IF WS-P11 NOT = 11
               MOVE "HK-CALC-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-DTSTR (5:1) NOT = "-" OR WS-DTSTR (8:1) NOT = "-"
              OR WS-DTSTR (1:4) IS NOT NUMERIC
              OR WS-DTSTR (6:2) IS NOT NUMERIC
              OR WS-DTSTR (9:2) IS NOT NUMERIC
               MOVE "HK-CALC-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-DTSTR (1:4) TO WS-FY
           MOVE WS-DTSTR (6:2) TO WS-FM
           MOVE WS-DTSTR (9:2) TO WS-FD
           COMPUTE WS-P1 = WS-FY * 10000 + WS-FM * 100 + WS-FD
           CALL 'UFDCORD' USING WS-P1 WS-DTN DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           MOVE WS-DTSTR (12:5) TO WS-HMS
           MOVE 0 TO WS-ALLOW24
           MOVE "HK-CAL-0008" TO WS-HMCODE
           PERFORM P-HM
           MOVE WS-HM TO WS-DTM.

      *    通日 WS-DAY の WS-A 分（1440 以上なら翌日）を日時の文字列に
       P-PUTDT.
           IF WS-A >= 1440
               ADD 1 TO WS-DAY
               SUBTRACT 1440 FROM WS-A
               IF WS-DAY > 3652059
                   MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
           END-IF
           MOVE WS-DAY TO WS-NN
           PERFORM P-FROM
           MOVE WS-A TO WS-MD
           DIVIDE WS-MD BY 60 GIVING WS-MA REMAINDER WS-MB
           STRING WS-FY "-" WS-FM "-" WS-FD " " WS-MA (3:2) ":"
                  WS-MB (3:2) DELIMITED BY SIZE INTO DCP-RS
           MOVE 16 TO DCP-RSL.
