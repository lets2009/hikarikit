      *****************************************************************
      * UFNYCPT  名寄せ: 法人格の種類・位置・本体（company_parts）
      *   CALL 'UFNYCPT' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        戻り UF-NY-PARTS（UFNYCP.cpy）rc S9(4)
      *   戻り = 種類の番号・位置（0 なし 1 前 2 後）・本体。
      *   rc  0 正常 / -1 バイト数が 0~4096 でない
      *       -3 本体が 4096 バイトに入らない
      *       -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 Nayose.companyParts と同じ（説明書_名寄せモジュール.md 2.3）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYCPT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CODES-G.
           05  WS-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-BODY-G.
           05  WS-BODY         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-BN               PIC S9(9).
       01  WS-SIZE             PIC S9(9) VALUE 4096.
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       COPY UFNYCP.
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN UF-NY-PARTS LK-RC.
       MAIN-PARA.
           MOVE 0 TO UF-NY-P-TYPE
           MOVE 0 TO UF-NY-P-POS
           MOVE 0 TO UF-NY-P-LEN
           MOVE SPACES TO UF-NY-P-BODY
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES-G WS-N WS-POS
                                LK-RC
           IF LK-RC = 0
               CALL 'UFNYCPC' USING WS-CODES-G WS-N UF-NY-P-TYPE
                                    UF-NY-P-POS WS-BODY-G WS-BN LK-RC
           END-IF
           IF LK-RC = 0
               CALL 'UFNYEMT' USING WS-BODY-G WS-BN UF-NY-P-BODY
                                    WS-SIZE UF-NY-P-LEN LK-RC
           END-IF
           IF LK-RC NOT = 0
               MOVE 0 TO UF-NY-P-TYPE
               MOVE 0 TO UF-NY-P-POS
           END-IF
           GOBACK.
