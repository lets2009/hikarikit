      *****************************************************************
      * UFWARTOD  元号・和暦年・月・日 → 西暦
      *   CALL 'UFWARTOD' USING 元号 S9(4) 和暦年 S9(5) 月 S9(4)
      *                         日 S9(4) 結果 9(8) 戻り S9(4)
      *   その元号の期間に無い日付（平成31年5月1日 など）は -2。
      *   1873-01-01 より前は -1。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-DATE-0005 HK-COM-0002 HK-DATE-0004
      *   rc -1 : HK-DATE-0003
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFWARTOD.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFERA.
       01  WS-SY               PIC 9(4).
       01  WS-R                PIC 9(4).
       01  WS-Y                PIC S9(6).
       01  WS-DATE             PIC 9(8).
       01  WS-E2               PIC 9.
       01  WS-EY2              PIC 9(4).
       01  WS-RC2              PIC S9(4).
       LINKAGE SECTION.
       01  LK-ERA              PIC S9(4).
       01  LK-EYEAR            PIC S9(5).
       01  LK-M                PIC S9(4).
       01  LK-D                PIC S9(4).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-ERA LK-EYEAR LK-M LK-D LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           IF LK-ERA < 1 OR LK-ERA > 5 OR LK-EYEAR < 1
               MOVE "HK-DATE-0005" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           DIVIDE UF-ERA-START (LK-ERA) BY 10000
               GIVING WS-SY REMAINDER WS-R
           COMPUTE WS-Y = WS-SY + LK-EYEAR - 1
           IF WS-Y > 9999
               MOVE "HK-DATE-0005" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-M < 1 OR LK-M > 12 OR LK-D < 1 OR LK-D > 31
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           COMPUTE WS-DATE = WS-Y * 10000 + LK-M * 100 + LK-D
           CALL 'UFDVALID' USING WS-DATE WS-RC2
           IF WS-RC2 NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF WS-DATE < 18730101
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
      *    逆変換して同じ元号・年になるか（＝その元号の期間内か）
           CALL 'UFWARFRO' USING WS-DATE WS-E2 WS-EY2 WS-RC2
           IF WS-RC2 NOT = 0 OR WS-E2 NOT = LK-ERA
              OR WS-EY2 NOT = LK-EYEAR
               MOVE "HK-DATE-0004" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE WS-DATE TO LK-OUT
           MOVE 0 TO LK-RC
           GOBACK.
