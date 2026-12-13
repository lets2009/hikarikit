      *****************************************************************
      * UFERANAM  元号の名称と英字
      *   CALL 'UFERANAM' USING 元号 9 名称 X(8) 英字 X(1) 戻り S9(4)
      *   元号 1=明治 2=大正 3=昭和 4=平成 5=令和。不正なら -2。
      *   名称の長さは文字コードで変わる（UTF-8 は 6 バイト、
      *   Shift_JIS は 4 バイト）。余りは空白で埋める。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFERANAM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERA.
       LINKAGE SECTION.
       01  LK-ERA              PIC 9.
       01  LK-NAME             PIC X(8).
       01  LK-LETTER           PIC X(1).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-ERA LK-NAME LK-LETTER LK-RC.
       MAIN-PARA.
           MOVE SPACES TO LK-NAME
           MOVE SPACE TO LK-LETTER
           IF LK-ERA < 1 OR LK-ERA > 5
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE UF-ERA-NAME (LK-ERA) TO LK-NAME
           MOVE UF-ERA-LETTER (LK-ERA) TO LK-LETTER
           MOVE 0 TO LK-RC
           GOBACK.
