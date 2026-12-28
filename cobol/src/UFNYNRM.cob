      *****************************************************************
      * UFNYNRM  名寄せ: 汎用のそろえ（符号の並びのまま。下請け）
      *   CALL 'UFNYNRM' USING 符号表 9(5) OCCURS 25000 字数 S9(9)
      *                        flags S9(4) rc S9(4)
      *   符号表を直接書き換える（字数も変わる）。順番は
      *   COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL
      *   → SPACE → CASE。規則は Java 版 Nayose.normalizeText と同じ。
      *   rc  0 正常 / -2 flags が 0~255 でない
      *       -3 途中の字数が 25000 を超えた
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-NAYOSE-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYNRM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-B-G.
           05  WS-B            PIC 9(5) OCCURS 25000 TIMES.
       01  WS-BN               PIC S9(9).
       01  WS-I                PIC S9(9).
       01  WS-C                PIC 9(5).
       01  WS-M                PIC 9(5).
       01  WS-LN               PIC S9(4).
       01  WS-LT.
           05  WS-LTO          PIC 9(5) OCCURS 6 TIMES.
       01  WS-K                PIC S9(4).
       01  WS-FL               PIC S9(9).
       01  WS-BITS.
           05  WS-BIT          PIC 9 OCCURS 8 TIMES.
       01  WS-DONE             PIC X.
       01  WS-HIRA             PIC X.
       LINKAGE SECTION.
       01  LK-CODES-G.
           05  LK-CODE         PIC 9(5) OCCURS 25000 TIMES.
       01  LK-N                PIC S9(9).
       01  LK-FLAGS            PIC S9(4).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING LK-CODES-G LK-N LK-FLAGS LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-RC
           IF LK-FLAGS < 0 OR LK-FLAGS > 255
               MOVE "HK-NAYOSE-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           MOVE LK-FLAGS TO WS-FL
           PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 8
               DIVIDE WS-FL BY 2 GIVING WS-FL REMAINDER WS-BIT (WS-K)
           END-PERFORM
      *    WS-BIT: 1=WIDTH 2=COMPAT 3=KANJI 4=SPACE 5=CASE 6=HYPHEN
      *            7=SYMBOL 8=KANA_LOOSE
           IF WS-BIT (2) = 1 AND LK-RC = 0
               PERFORM DO-COMPAT
           END-IF
           IF WS-BIT (1) = 1 AND LK-RC = 0
               PERFORM DO-WIDTH
           END-IF
           IF WS-BIT (3) = 1 AND LK-RC = 0
               PERFORM DO-KANJI
           END-IF
           IF WS-BIT (6) = 1 AND LK-RC = 0
               PERFORM DO-HYPHEN
           END-IF
           IF WS-BIT (8) = 1 AND LK-RC = 0
               PERFORM DO-LOOSE
           END-IF
           IF WS-BIT (7) = 1 AND LK-RC = 0
               PERFORM DO-SET-Y
           END-IF
           IF WS-BIT (4) = 1 AND LK-RC = 0
               PERFORM DO-SET-X
           END-IF
           IF WS-BIT (5) = 1 AND LK-RC = 0
               PERFORM DO-CASE
           END-IF
           GOBACK.

      *    出力に WS-C を 1 字足す
       PUT-C.
           IF WS-BN >= 25000
               MOVE -3 TO LK-RC
           ELSE
               ADD 1 TO WS-BN
               MOVE WS-C TO WS-B (WS-BN)
           END-IF.

      *    出力を符号表に書き戻す
       PUT-BACK.
           IF LK-RC = 0
               IF WS-BN > 0
                   MOVE WS-B-G (1:WS-BN * 5) TO LK-CODES-G (1:WS-BN * 5)
               END-IF
               MOVE WS-BN TO LK-N
           END-IF.

       DO-COMPAT.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               MOVE -1 TO WS-LN
               IF WS-C > 255
                   CALL 'UFNYLKP' USING "C" WS-C WS-LN WS-LT
               END-IF
               IF WS-LN < 0
                   PERFORM PUT-C
               ELSE
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > WS-LN
                       MOVE WS-LTO (WS-K) TO WS-C
                       PERFORM PUT-C
                   END-PERFORM
               END-IF
           END-PERFORM
           PERFORM PUT-BACK.

       DO-WIDTH.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               MOVE "N" TO WS-DONE
               IF WS-C > 255
                   CALL 'UFNYLKP' USING "W" WS-C WS-LN WS-LT
                   IF WS-LN >= 0
                       MOVE WS-LTO (1) TO WS-C
                       MOVE "Y" TO WS-DONE
                   END-IF
               ELSE
                   IF WS-C > 160 AND WS-C < 224
                       PERFORM NARROW-ONE
                   END-IF
               END-IF
               IF WS-DONE NOT = "C"
                   PERFORM PUT-C
               END-IF
           END-PERFORM
           PERFORM PUT-BACK.

      *    半角カナ・記号 → 全角。ﾞ ﾟ は直前の字と合成できれば合成
       NARROW-ONE.
           CALL 'UFNYLKP' USING "N" WS-C WS-LN WS-LT
           IF WS-LN >= 0
               MOVE WS-LTO (1) TO WS-M
               IF (WS-C = 222 OR WS-C = 223) AND WS-BN > 0
                   IF WS-C = 222
                       CALL 'UFNYLKP' USING "D" WS-B (WS-BN) WS-LN
                                            WS-LT
                   ELSE
                       CALL 'UFNYLKP' USING "P" WS-B (WS-BN) WS-LN
                                            WS-LT
                   END-IF
                   IF WS-LN >= 0
                       MOVE WS-LTO (1) TO WS-B (WS-BN)
                       MOVE "C" TO WS-DONE
                   END-IF
      *            ワ・ヲ + ﾞ は ヷ・ヺ（CP932 に無い字なので、内部だけの
      *            符号 70001・70002 にする。そろえたあとに残れば出力は
      *            対応外 UFNYEMT）
                   IF WS-DONE NOT = "C" AND WS-C = 222
                       IF WS-B (WS-BN) = 33679
                           MOVE 70001 TO WS-B (WS-BN)
                           MOVE "C" TO WS-DONE
                       ELSE
                           IF WS-B (WS-BN) = 33682
                               MOVE 70002 TO WS-B (WS-BN)
                               MOVE "C" TO WS-DONE
                           END-IF
                       END-IF
                   END-IF
               END-IF
               IF WS-DONE NOT = "C"
                   MOVE WS-M TO WS-C
               END-IF
           END-IF.

       DO-KANJI.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               IF WS-C > 255
                   CALL 'UFNYLKP' USING "K" WS-C WS-LN WS-LT
                   IF WS-LN >= 0
                       MOVE WS-LTO (1) TO WS-C
                   END-IF
               END-IF
               PERFORM PUT-C
           END-PERFORM
           PERFORM PUT-BACK.

      *    ハイフン類: 直前（変換後）がかななら ー、でなければ -
       DO-HYPHEN.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               CALL 'UFNYLKP' USING "Z" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE 45 TO WS-C
                   IF WS-BN > 0
                       CALL 'UFNYLKP' USING "J" WS-B (WS-BN) WS-LN
                                            WS-LT
                       IF WS-LN >= 0
                           MOVE 33115 TO WS-C
                       END-IF
                   END-IF
               END-IF
               PERFORM PUT-C
           END-PERFORM
           PERFORM PUT-BACK.

      *    カナのゆれ: 長音と単独の濁点・半濁点は取り除く。
      *    ひらがなにも同じ規則を当て、ひらがなのまま
       DO-LOOSE.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               IF WS-C NOT = 33115 AND WS-C NOT = 33098
                  AND WS-C NOT = 33099
                   PERFORM LOOSE-ONE
                   PERFORM PUT-C
               END-IF
           END-PERFORM
           PERFORM PUT-BACK.

       LOOSE-ONE.
           MOVE "N" TO WS-HIRA
      *    ヷ・ヺ（内部の符号）のかな寄せ: first で バ・ボ → voice で ハ・ホ
           IF WS-C = 70001
               MOVE 33647 TO WS-C
           END-IF
           IF WS-C = 70002
               MOVE 33659 TO WS-C
           END-IF
           IF WS-C > 255
               CALL 'UFNYLKP' USING "A" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE WS-LTO (1) TO WS-C
                   MOVE "Y" TO WS-HIRA
               END-IF
               CALL 'UFNYLKP' USING "F" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE WS-LTO (1) TO WS-C
               END-IF
               CALL 'UFNYLKP' USING "S" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE WS-LTO (1) TO WS-C
               END-IF
               CALL 'UFNYLKP' USING "V" WS-C WS-LN WS-LT
               IF WS-LN >= 0
                   MOVE WS-LTO (1) TO WS-C
               END-IF
               IF WS-HIRA = "Y"
                   CALL 'UFNYLKP' USING "B" WS-C WS-LN WS-LT
                   IF WS-LN >= 0
                       MOVE WS-LTO (1) TO WS-C
                   END-IF
               END-IF
           END-IF.

      *    SYMBOL（記号）を取り除く
       DO-SET-Y.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               CALL 'UFNYLKP' USING "Y" WS-C WS-LN WS-LT
               IF WS-LN < 0
                   PERFORM PUT-C
               END-IF
           END-PERFORM
           PERFORM PUT-BACK.

      *    SPACE（空白）を取り除く
       DO-SET-X.
           MOVE 0 TO WS-BN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               CALL 'UFNYLKP' USING "X" WS-C WS-LN WS-LT
               IF WS-LN < 0
                   PERFORM PUT-C
               END-IF
           END-PERFORM
           PERFORM PUT-BACK.

      *    a~z と 全角 ａ~ｚ（0x8281~0x829A）を大文字に
       DO-CASE.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > LK-N
               MOVE LK-CODE (WS-I) TO WS-C
               IF WS-C >= 97 AND WS-C <= 122
                   SUBTRACT 32 FROM WS-C
                   MOVE WS-C TO LK-CODE (WS-I)
               ELSE
                   IF WS-C >= 33409 AND WS-C <= 33434
                       SUBTRACT 33 FROM WS-C
                       MOVE WS-C TO LK-CODE (WS-I)
                   END-IF
               END-IF
           END-PERFORM.
