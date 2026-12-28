      *****************************************************************
      * UFZGNAME  口座名義を作る（法人の種類名を略語にして全銀カナに）
      *   CALL 'UFZGNAME' USING 入力 X(4096) 入力バイト数 S9(9) ext 9
      *                         出力 X(4096) 出力欄の大きさ S9(9)
      *                         出力バイト数 S9(9) 誤り位置 S9(9)
      *                         rc S9(4)
      *   入力は Shift_JIS(CP932)、出力は JIS X 0201 の 1 バイト文字。
      *   漢字の法人の種類名 64 語（株式会社・営業所・生命保険 など）を
      *   長いものを優先して探して略語にする。法人・営業所の略語は
      *   先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業の略語は
      *   かっこなし。略語に隣り合う空白と前後の空白は取り除く。
      *   同じ種類の略語が 2 回出たら rc -2（位置はその 2 回目の先頭）。
      *   残った漢字などは rc -2。規則は Java 版 Zengin.accountName。
      *   rc  0 正常 / -1 入力・出力欄の大きさが 0~4096 でない
      *       -2 使えない文字・種類の重複 / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-TEXT-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFZGNAME.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFTXTAB.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-START            PIC S9(9).
       01  WS-END              PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-BUF              PIC S9(9).
       01  WS-K                PIC S9(9).
       01  WS-J                PIC S9(9).
       01  WS-HIT              PIC S9(9).
       01  WS-LEN              PIC S9(9).
       01  WS-MATCH            PIC X.
       01  WS-AFTER            PIC X.
       01  WS-BEFORE           PIC X.
       01  WS-FROM             PIC S9(9).
       01  WS-TO               PIC S9(9).
       01  WS-USED-TBL.
           05  WS-USED         PIC X OCCURS 3 TIMES.
       01  WS-PC               PIC 9(5).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-EXT              PIC 9.
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-ERRPOS           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-EXT LK-OUT LK-SIZE
                                LK-OUTLEN LK-ERRPOS LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           MOVE -1 TO LK-ERRPOS
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES WS-N
                                LK-ERRPOS LK-RC
           IF LK-RC = 0
               PERFORM BUILD-NAME
           END-IF
           IF LK-RC NOT = 0
               MOVE 0 TO LK-OUTLEN
               IF LK-SIZE > 0
                   MOVE SPACES TO LK-OUT (1:LK-SIZE)
               END-IF
           END-IF
           GOBACK.

       BUILD-NAME.
           MOVE 1 TO WS-START
           COMPUTE WS-END = WS-N + 1
      *    前後の空白（半角・全角）を除く
           PERFORM UNTIL WS-START >= WS-END
                      OR (WS-CODE (WS-START) NOT = 32
                          AND WS-CODE (WS-START) NOT = 33088)
               ADD 1 TO WS-START
           END-PERFORM
           PERFORM UNTIL WS-END <= WS-START
                      OR (WS-CODE (WS-END - 1) NOT = 32
                          AND WS-CODE (WS-END - 1) NOT = 33088)
               SUBTRACT 1 FROM WS-END
           END-PERFORM
           MOVE "NNN" TO WS-USED-TBL
           MOVE WS-START TO WS-BUF
           MOVE "N" TO WS-AFTER
           MOVE WS-START TO WS-I
           PERFORM UNTIL WS-I >= WS-END OR LK-RC NOT = 0
               PERFORM FIND-ABBREV
               IF WS-HIT = 0
                   ADD 1 TO WS-I
               ELSE
                   PERFORM TAKE-ABBREV
               END-IF
           END-PERFORM
           IF LK-RC = 0
               MOVE "N" TO WS-BEFORE
               MOVE WS-BUF TO WS-FROM
               MOVE WS-END TO WS-TO
               PERFORM APPEND-TEXT
           END-IF.

      *    位置 WS-I に合う略語（長い名称が先）を探す。WS-HIT = 行番号/0
       FIND-ABBREV.
           MOVE 0 TO WS-HIT
           MOVE 1 TO WS-K
           PERFORM UNTIL WS-K > UF-AB-COUNT OR WS-HIT NOT = 0
               MOVE UF-AB-NLEN (WS-K) TO WS-LEN
               IF WS-I + WS-LEN <= WS-END
                   MOVE "Y" TO WS-MATCH
                   MOVE 1 TO WS-J
                   PERFORM UNTIL WS-J > WS-LEN OR WS-MATCH = "N"
                       IF WS-CODE (WS-I + WS-J - 1)
                          NOT = UF-AB-NAME (WS-K, WS-J)
                           MOVE "N" TO WS-MATCH
                       END-IF
                       ADD 1 TO WS-J
                   END-PERFORM
                   IF WS-MATCH = "Y"
                       MOVE WS-K TO WS-HIT
                   END-IF
               END-IF
               ADD 1 TO WS-K
           END-PERFORM.

      *    略語 WS-HIT を出力する。直前までの文字は先にカナにする
       TAKE-ABBREV.
           IF WS-USED (UF-AB-CAT (WS-HIT)) = "Y"
               COMPUTE LK-ERRPOS = WS-I - 1
               MOVE "HK-TEXT-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
           ELSE
               MOVE "Y" TO WS-USED (UF-AB-CAT (WS-HIT))
               MOVE "Y" TO WS-BEFORE
               MOVE WS-BUF TO WS-FROM
               MOVE WS-I TO WS-TO
               PERFORM APPEND-TEXT
           END-IF
           IF LK-RC = 0
               MOVE UF-AB-NLEN (WS-HIT) TO WS-LEN
               IF UF-AB-CAT (WS-HIT) = 3
                   PERFORM PUT-KANA
               ELSE
                   IF WS-I = WS-START
                       PERFORM PUT-KANA
                       MOVE 41 TO WS-PC
                       PERFORM PUT-ONE
                   ELSE
                       MOVE 40 TO WS-PC
                       PERFORM PUT-ONE
                       PERFORM PUT-KANA
                       IF WS-I + WS-LEN < WS-END
                           MOVE 41 TO WS-PC
                           PERFORM PUT-ONE
                       END-IF
                   END-IF
               END-IF
               ADD WS-LEN TO WS-I
               MOVE WS-I TO WS-BUF
               MOVE "Y" TO WS-AFTER
           END-IF.

       PUT-ONE.
           IF LK-RC = 0
               CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN WS-PC
                                    LK-RC
           END-IF.

      *    略語のカナ（バイト列）を出力欄へ
       PUT-KANA.
           MOVE 1 TO WS-J
           PERFORM UNTIL WS-J > UF-AB-KLEN (WS-HIT) OR LK-RC NOT = 0
               COMPUTE WS-PC = FUNCTION ORD
                   (UF-AB-KANA (WS-HIT) (WS-J:1)) - 1
               PERFORM PUT-ONE
               ADD 1 TO WS-J
           END-PERFORM.

      *    コード表 [WS-FROM, WS-TO) を全銀カナにして足す。略語の後ろなら
      *    先頭の空白を、略語の前なら末尾の空白を落とす
       APPEND-TEXT.
           IF WS-AFTER = "Y"
               PERFORM UNTIL WS-FROM >= WS-TO
                          OR (WS-CODE (WS-FROM) NOT = 32
                              AND WS-CODE (WS-FROM) NOT = 33088)
                   ADD 1 TO WS-FROM
               END-PERFORM
           END-IF
           IF WS-BEFORE = "Y"
               PERFORM UNTIL WS-TO <= WS-FROM
                          OR (WS-CODE (WS-TO - 1) NOT = 32
                              AND WS-CODE (WS-TO - 1) NOT = 33088)
                   SUBTRACT 1 FROM WS-TO
               END-PERFORM
           END-IF
           CALL 'UFZGRNG' USING WS-CODES WS-FROM WS-TO LK-EXT
                                LK-OUT LK-SIZE LK-OUTLEN
                                LK-ERRPOS LK-RC.
