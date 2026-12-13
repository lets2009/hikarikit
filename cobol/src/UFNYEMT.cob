      *****************************************************************
      * UFNYEMT  名寄せ: 符号の並びを Shift_JIS の出力欄に書く（下請け）
      *   CALL 'UFNYEMT' USING 符号表 9(5) OCCURS 25000 字数 S9(9)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   出力の余りは空白で埋める。rc 0 正常 / -3 出力欄が足りない /
      *   -5 CP932 に無い字（ヷ・ヺ）が残った（対応外）
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYEMT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                PIC S9(9).
       LINKAGE SECTION.
       01  LK-CODES-G.
           05  LK-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  LK-N                PIC S9(9).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-CODES-G LK-N LK-OUT LK-SIZE
                                LK-OUTLEN LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUTLEN
           MOVE 0 TO LK-RC
           IF LK-SIZE > 0
               MOVE SPACES TO LK-OUT (1:LK-SIZE)
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > LK-N OR LK-RC NOT = 0
      *        内部だけの符号（ヷ・ヺ。CP932 に無い）は書けない
               IF LK-CODE (WS-I) >= 70000
                   MOVE -5 TO LK-RC
                   EXIT PERFORM
               END-IF
               CALL 'UFTXPUT' USING LK-OUT LK-SIZE LK-OUTLEN
                                    LK-CODE (WS-I) LK-RC
           END-PERFORM
           GOBACK.
