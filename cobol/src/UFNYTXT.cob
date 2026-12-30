      *****************************************************************
      * UFNYTXT  名寄せ: 汎用のそろえ（normalize_text）
      *   CALL 'UFNYTXT' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        flags S9(4)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   flags は足し合わせる: 1=WIDTH 2=COMPAT 4=KANJI 8=SPACE
      *   16=CASE 32=HYPHEN 64=SYMBOL 128=KANA_LOOSE（63=標準 255=全部）。
      *   文字は Shift_JIS（CP932）。CP932 に無い字は扱わない。
      *   出力の余りは空白で埋める。
      *   rc  0 正常 / -1 大きさが 0~4096 でない
      *       -2 flags が 0~255 でない / -3 出力欄が足りない
      *       -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 Nayose.normalizeText と同じ（説明書_名寄せモジュール.md）。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NAYOSE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYTXT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-CODES-G.
           05  WS-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-POS              PIC S9(9).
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
               CALL 'UFNYNRM' USING WS-CODES-G WS-N LK-FLAGS LK-RC
           END-IF
           IF LK-RC = 0
               CALL 'UFNYEMT' USING WS-CODES-G WS-N LK-OUT LK-SIZE
                                    LK-OUTLEN LK-RC
           END-IF
           GOBACK.
