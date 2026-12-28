      *****************************************************************
      * UFBDNTH  その月の n 番目の営業日
      *   CALL 'UFBDNTH' USING UF-CAL 年 9(4) 月 9(2) n S9(4)
      *                        結果 9(8) 戻り S9(4)
      *   n>0 なら月初から n 番目（1=月初の営業日）、
      *   n<0 なら月末から（-1=月末の営業日）。
      *   n=0、月が不正、営業日の数を超える n は -2（INVALID）。
      *   祝日を休みにする設定で 1955~2099 年の外なら -1（RANGE）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-DATE-0010 HK-DATE-0011 HK-DATE-0012
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFBDNTH.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-DIM              PIC 9(2).
       01  WS-DAY              PIC 9(2).
       01  WS-DATE             PIC 9(8).
       01  WS-FLAG             PIC 9.
       01  WS-CNT              PIC S9(4).
       01  WS-WANT             PIC 9(4).
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-YEAR             PIC 9(4).
       01  LK-MONTH            PIC 9(2).
       01  LK-N                PIC S9(4).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-YEAR LK-MONTH LK-N
                                LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           IF LK-N = 0
               MOVE "HK-DATE-0010" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFDIM' USING LK-YEAR LK-MONTH WS-DIM LK-RC
           IF LK-RC NOT = 0
               MOVE "HK-DATE-0010" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-DATE = LK-YEAR * 10000 + LK-MONTH * 100 + 1
           CALL 'UFDVALID' USING WS-DATE LK-RC
           IF LK-RC NOT = 0
               MOVE "HK-DATE-0011" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE 0 TO WS-CNT
           IF LK-N > 0
               MOVE LK-N TO WS-WANT
               PERFORM VARYING WS-DAY FROM 1 BY 1
                       UNTIL WS-DAY > WS-DIM
                   PERFORM CHECK-DAY
                   IF LK-RC NOT = 0 OR WS-CNT = WS-WANT
                       GOBACK
                   END-IF
               END-PERFORM
           ELSE
               COMPUTE WS-WANT = 0 - LK-N
               PERFORM VARYING WS-DAY FROM WS-DIM BY -1
                       UNTIL WS-DAY < 1
                   PERFORM CHECK-DAY
                   IF LK-RC NOT = 0 OR WS-CNT = WS-WANT
                       GOBACK
                   END-IF
               END-PERFORM
           END-IF
           MOVE 0 TO LK-OUT
           MOVE "HK-DATE-0012" TO UF-LAST-ERROR-CODE
           MOVE -2 TO LK-RC
           GOBACK.

      *    WS-DAY 日が営業日なら数え、n 番目に着いたら結果に入れる
       CHECK-DAY.
           COMPUTE WS-DATE = LK-YEAR * 10000 + LK-MONTH * 100 + WS-DAY
           CALL 'UFBDAY' USING UF-CAL WS-DATE WS-FLAG LK-RC
           IF LK-RC = 0 AND WS-FLAG = 1
               ADD 1 TO WS-CNT
               IF WS-CNT = WS-WANT
                   MOVE WS-DATE TO LK-OUT
               END-IF
           END-IF.
