      *****************************************************************
      * UFPAYDT  締め日・支払日の計算
      *   CALL 'UFPAYDT' USING UF-CAL 取引日 9(8) 締め日 S9(4)
      *                        何か月後 S9(4) 支払日 S9(4)
      *                        寄せ方 9(1) 結果 9(8) 戻り S9(4)
      *   締め日・支払日は 1〜31。0 か 99 は月末（日数を超えても月末）
      *   何か月後：0=当月 1=翌月 2=翌々月（最大 120）。
      *   寄せ方は UFBDADJ と同じ。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-DATE-0009
      *   rc -1 : HK-DATE-0002
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFPAYDT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-Y                PIC 9(4).
       01  WS-M                PIC 9(2).
       01  WS-D                PIC 9(2).
       01  WS-MD               PIC 9(4).
       01  WS-CY               PIC 9(5).
       01  WS-CM               PIC 9(2).
       01  WS-DIM              PIC 9(2).
       01  WS-CLOSE            PIC 9(2).
       01  WS-PD               PIC 9(2).
       01  WS-IDX              PIC 9(7).
       01  WS-PY               PIC 9(5).
       01  WS-PM               PIC 9(2).
       01  WS-PY4              PIC 9(4).
       01  WS-RC2              PIC S9(4).
       01  WS-DATE             PIC 9(8).
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-DATE             PIC 9(8).
       01  LK-CLOSING          PIC S9(4).
       01  LK-MONTHS           PIC S9(4).
       01  LK-PAYDAY           PIC S9(4).
       01  LK-ADJUST           PIC 9(1).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-DATE LK-CLOSING LK-MONTHS
                                LK-PAYDAY LK-ADJUST LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-CLOSING < 0 OR LK-PAYDAY < 0 OR LK-MONTHS < 0
              OR LK-MONTHS > 120
              OR (LK-CLOSING > 31 AND LK-CLOSING NOT = 99)
              OR (LK-PAYDAY > 31 AND LK-PAYDAY NOT = 99)
               MOVE "HK-DATE-0009" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           DIVIDE LK-DATE BY 10000 GIVING WS-Y REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-D
      *    締めの月を決める
           CALL 'UFDIM' USING WS-Y WS-M WS-DIM WS-RC2
           IF LK-CLOSING = 0 OR LK-CLOSING > WS-DIM
               MOVE WS-DIM TO WS-CLOSE
           ELSE
               MOVE LK-CLOSING TO WS-CLOSE
           END-IF
           MOVE WS-Y TO WS-CY
           MOVE WS-M TO WS-CM
           IF WS-D > WS-CLOSE
               ADD 1 TO WS-CM
               IF WS-CM > 12
                   MOVE 1 TO WS-CM
                   ADD 1 TO WS-CY
               END-IF
           END-IF
      *    支払いの月と日
           COMPUTE WS-IDX = WS-CY * 12 + (WS-CM - 1) + LK-MONTHS
           DIVIDE WS-IDX BY 12 GIVING WS-PY REMAINDER WS-PM
           ADD 1 TO WS-PM
           IF WS-PY > 9999
               MOVE "HK-DATE-0002" TO UF-LAST-ERROR-CODE
               MOVE -1 TO LK-RC
               GOBACK
           END-IF
           MOVE WS-PY TO WS-PY4
           CALL 'UFDIM' USING WS-PY4 WS-PM WS-DIM WS-RC2
           IF LK-PAYDAY = 0 OR LK-PAYDAY > WS-DIM
               MOVE WS-DIM TO WS-PD
           ELSE
               MOVE LK-PAYDAY TO WS-PD
           END-IF
           COMPUTE WS-DATE = WS-PY4 * 10000 + WS-PM * 100 + WS-PD
           CALL 'UFBDADJ' USING UF-CAL WS-DATE LK-ADJUST LK-OUT LK-RC
           GOBACK.
