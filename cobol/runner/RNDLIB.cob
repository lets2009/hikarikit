      *****************************************************************
      * RNDLIB  日付の拡充（dates_calc・dates_text・dates_calendar・
      *         koyomi）の実行役の共通の部品
      *   RNDARG  引数を読んで UF-DCP に入れる
      *   RNDOUT  UF-DCP の結果（またはエラー）を戻り値に書く
      *           （各モジュールの RNDCAL・RNDTXT・RNDKCL・RNKYOM が
      *           関数の表を持ち、RNDARG → サブプログラム → RNDOUT の
      *           順に呼ぶ。サブプログラムを呼ぶのはモジュール側なので、
      *           モジュールが無くてもここは単体でリンクできる）
      *   RNADTX  日付の引数（形が違えば !PROTOCOL、存在しない日は
      *           !INVALID。日付モジュールの RNADAT とは後者が違う）
      *****************************************************************

      *---------------------------------------------------------------
      * RNADTX  日付の引数を読む（0001-01-01~9999-12-31）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNADTX.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-X                PIC 9.
       01  WS-K                PIC X.
       01  WS-I                PIC 99.
       01  WS-OK               PIC 9.
       01  WS-Y                PIC 9(4).
       01  WS-M                PIC 99.
       01  WS-D                PIC 99.
       01  WS-ORD              PIC S9(9).
       01  WS-RC               PIC S9(4).
       COPY UFERRCD.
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
           MOVE "P" TO WS-K
           IF WS-X > RN-NARGS OR RN-ALEN (WS-X) NOT = 10
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           MOVE 1 TO WS-OK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10
               IF WS-I = 5 OR WS-I = 8
                   IF RN-LINE (RN-AOFF (WS-X) + WS-I - 1:1) NOT = "-"
                       MOVE 0 TO WS-OK
                   END-IF
               ELSE
                   IF RN-LINE (RN-AOFF (WS-X) + WS-I - 1:1) < "0"
                      OR RN-LINE (RN-AOFF (WS-X) + WS-I - 1:1) > "9"
                       MOVE 0 TO WS-OK
                   END-IF
               END-IF
           END-PERFORM
           IF WS-OK = 0
               CALL 'RNFAIL' USING RN-CTX WS-K
               GOBACK
           END-IF
           MOVE RN-LINE (RN-AOFF (WS-X):4) TO WS-Y
           MOVE RN-LINE (RN-AOFF (WS-X) + 5:2) TO WS-M
           MOVE RN-LINE (RN-AOFF (WS-X) + 8:2) TO WS-D
           COMPUTE LK-DATE = WS-Y * 10000 + WS-M * 100 + WS-D
           CALL 'UFDCORD' USING LK-DATE WS-ORD WS-RC
           IF WS-RC NOT = 0
               MOVE "I" TO WS-K
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               CALL 'RNFAIL' USING RN-CTX WS-K
           END-IF
           GOBACK.
       END PROGRAM RNADTX.

      *---------------------------------------------------------------
      * RNDARG  引数を読む。LK-SPEC は引数の並び
      *   d 日付 i 整数 e 列挙 b 真偽 s 文字 h 営業時間の文字
      *   c カレンダーの定義
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNDARG.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ARGC             PIC XX.
       01  WS-NSPEC            PIC 9.
       01  WS-K                PIC 99.
       01  WS-IDX              PIC 9.
       01  WS-IDXC REDEFINES WS-IDX PIC X.
       01  WS-NI               PIC 9.
       01  WS-ND               PIC 9.
       01  WS-NS               PIC 9.
       01  WS-V                PIC S9(18).
       01  WS-FLAG             PIC 9.
       01  WS-SPECI            PIC X(3) VALUE "S10".
       01  WS-BUF              PIC X(4096).
       01  WS-BLEN             PIC S9(9).
       01  WS-MAX1024          PIC X(4) VALUE "1024".
       01  WS-MAX256           PIC X(4) VALUE "0256".
       01  WS-MAX4096          PIC X(4) VALUE "4096".
       LINKAGE SECTION.
       COPY RNCTX.
       COPY UFDCPRM.
       01  LK-SPEC             PIC X(8).
       PROCEDURE DIVISION USING RN-CTX UF-DCP LK-SPEC.
       MAIN-PARA.
           MOVE 0 TO WS-NSPEC
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > 8 OR LK-SPEC (WS-K:1) = SPACE
               ADD 1 TO WS-NSPEC
           END-PERFORM
           MOVE WS-NSPEC TO WS-ARGC (1:1)
           MOVE "0" TO WS-ARGC (2:1)
           CALL 'RNARGC' USING RN-CTX WS-ARGC
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           MOVE 0 TO WS-NI
           MOVE 0 TO WS-ND
           MOVE 0 TO WS-NS
           MOVE SPACES TO DCP-S1
           MOVE SPACES TO DCP-S2
           MOVE SPACES TO DCP-S3
           MOVE SPACES TO DCP-CAL
           MOVE 0 TO DCP-S1L DCP-S2L DCP-S3L DCP-CALL
           MOVE 0 TO DCP-RC DCP-WSET DCP-WLEN
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-NSPEC
               MOVE WS-K TO WS-IDX
               EVALUATE LK-SPEC (WS-K:1)
               WHEN "i"
               WHEN "e"
                   CALL 'RNAINT' USING RN-CTX WS-IDXC WS-V WS-SPECI
                   ADD 1 TO WS-NI
                   MOVE WS-V TO DCP-I (WS-NI)
               WHEN "b"
                   CALL 'RNABOL' USING RN-CTX WS-IDXC WS-FLAG
                   ADD 1 TO WS-NI
                   MOVE WS-FLAG TO DCP-I (WS-NI)
               WHEN "d"
                   ADD 1 TO WS-ND
                   CALL 'RNADTX' USING RN-CTX WS-IDXC DCP-D (WS-ND)
               WHEN "s"
                   ADD 1 TO WS-NS
                   CALL 'RNASTR' USING RN-CTX WS-IDXC WS-BUF WS-BLEN
                                       WS-MAX1024
                   IF RN-RES = 0
                       IF WS-NS = 1
                           MOVE WS-BUF (1:1024) TO DCP-S1
                           MOVE WS-BLEN TO DCP-S1L
                       ELSE
                           MOVE WS-BUF (1:1024) TO DCP-S2
                           MOVE WS-BLEN TO DCP-S2L
                       END-IF
                   END-IF
               WHEN "h"
                   CALL 'RNASTR' USING RN-CTX WS-IDXC WS-BUF WS-BLEN
                                       WS-MAX256
                   IF RN-RES = 0
                       MOVE WS-BUF (1:256) TO DCP-S3
                       MOVE WS-BLEN TO DCP-S3L
                   END-IF
               WHEN "c"
                   CALL 'RNASTR' USING RN-CTX WS-IDXC WS-BUF WS-BLEN
                                       WS-MAX4096
                   IF RN-RES = 0
                       MOVE WS-BUF TO DCP-CAL
                       MOVE WS-BLEN TO DCP-CALL
                   END-IF
               END-EVALUATE
           END-PERFORM
           GOBACK.
       END PROGRAM RNDARG.

      *---------------------------------------------------------------
      * RNDOUT  結果を書く。LK-KIND は戻り値
      *   I 整数 B 真偽 D 日付 S 文字 N 文字か !NULL L 日付の一覧
      *   M 文字の一覧 Y 整数の並び T 表（2 字目が数）
      *---------------------------------------------------------------
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNDOUT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CODE             PIC X(4300).
       01  WS-LEN              PIC S9(9).
       01  WS-L2               PIC S9(9).
       01  WS-R                PIC 9(5).
       01  WS-C                PIC 9.
       01  WS-CELL             PIC X(60).
       01  WS-CL               PIC S9(9).
       01  WS-SEP              PIC X.
       01  WS-MODE-S           PIC X VALUE "S".
       01  WS-NC               PIC 9.
       01  WS-KIND-U           PIC X VALUE "U".
       LINKAGE SECTION.
       COPY RNCTX.
       COPY UFDCPRM.
       01  LK-KIND             PIC XX.
       PROCEDURE DIVISION USING RN-CTX UF-DCP LK-KIND.
       MAIN-PARA.
           IF RN-RES NOT = 0
               GOBACK
           END-IF
           IF DCP-RC NOT = 0
               PERFORM FAIL-RC
               GOBACK
           END-IF
           EVALUATE LK-KIND (1:1)
           WHEN "I"
               CALL 'RNOINT' USING RN-CTX DCP-RI (1)
           WHEN "B"
               CALL 'RNOBOL' USING RN-CTX DCP-RF
           WHEN "D"
               CALL 'RNODAT' USING RN-CTX DCP-RD
           WHEN "S"
               MOVE DCP-RSL TO WS-LEN
               CALL 'RNOSTR' USING RN-CTX DCP-RS WS-LEN
           WHEN "N"
               IF DCP-RF = 1
                   MOVE DCP-RSL TO WS-LEN
                   CALL 'RNOSTR' USING RN-CTX DCP-RS WS-LEN
               ELSE
                   CALL 'RNONUL' USING RN-CTX
               END-IF
           WHEN "L"
               PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > DCP-RN
                   IF WS-R > 1
                       MOVE 1 TO WS-L2
                       MOVE "|" TO WS-SEP
                       CALL 'RNPUT' USING RN-CTX WS-SEP WS-L2
                   END-IF
                   CALL 'RNODAT' USING RN-CTX DCP-LD (WS-R)
               END-PERFORM
           WHEN "M"
               PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > DCP-RN
                   IF WS-R > 1
                       MOVE 1 TO WS-L2
                       MOVE "|" TO WS-SEP
                       CALL 'RNPUT' USING RN-CTX WS-SEP WS-L2
                   END-IF
                   MOVE DCP-C1 (WS-R) TO WS-CELL
                   PERFORM PUT-CELL
               END-PERFORM
           WHEN "Y"
               MOVE LK-KIND (2:1) TO WS-NC
               PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > WS-NC
                   IF WS-C > 1
                       MOVE 1 TO WS-L2
                       MOVE "|" TO WS-SEP
                       CALL 'RNPUT' USING RN-CTX WS-SEP WS-L2
                   END-IF
                   CALL 'RNOINT' USING RN-CTX DCP-RI (WS-C)
               END-PERFORM
           WHEN "T"
               MOVE LK-KIND (2:1) TO WS-NC
               PERFORM VARYING WS-R FROM 1 BY 1 UNTIL WS-R > DCP-RN
                   IF WS-R > 1
                       MOVE 1 TO WS-L2
                       MOVE ";" TO WS-SEP
                       CALL 'RNPUT' USING RN-CTX WS-SEP WS-L2
                   END-IF
                   PERFORM VARYING WS-C FROM 1 BY 1 UNTIL WS-C > WS-NC
                       IF WS-C > 1
                           MOVE 1 TO WS-L2
                           MOVE "|" TO WS-SEP
                           CALL 'RNPUT' USING RN-CTX WS-SEP WS-L2
                       END-IF
                       EVALUATE WS-C
                       WHEN 1
                           MOVE DCP-C1 (WS-R) TO WS-CELL
                       WHEN 2
                           MOVE DCP-C2 (WS-R) TO WS-CELL
                       WHEN 3
                           MOVE DCP-C3 (WS-R) TO WS-CELL
                       WHEN OTHER
                           MOVE DCP-C4 (WS-R) TO WS-CELL
                       END-EVALUATE
                       PERFORM PUT-CELL
                   END-PERFORM
               END-PERFORM
           END-EVALUATE
           GOBACK.

      *    WS-CELL の末尾の空白を除いて、表のセルとして足す
       PUT-CELL.
           MOVE 60 TO WS-CL
           PERFORM UNTIL WS-CL = 0 OR WS-CELL (WS-CL:1) NOT = SPACE
               SUBTRACT 1 FROM WS-CL
           END-PERFORM
           IF WS-CL > 0
               CALL 'RNOCEL' USING RN-CTX WS-CELL WS-CL
           END-IF.

      *    DCP-RC → 実行役のエラー（-2 で場所つきなら !INVALID@場所）
       FAIL-RC.
           IF DCP-RC = -2 AND DCP-WSET = 1
               MOVE SPACES TO WS-CODE
               STRING "!INVALID@" DELIMITED BY SIZE
                   INTO WS-CODE
               IF DCP-WLEN > 0
                   MOVE DCP-WHERE (1:DCP-WLEN) TO WS-CODE (10:DCP-WLEN)
               END-IF
               MOVE 1 TO RN-RES
               MOVE WS-CODE TO RN-ECODE
               MOVE "invalid calendar definition" TO RN-EMSG
           ELSE
               IF DCP-RC = -5
                   CALL 'RNFAIL' USING RN-CTX WS-KIND-U
               ELSE
                   CALL 'RNORC' USING RN-CTX DCP-RC WS-MODE-S
               END-IF
           END-IF.
       END PROGRAM RNDOUT.
