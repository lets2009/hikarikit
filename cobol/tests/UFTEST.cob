      *****************************************************************
      * UFTEST  JP Hikari Kit 日付モジュール（COBOL 版）のテスト
      *
      *   ./build/uftest [tests/vectors のパス]
      *
      *   全言語共通の正解表（tests/vectors の CSV）の全行を照合し、
      *   祝日は内閣府の表と 1955 年~最終年の全日を照合する。
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *   （パスを受け取る ACCEPT ... FROM COMMAND-LINE は
      *     テストだけが使う拡張。製品のサブプログラムは使わない）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFTEST.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT CSV-FILE ASSIGN TO WS-CSV-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  CSV-FILE.
       01  CSV-REC             PIC X(1000).
       WORKING-STORAGE SECTION.
       COPY UFCONST.
       COPY UFCAL.
       01  WS-DIR              PIC X(200) VALUE SPACES.
       01  WS-CSV-NAME         PIC X(40).
       01  WS-CSV-PATH         PIC X(300).
       01  WS-FS               PIC XX.
       01  WS-EOF              PIC X.
       01  WS-HDR              PIC X.
       01  WS-GOT              PIC X.
       01  WS-PASS             PIC 9(7) VALUE 0.
       01  WS-FAIL             PIC 9(7) VALUE 0.
       01  WS-SKIP             PIC 9(7) VALUE 0.
       01  WS-SHOWN            PIC 9(4) VALUE 0.
       01  WS-OKF              PIC X.
       01  WS-MSG              PIC X(200).
       01  WS-FIELDS.
           05  WS-F1           PIC X(300).
           05  WS-F2           PIC X(300).
           05  WS-F3           PIC X(300).
           05  WS-F4           PIC X(300).
           05  WS-F5           PIC X(300).
           05  WS-F6           PIC X(300).
           05  WS-F7           PIC X(300).
           05  WS-F8           PIC X(300).
       01  WS-YMD-IN           PIC X(300).
       01  WS-YMD              PIC 9(8).
       01  WS-RC               PIC S9(4).
       01  WS-RCN              PIC X(8).
       01  WS-RCD              PIC -9(4).
       01  WS-NUM-IN           PIC X(300).
       01  WS-NUMV             PIC S9(9).
       01  WS-EXP-DATE         PIC 9(8).
       01  WS-EXP-NUM          PIC S9(9).
       01  WS-OUT-D            PIC 9(8).
       01  WS-OUT-TXT          PIC X(32).
       01  WS-NAME             PIC X(40).
       01  WS-EXP-NAME         PIC X(40).
       01  WS-FLAG             PIC 9.
       01  WS-WD               PIC 9.
       01  WS-AGE              PIC S9(4).
       01  WS-SY               PIC 9(5).
       01  WS-ETXT             PIC X(300).
       01  WS-EKIND            PIC 9.
       01  WS-Y12              PIC S9(12).
       01  WS-M12              PIC S9(12).
       01  WS-N12              PIC S9(12).
       01  WS-CNT              PIC S9(9).
       01  WS-N                PIC S9(9).
       01  WS-NTH              PIC S9(4).
       01  WS-STYLE            PIC 9.
       01  WS-COL              PIC 9.
       01  WS-MODE             PIC 9.
       01  WS-CLOSE            PIC S9(4).
       01  WS-MON              PIC S9(4).
       01  WS-PAYD             PIC S9(4).
       01  WS-I                PIC 9(7).
       01  WS-J                PIC 9(7).
       01  WS-P                PIC 9(4).
       01  WS-TOK              PIC X(40).
       01  WS-ERA              PIC 9.
       01  WS-EY               PIC 9(4).
       01  WS-ENAME            PIC X(8).
       01  WS-ELET             PIC X.
       01  WS-ERA-S            PIC S9(4).
       01  WS-EY-S             PIC S9(5).
       01  WS-M-S              PIC S9(4).
       01  WS-D-S              PIC S9(4).
       01  WS-OUT-ED           PIC 9(8).
       01  WS-OUT-FMT          PIC X(10).
       01  WS-Y4               PIC 9(4).
       01  WS-M2               PIC 9(2).
       01  WS-DIM              PIC 9(2).
       01  WS-SER              PIC 9(8).
       01  WS-SER-FIRST        PIC 9(8).
       01  WS-SER-LAST         PIC 9(8).
       01  WS-MAXYEAR          PIC 9(4) VALUE 0.
       01  WS-NHOL             PIC 9(5) VALUE 0.
       01  WS-MISS             PIC 9(4) VALUE 0.
       01  WS-HOL-TBL.
           05  WS-HOL          OCCURS 2000 TIMES.
               10  WS-HOL-DATE PIC 9(8).
               10  WS-HOL-NAME PIC X(40).
       01  WS-LEN-N            PIC 9(4).
       01  WS-YR               PIC 9(4).
       01  WS-HC               PIC 9(4).
       01  WS-SAVE-YMD         PIC 9(8).
       01  WS-ED1              PIC Z(6)9.
       01  WS-ED2              PIC Z(6)9.
       01  WS-ED3              PIC -(8)9.
       PROCEDURE DIVISION.
       MAIN-PARA.
           ACCEPT WS-DIR FROM COMMAND-LINE
           IF WS-DIR = SPACES
               MOVE "../tests/vectors" TO WS-DIR
           END-IF
           MOVE 0 TO RETURN-CODE
           PERFORM TEST-BASIC
           PERFORM TEST-HOLIDAYS
           PERFORM TEST-WAREKI
           PERFORM TEST-BUSINESS
           PERFORM TEST-AGE
           DISPLAY " "
           MOVE WS-SKIP TO WS-ED1
           DISPLAY "対応外として除いた行: " WS-ED1 " 件"
           MOVE WS-PASS TO WS-ED1
           MOVE WS-FAIL TO WS-ED2
           DISPLAY "結果: 成功 " FUNCTION TRIM (WS-ED1)
                   " / 失敗 " FUNCTION TRIM (WS-ED2)
           IF WS-FAIL NOT = 0
               MOVE 1 TO RETURN-CODE
           END-IF
           STOP RUN.

      *---------------------------------------------------------------
      * 共通の部品
      *---------------------------------------------------------------
      *    判定の集計。WS-OKF=Y なら成功。WS-MSG は失敗時の説明
       CHECK-IT.
           IF WS-OKF = "Y"
               ADD 1 TO WS-PASS
           ELSE
               ADD 1 TO WS-FAIL
               IF WS-SHOWN < 30
                   ADD 1 TO WS-SHOWN
                   DISPLAY "  NG " WS-MSG
               END-IF
           END-IF.

       OPEN-CSV.
           MOVE SPACES TO WS-CSV-PATH
           STRING WS-DIR DELIMITED BY SPACE
                  "/" DELIMITED BY SIZE
                  WS-CSV-NAME DELIMITED BY SPACE
               INTO WS-CSV-PATH
           OPEN INPUT CSV-FILE
           IF WS-FS NOT = "00"
               DISPLAY "ファイルを開けません: " WS-CSV-PATH
               ADD 1 TO WS-FAIL
               MOVE "Y" TO WS-EOF
           ELSE
               MOVE "N" TO WS-EOF
               MOVE "N" TO WS-HDR
           END-IF.

      *    次のデータ行を読んで WS-F1~WS-F8 に分ける。無ければ WS-EOF=Y
       NEXT-ROW.
           MOVE "N" TO WS-GOT
           PERFORM UNTIL WS-EOF = "Y" OR WS-GOT = "Y"
               READ CSV-FILE
                   AT END MOVE "Y" TO WS-EOF
               END-READ
               IF WS-EOF NOT = "Y"
                   IF CSV-REC (1:1) NOT = "#" AND CSV-REC NOT = SPACES
                       IF WS-HDR = "N"
                           MOVE "Y" TO WS-HDR
                       ELSE
                           PERFORM SPLIT-ROW
                           MOVE "Y" TO WS-GOT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM.

       SPLIT-ROW.
           MOVE SPACES TO WS-FIELDS
           UNSTRING CSV-REC DELIMITED BY ","
               INTO WS-F1 WS-F2 WS-F3 WS-F4 WS-F5 WS-F6 WS-F7 WS-F8.

       CLOSE-CSV.
           IF WS-FS = "00" OR WS-FS = "10"
               CLOSE CSV-FILE
           END-IF.

      *    "2026-12-08" 形式（WS-YMD-IN）→ WS-YMD(YYYYMMDD)
       PARSE-YMD.
           COMPUTE WS-YMD = FUNCTION NUMVAL (WS-YMD-IN (1:4)) * 10000
                          + FUNCTION NUMVAL (WS-YMD-IN (6:2)) * 100
                          + FUNCTION NUMVAL (WS-YMD-IN (9:2)).

      *    WS-YMD → "YYYY-MM-DD"（WS-OUT-FMT）
       FORMAT-YMD.
           DIVIDE WS-YMD BY 10000 GIVING WS-Y4 REMAINDER WS-P
           DIVIDE WS-P BY 100 GIVING WS-M2 REMAINDER WS-DIM
           MOVE SPACES TO WS-OUT-FMT
           STRING WS-Y4 "-" WS-M2 "-" WS-DIM
               DELIMITED BY SIZE INTO WS-OUT-FMT.

      *    WS-RC → 名前（WS-RCN）と編集した数値（WS-RCD）
       RC-NAME.
           MOVE WS-RC TO WS-RCD
           EVALUATE WS-RC
           WHEN 0   MOVE "OK" TO WS-RCN
           WHEN -1  MOVE "RANGE" TO WS-RCN
           WHEN -2  MOVE "INVALID" TO WS-RCN
           WHEN -3  MOVE "BUFFER" TO WS-RCN
           WHEN -4  MOVE "PARSE" TO WS-RCN
           WHEN OTHER MOVE "?" TO WS-RCN
           END-EVALUATE.

      *    WS-F4 の extra（"YYYY-MM-DD;YYYY-MM-DD…"）→ カレンダーの表
      *    引数 WS-NUM-IN に extra 列、WS-NUMV に flags を入れておく
       BUILD-CAL.
           MOVE WS-YMD TO WS-SAVE-YMD
           MOVE WS-NUMV TO UF-CAL-FLAGS
           MOVE 0 TO UF-CAL-NEXTRA
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-P > 290 OR WS-NUM-IN (WS-P:1) = SPACE
               MOVE WS-NUM-IN (WS-P:10) TO WS-YMD-IN
               PERFORM PARSE-YMD
               ADD 1 TO UF-CAL-NEXTRA
               MOVE WS-YMD TO UF-CAL-EXTRA (UF-CAL-NEXTRA)
               ADD 11 TO WS-P
           END-PERFORM
           MOVE WS-SAVE-YMD TO WS-YMD.

      *---------------------------------------------------------------
      * 基本
      *---------------------------------------------------------------
       TEST-BASIC.
           DISPLAY "基本"
           MOVE 20261208 TO WS-YMD
           CALL 'UFWDAY' USING WS-YMD WS-WD WS-RC
           MOVE "2026-12-08 は火曜" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-WD = 2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 19700101 TO WS-YMD
           CALL 'UFWDAY' USING WS-YMD WS-WD WS-RC
           MOVE "1970-01-01 は木曜" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-WD = 4 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 16010101 TO WS-YMD
           CALL 'UFWDAY' USING WS-YMD WS-WD WS-RC
           MOVE "1601-01-01 は月曜" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-WD = 1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20260229 TO WS-YMD
           CALL 'UFWDAY' USING WS-YMD WS-WD WS-RC
           MOVE "2026-02-29 は無い" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
      *    うるう年
           MOVE 20240229 TO WS-YMD
           CALL 'UFDVALID' USING WS-YMD WS-RC
           MOVE "2024-02-29 はある" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 19000229 TO WS-YMD
           CALL 'UFDVALID' USING WS-YMD WS-RC
           MOVE "1900-02-29 は無い" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20000229 TO WS-YMD
           CALL 'UFDVALID' USING WS-YMD WS-RC
           MOVE "2000-02-29 はある" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20261301 TO WS-YMD
           CALL 'UFDVALID' USING WS-YMD WS-RC
           MOVE "13 月は無い" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 15000101 TO WS-YMD
           CALL 'UFDVALID' USING WS-YMD WS-RC
           MOVE "1600 年以前も正しい日付" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 00010101 TO WS-YMD
           CALL 'UFWDAY' USING WS-YMD WS-WD WS-RC
           MOVE "0001-01-01 は月曜" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-WD = 1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 00001231 TO WS-YMD
           CALL 'UFDVALID' USING WS-YMD WS-RC
           MOVE "0000 年は無い" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
      *    n 日後
           MOVE 20261231 TO WS-YMD
           MOVE 1 TO WS-N
           CALL 'UFADDDAY' USING WS-YMD WS-N WS-OUT-D WS-RC
           MOVE "大みそかの翌日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-OUT-D = 20270101
               MOVE "Y" TO WS-OKF
           END-IF
           PERFORM CHECK-IT
           MOVE 99991231 TO WS-YMD
           MOVE 1 TO WS-N
           CALL 'UFADDDAY' USING WS-YMD WS-N WS-OUT-D WS-RC
           MOVE "9999 年を越えると RANGE" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 16010101 TO WS-YMD
           MOVE -1 TO WS-N
           CALL 'UFADDDAY' USING WS-YMD WS-N WS-OUT-D WS-RC
           MOVE "1601-01-01 の前日は 1600-12-31" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-OUT-D = 16001231
               MOVE "Y" TO WS-OKF
           END-IF
           PERFORM CHECK-IT
           MOVE 00010101 TO WS-YMD
           MOVE -1 TO WS-N
           CALL 'UFADDDAY' USING WS-YMD WS-N WS-OUT-D WS-RC
           MOVE "0001-01-01 より前は RANGE" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
      *    日数
           MOVE 2026 TO WS-Y4
           MOVE 2 TO WS-M2
           CALL 'UFDIM' USING WS-Y4 WS-M2 WS-DIM WS-RC
           MOVE "2026 年 2 月は 28 日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-DIM = 28 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 2024 TO WS-Y4
           CALL 'UFDIM' USING WS-Y4 WS-M2 WS-DIM WS-RC
           MOVE "2024 年 2 月は 29 日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-DIM = 29 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * 祝日（内閣府の表と全日照合）
      *---------------------------------------------------------------
       TEST-HOLIDAYS.
           DISPLAY "祝日（内閣府の表と全日照合）"
           MOVE "holidays.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           MOVE 0 TO WS-NHOL
           MOVE 0 TO WS-MAXYEAR
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               ADD 1 TO WS-NHOL
               MOVE WS-YMD TO WS-HOL-DATE (WS-NHOL)
               MOVE WS-F2 TO WS-HOL-NAME (WS-NHOL)
               COMPUTE WS-YR = WS-YMD / 10000
               IF WS-YR > WS-MAXYEAR MOVE WS-YR TO WS-MAXYEAR END-IF
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           COMPUTE WS-SER-FIRST = FUNCTION INTEGER-OF-DATE (19550101)
           COMPUTE WS-YMD = WS-MAXYEAR * 10000 + 1231
           COMPUTE WS-SER-LAST = FUNCTION INTEGER-OF-DATE (WS-YMD)
           MOVE 1 TO WS-I
           MOVE 0 TO WS-MISS
           PERFORM VARYING WS-SER FROM WS-SER-FIRST BY 1
                   UNTIL WS-SER > WS-SER-LAST
               COMPUTE WS-YMD = FUNCTION DATE-OF-INTEGER (WS-SER)
               PERFORM UNTIL WS-I > WS-NHOL
                          OR WS-HOL-DATE (WS-I) >= WS-YMD
                   ADD 1 TO WS-I
               END-PERFORM
               MOVE SPACES TO WS-EXP-NAME
               IF WS-I <= WS-NHOL AND WS-HOL-DATE (WS-I) = WS-YMD
                   MOVE WS-HOL-NAME (WS-I) TO WS-EXP-NAME
               END-IF
               CALL 'UFHOLNAM' USING WS-YMD WS-NAME WS-RC
               MOVE "Y" TO WS-OKF
               IF WS-RC NOT = 0 OR WS-NAME NOT = WS-EXP-NAME
                   MOVE "N" TO WS-OKF
                   PERFORM FORMAT-YMD
                   MOVE SPACES TO WS-MSG
                   STRING WS-OUT-FMT " 期待=[" WS-EXP-NAME
                          "] 結果=[" WS-NAME "]"
                       DELIMITED BY SIZE INTO WS-MSG
               END-IF
               PERFORM CHECK-IT
               CALL 'UFISHOLI' USING WS-YMD WS-FLAG WS-RC
               MOVE "Y" TO WS-OKF
               IF WS-RC NOT = 0
                  OR (WS-EXP-NAME = SPACES AND WS-FLAG NOT = 0)
                  OR (WS-EXP-NAME NOT = SPACES AND WS-FLAG NOT = 1)
                   MOVE "N" TO WS-OKF
                   PERFORM FORMAT-YMD
                   MOVE SPACES TO WS-MSG
                   STRING "UFISHOLI " WS-OUT-FMT
                       DELIMITED BY SIZE INTO WS-MSG
               END-IF
               PERFORM CHECK-IT
           END-PERFORM
           COMPUTE WS-CNT = WS-SER-LAST - WS-SER-FIRST + 1
           MOVE WS-NHOL TO WS-ED1
           MOVE WS-CNT TO WS-ED3
           DISPLAY "  " FUNCTION TRIM (WS-ED1)
                   " 件の祝日・休日、1955~"
                   WS-MAXYEAR " 年の全 " FUNCTION TRIM (WS-ED3)
                   " 日を照合"

      *    範囲外・不正な日付
           MOVE 19541231 TO WS-YMD
           CALL 'UFISHOLI' USING WS-YMD WS-FLAG WS-RC
           MOVE "1954 年は範囲外" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 21000101 TO WS-YMD
           CALL 'UFISHOLI' USING WS-YMD WS-FLAG WS-RC
           MOVE "2100 年は範囲外" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           CALL 'UFHOLNAM' USING WS-YMD WS-NAME WS-RC
           MOVE "範囲外は名称が空白" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 AND WS-NAME = SPACES MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20260230 TO WS-YMD
           CALL 'UFISHOLI' USING WS-YMD WS-FLAG WS-RC
           MOVE "存在しない日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT

      *    公表前の年（予測）：各年の祝日・休日の数がありえる範囲か
           COMPUTE WS-YR = WS-MAXYEAR + 1
           PERFORM VARYING WS-YR FROM WS-YR BY 1 UNTIL WS-YR > 2099
               MOVE 0 TO WS-HC
               COMPUTE WS-YMD = WS-YR * 10000 + 101
               COMPUTE WS-SER-FIRST = FUNCTION INTEGER-OF-DATE (WS-YMD)
               COMPUTE WS-YMD = WS-YR * 10000 + 1231
               COMPUTE WS-SER-LAST = FUNCTION INTEGER-OF-DATE (WS-YMD)
               PERFORM VARYING WS-SER FROM WS-SER-FIRST BY 1
                       UNTIL WS-SER > WS-SER-LAST
                   COMPUTE WS-YMD = FUNCTION DATE-OF-INTEGER (WS-SER)
                   CALL 'UFISHOLI' USING WS-YMD WS-FLAG WS-RC
                   IF WS-FLAG = 1 ADD 1 TO WS-HC END-IF
               END-PERFORM
               MOVE SPACES TO WS-MSG
               STRING WS-YR " 年の祝日数 " WS-HC " が想定外"
                   DELIMITED BY SIZE INTO WS-MSG
               MOVE "N" TO WS-OKF
               IF WS-HC >= 16 AND WS-HC <= 22 MOVE "Y" TO WS-OKF END-IF
               PERFORM CHECK-IT
           END-PERFORM
      *    予測の年の代表例
           MOVE 20280110 TO WS-YMD
           CALL 'UFHOLNAM' USING WS-YMD WS-NAME WS-RC
           MOVE "2028 成人の日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-NAME = "成人の日" MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20320921 TO WS-YMD
           CALL 'UFHOLNAM' USING WS-YMD WS-NAME WS-RC
           MOVE "2032-09-21 国民の休日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-NAME = "休日" MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * 和暦
      *---------------------------------------------------------------
       TEST-WAREKI.
           DISPLAY "和暦の書式"
           MOVE "wareki.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               PERFORM VARYING WS-STYLE FROM 0 BY 1 UNTIL WS-STYLE > 3
                   CALL 'UFWARFMT' USING WS-YMD WS-STYLE
                                         WS-OUT-TXT WS-RC
                   EVALUATE WS-STYLE
                   WHEN 0 MOVE WS-F2 TO WS-TOK
                   WHEN 1 MOVE WS-F3 TO WS-TOK
                   WHEN 2 MOVE WS-F4 TO WS-TOK
                   WHEN 3 MOVE WS-F5 TO WS-TOK
                   END-EVALUATE
                   PERFORM RC-NAME
                   MOVE "N" TO WS-OKF
                   IF WS-RC = 0
                       IF WS-OUT-TXT = WS-TOK MOVE "Y" TO WS-OKF END-IF
                   ELSE
                       IF WS-RCN = WS-TOK MOVE "Y" TO WS-OKF END-IF
                   END-IF
                   MOVE SPACES TO WS-MSG
                   STRING WS-F1 (1:10) " style=" WS-STYLE " 期待="
                          WS-TOK " 結果=" WS-OUT-TXT " " WS-RCN
                       DELIMITED BY SIZE INTO WS-MSG
                   PERFORM CHECK-IT
               END-PERFORM
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

      *    書式・元号まわりの単体
           MOVE 20190501 TO WS-YMD
           MOVE 9 TO WS-STYLE
           CALL 'UFWARFMT' USING WS-YMD WS-STYLE WS-OUT-TXT WS-RC
           MOVE "不正な書式" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           CALL 'UFWARFRO' USING WS-YMD WS-ERA WS-EY WS-RC
           MOVE "令和元年" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-ERA = 5 AND WS-EY = 1
               MOVE "Y" TO WS-OKF
           END-IF
           PERFORM CHECK-IT
           MOVE 3 TO WS-ERA
           CALL 'UFERANAM' USING WS-ERA WS-ENAME WS-ELET WS-RC
           MOVE "元号名 昭和" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-ENAME = "昭和" AND WS-ELET = "S"
               MOVE "Y" TO WS-OKF
           END-IF
           PERFORM CHECK-IT
           MOVE 6 TO WS-ERA
           CALL 'UFERANAM' USING WS-ERA WS-ENAME WS-ELET WS-RC
           MOVE "不正な元号" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 3 TO WS-ERA-S
           MOVE 64 TO WS-EY-S
           MOVE 1 TO WS-M-S
           MOVE 7 TO WS-D-S
           CALL 'UFWARTOD' USING WS-ERA-S WS-EY-S WS-M-S WS-D-S
                                 WS-OUT-D WS-RC
           MOVE "昭和64年1月7日" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-OUT-D = 19890107
               MOVE "Y" TO WS-OKF
           END-IF
           PERFORM CHECK-IT
           MOVE 8 TO WS-D-S
           CALL 'UFWARTOD' USING WS-ERA-S WS-EY-S WS-M-S WS-D-S
                                 WS-OUT-D WS-RC
           MOVE "昭和64年1月8日は無い" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT

           DISPLAY "和暦の読み取り"
           MOVE "wareki_parse.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-OUT-TXT
               CALL 'UFWARPRS' USING WS-F1 WS-OUT-D WS-RC
               PERFORM RC-NAME
               MOVE "N" TO WS-OKF
               IF WS-RC = 0
                   MOVE WS-OUT-D TO WS-YMD
                   PERFORM FORMAT-YMD
                   IF WS-OUT-FMT = WS-F2 MOVE "Y" TO WS-OKF END-IF
               ELSE
                   MOVE SPACES TO WS-OUT-FMT
                   IF WS-RCN = WS-F2 MOVE "Y" TO WS-OKF END-IF
               END-IF
               MOVE SPACES TO WS-MSG
               STRING "[" WS-F1 (1:40) "] 期待=" WS-F2 (1:10)
                      " 結果=" WS-OUT-FMT " " WS-RCN
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV
           MOVE SPACES TO WS-OUT-TXT
           MOVE SPACES TO WS-F1
           CALL 'UFWARPRS' USING WS-F1 WS-OUT-D WS-RC
           MOVE "空文字は PARSE" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -4 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT.

      *---------------------------------------------------------------
      * 営業日
      *---------------------------------------------------------------
       TEST-BUSINESS.
           DISPLAY "営業日"
           MOVE "bd_is.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               COMPUTE WS-NUMV = FUNCTION NUMVAL (WS-F2)
               MOVE WS-F3 TO WS-NUM-IN
               PERFORM BUILD-CAL
               CALL 'UFBDAY' USING UF-CAL WS-YMD WS-FLAG WS-RC
               COMPUTE WS-EXP-NUM = FUNCTION NUMVAL (WS-F4)
               MOVE WS-F4 TO WS-ETXT
               PERFORM EXP-KIND
               MOVE "N" TO WS-OKF
               EVALUATE WS-EKIND
               WHEN 1
                   IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
               WHEN 2
                   IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
               WHEN OTHER
                   IF WS-RC = 0 AND WS-FLAG = WS-EXP-NUM
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-EVALUATE
               MOVE SPACES TO WS-MSG
               STRING "is " WS-F1 (1:10) " flags=" WS-F2 (1:3)
                      " 期待=" WS-F4 (1:2) " 結果=" WS-FLAG
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           MOVE "bd_add.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               COMPUTE WS-N = FUNCTION NUMVAL (WS-F2)
               COMPUTE WS-NUMV = FUNCTION NUMVAL (WS-F3)
               MOVE WS-F4 TO WS-NUM-IN
               PERFORM BUILD-CAL
               CALL 'UFBDADD' USING UF-CAL WS-YMD WS-N WS-OUT-D WS-RC
               MOVE WS-OUT-D TO WS-YMD
               PERFORM FORMAT-YMD
               MOVE WS-F5 TO WS-ETXT
               PERFORM EXP-KIND
               MOVE "N" TO WS-OKF
               EVALUATE WS-EKIND
               WHEN 1
                   IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
               WHEN 2
                   IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
               WHEN OTHER
                   IF WS-RC = 0 AND WS-OUT-FMT = WS-F5
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-EVALUATE
               MOVE SPACES TO WS-MSG
               STRING "add " WS-F1 (1:10) " n=" WS-F2 (1:4)
                      " flags=" WS-F3 (1:3) " 期待=" WS-F5 (1:10)
                      " 結果=" WS-OUT-FMT
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           MOVE "bd_adjust.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               COMPUTE WS-MODE = FUNCTION NUMVAL (WS-F2)
               COMPUTE WS-NUMV = FUNCTION NUMVAL (WS-F3)
               MOVE WS-F4 TO WS-NUM-IN
               PERFORM BUILD-CAL
               CALL 'UFBDADJ' USING UF-CAL WS-YMD WS-MODE
                                    WS-OUT-D WS-RC
               MOVE WS-OUT-D TO WS-YMD
               PERFORM FORMAT-YMD
               MOVE WS-F5 TO WS-ETXT
               PERFORM EXP-KIND
               MOVE "N" TO WS-OKF
               EVALUATE WS-EKIND
               WHEN 1
                   IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
               WHEN 2
                   IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
               WHEN OTHER
                   IF WS-RC = 0 AND WS-OUT-FMT = WS-F5
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-EVALUATE
               MOVE SPACES TO WS-MSG
               STRING "adjust " WS-F1 (1:10) " mode=" WS-F2 (1:1)
                      " 期待=" WS-F5 (1:10) " 結果=" WS-OUT-FMT
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           MOVE "bd_count.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               MOVE WS-YMD TO WS-EXP-DATE
               MOVE WS-F2 TO WS-YMD-IN
               PERFORM PARSE-YMD
               COMPUTE WS-NUMV = FUNCTION NUMVAL (WS-F3)
               MOVE WS-F4 TO WS-NUM-IN
               PERFORM BUILD-CAL
               MOVE -999 TO WS-CNT
               CALL 'UFBDCNT' USING UF-CAL WS-EXP-DATE WS-YMD
                                    WS-CNT WS-RC
               COMPUTE WS-EXP-NUM = FUNCTION NUMVAL (WS-F5)
               MOVE WS-F5 TO WS-ETXT
               PERFORM EXP-KIND
               MOVE "N" TO WS-OKF
               EVALUATE WS-EKIND
               WHEN 1
                   IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
               WHEN 2
                   IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
               WHEN OTHER
                   IF WS-RC = 0 AND WS-CNT = WS-EXP-NUM
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-EVALUATE
               MOVE SPACES TO WS-MSG
               STRING "count " WS-F1 (1:10) "~" WS-F2 (1:10)
                      " flags=" WS-F3 (1:3) " 期待=" WS-F5 (1:5)
                      " 結果=" WS-CNT
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           MOVE "bd_nth.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               COMPUTE WS-Y12 = FUNCTION NUMVAL (WS-F1)
               COMPUTE WS-M12 = FUNCTION NUMVAL (WS-F2)
               COMPUTE WS-N12 = FUNCTION NUMVAL (WS-F3)
               COMPUTE WS-NUMV = FUNCTION NUMVAL (WS-F4)
               MOVE WS-F5 TO WS-NUM-IN
               PERFORM BUILD-CAL
      *        実行役と同じ順（n=0・月の誤りの INVALID が先、年の範囲外は
      *        RANGE）で判定してから、製品の部品を呼ぶ
               MOVE 0 TO WS-OUT-D
               IF WS-N12 = 0 OR WS-M12 < 1 OR WS-M12 > 12
                   MOVE -2 TO WS-RC
               ELSE
                   IF WS-Y12 < 1 OR WS-Y12 > 9999
                       MOVE -1 TO WS-RC
                   ELSE
                       MOVE WS-Y12 TO WS-Y4
                       MOVE WS-M12 TO WS-M2
                       IF WS-N12 > 9999
                           MOVE 9999 TO WS-N12
                       END-IF
                       IF WS-N12 < -9999
                           MOVE -9999 TO WS-N12
                       END-IF
                       MOVE WS-N12 TO WS-NTH
                       CALL 'UFBDNTH' USING UF-CAL WS-Y4 WS-M2 WS-NTH
                                            WS-OUT-D WS-RC
                   END-IF
               END-IF
               MOVE "N" TO WS-OKF
               IF WS-F6 (1:5) = "RANGE"
                   MOVE SPACES TO WS-OUT-FMT
                   IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
               ELSE IF WS-F6 (1:7) = "INVALID"
                   MOVE SPACES TO WS-OUT-FMT
                   IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
               ELSE
                   MOVE WS-OUT-D TO WS-YMD
                   PERFORM FORMAT-YMD
                   IF WS-RC = 0 AND WS-OUT-FMT = WS-F6
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-IF END-IF
               MOVE SPACES TO WS-MSG
               STRING "nth " WS-F1 (1:4) "-" WS-F2 (1:2)
                      " n=" WS-F3 (1:4) " flags=" WS-F4 (1:3) " 期待=" WS-F6 (1:10)
                      " 結果=" WS-OUT-FMT
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           DISPLAY "締め日・支払日"
           MOVE "payment.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               COMPUTE WS-CLOSE = FUNCTION NUMVAL (WS-F2)
               COMPUTE WS-MON = FUNCTION NUMVAL (WS-F3)
               COMPUTE WS-PAYD = FUNCTION NUMVAL (WS-F4)
               COMPUTE WS-MODE = FUNCTION NUMVAL (WS-F5)
               COMPUTE WS-NUMV = FUNCTION NUMVAL (WS-F6)
               MOVE WS-F7 TO WS-NUM-IN
               PERFORM BUILD-CAL
               CALL 'UFPAYDT' USING UF-CAL WS-YMD WS-CLOSE WS-MON
                                    WS-PAYD WS-MODE WS-OUT-D WS-RC
               MOVE WS-OUT-D TO WS-YMD
               PERFORM FORMAT-YMD
               MOVE WS-F8 TO WS-ETXT
               PERFORM EXP-KIND
               MOVE "N" TO WS-OKF
               EVALUATE WS-EKIND
               WHEN 1
                   IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
               WHEN 2
                   IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
               WHEN OTHER
                   IF WS-RC = 0 AND WS-OUT-FMT = WS-F8
                       MOVE "Y" TO WS-OKF
                   END-IF
               END-EVALUATE
               MOVE SPACES TO WS-MSG
               STRING "payment " WS-F1 (1:10) " 締" WS-F2 (1:2)
                      " 後" WS-F3 (1:1) " 払" WS-F4 (1:2)
                      " 寄" WS-F5 (1:1) " 期待=" WS-F8 (1:10)
                      " 結果=" WS-OUT-FMT
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

      *    エラー系
           MOVE 7 TO UF-CAL-FLAGS
           MOVE 0 TO UF-CAL-NEXTRA
           MOVE 21000104 TO WS-YMD
           CALL 'UFBDAY' USING UF-CAL WS-YMD WS-FLAG WS-RC
           MOVE "祝日の範囲外は RANGE" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 0 TO UF-CAL-FLAGS
           CALL 'UFBDAY' USING UF-CAL WS-YMD WS-FLAG WS-RC
           MOVE "祝日を見ない設定は範囲外も可" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = 0 AND WS-FLAG = 1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 7 TO UF-CAL-FLAGS
           MOVE 20991230 TO WS-YMD
           MOVE 5 TO WS-N
           CALL 'UFBDADD' USING UF-CAL WS-YMD WS-N WS-OUT-D WS-RC
           MOVE "途中で範囲外" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -1 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20261212 TO WS-YMD
           MOVE 9 TO WS-MODE
           CALL 'UFBDADJ' USING UF-CAL WS-YMD WS-MODE WS-OUT-D WS-RC
           MOVE "不正な寄せ方" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20260230 TO WS-YMD
           MOVE 20260301 TO WS-EXP-DATE
           CALL 'UFBDCNT' USING UF-CAL WS-YMD WS-EXP-DATE WS-CNT WS-RC
           MOVE "不正な日付" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
           MOVE 20260101 TO WS-YMD
           MOVE -1 TO WS-CLOSE
           MOVE 1 TO WS-MON
           MOVE 0 TO WS-PAYD
           MOVE 0 TO WS-MODE
           CALL 'UFPAYDT' USING UF-CAL WS-YMD WS-CLOSE WS-MON
                                WS-PAYD WS-MODE WS-OUT-D WS-RC
           MOVE "締め日が負" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT
      *    毎日休みのカレンダー（独自の休みを 366 日並べる）
           MOVE 0 TO UF-CAL-FLAGS
           MOVE 366 TO UF-CAL-NEXTRA
           MOVE 20260101 TO WS-YMD
           COMPUTE WS-SER = FUNCTION INTEGER-OF-DATE (20260102)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 366
               COMPUTE WS-EXP-DATE = FUNCTION DATE-OF-INTEGER (WS-SER)
               MOVE WS-EXP-DATE TO UF-CAL-EXTRA (WS-I)
               ADD 1 TO WS-SER
           END-PERFORM
           MOVE 1 TO WS-N
           CALL 'UFBDADD' USING UF-CAL WS-YMD WS-N WS-OUT-D WS-RC
           MOVE "営業日が無いカレンダーは INVALID" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT.

      *    正解表の期待値（WS-ETXT）がエラーの名前なら WS-EKIND を
      *    1（RANGE）・2（INVALID）に、そうでなければ 0 にする
       EXP-KIND.
           MOVE 0 TO WS-EKIND
           IF WS-ETXT (1:5) = "RANGE"
               MOVE 1 TO WS-EKIND
           END-IF
           IF WS-ETXT (1:7) = "INVALID"
               MOVE 2 TO WS-EKIND
           END-IF.

      *---------------------------------------------------------------
      * 年齢
      *---------------------------------------------------------------
       TEST-AGE.
           DISPLAY "年齢"
           MOVE "age.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               MOVE WS-YMD TO WS-EXP-DATE
               MOVE WS-F2 TO WS-YMD-IN
               PERFORM PARSE-YMD
               CALL 'UFAGE' USING WS-EXP-DATE WS-YMD WS-AGE WS-RC
               COMPUTE WS-EXP-NUM = FUNCTION NUMVAL (WS-F3)
               MOVE "N" TO WS-OKF
               IF WS-RC = 0 AND WS-AGE = WS-EXP-NUM
                   MOVE "Y" TO WS-OKF
               END-IF
               MOVE SPACES TO WS-MSG
               STRING "age " WS-F1 (1:10) " " WS-F2 (1:10)
                      " 期待=" WS-F3 (1:3) " 結果=" WS-AGE
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           MOVE "school_entry.csv" TO WS-CSV-NAME
           PERFORM OPEN-CSV
           PERFORM NEXT-ROW
           PERFORM UNTIL WS-EOF = "Y"
               MOVE WS-F1 TO WS-YMD-IN
               PERFORM PARSE-YMD
               CALL 'UFSCHENT' USING WS-YMD WS-SY WS-RC
               COMPUTE WS-EXP-NUM = FUNCTION NUMVAL (WS-F2)
               MOVE "N" TO WS-OKF
               IF WS-RC = 0 AND WS-SY = WS-EXP-NUM
                   MOVE "Y" TO WS-OKF
               END-IF
               MOVE SPACES TO WS-MSG
               STRING "school " WS-F1 (1:10) " 期待=" WS-F2 (1:4)
                      " 結果=" WS-SY
                   DELIMITED BY SIZE INTO WS-MSG
               PERFORM CHECK-IT
               PERFORM NEXT-ROW
           END-PERFORM
           PERFORM CLOSE-CSV

           MOVE 20261209 TO WS-EXP-DATE
           MOVE 20261208 TO WS-YMD
           CALL 'UFAGE' USING WS-EXP-DATE WS-YMD WS-AGE WS-RC
           MOVE "生まれる前" TO WS-MSG
           MOVE "N" TO WS-OKF
           IF WS-RC = -2 MOVE "Y" TO WS-OKF END-IF
           PERFORM CHECK-IT.
