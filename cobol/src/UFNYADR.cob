      *****************************************************************
      * UFNYADR  名寄せ: 住所のそろえ（normalize_address）
      *   CALL 'UFNYADR' USING 入力 X(4096) 入力バイト数 S9(9)
      *                        flags S9(4)
      *                        出力 X(4096) 出力欄の大きさ S9(9)
      *                        出力バイト数 S9(9) rc S9(4)
      *   WIDTH・COMPAT・HYPHEN を必ず付けて normalize_text と同じに
      *   そろえてから、漢数字 → 算用数字、丁目・番地・番 → -、号を取る、
      *   ヶ・が → ケ、の・ノ・之 → ノ を行う。
      *   flags・rc は UFNYTXT と同じ。規則は Java 版
      *   Nayose.normalizeAddress と同じ（説明書_名寄せモジュール.md 2.6）。
      *   町字の辞書は使わない。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NAYOSE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYADR.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFNYKR.
       COPY UFNYCH.
       01  WS-T-G.
           05  WS-T            PIC 9(5) OCCURS 25000 TIMES.
       01  WS-U-G.
           05  WS-U            PIC 9(5) OCCURS 25000 TIMES.
       01  WS-TN               PIC S9(9).
       01  WS-UN               PIC S9(9).
       01  WS-POS              PIC S9(9).
       01  WS-FLG              PIC S9(4).
       01  WS-I                PIC S9(9).
       01  WS-J                PIC S9(9).
       01  WS-K                PIC S9(9).
       01  WS-C                PIC 9(5).
       01  WS-LN               PIC S9(4).
       01  WS-LT.
           05  WS-LTO          PIC 9(5) OCCURS 6 TIMES.
       01  WS-YN               PIC X.
       01  WS-CONV             PIC X.
       01  WS-HIT              PIC X.
       01  WS-DONE             PIC X.
       01  WS-P                PIC S9(9).
       01  WS-Q1               PIC 9(5).
       01  WS-Q2               PIC 9(5).
       01  WS-QN               PIC 9.
       01  WS-UL               PIC 9.
       01  WS-HASPOS           PIC X.
      *    漢数字の読み
       01  WS-KOK              PIC X.
       01  WS-KPOS             PIC X.
       01  WS-TOT              PIC S9(9).
       01  WS-CUR              PIC S9(9).
       01  WS-LAST             PIC S9(9).
       01  WS-UV               PIC S9(9).
       01  WS-DV               PIC S9(9).
       01  WS-TOT5             PIC 9(5).
       01  WS-DIG.
           05  WS-D            PIC 9(5) OCCURS 25000 TIMES.
       01  WS-DN               PIC S9(9).
       01  WS-KF               PIC S9(9).
       01  WS-KT               PIC S9(9).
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
           CALL 'UFTXDEC' USING LK-IN LK-LEN WS-T-G WS-TN WS-POS
                                LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
      *    flags に WIDTH(1) COMPAT(2) HYPHEN(32) を足す
           MOVE LK-FLAGS TO WS-FLG
           IF FUNCTION MOD (WS-FLG, 2) = 0
               ADD 1 TO WS-FLG
           END-IF
           IF FUNCTION MOD (FUNCTION INTEGER (LK-FLAGS / 2), 2) = 0
               ADD 2 TO WS-FLG
           END-IF
           IF FUNCTION MOD (FUNCTION INTEGER (LK-FLAGS / 32), 2) = 0
               ADD 32 TO WS-FLG
           END-IF
           CALL 'UFNYNRM' USING WS-T-G WS-TN WS-FLG LK-RC
           IF LK-RC = 0
               PERFORM STAGE-1
           END-IF
           IF LK-RC = 0
               PERFORM BACK-TO-T
               PERFORM STAGE-2
           END-IF
           IF LK-RC = 0
               PERFORM BACK-TO-T
               PERFORM STAGE-3
           END-IF
           IF LK-RC = 0
               CALL 'UFNYEMT' USING WS-U-G WS-UN LK-OUT LK-SIZE
                                    LK-OUTLEN LK-RC
           END-IF
           GOBACK.

      *---------------------------------------------------------------
      * 部品
      *---------------------------------------------------------------
       PUT-U.
           IF WS-UN >= 25000
               MOVE -3 TO LK-RC
           ELSE
               ADD 1 TO WS-UN
               MOVE WS-C TO WS-U (WS-UN)
           END-IF.

       BACK-TO-T.
           IF WS-UN > 0
               MOVE WS-U-G (1:WS-UN * 5) TO WS-T-G (1:WS-UN * 5)
           END-IF
           MOVE WS-UN TO WS-TN.

      *    WS-C が漢数字（〇~九・十百千）か → WS-YN
       IS-KNUM.
           MOVE "N" TO WS-YN
           IF WS-C > 255
               CALL 'UFNYLKP' USING "Q" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE "Y" TO WS-YN
               ELSE
                   CALL 'UFNYLKP' USING "U" WS-C WS-LN WS-LT
                   IF WS-LN >= 0
                       MOVE "Y" TO WS-YN
                   END-IF
               END-IF
           END-IF.

      *    WS-C が漢字か → WS-YN
       IS-KANJI.
           MOVE "N" TO WS-YN
           IF WS-C > 255
               PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > UF-NY-KR-COUNT OR WS-YN = "Y"
                   IF WS-C >= UF-NY-KR-LO (WS-K)
                      AND WS-C <= UF-NY-KR-HI (WS-K)
                       MOVE "Y" TO WS-YN
                   END-IF
               END-PERFORM
           END-IF.

      *    WS-C が の・ノ・之 か → WS-YN
       IS-NO.
           IF WS-C = UF-NY-C-NO-H OR WS-C = UF-NY-C-NO-K
              OR WS-C = UF-NY-C-NO-S
               MOVE "Y" TO WS-YN
           ELSE
               MOVE "N" TO WS-YN
           END-IF.

      *    WS-T の WS-P 字目から WS-Q1 WS-Q2（WS-QN 字）が並ぶか → WS-HIT
       HAS-LIT.
           MOVE "N" TO WS-HIT
           IF WS-P >= 1 AND WS-P + WS-QN - 1 <= WS-TN
               IF WS-T (WS-P) = WS-Q1
                   IF WS-QN = 1
                       MOVE "Y" TO WS-HIT
                   ELSE
                       IF WS-T (WS-P + 1) = WS-Q2
                           MOVE "Y" TO WS-HIT
                       END-IF
                   END-IF
               END-IF
           END-IF.

      *    WS-T (WS-KF) ~ WS-T (WS-KT) の漢数字の並びを読む。
      *    読めれば WS-KOK = "Y"、数字（ASCII）は WS-D (1~WS-DN)
       KNUM.
           MOVE "Y" TO WS-KOK
           MOVE "N" TO WS-KPOS
           MOVE 0 TO WS-DN
           PERFORM VARYING WS-K FROM WS-KF BY 1 UNTIL WS-K > WS-KT
               MOVE WS-T (WS-K) TO WS-C
               CALL 'UFNYLKP' USING "U" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE "Y" TO WS-KPOS
               END-IF
           END-PERFORM
           IF WS-KPOS = "N"
               PERFORM VARYING WS-K FROM WS-KF BY 1 UNTIL WS-K > WS-KT
                   MOVE WS-T (WS-K) TO WS-C
                   CALL 'UFNYLKP' USING "Q" WS-C WS-LN WS-LT
                   ADD 1 TO WS-DN
                   MOVE WS-LTO (1) TO WS-D (WS-DN)
               END-PERFORM
           ELSE
               MOVE 0 TO WS-TOT
               MOVE -1 TO WS-CUR
               MOVE 10000 TO WS-LAST
               PERFORM VARYING WS-K FROM WS-KF BY 1
                   UNTIL WS-K > WS-KT OR WS-KOK = "N"
                   MOVE WS-T (WS-K) TO WS-C
                   CALL 'UFNYLKP' USING "U" WS-C WS-LN WS-LT
                   IF WS-LN >= 0
                       MOVE WS-LTO (1) TO WS-UV
                       IF WS-UV >= WS-LAST
                           MOVE "N" TO WS-KOK
                       ELSE
                           IF WS-CUR = -1
                               COMPUTE WS-TOT = WS-TOT + WS-UV
                           ELSE
                               COMPUTE WS-TOT = WS-TOT + WS-CUR * WS-UV
                           END-IF
                           MOVE -1 TO WS-CUR
                           MOVE WS-UV TO WS-LAST
                       END-IF
                   ELSE
                       CALL 'UFNYLKP' USING "Q" WS-C WS-LN WS-LT
                       IF WS-CUR NOT = -1
                           MOVE "N" TO WS-KOK
                       ELSE
                           COMPUTE WS-CUR = WS-LTO (1) - 48
                       END-IF
                   END-IF
               END-PERFORM
               IF WS-KOK = "Y"
                   IF WS-CUR NOT = -1
                       ADD WS-CUR TO WS-TOT
                   END-IF
                   MOVE WS-TOT TO WS-TOT5
                   MOVE 0 TO WS-DN
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 5
                       COMPUTE WS-DV =
                           FUNCTION MOD (FUNCTION INTEGER
                               (WS-TOT5 / (10 ** (5 - WS-K))), 10)
                       IF WS-DN > 0 OR WS-DV > 0 OR WS-K = 5
                           ADD 1 TO WS-DN
                           COMPUTE WS-D (WS-DN) = WS-DV + 48
                       END-IF
                   END-PERFORM
               END-IF
           END-IF.

      *---------------------------------------------------------------
      * 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
      *---------------------------------------------------------------
       STAGE-1.
           MOVE 0 TO WS-UN
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > WS-TN OR LK-RC NOT = 0
               MOVE WS-T (WS-I) TO WS-C
               PERFORM IS-KNUM
               IF WS-YN = "Y"
                   PERFORM S1-RUN
               ELSE
                   PERFORM PUT-U
                   ADD 1 TO WS-I
               END-IF
           END-PERFORM.

       S1-RUN.
           MOVE WS-I TO WS-J
           MOVE "Y" TO WS-YN
           PERFORM UNTIL WS-J > WS-TN OR WS-YN = "N"
               MOVE WS-T (WS-J) TO WS-C
               PERFORM IS-KNUM
               IF WS-YN = "Y"
                   ADD 1 TO WS-J
               END-IF
           END-PERFORM
           MOVE "N" TO WS-CONV
      *    直前が 番の・番地の・丁目の か
           IF WS-UN >= 2
               MOVE WS-U (WS-UN) TO WS-C
               PERFORM IS-NO
               IF WS-YN = "Y"
                   IF WS-U (WS-UN - 1) = UF-NY-C-BAN
                       MOVE "Y" TO WS-CONV
                   END-IF
                   IF WS-UN >= 3
                       IF WS-U (WS-UN - 2) = UF-NY-C-DING
                          AND WS-U (WS-UN - 1) = UF-NY-C-MOKU
                           MOVE "Y" TO WS-CONV
                       END-IF
                       IF WS-U (WS-UN - 2) = UF-NY-C-BAN
                          AND WS-U (WS-UN - 1) = UF-NY-C-CHI
                           MOVE "Y" TO WS-CONV
                       END-IF
                   END-IF
               END-IF
           END-IF
           IF WS-CONV = "N"
               MOVE WS-J TO WS-P
               MOVE UF-NY-C-DING TO WS-Q1
               MOVE UF-NY-C-MOKU TO WS-Q2
               MOVE 2 TO WS-QN
               PERFORM HAS-LIT
               IF WS-HIT = "N"
                   MOVE UF-NY-C-BAN TO WS-Q1
                   MOVE UF-NY-C-CHI TO WS-Q2
                   PERFORM HAS-LIT
               END-IF
               IF WS-HIT = "N"
                   MOVE UF-NY-C-GOU TO WS-Q1
                   MOVE 1 TO WS-QN
                   PERFORM HAS-LIT
               END-IF
               IF WS-HIT = "N"
                   MOVE UF-NY-C-KAI TO WS-Q1
                   PERFORM HAS-LIT
               END-IF
               IF WS-HIT = "Y"
                   MOVE "Y" TO WS-CONV
               ELSE
                   MOVE UF-NY-C-BAN TO WS-Q1
                   PERFORM HAS-LIT
                   IF WS-HIT = "Y"
                      AND NOT (WS-J - WS-I = 1
                               AND WS-T (WS-I) = UF-NY-C-JU)
                       IF WS-J + 1 <= WS-TN
                           MOVE WS-T (WS-J + 1) TO WS-C
                           IF WS-C >= 48 AND WS-C <= 57
                               MOVE "Y" TO WS-CONV
                           ELSE
                               PERFORM IS-KNUM
                               IF WS-YN = "Y"
                                   MOVE "Y" TO WS-CONV
                               END-IF
                           END-IF
                       END-IF
                   END-IF
               END-IF
           END-IF
           IF WS-CONV = "Y"
               MOVE WS-I TO WS-KF
               COMPUTE WS-KT = WS-J - 1
               PERFORM KNUM
               IF WS-KOK = "N"
                   MOVE "N" TO WS-CONV
               END-IF
           END-IF
           IF WS-CONV = "Y"
               PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-DN
                   MOVE WS-D (WS-K) TO WS-C
                   PERFORM PUT-U
               END-PERFORM
           ELSE
               PERFORM VARYING WS-K FROM WS-I BY 1 UNTIL WS-K >= WS-J
                   MOVE WS-T (WS-K) TO WS-C
                   PERFORM PUT-U
               END-PERFORM
           END-IF
           MOVE WS-J TO WS-I.

      *---------------------------------------------------------------
      * 2. 丁目・番地・番 → -、数字の の → -、号を取る
      *---------------------------------------------------------------
       STAGE-2.
           MOVE 0 TO WS-UN
           MOVE 1 TO WS-I
           PERFORM UNTIL WS-I > WS-TN OR LK-RC NOT = 0
               MOVE WS-T (WS-I) TO WS-C
               MOVE "N" TO WS-DONE
               IF WS-I > 1
                   IF WS-T (WS-I - 1) >= 48 AND WS-T (WS-I - 1) <= 57
                       PERFORM S2-AFTER-DIGIT
                   END-IF
               END-IF
               IF WS-DONE = "N"
                   PERFORM PUT-U
                   ADD 1 TO WS-I
               END-IF
           END-PERFORM.

       S2-AFTER-DIGIT.
           MOVE 0 TO WS-UL
           MOVE WS-I TO WS-P
           MOVE UF-NY-C-DING TO WS-Q1
           MOVE UF-NY-C-MOKU TO WS-Q2
           MOVE 2 TO WS-QN
           PERFORM HAS-LIT
           IF WS-HIT = "Y"
               MOVE 2 TO WS-UL
           ELSE
               MOVE UF-NY-C-BAN TO WS-Q1
               MOVE UF-NY-C-CHI TO WS-Q2
               PERFORM HAS-LIT
               IF WS-HIT = "Y"
                   MOVE 2 TO WS-UL
               ELSE
                   MOVE 1 TO WS-QN
                   PERFORM HAS-LIT
                   IF WS-HIT = "Y"
                       MOVE 1 TO WS-UL
                   END-IF
               END-IF
           END-IF
           IF WS-UL > 0
               COMPUTE WS-J = WS-I + WS-UL
               IF WS-J <= WS-TN
                   IF WS-T (WS-J) >= 48 AND WS-T (WS-J) <= 57
                       MOVE 45 TO WS-C
                       PERFORM PUT-U
                       MOVE WS-J TO WS-I
                       MOVE "Y" TO WS-DONE
                   END-IF
               END-IF
               IF WS-DONE = "N" AND WS-J + 1 <= WS-TN
                   MOVE WS-T (WS-J) TO WS-C
                   PERFORM IS-NO
                   IF WS-YN = "Y" AND WS-T (WS-J + 1) >= 48
                      AND WS-T (WS-J + 1) <= 57
                       MOVE 45 TO WS-C
                       PERFORM PUT-U
                       COMPUTE WS-I = WS-J + 1
                       MOVE "Y" TO WS-DONE
                   END-IF
               END-IF
           END-IF
           IF WS-DONE = "N"
               MOVE WS-T (WS-I) TO WS-C
               PERFORM IS-NO
               IF WS-YN = "Y" AND WS-I + 1 <= WS-TN
                   IF WS-T (WS-I + 1) >= 48 AND WS-T (WS-I + 1) <= 57
                       MOVE 45 TO WS-C
                       PERFORM PUT-U
                       ADD 1 TO WS-I
                       MOVE "Y" TO WS-DONE
                   END-IF
               END-IF
           END-IF
           IF WS-DONE = "N"
               IF WS-T (WS-I) = UF-NY-C-GOU
                   MOVE "N" TO WS-YN
                   IF WS-I = WS-TN
                       MOVE "Y" TO WS-YN
                   ELSE
                       IF WS-T (WS-I + 1) NOT = UF-NY-C-SHI
                           PERFORM AFTER-HYPHEN
                       END-IF
                   END-IF
                   IF WS-YN = "Y"
                       ADD 1 TO WS-I
                       MOVE "Y" TO WS-DONE
                   END-IF
               END-IF
           END-IF
           MOVE WS-T (WS-I) TO WS-C.

      *    出力の末尾が「-数字」か → WS-YN
       AFTER-HYPHEN.
           MOVE "N" TO WS-YN
           MOVE WS-UN TO WS-K
           PERFORM UNTIL WS-K < 1
               OR WS-U (WS-K) < 48 OR WS-U (WS-K) > 57
               SUBTRACT 1 FROM WS-K
           END-PERFORM
           IF WS-K > 0
               IF WS-U (WS-K) = 45
                   MOVE "Y" TO WS-YN
               END-IF
           END-IF.

      *---------------------------------------------------------------
      * 3. ヶ・が → ケ、の・ノ・之 → ノ（漢字にはさまれたとき）
      *---------------------------------------------------------------
       STAGE-3.
           MOVE 0 TO WS-UN
           PERFORM VARYING WS-I FROM 1 BY 1
               UNTIL WS-I > WS-TN OR LK-RC NOT = 0
               MOVE WS-T (WS-I) TO WS-C
               MOVE "N" TO WS-DONE
               MOVE "N" TO WS-HASPOS
               IF WS-C = UF-NY-C-KE-S
                   MOVE UF-NY-C-KE-L TO WS-C
               ELSE
                   IF WS-C = UF-NY-C-GA OR WS-C = UF-NY-C-NO-H
                      OR WS-C = UF-NY-C-NO-K OR WS-C = UF-NY-C-NO-S
                       PERFORM S3-CHECK
                   END-IF
               END-IF
               PERFORM PUT-U
           END-PERFORM.

      *    WS-C（が・の・ノ・之）の前後が漢字なら置き換える
       S3-CHECK.
           MOVE WS-C TO WS-P
           MOVE "N" TO WS-DONE
           IF WS-I > 1 AND WS-I < WS-TN
               MOVE WS-T (WS-I - 1) TO WS-C
               PERFORM IS-KANJI
               IF WS-YN = "Y"
                   MOVE WS-T (WS-I + 1) TO WS-C
                   PERFORM IS-KANJI
                   IF WS-YN = "Y"
                       MOVE "Y" TO WS-DONE
                   END-IF
               END-IF
           END-IF
           IF WS-DONE = "Y"
               IF WS-P = UF-NY-C-GA
                   MOVE UF-NY-C-KE-L TO WS-C
               ELSE
                   MOVE UF-NY-C-NO-K TO WS-C
               END-IF
           ELSE
               MOVE WS-P TO WS-C
           END-IF.
