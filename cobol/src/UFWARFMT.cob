      *****************************************************************
      * UFWARFMT  和暦の文字列にする
      *   CALL 'UFWARFMT' USING 日付 9(8) 書式 9 結果 X(32) 戻り S9(4)
      *   書式 0=令和元年5月1日 1=令和1年5月1日
      *        2=R1.5.1 3=R01.05.01
      *   不正な書式 -2（和暦の範囲の検査より先）、不正な日付 -2、
      *   1873-01-01 より前は -1。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFWARFMT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFERA.
       01  WS-ERA              PIC 9.
       01  WS-EY               PIC 9(4).
       01  WS-Y                PIC 9(4).
       01  WS-MD               PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-NUMIN            PIC 9(4).
       01  WS-ED               PIC ZZZ9.
       01  WS-TXT              PIC X(4).
       01  WS-TL               PIC 9.
       01  WS-P                PIC 9.
       01  WS-PAD              PIC X.
       01  WS-YT               PIC X(4).
       01  WS-YL               PIC 9.
       01  WS-MT               PIC X(4).
       01  WS-ML               PIC 9.
       01  WS-DT               PIC X(4).
       01  WS-DL               PIC 9.
       01  WS-EN               PIC X(8).
       01  WS-EL               PIC 9.
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-STYLE            PIC 9.
       01  LK-OUT              PIC X(32).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-STYLE LK-OUT LK-RC.
       MAIN-PARA.
           MOVE SPACES TO LK-OUT
      *    列挙の番号は範囲（和暦の範囲）の検査より先に確かめる
           IF LK-STYLE > 3
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFWARFRO' USING LK-DATE WS-ERA WS-EY LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
      *    年・月・日を数字の文字列にする（ゼロ詰め書式は 2 桁にそろえる）
           IF LK-STYLE = 3
               MOVE "Y" TO WS-PAD
           ELSE
               MOVE "N" TO WS-PAD
           END-IF
           MOVE WS-EY TO WS-NUMIN
           PERFORM NUM-TO-TEXT
           MOVE WS-TXT TO WS-YT
           MOVE WS-TL TO WS-YL
           MOVE WS-M TO WS-NUMIN
           PERFORM NUM-TO-TEXT
           MOVE WS-TXT TO WS-MT
           MOVE WS-TL TO WS-ML
           MOVE WS-D TO WS-NUMIN
           PERFORM NUM-TO-TEXT
           MOVE WS-TXT TO WS-DT
           MOVE WS-TL TO WS-DL
      *    元号名の長さ（後ろの空白を除く）
           MOVE UF-ERA-NAME (WS-ERA) TO WS-EN
           MOVE 8 TO WS-EL
           PERFORM UNTIL WS-EL = 1 OR WS-EN (WS-EL:1) NOT = SPACE
               SUBTRACT 1 FROM WS-EL
           END-PERFORM
           MOVE 0 TO LK-RC
           EVALUATE LK-STYLE
           WHEN 0
               IF WS-EY = 1
                   STRING WS-EN (1:WS-EL) "元年"
                          WS-MT (1:WS-ML) "月"
                          WS-DT (1:WS-DL) "日"
                       DELIMITED BY SIZE INTO LK-OUT
                       ON OVERFLOW MOVE -3 TO LK-RC
                   END-STRING
               ELSE
                   STRING WS-EN (1:WS-EL) WS-YT (1:WS-YL) "年"
                          WS-MT (1:WS-ML) "月"
                          WS-DT (1:WS-DL) "日"
                       DELIMITED BY SIZE INTO LK-OUT
                       ON OVERFLOW MOVE -3 TO LK-RC
                   END-STRING
               END-IF
           WHEN 1
               STRING WS-EN (1:WS-EL) WS-YT (1:WS-YL) "年"
                      WS-MT (1:WS-ML) "月"
                      WS-DT (1:WS-DL) "日"
                   DELIMITED BY SIZE INTO LK-OUT
                   ON OVERFLOW MOVE -3 TO LK-RC
               END-STRING
           WHEN OTHER
               STRING UF-ERA-LETTER (WS-ERA) WS-YT (1:WS-YL) "."
                      WS-MT (1:WS-ML) "." WS-DT (1:WS-DL)
                   DELIMITED BY SIZE INTO LK-OUT
                   ON OVERFLOW MOVE -3 TO LK-RC
               END-STRING
           END-EVALUATE
           IF LK-RC NOT = 0
               MOVE SPACES TO LK-OUT
           END-IF
           GOBACK.

      *    WS-NUMIN → WS-TXT（左詰め）・WS-TL（桁数）
       NUM-TO-TEXT.
           MOVE WS-NUMIN TO WS-ED
           MOVE 1 TO WS-P
           PERFORM UNTIL WS-ED (WS-P:1) NOT = SPACE
               ADD 1 TO WS-P
           END-PERFORM
           MOVE SPACES TO WS-TXT
           COMPUTE WS-TL = 5 - WS-P
           MOVE WS-ED (WS-P:WS-TL) TO WS-TXT
           IF WS-PAD = "Y" AND WS-TL = 1
               MOVE WS-TXT (1:1) TO WS-TXT (2:1)
               MOVE "0" TO WS-TXT (1:1)
               MOVE 2 TO WS-TL
           END-IF.
