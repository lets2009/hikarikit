      *****************************************************************
      * UFWARPRS  和暦の文字列を読む
      *   CALL 'UFWARPRS' USING 文字列 X(128) 結果 9(8) 戻り S9(4)
      *   受け付ける形の例:
      *     令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
      *     R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1
      *     全角の数字・英字・記号（Ｒ１．５．１）、空白は無視。
      *     5080401（元号の番号 1~5 と年月日の 7 けた）
      *   元号の期間外は -2（INVALID）、読めない形は -4（PARSE）。
      *   文字列は UTF-8 前提（全角英数の半角化を 3 バイト列で行う）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -4 : HK-DATE-0006
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFWARPRS.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-SAVE-ERR         PIC X(16).
       COPY UFERA.
       01  WS-BUF              PIC X(160).
       01  WS-LEN              PIC 9(3).
       01  WS-I                PIC 9(3).
       01  WS-O                PIC 9(3).
       01  WS-P                PIC 9(3).
       01  WS-B1               PIC 9(3).
       01  WS-B2               PIC 9(3).
       01  WS-B3               PIC 9(3).
       01  WS-ASC              PIC 9(3).
       01  WS-CH               PIC X.
       01  WS-OK               PIC X.
       01  WS-ERA              PIC S9(4).
       01  WS-EY               PIC S9(5).
       01  WS-M                PIC S9(4).
       01  WS-D                PIC S9(4).
       01  WS-E                PIC 9.
       01  WS-LC               PIC X.
       01  WS-KIND             PIC X.
      *    漢字の字句（文字コードによらないよう長さを実行時に求める）
       01  WS-TK-GEN           PIC X(8).
       01  WS-TK-NEN           PIC X(8).
       01  WS-TK-TSUKI         PIC X(8).
       01  WS-TK-HI            PIC X(8).
       01  WS-L-GEN            PIC 9.
       01  WS-L-NEN            PIC 9.
       01  WS-L-TSUKI          PIC 9.
       01  WS-L-HI             PIC 9.
       01  WS-SHORT-V.
           05  FILLER          PIC X(8) VALUE "明".
           05  FILLER          PIC X(8) VALUE "大".
           05  FILLER          PIC X(8) VALUE "昭".
           05  FILLER          PIC X(8) VALUE "平".
           05  FILLER          PIC X(8) VALUE "令".
       01  WS-SHORT REDEFINES WS-SHORT-V.
           05  WS-SHORT-TBL    PIC X(8) OCCURS 5 TIMES.
       01  WS-TOK              PIC X(8).
       01  WS-TL               PIC 9.
       01  WS-MATCH            PIC X.
       01  WS-NUM              PIC 9(4).
       01  WS-ND               PIC 9(3).
       01  WS-DIG              PIC 9.
       01  WS-SEP1             PIC 9.
       01  WS-SEP2             PIC 9.
       01  WS-SEP              PIC 9.
       01  WS-CODE             PIC X(7).
       LINKAGE SECTION.
       01  LK-STR              PIC X(128).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-STR LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           MOVE UF-LAST-ERROR-CODE TO WS-SAVE-ERR
           MOVE "HK-DATE-0006" TO UF-LAST-ERROR-CODE
           MOVE -4 TO LK-RC
           MOVE "元" TO WS-TK-GEN
           MOVE "年" TO WS-TK-NEN
           MOVE "月" TO WS-TK-TSUKI
           MOVE "日" TO WS-TK-HI
           MOVE WS-TK-GEN TO WS-TOK
           PERFORM TOKEN-LEN
           MOVE WS-TL TO WS-L-GEN
           MOVE WS-TK-NEN TO WS-TOK
           PERFORM TOKEN-LEN
           MOVE WS-TL TO WS-L-NEN
           MOVE WS-TK-TSUKI TO WS-TOK
           PERFORM TOKEN-LEN
           MOVE WS-TL TO WS-L-TSUKI
           MOVE WS-TK-HI TO WS-TOK
           PERFORM TOKEN-LEN
           MOVE WS-TL TO WS-L-HI

           PERFORM NORMALIZE-INPUT
           IF WS-OK NOT = "Y"
               GOBACK
           END-IF
      *    元号の番号つきの 7 けたは英字の書き方（R08.04.01）に読み替える
           IF WS-LEN = 7 AND WS-BUF (1:7) IS NUMERIC
              AND WS-BUF (1:1) >= "1" AND WS-BUF (1:1) <= "5"
               MOVE WS-BUF (1:7) TO WS-CODE
               MOVE WS-CODE (1:1) TO WS-E
               MOVE SPACES TO WS-BUF
               STRING UF-ERA-LETTER (WS-E) WS-CODE (2:2) "."
                      WS-CODE (4:2) "." WS-CODE (6:2)
                      DELIMITED BY SIZE INTO WS-BUF
               MOVE 9 TO WS-LEN
           END-IF
           MOVE 1 TO WS-P

      *    元号（漢字 2 文字 → 漢字 1 文字 → 英字の順に試す）
           MOVE 0 TO WS-ERA
           PERFORM VARYING WS-E FROM 1 BY 1
                   UNTIL WS-E > 5 OR WS-ERA NOT = 0
               MOVE UF-ERA-NAME (WS-E) TO WS-TOK
               PERFORM STARTS-WITH
               IF WS-MATCH = "Y"
                   MOVE WS-E TO WS-ERA
                   ADD WS-TL TO WS-P
               END-IF
           END-PERFORM
           PERFORM VARYING WS-E FROM 1 BY 1
                   UNTIL WS-E > 5 OR WS-ERA NOT = 0
               MOVE WS-SHORT-TBL (WS-E) TO WS-TOK
               PERFORM STARTS-WITH
               IF WS-MATCH = "Y"
                   MOVE WS-E TO WS-ERA
                   ADD WS-TL TO WS-P
               END-IF
           END-PERFORM
           PERFORM VARYING WS-E FROM 1 BY 1
                   UNTIL WS-E > 5 OR WS-ERA NOT = 0
               MOVE FUNCTION LOWER-CASE (UF-ERA-LETTER (WS-E))
                   TO WS-LC
               IF WS-BUF (WS-P:1) = UF-ERA-LETTER (WS-E)
                  OR WS-BUF (WS-P:1) = WS-LC
                   MOVE WS-E TO WS-ERA
                   ADD 1 TO WS-P
               END-IF
           END-PERFORM
           IF WS-ERA = 0
               GOBACK
           END-IF

      *    年（数字 または 元）
           MOVE WS-TK-GEN TO WS-TOK
           PERFORM STARTS-WITH
           IF WS-MATCH = "Y"
               MOVE 1 TO WS-EY
               ADD WS-TL TO WS-P
           ELSE
               PERFORM READ-NUMBER
               IF WS-ND = 0
                   GOBACK
               END-IF
               MOVE WS-NUM TO WS-EY
           END-IF

           MOVE WS-TK-NEN TO WS-TOK
           PERFORM READ-SEPARATOR
           MOVE WS-SEP TO WS-SEP1
           IF WS-SEP1 = 0
               GOBACK
           END-IF
           PERFORM READ-NUMBER
           IF WS-ND = 0
               GOBACK
           END-IF
           MOVE WS-NUM TO WS-M

           MOVE WS-TK-TSUKI TO WS-TOK
           PERFORM READ-SEPARATOR
           MOVE WS-SEP TO WS-SEP2
      *    「年」と「.」の混在は不可
           IF WS-SEP2 = 0 OR WS-SEP1 NOT = WS-SEP2
               GOBACK
           END-IF
           PERFORM READ-NUMBER
           IF WS-ND = 0
               GOBACK
           END-IF
           MOVE WS-NUM TO WS-D

           IF WS-SEP1 = 1
               MOVE WS-TK-HI TO WS-TOK
               PERFORM STARTS-WITH
               IF WS-MATCH = "Y"
                   ADD WS-TL TO WS-P
               END-IF
           END-IF
           IF WS-P <= WS-LEN
               GOBACK
           END-IF

           CALL 'UFWARTOD' USING WS-ERA WS-EY WS-M WS-D LK-OUT LK-RC
           IF LK-RC = 0
               MOVE WS-SAVE-ERR TO UF-LAST-ERROR-CODE
           END-IF
           GOBACK.

      *    WS-TOK の長さ（後ろの空白を除く）→ WS-TL
       TOKEN-LEN.
           MOVE 8 TO WS-TL
           PERFORM UNTIL WS-TL = 1 OR WS-TOK (WS-TL:1) NOT = SPACE
               SUBTRACT 1 FROM WS-TL
           END-PERFORM.

      *    WS-BUF の WS-P 以降が WS-TOK で始まるか → WS-MATCH
       STARTS-WITH.
           PERFORM TOKEN-LEN
           MOVE "N" TO WS-MATCH
           IF WS-P + WS-TL - 1 <= WS-LEN
               IF WS-BUF (WS-P:WS-TL) = WS-TOK (1:WS-TL)
                   MOVE "Y" TO WS-MATCH
               END-IF
           END-IF.

      *    数字列を読む（最大 4 桁）→ WS-NUM、桁数 WS-ND（0 は失敗）
       READ-NUMBER.
           MOVE 0 TO WS-NUM
           MOVE 0 TO WS-ND
           PERFORM UNTIL WS-P > WS-LEN
                      OR WS-BUF (WS-P:1) NOT NUMERIC
               IF WS-ND < 4
                   MOVE WS-BUF (WS-P:1) TO WS-DIG
                   COMPUTE WS-NUM = WS-NUM * 10 + WS-DIG
               END-IF
               ADD 1 TO WS-ND
               ADD 1 TO WS-P
           END-PERFORM
      *    5 桁以上は読めない形として失敗にする
           IF WS-ND > 4
               MOVE 0 TO WS-ND
           END-IF.

      *    区切り（WS-TOK の漢字 または . / -）→ WS-SEP
      *    1=漢字 2=記号 0=なし
       READ-SEPARATOR.
           MOVE 0 TO WS-SEP
           PERFORM STARTS-WITH
           IF WS-MATCH = "Y"
               MOVE 1 TO WS-SEP
               ADD WS-TL TO WS-P
           ELSE
               IF WS-P <= WS-LEN
                   IF WS-BUF (WS-P:1) = "." OR "/" OR "-"
                       MOVE 2 TO WS-SEP
                       ADD 1 TO WS-P
                   END-IF
               END-IF
           END-IF.

      *    全角の英数字・記号を半角に、空白を取り除く（UTF-8 前提）
      *    漢字はそのまま残す。結果は WS-BUF・WS-LEN、成功なら WS-OK=Y
       NORMALIZE-INPUT.
           MOVE SPACES TO WS-BUF
           MOVE 0 TO WS-O
           MOVE "Y" TO WS-OK
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > 128 OR WS-OK NOT = "Y"
               MOVE LK-STR (WS-I:1) TO WS-CH
               COMPUTE WS-B1 = FUNCTION ORD (WS-CH) - 1
               EVALUATE TRUE
               WHEN WS-B1 = 0
                   MOVE 129 TO WS-I
               WHEN WS-B1 = 32 OR WS-B1 = 9 OR WS-B1 = 13
                    OR WS-B1 = 10
                   ADD 1 TO WS-I
               WHEN OTHER
                   PERFORM CLASSIFY-CHAR
                   EVALUATE WS-KIND
                   WHEN "S"
                       ADD 3 TO WS-I
                   WHEN "F"
                       PERFORM PUT-ASCII
                       ADD 3 TO WS-I
                   WHEN OTHER
                       MOVE WS-B1 TO WS-ASC
                       PERFORM PUT-ASCII
                       ADD 1 TO WS-I
                   END-EVALUATE
               END-EVALUATE
           END-PERFORM
           MOVE WS-O TO WS-LEN.

      *    WS-I の位置の文字の種類 → WS-KIND
      *      S=全角空白(E3 80 80) F=全角 ASCII(EF BC/BD xx)
      *      C=そのままコピー。F のときは半角の値を WS-ASC に入れる。
       CLASSIFY-CHAR.
           MOVE "C" TO WS-KIND
           IF WS-I + 2 <= 128 AND (WS-B1 = 227 OR WS-B1 = 239)
               COMPUTE WS-B2 = FUNCTION ORD (LK-STR (WS-I + 1:1)) - 1
               COMPUTE WS-B3 = FUNCTION ORD (LK-STR (WS-I + 2:1)) - 1
               IF WS-B1 = 227 AND WS-B2 = 128 AND WS-B3 = 128
                   MOVE "S" TO WS-KIND
               END-IF
               IF WS-B1 = 239 AND WS-B2 = 188
                  AND WS-B3 >= 129 AND WS-B3 <= 191
                   COMPUTE WS-ASC = WS-B3 - 96
                   MOVE "F" TO WS-KIND
               END-IF
               IF WS-B1 = 239 AND WS-B2 = 189
                  AND WS-B3 >= 128 AND WS-B3 <= 158
                   COMPUTE WS-ASC = WS-B3 - 32
                   MOVE "F" TO WS-KIND
               END-IF
           END-IF.

      *    半角の値 WS-ASC の 1 バイトを WS-BUF に足す
      *    （バッファが足りなければ失敗）
       PUT-ASCII.
           IF WS-O + 1 >= 128
               MOVE "N" TO WS-OK
           ELSE
               ADD 1 TO WS-O
               MOVE FUNCTION CHAR (WS-ASC + 1) TO WS-BUF (WS-O:1)
           END-IF.
