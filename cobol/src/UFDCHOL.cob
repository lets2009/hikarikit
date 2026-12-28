      *****************************************************************
      * UFDCHOL  通日の祝日の名前（CP932）
      *   CALL 'UFDCHOL' USING 通日 S9(9) 名前 X(40) 長さ 9(3) 戻り S9(4)
      *   祝日なら名前（先頭の長さ バイト）、そうでなければ長さ 0。
      *   1955~2099 年の外は -1（RANGE）。dates_calc の部品。
      *   既存の日付モジュールの UFHOLNAM（名前は UTF-8）を、日ごとに
      *   一度だけ呼んで覚える（同じ年の続きの日付を何度も引いても
      *   重い計算を繰り返さない。最後に引いた 1 年分だけ覚える）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDCHOL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFDCKJ.
       01  WS-DATE             PIC 9(8).
       01  WS-JAN1             PIC 9(8).
       01  WS-ORD1             PIC S9(9).
       01  WS-RC               PIC S9(4).
       01  WS-YEAR             PIC 9(4).
       01  WS-CYEAR            PIC 9(4) VALUE 0.
       01  WS-IDX              PIC 9(4).
       01  WS-MD               PIC 9(4).
       01  WS-U8               PIC X(40).
       01  WS-OUT              PIC X(40).
       01  WS-OL               PIC 9(3).
       01  WS-I                PIC 9(3).
       01  WS-J                PIC 9(3).
       01  WS-FND              PIC 9.
       01  WS-DONE-T.
           05  WS-DONE         PIC 9 OCCURS 366 TIMES VALUE 0.
       01  WS-NAME-T.
           05  WS-NAME         PIC X(40) OCCURS 366 TIMES.
       01  WS-NLEN-T.
           05  WS-NLEN         PIC 9(3) OCCURS 366 TIMES.
       LINKAGE SECTION.
       01  LK-ORD              PIC S9(9).
       01  LK-NAME             PIC X(40).
       01  LK-LEN              PIC 9(3).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-ORD LK-NAME LK-LEN LK-RC.
       MAIN-PARA.
           MOVE SPACES TO LK-NAME
           MOVE 0 TO LK-LEN
           CALL 'UFDCDAT' USING LK-ORD WS-DATE LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           DIVIDE WS-DATE BY 10000 GIVING WS-YEAR REMAINDER WS-MD
           IF WS-YEAR < 1955 OR WS-YEAR > 2099
               MOVE "HK-DATE-0001" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-JAN1 = WS-YEAR * 10000 + 101
           CALL 'UFDCORD' USING WS-JAN1 WS-ORD1 WS-RC
           COMPUTE WS-IDX = LK-ORD - WS-ORD1 + 1
           IF WS-YEAR NOT = WS-CYEAR
               MOVE WS-YEAR TO WS-CYEAR
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 366
                   MOVE 0 TO WS-DONE (WS-I)
               END-PERFORM
           END-IF
           IF WS-DONE (WS-IDX) = 0
               CALL 'UFHOLNAM' USING WS-DATE WS-U8 WS-RC
               PERFORM CONVERT
               MOVE WS-OUT TO WS-NAME (WS-IDX)
               MOVE WS-OL TO WS-NLEN (WS-IDX)
               MOVE 1 TO WS-DONE (WS-IDX)
           END-IF
           MOVE WS-NAME (WS-IDX) TO LK-NAME
           MOVE WS-NLEN (WS-IDX) TO LK-LEN
           MOVE 0 TO LK-RC
           GOBACK.

      *    UFHOLNAM の名前（UTF-8）→ CP932
       CONVERT.
           MOVE SPACES TO WS-OUT
           MOVE 0 TO WS-OL
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > 40 OR WS-U8 (WS-I:1) = SPACE
               IF WS-U8 (WS-I:1) < X"80"
                   ADD 1 TO WS-OL
                   MOVE WS-U8 (WS-I:1) TO WS-OUT (WS-OL:1)
                   ADD 1 TO WS-I
               ELSE
                   MOVE 0 TO WS-FND
                   PERFORM VARYING WS-J FROM 1 BY 1
                           UNTIL WS-J > KJ-HV-N OR WS-FND = 1
                       IF WS-U8 (WS-I:3) = KJ-HV-U (WS-J)
                           MOVE KJ-HV-S (WS-J) TO
                               WS-OUT (WS-OL + 1:2)
                           ADD 2 TO WS-OL
                           MOVE 1 TO WS-FND
                       END-IF
                   END-PERFORM
                   IF WS-FND = 0
                       ADD 1 TO WS-OL
                       MOVE "?" TO WS-OUT (WS-OL:1)
                   END-IF
                   ADD 3 TO WS-I
               END-IF
           END-PERFORM.
