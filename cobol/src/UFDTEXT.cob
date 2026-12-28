      *****************************************************************
      * UFDTEXT  日付の読み書き（dates_text）。いろいろな書き方の日付・
      *          年月を読む / Excel の表示形式の記号で書く /
      *          期間・年月を文字にする
      *   CALL 'UFDTEXT' USING UF-DCP    （COPY UFDCPRM）
      *
      *   番号 関数                引数                    結果
      *     1 parse_date           S1(文字)                RD
      *     2 format_date          D1 S1(書式)              RS
      *     3 format_range         D1 D2 I1(style 0~3)     RS
      *     4 parse_year_month     S1(文字)                RS（YYYY-MM）
      *     5 format_year_month    S1(YYYY-MM) I1(style)   RS
      *   文字は CP932（2 バイト文字は上位 * 256 + 下位 の符号にして
      *   扱う）。読めない形は -4（PARSE）、存在しない日・元号の期間外・
      *   曜日の食い違いは -2（INVALID）、範囲の外（西暦 1~9999 年・
      *   和暦 1873~2099 年）は -1（RANGE）。読み取りは全角の英数・記号
      *   だけを半角にして読む。英字の判定は ASCII だけ。数字は半角と
      *   漢数字（〇一二…九十百千）だけ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -4 : HK-DTEXT-0001
      *   rc -2 : HK-DTEXT-0002 HK-DTEXT-0003 HK-COM-0001 HK-CALC-0007
      *       HK-CALC-0003 HK-DATE-0005 HK-DATE-0004 HK-CALC-0002 HK-COM-0002
      *   rc -1 : HK-DATE-0011 HK-DATE-0003 HK-DATE-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDTEXT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFDCKJ.
       01  WS-U-T.
           05  WS-U            PIC 9(5) OCCURS 1100 TIMES.
       01  WS-V-T.
           05  WS-V            PIC 9(5) OCCURS 1100 TIMES.
       01  WS-N                PIC S9(5).
       01  WS-I                PIC S9(5).
       01  WS-J                PIC S9(5).
       01  WS-K                PIC S9(5).
       01  WS-W                PIC S9(5).
       01  WS-Z                PIC S9(5).
       01  WS-C                PIC 9(5).
       01  WS-B1               PIC 9(4).
       01  WS-LEAD             PIC 9(4).
       01  WS-TRAIL            PIC 9(4).
       01  WS-WD               PIC 9.
       01  WS-WITHDAY          PIC 9.
       01  WS-ERA              PIC 9.
       01  WS-ELEN             PIC 9.
       01  WS-GAN              PIC 9.
       01  WS-YK               PIC 9.
       01  WS-MARKER           PIC 9.
       01  WS-SEP              PIC 9(5).
       01  WS-ALLD             PIC 9.
       01  WS-FOUND            PIC 9.
       01  WS-OK               PIC 9.
       01  WS-YV               PIC S9(18).
       01  WS-MV               PIC S9(18).
       01  WS-DV               PIC S9(18).
       01  WS-POS              PIC S9(5).
       01  WS-NK               PIC 9.
       01  WS-NV               PIC S9(18).
       01  WS-ND               PIC 9(5).
       01  WS-NPL              PIC 9.
       01  WS-NF2              PIC S9(9).
       01  WS-NX               PIC S9(5).
       01  WS-KS               PIC S9(5).
       01  WS-KE               PIC S9(5).
       01  WS-DIGV             PIC S9(4).
       01  WS-TOTAL            PIC S9(18).
       01  WS-SEN              PIC 9.
       01  WS-UNIT             PIC 9.
       01  WS-MULT             PIC 9(4).
       01  WS-UC               PIC 9(5).
       01  WS-ISK              PIC 9.
       01  WS-Y                PIC S9(9).
       01  WS-M                PIC S9(4).
       01  WS-D                PIC S9(4).
       01  WS-GY               PIC S9(9).
       01  WS-DM               PIC S9(4).
       01  WS-LEAP             PIC 9.
       01  WS-Y1               PIC S9(9).
       01  WS-Q4               PIC S9(9).
       01  WS-Q100             PIC S9(9).
       01  WS-Q400             PIC S9(9).
       01  WS-ORD              PIC S9(9).
       01  WS-FIRST            PIC S9(9).
       01  WS-LAST             PIC S9(9).
       01  WS-N1               PIC S9(9).
       01  WS-N2               PIC S9(9).
       01  WS-ERA-IDX          PIC 9.
       01  WS-EY               PIC S9(9).
       01  WS-ERA-IDX2         PIC 9.
       01  WS-EY2              PIC S9(9).
       01  WS-ERA-OK           PIC 9.
       01  WS-RC               PIC S9(4).
       01  WS-P1               PIC 9(8).
       01  WS-PY               PIC 9(4).
       01  WS-PM               PIC 9(2).
       01  WS-A                PIC S9(18).
       01  WS-WDV              PIC 9.
       01  WS-TXT              PIC X(12).
       01  WS-LOW-T            PIC X(9).
       01  WS-TXL              PIC 9(2).
       01  WS-NUMV             PIC S9(9).
       01  WS-WID              PIC 9.
       01  WS-NED              PIC 9(9).
       01  WS-CODE             PIC 9(5).
       01  WS-STYLE            PIC S9(18).
       01  WS-DY               PIC S9(9).
       01  WS-DMM              PIC S9(4).
       01  WS-DD               PIC S9(4).
       01  WS-DY2              PIC S9(9).
       01  WS-DMM2             PIC S9(4).
       01  WS-DD2              PIC S9(4).
       01  WS-TK               PIC 99.
       01  WS-TKL              PIC 9.
       01  WS-CUM-V.
           05  FILLER          PIC X(36)
               VALUE "000031059090120151181212243273304334".
       01  WS-CUM REDEFINES WS-CUM-V.
           05  WS-CUMN         PIC 9(3) OCCURS 12 TIMES.
       01  WS-DIM-V.
           05  FILLER          PIC X(24)
               VALUE "312831303130313130313031".
       01  WS-DIMT REDEFINES WS-DIM-V.
           05  WS-DIMN         PIC 9(2) OCCURS 12 TIMES.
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
       01  WS-LOW-V.
           05  FILLER          PIC X(9) VALUE "mon".
           05  FILLER          PIC X(9) VALUE "tue".
           05  FILLER          PIC X(9) VALUE "wed".
           05  FILLER          PIC X(9) VALUE "thu".
           05  FILLER          PIC X(9) VALUE "fri".
           05  FILLER          PIC X(9) VALUE "sat".
           05  FILLER          PIC X(9) VALUE "sun".
           05  FILLER          PIC X(9) VALUE "monday".
           05  FILLER          PIC X(9) VALUE "tuesday".
           05  FILLER          PIC X(9) VALUE "wednesday".
           05  FILLER          PIC X(9) VALUE "thursday".
           05  FILLER          PIC X(9) VALUE "friday".
           05  FILLER          PIC X(9) VALUE "saturday".
           05  FILLER          PIC X(9) VALUE "sunday".
       01  WS-LOW REDEFINES WS-LOW-V.
           05  WS-LOW-E        PIC X(9) OCCURS 14 TIMES.
       01  WS-TOK-V.
           05  FILLER          PIC X(5) VALUE "yyyy4".
           05  FILLER          PIC X(5) VALUE "dddd4".
           05  FILLER          PIC X(5) VALUE "aaaa4".
           05  FILLER          PIC X(5) VALUE "ddd 3".
           05  FILLER          PIC X(5) VALUE "ggg 3".
           05  FILLER          PIC X(5) VALUE "aaa 3".
           05  FILLER          PIC X(5) VALUE "yy  2".
           05  FILLER          PIC X(5) VALUE "mm  2".
           05  FILLER          PIC X(5) VALUE "dd  2".
           05  FILLER          PIC X(5) VALUE "gg  2".
           05  FILLER          PIC X(5) VALUE "ee  2".
           05  FILLER          PIC X(5) VALUE "m   1".
           05  FILLER          PIC X(5) VALUE "d   1".
           05  FILLER          PIC X(5) VALUE "g   1".
           05  FILLER          PIC X(5) VALUE "e   1".
           05  FILLER          PIC X(5) VALUE "E   1".
       01  WS-TOKT REDEFINES WS-TOK-V.
           05  WS-TOKE         OCCURS 16 TIMES.
               10  WS-TOKS     PIC X(4).
               10  WS-TOKL     PIC 9.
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
           GO TO F-01 F-02 F-03 F-04 F-05 DEPENDING ON DCP-FN
           MOVE -9 TO DCP-RC
           GOBACK.

      *---------------------------------------------------------------
      * 1 parse_date
      *---------------------------------------------------------------
       F-01.
           PERFORM P-DECODE
           PERFORM P-NORM
           PERFORM P-TRIM
           PERFORM P-STRIPWD
           IF WS-N = 0
               MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-SQUEEZE
           MOVE 1 TO WS-WITHDAY
           PERFORM P-SCAN THRU P-SCAN-X
           PERFORM P-RESOLVE
           IF WS-WD > 0
               COMPUTE WS-WDV = FUNCTION MOD (WS-ORD - 1, 7) + 1
               IF WS-WDV NOT = WS-WD
                   MOVE "HK-DTEXT-0002" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
           END-IF
           CALL 'UFDCDAT' USING WS-ORD DCP-RD DCP-RC
           GOBACK.

      *---------------------------------------------------------------
      * 2 format_date
      *---------------------------------------------------------------
       F-02.
           CALL 'UFDCORD' USING DCP-D (1) WS-N1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           PERFORM P-DATE1
           PERFORM P-DECODE
           COMPUTE WS-WD = FUNCTION MOD (WS-N1 - 1, 7) + 1
           MOVE 0 TO WS-ERA-OK
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > WS-N
               IF WS-U (WS-I) = 34
                   MOVE 0 TO WS-FOUND
                   COMPUTE WS-J = WS-I + 1
                   PERFORM UNTIL WS-J > WS-N OR WS-FOUND = 1
                       IF WS-U (WS-J) = 34
                           MOVE 1 TO WS-FOUND
                       ELSE
                           ADD 1 TO WS-J
                       END-IF
                   END-PERFORM
                   IF WS-FOUND = 0
                       MOVE "HK-DTEXT-0003" TO UF-LAST-ERROR-CODE
                       MOVE -2 TO DCP-RC
                       GOBACK
                   END-IF
                   COMPUTE WS-K = WS-I + 1
                   PERFORM UNTIL WS-K >= WS-J
                       MOVE WS-U (WS-K) TO WS-CODE
                       PERFORM P-PCODE
                       ADD 1 TO WS-K
                   END-PERFORM
                   COMPUTE WS-I = WS-J + 1
               ELSE
                   PERFORM P-TOKFIND
                   IF WS-TK = 0
                       MOVE WS-U (WS-I) TO WS-CODE
                       PERFORM P-PCODE
                       ADD 1 TO WS-I
                   ELSE
                       ADD WS-TKL TO WS-I
                       PERFORM P-TOKOUT
                   END-IF
               END-IF
           END-PERFORM
           GOBACK.

      *---------------------------------------------------------------
      * 3 format_range
      *---------------------------------------------------------------
       F-03.
           CALL 'UFDCORD' USING DCP-D (1) WS-N1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           CALL 'UFDCORD' USING DCP-D (2) WS-N2 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           IF DCP-I (1) < 0 OR DCP-I (1) > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-N1 > WS-N2
               MOVE "HK-CALC-0007" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           MOVE DCP-I (1) TO WS-STYLE
           PERFORM P-DATE1
           PERFORM P-DATE2
           IF WS-STYLE < 2
               PERFORM P-PYMD1
               IF WS-STYLE = 1 AND WS-N1 = WS-N2
                   GOBACK
               END-IF
               MOVE KJ-WAVE TO WS-CODE
               PERFORM P-PCODE
               IF WS-STYLE = 0 OR WS-DY NOT = WS-DY2
                   PERFORM P-PYMD2
               ELSE
                   IF WS-DMM NOT = WS-DMM2
                       PERFORM P-PMD2
                   ELSE
                       PERFORM P-PD2
                   END-IF
               END-IF
           ELSE
               MOVE WS-N1 TO WS-ORD
               PERFORM P-ERAOF
               MOVE WS-ERA-IDX TO WS-ERA-IDX2
               MOVE WS-EY TO WS-EY2
               MOVE WS-N2 TO WS-ORD
               PERFORM P-ERAOF
               PERFORM P-PEYMD1
               IF WS-STYLE = 3 AND WS-N1 = WS-N2
                   GOBACK
               END-IF
               MOVE KJ-WAVE TO WS-CODE
               PERFORM P-PCODE
               IF WS-STYLE = 2 OR WS-ERA-IDX NOT = WS-ERA-IDX2
                  OR WS-EY NOT = WS-EY2
                   PERFORM P-PEYMD2
               ELSE
                   IF WS-DMM NOT = WS-DMM2
                       PERFORM P-PMD2
                   ELSE
                       PERFORM P-PD2
                   END-IF
               END-IF
           END-IF
           GOBACK.

      *---------------------------------------------------------------
      * 4 parse_year_month
      *---------------------------------------------------------------
       F-04.
           PERFORM P-DECODE
           PERFORM P-NORM
           PERFORM P-TRIM
           PERFORM P-SQUEEZE
           IF WS-N > 1
               IF WS-U (WS-N) = KJ-BUN OR WS-U (WS-N) = KJ-DO
                   SUBTRACT 1 FROM WS-N
               END-IF
           END-IF
           IF WS-N = 0
               MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           MOVE 0 TO WS-WITHDAY
           PERFORM P-SCAN THRU P-SCAN-X
           IF WS-MV < 1 OR WS-MV > 12
               MOVE "HK-CALC-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           IF WS-ERA = 0
               IF WS-YV < 1 OR WS-YV > 9999
                   MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-YV TO WS-GY
           ELSE
               IF WS-YV < 1
                   MOVE "HK-DATE-0005" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               COMPUTE WS-GY = WS-ERA-SYR (WS-ERA) + WS-YV - 1
               MOVE WS-GY TO WS-Y
               MOVE WS-MV TO WS-M
               MOVE 1 TO WS-D
               PERFORM P-TOORD
               MOVE WS-ORD TO WS-FIRST
               PERFORM P-DIMY
               MOVE WS-DM TO WS-D
               PERFORM P-TOORD
               MOVE WS-ORD TO WS-LAST
               IF WS-LAST < 683735
                   MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-LAST < WS-ERA-S (WS-ERA)
                  OR (WS-ERA-L (WS-ERA) > 0
                      AND WS-FIRST > WS-ERA-L (WS-ERA))
                   MOVE "HK-DATE-0004" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-FIRST > 766644
                   MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
           END-IF
           MOVE WS-GY TO WS-PY
           MOVE WS-MV TO WS-PM
           STRING WS-PY "-" WS-PM DELIMITED BY SIZE INTO DCP-RS
           MOVE 7 TO DCP-RSL
           GOBACK.

      *---------------------------------------------------------------
      * 5 format_year_month
      *---------------------------------------------------------------
       F-05.
           MOVE 0 TO WS-OK
           IF DCP-S1L = 7
               MOVE 1 TO WS-OK
               IF DCP-S1 (5:1) NOT = "-"
                   MOVE 0 TO WS-OK
               END-IF
               IF DCP-S1 (1:4) IS NOT NUMERIC
                   MOVE 0 TO WS-OK
               END-IF
               IF DCP-S1 (6:2) IS NOT NUMERIC
                   MOVE 0 TO WS-OK
               END-IF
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
           MOVE WS-PY TO WS-Y
           MOVE WS-PM TO WS-M
           IF DCP-I (1) = 0
               MOVE WS-Y TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-PNUM
               MOVE KJ-NEN TO WS-CODE
               PERFORM P-PCODE
               MOVE WS-M TO WS-NUMV
               PERFORM P-PNUM
               MOVE KJ-GATSU TO WS-CODE
               PERFORM P-PCODE
               GOBACK
           END-IF
           IF DCP-I (1) < 1 OR DCP-I (1) > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-DIMY
           MOVE WS-DM TO WS-D
           PERFORM P-TOORD
           PERFORM P-ERAOF
           IF DCP-I (1) = 1
               MOVE KS-ERA-E (WS-ERA-IDX) TO WS-TXT
               MOVE 4 TO WS-TXL
               PERFORM P-PTXT
               PERFORM P-PEY
               MOVE KJ-NEN TO WS-CODE
               PERFORM P-PCODE
               MOVE WS-M TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-PNUM
               MOVE KJ-GATSU TO WS-CODE
               PERFORM P-PCODE
           ELSE
               MOVE WS-ERA-LET (WS-ERA-IDX:1) TO WS-TXT
               MOVE 1 TO WS-TXL
               PERFORM P-PTXT
               MOVE WS-EY TO WS-NUMV
               IF DCP-I (1) = 2
                   MOVE 0 TO WS-WID
               ELSE
                   MOVE 2 TO WS-WID
               END-IF
               PERFORM P-PNUM
               MOVE "." TO WS-TXT
               MOVE 1 TO WS-TXL
               PERFORM P-PTXT
               MOVE WS-M TO WS-NUMV
               PERFORM P-PNUM
           END-IF
           GOBACK.

      *===============================================================
      * 部品
      *===============================================================
      *    DCP-S1 → WS-U（符号の列）・WS-N（長さ）
       P-DECODE.
           MOVE 0 TO WS-N
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > DCP-S1L
               COMPUTE WS-LEAD = FUNCTION ORD (DCP-S1 (WS-I:1)) - 1
               ADD 1 TO WS-I
               IF ((WS-LEAD >= 129 AND WS-LEAD <= 159)
                   OR (WS-LEAD >= 224 AND WS-LEAD <= 252))
                  AND WS-I <= DCP-S1L
                   COMPUTE WS-TRAIL = FUNCTION ORD (DCP-S1 (WS-I:1)) - 1
                   ADD 1 TO WS-I
                   COMPUTE WS-CODE = WS-LEAD * 256 + WS-TRAIL
               ELSE
                   MOVE WS-LEAD TO WS-CODE
               END-IF
               ADD 1 TO WS-N
               MOVE WS-CODE TO WS-U (WS-N)
           END-PERFORM.

      *    全角の英数・記号（U+FF01~U+FF5E）を半角にする
       P-NORM.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               IF WS-U (WS-I) > 33000
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > KJ-FW-N
                       IF WS-U (WS-I) = KJ-FW-C (WS-J)
                           MOVE KJ-FW-A (WS-J) TO WS-U (WS-I)
                           MOVE KJ-FW-N TO WS-J
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM.

      *    WS-C が空白（半角・タブ・改行・全角空白）なら WS-OK=1
       P-ISWS.
           MOVE 0 TO WS-OK
           IF WS-C = 32 OR WS-C = 9 OR WS-C = 10 OR WS-C = 13
              OR WS-C = KJ-SP3
               MOVE 1 TO WS-OK
           END-IF.

      *    前後の空白を取る
       P-TRIM.
           MOVE 1 TO WS-I
           MOVE WS-N TO WS-J
           MOVE 1 TO WS-FOUND
           PERFORM UNTIL WS-I > WS-J OR WS-FOUND = 0
               MOVE WS-U (WS-I) TO WS-C
               PERFORM P-ISWS
               IF WS-OK = 1
                   ADD 1 TO WS-I
               ELSE
                   MOVE 0 TO WS-FOUND
               END-IF
           END-PERFORM
           MOVE 1 TO WS-FOUND
           PERFORM UNTIL WS-J < WS-I OR WS-FOUND = 0
               MOVE WS-U (WS-J) TO WS-C
               PERFORM P-ISWS
               IF WS-OK = 1
                   SUBTRACT 1 FROM WS-J
               ELSE
                   MOVE 0 TO WS-FOUND
               END-IF
           END-PERFORM
           MOVE 0 TO WS-K
           PERFORM VARYING WS-W FROM WS-I BY 1 UNTIL WS-W > WS-J
               ADD 1 TO WS-K
               MOVE WS-U (WS-W) TO WS-V (WS-K)
           END-PERFORM
           MOVE WS-K TO WS-N
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > WS-N
               MOVE WS-V (WS-W) TO WS-U (WS-W)
           END-PERFORM.

      *    WS-I から WS-L 個の符号が曜日の書き方なら WS-WD（1~7）。違えば 0
       P-WDTOKEN.
           MOVE 0 TO WS-WD
           IF WS-K = 1
               PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 7
                   IF WS-U (WS-I) = KJ-WDK-C (WS-W)
                       MOVE WS-W TO WS-WD
                   END-IF
               END-PERFORM
           END-IF
           IF WS-K = 3 AND WS-WD = 0
               IF WS-U (WS-I + 1) = KJ-YOU
                  AND WS-U (WS-I + 2) = KJ-NICHI
                   PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 7
                       IF WS-U (WS-I) = KJ-WDK-C (WS-W)
                           MOVE WS-W TO WS-WD
                       END-IF
                   END-PERFORM
               END-IF
           END-IF
           IF WS-WD = 0 AND WS-K >= 3 AND WS-K <= 9
               MOVE SPACES TO WS-LOW-T
               MOVE 1 TO WS-OK
               PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > WS-K
                   IF WS-U (WS-I + WS-W - 1) > 127
                       MOVE 0 TO WS-OK
                   ELSE
                       COMPUTE WS-B1 = WS-U (WS-I + WS-W - 1) + 1
                       MOVE FUNCTION CHAR (WS-B1) TO WS-LOW-T (WS-W:1)
                   END-IF
               END-PERFORM
               IF WS-OK = 1
                   MOVE FUNCTION LOWER-CASE (WS-LOW-T) TO WS-LOW-T
                   PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 14
                       IF WS-LOW-T = WS-LOW-E (WS-W)
                           IF WS-W > 7
                               COMPUTE WS-WD = WS-W - 7
                           ELSE
                               MOVE WS-W TO WS-WD
                           END-IF
                       END-IF
                   END-PERFORM
               END-IF
           END-IF.

      *    末尾の曜日を取り除く → WS-WD（無ければ 0）
       P-STRIPWD.
           MOVE 0 TO WS-WDV
           IF WS-N > 0
               IF WS-U (WS-N) = 41
                   MOVE 0 TO WS-J
                   PERFORM VARYING WS-I FROM WS-N BY -1
                           UNTIL WS-I < 1 OR WS-J > 0
                       IF WS-U (WS-I) = 40
                           MOVE WS-I TO WS-J
                       END-IF
                   END-PERFORM
                   IF WS-J > 0
                       COMPUTE WS-I = WS-J + 1
                       COMPUTE WS-K = WS-N - 1 - WS-J
                       PERFORM P-WDTOKEN
                       IF WS-WD > 0
                           MOVE WS-WD TO WS-WDV
                           COMPUTE WS-N = WS-J - 1
                           PERFORM P-TRIM
                       END-IF
                   END-IF
               END-IF
           END-IF
           IF WS-WDV = 0 AND WS-N >= 3
               IF WS-U (WS-N - 1) = KJ-YOU AND WS-U (WS-N) = KJ-NICHI
                   PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 7
                       IF WS-U (WS-N - 2) = KJ-WDK-C (WS-W)
                           MOVE WS-W TO WS-WDV
                       END-IF
                   END-PERFORM
                   IF WS-WDV > 0
                       SUBTRACT 3 FROM WS-N
                       PERFORM P-TRIM
                   END-IF
               END-IF
           END-IF
           MOVE WS-WDV TO WS-WD.

      *    語と語の間の空白を取り除く（数字の途中の空白は PARSE）
       P-SQUEEZE.
           MOVE 0 TO WS-K
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               MOVE WS-U (WS-I) TO WS-C
               PERFORM P-ISWS
               IF WS-OK = 1
                   IF WS-I > 1 AND WS-I < WS-N
                       COMPUTE WS-J = WS-I + 1
                       MOVE 1 TO WS-FOUND
                       PERFORM UNTIL WS-J > WS-N OR WS-FOUND = 0
                           MOVE WS-U (WS-J) TO WS-C
                           PERFORM P-ISWS
                           IF WS-OK = 1
                               ADD 1 TO WS-J
                           ELSE
                               MOVE 0 TO WS-FOUND
                           END-IF
                       END-PERFORM
                       IF WS-J <= WS-N
                           MOVE WS-U (WS-I - 1) TO WS-C
                           PERFORM P-ISDK
                           MOVE WS-OK TO WS-ALLD
                           MOVE WS-U (WS-J) TO WS-C
                           PERFORM P-ISDK
                           IF WS-ALLD = 1 AND WS-OK = 1
                               MOVE "HK-DTEXT-0001"
                                   TO UF-LAST-ERROR-CODE
                               MOVE -4 TO DCP-RC
                               GOBACK
                           END-IF
                       END-IF
                   END-IF
               ELSE
                   ADD 1 TO WS-K
                   MOVE WS-U (WS-I) TO WS-V (WS-K)
               END-IF
           END-PERFORM
           MOVE WS-K TO WS-N
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > WS-N
               MOVE WS-V (WS-W) TO WS-U (WS-W)
           END-PERFORM.

      *    WS-C が半角の数字か漢数字の字なら WS-OK=1
       P-ISDK.
           MOVE 0 TO WS-OK
           IF WS-C >= 48 AND WS-C <= 57
               MOVE 1 TO WS-OK
           ELSE
               PERFORM P-ISKALL
               MOVE WS-ISK TO WS-OK
           END-IF.

      *    WS-C が 〇一二三四五六七八九十百千 のどれかなら WS-ISK=1
       P-ISKALL.
           MOVE 0 TO WS-ISK
           IF WS-C = KJ-JUU OR WS-C = KJ-HYAKU OR WS-C = KJ-SEN
               MOVE 1 TO WS-ISK
           END-IF
           PERFORM VARYING WS-Z FROM 1 BY 1 UNTIL WS-Z > 10
               IF WS-C = KJ-DIG-C (WS-Z)
                   MOVE 1 TO WS-ISK
               END-IF
           END-PERFORM.

      *    WS-C の漢数字の字の値（〇~九 = 0~9）→ WS-DIGV（無ければ -1）
       P-KDIG.
           MOVE -1 TO WS-DIGV
           PERFORM VARYING WS-Z FROM 1 BY 1 UNTIL WS-Z > 10
               IF WS-C = KJ-DIG-C (WS-Z)
                   COMPUTE WS-DIGV = WS-Z - 1
               END-IF
           END-PERFORM.

      *    WS-U (WS-KS~WS-KE) の漢数字の並びの値 → WS-NV・WS-NPL・WS-NF2
      *    読めなければ PARSE で戻る
       P-KANJI.
           MOVE 1 TO WS-OK
           PERFORM VARYING WS-W FROM WS-KS BY 1 UNTIL WS-W > WS-KE
               MOVE WS-U (WS-W) TO WS-C
               PERFORM P-KDIG
               IF WS-DIGV < 0
                   MOVE 0 TO WS-OK
               END-IF
           END-PERFORM
           IF WS-OK = 1
               MOVE 0 TO WS-NV
               PERFORM VARYING WS-W FROM WS-KS BY 1 UNTIL WS-W > WS-KE
                   MOVE WS-U (WS-W) TO WS-C
                   PERFORM P-KDIG
                   COMPUTE WS-NV = WS-NV * 10 + WS-DIGV
                   IF WS-NV > 1000000000000
                       MOVE 1000000000000 TO WS-NV
                   END-IF
               END-PERFORM
               MOVE 0 TO WS-NPL
               COMPUTE WS-NF2 = WS-KE - WS-KS + 1
               GO TO P-KANJI-X
           END-IF
           MOVE WS-KS TO WS-POS
           MOVE 0 TO WS-TOTAL
           MOVE 0 TO WS-SEN
           PERFORM VARYING WS-UNIT FROM 1 BY 1 UNTIL WS-UNIT > 3
               EVALUATE WS-UNIT
               WHEN 1
                   MOVE KJ-SEN TO WS-UC
                   MOVE 1000 TO WS-MULT
               WHEN 2
                   MOVE KJ-HYAKU TO WS-UC
                   MOVE 100 TO WS-MULT
               WHEN OTHER
                   MOVE KJ-JUU TO WS-UC
                   MOVE 10 TO WS-MULT
               END-EVALUATE
               MOVE -1 TO WS-DIGV
               IF WS-POS + 1 <= WS-KE
                   MOVE WS-U (WS-POS) TO WS-C
                   PERFORM P-KDIG
                   IF WS-DIGV < 1
                       MOVE -1 TO WS-DIGV
                   END-IF
               END-IF
               IF WS-DIGV > 0 AND WS-U (WS-POS + 1) = WS-UC
                   COMPUTE WS-TOTAL = WS-TOTAL + WS-DIGV * WS-MULT
                   ADD 2 TO WS-POS
                   IF WS-UNIT = 1
                       MOVE 1 TO WS-SEN
                   END-IF
               ELSE
                   IF WS-POS <= WS-KE AND WS-U (WS-POS) = WS-UC
                       ADD WS-MULT TO WS-TOTAL
                       ADD 1 TO WS-POS
                       IF WS-UNIT = 1
                           MOVE 1 TO WS-SEN
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           IF WS-POS <= WS-KE
               MOVE WS-U (WS-POS) TO WS-C
               PERFORM P-KDIG
               IF WS-DIGV > 0
                   ADD WS-DIGV TO WS-TOTAL
                   ADD 1 TO WS-POS
               END-IF
           END-IF
           IF WS-POS NOT = WS-KE + 1
               MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-TOTAL TO WS-NV
           MOVE 1 TO WS-NPL
           MOVE WS-SEN TO WS-NF2.
       P-KANJI-X.
           EXIT.

      *    WS-POS から数を読む → WS-NK（0 無し 1 半角 2 漢数字）・WS-NV・
      *    WS-ND（半角の桁数）・WS-NPL・WS-NF2・WS-NX（次の位置）
       P-READNUM.
           MOVE 0 TO WS-NK
           MOVE 0 TO WS-NV
           MOVE 0 TO WS-ND
           MOVE 0 TO WS-NPL
           MOVE 0 TO WS-NF2
           MOVE WS-POS TO WS-NX
           IF WS-POS > WS-N
               GO TO P-READNUM-X
           END-IF
           MOVE WS-U (WS-POS) TO WS-C
           IF WS-C >= 48 AND WS-C <= 57
               MOVE WS-POS TO WS-J
               PERFORM UNTIL WS-J > WS-N OR WS-U (WS-J) < 48
                             OR WS-U (WS-J) > 57
                   COMPUTE WS-NV = WS-NV * 10 + WS-U (WS-J) - 48
                   IF WS-NV > 1000000000000
                       MOVE 1000000000000 TO WS-NV
                   END-IF
                   ADD 1 TO WS-ND
                   ADD 1 TO WS-J
               END-PERFORM
               MOVE 1 TO WS-NK
               MOVE WS-J TO WS-NX
               GO TO P-READNUM-X
           END-IF
           PERFORM P-ISKALL
           IF WS-ISK = 1
               MOVE WS-POS TO WS-J
               MOVE 1 TO WS-FOUND
               PERFORM UNTIL WS-J > WS-N OR WS-FOUND = 0
                   MOVE WS-U (WS-J) TO WS-C
                   PERFORM P-ISKALL
                   IF WS-ISK = 1
                       ADD 1 TO WS-J
                   ELSE
                       MOVE 0 TO WS-FOUND
                   END-IF
               END-PERFORM
               MOVE WS-POS TO WS-KS
               COMPUTE WS-KE = WS-J - 1
               PERFORM P-KANJI THRU P-KANJI-X
               MOVE 2 TO WS-NK
               MOVE WS-J TO WS-NX
           END-IF.
       P-READNUM-X.
           EXIT.

      *    元号の書き出し（先頭）→ WS-ERA（0 なら無し）・WS-ELEN
       P-READERA.
           MOVE 0 TO WS-ERA
           MOVE 0 TO WS-ELEN
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 5
               IF WS-N >= 2 AND WS-ERA = 0
                   IF WS-U (1) = KJ-ERA1-C (WS-W)
                      AND WS-U (2) = KJ-ERA2-C (WS-W)
                       MOVE WS-W TO WS-ERA
                       MOVE 2 TO WS-ELEN
                   END-IF
               END-IF
           END-PERFORM
           IF WS-ERA = 0
               PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 5
                   IF WS-N >= 1 AND WS-ERA = 0
                       IF WS-U (1) = KJ-ERA1-C (WS-W)
                           MOVE WS-W TO WS-ERA
                           MOVE 1 TO WS-ELEN
                       END-IF
                   END-IF
               END-PERFORM
           END-IF
           IF WS-ERA = 0 AND WS-N >= 1
               MOVE WS-U (1) TO WS-C
               IF WS-C >= 97 AND WS-C <= 122
                   SUBTRACT 32 FROM WS-C
               END-IF
               IF WS-C >= 65 AND WS-C <= 90
                   COMPUTE WS-B1 = WS-C + 1
                   PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 5
                       IF FUNCTION CHAR (WS-B1) = WS-ERA-LET (WS-W:1)
                          AND WS-ERA = 0
                           MOVE WS-W TO WS-ERA
                           MOVE 1 TO WS-ELEN
                       END-IF
                   END-PERFORM
               END-IF
           END-IF.

      *    日付（年月日）か年月の書き方を読む → WS-ERA・WS-YV・WS-MV・WS-DV
      *    （WS-WITHDAY=1 で日付、0 で年月）。意味の検査はしない
       P-SCAN.
           MOVE 0 TO WS-YV
           MOVE 0 TO WS-MV
           MOVE 0 TO WS-DV
           MOVE 0 TO WS-ERA
           MOVE 1 TO WS-ALLD
           IF WS-N = 0
               MOVE 0 TO WS-ALLD
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
               IF WS-U (WS-I) < 48 OR WS-U (WS-I) > 57
                   MOVE 0 TO WS-ALLD
               END-IF
           END-PERFORM
           IF WS-ALLD = 1
               IF WS-WITHDAY = 1 AND WS-N = 8
                   COMPUTE WS-YV = (WS-U (1) - 48) * 1000
                       + (WS-U (2) - 48) * 100 + (WS-U (3) - 48) * 10
                       + WS-U (4) - 48
                   COMPUTE WS-MV = (WS-U (5) - 48) * 10 + WS-U (6) - 48
                   COMPUTE WS-DV = (WS-U (7) - 48) * 10 + WS-U (8) - 48
                   GO TO P-SCAN-X
               END-IF
               IF WS-WITHDAY = 0 AND WS-N = 6
                   COMPUTE WS-YV = (WS-U (1) - 48) * 1000
                       + (WS-U (2) - 48) * 100 + (WS-U (3) - 48) * 10
                       + WS-U (4) - 48
                   COMPUTE WS-MV = (WS-U (5) - 48) * 10 + WS-U (6) - 48
                   GO TO P-SCAN-X
               END-IF
           END-IF
           PERFORM P-READERA
           COMPUTE WS-I = WS-ELEN + 1
           MOVE 0 TO WS-GAN
           IF WS-ERA > 0
               IF WS-I <= WS-N AND WS-U (WS-I) = KJ-GAN
                   MOVE 1 TO WS-GAN
                   MOVE 1 TO WS-YV
                   MOVE 3 TO WS-YK
                   ADD 1 TO WS-I
               ELSE
                   MOVE WS-I TO WS-POS
                   PERFORM P-READNUM THRU P-READNUM-X
                   IF WS-NK = 0
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   IF WS-NK = 1 AND WS-ND > 3
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   MOVE WS-NK TO WS-YK
                   MOVE WS-NV TO WS-YV
                   MOVE WS-NX TO WS-I
               END-IF
           ELSE
               MOVE WS-I TO WS-POS
               PERFORM P-READNUM THRU P-READNUM-X
               IF WS-NK = 0
                   MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                   MOVE -4 TO DCP-RC
                   GOBACK
               END-IF
               MOVE 0 TO WS-OK
               IF WS-NK = 1
                   IF WS-ND = 4
                       MOVE 1 TO WS-OK
                   END-IF
               ELSE
                   IF WS-NPL = 0
                       IF WS-NF2 = 4
                           MOVE 1 TO WS-OK
                       END-IF
                   ELSE
                       IF WS-NF2 NOT = 0
                           MOVE 1 TO WS-OK
                       END-IF
                   END-IF
               END-IF
               IF WS-OK = 0
                   MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                   MOVE -4 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-NK TO WS-YK
               MOVE WS-NV TO WS-YV
               MOVE WS-NX TO WS-I
           END-IF
           IF WS-I > WS-N
               MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-U (WS-I) TO WS-SEP
           IF WS-SEP = KJ-NEN
               MOVE 1 TO WS-MARKER
           ELSE
               IF (WS-SEP = 46 OR WS-SEP = 47 OR WS-SEP = 45)
                  AND WS-GAN = 0 AND WS-YK = 1
                   MOVE 0 TO WS-MARKER
               ELSE
                   MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                   MOVE -4 TO DCP-RC
                   GOBACK
               END-IF
           END-IF
           ADD 1 TO WS-I
           MOVE WS-I TO WS-POS
           PERFORM P-READNUM THRU P-READNUM-X
           IF WS-NK = 0 OR (WS-NK = 1 AND WS-ND > 2)
              OR (WS-MARKER = 0 AND WS-NK NOT = 1)
               MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF
           MOVE WS-NV TO WS-MV
           MOVE WS-NX TO WS-I
           IF WS-MARKER = 1
               IF WS-I > WS-N
                   MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                   MOVE -4 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-U (WS-I) NOT = KJ-GATSU
                   MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                   MOVE -4 TO DCP-RC
                   GOBACK
               END-IF
               ADD 1 TO WS-I
               IF WS-WITHDAY = 1
                   MOVE WS-I TO WS-POS
                   PERFORM P-READNUM THRU P-READNUM-X
                   IF WS-NK = 0 OR (WS-NK = 1 AND WS-ND > 2)
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   MOVE WS-NV TO WS-DV
                   MOVE WS-NX TO WS-I
                   IF WS-I > WS-N
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   IF WS-U (WS-I) NOT = KJ-NICHI
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   ADD 1 TO WS-I
               END-IF
           ELSE
               IF WS-WITHDAY = 1
                   IF WS-I > WS-N
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   IF WS-U (WS-I) NOT = WS-SEP
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   COMPUTE WS-POS = WS-I + 1
                   PERFORM P-READNUM THRU P-READNUM-X
                   IF WS-NK NOT = 1 OR WS-ND > 2
                       MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
                       MOVE -4 TO DCP-RC
                       GOBACK
                   END-IF
                   MOVE WS-NV TO WS-DV
                   MOVE WS-NX TO WS-I
               END-IF
           END-IF
           IF WS-I NOT = WS-N + 1
               MOVE "HK-DTEXT-0001" TO UF-LAST-ERROR-CODE
               MOVE -4 TO DCP-RC
               GOBACK
           END-IF.
       P-SCAN-X.
           EXIT.

      *    WS-Y・WS-M → WS-DM（その月の日数。年は何年でもよい）
       P-DIMY.
           MOVE WS-DIMN (WS-M) TO WS-DM
           IF WS-M = 2
               PERFORM P-LEAPY
               IF WS-LEAP = 1
                   MOVE 29 TO WS-DM
               END-IF
           END-IF.

       P-LEAPY.
           MOVE 0 TO WS-LEAP
           IF (FUNCTION MOD (WS-Y, 4) = 0
               AND FUNCTION MOD (WS-Y, 100) NOT = 0)
              OR FUNCTION MOD (WS-Y, 400) = 0
               MOVE 1 TO WS-LEAP
           END-IF.

      *    WS-Y・WS-M・WS-D（正しい日。年は何年でもよい）→ WS-ORD
       P-TOORD.
           COMPUTE WS-Y1 = WS-Y - 1
           DIVIDE WS-Y1 BY 4 GIVING WS-Q4
           DIVIDE WS-Y1 BY 100 GIVING WS-Q100
           DIVIDE WS-Y1 BY 400 GIVING WS-Q400
           COMPUTE WS-ORD = WS-Y1 * 365 + WS-Q4 - WS-Q100 + WS-Q400
               + WS-CUMN (WS-M) + WS-D
           IF WS-M > 2
               PERFORM P-LEAPY
               IF WS-LEAP = 1
                   ADD 1 TO WS-ORD
               END-IF
           END-IF.

      *    読み取った日付（WS-ERA・WS-YV・WS-MV・WS-DV）→ WS-ORD
       P-RESOLVE.
           IF WS-ERA = 0
               IF WS-MV < 1 OR WS-MV > 12 OR WS-DV < 1
                   MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-YV TO WS-Y
               MOVE WS-MV TO WS-M
               PERFORM P-DIMY
               IF WS-DV > WS-DM
                   MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-YV < 1 OR WS-YV > 9999
                   MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-DV TO WS-D
               PERFORM P-TOORD
           ELSE
               IF WS-YV < 1
                   MOVE "HK-DATE-0005" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               COMPUTE WS-GY = WS-ERA-SYR (WS-ERA) + WS-YV - 1
               IF WS-MV < 1 OR WS-MV > 12 OR WS-DV < 1
                   MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-GY TO WS-Y
               MOVE WS-MV TO WS-M
               PERFORM P-DIMY
               IF WS-DV > WS-DM
                   MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               MOVE WS-DV TO WS-D
               PERFORM P-TOORD
               IF WS-ORD < 683735
                   MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-ORD < WS-ERA-S (WS-ERA)
                  OR (WS-ERA-L (WS-ERA) > 0
                      AND WS-ORD > WS-ERA-L (WS-ERA))
                   MOVE "HK-DATE-0004" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO DCP-RC
                   GOBACK
               END-IF
               IF WS-ORD > 766644
                   MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
                   MOVE -1 TO DCP-RC
                   GOBACK
               END-IF
           END-IF.

      *    DCP-D (1) → WS-DY・WS-DMM・WS-DD（正しい日の年月日）
       P-DATE1.
           MOVE DCP-D (1) TO WS-P1
           DIVIDE WS-P1 BY 10000 GIVING WS-DY REMAINDER WS-A
           DIVIDE WS-A BY 100 GIVING WS-DMM REMAINDER WS-DD.

       P-DATE2.
           MOVE DCP-D (2) TO WS-P1
           DIVIDE WS-P1 BY 10000 GIVING WS-DY2 REMAINDER WS-A
           DIVIDE WS-A BY 100 GIVING WS-DMM2 REMAINDER WS-DD2.

      *    WS-ORD の元号 → WS-ERA-IDX・WS-EY（1873~2099 の外は -1）
       P-ERAOF.
           IF WS-ORD < 683735 OR WS-ORD > 766644
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE 5 TO WS-ERA-IDX
           PERFORM UNTIL WS-ORD >= WS-ERA-S (WS-ERA-IDX)
               SUBTRACT 1 FROM WS-ERA-IDX
           END-PERFORM
           CALL 'UFDCDAT' USING WS-ORD WS-P1 WS-RC
           DIVIDE WS-P1 BY 10000 GIVING WS-GY
           COMPUTE WS-EY = WS-GY - WS-ERA-SYR (WS-ERA-IDX) + 1.

      *---------------------------------------------------------------
      * 書き出し
      *---------------------------------------------------------------
      *    符号 WS-CODE を結果 RS の後ろに足す
       P-PCODE.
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

      *    WS-TXT の先頭 WS-TXL バイトを足す
       P-PTXT.
           MOVE WS-TXT (1:WS-TXL) TO DCP-RS (DCP-RSL + 1:WS-TXL)
           ADD WS-TXL TO DCP-RSL.

      *    WS-NUMV を 10 進で足す（WS-WID=0 は最小の桁、1 以上はその桁）
       P-PNUM.
           MOVE WS-NUMV TO WS-NED
           MOVE 1 TO WS-W
           IF WS-WID = 0
               PERFORM UNTIL WS-W >= 9 OR WS-NED (WS-W:1) NOT = "0"
                   ADD 1 TO WS-W
               END-PERFORM
           ELSE
               COMPUTE WS-W = 10 - WS-WID
           END-IF
           COMPUTE WS-J = 10 - WS-W
           MOVE WS-NED (WS-W:WS-J) TO DCP-RS (DCP-RSL + 1:WS-J)
           ADD WS-J TO DCP-RSL.

      *    元号の年（元年は「元」）を足す
       P-PEY.
           IF WS-EY = 1
               MOVE KJ-GAN TO WS-CODE
               PERFORM P-PCODE
           ELSE
               MOVE WS-EY TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-PNUM
           END-IF.

      *    "Y年M月D日"（1 つめの日付）
       P-PYMD1.
           MOVE WS-DY TO WS-NUMV
           MOVE 0 TO WS-WID
           PERFORM P-PNUM
           MOVE KJ-NEN TO WS-CODE
           PERFORM P-PCODE
           MOVE WS-DMM TO WS-NUMV
           PERFORM P-PNUM
           MOVE KJ-GATSU TO WS-CODE
           PERFORM P-PCODE
           MOVE WS-DD TO WS-NUMV
           PERFORM P-PNUM
           MOVE KJ-NICHI TO WS-CODE
           PERFORM P-PCODE.

       P-PYMD2.
           MOVE WS-DY2 TO WS-NUMV
           MOVE 0 TO WS-WID
           PERFORM P-PNUM
           MOVE KJ-NEN TO WS-CODE
           PERFORM P-PCODE
           PERFORM P-PMD2.

       P-PMD2.
           MOVE WS-DMM2 TO WS-NUMV
           MOVE 0 TO WS-WID
           PERFORM P-PNUM
           MOVE KJ-GATSU TO WS-CODE
           PERFORM P-PCODE
           PERFORM P-PD2.

       P-PD2.
           MOVE WS-DD2 TO WS-NUMV
           MOVE 0 TO WS-WID
           PERFORM P-PNUM
           MOVE KJ-NICHI TO WS-CODE
           PERFORM P-PCODE.

      *    "令和8年M月D日"（1 つめ。元号は WS-ERA-IDX2・WS-EY2）
       P-PEYMD1.
           MOVE KS-ERA-E (WS-ERA-IDX2) TO WS-TXT
           MOVE 4 TO WS-TXL
           PERFORM P-PTXT
           MOVE WS-EY TO WS-A
           MOVE WS-EY2 TO WS-EY
           PERFORM P-PEY
           MOVE WS-A TO WS-EY
           MOVE KJ-NEN TO WS-CODE
           PERFORM P-PCODE
           MOVE WS-DMM TO WS-NUMV
           MOVE 0 TO WS-WID
           PERFORM P-PNUM
           MOVE KJ-GATSU TO WS-CODE
           PERFORM P-PCODE
           MOVE WS-DD TO WS-NUMV
           PERFORM P-PNUM
           MOVE KJ-NICHI TO WS-CODE
           PERFORM P-PCODE.

      *    "令和9年M月D日"（2 つめ。元号は WS-ERA-IDX・WS-EY）
       P-PEYMD2.
           MOVE KS-ERA-E (WS-ERA-IDX) TO WS-TXT
           MOVE 4 TO WS-TXL
           PERFORM P-PTXT
           PERFORM P-PEY
           MOVE KJ-NEN TO WS-CODE
           PERFORM P-PCODE
           PERFORM P-PMD2.

      *    書式の WS-I から始まる記号 → WS-TK（0 は記号でない）・WS-TKL
       P-TOKFIND.
           MOVE 0 TO WS-TK
           MOVE 0 TO WS-TKL
           PERFORM VARYING WS-W FROM 1 BY 1 UNTIL WS-W > 16 OR WS-TK > 0
               MOVE WS-TOKL (WS-W) TO WS-B1
               IF WS-I + WS-B1 - 1 <= WS-N
                   MOVE 1 TO WS-OK
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-B1
                       COMPUTE WS-CODE =
                           FUNCTION ORD (WS-TOKS (WS-W) (WS-K:1)) - 1
                       IF WS-U (WS-I + WS-K - 1) NOT = WS-CODE
                           MOVE 0 TO WS-OK
                       END-IF
                   END-PERFORM
                   IF WS-OK = 1
                       MOVE WS-W TO WS-TK
                       MOVE WS-B1 TO WS-TKL
                   END-IF
               END-IF
           END-PERFORM.

      *    記号 WS-TK を日付 WS-N1（WS-DY・WS-DMM・WS-DD・WS-WD）で書く
       P-TOKOUT.
           IF WS-TK = 5 OR WS-TK = 10 OR WS-TK = 11 OR WS-TK = 14
              OR WS-TK = 15 OR WS-TK = 16
               MOVE WS-N1 TO WS-ORD
               PERFORM P-ERAOF
           END-IF
           EVALUATE WS-TK
           WHEN 1
               MOVE WS-DY TO WS-NUMV
               MOVE 4 TO WS-WID
               PERFORM P-PNUM
           WHEN 2
               MOVE WS-WDL-E (WS-WD) TO WS-TXT
               MOVE WS-WDLL-E (WS-WD) TO WS-TXL
               PERFORM P-PTXT
           WHEN 3
               MOVE KJ-WDK-C (WS-WD) TO WS-CODE
               PERFORM P-PCODE
               MOVE KS-YOBI TO DCP-RS (DCP-RSL + 1:KS-YOBI-L)
               ADD KS-YOBI-L TO DCP-RSL
           WHEN 4
               MOVE WS-WDE3-E (WS-WD) TO WS-TXT
               MOVE 3 TO WS-TXL
               PERFORM P-PTXT
           WHEN 5
               MOVE KS-ERA-E (WS-ERA-IDX) TO WS-TXT
               MOVE 4 TO WS-TXL
               PERFORM P-PTXT
           WHEN 6
               MOVE KJ-WDK-C (WS-WD) TO WS-CODE
               PERFORM P-PCODE
           WHEN 7
               COMPUTE WS-NUMV = FUNCTION MOD (WS-DY, 100)
               MOVE 2 TO WS-WID
               PERFORM P-PNUM
           WHEN 8
               MOVE WS-DMM TO WS-NUMV
               MOVE 2 TO WS-WID
               PERFORM P-PNUM
           WHEN 9
               MOVE WS-DD TO WS-NUMV
               MOVE 2 TO WS-WID
               PERFORM P-PNUM
           WHEN 10
               MOVE KJ-ERA1-C (WS-ERA-IDX) TO WS-CODE
               PERFORM P-PCODE
           WHEN 11
               MOVE WS-EY TO WS-NUMV
               MOVE 2 TO WS-WID
               PERFORM P-PNUM
           WHEN 12
               MOVE WS-DMM TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-PNUM
           WHEN 13
               MOVE WS-DD TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-PNUM
           WHEN 14
               MOVE WS-ERA-LET (WS-ERA-IDX:1) TO WS-TXT
               MOVE 1 TO WS-TXL
               PERFORM P-PTXT
           WHEN 15
               MOVE WS-EY TO WS-NUMV
               MOVE 0 TO WS-WID
               PERFORM P-PNUM
           WHEN OTHER
               PERFORM P-PEY
           END-EVALUATE.
