      *****************************************************************
      * UFDKTST  JP Hikari Kit 会社のカレンダー・祝日の一覧（dates_calendar）（COBOL 版）のテスト
      *
      *   ./build/ufdktst build
      *
      *   共通の正解表（tests/vectors の dates_ext_calendar_*.tsv・dates_ext_holidays.tsv・dates_ext_hours.tsv）を CP932 に直した
      *   build/dates_calendar.sjis.tsv（tools/gen_cobol_dates_testdata.py が作る）の
      *   全行を、実行役の関数 RNDKCL（runner/RNDKCL.cob）の経由で照合し、
      *   どの関数にも 1 行以上あることも確かめる。CP932 に直せない行は対応外
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *   （引数を受け取る ACCEPT ... FROM COMMAND-LINE はテストだけが
      *     使う拡張。製品のサブプログラムは使わない）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDKTST.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TSV-FILE ASSIGN TO WS-PATH
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  TSV-FILE
           RECORD IS VARYING IN SIZE FROM 1 TO 65536
               DEPENDING ON WS-RLEN.
       01  TSV-REC             PIC X(65536).
       WORKING-STORAGE SECTION.
       COPY RNCTX.
       01  WS-DIR              PIC X(200) VALUE SPACES.
       01  WS-PATH             PIC X(300).
       01  WS-FS               PIC XX.
       01  WS-RLEN             PIC 9(6).
       01  WS-PASS             PIC 9(7) VALUE 0.
       01  WS-FAIL             PIC 9(7) VALUE 0.
       01  WS-I                PIC 9(6).
       01  WS-J                PIC 9(6).
       01  WS-LT               PIC 9(6).
       01  WS-N                PIC 9(4).
       01  WS-FS1              PIC 9(6).
       01  WS-FE1              PIC 9(6).
       01  WS-L1               PIC 9(6).
       01  WS-TAB              PIC X VALUE X"09".
       01  WS-EOF              PIC X VALUE "N".
       01  WS-ELEN             PIC 9(6).
       01  WS-ALEN             PIC 9(6).
       01  WS-EXP              PIC X(65536).
       01  WS-ACT              PIC X(131072).
       01  WS-NIDS             PIC 9(3) VALUE 0.
       01  WS-IDS.
           05  WS-ID           PIC X(64) OCCURS 60 TIMES.
       01  WS-CNTS.
           05  WS-CNT          PIC 9(7) OCCURS 60 TIMES VALUE 0.
       01  WS-TOTAL            PIC 9(7) VALUE 0.
       01  WS-SHOWN            PIC 9(3) VALUE 0.
       01  WS-PS               PIC 9(6).
       01  WS-OKR              PIC 9.
       PROCEDURE DIVISION.
       MAIN-PARA.
           DISPLAY "COB_LS_VALIDATE" UPON ENVIRONMENT-NAME
           DISPLAY "false" UPON ENVIRONMENT-VALUE
           DISPLAY "COB_LS_SPLIT" UPON ENVIRONMENT-NAME
           DISPLAY "false" UPON ENVIRONMENT-VALUE
           ACCEPT WS-DIR FROM COMMAND-LINE
           IF WS-DIR = SPACES
               MOVE "build" TO WS-DIR
           END-IF
           MOVE SPACES TO WS-PATH
           STRING FUNCTION TRIM (WS-DIR) "/dates_calendar.sjis.tsv"
               DELIMITED BY SIZE INTO WS-PATH
      *    関数の一覧（"id|id|…|"）を RN-OUT に作る
           MOVE "L" TO RN-OP
           MOVE 0 TO RN-OLEN
           MOVE 0 TO RN-RES
           CALL 'RNDKCL' USING RN-CTX
           MOVE 1 TO WS-PS
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RN-OLEN
               IF RN-OUT (WS-I:1) = "|"
                   ADD 1 TO WS-NIDS
                   MOVE SPACES TO WS-ID (WS-NIDS)
                   COMPUTE WS-L1 = WS-I - WS-PS
                   MOVE RN-OUT (WS-PS:WS-L1) TO WS-ID (WS-NIDS)
                   COMPUTE WS-PS = WS-I + 1
               END-IF
           END-PERFORM
           OPEN INPUT TSV-FILE
           IF WS-FS NOT = "00"
               DISPLAY "cannot open: "
                   FUNCTION TRIM (WS-PATH)
               MOVE 1 TO RETURN-CODE
               STOP RUN
           END-IF
           PERFORM UNTIL WS-EOF = "Y"
               READ TSV-FILE
               IF WS-FS = "10"
                   MOVE "Y" TO WS-EOF
               ELSE
                   PERFORM ONE-ROW
               END-IF
           END-PERFORM
           CLOSE TSV-FILE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NIDS
               IF WS-CNT (WS-I) = 0
                   ADD 1 TO WS-FAIL
                   DISPLAY "NG no rows: "
                       FUNCTION TRIM (WS-ID (WS-I))
               END-IF
           END-PERFORM
           DISPLAY "dates_calendar vectors: " WS-TOTAL " rows ("
               WS-NIDS " functions)"
           DISPLAY "dates_calendar: pass " WS-PASS " / fail " WS-FAIL
           IF WS-FAIL > 0
               MOVE 1 TO RETURN-CODE
           END-IF
           STOP RUN.

      *    1 行（関数の id・引数…・期待値）を照合する
       ONE-ROW.
           MOVE WS-RLEN TO RN-LLEN
           MOVE TSV-REC (1:RN-LLEN) TO RN-LINE (1:RN-LLEN)
      *    最後のタブ（その後ろが期待値）
           MOVE 0 TO WS-LT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RN-LLEN
               IF RN-LINE (WS-I:1) = WS-TAB
                   MOVE WS-I TO WS-LT
               END-IF
           END-PERFORM
           COMPUTE WS-ELEN = RN-LLEN - WS-LT
           MOVE SPACES TO WS-EXP (1:65536)
           IF WS-ELEN > 0
               MOVE RN-LINE (WS-LT + 1:WS-ELEN) TO WS-EXP (1:WS-ELEN)
           END-IF
           COMPUTE RN-LLEN = WS-LT - 1
      *    タブで分ける（1 つ目が関数の id、あとが引数）
           MOVE 0 TO RN-NARGS
           MOVE 0 TO WS-N
           MOVE 1 TO WS-FS1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RN-LLEN + 1
               IF WS-I > RN-LLEN OR RN-LINE (WS-I:1) = WS-TAB
                   COMPUTE WS-FE1 = WS-I - 1
                   IF WS-N = 0
                       COMPUTE WS-L1 = WS-FE1 - WS-FS1 + 1
                   ELSE
                       IF WS-N <= 20
                           MOVE WS-FS1 TO RN-AOFF (WS-N)
                           COMPUTE RN-ALEN (WS-N) =
                               WS-FE1 - WS-FS1 + 1
                       END-IF
                   END-IF
                   ADD 1 TO WS-N
                   COMPUTE WS-FS1 = WS-I + 1
               END-IF
           END-PERFORM
           COMPUTE RN-NARGS = WS-N - 1
           MOVE 0 TO RN-OLEN
           MOVE 0 TO RN-RES
           MOVE "N" TO RN-FOUND
           MOVE "C" TO RN-OP
           MOVE SPACES TO RN-FN
           MOVE RN-LINE (1:WS-L1) TO RN-FN (1:WS-L1)
           CALL 'RNDKCL' USING RN-CTX
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NIDS
               IF RN-FN = WS-ID (WS-I)
                   ADD 1 TO WS-CNT (WS-I)
               END-IF
           END-PERFORM
           ADD 1 TO WS-TOTAL
           MOVE SPACES TO WS-ACT (1:100)
           IF RN-FOUND NOT = "Y"
               MOVE "!NOTFOUND" TO WS-ACT (1:9)
               MOVE 9 TO WS-ALEN
           ELSE
               IF RN-RES = 0
                   MOVE RN-OLEN TO WS-ALEN
                   IF WS-ALEN > 0
                       MOVE RN-OUT (1:WS-ALEN) TO WS-ACT (1:WS-ALEN)
                   END-IF
               ELSE
                   MOVE 40 TO WS-ALEN
                   PERFORM UNTIL WS-ALEN = 0
                          OR RN-ECODE (WS-ALEN:1) NOT = SPACE
                       SUBTRACT 1 FROM WS-ALEN
                   END-PERFORM
                   MOVE RN-ECODE (1:WS-ALEN) TO WS-ACT (1:WS-ALEN)
               END-IF
           END-IF
           MOVE 0 TO WS-OKR
           IF WS-ALEN = WS-ELEN
               IF WS-ELEN = 0
                   MOVE 1 TO WS-OKR
               ELSE
                   IF WS-ACT (1:WS-ELEN) = WS-EXP (1:WS-ELEN)
                       MOVE 1 TO WS-OKR
                   END-IF
               END-IF
           END-IF
           IF WS-OKR = 1
               ADD 1 TO WS-PASS
           ELSE
               ADD 1 TO WS-FAIL
               IF WS-SHOWN < 10
                   ADD 1 TO WS-SHOWN
                   DISPLAY "NG " TSV-REC (1:WS-LT - 1)
                   DISPLAY "   exp-len " WS-ELEN " act-len "
                       WS-ALEN
                   IF WS-ELEN > 0 AND WS-ALEN > 0
                       DISPLAY "   exp=[" WS-EXP (1:WS-ELEN)
                           "] act=[" WS-ACT (1:WS-ALEN) "]"
                   END-IF
               END-IF
           END-IF.
