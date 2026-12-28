      *****************************************************************
      * UFBDADJ  休みの日を営業日に寄せる
      *   CALL 'UFBDADJ' USING UF-CAL 日付 9(8) 寄せ方 9(1)
      *                        結果 9(8) 戻り S9(4)
      *   寄せ方 0=寄せない 1=翌営業日 2=前営業日
      *          3=翌営業日（月をまたぐなら前営業日）
      *          4=前営業日（月をまたぐなら翌営業日）
      *   営業日ならそのまま返す。
      *
      * エラー番号（UF-LAST-ERROR-CODE。失敗のとき入る。成功では変わらない）
      *   rc -2 : HK-COM-0001
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFBDADJ.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-NEW              PIC 9(8).
       01  WS-FLAG             PIC 9.
       01  WS-STEP             PIC S9(1).
       01  WS-MD               PIC 9(6).
       01  WS-M                PIC 9(2).
       01  WS-NM               PIC 9(2).
       01  WS-TMP              PIC 9(6).
       LINKAGE SECTION.
       COPY UFCAL.
       01  LK-DATE             PIC 9(8).
       01  LK-MODE             PIC 9(1).
       01  LK-OUT              PIC 9(8).
       01  LK-RC               PIC S9(4).
       PROCEDURE DIVISION USING UF-CAL LK-DATE LK-MODE LK-OUT LK-RC.
       MAIN-PARA.
           MOVE 0 TO LK-OUT
           CALL 'UFDVALID' USING LK-DATE LK-RC
           IF LK-RC NOT = 0
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
           IF LK-MODE > 4
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               MOVE -2 TO LK-RC
               GOBACK
           END-IF
      *    寄せない（0）なら祝日の表を引かずにそのまま返す
           IF LK-MODE = 0
               MOVE LK-DATE TO LK-OUT
               MOVE 0 TO LK-RC
               GOBACK
           END-IF
           CALL 'UFBDAY' USING UF-CAL LK-DATE WS-FLAG LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
           IF WS-FLAG = 1
               MOVE LK-DATE TO LK-OUT
               GOBACK
           END-IF
           DIVIDE LK-DATE BY 10000 GIVING WS-TMP REMAINDER WS-MD
           DIVIDE WS-MD BY 100 GIVING WS-M REMAINDER WS-TMP
           MOVE LK-DATE TO WS-NEW
           IF LK-MODE = 1 OR LK-MODE = 3
               MOVE 1 TO WS-STEP
           ELSE
               MOVE -1 TO WS-STEP
           END-IF
           CALL 'UFBDSTEP' USING UF-CAL WS-NEW WS-STEP LK-RC
           IF LK-RC NOT = 0
               GOBACK
           END-IF
      *    月をまたぐときは逆向きに探し直す（寄せ方 3・4）
           IF LK-MODE = 3 OR LK-MODE = 4
               DIVIDE WS-NEW BY 10000 GIVING WS-TMP REMAINDER WS-MD
               DIVIDE WS-MD BY 100 GIVING WS-NM REMAINDER WS-TMP
               IF WS-NM NOT = WS-M
                   MOVE LK-DATE TO WS-NEW
                   COMPUTE WS-STEP = 0 - WS-STEP
                   CALL 'UFBDSTEP' USING UF-CAL WS-NEW WS-STEP LK-RC
                   IF LK-RC NOT = 0
                       GOBACK
                   END-IF
               END-IF
           END-IF
           MOVE WS-NEW TO LK-OUT
           MOVE 0 TO LK-RC
           GOBACK.
