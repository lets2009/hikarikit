      *****************************************************************
      * UFBDSTEP  1 日ずつ動いて次（前）の営業日を探す（内部用）
      *   CALL 'UFBDSTEP' USING UF-CAL 日付 9(8)（入出力）
      *                         向き S9(1)（+1/-1） 戻り S9(4)
      *   起点は含まない。休みが 366 日続くと -2（INVALID）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-DATE-0008
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFBDSTEP.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-I                PIC 9(4).
       01  WS-N                PIC S9(9).
       01  WS-NEW              PIC 9(8).
       01  WS-FLAG             PIC 9.
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-DATE             PIC 9(8).
       01  LK-STEP             PIC S9(1).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-DATE LK-STEP LK-RC.
       MAIN-PARA.
           MOVE LK-STEP TO WS-N
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 366
               CALL 'UFADDDAY' USING LK-DATE WS-N WS-NEW LK-RC
               IF LK-RC NOT = 0
                   GOBACK
               END-IF
               MOVE WS-NEW TO LK-DATE
               CALL 'UFBDAY' USING UF-CAL LK-DATE WS-FLAG LK-RC
               IF LK-RC NOT = 0
                   GOBACK
               END-IF
               IF WS-FLAG = 1
                   GOBACK
               END-IF
           END-PERFORM
           MOVE "HK-DATE-0008" TO UF-LAST-ERROR-CODE
           MOVE -2 TO LK-RC
           GOBACK.
