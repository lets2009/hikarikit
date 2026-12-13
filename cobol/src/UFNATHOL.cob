      *****************************************************************
      * UFNATHOL  国民の祝日の名称（振替休日・国民の休日を除く）
      *   CALL 'UFNATHOL' USING 日付 9(8) 名称 X(40)
      *   祝日でなければ名称は空白。1955~2099 年で呼ぶこと
      *   （UFHOLNAM から使う内部用。範囲の検査はしない）
      *   名称はソースの文字コードのまま返す（UTF-8 版は UTF-8、cobol/sjis/ 版は Shift_JIS）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNATHOL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-Y                PIC 9(4).
       01  WS-MD               PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-NN               PIC 9.
       01  WS-NM               PIC 9(2).
       01  WS-W1               PIC 9.
       01  WS-KEY              PIC 9(8).
       01  WS-SER              PIC S9(9).
       01  WS-RC2              PIC S9(4).
       01  WS-T                PIC S9(5).
       01  WS-Q                PIC S9(5).
       01  WS-EQ               PIC S9(3)V9(6).
       01  WS-EQI              PIC S9(3).
       LINKAGE SECTION.
       01  LK-DATE             PIC 9(8).
       01  LK-NAME             PIC X(40).
       PROCEDURE DIVISION USING LK-DATE LK-NAME.
       MAIN-PARA.
           MOVE SPACES TO LK-NAME
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
           EVALUATE WS-M
           WHEN 1
               EVALUATE TRUE
               WHEN WS-D = 1
                   MOVE "元日" TO LK-NAME
               WHEN WS-Y <= 1999 AND WS-D = 15
                   MOVE "成人の日" TO LK-NAME
               WHEN WS-Y >= 2000
                   MOVE 2 TO WS-NN
                   PERFORM NTH-MONDAY
                   IF WS-D = WS-NM
                       MOVE "成人の日" TO LK-NAME
                   END-IF
               END-EVALUATE
           WHEN 2
               EVALUATE TRUE
               WHEN WS-D = 11 AND WS-Y >= 1967
                   MOVE "建国記念の日" TO LK-NAME
               WHEN WS-D = 23 AND WS-Y >= 2020
                   MOVE "天皇誕生日" TO LK-NAME
               WHEN WS-Y = 1989 AND WS-D = 24
                   MOVE "大喪の礼" TO LK-NAME
               END-EVALUATE
           WHEN 3
               PERFORM VERNAL-EQUINOX
               IF WS-D = WS-EQI
                   MOVE "春分の日" TO LK-NAME
               END-IF
           WHEN 4
               EVALUATE TRUE
               WHEN WS-D = 29 AND WS-Y <= 1988
                   MOVE "天皇誕生日" TO LK-NAME
               WHEN WS-D = 29 AND WS-Y <= 2006
                   MOVE "みどりの日" TO LK-NAME
               WHEN WS-D = 29
                   MOVE "昭和の日" TO LK-NAME
               WHEN WS-Y = 1959 AND WS-D = 10
                   MOVE "結婚の儀" TO LK-NAME
               END-EVALUATE
           WHEN 5
               EVALUATE TRUE
               WHEN WS-D = 3
                   MOVE "憲法記念日" TO LK-NAME
               WHEN WS-D = 4 AND WS-Y >= 2007
                   MOVE "みどりの日" TO LK-NAME
               WHEN WS-D = 5
                   MOVE "こどもの日" TO LK-NAME
               WHEN WS-Y = 2019 AND WS-D = 1
                   MOVE "休日（祝日扱い）" TO LK-NAME
               END-EVALUATE
           WHEN 6
               IF WS-Y = 1993 AND WS-D = 9
                   MOVE "結婚の儀" TO LK-NAME
               END-IF
           WHEN 7
               EVALUATE TRUE
               WHEN WS-Y = 2020 AND WS-D = 23
                   MOVE "海の日" TO LK-NAME
               WHEN WS-Y = 2020 AND WS-D = 24
                   MOVE "スポーツの日" TO LK-NAME
               WHEN WS-Y = 2021 AND WS-D = 22
                   MOVE "海の日" TO LK-NAME
               WHEN WS-Y = 2021 AND WS-D = 23
                   MOVE "スポーツの日" TO LK-NAME
               WHEN WS-Y = 2020 OR WS-Y = 2021
                   CONTINUE
               WHEN WS-Y >= 1996 AND WS-Y <= 2002 AND WS-D = 20
                   MOVE "海の日" TO LK-NAME
               WHEN WS-Y >= 2003
                   MOVE 3 TO WS-NN
                   PERFORM NTH-MONDAY
                   IF WS-D = WS-NM
                       MOVE "海の日" TO LK-NAME
                   END-IF
               END-EVALUATE
           WHEN 8
               EVALUATE TRUE
               WHEN WS-Y = 2020 AND WS-D = 10
                   MOVE "山の日" TO LK-NAME
               WHEN WS-Y = 2021 AND WS-D = 8
                   MOVE "山の日" TO LK-NAME
               WHEN WS-Y = 2020 OR WS-Y = 2021
                   CONTINUE
               WHEN WS-Y >= 2016 AND WS-D = 11
                   MOVE "山の日" TO LK-NAME
               END-EVALUATE
           WHEN 9
               PERFORM AUTUMNAL-EQUINOX
               EVALUATE TRUE
               WHEN WS-D = WS-EQI
                   MOVE "秋分の日" TO LK-NAME
               WHEN WS-Y >= 1966 AND WS-Y <= 2002 AND WS-D = 15
                   MOVE "敬老の日" TO LK-NAME
               WHEN WS-Y >= 2003
                   MOVE 3 TO WS-NN
                   PERFORM NTH-MONDAY
                   IF WS-D = WS-NM
                       MOVE "敬老の日" TO LK-NAME
                   END-IF
               END-EVALUATE
           WHEN 10
               EVALUATE TRUE
               WHEN WS-Y = 2020 OR WS-Y = 2021
                   CONTINUE
               WHEN WS-Y >= 1966 AND WS-Y <= 1999 AND WS-D = 10
                   MOVE "体育の日" TO LK-NAME
               WHEN WS-Y = 2019 AND WS-D = 22
                   MOVE "休日（祝日扱い）" TO LK-NAME
               WHEN WS-Y >= 2000
                   MOVE 2 TO WS-NN
                   PERFORM NTH-MONDAY
                   IF WS-D = WS-NM
                       EVALUATE TRUE
                       WHEN WS-Y <= 2018
                           MOVE "体育の日" TO LK-NAME
                       WHEN WS-Y = 2019
                           MOVE "体育の日（スポーツの日）"
                               TO LK-NAME
                       WHEN OTHER
                           MOVE "スポーツの日" TO LK-NAME
                       END-EVALUATE
                   END-IF
               END-EVALUATE
           WHEN 11
               EVALUATE TRUE
               WHEN WS-D = 3
                   MOVE "文化の日" TO LK-NAME
               WHEN WS-D = 23
                   MOVE "勤労感謝の日" TO LK-NAME
               WHEN WS-Y = 1990 AND WS-D = 12
                   MOVE "即位礼正殿の儀" TO LK-NAME
               END-EVALUATE
           WHEN 12
               IF WS-D = 23 AND WS-Y >= 1989 AND WS-Y <= 2018
                   MOVE "天皇誕生日" TO LK-NAME
               END-IF
           WHEN OTHER
               CONTINUE
           END-EVALUATE
           GOBACK.

      *    第 WS-NN 月曜日の日 → WS-NM
       NTH-MONDAY.
           COMPUTE WS-KEY = WS-Y * 10000 + WS-M * 100 + 1
           CALL 'UFDCORD' USING WS-KEY WS-SER WS-RC2
           COMPUTE WS-W1 = FUNCTION MOD (WS-SER, 7)
           COMPUTE WS-NM = 1 + FUNCTION MOD (8 - WS-W1, 7)
                         + (WS-NN - 1) * 7.

      *    春分日・秋分日の近似式。(y-1983)/4 等は 0 方向への切り捨て。
      *    DIVIDE ... GIVING は小数を切り捨てて整数欄に入れる。
       VERNAL-EQUINOX.
           IF WS-Y <= 1979
               COMPUTE WS-T = WS-Y - 1983
               DIVIDE WS-T BY 4 GIVING WS-Q
               COMPUTE WS-EQ = 20.8357
                             + 0.242194 * (WS-Y - 1980) - WS-Q
           ELSE
               COMPUTE WS-T = WS-Y - 1980
               DIVIDE WS-T BY 4 GIVING WS-Q
               COMPUTE WS-EQ = 20.8431
                             + 0.242194 * (WS-Y - 1980) - WS-Q
           END-IF
           MOVE WS-EQ TO WS-EQI.

       AUTUMNAL-EQUINOX.
           IF WS-Y <= 1979
               COMPUTE WS-T = WS-Y - 1983
               DIVIDE WS-T BY 4 GIVING WS-Q
               COMPUTE WS-EQ = 23.2588
                             + 0.242194 * (WS-Y - 1980) - WS-Q
           ELSE
               COMPUTE WS-T = WS-Y - 1980
               DIVIDE WS-T BY 4 GIVING WS-Q
               COMPUTE WS-EQ = 23.2488
                             + 0.242194 * (WS-Y - 1980) - WS-Q
           END-IF
           MOVE WS-EQ TO WS-EQI.
