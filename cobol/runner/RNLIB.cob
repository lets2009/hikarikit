      *****************************************************************
      * RNLIB  実行役の部品（引数の読み取りと戻り値の書き出し）
      *   取り決めは docs/runner-protocol.md。文字は CP932 のまま扱う。
      *   引数の番号（LK-IDX）は 1 桁の文字（"1"~"9"）で渡す。
      *   失敗した部品は RN-RES を 1 にして RN-ECODE・RN-EMSG を入れる
      *   （最初の失敗を残す）。RN-RES が 1 なら、どの部品も何もしない。
      *****************************************************************

      *---------------------------------------------------------------
      * RNFAIL  失敗にする。種類 P=!PROTOCOL U=!UNSUPPORTED
      *   I=!INVALID R=!RANGE S=!PARSE X=!INTERNAL F=RN-ECODE は設定済み
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNFAIL.
       DATA DIVISION.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-KIND             PIC X.
       PROCEDURE DIVISION USING RN-CTX LK-KIND.
       MAIN-PARA.
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE 1 TO RN-RES
           EVALUATE LK-KIND
           WHEN "P"
               MOVE "!PROTOCOL" TO RN-ECODE
               MOVE "bad argument count or form" TO RN-EMSG
           WHEN "U"
               MOVE "!UNSUPPORTED" TO RN-ECODE
               MOVE "outside the COBOL picture or table limits"
                   TO RN-EMSG
           WHEN "I"
               MOVE "!INVALID" TO RN-ECODE
               MOVE "invalid argument" TO RN-EMSG
           WHEN "R"
               MOVE "!RANGE" TO RN-ECODE
               MOVE "out of range" TO RN-EMSG
           WHEN "S"
               MOVE "!PARSE" TO RN-ECODE
               MOVE "cannot parse" TO RN-EMSG
           WHEN "F"
               MOVE "invalid field" TO RN-EMSG
           WHEN OTHER
               MOVE "!INTERNAL" TO RN-ECODE
               MOVE "unexpected return code" TO RN-EMSG
           END-EVALUATE
           GOBACK.
       END PROGRAM RNFAIL.

      *---------------------------------------------------------------
      * RNWHY  実行役が自分で見つけた失敗（引数が桁に入らない、表の欄が
      *   整数でない、など）の理由の番号を入れる。直前の部品が
      *   !PROTOCOL・!UNSUPPORTED 以外で失敗していて、まだ番号が空のときだけ
      *   （ライブラリが入れた番号は変えない）。番号は呼ぶ側が理由を知っている
      *   ときだけ渡す（種類から推測して埋めない）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNWHY.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-CODE             PIC X(16).
       PROCEDURE DIVISION USING RN-CTX LK-CODE.
       MAIN-PARA.
           IF RN-RES = 1 AND UF-LAST-ERROR-CODE = SPACES
              AND RN-ECODE (1:9) NOT = "!PROTOCOL"
              AND RN-ECODE (1:12) NOT = "!UNSUPPORTED"
               MOVE LK-CODE TO UF-LAST-ERROR-CODE
           END-IF
           GOBACK.
       END PROGRAM RNWHY.

      *---------------------------------------------------------------
      * RNARGC  引数の数を確かめる。LK-SPEC は 必須の数と省略できる数
      *   （例 "30" は 3 個必須、"31" は 3 個必須と 1 個省略可）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNARGC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-REQ              PIC 9.
       01  WS-OPT              PIC 9.
       01  WS-MAX              PIC 9(4).
       01  WS-K                PIC X VALUE "P".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-SPEC             PIC XX.
       PROCEDURE DIVISION USING RN-CTX LK-SPEC.
       MAIN-PARA.
           MOVE LK-SPEC (1:1) TO WS-REQ
           MOVE LK-SPEC (2:1) TO WS-OPT
           COMPUTE WS-MAX = WS-REQ + WS-OPT
           IF RN-NARGS < WS-REQ OR RN-NARGS > WS-MAX
               CALL 'RNFAIL' USING RN-CTX WS-K
           END-IF
           GOBACK.
       END PROGRAM RNARGC.

      *---------------------------------------------------------------
      * RNANUL  引数が省略（!NULL か無い）なら LK-FLAG=1
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNANUL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-IDX              PIC X.
       01  LK-FLAG             PIC 9.
       PROCEDURE DIVISION USING RN-CTX LK-IDX LK-FLAG.
       MAIN-PARA.
           MOVE 0 TO LK-FLAG
           MOVE LK-IDX TO WS-X
           IF WS-X > RN-NARGS
               MOVE 1 TO LK-FLAG
           ELSE
               IF RN-ALEN (WS-X) = 5
                  AND RN-LINE (RN-AOFF (WS-X):5) = "!NULL"
                   MOVE 1 TO LK-FLAG
               END-IF
           END-IF
           GOBACK.
       END PROGRAM RNANUL.

      *---------------------------------------------------------------
      * RNPINT  文字列（LK-BUF の先頭 LK-BLEN バイト）の整数を読む
      *   LK-SPEC  1 字目 S=符号つき（桁に入らなければ !UNSUPPORTED）
      *                   U=符号なし（負・桁に入らない値は !INVALID）
      *                   V=符号なし（負・桁に入らない値は !UNSUPPORTED）
      *                   C=符号なし（負・桁に入らない値は、桁の最大値に
      *                   して返す。ライブラリに断らせたいとき）
      *            2~3 字目 = COBOL の桁数（01~18）
      *            4 字目 I=32 ビット（int・enum）L=64 ビット（long）の
      *                   範囲を外れる値は LK-BAD の種類のエラー
      *                   （docs/boundary-rules.md の 2.3）
      *   整数の形でなければ LK-BAD が P（!PROTOCOL）のとき !PROTOCOL、
      *   I のとき !INVALID にする
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNPINT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-P                PIC 9(6).
       01  WS-E                PIC 9(6).
       01  WS-NEG              PIC 9.
       01  WS-SIG              PIC 9(3).
       01  WS-DIG              PIC 99.
       01  WS-LIM              PIC S9(18).
       01  WS-C                PIC X.
       01  WS-D                PIC 9.
       01  WS-V                PIC S9(18).
       01  WS-BIG              PIC 9.
       01  WS-K                PIC X.
       01  WS-F                PIC 9(6).
       01  WS-SL               PIC 9(6).
       01  WS-LIMS             PIC X(19).
       01  WS-LIML             PIC 99.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-BUF              PIC X(131072).
       01  LK-BLEN             PIC 9(6).
       01  LK-VAL              PIC S9(18).
       01  LK-SPEC             PIC X(4).
       01  LK-BAD              PIC X.
       PROCEDURE DIVISION USING RN-CTX LK-BUF LK-BLEN LK-VAL LK-SPEC
                                LK-BAD.
       MAIN-PARA.
           MOVE 0 TO LK-VAL
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           IF LK-BLEN = 0
               CALL 'RNFAIL' USING RN-CTX LK-BAD
               GOBACK
           END-IF
           MOVE 1 TO WS-P
           MOVE LK-BLEN TO WS-E
           MOVE 0 TO WS-NEG
           IF LK-BUF (WS-P:1) = "-"
               MOVE 1 TO WS-NEG
               ADD 1 TO WS-P
           END-IF
           IF WS-P > WS-E
               CALL 'RNFAIL' USING RN-CTX LK-BAD
               GOBACK
           END-IF
           MOVE 0 TO WS-SIG
           MOVE 0 TO WS-BIG
           MOVE 0 TO WS-V
           MOVE 0 TO WS-F
           PERFORM UNTIL WS-P > WS-E
               MOVE LK-BUF (WS-P:1) TO WS-C
               IF WS-C < "0" OR WS-C > "9"
                   CALL 'RNFAIL' USING RN-CTX LK-BAD
                   GOBACK
               END-IF
               IF WS-F = 0 AND WS-C NOT = "0"
                   MOVE WS-P TO WS-F
               END-IF
               IF WS-SIG > 0 OR WS-C NOT = "0"
                   ADD 1 TO WS-SIG
               END-IF
               IF WS-SIG > 18
                   MOVE 1 TO WS-BIG
               ELSE
                   MOVE WS-C TO WS-D
                   COMPUTE WS-V = WS-V * 10 + WS-D
               END-IF
               ADD 1 TO WS-P
           END-PERFORM
      *    32 ビット・64 ビットの範囲（有効桁を文字で比べる）
           IF WS-F > 0
               COMPUTE WS-SL = WS-E - WS-F + 1
               IF LK-SPEC (4:1) = "L"
                   MOVE 19 TO WS-LIML
                   IF WS-NEG = 1
                       MOVE "9223372036854775808" TO WS-LIMS
                   ELSE
                       MOVE "9223372036854775807" TO WS-LIMS
                   END-IF
               ELSE
                   MOVE 10 TO WS-LIML
                   IF WS-NEG = 1
                       MOVE "2147483648" TO WS-LIMS
                   ELSE
                       MOVE "2147483647" TO WS-LIMS
                   END-IF
               END-IF
               IF WS-SL > WS-LIML
                   CALL 'RNFAIL' USING RN-CTX LK-BAD
                   GOBACK
               END-IF
               IF WS-SL = WS-LIML
                  AND LK-BUF (WS-F:WS-SL) > WS-LIMS (1:WS-LIML)
                   CALL 'RNFAIL' USING RN-CTX LK-BAD
                   GOBACK
               END-IF
           END-IF
           MOVE LK-SPEC (2:2) TO WS-DIG
           IF WS-BIG = 0 AND WS-DIG < 18
               COMPUTE WS-LIM = 10 ** WS-DIG
               IF WS-V >= WS-LIM
                   MOVE 1 TO WS-BIG
               END-IF
           END-IF
      *    C: 負・桁に入らない値は、桁の最大値（9 を並べた値）にして渡す
      *       （ライブラリが、その値と同じ理由で断る関数だけに使う。
      *       断る理由と順番をライブラリが決めるので、番号もライブラリのもの）
           IF LK-SPEC (1:1) = "C"
               IF (WS-NEG = 1 AND WS-V NOT = 0) OR WS-BIG = 1
                   COMPUTE LK-VAL = 10 ** WS-DIG - 1
                   GOBACK
               END-IF
           END-IF
           IF WS-NEG = 1 AND WS-V NOT = 0 AND LK-SPEC (1:1) NOT = "S"
               IF LK-SPEC (1:1) = "U"
                   MOVE "I" TO WS-K
               ELSE
                   MOVE "U" TO WS-K
               END-IF
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           IF WS-BIG = 1
               IF LK-SPEC (1:1) = "U"
                   MOVE "I" TO WS-K
               ELSE
                   MOVE "U" TO WS-K
               END-IF
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           IF WS-NEG = 1
               COMPUTE LK-VAL = 0 - WS-V
           ELSE
               MOVE WS-V TO LK-VAL
           END-IF
           GOBACK.
       END PROGRAM RNPINT.

      *---------------------------------------------------------------
      * RNAINT  整数（int・long・enum）の引数を読む（LK-SPEC は RNPINT と同じ）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNAINT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-K                PIC X VALUE "P".
       01  WS-SP               PIC X(4).
       01  WS-DG               PIC 99.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-IDX              PIC X.
       01  LK-VAL              PIC S9(18).
       01  LK-SPEC             PIC X(3).
       PROCEDURE DIVISION USING RN-CTX LK-IDX LK-VAL LK-SPEC.
       MAIN-PARA.
           MOVE 0 TO LK-VAL
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE LK-IDX TO WS-X
           IF WS-X > RN-NARGS
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           IF RN-ALEN (WS-X) = 0
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
      *    桁が 15 以上の指定は long（64 ビット）、それ以外は int・enum
           MOVE LK-SPEC TO WS-SP (1:3)
           MOVE LK-SPEC (2:2) TO WS-DG
           IF WS-DG >= 15
               MOVE "L" TO WS-SP (4:1)
           ELSE
               MOVE "I" TO WS-SP (4:1)
           END-IF
           CALL 'RNPINT' USING RN-CTX RN-LINE (RN-AOFF (WS-X):1)
                               RN-ALEN (WS-X) LK-VAL WS-SP WS-K
           GOBACK.
       END PROGRAM RNAINT.

      *---------------------------------------------------------------
      * RNPDAT  "YYYY-MM-DD" の 10 バイトを日付 9(8) にする
      *   形が違えば !PROTOCOL、形は合うが存在しない日（0000 年を含む）は
      *   !INVALID（docs/runner-protocol.md）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNPDAT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                PIC 99.
       01  WS-Y                PIC 9(4).
       01  WS-M                PIC 99.
       01  WS-D                PIC 99.
       01  WS-DIM              PIC 99.
       01  WS-K                PIC X VALUE "P".
       01  WS-Q                PIC 9(4).
       01  WS-R                PIC 9(4).
       01  WS-OK               PIC 9.
       01  WS-FORM             PIC 9.
       COPY UFERRCD.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-TXT              PIC X(10).
       01  LK-DATE             PIC 9(8).
       PROCEDURE DIVISION USING RN-CTX LK-TXT LK-DATE.
       MAIN-PARA.
           MOVE 0 TO LK-DATE
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE 1 TO WS-OK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10
               IF WS-I = 5 OR WS-I = 8
                   IF LK-TXT (WS-I:1) NOT = "-"
                       MOVE 0 TO WS-OK
                   END-IF
               ELSE
                   IF LK-TXT (WS-I:1) < "0" OR LK-TXT (WS-I:1) > "9"
                       MOVE 0 TO WS-OK
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-OK TO WS-FORM
           IF WS-OK = 1
               MOVE LK-TXT (1:4) TO WS-Y
               MOVE LK-TXT (6:2) TO WS-M
               MOVE LK-TXT (9:2) TO WS-D
               IF WS-Y < 1 OR WS-M < 1 OR WS-M > 12 OR WS-D < 1
                   MOVE 0 TO WS-OK
               END-IF
           END-IF
           IF WS-OK = 1
               EVALUATE WS-M
               WHEN 2
                   MOVE 28 TO WS-DIM
                   DIVIDE WS-Y BY 4 GIVING WS-Q REMAINDER WS-R
                   IF WS-R = 0
                       MOVE 29 TO WS-DIM
                       DIVIDE WS-Y BY 100 GIVING WS-Q REMAINDER WS-R
                       IF WS-R = 0
                           MOVE 28 TO WS-DIM
                           DIVIDE WS-Y BY 400 GIVING WS-Q
                               REMAINDER WS-R
                           IF WS-R = 0
                               MOVE 29 TO WS-DIM
                           END-IF
                       END-IF
                   END-IF
               WHEN 4
               WHEN 6
               WHEN 9
               WHEN 11
                   MOVE 30 TO WS-DIM
               WHEN OTHER
                   MOVE 31 TO WS-DIM
               END-EVALUATE
               IF WS-D > WS-DIM
                   MOVE 0 TO WS-OK
               END-IF
           END-IF
           IF WS-OK = 0
               IF WS-FORM = 1
                   MOVE "I" TO WS-K
                   MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               ELSE
                   MOVE "P" TO WS-K
               END-IF
               CALL 'RNFAIL' USING RN-CTX WS-K
           ELSE
               COMPUTE LK-DATE = WS-Y * 10000 + WS-M * 100 + WS-D
           END-IF
           GOBACK.
       END PROGRAM RNPDAT.

      *---------------------------------------------------------------
      * RNADAT  日付の引数を読む
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNADAT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-K                PIC X VALUE "P".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-IDX              PIC X.
       01  LK-DATE             PIC 9(8).
       PROCEDURE DIVISION USING RN-CTX LK-IDX LK-DATE.
       MAIN-PARA.
           MOVE 0 TO LK-DATE
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE LK-IDX TO WS-X
           IF WS-X > RN-NARGS OR RN-ALEN (WS-X) NOT = 10
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           CALL 'RNPDAT' USING RN-CTX RN-LINE (RN-AOFF (WS-X):10)
                               LK-DATE
           GOBACK.
       END PROGRAM RNADAT.

      *---------------------------------------------------------------
      * RNABOL  true / false を 1 / 0 にする
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNABOL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-K                PIC X VALUE "P".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-IDX              PIC X.
       01  LK-FLAG             PIC 9.
       PROCEDURE DIVISION USING RN-CTX LK-IDX LK-FLAG.
       MAIN-PARA.
           MOVE 0 TO LK-FLAG
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE LK-IDX TO WS-X
           IF WS-X > RN-NARGS
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           IF RN-ALEN (WS-X) = 4
              AND RN-LINE (RN-AOFF (WS-X):4) = "true"
               MOVE 1 TO LK-FLAG
           ELSE
               IF RN-ALEN (WS-X) NOT = 5
                  OR RN-LINE (RN-AOFF (WS-X):5) NOT = "false"
                   CALL 'RNFAIL' USING RN-CTX WS-K
               END-IF
           END-IF
           GOBACK.
       END PROGRAM RNABOL.

      *---------------------------------------------------------------
      * RNUESC  文字列の \t \n \\ をもどす（CP932 の 2 バイト目の
      *   0x5C は区切りに見ない）。LK-SRC の先頭 LK-SLEN バイトを
      *   LK-DST に入れ、長さを LK-DLEN に返す。LK-MODE=T なら
      *   表のセルとして \; \| もどす
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNUESC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                PIC 9(6).
       01  WS-C                PIC X.
       01  WS-N                PIC X.
       LINKAGE SECTION.
       01  LK-SRC              PIC X(131072).
       01  LK-SLEN             PIC 9(6).
       01  LK-DST              PIC X(131072).
       01  LK-DLEN             PIC 9(6).
       01  LK-MODE             PIC X.
       PROCEDURE DIVISION USING LK-SRC LK-SLEN LK-DST LK-DLEN LK-MODE.
       MAIN-PARA.
           MOVE 0 TO LK-DLEN
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > LK-SLEN
               MOVE LK-SRC (WS-I:1) TO WS-C
               IF (WS-C >= X"81" AND WS-C <= X"9F")
                  OR (WS-C >= X"E0" AND WS-C <= X"FC")
                   ADD 1 TO LK-DLEN
                   MOVE WS-C TO LK-DST (LK-DLEN:1)
                   ADD 1 TO WS-I
                   IF WS-I <= LK-SLEN
                       ADD 1 TO LK-DLEN
                       MOVE LK-SRC (WS-I:1) TO LK-DST (LK-DLEN:1)
                       ADD 1 TO WS-I
                   END-IF
               ELSE
                   IF WS-C = "\" AND WS-I < LK-SLEN
                       MOVE LK-SRC (WS-I + 1:1) TO WS-N
                       EVALUATE TRUE
                       WHEN WS-N = "t"
                           ADD 1 TO LK-DLEN
                           MOVE X"09" TO LK-DST (LK-DLEN:1)
                           ADD 2 TO WS-I
                       WHEN WS-N = "n"
                           ADD 1 TO LK-DLEN
                           MOVE X"0A" TO LK-DST (LK-DLEN:1)
                           ADD 2 TO WS-I
                       WHEN WS-N = "\"
                           ADD 1 TO LK-DLEN
                           MOVE "\" TO LK-DST (LK-DLEN:1)
                           ADD 2 TO WS-I
                       WHEN LK-MODE = "T" AND (WS-N = ";" OR WS-N = "|")
                           ADD 1 TO LK-DLEN
                           MOVE WS-N TO LK-DST (LK-DLEN:1)
                           ADD 2 TO WS-I
                       WHEN OTHER
                           ADD 1 TO LK-DLEN
                           MOVE WS-C TO LK-DST (LK-DLEN:1)
                           ADD 1 TO WS-I
                       END-EVALUATE
                   ELSE
                       ADD 1 TO LK-DLEN
                       MOVE WS-C TO LK-DST (LK-DLEN:1)
                       ADD 1 TO WS-I
                   END-IF
               END-IF
           END-PERFORM
           GOBACK.
       END PROGRAM RNUESC.

      *---------------------------------------------------------------
      * RNASTR  文字列の引数を LK-BUF（X(n)）に読む。長さは LK-LEN。
      *   LK-MAX は LK-BUF の大きさ（4 桁。"4096" など）。入りきらな
      *   ければ !UNSUPPORTED。LK-BUF は空白で埋める。
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNASTR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-MAX              PIC 9(4).
       01  WS-K                PIC X.
       01  WS-TMP              PIC X(131072).
       01  WS-TL               PIC 9(6).
       01  WS-M                PIC X VALUE "S".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-IDX              PIC X.
       01  LK-BUF              PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-MAX              PIC X(4).
       PROCEDURE DIVISION USING RN-CTX LK-IDX LK-BUF LK-LEN LK-MAX.
       MAIN-PARA.
           MOVE 0 TO LK-LEN
           MOVE LK-MAX TO WS-MAX
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE SPACES TO LK-BUF (1:WS-MAX)
           MOVE LK-IDX TO WS-X
           IF WS-X > RN-NARGS
               MOVE "P" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           IF RN-ALEN (WS-X) = 0
               GOBACK
           END-IF
           CALL 'RNUESC' USING RN-LINE (RN-AOFF (WS-X):RN-ALEN (WS-X))
                               RN-ALEN (WS-X) WS-TMP WS-TL WS-M
           IF WS-TL > WS-MAX
               MOVE "U" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           IF WS-TL > 0
               MOVE WS-TMP (1:WS-TL) TO LK-BUF (1:WS-TL)
           END-IF
           MOVE WS-TL TO LK-LEN
           GOBACK.
       END PROGRAM RNASTR.

      *---------------------------------------------------------------
      * RNPUT  RN-OUT の後ろにバイト列を足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNPUT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-K                PIC X VALUE "U".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-BUF              PIC X(131072).
       01  LK-LEN              PIC S9(9).
       PROCEDURE DIVISION USING RN-CTX LK-BUF LK-LEN.
       MAIN-PARA.
           IF RN-RES NOT = 0 OR LK-LEN <= 0
               GOBACK
           END-IF
           IF RN-OLEN + LK-LEN > 131072
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           MOVE LK-BUF (1:LK-LEN) TO RN-OUT (RN-OLEN + 1:LK-LEN)
           ADD LK-LEN TO RN-OLEN
           GOBACK.
       END PROGRAM RNPUT.

      *---------------------------------------------------------------
      * RNOINT  整数を足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOINT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ED               PIC -(18)9.
       01  WS-T                PIC X(24).
       01  WS-P                PIC 99.
       01  WS-L                PIC S9(9).
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-VAL              PIC S9(18).
       PROCEDURE DIVISION USING RN-CTX LK-VAL.
       MAIN-PARA.
           MOVE LK-VAL TO WS-ED
           MOVE WS-ED TO WS-T
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-T (WS-P:1) NOT = SPACE
               ADD 1 TO WS-P
           END-PERFORM
           COMPUTE WS-L = 20 - WS-P
           CALL 'RNPUT' USING RN-CTX WS-T (WS-P:WS-L) WS-L
           GOBACK.
       END PROGRAM RNOINT.

      *---------------------------------------------------------------
      * RNOIN19  19 桁の整数（S9(19)）を足す（64 ビットの最大 9.2e18 まで）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOIN19.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ED               PIC -(19)9.
       01  WS-T                PIC X(24).
       01  WS-P                PIC 99.
       01  WS-L                PIC S9(9).
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-VAL              PIC S9(19).
       PROCEDURE DIVISION USING RN-CTX LK-VAL.
       MAIN-PARA.
           MOVE LK-VAL TO WS-ED
           MOVE WS-ED TO WS-T
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-T (WS-P:1) NOT = SPACE
               ADD 1 TO WS-P
           END-PERFORM
           COMPUTE WS-L = 21 - WS-P
           CALL 'RNPUT' USING RN-CTX WS-T (WS-P:WS-L) WS-L
           GOBACK.
       END PROGRAM RNOIN19.

      *---------------------------------------------------------------
      * RNODAT  日付 9(8) を YYYY-MM-DD で足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNODAT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-Y                PIC 9(4).
       01  WS-MD               PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-T                PIC X(10).
       01  WS-L                PIC S9(9) VALUE 10.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-DATE             PIC 9(8).
       PROCEDURE DIVISION USING RN-CTX LK-DATE.
       MAIN-PARA.
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
           STRING WS-Y "-" WS-M "-" WS-D DELIMITED BY SIZE INTO WS-T
           CALL 'RNPUT' USING RN-CTX WS-T WS-L
           GOBACK.
       END PROGRAM RNODAT.

      *---------------------------------------------------------------
      * RNOBOL  true / false を足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOBOL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-T                PIC X(5).
       01  WS-L                PIC S9(9).
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-FLAG             PIC 9.
       PROCEDURE DIVISION USING RN-CTX LK-FLAG.
       MAIN-PARA.
           IF LK-FLAG = 1
               MOVE "true" TO WS-T
               MOVE 4 TO WS-L
           ELSE
               MOVE "false" TO WS-T
               MOVE 5 TO WS-L
           END-IF
           CALL 'RNPUT' USING RN-CTX WS-T WS-L
           GOBACK.
       END PROGRAM RNOBOL.

      *---------------------------------------------------------------
      * RNONUL  !NULL を足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNONUL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-T                PIC X(5) VALUE "!NULL".
       01  WS-L                PIC S9(9) VALUE 5.
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           CALL 'RNPUT' USING RN-CTX WS-T WS-L
           GOBACK.
       END PROGRAM RNONUL.

      *---------------------------------------------------------------
      * RNOESC  文字列を書き換えて足す（LK-MODE: S=string 型
      *   \ タブ 改行 / T=表のセル \ ; | タブ 改行）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOESC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                PIC 9(9).
       01  WS-C                PIC X.
       01  WS-T                PIC X(2).
       01  WS-L                PIC S9(9).
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-BUF              PIC X(131072).
       01  LK-LEN              PIC S9(9).
       01  LK-MODE             PIC X.
       PROCEDURE DIVISION USING RN-CTX LK-BUF LK-LEN LK-MODE.
       MAIN-PARA.
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > LK-LEN
               MOVE LK-BUF (WS-I:1) TO WS-C
               IF (WS-C >= X"81" AND WS-C <= X"9F")
                  OR (WS-C >= X"E0" AND WS-C <= X"FC")
                   MOVE 1 TO WS-L
                   IF WS-I < LK-LEN
                       MOVE 2 TO WS-L
                   END-IF
                   CALL 'RNPUT' USING RN-CTX LK-BUF (WS-I:WS-L) WS-L
                   ADD WS-L TO WS-I
               ELSE
                   MOVE 2 TO WS-L
                   EVALUATE TRUE
                   WHEN WS-C = "\"
                       MOVE "\\" TO WS-T
                   WHEN WS-C = X"09"
                       MOVE "\t" TO WS-T
                   WHEN WS-C = X"0A"
                       MOVE "\n" TO WS-T
                   WHEN LK-MODE = "T" AND WS-C = ";"
                       MOVE "\;" TO WS-T
                   WHEN LK-MODE = "T" AND WS-C = "|"
                       MOVE "\|" TO WS-T
                   WHEN OTHER
                       MOVE WS-C TO WS-T (1:1)
                       MOVE 1 TO WS-L
                   END-EVALUATE
                   CALL 'RNPUT' USING RN-CTX WS-T WS-L
                   ADD 1 TO WS-I
               END-IF
           END-PERFORM
           GOBACK.
       END PROGRAM RNOESC.

      *---------------------------------------------------------------
      * RNOSTR  string 型の値を足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOSTR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-M                PIC X VALUE "S".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-BUF              PIC X(131072).
       01  LK-LEN              PIC S9(9).
       PROCEDURE DIVISION USING RN-CTX LK-BUF LK-LEN.
       MAIN-PARA.
           CALL 'RNOESC' USING RN-CTX LK-BUF LK-LEN WS-M
           GOBACK.
       END PROGRAM RNOSTR.

      *---------------------------------------------------------------
      * RNOCEL  表のセルを足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOCEL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-M                PIC X VALUE "T".
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-BUF              PIC X(131072).
       01  LK-LEN              PIC S9(9).
       PROCEDURE DIVISION USING RN-CTX LK-BUF LK-LEN.
       MAIN-PARA.
           CALL 'RNOESC' USING RN-CTX LK-BUF LK-LEN WS-M
           GOBACK.
       END PROGRAM RNOCEL.

      *---------------------------------------------------------------
      * RNOHEX  バイト列を 16 進（小文字）で足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNOHEX.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                PIC 9(9).
       01  WS-B                PIC 9(4).
       01  WS-H                PIC 9(4).
       01  WS-LO               PIC 9(4).
       01  WS-DIG              PIC X(16) VALUE "0123456789abcdef".
       01  WS-T                PIC X(2).
       01  WS-L                PIC S9(9) VALUE 2.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-BUF              PIC X(131072).
       01  LK-LEN              PIC S9(9).
       PROCEDURE DIVISION USING RN-CTX LK-BUF LK-LEN.
       MAIN-PARA.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-LEN
               COMPUTE WS-B = FUNCTION ORD (LK-BUF (WS-I:1)) - 1
               DIVIDE WS-B BY 16 GIVING WS-H REMAINDER WS-LO
               MOVE WS-DIG (WS-H + 1:1) TO WS-T (1:1)
               MOVE WS-DIG (WS-LO + 1:1) TO WS-T (2:1)
               CALL 'RNPUT' USING RN-CTX WS-T WS-L
           END-PERFORM
           GOBACK.
       END PROGRAM RNOHEX.

      *---------------------------------------------------------------
      * RNORC  サブプログラムの rc を実行役のエラーにする
      *   LK-MODE=S: -1 !RANGE / -2 !INVALID / -4 !PARSE
      *   LK-MODE=I: 負の値はすべて !INVALID（-3 だけ !INTERNAL）
      *   rc が 0 なら何もしない
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNORC.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-K                PIC X.
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-RC               PIC S9(4).
       01  LK-MODE             PIC X.
       PROCEDURE DIVISION USING RN-CTX LK-RC LK-MODE.
       MAIN-PARA.
           IF LK-RC = 0
               GOBACK
           END-IF
           IF LK-MODE = "I"
               IF LK-RC < 0 AND LK-RC NOT = -3
                   MOVE "I" TO WS-K
               ELSE
                   MOVE "X" TO WS-K
               END-IF
           ELSE
               EVALUATE LK-RC
               WHEN -1 MOVE "R" TO WS-K
               WHEN -2 MOVE "I" TO WS-K
               WHEN -4 MOVE "S" TO WS-K
               WHEN OTHER MOVE "X" TO WS-K
               END-EVALUATE
           END-IF
           CALL 'RNFAIL' USING RN-CTX WS-K
           GOBACK.
       END PROGRAM RNORC.

      *---------------------------------------------------------------
      * RNLID  関数の一覧（!list）に id と「|」を足す
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNLID.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-N                PIC S9(9).
       01  WS-T                PIC X(65).
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-ID               PIC X(64).
       PROCEDURE DIVISION USING RN-CTX LK-ID.
       MAIN-PARA.
           MOVE 64 TO WS-N
           PERFORM UNTIL WS-N = 0 OR LK-ID (WS-N:1) NOT = SPACE
               SUBTRACT 1 FROM WS-N
           END-PERFORM
           IF WS-N > 0
               MOVE LK-ID (1:WS-N) TO WS-T (1:WS-N)
               ADD 1 TO WS-N
               MOVE "|" TO WS-T (WS-N:1)
               CALL 'RNPUT' USING RN-CTX WS-T WS-N
           END-IF
           GOBACK.
       END PROGRAM RNLID.

      *---------------------------------------------------------------
      * RNTROW  表の引数（行は ; 列は |）の次の 1 行を読む
      *   LK-POS  次に読む位置（引数の先頭が 1。最初は 1 にして呼ぶ）
      *   LK-NC   その行のセルの数（16 を超えても数える）
      *   LK-CELLS 先頭の 16 セルに中身（\; \| \\ \t \n はもどす）と長さ
      *   LK-EOF  もう行が無ければ 1
      *   1 セルは 256 バイトまで（超えたら !UNSUPPORTED）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNTROW.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-BASE             PIC 9(6).
       01  WS-TOT              PIC 9(6).
       01  WS-I                PIC 9(6).
       01  WS-CS               PIC 9(6).
       01  WS-CL               PIC 9(6).
       01  WS-DONE             PIC 9.
       01  WS-C                PIC X.
       01  WS-K                PIC X VALUE "U".
       01  WS-M                PIC X VALUE "T".
       01  WS-DL               PIC 9(6).
       01  WS-TMP              PIC X(256).
       LINKAGE SECTION.
       COPY RNCTX.
       01  LK-IDX              PIC X.
       01  LK-POS              PIC S9(9).
       01  LK-NC               PIC 9(4).
       01  LK-CELLS.
           05  LK-CELL         OCCURS 16 TIMES.
               10  LK-CTXT     PIC X(256).
               10  LK-CLEN     PIC 9(3).
       01  LK-EOF              PIC 9.
       PROCEDURE DIVISION USING RN-CTX LK-IDX LK-POS LK-NC LK-CELLS
                                LK-EOF.
       MAIN-PARA.
           MOVE 0 TO LK-EOF
           MOVE 0 TO LK-NC
           MOVE LK-IDX TO WS-X
           IF RN-RES NOT = 0 OR WS-X > RN-NARGS
               MOVE 1 TO LK-EOF
               GOBACK
           END-IF
           MOVE RN-AOFF (WS-X) TO WS-BASE
           MOVE RN-ALEN (WS-X) TO WS-TOT
      *    引数が空なら行は無い。それ以外は、最後の ; のあとにも
      *    （空の）行が 1 つある（手本の parse_table と同じ）。
      *    最後の行を読み終えたら LK-POS は 引数の長さ + 2
           IF WS-TOT = 0 OR LK-POS > WS-TOT + 1
               MOVE 1 TO LK-EOF
               GOBACK
           END-IF
           MOVE LK-POS TO WS-I
           MOVE LK-POS TO WS-CS
           MOVE 0 TO WS-DONE
           PERFORM UNTIL WS-DONE = 1 OR RN-RES NOT = 0
               IF WS-I > WS-TOT
                   PERFORM CLOSE-CELL
                   COMPUTE LK-POS = WS-TOT + 2
                   MOVE 1 TO WS-DONE
               ELSE
                   MOVE RN-LINE (WS-BASE + WS-I - 1:1) TO WS-C
                   EVALUATE TRUE
                   WHEN (WS-C >= X"81" AND WS-C <= X"9F")
                        OR (WS-C >= X"E0" AND WS-C <= X"FC")
                       ADD 2 TO WS-I
                   WHEN WS-C = "\"
                       ADD 2 TO WS-I
                   WHEN WS-C = "|"
                       PERFORM CLOSE-CELL
                       ADD 1 TO WS-I
                       MOVE WS-I TO WS-CS
                   WHEN WS-C = ";"
                       PERFORM CLOSE-CELL
                       COMPUTE LK-POS = WS-I + 1
                       MOVE 1 TO WS-DONE
                   WHEN OTHER
                       ADD 1 TO WS-I
                   END-EVALUATE
               END-IF
           END-PERFORM
           GOBACK.

      *    [WS-CS, WS-I) をセルにする
       CLOSE-CELL.
           ADD 1 TO LK-NC
           IF WS-I > WS-TOT + 1
               COMPUTE WS-CL = WS-TOT + 1 - WS-CS
           ELSE
               COMPUTE WS-CL = WS-I - WS-CS
           END-IF
           IF LK-NC <= 16
               IF WS-CL > 256
                   CALL 'RNFAIL' USING RN-CTX WS-K
               ELSE
                   MOVE SPACES TO LK-CTXT (LK-NC)
                   MOVE 0 TO LK-CLEN (LK-NC)
                   IF WS-CL > 0
                       CALL 'RNUESC' USING
                           RN-LINE (WS-BASE + WS-CS - 1:WS-CL) WS-CL
                           WS-TMP WS-DL WS-M
                       MOVE WS-TMP (1:WS-DL)
                           TO LK-CTXT (LK-NC) (1:WS-DL)
                       MOVE WS-DL TO LK-CLEN (LK-NC)
                   END-IF
               END-IF
           END-IF.
       END PROGRAM RNTROW.
