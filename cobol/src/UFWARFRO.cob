      *****************************************************************
      * UFWARFRO  西暦 → 元号と和暦年
      *   CALL 'UFWARFRO' USING 日付 9(8) 元号 9 和暦年 9(4) 戻り S9(4)
      *   1873-01-01 より前は -1（RANGE）、不正な日付は -2。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -1 : HK-DATE-0003
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFWARFRO.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFERA.
       01  WS-E                PIC 9.
       01  WS-SY               PIC 9(4).
       01  WS-Y                PIC 9(4).
       01  WS-R                PIC 9(4).
       01  WS-DONE             PIC X.
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-ERA              PIC 9.
       01  LK-EYEAR            PIC 9(4).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-ERA LK-EYEAR LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-ERA
           MOVE 0 TO LK-EYEAR
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC = -1
      *        1600 年以前も、和暦の範囲外としては RANGE
               GOBACK
           END-IF
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           IF LK-DATE < 18730101
               MOVE "HK-DATE-0003" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-R
           MOVE "N" TO WS-DONE
           PERFORM VARYING WS-E FROM 5 BY -1
                   UNTIL WS-E < 1 OR WS-DONE = "Y"
               IF LK-DATE >= UF-ERA-START (WS-E)
                   MOVE WS-E TO LK-ERA
                   DIVIDE UF-ERA-START (WS-E) BY 10000
                       GIVING WS-SY REMAINDER WS-R
                   COMPUTE LK-EYEAR = WS-Y - WS-SY + 1
                   MOVE "Y" TO WS-DONE
               END-IF
           END-PERFORM
           MOVE 0 TO LK-RC
           GOBACK.
