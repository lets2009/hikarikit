      *****************************************************************
      * UFRUNNER  JP Hikari Kit COBOL 版の実行役（ランナー）
      *   取り決めは docs/runner-protocol.md、作りは runner/README.md。
      *   標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、
      *   1 行ずつ「OK<TAB>値」か「ERR<TAB>!エラー<TAB>メッセージ」を
      *   標準出力へ返す。文字は CP932（区切りの記号は ASCII のまま）。
      *   1 行は 65536 バイトまで（超えた行は !PROTOCOL を返して捨てる）。
      *   関数ごとの処理はモジュールごとの
      *   RN*.cob にあり、分配は make runner が作る RNDISP.cob が行う。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFRUNNER.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT IN-FILE ASSIGN TO KEYBOARD
               ORGANIZATION IS LINE SEQUENTIAL
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  IN-FILE
           RECORD IS VARYING IN SIZE FROM 1 TO 65536
               DEPENDING ON WS-RLEN.
       01  IN-REC              PIC X(65536).
       WORKING-STORAGE SECTION.
       COPY RNCTX.
       COPY UFERRCD.
       01  WS-FS               PIC XX.
       01  WS-RLEN             PIC 9(6).
       01  WS-LIST             PIC X(16384).
       01  WS-LISTLEN          PIC 9(6).
       01  WS-NFUNC            PIC 9(4).
       01  WS-NFED             PIC Z(3)9.
       01  WS-I                PIC 9(6).
       01  WS-FS1              PIC 9(6).
       01  WS-FE1              PIC 9(6).
       01  WS-TAB              PIC X VALUE X"09".
       01  WS-QUIT             PIC X VALUE "N".
       01  WS-L1               PIC 9(6).
       01  WS-L2               PIC 9(6).
       01  WS-N                PIC 9(4).
       PROCEDURE DIVISION.
       MAIN-PARA.
           DISPLAY "COB_LS_VALIDATE" UPON ENVIRONMENT-NAME
           DISPLAY "false" UPON ENVIRONMENT-VALUE
           DISPLAY "COB_LS_SPLIT" UPON ENVIRONMENT-NAME
           DISPLAY "false" UPON ENVIRONMENT-VALUE
           MOVE "L" TO RN-OP
           MOVE 0 TO RN-OLEN
           MOVE 0 TO RN-RES
           CALL 'RNDISP' USING RN-CTX
           MOVE RN-OLEN TO WS-LISTLEN
      *    最後の「|」を除く
           IF WS-LISTLEN > 0
               SUBTRACT 1 FROM WS-LISTLEN
               MOVE RN-OUT (1:WS-LISTLEN) TO WS-LIST (1:WS-LISTLEN)
           END-IF
           MOVE 0 TO WS-NFUNC
           IF WS-LISTLEN > 0
               MOVE 1 TO WS-NFUNC
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-LISTLEN
                   IF WS-LIST (WS-I:1) = "|"
                       ADD 1 TO WS-NFUNC
                   END-IF
               END-PERFORM
           END-IF
           OPEN INPUT IN-FILE
           PERFORM UNTIL WS-QUIT = "Y"
               READ IN-FILE
               IF WS-FS = "10"
                   MOVE "Y" TO WS-QUIT
               ELSE
                   IF WS-FS = "00"
                       PERFORM HANDLE-LINE
                   ELSE
                       PERFORM REPLY-BAD-LINE
                   END-IF
               END-IF
           END-PERFORM
           CLOSE IN-FILE
           STOP RUN.

      *    1 行を処理して 1 行返す
       HANDLE-LINE.
           MOVE WS-RLEN TO RN-LLEN
           IF RN-LLEN = 0
               PERFORM REPLY-BAD-LINE
           ELSE
               MOVE IN-REC (1:RN-LLEN) TO RN-LINE (1:RN-LLEN)
               IF RN-LINE (RN-LLEN:1) = X"0D"
                   SUBTRACT 1 FROM RN-LLEN
               END-IF
               EVALUATE TRUE
               WHEN RN-LLEN = 5 AND RN-LINE (1:5) = "!quit"
                   MOVE "Y" TO WS-QUIT
               WHEN RN-LLEN = 6 AND RN-LINE (1:6) = "!hello"
                   MOVE WS-NFUNC TO WS-NFED
                   DISPLAY "OK" WS-TAB "hikarikit-runner" WS-TAB "cobol"
                           WS-TAB "1.0.0" WS-TAB
                           FUNCTION TRIM (WS-NFED)
                   PERFORM FLUSH-OUT
               WHEN RN-LLEN = 5 AND RN-LINE (1:5) = "!list"
                   IF WS-LISTLEN > 0
                       DISPLAY "OK" WS-TAB WS-LIST (1:WS-LISTLEN)
                   ELSE
                       DISPLAY "OK" WS-TAB
                   END-IF
                   PERFORM FLUSH-OUT
               WHEN OTHER
                   PERFORM CALL-FUNCTION
               END-EVALUATE
           END-IF.

       CALL-FUNCTION.
      *    タブで分ける（1 つ目が関数の id、あとが引数）
           MOVE 0 TO RN-NARGS
           MOVE 0 TO WS-N
           MOVE 1 TO WS-FS1
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > RN-LLEN + 1
               IF WS-I > RN-LLEN OR RN-LINE (WS-I:1) = WS-TAB
                   COMPUTE WS-FE1 = WS-I - 1
                   IF WS-N = 0
                       COMPUTE WS-L1 = WS-FE1 - WS-FS1 + 1
                       MOVE WS-FS1 TO WS-L2
                   ELSE
                       IF WS-N <= 20
                           MOVE WS-FS1 TO RN-AOFF (WS-N)
                           COMPUTE RN-ALEN (WS-N) = WS-FE1 - WS-FS1 + 1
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
           IF RN-NARGS > 20 OR WS-L1 = 0 OR WS-L1 > 64
               DISPLAY "ERR" WS-TAB "!PROTOCOL" WS-TAB
                       "unknown function or too many arguments"
               PERFORM FLUSH-OUT
           ELSE
               MOVE SPACES TO RN-FN
               MOVE RN-LINE (1:WS-L1) TO RN-FN (1:WS-L1)
      *        番号は、ライブラリ（と実行役が自分で作る誤り）が入れたものだけ。
      *        呼ぶ前に空にし、失敗なのに空なら番号なしのまま出す
               MOVE SPACES TO UF-LAST-ERROR-CODE
               CALL 'RNDISP' USING RN-CTX
               IF RN-FOUND NOT = "Y"
                   DISPLAY "ERR" WS-TAB "!PROTOCOL" WS-TAB
                           "unknown function"
               ELSE
                   IF RN-RES = 0
                       IF RN-OLEN > 0
                           DISPLAY "OK" WS-TAB RN-OUT (1:RN-OLEN)
                       ELSE
                           DISPLAY "OK" WS-TAB
                       END-IF
                   ELSE
                       IF UF-LAST-ERROR-CODE = SPACES
                          OR RN-ECODE (1:9) = "!PROTOCOL"
                          OR RN-ECODE (1:12) = "!UNSUPPORTED"
                           DISPLAY "ERR" WS-TAB
                               FUNCTION TRIM (RN-ECODE TRAILING) WS-TAB
                               FUNCTION TRIM (RN-EMSG TRAILING)
                       ELSE
                           DISPLAY "ERR" WS-TAB
                               FUNCTION TRIM (RN-ECODE TRAILING) WS-TAB
                               "["
                               FUNCTION TRIM (UF-LAST-ERROR-CODE
                                              TRAILING)
                               "] "
                               FUNCTION TRIM (RN-EMSG TRAILING)
                       END-IF
                   END-IF
               END-IF
               PERFORM FLUSH-OUT
           END-IF.

       REPLY-BAD-LINE.
           DISPLAY "ERR" WS-TAB "!PROTOCOL" WS-TAB
                   "bad line (empty, too long or unreadable)"
           PERFORM FLUSH-OUT.

       FLUSH-OUT.
           CALL "fflush" USING BY VALUE 0.
