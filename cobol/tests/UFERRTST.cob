      *****************************************************************
      * UFERRTST  エラー番号（UF-LAST-ERROR-CODE）のテスト
      *
      *   ./build/uferrtst [何か]
      *
      *   失敗のあとに UF-LAST-ERROR-CODE（copy/UFERRCD.cpy）から番号が
      *   取れること、成功した呼び出しでは変わらないこと（内側の失敗を
      *   無視して成功で返す部品も含む）、部品が失敗を言い換えるとき
      *   手本の番号になることを確かめる。
      *   失敗があれば表示して RETURN-CODE 1 で終わる。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFERRTST.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-PASS             PIC 9(4) VALUE 0.
       01  WS-FAIL             PIC 9(4) VALUE 0.
       01  WS-ED               PIC Z(3)9.
       01  WS-DATE             PIC 9(8).
       01  WS-DATE2            PIC 9(8).
       01  WS-OUT8             PIC 9(8).
       01  WS-AGE              PIC S9(4).
       01  WS-STR              PIC X(128).
       01  WS-ERA              PIC 9.
       01  WS-EYEAR            PIC 9(4).
       01  WS-RC               PIC S9(4).
       01  WS-WANT-RC          PIC S9(4).
       01  WS-WANT             PIC X(16).
       01  WS-NAME             PIC X(40).
       PROCEDURE DIVISION.
       MAIN-PARA.
           DISPLAY "エラー番号（COBOL 版）"

      *    日付が存在しない: 番号が取れる
           MOVE 20230229 TO WS-DATE
           MOVE "dvalid 存在しない日" TO WS-NAME
           MOVE -2 TO WS-WANT-RC
           MOVE "HK-COM-0002" TO WS-WANT
           MOVE SPACES TO UF-LAST-ERROR-CODE
           CALL 'UFDVALID' USING WS-DATE WS-RC
           PERFORM CHECK

      *    日付が正しい: 成功では番号が変わらない
           MOVE 20240229 TO WS-DATE
           MOVE "dvalid 成功" TO WS-NAME
           MOVE 0 TO WS-WANT-RC
           MOVE "HK-KEEP-0001" TO WS-WANT
           MOVE WS-WANT TO UF-LAST-ERROR-CODE
           CALL 'UFDVALID' USING WS-DATE WS-RC
           PERFORM CHECK

      *    基準日が生年月日より前
           MOVE 20000101 TO WS-DATE
           MOVE 19991231 TO WS-DATE2
           MOVE "age 基準日が前" TO WS-NAME
           MOVE -2 TO WS-WANT-RC
           MOVE "HK-DATE-0007" TO WS-WANT
           MOVE SPACES TO UF-LAST-ERROR-CODE
           CALL 'UFAGE' USING WS-DATE WS-DATE2 WS-AGE WS-RC
           PERFORM CHECK

           MOVE 20010101 TO WS-DATE2
           MOVE "age 成功" TO WS-NAME
           MOVE 0 TO WS-WANT-RC
           MOVE "HK-KEEP-0002" TO WS-WANT
           MOVE WS-WANT TO UF-LAST-ERROR-CODE
           CALL 'UFAGE' USING WS-DATE WS-DATE2 WS-AGE WS-RC
           PERFORM CHECK

      *    和暦の読み取り: 読めない文字列は DATE-0006（失敗を言い換える）
           MOVE SPACES TO WS-STR
           MOVE "abc" TO WS-STR
           MOVE "warprs 読めない" TO WS-NAME
           MOVE -4 TO WS-WANT-RC
           MOVE "HK-DATE-0006" TO WS-WANT
           MOVE SPACES TO UF-LAST-ERROR-CODE
           CALL 'UFWARPRS' USING WS-STR WS-OUT8 WS-RC
           PERFORM CHECK

      *    和暦として読めたとき: 内側で番号が動いても、成功では元に戻す
           MOVE SPACES TO WS-STR
           MOVE "令和6年1月1日" TO WS-STR
           MOVE "warprs 成功" TO WS-NAME
           MOVE 0 TO WS-WANT-RC
           MOVE "HK-KEEP-0003" TO WS-WANT
           MOVE WS-WANT TO UF-LAST-ERROR-CODE
           CALL 'UFWARPRS' USING WS-STR WS-OUT8 WS-RC
           PERFORM CHECK

      *    西暦から和暦: 1873 年より前は DATE-0003
           MOVE 18000101 TO WS-DATE
           MOVE "warfro 範囲の外" TO WS-NAME
           MOVE -1 TO WS-WANT-RC
           MOVE "HK-DATE-0003" TO WS-WANT
           MOVE SPACES TO UF-LAST-ERROR-CODE
           CALL 'UFWARFRO' USING WS-DATE WS-ERA WS-EYEAR WS-RC
           PERFORM CHECK

           MOVE WS-PASS TO WS-ED
           DISPLAY "  成功 " FUNCTION TRIM (WS-ED)
           MOVE WS-FAIL TO WS-ED
           DISPLAY "  失敗 " FUNCTION TRIM (WS-ED)
           IF WS-FAIL > 0
               MOVE 1 TO RETURN-CODE
           END-IF
           STOP RUN.

      *    rc と番号が期待どおりか
       CHECK.
           IF WS-RC = WS-WANT-RC AND UF-LAST-ERROR-CODE = WS-WANT
               ADD 1 TO WS-PASS
           ELSE
               ADD 1 TO WS-FAIL
               DISPLAY "  NG " FUNCTION TRIM (WS-NAME)
                       " rc=" WS-RC " 番号=" UF-LAST-ERROR-CODE
                       " 期待=" WS-WANT-RC " " WS-WANT
           END-IF.
