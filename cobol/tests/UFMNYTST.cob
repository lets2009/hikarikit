      *****************************************************************
      * UFMNYTST  JP Hikari Kit 金額モジュール（COBOL 版）のテスト
      *
      *   ./build/ufmnytst [build のパス]
      *
      *   tools/gen_cobol_money_testdata.py が作った、正解表を CP932 に
      *   直したファイル（build/money_*.sjis.tsv。漢数字などの期待値は
      *   16 進）の全行と、このファイルに書いた追加のケースを照合する。
      *   文字列を返すもの（漢数字・大字・領収書・3 桁区切り）は、
      *   出力欄ぴったり（成功）と 1 バイト足りない（-3）の確認も行う。
      *   COBOL の桁に入らない行（金額 S9(15) に入らない ±10^15、
      *   税率 9(3) に入らない負の税率）は「対応外」として数えて表示する。
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *   （ファイルを読む LINE SEQUENTIAL と ACCEPT ... FROM
      *     COMMAND-LINE はテストだけが使う。製品のサブプログラムは
      *     使わない）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNYTST.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TSV-FILE ASSIGN TO WS-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  TSV-FILE.
       01  TSV-REC             PIC X(1000).
       WORKING-STORAGE SECTION.
       COPY UFMNTAB.
       01  WS-DIR              PIC X(200) VALUE SPACES.
       01  WS-NAME             PIC X(40).
       01  WS-PATH             PIC X(300).
       01  WS-FS               PIC XX.
       01  WS-EOF              PIC X.
       01  WS-PASS             PIC 9(7) VALUE 0.
       01  WS-FAIL             PIC 9(7) VALUE 0.
       01  WS-SHOWN            PIC 9(4) VALUE 0.
       01  WS-ROWS             PIC 9(7) VALUE 0.
       01  WS-UNREP            PIC 9(7) VALUE 0.
       01  WS-UNREP-ALL        PIC 9(7) VALUE 0.
       01  WS-OKF              PIC X.
       01  WS-MSG              PIC X(300).
       01  WS-ED1              PIC Z(6)9.
       01  WS-ED2              PIC Z(6)9.
       01  WS-ED3              PIC Z(6)9.
       01  WS-FLDS.
           05  WS-FLD          PIC X(400) OCCURS 6 TIMES.
       01  WS-FLENS.
           05  WS-FL           PIC 9(4) OCCURS 6 TIMES.
       01  WS-K                PIC 9(7).
       01  WS-NCOL             PIC 9.
       01  WS-BIG              PIC 9.
       01  WS-J                PIC 9(7).
       01  WS-M                PIC 9.
       01  WS-IX               PIC 9.
       01  WS-FILE-PASS-BASE   PIC 9(7).
       01  WS-FILE-PASS        PIC 9(7).
      *    呼び出しの引数と戻り
       01  WS-N1               PIC S9(18).
       01  WS-N2               PIC S9(18).
       01  WS-RESULT           PIC S9(18).
       01  WS-EXV              PIC S9(18).
       01  WS-AMT              PIC S9(15).
       01  WS-RATE             PIC 9(3).
       01  WS-TAX              PIC S9(15).
       01  WS-OTHER            PIC S9(16).
       01  WS-OTHER15          PIC S9(15).
       01  WS-RC               PIC S9(4).
       01  WS-MODE             PIC 9.
       01  WS-INCL             PIC 9.
       01  WS-BADLN            PIC 9 VALUE 0.
       01  WS-STYLE            PIC 9.
       01  WS-KIND             PIC 9.
       01  WS-OUT              PIC X(4096).
       01  WS-SIZE             PIC S9(9).
       01  WS-OUTLEN           PIC S9(9).
      *    期待値
       01  WS-EXP              PIC X(400).
       01  WS-EXPLEN           PIC S9(9).
       01  WS-EXRC             PIC S9(4).
       01  WS-HEXCH            PIC X(16) VALUE "0123456789ABCDEF".
       01  WS-B                PIC 9(3).
       01  WS-HI               PIC 9(3).
       01  WS-LO               PIC 9(3).
       01  WS-NIB              PIC 9(3).
       01  WS-HOW              PIC X(60).
       01  WS-EDN              PIC -(17)9.
       01  WS-EDR              PIC -(3)9.
      *    インボイスの組み立て
       01  WS-PART             PIC X(100).
       01  WS-PTR              PIC 9(4).
       01  WS-RS               PIC X(30).
       01  WS-AS               PIC X(30).
       01  WS-CNT              PIC S9(4).
       01  WS-RCNT             PIC S9(4).
       01  WS-GOT              PIC X(1000).
       01  WS-GP               PIC 9(4).
       01  WS-GLEN             PIC 9(4).
       01  WS-I                PIC 9(4).
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT WS-DIR FROM COMMAND-LINE
           IF WS-DIR = SPACES
               MOVE "build" TO WS-DIR
           END-IF
           MOVE 0 TO RETURN-CODE
           DISPLAY "金額モジュール（COBOL 版）"
           PERFORM TEST-ROUND
           PERFORM TEST-TAX
           PERFORM TEST-INCLUDED
           PERFORM TEST-INVOICE
           PERFORM TEST-KANJI
           PERFORM TEST-COMMAS
           PERFORM TEST-EXTRA
           PERFORM SHOW-SKIPPED
           DISPLAY " "
           MOVE WS-PASS TO WS-ED1
           MOVE WS-FAIL TO WS-ED2
           MOVE WS-UNREP-ALL TO WS-ED3
           DISPLAY "金額 結果: 成功 " FUNCTION TRIM (WS-ED1)
                   " / 失敗 " FUNCTION TRIM (WS-ED2)
                   " / 対応外 " FUNCTION TRIM (WS-ED3) " 行"
           IF WS-FAIL NOT = 0
               MOVE 1 TO RETURN-CODE
           END-IF
           STOP RUN.

      *---------------------------------------------------------------
      * 共通の部品
      *---------------------------------------------------------------
       CHECK-IT.
           IF WS-OKF = "Y"
               ADD 1 TO WS-PASS
           ELSE
               ADD 1 TO WS-FAIL
               IF WS-SHOWN < 30
                   ADD 1 TO WS-SHOWN
                   DISPLAY "  NG " FUNCTION TRIM (WS-MSG)
               END-IF
           END-IF.

       OPEN-TSV.
           MOVE SPACES TO WS-PATH
           STRING WS-DIR DELIMITED BY SPACE
                  "/" DELIMITED BY SIZE
                  WS-NAME DELIMITED BY SPACE
               INTO WS-PATH
           OPEN INPUT TSV-FILE
           IF WS-FS NOT = "00"
               DISPLAY "ファイルを開けません: " WS-PATH
               ADD 1 TO WS-FAIL
               MOVE "Y" TO WS-EOF
           ELSE
               MOVE "N" TO WS-EOF
               MOVE 0 TO WS-ROWS
               MOVE 0 TO WS-UNREP
               MOVE WS-PASS TO WS-FILE-PASS-BASE
           END-IF.

      *    次の行を読んで WS-FLD(1~6) と長さ WS-FL に分ける
       NEXT-ROW.
           READ TSV-FILE
               AT END MOVE "Y" TO WS-EOF
           END-READ
           IF WS-EOF NOT = "Y"
               ADD 1 TO WS-ROWS
               MOVE SPACES TO WS-FLDS
               UNSTRING TSV-REC DELIMITED BY X"09"
                   INTO WS-FLD (1) WS-FLD (2) WS-FLD (3)
                        WS-FLD (4) WS-FLD (5) WS-FLD (6)
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 6
                   MOVE 400 TO WS-FL (WS-K)
                   PERFORM UNTIL WS-FL (WS-K) = 0
                       OR WS-FLD (WS-K) (WS-FL (WS-K):1) NOT = SPACE
                       SUBTRACT 1 FROM WS-FL (WS-K)
                   END-PERFORM
               END-PERFORM
           END-IF.

       CLOSE-TSV.
           IF WS-FS = "00" OR WS-FS = "10"
               CLOSE TSV-FILE
           END-IF
           MOVE WS-ROWS TO WS-ED1
           COMPUTE WS-FILE-PASS = WS-PASS - WS-FILE-PASS-BASE
           MOVE WS-FILE-PASS TO WS-ED2
           MOVE WS-UNREP TO WS-ED3
           ADD WS-UNREP TO WS-UNREP-ALL
           DISPLAY "  " FUNCTION TRIM (WS-NAME) ": "
                   FUNCTION TRIM (WS-ED1) " 行 / 照合 "
                   FUNCTION TRIM (WS-ED2) " 件成功 / 対応外 "
                   FUNCTION TRIM (WS-ED3) " 行".

      *    先頭 WS-NCOL 列の数が S9(18) に入らなければ WS-BIG を 1 に
      *    （64 ビットの端の行は COBOL の桁に入らないので対応外）
       TOO-BIG.
           MOVE 0 TO WS-BIG
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-NCOL
               IF WS-FL (WS-K) > 19
                   MOVE 1 TO WS-BIG
               END-IF
               IF WS-FL (WS-K) = 19 AND WS-FLD (WS-K) (1:1) NOT = "-"
                   MOVE 1 TO WS-BIG
               END-IF
           END-PERFORM.

      *    WS-FLD(WS-IX) の数値を WS-N1 に
       GET-NUM.
           COMPUTE WS-N1 = FUNCTION NUMVAL (WS-FLD (WS-IX)).

      *    WS-FLD(WS-IX) の 16 進を WS-EXP / WS-EXPLEN に
       DECODE-HEX.
           MOVE SPACES TO WS-EXP
           COMPUTE WS-EXPLEN = WS-FL (WS-IX) / 2
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-EXPLEN
               COMPUTE WS-K = WS-J * 2 - 1
               COMPUTE WS-NIB =
                   FUNCTION ORD (WS-FLD (WS-IX) (WS-K:1)) - 1
               PERFORM NIBBLE-OF
               MOVE WS-NIB TO WS-HI
               COMPUTE WS-NIB =
                   FUNCTION ORD (WS-FLD (WS-IX) (WS-K + 1:1)) - 1
               PERFORM NIBBLE-OF
               MOVE WS-NIB TO WS-LO
               COMPUTE WS-B = WS-HI * 16 + WS-LO
               MOVE FUNCTION CHAR (WS-B + 1) TO WS-EXP (WS-J:1)
           END-PERFORM.

      *    文字コード（0~9 は 48~57、A~F は 65~70）を 0~15 に
       NIBBLE-OF.
           IF WS-NIB > 57
               COMPUTE WS-NIB = WS-NIB - 55
           ELSE
               COMPUTE WS-NIB = WS-NIB - 48
           END-IF.

      *    WS-IX 列が !INVALID なら WS-EXRC = -1、でなければ 0
       IS-INVALID.
           MOVE 0 TO WS-EXRC
           IF WS-FL (WS-IX) = 8
              AND WS-FLD (WS-IX) (1:8) = "!INVALID"
               MOVE -1 TO WS-EXRC
           END-IF.

      *---------------------------------------------------------------
      * 端数処理（numerator / denominator / 4 つの結果）
      *---------------------------------------------------------------
       TEST-ROUND.
           MOVE "money_round.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   MOVE 6 TO WS-NCOL
                   PERFORM TOO-BIG
                   IF WS-BIG = 1
                       ADD 1 TO WS-UNREP
                       EXIT PERFORM CYCLE
                   END-IF
                   MOVE 1 TO WS-IX
                   PERFORM GET-NUM
                   MOVE WS-N1 TO WS-N2
                   MOVE 2 TO WS-IX
                   PERFORM GET-NUM
                   PERFORM VARYING WS-M FROM 0 BY 1 UNTIL WS-M > 3
                       COMPUTE WS-IX = WS-M + 3
                       COMPUTE WS-EXV =
                           FUNCTION NUMVAL (WS-FLD (WS-IX))
                       MOVE WS-M TO WS-MODE
                       CALL 'UFMNRND' USING WS-N2 WS-N1 WS-MODE
                                            WS-RESULT WS-RC
                       MOVE "N" TO WS-OKF
                       IF WS-RC = 0 AND WS-RESULT = WS-EXV
                           MOVE "Y" TO WS-OKF
                       END-IF
                       MOVE WS-N2 TO WS-EDN
                       MOVE SPACES TO WS-MSG
                       STRING "round 行 " WS-ROWS " 分子="
                              FUNCTION TRIM (WS-EDN) " 方法=" WS-M
                              " rc=" WS-RC
                              DELIMITED BY SIZE INTO WS-MSG
                       PERFORM CHECK-IT
                   END-PERFORM
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *---------------------------------------------------------------
      * 外税（net / rate / 4 つの消費税）
      *---------------------------------------------------------------
       TEST-TAX.
           MOVE "money_tax.sjis.tsv" TO WS-NAME
           MOVE 1 TO WS-KIND
           PERFORM TAX-FILE.

       TEST-INCLUDED.
           MOVE "money_tax_included.sjis.tsv" TO WS-NAME
           MOVE 2 TO WS-KIND
           PERFORM TAX-FILE.

       TAX-FILE.
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   MOVE 1 TO WS-IX
                   PERFORM GET-NUM
                   MOVE WS-N1 TO WS-N2
                   MOVE 2 TO WS-IX
                   PERFORM GET-NUM
      *            S9(15) 9(3) に入らない行は対応外
                   IF WS-N2 >= 1000000000000000
                      OR WS-N2 <= -1000000000000000
                      OR WS-N1 < 0 OR WS-N1 > 999
                       ADD 1 TO WS-UNREP
                   ELSE
                       MOVE WS-N2 TO WS-AMT
                       MOVE WS-N1 TO WS-RATE
                       PERFORM TAX-ROW
                   END-IF
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       TAX-ROW.
           PERFORM VARYING WS-M FROM 0 BY 1 UNTIL WS-M > 3
               COMPUTE WS-IX = WS-M + 3
               PERFORM IS-INVALID
               MOVE WS-M TO WS-MODE
               MOVE 99 TO WS-TAX
               IF WS-KIND = 1
                   CALL 'UFMNTAX' USING WS-AMT WS-RATE WS-MODE
                                        WS-TAX WS-OTHER WS-RC
               ELSE
                   CALL 'UFMNTXI' USING WS-AMT WS-RATE WS-MODE
                                        WS-TAX WS-OTHER15 WS-RC
                   MOVE WS-OTHER15 TO WS-OTHER
               END-IF
               MOVE "N" TO WS-OKF
               IF WS-EXRC = -1
                   IF WS-RC = -1 AND WS-TAX = 0 AND WS-OTHER = 0
                       MOVE "Y" TO WS-OKF
                   END-IF
               ELSE
                   COMPUTE WS-EXV =
                       FUNCTION NUMVAL (WS-FLD (WS-IX))
                   IF WS-RC = 0 AND WS-TAX = WS-EXV
                       IF WS-KIND = 1
                           IF WS-OTHER = WS-AMT + WS-EXV
                               MOVE "Y" TO WS-OKF
                           END-IF
                       ELSE
                           IF WS-OTHER = WS-AMT - WS-EXV
                               MOVE "Y" TO WS-OKF
                           END-IF
                       END-IF
                   END-IF
               END-IF
               MOVE WS-AMT TO WS-EDN
               MOVE WS-RATE TO WS-EDR
               MOVE SPACES TO WS-MSG
               STRING FUNCTION TRIM (WS-NAME) " 行 " WS-ROWS
                      " 金額=" FUNCTION TRIM (WS-EDN)
                      " 税率=" FUNCTION TRIM (WS-EDR)
                      " 方法=" WS-M " rc=" WS-RC
                      DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
           END-PERFORM.

      *---------------------------------------------------------------
      * インボイス（lines / inclusive / mode / expected）
      *---------------------------------------------------------------
       TEST-INVOICE.
           MOVE "money_invoice.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM PARSE-LINES
                   COMPUTE WS-INCL = FUNCTION NUMVAL (WS-FLD (2))
                   COMPUTE WS-MODE = FUNCTION NUMVAL (WS-FLD (3))
                   IF WS-BADLN = 1
      *                明細の金額が S9(15)・税率が 9(3) に入らない行は対応外
                       ADD 1 TO WS-UNREP
                   ELSE
                   PERFORM CALL-INVOICE
                   MOVE 4 TO WS-IX
                   PERFORM IS-INVALID
                   MOVE "N" TO WS-OKF
                   IF WS-EXRC = -1
                       IF WS-RC < 0 AND WS-RCNT = 0
                           MOVE "Y" TO WS-OKF
                       END-IF
                   ELSE
                       IF WS-RC = 0
                           PERFORM FORMAT-RESULT
                           IF WS-GLEN = WS-FL (4)
                              AND (WS-GLEN = 0
                                   OR WS-GOT (1:WS-GLEN)
                                      = WS-FLD (4) (1:WS-GLEN))
                               MOVE "Y" TO WS-OKF
                           END-IF
                       END-IF
                   END-IF
                   MOVE SPACES TO WS-MSG
                   STRING "invoice 行 " WS-ROWS " ["
                          WS-FLD (1) (1:WS-FL (1)) "] 内税="
                          WS-INCL " 方法=" WS-MODE " rc=" WS-RC
                          DELIMITED BY SIZE INTO WS-MSG
                   PERFORM CHECK-IT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       CALL-INVOICE.
           MOVE 0 TO WS-RCNT
           CALL 'UFMNINV' USING WS-CNT UF-INV-LINES WS-INCL WS-MODE
                                WS-RCNT UF-INV-RESULT WS-RC.

      *    "10:1000;8:500" → UF-INV-LINES / WS-CNT
       PARSE-LINES.
           MOVE 0 TO WS-CNT
           MOVE 0 TO WS-BADLN
           MOVE 1 TO WS-PTR
           PERFORM UNTIL WS-PTR > WS-FL (1)
               MOVE SPACES TO WS-PART
               UNSTRING WS-FLD (1) (1:WS-FL (1)) DELIMITED BY ";"
                   INTO WS-PART WITH POINTER WS-PTR
               MOVE SPACES TO WS-RS WS-AS
               UNSTRING WS-PART DELIMITED BY ":" INTO WS-RS WS-AS
               ADD 1 TO WS-CNT
               COMPUTE WS-N1 = FUNCTION NUMVAL (WS-RS)
               COMPUTE WS-N2 = FUNCTION NUMVAL (WS-AS)
               IF WS-N1 < 0 OR WS-N1 > 999
                  OR WS-N2 >= 1000000000000000
                  OR WS-N2 <= -1000000000000000
                   MOVE 1 TO WS-BADLN
               END-IF
               COMPUTE UF-INV-RATE (WS-CNT) =
                   FUNCTION NUMVAL (WS-RS)
               COMPUTE UF-INV-AMOUNT (WS-CNT) =
                   FUNCTION NUMVAL (WS-AS)
           END-PERFORM.

      *    結果の表 → "10:3000:300:3300;8:500:40:540" を WS-GOT に
       FORMAT-RESULT.
           MOVE SPACES TO WS-GOT
           MOVE 1 TO WS-GP
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RCNT
               IF WS-I > 1
                   STRING ";" DELIMITED BY SIZE INTO WS-GOT
                       WITH POINTER WS-GP
               END-IF
               MOVE UF-INV-RRATE (WS-I) TO WS-EDN
               STRING FUNCTION TRIM (WS-EDN) ":" DELIMITED BY SIZE
                   INTO WS-GOT WITH POINTER WS-GP
               MOVE UF-INV-RNET (WS-I) TO WS-EDN
               STRING FUNCTION TRIM (WS-EDN) ":" DELIMITED BY SIZE
                   INTO WS-GOT WITH POINTER WS-GP
               MOVE UF-INV-RTAX (WS-I) TO WS-EDN
               STRING FUNCTION TRIM (WS-EDN) ":" DELIMITED BY SIZE
                   INTO WS-GOT WITH POINTER WS-GP
               MOVE UF-INV-RGROSS (WS-I) TO WS-EDN
               STRING FUNCTION TRIM (WS-EDN) DELIMITED BY SIZE
                   INTO WS-GOT WITH POINTER WS-GP
           END-PERFORM
           COMPUTE WS-GLEN = WS-GP - 1.

      *---------------------------------------------------------------
      * 漢数字・大字・領収書（number / kanji / daiji / receipt）
      *---------------------------------------------------------------
       TEST-KANJI.
           MOVE "money_kanji.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   MOVE 1 TO WS-IX
                   PERFORM GET-NUM
                   MOVE 1 TO WS-KIND
                   MOVE 2 TO WS-IX
                   PERFORM STR-CASE
                   MOVE 2 TO WS-KIND
                   MOVE 3 TO WS-IX
                   PERFORM STR-CASE
                   MOVE 3 TO WS-KIND
                   MOVE 4 TO WS-IX
                   PERFORM STR-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       TEST-COMMAS.
           MOVE "money_commas.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   MOVE 1 TO WS-NCOL
                   PERFORM TOO-BIG
                   IF WS-BIG = 1
                       ADD 1 TO WS-UNREP
                       EXIT PERFORM CYCLE
                   END-IF
                   MOVE 1 TO WS-IX
                   PERFORM GET-NUM
                   MOVE 4 TO WS-KIND
                   MOVE 2 TO WS-IX
                   PERFORM STR-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *    WS-N1 を WS-KIND（1 漢数字 2 大字 3 領収書 4 3 桁区切り）で
      *    文字列にして、WS-FLD(WS-IX) の期待値（16 進。4 は ASCII）と
      *    照合。出力欄ぴったり・1 バイト足りない（-3）も試す
       STR-CASE.
           PERFORM IS-INVALID
           MOVE 0 TO WS-EXPLEN
           MOVE SPACES TO WS-EXP
           IF WS-EXRC = 0
               IF WS-KIND = 4
                   MOVE WS-FL (WS-IX) TO WS-EXPLEN
                   MOVE WS-FLD (WS-IX) (1:WS-EXPLEN) TO WS-EXP
               ELSE
                   PERFORM DECODE-HEX
               END-IF
           END-IF
           MOVE ALL "#" TO WS-OUT
           MOVE 4096 TO WS-SIZE
           PERFORM CALL-STR
           MOVE "Y" TO WS-OKF
           IF WS-EXRC = -1
               IF WS-RC NOT = -1 OR WS-OUTLEN NOT = 0
                   MOVE "N" TO WS-OKF
               END-IF
           ELSE
               IF WS-RC NOT = 0 OR WS-OUTLEN NOT = WS-EXPLEN
                  OR WS-OUT (1:WS-EXPLEN) NOT = WS-EXP (1:WS-EXPLEN)
                   MOVE "N" TO WS-OKF
               END-IF
           END-IF
           MOVE SPACES TO WS-MSG
           MOVE WS-N1 TO WS-EDN
           STRING FUNCTION TRIM (WS-NAME) " 行 " WS-ROWS
                  " 種類=" WS-KIND " 数=" FUNCTION TRIM (WS-EDN)
                  " rc=" WS-RC DELIMITED BY SIZE INTO WS-MSG
           PERFORM CHECK-IT
           IF WS-EXRC = 0 AND WS-EXPLEN > 0
      *        出力欄ぴったり
               MOVE ALL "#" TO WS-OUT
               MOVE WS-EXPLEN TO WS-SIZE
               PERFORM CALL-STR
               MOVE "Y" TO WS-OKF
               IF WS-RC NOT = 0 OR WS-OUTLEN NOT = WS-EXPLEN
                  OR WS-OUT (1:WS-EXPLEN) NOT = WS-EXP (1:WS-EXPLEN)
                  OR WS-OUT (WS-EXPLEN + 1:1) NOT = "#"
                   MOVE "N" TO WS-OKF
               END-IF
               MOVE SPACES TO WS-MSG
               STRING FUNCTION TRIM (WS-NAME) " 行 " WS-ROWS
                      " 出力欄ぴったりで失敗 種類=" WS-KIND
                      DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
      *        1 バイト足りない
               MOVE ALL "#" TO WS-OUT
               COMPUTE WS-SIZE = WS-EXPLEN - 1
               PERFORM CALL-STR
               MOVE "Y" TO WS-OKF
               IF WS-RC NOT = -3 OR WS-OUTLEN NOT = 0
                   MOVE "N" TO WS-OKF
               END-IF
               MOVE SPACES TO WS-MSG
               STRING FUNCTION TRIM (WS-NAME) " 行 " WS-ROWS
                      " 1 バイト不足で rc -3 でない 種類="
                      WS-KIND DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
           END-IF.

       CALL-STR.
           EVALUATE WS-KIND
           WHEN 1
               MOVE 0 TO WS-STYLE
               CALL 'UFMNKAN' USING WS-N1 WS-STYLE WS-OUT WS-SIZE
                                    WS-OUTLEN WS-RC
           WHEN 2
               MOVE 1 TO WS-STYLE
               CALL 'UFMNKAN' USING WS-N1 WS-STYLE WS-OUT WS-SIZE
                                    WS-OUTLEN WS-RC
           WHEN 3
               CALL 'UFMNRCP' USING WS-N1 WS-OUT WS-SIZE
                                    WS-OUTLEN WS-RC
           WHEN 4
               CALL 'UFMNCOM' USING WS-N1 WS-OUT WS-SIZE
                                    WS-OUTLEN WS-RC
           END-EVALUATE.

      *---------------------------------------------------------------
      * 追加のケース（正解表に無い境目・エラー）
      *---------------------------------------------------------------
       TEST-EXTRA.
           MOVE "追加ケース" TO WS-NAME
      *    端数処理: 桁あふれしない（S9(18) の最大）
           MOVE 999999999999999999 TO WS-N1
           MOVE 2 TO WS-N2
           MOVE 1 TO WS-MODE
           CALL 'UFMNRND' USING WS-N1 WS-N2 WS-MODE WS-RESULT WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-RESULT NOT = 500000000000000000
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "端数処理: 最大値の四捨五入" TO WS-MSG
           PERFORM CHECK-IT
      *    端数処理: 負の数は 0 を中心に対称（-3/2 の四捨五入は -2）
           MOVE -3 TO WS-N1
           CALL 'UFMNRND' USING WS-N1 WS-N2 WS-MODE WS-RESULT WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-RESULT NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "端数処理: -3/2 の四捨五入" TO WS-MSG
           PERFORM CHECK-IT
      *    端数処理: 分母 0 は rc -2、方法 4 は rc -2
           MOVE 0 TO WS-N2
           CALL 'UFMNRND' USING WS-N1 WS-N2 WS-MODE WS-RESULT WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "端数処理: 分母 0" TO WS-MSG
           PERFORM CHECK-IT
           MOVE 2 TO WS-N2
           MOVE 4 TO WS-MODE
           CALL 'UFMNRND' USING WS-N1 WS-N2 WS-MODE WS-RESULT WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "端数処理: 方法 4" TO WS-MSG
           PERFORM CHECK-IT
      *    外税・内税: 方法 4 は rc -2
           MOVE 1000 TO WS-AMT
           MOVE 10 TO WS-RATE
           CALL 'UFMNTAX' USING WS-AMT WS-RATE WS-MODE WS-TAX
                                WS-OTHER WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "外税: 方法 4" TO WS-MSG
           PERFORM CHECK-IT
      *    外税: 最大の金額 × 100%
           MOVE 999999999999999 TO WS-AMT
           MOVE 100 TO WS-RATE
           MOVE 0 TO WS-MODE
           CALL 'UFMNTAX' USING WS-AMT WS-RATE WS-MODE WS-TAX
                                WS-OTHER WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-TAX NOT = 999999999999999
              OR WS-OTHER NOT = 1999999999999998
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "外税: 最大金額 100%" TO WS-MSG
           PERFORM CHECK-IT
      *    インボイス: 明細 0 件は結果 0 件
           MOVE 0 TO WS-CNT
           MOVE 0 TO WS-INCL
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-RCNT NOT = 0
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 明細 0 件" TO WS-MSG
           PERFORM CHECK-IT
      *    インボイス: 500 行はよい・501 行と -1 行は rc -1
           MOVE 500 TO WS-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 500
               MOVE 10 TO UF-INV-RATE (WS-I)
               MOVE 1000 TO UF-INV-AMOUNT (WS-I)
           END-PERFORM
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-RCNT NOT = 1
              OR UF-INV-RNET (1) NOT = 500000
              OR UF-INV-RTAX (1) NOT = 50000
              OR UF-INV-RGROSS (1) NOT = 550000
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 500 行" TO WS-MSG
           PERFORM CHECK-IT
           MOVE 501 TO WS-CNT
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -1 OR WS-RCNT NOT = 0
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 501 行" TO WS-MSG
           PERFORM CHECK-IT
           MOVE -1 TO WS-CNT
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -1
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 明細数 -1" TO WS-MSG
           PERFORM CHECK-IT
      *    インボイス: 税率 101・内税フラグ 2・方法 4
           MOVE 1 TO WS-CNT
           MOVE 101 TO UF-INV-RATE (1)
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -1
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 税率 101" TO WS-MSG
           PERFORM CHECK-IT
           MOVE 10 TO UF-INV-RATE (1)
           MOVE 2 TO WS-INCL
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 内税フラグ 2" TO WS-MSG
           PERFORM CHECK-IT
           MOVE 0 TO WS-INCL
           MOVE 4 TO WS-MODE
           PERFORM CALL-INVOICE
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "インボイス: 方法 4" TO WS-MSG
           PERFORM CHECK-IT
      *    出力欄の大きさが範囲外は rc -1（漢数字・領収書・区切り）
           MOVE 5 TO WS-N1
           MOVE 5000 TO WS-SIZE
           PERFORM VARYING WS-KIND FROM 1 BY 1 UNTIL WS-KIND > 4
               PERFORM CALL-STR
               MOVE "Y" TO WS-OKF
               IF WS-RC NOT = -1
                   MOVE "N" TO WS-OKF
               END-IF
               MOVE SPACES TO WS-MSG
               STRING "出力欄 5000 が rc -1 でない 種類="
                      WS-KIND DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
           END-PERFORM
      *    漢数字の種類 2 は rc -2
           MOVE 2 TO WS-STYLE
           MOVE 4096 TO WS-SIZE
           CALL 'UFMNKAN' USING WS-N1 WS-STYLE WS-OUT WS-SIZE
                                WS-OUTLEN WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
           END-IF
           MOVE "漢数字: 種類 2" TO WS-MSG
           PERFORM CHECK-IT
           MOVE WS-PASS TO WS-ED1
           DISPLAY "  追加ケース後の累計成功 "
                   FUNCTION TRIM (WS-ED1) " 件".

      *---------------------------------------------------------------
      * 対応外の行（CP932 で表せない）
      *---------------------------------------------------------------
       SHOW-SKIPPED.
           MOVE "money_skipped.tsv" TO WS-NAME
           MOVE SPACES TO WS-PATH
           STRING WS-DIR DELIMITED BY SPACE
                  "/" DELIMITED BY SIZE
                  WS-NAME DELIMITED BY SPACE
               INTO WS-PATH
           OPEN INPUT TSV-FILE
           IF WS-FS NOT = "00"
               DISPLAY "ファイルを開けません: " WS-PATH
               ADD 1 TO WS-FAIL
           ELSE
               MOVE "N" TO WS-EOF
               MOVE 0 TO WS-K
               PERFORM UNTIL WS-EOF = "Y"
                   READ TSV-FILE
                       AT END MOVE "Y" TO WS-EOF
                   END-READ
                   IF WS-EOF NOT = "Y"
                       ADD 1 TO WS-K
                       DISPLAY "    " FUNCTION TRIM (TSV-REC)
                   END-IF
               END-PERFORM
               CLOSE TSV-FILE
               MOVE WS-K TO WS-ED1
               DISPLAY "  CP932 で表せない対応外 "
                       FUNCTION TRIM (WS-ED1) " 行"
           END-IF.
