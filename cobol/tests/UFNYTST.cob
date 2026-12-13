      *****************************************************************
      * UFNYTST  JP Hikari Kit 名寄せモジュール（COBOL 版）のテスト
      *
      *   ./build/ufnytst [build のパス]
      *
      *   tools/gen_cobol_nayose_testdata.py が作った、正解表を CP932 に
      *   直したファイル（build/nayose_*.sjis.tsv）の全行を照合する。
      *   文字の列は末尾に目印「|」が付いている（末尾の空白を守るため）。
      *   どの行も、出力欄ぴったり（成功）と 1 バイト足りない（-3）の
      *   確認も行う。CP932 で表せない行は「対応外」（nayose_skipped.tsv）。
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYTST.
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
       COPY UFNYCP.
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
           05  WS-FLD          PIC X(400) OCCURS 4 TIMES.
       01  WS-FLENS.
           05  WS-FL           PIC 9(4) OCCURS 4 TIMES.
       01  WS-K                PIC 9(7).
       01  WS-KIND             PIC 9.
       01  WS-IN               PIC X(4096).
       01  WS-INLEN            PIC S9(9).
       01  WS-FLG              PIC S9(4).
       01  WS-MODE             PIC S9(4).
       01  WS-OUT              PIC X(4096).
       01  WS-SIZE             PIC S9(9).
       01  WS-OUTLEN           PIC S9(9).
       01  WS-RC               PIC S9(4).
       01  WS-EXP              PIC X(4096).
       01  WS-EXPLEN           PIC S9(9).
       01  WS-EXRC             PIC S9(4).
       01  WS-EXTYPE           PIC S9(4).
       01  WS-EXPOS            PIC S9(4).
       01  WS-SKIPPED          PIC 9(5) VALUE 0.
       01  WS-RUN              PIC 9(2).
       01  WS-RUNS.
           05  WS-RUN-ENT      OCCURS 8 TIMES.
               10  WS-RUN-NAME PIC X(40).
               10  WS-RUN-KIND PIC 9.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT WS-DIR FROM COMMAND-LINE
           IF WS-DIR = SPACES
               MOVE "build" TO WS-DIR
           END-IF
           MOVE 0 TO RETURN-CODE
           DISPLAY "名寄せモジュール（COBOL 版）"
           MOVE "nayose_text.sjis.tsv" TO WS-RUN-NAME (1)
           MOVE 1 TO WS-RUN-KIND (1)
           MOVE "nayose_text_table.sjis.tsv" TO WS-RUN-NAME (2)
           MOVE 1 TO WS-RUN-KIND (2)
           MOVE "nayose_kanji.sjis.tsv" TO WS-RUN-NAME (3)
           MOVE 2 TO WS-RUN-KIND (3)
           MOVE "nayose_company.sjis.tsv" TO WS-RUN-NAME (4)
           MOVE 3 TO WS-RUN-KIND (4)
           MOVE "nayose_company_parts.sjis.tsv" TO WS-RUN-NAME (5)
           MOVE 4 TO WS-RUN-KIND (5)
           MOVE "nayose_person.sjis.tsv" TO WS-RUN-NAME (6)
           MOVE 5 TO WS-RUN-KIND (6)
           MOVE "nayose_kana.sjis.tsv" TO WS-RUN-NAME (7)
           MOVE 6 TO WS-RUN-KIND (7)
           MOVE "nayose_address.sjis.tsv" TO WS-RUN-NAME (8)
           MOVE 7 TO WS-RUN-KIND (8)
           PERFORM VARYING WS-RUN FROM 1 BY 1 UNTIL WS-RUN > 8
               MOVE WS-RUN-NAME (WS-RUN) TO WS-NAME
               MOVE WS-RUN-KIND (WS-RUN) TO WS-KIND
               PERFORM RUN-FILE
           END-PERFORM
           PERFORM TEST-EXTRA
           PERFORM SHOW-SKIPPED
           DISPLAY " "
           MOVE WS-PASS TO WS-ED1
           MOVE WS-FAIL TO WS-ED2
           DISPLAY "名寄せ 結果: 成功 " FUNCTION TRIM (WS-ED1)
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
           END-IF.

      *    次の行を読んで WS-FLD(1~4) と長さ WS-FL に分ける
       NEXT-ROW.
           READ TSV-FILE
               AT END MOVE "Y" TO WS-EOF
           END-READ
           IF WS-EOF NOT = "Y"
               ADD 1 TO WS-ROWS
               MOVE SPACES TO WS-FLDS
               UNSTRING TSV-REC DELIMITED BY X"09"
                   INTO WS-FLD (1) WS-FLD (2) WS-FLD (3) WS-FLD (4)
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 4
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
           DISPLAY "  " FUNCTION TRIM (WS-NAME) ": "
                   FUNCTION TRIM (WS-ED1) " 行".

      *    文字の列 WS-FLD(WS-K) の末尾の目印「|」を外した長さ
       TEXT-LEN.
           IF WS-FL (WS-K) > 0
               SUBTRACT 1 FROM WS-FL (WS-K)
           END-IF.

      *---------------------------------------------------------------
      * ファイルごとの流れ
      *---------------------------------------------------------------
       RUN-FILE.
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM ROW-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       ROW-CASE.
           MOVE 0 TO WS-FLG
           MOVE 0 TO WS-MODE
           MOVE SPACES TO WS-IN
           MOVE SPACES TO WS-EXP
           MOVE 0 TO WS-EXTYPE
           MOVE 0 TO WS-EXPOS
           MOVE 1 TO WS-K
           PERFORM TEXT-LEN
           MOVE WS-FL (1) TO WS-INLEN
           IF WS-INLEN > 0
               MOVE WS-FLD (1) (1:WS-INLEN) TO WS-IN
           END-IF
           EVALUATE WS-KIND
           WHEN 2
               MOVE 2 TO WS-K
           WHEN 3
               COMPUTE WS-FLG = FUNCTION NUMVAL (WS-FLD (2))
               COMPUTE WS-MODE = FUNCTION NUMVAL (WS-FLD (3))
               MOVE 4 TO WS-K
           WHEN 4
               COMPUTE WS-EXTYPE = FUNCTION NUMVAL (WS-FLD (2))
               COMPUTE WS-EXPOS = FUNCTION NUMVAL (WS-FLD (3))
               MOVE 4 TO WS-K
           WHEN OTHER
               COMPUTE WS-FLG = FUNCTION NUMVAL (WS-FLD (2))
               MOVE 3 TO WS-K
           END-EVALUATE
      *    期待値の列 WS-K
           PERFORM TEXT-LEN
           MOVE WS-FL (WS-K) TO WS-EXPLEN
           MOVE 0 TO WS-EXRC
           IF WS-EXPLEN > 0
               MOVE WS-FLD (WS-K) (1:WS-EXPLEN) TO WS-EXP
           END-IF
           IF WS-EXPLEN = 8 AND WS-EXP (1:8) = "!INVALID"
               MOVE -2 TO WS-EXRC
               MOVE 0 TO WS-EXPLEN
           END-IF
           PERFORM RUN-CASE.

      *    出力欄の大きさ WS-SIZE で呼ぶ
       CALL-IT.
           MOVE ALL "#" TO WS-OUT
           MOVE 0 TO WS-OUTLEN
           EVALUATE WS-KIND
           WHEN 1
               CALL 'UFNYTXT' USING WS-IN WS-INLEN WS-FLG WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 2
               CALL 'UFNYKNJ' USING WS-IN WS-INLEN WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 3
               CALL 'UFNYCOM' USING WS-IN WS-INLEN WS-FLG WS-MODE
                    WS-OUT WS-SIZE WS-OUTLEN WS-RC
           WHEN 4
               CALL 'UFNYCPT' USING WS-IN WS-INLEN UF-NY-PARTS WS-RC
               MOVE UF-NY-P-BODY TO WS-OUT
               MOVE UF-NY-P-LEN TO WS-OUTLEN
           WHEN 5
               CALL 'UFNYPER' USING WS-IN WS-INLEN WS-FLG WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 6
               CALL 'UFNYKAN' USING WS-IN WS-INLEN WS-FLG WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 7
               CALL 'UFNYADR' USING WS-IN WS-INLEN WS-FLG WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           END-EVALUATE.

       FAIL-MSG.
           MOVE WS-RC TO WS-ED1
           MOVE WS-OUTLEN TO WS-ED2
           MOVE SPACES TO WS-MSG
           STRING FUNCTION TRIM (WS-NAME) " 行" WS-ROWS
                  " 入力=[" WS-IN (1:WS-INLEN) "] flags="
                  WS-FLG " mode=" WS-MODE
                  " rc=" FUNCTION TRIM (WS-ED1)
                  " 出力=[" WS-OUT (1:WS-OUTLEN) "]"
                  " 期待=[" WS-EXP (1:WS-EXPLEN) "]"
               DELIMITED BY SIZE INTO WS-MSG.

       RUN-CASE.
           MOVE 4096 TO WS-SIZE
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-KIND = 4
               PERFORM CHECK-PARTS
           ELSE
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
           END-IF
           IF WS-OKF = "N"
               PERFORM FAIL-MSG
           END-IF
           PERFORM CHECK-IT
           IF WS-KIND NOT = 4 AND WS-EXRC = 0 AND WS-EXPLEN > 0
               PERFORM CASE-EXACT
               PERFORM CASE-SHORT
           END-IF.

      *    company_parts: 種類・位置・本体
       CHECK-PARTS.
           IF WS-RC NOT = 0 OR UF-NY-P-TYPE NOT = WS-EXTYPE
              OR UF-NY-P-POS NOT = WS-EXPOS
              OR UF-NY-P-LEN NOT = WS-EXPLEN
               MOVE "N" TO WS-OKF
           ELSE
               IF WS-EXPLEN > 0
                  AND UF-NY-P-BODY (1:WS-EXPLEN)
                      NOT = WS-EXP (1:WS-EXPLEN)
                   MOVE "N" TO WS-OKF
               END-IF
           END-IF
           IF WS-OKF = "N"
               MOVE UF-NY-P-TYPE TO WS-ED1
               MOVE UF-NY-P-POS TO WS-ED2
               MOVE SPACES TO WS-MSG
               STRING FUNCTION TRIM (WS-NAME) " 行" WS-ROWS
                      " 入力=[" WS-IN (1:WS-INLEN) "] rc=" WS-RC
                      " 種類=" FUNCTION TRIM (WS-ED1)
                      " 位置=" FUNCTION TRIM (WS-ED2)
                      " 本体=[" UF-NY-P-BODY (1:UF-NY-P-LEN) "]"
                      " 期待 種類=" WS-EXTYPE " 位置=" WS-EXPOS
                      " 本体=[" WS-EXP (1:WS-EXPLEN) "]"
                   DELIMITED BY SIZE INTO WS-MSG
           END-IF.

       CASE-EXACT.
           MOVE WS-EXPLEN TO WS-SIZE
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-OUTLEN NOT = WS-EXPLEN
              OR WS-OUT (1:WS-EXPLEN) NOT = WS-EXP (1:WS-EXPLEN)
              OR WS-OUT (WS-EXPLEN + 1:1) NOT = "#"
               MOVE "N" TO WS-OKF
               PERFORM FAIL-MSG
               DISPLAY "  （出力欄ぴったりで失敗）"
           END-IF
           PERFORM CHECK-IT.

       CASE-SHORT.
           COMPUTE WS-SIZE = WS-EXPLEN - 1
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -3
               MOVE "N" TO WS-OKF
               PERFORM FAIL-MSG
               DISPLAY "  （1 バイト不足で -3 でない）"
           END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * 追加のケース（rc の確認）
      *---------------------------------------------------------------
       TEST-EXTRA.
           MOVE "追加" TO WS-NAME
           MOVE 1 TO WS-KIND
           MOVE 0 TO WS-ROWS
      *    大きさが 0~4096 でない → -1
           MOVE SPACES TO WS-IN
           MOVE 0 TO WS-INLEN
           MOVE 63 TO WS-FLG
           MOVE 5000 TO WS-SIZE
           CALL 'UFNYTXT' USING WS-IN WS-INLEN WS-FLG WS-OUT
                WS-SIZE WS-OUTLEN WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -1
               MOVE "N" TO WS-OKF
               MOVE "大きさ 5000 で -1 にならない" TO WS-MSG
           END-IF
           PERFORM CHECK-IT
      *    不正な Shift_JIS（先頭バイトだけ）→ -4
           MOVE X"82" TO WS-IN (1:1)
           MOVE 1 TO WS-INLEN
           MOVE 4096 TO WS-SIZE
           CALL 'UFNYTXT' USING WS-IN WS-INLEN WS-FLG WS-OUT
                WS-SIZE WS-OUTLEN WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -4
               MOVE "N" TO WS-OKF
               MOVE "不正なバイトで -4 にならない" TO WS-MSG
           END-IF
           PERFORM CHECK-IT
      *    flags 256 → -2（空の入力でも）
           MOVE 0 TO WS-INLEN
           MOVE 256 TO WS-FLG
           CALL 'UFNYKAN' USING WS-IN WS-INLEN WS-FLG WS-OUT
                WS-SIZE WS-OUTLEN WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
               MOVE "flags 256 で -2 にならない" TO WS-MSG
           END-IF
           PERFORM CHECK-IT
      *    corp_mode 3 → -2
           MOVE 63 TO WS-FLG
           MOVE 3 TO WS-MODE
           CALL 'UFNYCOM' USING WS-IN WS-INLEN WS-FLG WS-MODE
                WS-OUT WS-SIZE WS-OUTLEN WS-RC
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = -2
               MOVE "N" TO WS-OKF
               MOVE "corp_mode 3 で -2 にならない" TO WS-MSG
           END-IF
           PERFORM CHECK-IT
           DISPLAY "  追加のケース: 4 件".

       SHOW-SKIPPED.
           MOVE "nayose_skipped.tsv" TO WS-NAME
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
               PERFORM UNTIL WS-EOF = "Y"
                   READ TSV-FILE
                       AT END MOVE "Y" TO WS-EOF
                   END-READ
                   IF WS-EOF NOT = "Y"
                       ADD 1 TO WS-SKIPPED
                   END-IF
               END-PERFORM
               CLOSE TSV-FILE
               MOVE WS-SKIPPED TO WS-ED1
               DISPLAY " "
               DISPLAY "  対応外（CP932 で表せない行）: "
                       FUNCTION TRIM (WS-ED1) " 件"
               DISPLAY "  （理由は build/nayose_skipped.tsv）"
           END-IF.
