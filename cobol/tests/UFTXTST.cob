      *****************************************************************
      * UFTXTST  JP Hikari Kit 文字モジュール（COBOL 版）のテスト
      *
      *   ./build/uftxtst [build のパス]
      *
      *   tools/gen_cobol_text_testdata.py が作った、正解表を CP932 に
      *   直したファイル（build/text_*.sjis.tsv）の全行と、このファイルに
      *   16 進で書いた追加のケースを照合する。どの行も、出力欄ぴったり
      *   （成功）と 1 バイト足りない（-3）の確認も行う。
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *   （ファイルを読む LINE SEQUENTIAL と ACCEPT ... FROM
      *     COMMAND-LINE はテストだけが使う。製品のサブプログラムは
      *     使わない）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFTXTST.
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
           05  WS-FLD          PIC X(400) OCCURS 4 TIMES.
       01  WS-FLENS.
           05  WS-FL           PIC 9(4) OCCURS 4 TIMES.
       01  WS-I                PIC 9(7).
       01  WS-J                PIC 9(7).
       01  WS-K                PIC 9(7).
      *    呼び出しの引数と戻り
       01  WS-KIND             PIC 9.
       01  WS-IN               PIC X(4096).
       01  WS-INLEN            PIC S9(9).
       01  WS-EXT              PIC 9.
       01  WS-FLG              PIC 9(2).
       01  WS-OUT              PIC X(4096).
       01  WS-SIZE             PIC S9(9).
       01  WS-OUTLEN           PIC S9(9).
       01  WS-ERRPOS           PIC S9(9).
       01  WS-RC               PIC S9(4).
      *    期待値
       01  WS-EXP              PIC X(4096).
       01  WS-EXPLEN           PIC S9(9).
       01  WS-EXRC             PIC S9(4).
       01  WS-EXPOS            PIC S9(9).
       01  WS-HEX              PIC X(8200).
       01  WS-HEXLEN           PIC 9(5).
       01  WS-HEXCH            PIC X(16) VALUE "0123456789ABCDEF".
       01  WS-B                PIC 9(3).
       01  WS-HI               PIC 9(3).
       01  WS-LO               PIC 9(3).
       01  WS-PC               PIC 9(5).
       01  WS-POSN             PIC S9(9).
       01  WS-RCD              PIC -9(4).
       01  WS-RCE              PIC -9(4).
       01  WS-E1               PIC -(8)9.
       01  WS-E2               PIC -(8)9.
       01  WS-E3               PIC -(8)9.
       01  WS-E4               PIC -(8)9.
       01  WS-HOW              PIC X(40).
       01  WS-SKIPPED          PIC 9(5) VALUE 0.
       01  WS-SKIP-LINE        PIC X(300).
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT WS-DIR FROM COMMAND-LINE
           IF WS-DIR = SPACES
               MOVE "build" TO WS-DIR
           END-IF
           MOVE 0 TO RETURN-CODE
           DISPLAY "文字モジュール（COBOL 版）"
           PERFORM TEST-ZENGIN
           PERFORM TEST-ZGNAME
           PERFORM TEST-HANKAKU
           PERFORM TEST-ZENKAKU
           PERFORM TEST-KANA
           PERFORM TEST-EXTRA
           PERFORM TEST-ALL-KANA
           PERFORM SHOW-SKIPPED
           DISPLAY " "
           MOVE WS-PASS TO WS-ED1
           MOVE WS-FAIL TO WS-ED2
           DISPLAY "文字 結果: 成功 " FUNCTION TRIM (WS-ED1)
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

      *    WS-FLD(1) を入力に
       SET-INPUT.
           MOVE SPACES TO WS-IN
           IF WS-FL (1) > 0
               MOVE WS-FLD (1) (1:WS-FL (1)) TO WS-IN
           END-IF
           MOVE WS-FL (1) TO WS-INLEN.

      *    WS-FLD(WS-K) の期待値を WS-EXP / WS-EXRC / WS-EXPOS に。
      *    "!INVALID@n" なら rc -2 と位置、そうでなければ rc 0 と中身
       SET-EXPECT.
           MOVE SPACES TO WS-EXP
           MOVE -1 TO WS-EXPOS
           IF WS-FL (WS-K) > 9
              AND WS-FLD (WS-K) (1:9) = "!INVALID@"
               MOVE -2 TO WS-EXRC
               COMPUTE WS-EXPOS = FUNCTION NUMVAL
                   (WS-FLD (WS-K) (10:WS-FL (WS-K) - 9))
               MOVE 0 TO WS-EXPLEN
           ELSE
               MOVE 0 TO WS-EXRC
               MOVE WS-FL (WS-K) TO WS-EXPLEN
               IF WS-EXPLEN > 0
                   MOVE WS-FLD (WS-K) (1:WS-EXPLEN) TO WS-EXP
               END-IF
           END-IF.

      *    WS-KIND に応じて呼ぶ。WS-SIZE は呼ぶ前に決めておく
       CALL-IT.
           EVALUATE WS-KIND
           WHEN 1
               CALL 'UFZENGIN' USING WS-IN WS-INLEN WS-EXT WS-OUT
                    WS-SIZE WS-OUTLEN WS-ERRPOS WS-RC
           WHEN 2
               CALL 'UFZGNAME' USING WS-IN WS-INLEN WS-EXT WS-OUT
                    WS-SIZE WS-OUTLEN WS-ERRPOS WS-RC
           WHEN 3
               CALL 'UFTOHAN' USING WS-IN WS-INLEN WS-FLG WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 4
               CALL 'UFTOZEN' USING WS-IN WS-INLEN WS-FLG WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 5
               CALL 'UFHIRKAT' USING WS-IN WS-INLEN WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           WHEN 6
               CALL 'UFKATHIR' USING WS-IN WS-INLEN WS-OUT
                    WS-SIZE WS-OUTLEN WS-RC
           END-EVALUATE.

      *    WS-IN と期待値で、3 通りの出力欄の大きさを試して判定する
       RUN-CASE.
           PERFORM SHOW-INPUT
           MOVE ALL "#" TO WS-OUT
           MOVE 4096 TO WS-SIZE
           MOVE -1 TO WS-ERRPOS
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
               ELSE
                   IF WS-EXRC = -2 AND WS-ERRPOS NOT = WS-EXPOS
                       MOVE "N" TO WS-OKF
                   END-IF
               END-IF
           END-IF
           IF WS-OKF = "N"
               PERFORM FAIL-MSG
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

      *    失敗の説明（入力・期待・実際を 16 進で）
       FAIL-MSG.
           MOVE SPACES TO WS-MSG
           MOVE WS-RC TO WS-RCD
           MOVE WS-EXRC TO WS-RCE
           MOVE WS-ERRPOS TO WS-E1
           MOVE WS-OUTLEN TO WS-E2
           MOVE WS-EXPOS TO WS-E3
           MOVE WS-EXPLEN TO WS-E4
           STRING "kind " WS-KIND " rc=" FUNCTION TRIM (WS-RCD)
                  " pos=" FUNCTION TRIM (WS-E1)
                  " len=" FUNCTION TRIM (WS-E2)
                  " 期待 rc=" FUNCTION TRIM (WS-RCE)
                  " pos=" FUNCTION TRIM (WS-E3)
                  " len=" FUNCTION TRIM (WS-E4) " " WS-HOW
                  DELIMITED BY SIZE INTO WS-MSG
           PERFORM HEX-OF-IN
           DISPLAY "  入力: " FUNCTION TRIM (WS-HEX).

       SHOW-INPUT.
           MOVE SPACES TO WS-HOW.

       HEX-OF-IN.
           MOVE SPACES TO WS-HEX
           MOVE 0 TO WS-HEXLEN
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-INLEN
               COMPUTE WS-B = FUNCTION ORD (WS-IN (WS-J:1)) - 1
               DIVIDE WS-B BY 16 GIVING WS-HI REMAINDER WS-LO
               ADD 1 TO WS-HEXLEN
               MOVE WS-HEXCH (WS-HI + 1:1) TO WS-HEX (WS-HEXLEN:1)
               ADD 1 TO WS-HEXLEN
               MOVE WS-HEXCH (WS-LO + 1:1) TO WS-HEX (WS-HEXLEN:1)
           END-PERFORM.

      *    出力 WS-OUT(1:WS-OUTLEN) を 16 進にして WS-HEX へ
       HEX-OF-OUT.
           MOVE SPACES TO WS-HEX
           MOVE 0 TO WS-HEXLEN
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-OUTLEN
               COMPUTE WS-B = FUNCTION ORD (WS-OUT (WS-J:1)) - 1
               DIVIDE WS-B BY 16 GIVING WS-HI REMAINDER WS-LO
               ADD 1 TO WS-HEXLEN
               MOVE WS-HEXCH (WS-HI + 1:1) TO WS-HEX (WS-HEXLEN:1)
               ADD 1 TO WS-HEXLEN
               MOVE WS-HEXCH (WS-LO + 1:1) TO WS-HEX (WS-HEXLEN:1)
           END-PERFORM.

      *---------------------------------------------------------------
      * 正解表
      *---------------------------------------------------------------
      *    全銀: 入力 / ext / 期待値(16 進)
       TEST-ZENGIN.
           MOVE "text_zengin.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           MOVE 1 TO WS-KIND
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   COMPUTE WS-EXT = FUNCTION NUMVAL (WS-FLD (2))
                   MOVE 3 TO WS-K
                   PERFORM SET-HEX-EXPECT
                   PERFORM RUN-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *    WS-FLD(3) が 16 進の期待値（または !INVALID@n）
       SET-HEX-EXPECT.
           MOVE SPACES TO WS-EXP
           MOVE -1 TO WS-EXPOS
           IF WS-FL (3) > 9 AND WS-FLD (3) (1:9) = "!INVALID@"
               MOVE -2 TO WS-EXRC
               COMPUTE WS-EXPOS = FUNCTION NUMVAL
                   (WS-FLD (3) (10:WS-FL (3) - 9))
               MOVE 0 TO WS-EXPLEN
           ELSE
               MOVE 0 TO WS-EXRC
               COMPUTE WS-EXPLEN = WS-FL (3) / 2
               PERFORM VARYING WS-J FROM 1 BY 1
                       UNTIL WS-J > WS-EXPLEN
                   COMPUTE WS-K = WS-J * 2 - 1
                   PERFORM HEX-PAIR
                   MOVE FUNCTION CHAR (WS-B + 1)
                       TO WS-EXP (WS-J:1)
               END-PERFORM
           END-IF.

      *    WS-FLD(3) の WS-K 桁目からの 2 桁の 16 進 → WS-B
       HEX-PAIR.
           MOVE 0 TO WS-B
           PERFORM VARYING WS-HI FROM 0 BY 1 UNTIL WS-HI > 1
               MOVE 0 TO WS-LO
               PERFORM VARYING WS-PC FROM 1 BY 1 UNTIL WS-PC > 16
                   IF WS-HEXCH (WS-PC:1) =
                      WS-FLD (3) (WS-K + WS-HI:1)
                       COMPUTE WS-LO = WS-PC - 1
                   END-IF
               END-PERFORM
               COMPUTE WS-B = WS-B * 16 + WS-LO
           END-PERFORM.

      *    口座名義: 入力 / ext / 期待値
       TEST-ZGNAME.
           MOVE "text_zengin_name.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           MOVE 2 TO WS-KIND
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   COMPUTE WS-EXT = FUNCTION NUMVAL (WS-FLD (2))
                   MOVE 3 TO WS-K
                   PERFORM SET-EXPECT
                   PERFORM RUN-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *    全角→半角: 入力 / flags / 期待値
       TEST-HANKAKU.
           MOVE "text_hankaku.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           MOVE 3 TO WS-KIND
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   COMPUTE WS-FLG = FUNCTION NUMVAL (WS-FLD (2))
                   MOVE 3 TO WS-K
                   PERFORM SET-EXPECT
                   PERFORM RUN-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

       TEST-ZENKAKU.
           MOVE "text_zenkaku.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           MOVE 4 TO WS-KIND
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   COMPUTE WS-FLG = FUNCTION NUMVAL (WS-FLD (2))
                   MOVE 3 TO WS-K
                   PERFORM SET-EXPECT
                   PERFORM RUN-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *    かな: 入力 / ひらがな→カタカナ / カタカナ→ひらがな
       TEST-KANA.
           MOVE "text_kana.sjis.tsv" TO WS-NAME
           PERFORM OPEN-TSV
           PERFORM UNTIL WS-EOF = "Y"
               PERFORM NEXT-ROW
               IF WS-EOF NOT = "Y"
                   PERFORM SET-INPUT
                   MOVE 5 TO WS-KIND
                   MOVE 2 TO WS-K
                   PERFORM SET-EXPECT
                   PERFORM RUN-CASE
                   MOVE 6 TO WS-KIND
                   MOVE 3 TO WS-K
                   PERFORM SET-EXPECT
                   PERFORM RUN-CASE
               END-IF
           END-PERFORM
           PERFORM CLOSE-TSV.

      *---------------------------------------------------------------
      * 追加のケース（正解表が CP932 に直せず対応外にした分の代わり、
      * 不正なバイト並び、長さの範囲）。入力・期待値は 16 進リテラル
      *---------------------------------------------------------------
       LOAD-CASE.
      *    WS-IN の先頭 WS-INLEN バイトと WS-EXP の WS-EXPLEN バイトは
      *    呼ぶ側が決める。ここでは RUN-CASE に渡すだけ
           PERFORM RUN-CASE.

       TEST-EXTRA.
           DISPLAY "  追加のケース（16 進で指定）"
      *    ‐ ― － ー → - - - -（815D 815C 817C 815B）
           MOVE 1 TO WS-KIND
           MOVE 0 TO WS-EXT
           MOVE X"815D815C817C815B" TO WS-IN
           MOVE 8 TO WS-INLEN
           MOVE X"2D2D2D2D" TO WS-EXP
           MOVE 4 TO WS-EXPLEN
           MOVE 0 TO WS-EXRC
           PERFORM LOAD-CASE
      *    ヰヱヮヵヶ → ｲｴﾜｶｹ（正解表の行は濁点つきのヰが CP932 に無く対応外）
           MOVE X"83908391838E83958396" TO WS-IN
           MOVE 10 TO WS-INLEN
           MOVE X"B2B4DCB6B9" TO WS-EXP
           MOVE 5 TO WS-EXPLEN
           PERFORM LOAD-CASE
      *    abc/ : ext=0 は位置 3 で使えない、ext=1 は ABC/
           MOVE X"6162632F" TO WS-IN
           MOVE 4 TO WS-INLEN
           MOVE -2 TO WS-EXRC
           MOVE 3 TO WS-EXPOS
           MOVE 0 TO WS-EXPLEN
           PERFORM LOAD-CASE
           MOVE 1 TO WS-EXT
           MOVE 0 TO WS-EXRC
           MOVE -1 TO WS-EXPOS
           MOVE X"4142432F" TO WS-EXP
           MOVE 4 TO WS-EXPLEN
           PERFORM LOAD-CASE
      *    ￥ ＼ ／ 「 」 （818F 815F 815E 8175 8176）は ext=1 だけ
           MOVE X"818F815F815E81758176" TO WS-IN
           MOVE 10 TO WS-INLEN
           MOVE X"5C5C2FA2A3" TO WS-EXP
           MOVE 5 TO WS-EXPLEN
           PERFORM LOAD-CASE
           MOVE 0 TO WS-EXT
           MOVE -2 TO WS-EXRC
           MOVE 0 TO WS-EXPOS
           MOVE 0 TO WS-EXPLEN
           PERFORM LOAD-CASE
      *    、 。 は使えない（位置 1）
           MOVE X"8340814183418142" TO WS-IN
           MOVE 8 TO WS-INLEN
           MOVE 1 TO WS-EXPOS
           PERFORM LOAD-CASE
      *    不正な Shift_JIS のバイト並び（全部 rc -4）
           PERFORM TEST-BAD-BYTES
           CONTINUE.

      *    各サブプログラムに不正なバイト並びと範囲外を渡す
       TEST-BAD-BYTES.
           MOVE -4 TO WS-EXRC
           MOVE 0 TO WS-EXPLEN
           MOVE 0 TO WS-EXT
           MOVE 15 TO WS-FLG
           PERFORM VARYING WS-KIND FROM 1 BY 1 UNTIL WS-KIND > 6
      *        先頭バイトだけで終わる
               MOVE X"82" TO WS-IN
               MOVE 1 TO WS-INLEN
               MOVE 0 TO WS-EXPOS
               PERFORM BAD-ONE
      *        2 文字目の位置で 2 バイト目が不正（0x20）
               MOVE X"41812042" TO WS-IN
               MOVE 4 TO WS-INLEN
               MOVE 1 TO WS-EXPOS
               PERFORM BAD-ONE
      *        0x80 と 0xA0 と 0xFD は単独では使えない
               MOVE X"4180" TO WS-IN
               MOVE 2 TO WS-INLEN
               PERFORM BAD-ONE
               MOVE X"41A0" TO WS-IN
               PERFORM BAD-ONE
               MOVE X"41FD" TO WS-IN
               PERFORM BAD-ONE
      *        最後の文字の 2 バイト目が欠けている
               MOVE X"4182" TO WS-IN
               PERFORM BAD-ONE
      *        長さの範囲（-1）
               MOVE -1 TO WS-EXRC
               MOVE -1 TO WS-EXPOS
               MOVE 4097 TO WS-INLEN
               PERFORM BAD-ONE
               MOVE -1 TO WS-INLEN
               PERFORM BAD-ONE
               MOVE -4 TO WS-EXRC
           END-PERFORM.

       BAD-ONE.
           MOVE ALL "#" TO WS-OUT
           MOVE 4096 TO WS-SIZE
           MOVE -1 TO WS-ERRPOS
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = WS-EXRC OR WS-OUTLEN NOT = 0
               MOVE "N" TO WS-OKF
           END-IF
           IF WS-KIND < 3 AND WS-EXRC = -4 AND WS-ERRPOS NOT = WS-EXPOS
               MOVE "N" TO WS-OKF
           END-IF
           IF WS-OKF = "N"
               PERFORM FAIL-MSG
           END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * ひらがな・カタカナの全部（829F~82F1 と 8340~8393）
      *   ひらがな ぁ(829F)~み(82DD)→ァ(8340)~ミ(837E)、
      *            む(82DE)~ん(82F1)→ム(8380)~ン(8393)
      *---------------------------------------------------------------
       TEST-ALL-KANA.
           MOVE 0 TO WS-INLEN
           MOVE SPACES TO WS-IN
           MOVE 0 TO WS-EXPLEN
           MOVE SPACES TO WS-EXP
           MOVE 0 TO WS-EXRC
           MOVE -1 TO WS-EXPOS
      *    ひらがな 82 字（ぁ~ん）
           PERFORM VARYING WS-I FROM 33439 BY 1 UNTIL WS-I > 33521
               MOVE WS-I TO WS-PC
               PERFORM PUT-IN
               IF WS-I < 33502
                   COMPUTE WS-PC = WS-I - 33439 + 33600
               ELSE
                   COMPUTE WS-PC = WS-I - 33502 + 33664
               END-IF
               PERFORM PUT-EXP
           END-PERFORM
           MOVE 5 TO WS-KIND
           PERFORM RUN-CASE
      *    カタカナ → ひらがな（入出力を入れ替える）
           MOVE WS-IN TO WS-HEX
           MOVE WS-EXP TO WS-IN
           MOVE WS-HEX (1:4096) TO WS-EXP
           MOVE 6 TO WS-KIND
           PERFORM RUN-CASE
      *    全部を全銀カナにしても -2 にならない（ゝゞ ヽヾ は別）
           MOVE WS-EXP TO WS-IN
           MOVE 1 TO WS-KIND
           MOVE 0 TO WS-EXT
           MOVE 0 TO WS-EXRC
           MOVE SPACES TO WS-EXP
           MOVE 0 TO WS-EXPLEN
           MOVE ALL "#" TO WS-OUT
           MOVE 4096 TO WS-SIZE
           PERFORM CALL-IT
           MOVE "Y" TO WS-OKF
           IF WS-RC NOT = 0 OR WS-OUTLEN < 82
               MOVE "N" TO WS-OKF
               MOVE "全かな" TO WS-HOW
               PERFORM FAIL-MSG
           END-IF
           PERFORM CHECK-IT.

       PUT-IN.
           DIVIDE WS-PC BY 256 GIVING WS-HI REMAINDER WS-LO
           ADD 1 TO WS-INLEN
           MOVE FUNCTION CHAR (WS-HI + 1) TO WS-IN (WS-INLEN:1)
           ADD 1 TO WS-INLEN
           MOVE FUNCTION CHAR (WS-LO + 1) TO WS-IN (WS-INLEN:1).

       PUT-EXP.
           DIVIDE WS-PC BY 256 GIVING WS-HI REMAINDER WS-LO
           ADD 1 TO WS-EXPLEN
           MOVE FUNCTION CHAR (WS-HI + 1) TO WS-EXP (WS-EXPLEN:1)
           ADD 1 TO WS-EXPLEN
           MOVE FUNCTION CHAR (WS-LO + 1) TO WS-EXP (WS-EXPLEN:1).

      *---------------------------------------------------------------
      * 対応外の行（CP932 に直せなかった入力）の件数と理由
      *---------------------------------------------------------------
       SHOW-SKIPPED.
           MOVE "text_skipped.tsv" TO WS-NAME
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
               DISPLAY "  対応外として除いた行: "
                       FUNCTION TRIM (WS-ED1) " 件"
           END-IF.
