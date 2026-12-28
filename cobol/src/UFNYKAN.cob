      *****************************************************************
      * UFNYKAN  名寄せ: 読みのカナのそろえ（normalize_kana）
      *   CALL 'UFNYKAN' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        flags S9(4)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   ひらがな（ぁ~ん・ゝゞ）をカタカナにし、WIDTH を必ず付けて
      *   normalize_text と同じ。flags・rc は UFNYTXT と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NAYOSE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYKAN.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-CODES-G.
           05  WS-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-FLG              PIC S9(4).
       01  WS-LN               PIC S9(4).
       01  WS-LT.
           05  WS-LTO          PIC 9(5) OCCURS 6 TIMES.
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-FLAGS            PIC S9(4).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-FLAGS LK-OUT LK-SIZE
                                LK-OUTLEN LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           IF LK-SIZE < 0 OR LK-SIZE > 4096
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           IF LK-FLAGS < 0 OR LK-FLAGS > 255
               MOVE "HK-NAYOSE-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES-G WS-N WS-POS
                                LK-RC
           IF LK-RC = 0
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-N
                   IF WS-CODE (WS-I) > 255
                       CALL 'UFNYLKP' USING "A" WS-CODE (WS-I) WS-LN
                                            WS-LT
                       IF WS-LN >= 0
                           MOVE WS-LTO (1) TO WS-CODE (WS-I)
                       END-IF
                   END-IF
               END-PERFORM
               MOVE LK-FLAGS TO WS-FLG
               IF FUNCTION MOD (WS-FLG, 2) = 0
                   ADD 1 TO WS-FLG
               END-IF
               CALL 'UFNYNRM' USING WS-CODES-G WS-N WS-FLG LK-RC
           END-IF
           IF LK-RC = 0
               CALL 'UFNYEMT' USING WS-CODES-G WS-N LK-OUT LK-SIZE
                                    LK-OUTLEN LK-RC
           END-IF
           GOBACK.
