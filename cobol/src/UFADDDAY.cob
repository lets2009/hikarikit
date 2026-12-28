      *****************************************************************
      * UFADDDAY  n 日後（負なら前）
      *   CALL 'UFADDDAY' USING 日付 9(8) n S9(9) 結果 9(8) 戻り S9(4)
      *   0001-01-01~9999-12-31 を外れると -1（RANGE）
      *   通日は UFDCORD・UFDCDAT（0001-01-01 を 1 とする自前の計算。
      *   標準の INTEGER-OF-DATE は 1601 年からなので使わない）
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFADDDAY.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-SER              PIC S9(10).
       01  WS-SER9             PIC S9(9).
       01  WS-RC2              PIC S9(4).
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-N                PIC S9(9).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-N LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           CALL 'UFDCORD' USING LK-DATE WS-SER9 WS-RC2
           COMPUTE WS-SER = WS-SER9 + LK-N
           IF WS-SER < 1 OR WS-SER > 3652059
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           MOVE WS-SER TO WS-SER9
           CALL 'UFDCDAT' USING WS-SER9 LK-OUT LK-RC
           GOBACK.
