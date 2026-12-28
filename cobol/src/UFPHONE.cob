      *****************************************************************
      * UFPHONE  電話番号をハイフン区切りにする（Shift_JIS のまま）
      *   CALL 'UFPHONE' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 /
      *     全角数字 / +81-3-1234-5678 など（空白・ハイフン類・かっこ・
      *     ピリオドは無視、+81 は 0 に直す）。
      *   固定電話（10 桁）は市外局番-市内局番-加入者番号。
      *   携帯・IP（060/070/080/090/050/020 の 11 桁）は 090-1234-5678。
      *   0120・0570・0990・0180（10 桁）は 0120-123-456、
      *   0800（11 桁）は 0800-123-4567。
      *   固定電話の市外局番の長さは copy/UFPHTBL.cpy
      *   （tools/embed_phone.py cobol で生成）。
      *   rc  0 正常 / -1 大きさが 0~4096 でない / -2 整形できない番号
      *       -3 出力欄が足りない / -4 不正な Shift_JIS のバイト並び
      *   出力の余りは空白で埋める。規則は Java 版 PhoneNumbers と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NUM-0004
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFPHONE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFPHTBL.
       01  WS-CODES.
           05  WS-CODE         PIC 9(5) OCCURS 4096 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-C                PIC 9(5).
       01  WS-D                PIC X(40).
       01  WS-DN               PIC S9(4).
       01  WS-BAD              PIC X.
       01  WS-PLUS             PIC S9(4).
       01  WS-K                PIC S9(4).
       01  WS-R                PIC S9(4).
       01  WS-ALEN             PIC S9(4).
       01  WS-A2               PIC S9(4).
       01  WS-P3               PIC X(3).
       01  WS-P4               PIC X(4).
       01  WS-RES              PIC X(20).
       01  WS-RL               PIC S9(4).
       01  WS-PTR              PIC S9(4).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-OUT LK-SIZE
                                LK-OUTLEN LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES WS-N
                                WS-POS LK-RC
           IF LK-RC = 0
               PERFORM COLLECT-DIGITS
               IF WS-BAD = "N"
                   PERFORM FORMAT-IT
               END-IF
               IF WS-BAD = "Y"
                   MOVE "HK-NUM-0004" TO UF-LAST-ERROR-CODE
                   MOVE -2 TO LK-RC
               ELSE
                   PERFORM STORE-RESULT
               END-IF
           END-IF
           GOBACK.

      *    数字と + だけを WS-D に集める（使えない文字があれば WS-BAD=Y）
      *    32=空白 45=- 40=( 41=) 46=. 33088=全角空白 33117=全角ハイフン
      *    33115=長音 33116=ダッシュ 33148=全角マイナス 33129=（
      *    33130=） 33147=＋ 33359~33368=全角数字
       COLLECT-DIGITS.
           MOVE "N" TO WS-BAD
           MOVE SPACES TO WS-D
           MOVE 0 TO WS-DN
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-N OR WS-BAD = "Y"
               MOVE WS-CODE (WS-I) TO WS-C
               EVALUATE TRUE
               WHEN WS-C >= 48 AND WS-C <= 57
                   PERFORM ADD-CHAR
               WHEN WS-C >= 33359 AND WS-C <= 33368
                   COMPUTE WS-C = WS-C - 33359 + 48
                   PERFORM ADD-CHAR
               WHEN WS-C = 43 OR WS-C = 33147
                   MOVE 43 TO WS-C
                   PERFORM ADD-CHAR
               WHEN WS-C = 32 OR WS-C = 45 OR WS-C = 40 OR WS-C = 41
                 OR WS-C = 46 OR WS-C = 33088 OR WS-C = 33117
                 OR WS-C = 33115 OR WS-C = 33116 OR WS-C = 33148
                 OR WS-C = 33129 OR WS-C = 33130
                   CONTINUE
               WHEN OTHER
                   MOVE "Y" TO WS-BAD
               END-EVALUATE
           END-PERFORM.

       ADD-CHAR.
           IF WS-DN >= 40
               MOVE "Y" TO WS-BAD
           ELSE
               ADD 1 TO WS-DN
               MOVE FUNCTION CHAR (WS-C + 1) TO WS-D (WS-DN:1)
           END-IF.

      *    +81 を 0 に直し、規則に当てはめて WS-RES / WS-RL を作る
       FORMAT-IT.
           IF WS-DN >= 3 AND WS-D (1:3) = "+81"
               MOVE SPACES TO WS-RES
               MOVE "0" TO WS-RES (1:1)
               COMPUTE WS-R = WS-DN - 3
               IF WS-R > 0
                   MOVE WS-D (4:WS-R) TO WS-RES (2:WS-R)
               END-IF
               MOVE WS-RES TO WS-D
               COMPUTE WS-DN = WS-DN - 2
           END-IF
           MOVE 0 TO WS-PLUS
           INSPECT WS-D TALLYING WS-PLUS FOR ALL "+"
           IF WS-PLUS > 0 OR WS-DN = 0 OR WS-D (1:1) NOT = "0"
               MOVE "Y" TO WS-BAD
           ELSE
               MOVE SPACES TO WS-RES
               MOVE 0 TO WS-RL
               MOVE "Y" TO WS-BAD
               EVALUATE TRUE
               WHEN WS-DN = 11 AND WS-D (1:4) = "0800"
                   PERFORM FMT-4-3-4
               WHEN WS-DN = 11 AND (WS-D (1:3) = "070"
                    OR WS-D (1:3) = "080" OR WS-D (1:3) = "090"
                    OR WS-D (1:3) = "060" OR WS-D (1:3) = "050"
                    OR WS-D (1:3) = "020")
                   PERFORM FMT-3-4-4
               WHEN WS-DN = 10 AND (WS-D (1:4) = "0120"
                    OR WS-D (1:4) = "0570" OR WS-D (1:4) = "0990"
                    OR WS-D (1:4) = "0180")
                   PERFORM FMT-4-3-3
               WHEN WS-DN = 10 AND WS-D (2:1) NOT = "0"
                   PERFORM FMT-AREA
               END-EVALUATE
           END-IF.

       FMT-4-3-4.
           MOVE 1 TO WS-PTR
           STRING WS-D (1:4) "-" WS-D (5:3) "-" WS-D (8:4)
               DELIMITED BY SIZE INTO WS-RES WITH POINTER WS-PTR
           COMPUTE WS-RL = WS-PTR - 1
           MOVE "N" TO WS-BAD.

       FMT-3-4-4.
           MOVE 1 TO WS-PTR
           STRING WS-D (1:3) "-" WS-D (4:4) "-" WS-D (8:4)
               DELIMITED BY SIZE INTO WS-RES WITH POINTER WS-PTR
           COMPUTE WS-RL = WS-PTR - 1
           MOVE "N" TO WS-BAD.

       FMT-4-3-3.
           MOVE 1 TO WS-PTR
           STRING WS-D (1:4) "-" WS-D (5:3) "-" WS-D (8:3)
               DELIMITED BY SIZE INTO WS-RES WITH POINTER WS-PTR
           COMPUTE WS-RL = WS-PTR - 1
           MOVE "N" TO WS-BAD.

      *    固定電話: 先頭 6 桁~2 桁を長い順に表から探す
       FMT-AREA.
           MOVE 0 TO WS-ALEN
           PERFORM VARYING WS-K FROM 6 BY -1
                   UNTIL WS-K < 2 OR WS-ALEN NOT = 0
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > UF-PHONE-RULE-COUNT
                          OR WS-ALEN NOT = 0
                   IF UF-PHONE-PREFIX (WS-I) = WS-D (1:WS-K)
                       MOVE UF-PHONE-ALEN (WS-I) TO WS-ALEN
                   END-IF
               END-PERFORM
           END-PERFORM
           IF WS-ALEN NOT = 0
               COMPUTE WS-A2 = 6 - WS-ALEN
               MOVE 1 TO WS-PTR
               STRING WS-D (1:WS-ALEN) "-" WS-D (WS-ALEN + 1:WS-A2)
                      "-" WS-D (7:4)
                   DELIMITED BY SIZE INTO WS-RES WITH POINTER WS-PTR
               COMPUTE WS-RL = WS-PTR - 1
               MOVE "N" TO WS-BAD
           END-IF.

       STORE-RESULT.
           IF LK-SIZE < WS-RL
               MOVE -3 TO LK-RC
           ELSE
               MOVE WS-RES (1:WS-RL) TO LK-OUT (1:WS-RL)
               MOVE WS-RL TO LK-OUTLEN
           END-IF.
