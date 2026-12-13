      *****************************************************************
      * UFNUMTST  JP Hikari Kit 番号モジュール（COBOL 版）のテスト
      *
      *   ./build/ufnumtst [build のパス]
      *
      *   tools/gen_cobol_number_testdata.py が作った、正解表を CP932 に
      *   直したファイル（build/number_*.sjis.tsv。入力の列は 16 進）の
      *   全行と、このファイルに 16 進で書いた追加のケースを照合する。
      *   文字列を返す 3 つ（正規化・電話・郵便）は、出力欄ぴったり
      *   （成功）と 1 バイト足りない（-3）の確認も行う。
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *   （ファイルを読む LINE SEQUENTIAL と ACCEPT ... FROM
      *     COMMAND-LINE はテストだけが使う。製品のサブプログラムは
      *     使わない）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNUMTST.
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
       01  WS-DIR              PIC X(200) VALUE SPACES.
       01  WS-NAME             PIC X(40).
       01  WS-PATH             PIC X(300).
       01  WS-FS               PIC XX.
       01  WS-EOF              PIC X.
       01  WS-PASS             PIC 9(7) VALUE 0.
       01  WS-FAIL             PIC 9(7) VALUE 0.
       01  WS-SHOWN            PIC 9(4) VALUE 0.
       01  WS-ROWS             PIC 9(7) VALUE 0.
       01  WS-OKF              PIC X.
       01  WS-MSG              PIC X(300).
       01  WS-ED1              PIC Z(6)9.
       01  WS-ED2              PIC Z(6)9.
       01  WS-FLDS.
           05  WS-FLD          PIC X(400) OCCURS 3 TIMES.
       01  WS-FLENS.
           05  WS-FL           PIC 9(4) OCCURS 3 TIMES.
       01  WS-K                PIC 9(7).
       01  WS-J                PIC 9(7).
       01  WS-IX               PIC 9.
       01  WS-EXCOL            PIC 9.
      *    呼び出しの引数と戻り
       01  WS-KIND             PIC 9.
       01  WS-IN               PIC X(4096).
       01  WS-INLEN            PIC S9(9).
       01  WS-OUT              PIC X(4096).
       01  WS-SIZE             PIC S9(9).
       01  WS-OUTLEN           PIC S9(9).
       01  WS-RES              PIC 9.
       01  WS-DIGIT            PIC 9.
       01  WS-RC               PIC S9(4).
      *    期待値
       01  WS-EXP              PIC X(400).
       01  WS-EXPLEN           PIC S9(9).
       01  WS-EXRC             PIC S9(4).
       01  WS-EXNUM            PIC 9.
       01  WS-HEXCH            PIC X(16) VALUE "0123456789ABCDEF".
       01  WS-B                PIC 9(3).
       01  WS-HI               PIC 9(3).
       01  WS-LO               PIC 9(3).
       01  WS-NIB              PIC 9(3).
       01  WS-RCD              PIC -9(4).
       01  WS-RCE              PIC -9(4).
       01  WS-E2               PIC -(8)9.
       01  WS-E4               PIC -(8)9.
       01  WS-HOW              PIC X(40).
       01  WS-SKIPPED          PIC 9(5) VALUE 0.
       01  WS-FILE-PASS-BASE   PIC 9(7).
       01  WS-FILE-PASS        PIC 9(7).
       01  WS-XLEN             PIC S9(9).
       01  WS-CKIND            PIC 9.
       01  WS-PRES             PIC S9(4).
       01  WS-PNAME            PIC X(16).
       01  WS-PEXP             PIC X(16).
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT WS-DIR FROM COMMAND-LINE
           IF WS-DIR = SPACES
               MOVE "build" TO WS-DIR
           END-IF
           MOVE 0 TO RETURN-CODE
           DISPLAY "番号モジュール（COBOL 版）"
           PERFORM TEST-VALID
           PERFORM TEST-CHECK
           PERFORM TEST-STRING-FILES
           PERFORM TEST-CODES
           PERFORM TEST-EXTRA
           PERFORM SHOW-SKIPPED
           DISPLAY " "
           MOVE WS-PASS TO WS-ED1
           MOVE WS-FAIL TO WS-ED2
           DISPLAY "番号 結果: 成功 " FUNCTION TRIM (WS-ED1)
                   " / 失敗 " FUNCTION TRIM (WS-ED2)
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
               MOVE WS-PASS TO WS-FILE-PASS-BASE
           END-IF.

      *    次の行を読んで WS-FLD(1~3) と長さ WS-FL に分ける
       NEXT-ROW.
           READ TSV-FILE
               AT END MOVE "Y" TO WS-EOF
           END-READ
           IF WS-EOF NOT = "Y"
               ADD 1 TO WS-ROWS
               MOVE SPACES TO WS-FLDS
               UNSTRING TSV-REC DELIMITED BY X"09"
                   INTO WS-FLD (1) WS-FLD (2) WS-FLD (3)
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 3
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
           DISPLAY "  " FUNCTION TRIM (WS-NAME) ": "
                   FUNCTION TRIM (WS-ED1) " 行 / 照合 "
                   FUNCTION TRIM (WS-ED2) " 件成功".

      *    WS-FLD(WS-IX) の 16 進を WS-IN / WS-INLEN に
       SET-INPUT.
           MOVE SPACES TO WS-IN
           COMPUTE WS-INLEN = WS-FL (WS-IX) / 2
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-INLEN
               COMPUTE WS-K = WS-J * 2 - 1
               MOVE WS-FLD (WS-IX) (WS-K:1) TO WS-HEXCH (1:1)
               PERFORM NIBBLE-HI
               PERFORM NIBBLE-LO
               COMPUTE WS-B = WS-HI * 16 + WS-LO
               MOVE FUNCTION CHAR (WS-B + 1) TO WS-IN (WS-J:1)
           END-PERFORM
           MOVE "0123456789ABCDEF" TO WS-HEXCH.

       NIBBLE-HI.
           COMPUTE WS-NIB = FUNCTION ORD (WS-FLD (WS-IX) (WS-K:1)) - 1
           PERFORM NIBBLE-OF
           MOVE WS-NIB TO WS-HI.

       NIBBLE-LO.
           COMPUTE WS-NIB =
               FUNCTION ORD (WS-FLD (WS-IX) (WS-K + 1:1)) - 1
           PERFORM NIBBLE-OF
           MOVE WS-NIB TO WS-LO.

      *    文字コード（0~9 は 48~57、A~F は 65~70）を 0~15 に
       NIBBLE-OF.
           IF WS-NIB > 57
               COMPUTE WS-NIB = WS-NIB - 55
           ELSE
               COMPUTE WS-NIB = WS-NIB - 48
           END-IF.

      *    WS-FLD(WS-EXCOL) の期待値を文字列として WS-EXP / WS-EXPLEN
      *    に。"!INVALID" なら WS-EXRC = -2
       SET-EXPECT-STR.
           MOVE SPACES TO WS-EXP
           MOVE 0 TO WS-EXPLEN
           IF WS-FL (WS-EXCOL) = 8
              AND WS-FLD (WS-EXCOL) (1:8) = "!INVALID"
               MOVE -2 TO WS-EXRC
           ELSE
               MOVE 0 TO WS-EXRC
               MOVE WS-FL (WS-EXCOL) TO WS-EXPLEN
               IF WS-EXPLEN > 0
                   MOVE WS-FLD (WS-EXCOL) (1:WS-EXPLEN) TO WS-EXP
               END-IF
           END-IF.

      *    失敗の説明
       FAIL-MSG.
           MOVE SPACES TO WS-MSG
           MOVE WS-RC TO WS-RCD
           MOVE WS-EXRC TO WS-RCE
           MOVE WS-OUTLEN TO WS-E2
           MOVE WS-EXPLEN TO WS-E4
           STRING FUNCTION TRIM (WS-NAME) " 行 " WS-ROWS
                  " 入力(16進)=" WS-FLD (WS-IX) (1:WS-FL (WS-IX))
                  " rc=" FUNCTION TRIM (WS-RCD)
                  " 期待 rc=" FUNCTION TRIM (WS-RCE)
                  " len=" FUNCTION TRIM (WS-E2)
                  " 期待 len=" FUNCTION TRIM (WS-E4) " " WS-HOW
                  DELIMITED BY SIZE INTO WS-MSG.

      *---------------------------------------------------------------
      * 番号の検査（kind / 入力 / 期待値 1 か 0）
      *---------------------------------------------------------------
       TEST-VALID.
           MOVE "number_valid.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           MOVE 2 TO WS-IX
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   EVALUATE WS-FLD (1) (1:WS-FL (1))
                   WHEN "mynumber"  MOVE 1 TO WS-KIND
                   WHEN "corporate" MOVE 2 TO WS-KIND
                   WHEN "invoice"   MOVE 3 TO WS-KIND
                   WHEN "gtin"      MOVE 4 TO WS-KIND
                   WHEN "luhn"      MOVE 5 TO WS-KIND
                   WHEN OTHER       MOVE 0 TO WS-KIND
                   END-EVALUATE
                   COMPUTE WS-EXNUM = FUNCTION NUMVAL (WS-FLD (3))
                   MOVE 9 TO WS-RES
                   CALL 'UFNUMVAL' USING WS-KIND WS-IN WS-INLEN
                                         WS-RES WS-RC
                   MOVE "N" TO WS-OKF
                   IF WS-RC = 0 AND WS-RES = WS-EXNUM
                       MOVE "Y" TO WS-OKF
                   END-IF
                   MOVE 0 TO WS-EXRC
                   MOVE WS-RES TO WS-OUTLEN
                   MOVE WS-EXNUM TO WS-EXPLEN
                   MOVE "(len=結果 期待 len=期待)" TO WS-HOW
                   PERFORM FAIL-MSG
                   PERFORM CHECK-IT
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *---------------------------------------------------------------
      * 検査用数字の計算（kind / 本体 / 期待値 0~9 か !INVALID）
      *---------------------------------------------------------------
       TEST-CHECK.
           MOVE "number_check.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           MOVE 2 TO WS-IX
           MOVE 3 TO WS-EXCOL
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   EVALUATE WS-FLD (1) (1:WS-FL (1))
                   WHEN "mynumber"  MOVE 1 TO WS-KIND
                   WHEN "corporate" MOVE 2 TO WS-KIND
                   WHEN "gtin"      MOVE 3 TO WS-KIND
                   WHEN "luhn"      MOVE 4 TO WS-KIND
                   WHEN OTHER       MOVE 0 TO WS-KIND
                   END-EVALUATE
                   PERFORM SET-EXPECT-STR
                   MOVE 9 TO WS-DIGIT
                   CALL 'UFCHKDIG' USING WS-KIND WS-IN WS-INLEN
                                         WS-DIGIT WS-RC
                   MOVE "N" TO WS-OKF
                   IF WS-RC = WS-EXRC
                       IF WS-EXRC = -2
                           IF WS-DIGIT = 0
                               MOVE "Y" TO WS-OKF
                           END-IF
                       ELSE
                           IF WS-DIGIT = FUNCTION NUMVAL (WS-EXP)
                               MOVE "Y" TO WS-OKF
                           END-IF
                       END-IF
                   END-IF
                   MOVE WS-DIGIT TO WS-OUTLEN
                   MOVE "(len=結果の数字)" TO WS-HOW
                   PERFORM FAIL-MSG
                   PERFORM CHECK-IT
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *---------------------------------------------------------------
      * 文字列を返す 3 つ（入力 / 期待値）
      *---------------------------------------------------------------
       TEST-STRING-FILES.
           MOVE 1 TO WS-IX
           MOVE 2 TO WS-EXCOL
           MOVE 1 TO WS-KIND
           MOVE "number_normalize.sjis.tsv" TO WS-NAME
           PERFORM STRING-FILE
           MOVE 2 TO WS-KIND
           MOVE "number_phone.sjis.tsv" TO WS-NAME
           PERFORM STRING-FILE
           MOVE 3 TO WS-KIND
           MOVE "number_postal.sjis.tsv" TO WS-NAME
           PERFORM STRING-FILE.

       STRING-FILE.
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   PERFORM SET-EXPECT-STR
                   PERFORM RUN-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       CALL-IT.
           EVALUATE WS-KIND
           WHEN 1
               CALL 'UFNUMNRM' USING WS-IN WS-INLEN WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 2
               CALL 'UFPHONE' USING WS-IN WS-INLEN WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 3
               CALL 'UFPOSTAL' USING WS-IN WS-INLEN WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           END-EVALUATE.

      *    WS-IN と期待値で、3 通りの出力欄の大きさを試して判定する
       RUN-CASE.
           MOVE SPACES TO WS-HOW
           MOVE ALL "#" TO WS-OUT
           MOVE 4096 TO WS-SIZE
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = WS-EXRC
               MOVE "N" TO WS-OKF
           ELSE
               IF WS-EXRC = 0
                   IF WS-OUTLEN NOT = WS-EXPLEN
                       MOVE "N" TO WS-OKF
                   ELSE
                       IF WS-EXPLEN > 0
                          AND WS-OUT (1:WS-EXPLEN)
                              NOT = WS-EXP (1:WS-EXPLEN)
                           MOVE "N" TO WS-OKF
                       END-IF
                   END-IF
               END-IF
           END-IF
           IF WS-OKF = "N"
               PERFORM FAIL-MSG
               IF WS-OUTLEN > 0
                   DISPLAY "    出力: " WS-OUT (1:WS-OUTLEN)
               END-IF
           END-IF
           PERFORM CHECK-IT
           IF WS-EXRC = 0 AND WS-EXPLEN > 0
               PERFORM CASE-EXACT
               PERFORM CASE-SHORT
           END-IF.

       CASE-EXACT.
           MOVE ALL "#" TO WS-OUT
           MOVE WS-EXPLEN TO WS-SIZE
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-OUTLEN NOT = WS-EXPLEN
              OR WS-OUT (1:WS-EXPLEN) NOT = WS-EXP (1:WS-EXPLEN)
              OR WS-OUT (WS-EXPLEN + 1:1) NOT = "#"
               MOVE "N" TO WS-OKF
               MOVE "出力欄ぴったりで失敗" TO WS-HOW
               PERFORM FAIL-MSG
           END-IF
           PERFORM CHECK-IT.

       CASE-SHORT.
           MOVE ALL "#" TO WS-OUT
           COMPUTE WS-SIZE = WS-EXPLEN - 1
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -3 OR WS-OUTLEN NOT = 0
               MOVE "N" TO WS-OKF
               MOVE "1 バイト足りない" TO WS-HOW
               PERFORM FAIL-MSG
           END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * 公的なコード（UFPUBCD。種類 1~8）
      *---------------------------------------------------------------
       TEST-CODES.
           MOVE 1 TO WS-IX
           MOVE 2 TO WS-EXCOL
           MOVE "code_lg.sjis.tsv" TO WS-NAME
           MOVE 1 TO WS-CKIND
           PERFORM CODE-FILE
           MOVE "code_lg_check.sjis.tsv" TO WS-NAME
           MOVE 2 TO WS-CKIND
           PERFORM CODE-FILE
           MOVE "code_school.sjis.tsv" TO WS-NAME
           MOVE 3 TO WS-CKIND
           PERFORM CODE-FILE
           MOVE 3 TO WS-EXCOL
           MOVE 4 TO WS-CKIND
           PERFORM CODE-FILE
           MOVE 2 TO WS-EXCOL
           MOVE "code_school_check.sjis.tsv" TO WS-NAME
           MOVE 5 TO WS-CKIND
           PERFORM CODE-FILE
           MOVE "code_insurer.sjis.tsv" TO WS-NAME
           MOVE 6 TO WS-CKIND
           PERFORM CODE-FILE
           MOVE "code_prefecture.sjis.tsv" TO WS-NAME
           MOVE 8 TO WS-CKIND
           PERFORM CODE-FILE
           PERFORM CODE-RANGE.

      *    入力は 1 列目（16 進）、期待値は WS-EXCOL 列目
       CODE-FILE.
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM CODE-ROW
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       CODE-ROW.
           MOVE SPACES TO WS-PEXP
           MOVE 0 TO WS-EXRC
           MOVE 0 TO WS-EXNUM
           IF WS-CKIND = 8
               IF WS-FL (2) = 8 AND WS-FLD (2) (1:8) = "!INVALID"
                   MOVE -2 TO WS-EXRC
               ELSE
                   MOVE 2 TO WS-IX
                   PERFORM SET-INPUT
                   MOVE WS-IN (1:WS-INLEN) TO WS-PEXP
               END-IF
           ELSE
               IF WS-FL (WS-EXCOL) = 8
                  AND WS-FLD (WS-EXCOL) (1:8) = "!INVALID"
                   MOVE -2 TO WS-EXRC
               ELSE
                   COMPUTE WS-EXNUM =
                       FUNCTION NUMVAL (WS-FLD (WS-EXCOL))
               END-IF
           END-IF
           MOVE 1 TO WS-IX
           PERFORM SET-INPUT
           MOVE 99 TO WS-PRES
           MOVE ALL "#" TO WS-PNAME
           CALL 'UFPUBCD' USING WS-CKIND WS-IN WS-INLEN
                                WS-PRES WS-PNAME WS-RC
           MOVE "N" TO WS-OKF
           IF WS-RC = WS-EXRC
               IF WS-CKIND = 8
                   IF WS-EXRC = -2
                       IF WS-PRES = 0 AND WS-PNAME = SPACES
                           MOVE "Y" TO WS-OKF
                       END-IF
                   ELSE
                       IF WS-PNAME = WS-PEXP
                          AND WS-PRES = FUNCTION NUMVAL (WS-IN (1:2))
                           MOVE "Y" TO WS-OKF
                       END-IF
                   END-IF
               ELSE
                   IF WS-PRES = WS-EXNUM
                      AND WS-PNAME = SPACES
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-IF
           END-IF
           MOVE WS-PRES TO WS-OUTLEN
           MOVE WS-EXNUM TO WS-EXPLEN
           MOVE "(種類 結果 期待)" TO WS-HOW
           PERFORM FAIL-MSG
           PERFORM CHECK-IT.

      *    範囲外の引数は rc -1
       CODE-RANGE.
           MOVE SPACES TO WS-IN
           MOVE "13" TO WS-IN (1:2)
           MOVE 2 TO WS-INLEN
           MOVE 0 TO WS-CKIND
           PERFORM CODE-CALL-RC
           MOVE 9 TO WS-CKIND
           PERFORM CODE-CALL-RC
           MOVE 8 TO WS-CKIND
           MOVE 4097 TO WS-INLEN
           PERFORM CODE-CALL-RC
           MOVE -1 TO WS-INLEN
           PERFORM CODE-CALL-RC
           MOVE 2 TO WS-INLEN
           MOVE "13" TO WS-IN (1:2)
           MOVE 99 TO WS-PRES
           CALL 'UFPUBCD' USING WS-CKIND WS-IN WS-INLEN
                                WS-PRES WS-PNAME WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-PRES NOT = 13
              OR WS-PNAME (1:8) NOT = X"938C8B9E93732020"
               MOVE "N" TO WS-OKF
               MOVE "13 が東京都にならない" TO WS-MSG
           END-IF
           PERFORM CHECK-IT.

       CODE-CALL-RC.
           CALL 'UFPUBCD' USING WS-CKIND WS-IN WS-INLEN
                                WS-PRES WS-PNAME WS-RC
           PERFORM EXPECT-RC-MINUS-1.

      *---------------------------------------------------------------
      * 追加のケース（16 進の Shift_JIS・範囲外・エラー）
      *---------------------------------------------------------------
       TEST-EXTRA.
           MOVE "追加ケース" TO WS-NAME
           MOVE 0 TO WS-ROWS
           MOVE 1 TO WS-IX
           MOVE SPACES TO WS-FLD (1)
           MOVE 1 TO WS-FL (1)
      *    正規化: 数字 815D(‐) 817C(－) 815C(―) 8140(空白) 815B(ー)
           MOVE SPACES TO WS-IN
           MOVE X"824F815D8250817C8251815C8140825281"
               TO WS-IN (1:17)
           MOVE X"5B8253" TO WS-IN (18:3)
           MOVE 20 TO WS-INLEN
           MOVE 1 TO WS-KIND
           MOVE "01234" TO WS-EXP
           MOVE 5 TO WS-EXPLEN
           MOVE 0 TO WS-EXRC
           PERFORM RUN-CASE
      *    正規化: 全角英字 Ａ ａ（8260 8281）
           MOVE SPACES TO WS-IN
           MOVE X"82608281" TO WS-IN (1:4)
           MOVE 4 TO WS-INLEN
           MOVE "Aa" TO WS-EXP
           MOVE 2 TO WS-EXPLEN
           PERFORM RUN-CASE
      *    正規化: 漢字（8CD5）と半角カナ（B1）はそのまま
           MOVE SPACES TO WS-IN
           MOVE X"8CD5B1" TO WS-IN (1:3)
           MOVE 3 TO WS-INLEN
           MOVE X"8CD5B1" TO WS-EXP
           MOVE 3 TO WS-EXPLEN
           PERFORM RUN-CASE
      *    正規化: 途中で切れた 2 バイト文字は rc -4
           MOVE SPACES TO WS-IN
           MOVE X"3182" TO WS-IN (1:2)
           MOVE 2 TO WS-INLEN
           MOVE -4 TO WS-EXRC
           MOVE 0 TO WS-EXPLEN
           PERFORM RUN-CASE
      *    電話: 全角の +81 形式（＋８１－３－１２３４－５６７８）
           MOVE SPACES TO WS-IN
           MOVE X"817B82578250817C8252817C" TO WS-IN (1:12)
           MOVE X"8250825182528253817C" TO WS-IN (13:10)
           MOVE X"8254825582568257" TO WS-IN (23:8)
           MOVE 30 TO WS-INLEN
           MOVE 2 TO WS-KIND
           MOVE "03-1234-5678" TO WS-EXP
           MOVE 12 TO WS-EXPLEN
           MOVE 0 TO WS-EXRC
           PERFORM RUN-CASE
      *    電話: 半角の +81 形式とかっこ・ピリオド
           MOVE SPACES TO WS-IN
           MOVE "+81-3-1234-5678" TO WS-IN (1:15)
           MOVE 15 TO WS-INLEN
           PERFORM RUN-CASE
           MOVE SPACES TO WS-IN
           MOVE "(03) 1234.5678" TO WS-IN (1:14)
           MOVE 14 TO WS-INLEN
           PERFORM RUN-CASE
      *    電話: +81 だけ・+ が途中にある・漢字入りは整形できない
           MOVE SPACES TO WS-IN
           MOVE "+81" TO WS-IN (1:3)
           MOVE 3 TO WS-INLEN
           MOVE -2 TO WS-EXRC
           MOVE 0 TO WS-EXPLEN
           PERFORM RUN-CASE
           MOVE "03+12345678" TO WS-IN (1:11)
           MOVE 11 TO WS-INLEN
           PERFORM RUN-CASE
           MOVE X"8CD5" TO WS-IN (1:2)
           MOVE 2 TO WS-INLEN
           PERFORM RUN-CASE
      *    郵便: 〒（81A7）と全角空白
           MOVE SPACES TO WS-IN
           MOVE X"8140" TO WS-IN (1:2)
           MOVE X"81A7" TO WS-IN (3:2)
           MOVE "1000001" TO WS-IN (5:7)
           MOVE 11 TO WS-INLEN
           MOVE 3 TO WS-KIND
           MOVE "100-0001" TO WS-EXP
           MOVE 8 TO WS-EXPLEN
           MOVE 0 TO WS-EXRC
           PERFORM RUN-CASE
      *    郵便: 〒が 2 つは整形できない
           MOVE SPACES TO WS-IN
           MOVE X"81A781A7" TO WS-IN (1:4)
           MOVE "1000001" TO WS-IN (5:7)
           MOVE 11 TO WS-INLEN
           MOVE -2 TO WS-EXRC
           MOVE 0 TO WS-EXPLEN
           PERFORM RUN-CASE
      *    範囲外の引数は rc -1
           MOVE SPACES TO WS-IN
           MOVE "1" TO WS-IN (1:1)
           MOVE 1 TO WS-INLEN
           MOVE 5000 TO WS-SIZE
           MOVE 1 TO WS-KIND
           PERFORM CALL-IT
           PERFORM EXPECT-RC-MINUS-1
           MOVE 2 TO WS-KIND
           PERFORM CALL-IT
           PERFORM EXPECT-RC-MINUS-1
           MOVE 3 TO WS-KIND
           PERFORM CALL-IT
           PERFORM EXPECT-RC-MINUS-1
           MOVE 9 TO WS-KIND
           MOVE 4096 TO WS-INLEN
           CALL 'UFNUMVAL' USING WS-KIND WS-IN WS-INLEN WS-RES WS-RC
           PERFORM EXPECT-RC-MINUS-1
           MOVE 1 TO WS-KIND
           MOVE 4097 TO WS-INLEN
           CALL 'UFNUMVAL' USING WS-KIND WS-IN WS-INLEN WS-RES WS-RC
           PERFORM EXPECT-RC-MINUS-1
           MOVE 0 TO WS-KIND
           MOVE 1 TO WS-INLEN
           CALL 'UFCHKDIG' USING WS-KIND WS-IN WS-INLEN WS-DIGIT WS-RC
           PERFORM EXPECT-RC-MINUS-1
           MOVE 4 TO WS-KIND
           MOVE -1 TO WS-INLEN
           CALL 'UFCHKDIG' USING WS-KIND WS-IN WS-INLEN WS-DIGIT WS-RC
           PERFORM EXPECT-RC-MINUS-1
           MOVE WS-PASS TO WS-ED1
           DISPLAY "  追加ケース後の累計成功 "
                   FUNCTION TRIM (WS-ED1) " 件".

       EXPECT-RC-MINUS-1.
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -1
               MOVE "N" TO WS-OKF
               MOVE "範囲外の引数が rc -1 にならない"
                   TO WS-MSG
           END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * 対応外の行（CP932 で表せない）
      *---------------------------------------------------------------
       SHOW-SKIPPED.
           MOVE "number_skipped.tsv" TO WS-NAME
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
               MOVE 0 TO WS-SKIPPED
               DISPLAY " "
               DISPLAY "  対応外の行（CP932 で表せない）:"
               PERFORM UNTIL WS-EOF = "Y"
                   READ TSV-FILE
                       AT END MOVE "Y" TO WS-EOF
                   END-READ
                   IF WS-EOF NOT = "Y"
                       ADD 1 TO WS-SKIPPED
                       DISPLAY "    " FUNCTION TRIM (TSV-REC)
                   END-IF
               END-PERFORM
               CLOSE TSV-FILE
               MOVE WS-SKIPPED TO WS-ED1
               DISPLAY "  対応外 " FUNCTION TRIM (WS-ED1) " 行"
           END-IF.
