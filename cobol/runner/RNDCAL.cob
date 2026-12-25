      *****************************************************************
      * RNDCAL dates_calc 日付の計算（UFDCALC） の実行役
      *   関数の表（id・呼ぶプログラム・番号・引数の並び・戻り値）を
      *   持ち、引数の読み取りと戻り値の書き出しは RNDLIB.cob の RNDARG・RNDOUT が行う。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNDCAL.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-T-V.
           05  FILLER          PIC X(64)
               VALUE "dates.calc.weekday".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 1.
           05  FILLER          PIC X(8) VALUE "de".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.weekday_name".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 2.
           05  FILLER          PIC X(8) VALUE "de".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.is_weekend".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 3.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "B".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.next_weekday".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 4.
           05  FILLER          PIC X(8) VALUE "deb".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.prev_weekday".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 5.
           05  FILLER          PIC X(8) VALUE "deb".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.nth_weekday".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 6.
           05  FILLER          PIC X(8) VALUE "iiie".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.add_days".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 7.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.add_weeks".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 8.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.add_months".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 9.
           05  FILLER          PIC X(8) VALUE "die".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.add_years".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 10.
           05  FILLER          PIC X(8) VALUE "die".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.add_ymd".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 11.
           05  FILLER          PIC X(8) VALUE "diiie".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.diff_days".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 12.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.diff_weeks".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 13.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.diff_months".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 14.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.diff_years".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 15.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.diff_ymd".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 16.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "Y3".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.first_of_month".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 17.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.end_of_month".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 18.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.days_in_month".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 19.
           05  FILLER          PIC X(8) VALUE "ii".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.is_leap_year".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 20.
           05  FILLER          PIC X(8) VALUE "i".
           05  FILLER          PIC X(2) VALUE "B".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.day_of_year".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 21.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.add_year_month".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 22.
           05  FILLER          PIC X(8) VALUE "si".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.diff_year_month".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 23.
           05  FILLER          PIC X(8) VALUE "ss".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.list_year_months".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 24.
           05  FILLER          PIC X(8) VALUE "ss".
           05  FILLER          PIC X(2) VALUE "M".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.week_start".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 25.
           05  FILLER          PIC X(8) VALUE "de".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.week_end".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 26.
           05  FILLER          PIC X(8) VALUE "de".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.iso_week".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 27.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.iso_week_year".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 28.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.week_of_month".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 29.
           05  FILLER          PIC X(8) VALUE "de".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.fiscal_year".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 30.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.fiscal_year_start".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 31.
           05  FILLER          PIC X(8) VALUE "ii".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.fiscal_year_end".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 32.
           05  FILLER          PIC X(8) VALUE "ii".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.fiscal_quarter".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 33.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.quarter_start".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 34.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.quarter_end".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 35.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.fiscal_half".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 36.
           05  FILLER          PIC X(8) VALUE "di".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.overlaps".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 37.
           05  FILLER          PIC X(8) VALUE "dddd".
           05  FILLER          PIC X(2) VALUE "B".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.overlap_days".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 38.
           05  FILLER          PIC X(8) VALUE "dddd".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.list_days".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 39.
           05  FILLER          PIC X(8) VALUE "ddi".
           05  FILLER          PIC X(2) VALUE "L".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.is_valid_date".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 40.
           05  FILLER          PIC X(8) VALUE "s".
           05  FILLER          PIC X(2) VALUE "B".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.era_of".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 41.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.era_year".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 42.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.eras".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 43.
           05  FILLER          PIC X(8) VALUE SPACES.
           05  FILLER          PIC X(2) VALUE "T4".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.to_seireki".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 44.
           05  FILLER          PIC X(8) VALUE "si".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.eto_of_year".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 45.
           05  FILLER          PIC X(8) VALUE "i".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.calc.eto_of_day".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 46.
           05  FILLER          PIC X(8) VALUE "d".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.ages.school_grade".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 47.
           05  FILLER          PIC X(8) VALUE "dd".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.year_from_code".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 48.
           05  FILLER          PIC X(8) VALUE "se".
           05  FILLER          PIC X(2) VALUE "I".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.from_code".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 49.
           05  FILLER          PIC X(8) VALUE "se".
           05  FILLER          PIC X(2) VALUE "D".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.to_code".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 50.
           05  FILLER          PIC X(8) VALUE "de".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.format_with_rule".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 51.
           05  FILLER          PIC X(8) VALUE "dee".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.code_to_ymd".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 52.
           05  FILLER          PIC X(8) VALUE "se".
           05  FILLER          PIC X(2) VALUE "S".
           05  FILLER          PIC X(64)
               VALUE "dates.wareki.ymd_to_code".
           05  FILLER          PIC 9 VALUE 1.
           05  FILLER          PIC 9(3) VALUE 53.
           05  FILLER          PIC X(8) VALUE "se".
           05  FILLER          PIC X(2) VALUE "S".
       01  WS-T REDEFINES WS-T-V.
           05  WS-E            OCCURS 53 TIMES.
               10  WS-E-ID     PIC X(64).
               10  WS-E-MOD    PIC 9.
               10  WS-E-FN     PIC 9(3).
               10  WS-E-SPEC   PIC X(8).
               10  WS-E-KIND   PIC X(2).
       COPY UFDCPRM.
       01  WS-I                PIC 9(4).
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           IF RN-OP = "L"
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 53
                   CALL 'RNLID' USING RN-CTX WS-E-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "N" TO RN-FOUND
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 53
               IF RN-FN = WS-E-ID (WS-I)
                   MOVE "Y" TO RN-FOUND
                   CALL 'RNDARG' USING RN-CTX UF-DCP
                       WS-E-SPEC (WS-I)
                   IF RN-RES = 0
                       MOVE WS-E-FN (WS-I) TO DCP-FN
                       CALL 'UFDCALC' USING UF-DCP
                       CALL 'RNDOUT' USING RN-CTX UF-DCP
                           WS-E-KIND (WS-I)
                   END-IF
                   GOBACK
               END-IF
           END-PERFORM
           GOBACK.
