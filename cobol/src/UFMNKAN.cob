      *****************************************************************
      * UFMNKAN  漢数字・大字（Shift_JIS で出力）
      *   CALL 'UFMNKAN' USING 数 S9(18) 種類 9
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   数は 0 以上 1 京（10^16）未満。0 は「零」。
      *   種類 0=漢数字 12345 → 一万二千三百四十五
      *             （十・百・千の前の 一 は書かない。万・億・兆の前は書く）
      *        1=大字   12345 → 壱万弐千参百四拾五
      *             （壱 弐 参 拾 を使い、十・百・千の前の 1 も書く）
      *   出力の余りは空白で埋める。ソースは ASCII だけ（文字は 16 進）。
      *   rc  0 正常 / -1 数が範囲外・出力欄の大きさが 0~4096 でない
      *       -2 種類が不正 / -3 出力欄が足りない
      *   規則は Java 版 KanjiNumbers.toKanji / toDaiji。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-MONEY-0004
      *   rc -2 : HK-COM-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNKAN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
      *    数字 0~9（漢数字）。Shift_JIS の 2 バイトずつ
       01  WS-KD-V.
           05  FILLER          PIC X(2) VALUE X"815A".
           05  FILLER          PIC X(2) VALUE X"88EA".
           05  FILLER          PIC X(2) VALUE X"93F1".
           05  FILLER          PIC X(2) VALUE X"8E4F".
           05  FILLER          PIC X(2) VALUE X"8E6C".
           05  FILLER          PIC X(2) VALUE X"8CDC".
           05  FILLER          PIC X(2) VALUE X"985A".
           05  FILLER          PIC X(2) VALUE X"8EB5".
           05  FILLER          PIC X(2) VALUE X"94AA".
           05  FILLER          PIC X(2) VALUE X"8BE3".
       01  WS-KD REDEFINES WS-KD-V.
           05  WS-KDIG         PIC X(2) OCCURS 10 TIMES.
      *    数字 0~9（大字。1 2 3 だけ壱 弐 参）
       01  WS-DD-V.
           05  FILLER          PIC X(2) VALUE X"815A".
           05  FILLER          PIC X(2) VALUE X"88EB".
           05  FILLER          PIC X(2) VALUE X"93F3".
           05  FILLER          PIC X(2) VALUE X"8E51".
           05  FILLER          PIC X(2) VALUE X"8E6C".
           05  FILLER          PIC X(2) VALUE X"8CDC".
           05  FILLER          PIC X(2) VALUE X"985A".
           05  FILLER          PIC X(2) VALUE X"8EB5".
           05  FILLER          PIC X(2) VALUE X"94AA".
           05  FILLER          PIC X(2) VALUE X"8BE3".
       01  WS-DD REDEFINES WS-DD-V.
           05  WS-DDIG         PIC X(2) OCCURS 10 TIMES.
      *    位 千 百 十（漢数字）/ 千 百 拾（大字）。4 つ目は無し
       01  WS-KU-V.
           05  FILLER          PIC X(2) VALUE X"90E7".
           05  FILLER          PIC X(2) VALUE X"9553".
           05  FILLER          PIC X(2) VALUE X"8F5C".
       01  WS-KU REDEFINES WS-KU-V.
           05  WS-KUNIT        PIC X(2) OCCURS 3 TIMES.
       01  WS-DU-V.
           05  FILLER          PIC X(2) VALUE X"90E7".
           05  FILLER          PIC X(2) VALUE X"9553".
           05  FILLER          PIC X(2) VALUE X"8F45".
       01  WS-DU REDEFINES WS-DU-V.
           05  WS-DUNIT        PIC X(2) OCCURS 3 TIMES.
      *    万 億 兆（4 桁ごとの単位。1 つ目の（一）は無し）
       01  WS-GU-V.
           05  FILLER          PIC X(2) VALUE X"969C".
           05  FILLER          PIC X(2) VALUE X"89AD".
           05  FILLER          PIC X(2) VALUE X"929B".
       01  WS-GU REDEFINES WS-GU-V.
           05  WS-GUNIT        PIC X(2) OCCURS 3 TIMES.
       01  WS-ZERO             PIC X(2) VALUE X"97EB".
       01  WS-POW-V.
           05  FILLER          PIC 9(18) VALUE 1000000000000.
           05  FILLER          PIC 9(18) VALUE 100000000.
           05  FILLER          PIC 9(18) VALUE 10000.
           05  FILLER          PIC 9(18) VALUE 1.
       01  WS-POW REDEFINES WS-POW-V.
           05  WS-P            PIC 9(18) OCCURS 4 TIMES.
       01  WS-VAL-V.
           05  FILLER          PIC 9(4) VALUE 1000.
           05  FILLER          PIC 9(4) VALUE 100.
           05  FILLER          PIC 9(4) VALUE 10.
           05  FILLER          PIC 9(4) VALUE 1.
       01  WS-VAL REDEFINES WS-VAL-V.
           05  WS-V            PIC 9(4) OCCURS 4 TIMES.
       01  WS-BUF              PIC X(200).
       01  WS-LEN              PIC S9(9).
       01  WS-REM              PIC S9(18).
       01  WS-G                PIC 9(4).
       01  WS-GR               PIC 9(4).
       01  WS-D                PIC 9(4).
       01  WS-DUM              PIC S9(18).
       01  WS-GI               PIC 9.
       01  WS-K                PIC 9.
       01  WS-GU-IX            PIC 9.
       01  WS-AP               PIC X(2).
       LINKAGE SECTION.
       01  LK-NUM              PIC S9(18).
       01  LK-STYLE            PIC 9.
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-NUM LK-STYLE LK-OUT LK-SIZE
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
           IF LK-NUM < 0 OR LK-NUM >= 10000000000000000
               MOVE "HK-MONEY-0004" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-STYLE > 1
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE SPACES TO WS-BUF
           MOVE 0 TO WS-LEN
           IF LK-NUM = 0
               MOVE WS-ZERO TO WS-AP
               PERFORM APPEND
           ELSE
               MOVE LK-NUM TO WS-REM
               PERFORM VARYING WS-GI FROM 1 BY 1 UNTIL WS-GI > 4
                   DIVIDE WS-REM BY WS-P (WS-GI) GIVING WS-G
                       REMAINDER WS-DUM
                   MOVE WS-DUM TO WS-REM
                   IF WS-G > 0
                       PERFORM ONE-GROUP
                   END-IF
               END-PERFORM
           END-IF
           IF WS-LEN > LK-SIZE
               MOVE -3 TO LK-RC
               GOBACK
           END-IF
           MOVE WS-BUF (1:WS-LEN) TO LK-OUT (1:WS-LEN)
           MOVE WS-LEN TO LK-OUTLEN
           MOVE 0 TO LK-RC
           GOBACK.

      *    4 桁のかたまり WS-G（1~9999）と、その万・億・兆
       ONE-GROUP.
           MOVE WS-G TO WS-GR
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 4
               DIVIDE WS-GR BY WS-V (WS-K) GIVING WS-D
                   REMAINDER WS-DUM
               MOVE WS-DUM TO WS-GR
               IF WS-D > 0
      *            漢数字は 十・百・千 の前の 1 を書かない
                   IF NOT (WS-D = 1 AND WS-K < 4 AND LK-STYLE = 0)
                       IF LK-STYLE = 1
                           MOVE WS-DDIG (WS-D + 1) TO WS-AP
                       ELSE
                           MOVE WS-KDIG (WS-D + 1) TO WS-AP
                       END-IF
                       PERFORM APPEND
                   END-IF
                   IF WS-K < 4
                       IF LK-STYLE = 1
                           MOVE WS-DUNIT (WS-K) TO WS-AP
                       ELSE
                           MOVE WS-KUNIT (WS-K) TO WS-AP
                       END-IF
                       PERFORM APPEND
                   END-IF
               END-IF
           END-PERFORM
           IF WS-GI < 4
               COMPUTE WS-GU-IX = 4 - WS-GI
               MOVE WS-GUNIT (WS-GU-IX) TO WS-AP
               PERFORM APPEND
           END-IF.

       APPEND.
           MOVE WS-AP TO WS-BUF (WS-LEN + 1:2)
           ADD 2 TO WS-LEN.
