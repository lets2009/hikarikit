      *****************************************************************
      * UFAGE  基準日時点の満年齢
      *   CALL 'UFAGE' USING 生年月日 9(8) 基準日 9(8)
      *                      年齢 S9(4) 戻り S9(4)
      *   年齢計算ニ関スル法律による（2/29 生まれは平年なら 3/1 に加算）。
      *   基準日が生年月日より前なら -2（INVALID）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-DATE-0007
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFAGE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-BY               PIC 9(4).
       01  WS-BMD              PIC 9(4).
       01  WS-Y                PIC 9(4).
       01  WS-MD               PIC 9(4).
       LINKAGE SECTION.
       01  LK-BIRTH            PIC 9(8).
       01  LK-ON               PIC 9(8).
       01  LK-AGE              PIC S9(4).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-BIRTH LK-ON LK-AGE LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-AGE
           CALL 'UFDVALID' USING LK-BIRTH LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFDVALID' USING LK-ON LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-ON < LK-BIRTH
               MOVE "HK-DATE-0007" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           DIVIDE LK-BIRTH BY 10000 GIVING WS-BY REMAINDER WS-BMD
           DIVIDE LK-ON BY 10000 GIVING WS-Y REMAINDER WS-MD
           COMPUTE LK-AGE = WS-Y - WS-BY
           IF WS-MD < WS-BMD
               SUBTRACT 1 FROM LK-AGE
           END-IF
           MOVE 0 TO LK-RC
           GOBACK.
