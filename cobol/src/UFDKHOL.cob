      *****************************************************************
      * UFDKHOL  祝日の一覧（dates_calendar）
      *   CALL 'UFDKHOL' USING UF-DCP    （COPY UFDCPRM）
      *
      *   番号 関数           引数       結果
      *     1 list_year      I1(年)     RN・C1(日付)C2(名前)
      *     2 list_range     D1 D2      RN・C1・C2
      *     3 next_holiday   D1         RN=1・C1・C2
      *   既存の日付モジュールの祝日（内閣府の表と全日照合済み。振替休日・
      *   国民の休日は「休日」）。1955~2099 年だけ（外は -1）。
      *   一覧は 3,700 行まで（超えると -1）。名前は CP932。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0001 HK-CALC-0009
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDKHOL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-N                PIC S9(9).
       01  WS-N1               PIC S9(9).
       01  WS-N2               PIC S9(9).
       01  WS-LAST             PIC S9(9).
       01  WS-NN               PIC S9(9).
       01  WS-P1               PIC 9(8).
       01  WS-FY               PIC 9(4).
       01  WS-FM               PIC 9(2).
       01  WS-FD               PIC 9(2).
       01  WS-MD               PIC 9(4).
       01  WS-RC               PIC S9(4).
       01  WS-HNAME            PIC X(40).
       01  WS-HLEN             PIC 9(3).
       01  WS-Y1               PIC S9(9).
       01  WS-Y2               PIC S9(9).
       LINKAGE SECTION.
       COPY UFDCPRM.
       PROCEDURE DIVISION USING UF-DCP.
       MAIN-PARA.
           MOVE 0 TO DCP-RC
           MOVE 0 TO DCP-RN
           GO TO F-01 F-02 F-03 DEPENDING ON DCP-FN
           MOVE -9 TO DCP-RC
           GOBACK.

       F-01.
           IF DCP-I (1) < 1955 OR DCP-I (1) > 2099
               MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           COMPUTE WS-P1 = DCP-I (1) * 10000 + 101
           CALL 'UFDCORD' USING WS-P1 WS-N1 WS-RC
           COMPUTE WS-P1 = DCP-I (1) * 10000 + 1231
           CALL 'UFDCORD' USING WS-P1 WS-N2 WS-RC
           PERFORM P-ROWS
           GOBACK.

       F-02.
           CALL 'UFDCORD' USING DCP-D (1) WS-N1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           CALL 'UFDCORD' USING DCP-D (2) WS-N2 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           DIVIDE DCP-D (1) BY 10000 GIVING WS-Y1
           DIVIDE DCP-D (2) BY 10000 GIVING WS-Y2
           IF WS-Y1 < 1955 OR WS-Y1 > 2099 OR WS-Y2 < 1955
              OR WS-Y2 > 2099
               MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           PERFORM P-ROWS
           GOBACK.

       F-03.
           CALL 'UFDCORD' USING DCP-D (1) WS-N1 DCP-RC
           IF DCP-RC NOT = 0
               GOBACK
           END-IF
           DIVIDE DCP-D (1) BY 10000 GIVING WS-Y1
           IF WS-Y1 < 1955 OR WS-Y1 > 2099
               MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
               MOVE -1 TO DCP-RC
               GOBACK
           END-IF
           MOVE 20991231 TO WS-P1
           CALL 'UFDCORD' USING WS-P1 WS-LAST WS-RC
           COMPUTE WS-N = WS-N1 + 1
           PERFORM UNTIL WS-N > WS-LAST
               CALL 'UFDCHOL' USING WS-N WS-HNAME WS-HLEN DCP-RC
               IF DCP-RC NOT = 0
                   GOBACK
               END-IF
               IF WS-HLEN > 0
                   MOVE 1 TO DCP-RN
                   PERFORM P-ROW
                   GOBACK
               END-IF
               ADD 1 TO WS-N
           END-PERFORM
           MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
           MOVE -1 TO DCP-RC
           GOBACK.

      *    WS-N1~WS-N2 の祝日を表にする
       P-ROWS.
           PERFORM VARYING WS-N FROM WS-N1 BY 1 UNTIL WS-N > WS-N2
               CALL 'UFDCHOL' USING WS-N WS-HNAME WS-HLEN DCP-RC
               IF DCP-RC NOT = 0
                   MOVE 0 TO DCP-RN
                   GOBACK
               END-IF
               IF WS-HLEN > 0
                   ADD 1 TO DCP-RN
                   IF DCP-RN > 3700
                       MOVE 0 TO DCP-RN
                       MOVE "HK-CALC-0009" TO UF-LAST-ERROR-CODE
                       MOVE -1 TO DCP-RC
                       GOBACK
                   END-IF
                   PERFORM P-ROW
               END-IF
           END-PERFORM.

      *    行 DCP-RN に WS-N の日付と WS-HNAME を入れる
       P-ROW.
           MOVE SPACES TO DCP-ROW (DCP-RN)
           MOVE WS-N TO WS-NN
           CALL 'UFDCDAT' USING WS-NN WS-P1 WS-RC
           DIVIDE WS-P1 BY 10000 GIVING WS-FY REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-FM REMAINDER WS-FD
           STRING WS-FY "-" WS-FM "-" WS-FD DELIMITED BY SIZE
               INTO DCP-C1 (DCP-RN)
           MOVE WS-HNAME (1:WS-HLEN) TO DCP-C2 (DCP-RN).
