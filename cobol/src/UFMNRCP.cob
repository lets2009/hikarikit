      *****************************************************************
      * UFMNRCP  領収書の金額欄（Shift_JIS で出力）
      *   CALL 'UFMNRCP' USING 金額 S9(18)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   12345 → 金壱万弐千参百四拾五円也（大字。書き換えを防ぐ書き方）
      *   金額は 1 以上 1 京（10^16）未満。
      *   出力の余りは空白で埋める。ソースは ASCII だけ（文字は 16 進）。
      *   rc  0 正常 / -1 金額が範囲外・出力欄の大きさが 0~4096 でない
      *       -3 出力欄が足りない
      *   規則は Java 版 KanjiNumbers.receiptAmount。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-MONEY-0005
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFMNRCP.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-KIN              PIC X(2) VALUE X"8BE0".
       01  WS-EN               PIC X(4) VALUE X"897E96E7".
       01  WS-TMP              PIC X(4096).
       01  WS-TSIZE            PIC S9(9) VALUE 4096.
       01  WS-TLEN             PIC S9(9).
       01  WS-STYLE            PIC 9 VALUE 1.
       01  WS-TOTAL            PIC S9(9).
       01  WS-RC2              PIC S9(4).
       LINKAGE SECTION.
       01  LK-NUM              PIC S9(18).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-NUM LK-OUT LK-SIZE LK-OUTLEN
                                LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           IF LK-NUM <= 0 OR LK-NUM >= 10000000000000000
               MOVE "HK-MONEY-0005" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFMNKAN' USING LK-NUM WS-STYLE WS-TMP WS-TSIZE
                                WS-TLEN WS-RC2
           IF WS-RC2 NOT = 0
               MOVE WS-RC2 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-TOTAL = WS-TLEN + 6
           IF WS-TOTAL > LK-SIZE
               MOVE -3 TO LK-RC
               GOBACK
           END-IF
           MOVE WS-KIN TO LK-OUT (1:2)
           MOVE WS-TMP (1:WS-TLEN) TO LK-OUT (3:WS-TLEN)
           MOVE WS-EN TO LK-OUT (WS-TLEN + 3:4)
           MOVE WS-TOTAL TO LK-OUTLEN
           MOVE 0 TO LK-RC
           GOBACK.
