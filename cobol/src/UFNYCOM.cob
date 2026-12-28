      *****************************************************************
      * UFNYCOM  名寄せ: 会社・法人名のそろえ（normalize_company）
      *   CALL 'UFNYCOM' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        flags S9(4) corp_mode S9(4)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   corp_mode: 0 そのまま / 1 法人格を取り除く
      *              2 統一表記（種類ごとの正式名。前なら 正式名 + 本体、
      *                後ろなら 本体 + 正式名）
      *   corp_mode が 1・2 のときは、法人格を見つけるために先に
      *   COMPAT・WIDTH・KANJI をかける（flags に無くても本体に反映）。
      *   flags は UFNYTXT と同じ。
      *   rc  0 正常 / -1 大きさが 0~4096 でない
      *       -2 flags が 0~255 でない・corp_mode が 0~2 でない
      *       -3 出力欄が足りない / -4 不正な Shift_JIS のバイト並び
      *   規則は Java 版 Nayose.normalizeCompany と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NAYOSE-0001 HK-COM-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYCOM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFNYCRP.
       01  WS-CODES-G.
           05  WS-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-N                PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-BODY-G.
           05  WS-BODY         PIC 9(5) OCCURS 25000 TIMES.
       01  WS-BN               PIC S9(9).
       01  WS-TYPE             PIC 9(2).
       01  WS-PS               PIC 9(1).
       01  WS-FI               PIC S9(9).
       01  WS-FK               PIC S9(9).
       01  WS-FOUND            PIC X.
       01  WS-I                PIC S9(9).
       LINKAGE SECTION.
       01  LK-IN               PIC X(4096).
       01  LK-LEN              PIC S9(9).
       01  LK-FLAGS            PIC S9(4).
       01  LK-MODE             PIC S9(4).
       01  LK-OUT              PIC X(4096).
       01  LK-SIZE             PIC S9(9).
       01  LK-OUTLEN           PIC S9(9).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-IN LK-LEN LK-FLAGS LK-MODE LK-OUT
                                LK-SIZE LK-OUTLEN LK-RC.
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
           IF LK-MODE < 0 OR LK-MODE > 2
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-CODES-G WS-N WS-POS
                                LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           IF LK-MODE = 0
               CALL 'UFNYNRM' USING WS-CODES-G WS-N LK-FLAGS LK-RC
               IF LK-RC = 0
                   CALL 'UFNYEMT' USING WS-CODES-G WS-N LK-OUT LK-SIZE
                                        LK-OUTLEN LK-RC
               END-IF
               GOBACK
           END-IF
           CALL 'UFNYCPC' USING WS-CODES-G WS-N WS-TYPE WS-PS
                                WS-BODY-G WS-BN LK-RC
           IF LK-RC = 0 AND LK-MODE = 2 AND WS-TYPE NOT = 0
               PERFORM ADD-FORMAL
           END-IF
           IF LK-RC = 0
               CALL 'UFNYNRM' USING WS-BODY-G WS-BN LK-FLAGS LK-RC
           END-IF
           IF LK-RC = 0
               CALL 'UFNYEMT' USING WS-BODY-G WS-BN LK-OUT LK-SIZE
                                    LK-OUTLEN LK-RC
           END-IF
           GOBACK.

      *    正式名を、前なら本体の前に、後ろなら本体の後ろに足す
       ADD-FORMAL.
           MOVE "N" TO WS-FOUND
           PERFORM VARYING WS-FI FROM 1 BY 1
               UNTIL WS-FI > UF-NY-FM-COUNT OR WS-FOUND = "Y"
               IF UF-NY-FM-ID (WS-FI) = WS-TYPE
                   MOVE "Y" TO WS-FOUND
               END-IF
           END-PERFORM
           IF WS-FOUND = "Y"
               SUBTRACT 1 FROM WS-FI
               IF WS-BN + UF-NY-FM-LEN (WS-FI) > 25000
                   MOVE -3 TO LK-RC
               ELSE
                   IF WS-PS = 1
      *                本体を正式名の長さだけ後ろへずらす
                       PERFORM VARYING WS-I FROM WS-BN BY -1
                           UNTIL WS-I < 1
                           MOVE WS-BODY (WS-I)
                               TO WS-BODY (WS-I + UF-NY-FM-LEN (WS-FI))
                       END-PERFORM
                       PERFORM VARYING WS-FK FROM 1 BY 1
                           UNTIL WS-FK > UF-NY-FM-LEN (WS-FI)
                           MOVE UF-NY-FM-CODE (WS-FI WS-FK)
                               TO WS-BODY (WS-FK)
                       END-PERFORM
                   ELSE
                       PERFORM VARYING WS-FK FROM 1 BY 1
                           UNTIL WS-FK > UF-NY-FM-LEN (WS-FI)
                           MOVE UF-NY-FM-CODE (WS-FI WS-FK)
                               TO WS-BODY (WS-BN + WS-FK)
                       END-PERFORM
                   END-IF
                   ADD UF-NY-FM-LEN (WS-FI) TO WS-BN
               END-IF
           END-IF.
