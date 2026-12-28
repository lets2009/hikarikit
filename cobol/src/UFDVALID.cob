      *****************************************************************
      * UFDVALID  日付が正しいか
      *   CALL 'UFDVALID' USING 日付 9(8)(YYYYMMDD) 戻り S9(4)
      *   0=正しい / -2=存在しない日付
      *   0001-01-01 から 9999-12-31 までを扱う（通日は UFDCORD）
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFDVALID.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-Y                PIC 9(4).
       01  WS-MD               PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-DIM              PIC 9(2).
       01  WS-RC               PIC S9(4).
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-DATE LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RC
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
           IF WS-Y = 0 OR WS-M < 1 OR WS-M > 12 OR WS-D < 1
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFDIM' USING WS-Y WS-M WS-DIM WS-RC
           IF WS-D > WS-DIM
               MOVE "HK-COM-0002" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           GOBACK.
