      *****************************************************************
      * UFPUBCD  公的なコード（地方公共団体・学校・保険者番号・
      *          都道府県）の検査と検査数字の計算
      *   CALL 'UFPUBCD' USING 種類 9 入力 X(4096) 桁数 S9(9)
      *                        結果 S9(4) 名前 X(16) rc S9(4)
      *   種類: 1=全国地方公共団体コード（6 桁）の検査
      *         2=同 検査数字の計算（入力は第 1~5 桁の 5 桁）
      *         3=学校コード（13 桁）の検査（資料どおりの計算だけ正）
      *         4=同 lenient（積の桁を足さない計算も正）
      *         5=学校コードの検査数字の計算（入力は先頭 12 桁。
      *           形は A~H＋数字 11 桁だけを見る）
      *         6=保険者番号（8 桁。国保は 6 桁）の検査
      *         7=保険者番号の検証番号の計算（7 桁。国保は 5 桁）
      *         8=都道府県コード（2 桁 01~47）から都道府県名
      *   結果: 種類 1・3・4・6 は 1=正しい / 0=正しくない
      *         種類 2・5・7 は検査数字 0~9  種類 8 は 1~47
      *   名前: 種類 8 のとき Shift_JIS の都道府県名（右を空白で
      *         埋める）。それ以外は空白。
      *   入力は半角数字・半角英大文字だけ（正規化は先に UFNUMNRM で）。
      *   rc  0 正常 / -1 種類か桁数の範囲が不正（桁数が 0~4096 でない）
      *       -2 入力が不正（種類 2・5・7・8 だけ。結果は 0。
      *          Java 版の例外・null に当たる）
      *   種類 1・3・4・6 は不正な入力でも rc 0 で結果 0。
      *   規則は Java 版 PublicCodes と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NUM-0003
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFPUBCD.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-PREF-DATA.
           05  FILLER          PIC X(8) VALUE X"966B8A4393B92020".
           05  FILLER          PIC X(8) VALUE X"90C290588CA72020".
           05  FILLER          PIC X(8) VALUE X"8AE28EE88CA72020".
           05  FILLER          PIC X(8) VALUE X"8B7B8FE98CA72020".
           05  FILLER          PIC X(8) VALUE X"8F4893638CA72020".
           05  FILLER          PIC X(8) VALUE X"8E528C608CA72020".
           05  FILLER          PIC X(8) VALUE X"959F93878CA72020".
           05  FILLER          PIC X(8) VALUE X"88EF8FE98CA72020".
           05  FILLER          PIC X(8) VALUE X"93C896D88CA72020".
           05  FILLER          PIC X(8) VALUE X"8C51946E8CA72020".
           05  FILLER          PIC X(8) VALUE X"8DE98BCA8CA72020".
           05  FILLER          PIC X(8) VALUE X"90E797748CA72020".
           05  FILLER          PIC X(8) VALUE X"938C8B9E93732020".
           05  FILLER          PIC X(8) VALUE X"905F93DE90EC8CA7".
           05  FILLER          PIC X(8) VALUE X"90568A838CA72020".
           05  FILLER          PIC X(8) VALUE X"95788E528CA72020".
           05  FILLER          PIC X(8) VALUE X"90CE90EC8CA72020".
           05  FILLER          PIC X(8) VALUE X"959F88E48CA72020".
           05  FILLER          PIC X(8) VALUE X"8E52979C8CA72020".
           05  FILLER          PIC X(8) VALUE X"92B796EC8CA72020".
           05  FILLER          PIC X(8) VALUE X"8AF2958C8CA72020".
           05  FILLER          PIC X(8) VALUE X"90C389AA8CA72020".
           05  FILLER          PIC X(8) VALUE X"88A4926D8CA72020".
           05  FILLER          PIC X(8) VALUE X"8E4F8F648CA72020".
           05  FILLER          PIC X(8) VALUE X"8EA089EA8CA72020".
           05  FILLER          PIC X(8) VALUE X"8B9E9373957B2020".
           05  FILLER          PIC X(8) VALUE X"91E58DE3957B2020".
           05  FILLER          PIC X(8) VALUE X"95BA8CC98CA72020".
           05  FILLER          PIC X(8) VALUE X"93DE97C78CA72020".
           05  FILLER          PIC X(8) VALUE X"986189CC8E528CA7".
           05  FILLER          PIC X(8) VALUE X"92B98EE68CA72020".
           05  FILLER          PIC X(8) VALUE X"93878DAA8CA72020".
           05  FILLER          PIC X(8) VALUE X"89AA8E528CA72020".
           05  FILLER          PIC X(8) VALUE X"8D4C93878CA72020".
           05  FILLER          PIC X(8) VALUE X"8E528CFB8CA72020".
           05  FILLER          PIC X(8) VALUE X"93BF93878CA72020".
           05  FILLER          PIC X(8) VALUE X"8D8190EC8CA72020".
           05  FILLER          PIC X(8) VALUE X"88A495518CA72020".
           05  FILLER          PIC X(8) VALUE X"8D82926D8CA72020".
           05  FILLER          PIC X(8) VALUE X"959F89AA8CA72020".
           05  FILLER          PIC X(8) VALUE X"8DB289EA8CA72020".
           05  FILLER          PIC X(8) VALUE X"92B78DE88CA72020".
           05  FILLER          PIC X(8) VALUE X"8C46967B8CA72020".
           05  FILLER          PIC X(8) VALUE X"91E595AA8CA72020".
           05  FILLER          PIC X(8) VALUE X"8B7B8DE88CA72020".
           05  FILLER          PIC X(8) VALUE X"8EAD8E9993878CA7".
           05  FILLER          PIC X(8) VALUE X"89AB93EA8CA72020".
       01  WS-PREF-TBL REDEFINES WS-PREF-DATA.
           05  WS-PREF         PIC X(8) OCCURS 47 TIMES.
       01  WS-KINDS            PIC X(26)
           VALUE "A1A2B1C1C2D1D2E1F1F2G1H1H2".
       01  WS-FROM             PIC S9(9).
       01  WS-CNT              PIC S9(9).
       01  WS-OKD              PIC X.
       01  WS-I                PIC S9(9).
       01  WS-J                PIC S9(9).
       01  WS-D                PIC S9(9).
       01  WS-SUM              PIC S9(9).
       01  WS-P                PIC S9(9).
       01  WS-Q                PIC S9(9).
       01  WS-R                PIC S9(9).
       01  WS-W                PIC S9(9).
       01  WS-N                PIC S9(9).
       01  WS-PNUM             PIC S9(9).
       01  WS-CD               PIC S9(9).
       01  WS-SPLIT            PIC X.
       01  WS-LENIENT          PIC X.
       01  WS-OK               PIC X.
       LINKAGE SECTION.
       01  LK-KIND             PIC 9.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-RES              PIC S9(4).
       01  LK-NAME             PIC X(16).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-KIND LK-IN LK-LEN LK-RES LK-NAME
                                LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RES
           MOVE SPACES TO LK-NAME
           MOVE 0 TO LK-RC
           IF LK-KIND < 1 OR LK-KIND > 8 OR LK-LEN < 0 OR LK-LEN > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           EVALUATE LK-KIND
           WHEN 1
               PERFORM LG-VALID
           WHEN 2
               PERFORM LG-DIGIT-CALL
           WHEN 3
               MOVE "N" TO WS-LENIENT
               PERFORM SCHOOL-VALID
           WHEN 4
               MOVE "Y" TO WS-LENIENT
               PERFORM SCHOOL-VALID
           WHEN 5
               PERFORM SCHOOL-DIGIT-CALL
           WHEN 6
               PERFORM INSURER-VALID
           WHEN 7
               PERFORM INSURER-DIGIT-CALL
           WHEN 8
               PERFORM PREF-CALL
           END-EVALUATE
           GOBACK.

      *    LK-IN (WS-FROM:WS-CNT) が全部半角数字か（WS-OKD）
       ALL-DIGITS.
           MOVE "Y" TO WS-OKD
           PERFORM VARYING WS-I FROM WS-FROM BY 1
                   UNTIL WS-I > WS-FROM + WS-CNT - 1
               IF LK-IN (WS-I:1) NOT NUMERIC
                   MOVE "N" TO WS-OKD
               END-IF
           END-PERFORM.

      *    LK-IN の先頭 2 桁（数字と分かっている）が 01~47 か（WS-OK）。
      *    番号は WS-PNUM
       PREF-NUM.
           COMPUTE WS-PNUM =
               (FUNCTION ORD (LK-IN (1:1)) - 49) * 10
             + FUNCTION ORD (LK-IN (2:1)) - 49
           IF WS-PNUM >= 1 AND WS-PNUM <= 47
               MOVE "Y" TO WS-OK
           ELSE
               MOVE "N" TO WS-OK
           END-IF.

      *    積 WS-P を和 WS-SUM に足す。WS-SPLIT = "Y" なら桁を足す
       ADD-PRODUCT.
           IF WS-SPLIT = "Y"
               DIVIDE WS-P BY 10 GIVING WS-Q REMAINDER WS-R
               COMPUTE WS-SUM = WS-SUM + WS-Q + WS-R
           ELSE
               COMPUTE WS-SUM = WS-SUM + WS-P
           END-IF.

      *---------------------------------------------------------------
      * 都道府県コード
      *---------------------------------------------------------------
       PREF-CALL.
           MOVE "N" TO WS-OK
           IF LK-LEN = 2
               MOVE 1 TO WS-FROM
               MOVE 2 TO WS-CNT
               PERFORM ALL-DIGITS
               IF WS-OKD = "Y"
                   PERFORM PREF-NUM
               END-IF
           END-IF
           IF WS-OK = "Y"
               MOVE WS-PNUM TO LK-RES
               MOVE WS-PREF (WS-PNUM) TO LK-NAME
           ELSE
               MOVE -2 TO LK-RC
           END-IF.

      *---------------------------------------------------------------
      * 全国地方公共団体コード
      *---------------------------------------------------------------
      *    LK-IN の先頭 5 桁（数字と分かっている）の検査数字を WS-CD に
       LG-DIGIT.
           MOVE 0 TO WS-SUM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               COMPUTE WS-D = FUNCTION ORD (LK-IN (WS-I:1)) - 49
               COMPUTE WS-SUM = WS-SUM + WS-D * (7 - WS-I)
           END-PERFORM
           COMPUTE WS-CD =
               FUNCTION MOD (11 - FUNCTION MOD (WS-SUM, 11), 10).

       LG-DIGIT-CALL.
           MOVE "N" TO WS-OKD
           IF LK-LEN = 5
               MOVE 1 TO WS-FROM
               MOVE 5 TO WS-CNT
               PERFORM ALL-DIGITS
           END-IF
           IF WS-OKD = "Y"
               PERFORM LG-DIGIT
               MOVE WS-CD TO LK-RES
           ELSE
               MOVE "HK-NUM-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
           END-IF.

       LG-VALID.
           MOVE "N" TO WS-OKD
           IF LK-LEN = 6
               MOVE 1 TO WS-FROM
               MOVE 6 TO WS-CNT
               PERFORM ALL-DIGITS
           END-IF
           IF WS-OKD = "Y"
               PERFORM PREF-NUM
               IF WS-OK = "Y"
                   PERFORM LG-DIGIT
                   IF WS-CD = FUNCTION ORD (LK-IN (6:1)) - 49
                       MOVE 1 TO LK-RES
                   END-IF
               END-IF
           END-IF.

      *---------------------------------------------------------------
      * 学校コード
      *---------------------------------------------------------------
      *    先頭 12 桁の形（A~H＋数字 11 桁）か（WS-OK）
       SCHOOL-SHAPE.
           MOVE "N" TO WS-OK
           IF LK-IN (1:1) >= "A" AND LK-IN (1:1) <= "H"
               MOVE 2 TO WS-FROM
               MOVE 11 TO WS-CNT
               PERFORM ALL-DIGITS
               IF WS-OKD = "Y"
                   MOVE "Y" TO WS-OK
               END-IF
           END-IF.

      *    先頭 12 桁の検査数字を WS-CD に。WS-SPLIT = "Y" なら積の
      *    桁を足す（資料どおり）、"N" なら足さない。
      *    英字は 2 桁（0 と A=1~H=8）で、1 桁目の積は 0
       SCHOOL-DIGIT.
           COMPUTE WS-D = FUNCTION ORD (LK-IN (1:1)) - 66 + 1
           COMPUTE WS-P = WS-D * 2
           MOVE 0 TO WS-SUM
           PERFORM ADD-PRODUCT
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 11
               COMPUTE WS-D = FUNCTION ORD (LK-IN (WS-J + 1:1)) - 49
               IF FUNCTION MOD (WS-J, 2) = 1
                   MOVE 1 TO WS-W
               ELSE
                   MOVE 2 TO WS-W
               END-IF
               COMPUTE WS-P = WS-D * WS-W
               PERFORM ADD-PRODUCT
           END-PERFORM
           COMPUTE WS-CD =
               FUNCTION MOD (10 - FUNCTION MOD (WS-SUM, 10), 10).

       SCHOOL-DIGIT-CALL.
           MOVE "N" TO WS-OK
           IF LK-LEN = 12
               PERFORM SCHOOL-SHAPE
           END-IF
           IF WS-OK = "Y"
               MOVE "Y" TO WS-SPLIT
               PERFORM SCHOOL-DIGIT
               MOVE WS-CD TO LK-RES
           ELSE
               MOVE "HK-NUM-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
           END-IF.

      *    学校種（A1~H2 の 13 通り）・都道府県番号 01~47・
      *    設置区分 1~3・学校番号（先頭が 0 でない 7 桁）（WS-OK）
       SCHOOL-BODY-OK.
           MOVE "N" TO WS-OK
           PERFORM VARYING WS-J FROM 1 BY 2 UNTIL WS-J > 25
               IF LK-IN (1:2) = WS-KINDS (WS-J:2)
                   MOVE "Y" TO WS-OK
               END-IF
           END-PERFORM
           IF WS-OK = "Y"
               MOVE 2 TO WS-FROM
               MOVE 11 TO WS-CNT
               PERFORM ALL-DIGITS
               IF WS-OKD = "N"
                   MOVE "N" TO WS-OK
               END-IF
           END-IF
           IF WS-OK = "Y"
               MOVE 3 TO WS-FROM
               PERFORM PREF-NUM-AT
           END-IF
           IF WS-OK = "Y"
               IF LK-IN (5:1) < "1" OR LK-IN (5:1) > "3"
                  OR LK-IN (6:1) = "0"
                   MOVE "N" TO WS-OK
               END-IF
           END-IF.

      *    LK-IN (3:2) が 01~47 か（WS-OK）。数字と分かっている
       PREF-NUM-AT.
           COMPUTE WS-PNUM =
               (FUNCTION ORD (LK-IN (3:1)) - 49) * 10
             + FUNCTION ORD (LK-IN (4:1)) - 49
           IF WS-PNUM >= 1 AND WS-PNUM <= 47
               MOVE "Y" TO WS-OK
           ELSE
               MOVE "N" TO WS-OK
           END-IF.

       SCHOOL-VALID.
           MOVE "N" TO WS-OK
           IF LK-LEN = 13
               PERFORM SCHOOL-BODY-OK
           END-IF
           IF WS-OK = "Y" AND LK-IN (13:1) NUMERIC
               COMPUTE WS-N = FUNCTION ORD (LK-IN (13:1)) - 49
               MOVE "Y" TO WS-SPLIT
               PERFORM SCHOOL-DIGIT
               IF WS-N = WS-CD
                   MOVE 1 TO LK-RES
               ELSE
                   IF WS-LENIENT = "Y"
                       MOVE "N" TO WS-SPLIT
                       PERFORM SCHOOL-DIGIT
                       IF WS-N = WS-CD
                           MOVE 1 TO LK-RES
                       END-IF
                   END-IF
               END-IF
           END-IF.

      *---------------------------------------------------------------
      * 保険者番号
      *---------------------------------------------------------------
      *    LK-IN の先頭 WS-CNT 桁（数字と分かっている）の検証番号を
      *    WS-CD に。末尾から 2・1 を交互に掛け、積の桁を足す
       INSURER-DIGIT.
           MOVE 0 TO WS-SUM
           MOVE "Y" TO WS-SPLIT
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-CNT
               COMPUTE WS-D =
                   FUNCTION ORD (LK-IN (WS-CNT + 1 - WS-J:1)) - 49
               IF FUNCTION MOD (WS-J, 2) = 1
                   MOVE 2 TO WS-W
               ELSE
                   MOVE 1 TO WS-W
               END-IF
               COMPUTE WS-P = WS-D * WS-W
               PERFORM ADD-PRODUCT
           END-PERFORM
           COMPUTE WS-CD =
               FUNCTION MOD (10 - FUNCTION MOD (WS-SUM, 10), 10).

       INSURER-DIGIT-CALL.
           MOVE "N" TO WS-OKD
           IF LK-LEN = 7 OR LK-LEN = 5
               MOVE 1 TO WS-FROM
               MOVE LK-LEN TO WS-CNT
               PERFORM ALL-DIGITS
           END-IF
           IF WS-OKD = "Y"
               PERFORM INSURER-DIGIT
               MOVE WS-CD TO LK-RES
           ELSE
               MOVE "HK-NUM-0003" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
           END-IF.

       INSURER-VALID.
           MOVE "N" TO WS-OKD
           IF LK-LEN = 8 OR LK-LEN = 6
               MOVE 1 TO WS-FROM
               MOVE LK-LEN TO WS-CNT
               PERFORM ALL-DIGITS
           END-IF
           IF WS-OKD = "Y"
               COMPUTE WS-CNT = LK-LEN - 1
               PERFORM INSURER-DIGIT
               IF WS-CD = FUNCTION ORD (LK-IN (LK-LEN:1)) - 49
                   MOVE 1 TO LK-RES
               END-IF
           END-IF.
