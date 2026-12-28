      *****************************************************************
      * RNMONEY  金額モジュールの実行役（money.*）
      *   端数処理・消費税・インボイス・漢数字・3 桁区切り。
      *   COBOL 版のサブプログラムの rc が負ならすべて !INVALID。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNMONEY.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       COPY UFMNTAB.
       01  WS-IDS-V.
           05  FILLER  PIC X(64) VALUE "money.tax.round".
           05  FILLER  PIC X(64) VALUE "money.tax.tax_of_net".
           05  FILLER  PIC X(64) VALUE "money.tax.gross_of_net".
           05  FILLER  PIC X(64) VALUE "money.tax.tax_in_gross".
           05  FILLER  PIC X(64) VALUE "money.tax.net_of_gross".
           05  FILLER  PIC X(64) VALUE "money.tax.invoice".
           05  FILLER  PIC X(64) VALUE "money.kanji_numbers.to_kanji".
           05  FILLER  PIC X(64) VALUE "money.kanji_numbers.to_daiji".
           05  FILLER  PIC X(64)
               VALUE "money.kanji_numbers.receipt_amount".
           05  FILLER  PIC X(64)
               VALUE "money.kanji_numbers.with_commas".
       01  WS-IDS REDEFINES WS-IDS-V.
           05  WS-ID           PIC X(64) OCCURS 10 TIMES.
       01  WS-I                PIC 9(4).
       01  WS-RC               PIC S9(4).
       01  WS-V                PIC S9(18).
       01  WS-NUM              PIC S9(18).
       01  WS-DEN              PIC S9(18).
       01  WS-RES              PIC S9(18).
       01  WS-MODE             PIC 9.
       01  WS-NET15            PIC S9(15).
       01  WS-RATE3            PIC 9(3).
       01  WS-TAX15            PIC S9(15).
       01  WS-GROSS16          PIC S9(16).
       01  WS-NET15B           PIC S9(15).
       01  WS-OUT              PIC X(4096).
       01  WS-SIZE             PIC S9(9) VALUE 4096.
       01  WS-OLEN             PIC S9(9).
       01  WS-STYLE            PIC 9.
       01  WS-INCL             PIC 9.
       01  WS-CNT              PIC S9(4).
       01  WS-RCNT             PIC S9(4).
       01  WS-POS              PIC S9(9).
       01  WS-NC               PIC 9(4).
       01  WS-EOF              PIC 9.
       01  WS-CELLS.
           05  WS-CELL         OCCURS 16 TIMES.
               10  WS-CTXT     PIC X(256).
               10  WS-CLEN     PIC 9(3).
       01  WS-CLEN6            PIC 9(6).
       01  WS-SPEC18           PIC X(3) VALUE "S18".
       01  WS-SPEC15           PIC X(3) VALUE "S15".
       01  WS-SPEC03           PIC X(3) VALUE "C03".
       01  WS-SPEC03V          PIC X(4) VALUE "V03L".
       01  WS-SPEC15L          PIC X(4) VALUE "S15L".
       01  WS-SPEC01           PIC X(3) VALUE "C01".
       01  WS-SPEC10           PIC X(3) VALUE "S10".
       01  WS-MODE-I           PIC X VALUE "I".
       01  WS-K                PIC X.
       01  WS-W-CELL           PIC X(16) VALUE "HK-MONEY-0006".
       01  WS-L1               PIC S9(9) VALUE 1.
       01  WS-BAR              PIC X VALUE "|".
       01  WS-SEMI             PIC X VALUE ";".
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           IF RN-OP = "L"
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10
                   CALL 'RNLID' USING RN-CTX WS-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "Y" TO RN-FOUND
           EVALUATE RN-FN
           WHEN "money.tax.round"
               PERFORM F-ROUND
           WHEN "money.tax.tax_of_net"
               PERFORM F-TAXNET
               IF RN-RES = 0
                   MOVE WS-TAX15 TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
               END-IF
           WHEN "money.tax.gross_of_net"
               PERFORM F-TAXNET
               IF RN-RES = 0
                   MOVE WS-GROSS16 TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
               END-IF
           WHEN "money.tax.tax_in_gross"
               PERFORM F-TAXGROSS
               IF RN-RES = 0
                   MOVE WS-TAX15 TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
               END-IF
           WHEN "money.tax.net_of_gross"
               PERFORM F-TAXGROSS
               IF RN-RES = 0
                   MOVE WS-NET15B TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
               END-IF
           WHEN "money.tax.invoice"
               PERFORM F-INVOICE
           WHEN "money.kanji_numbers.to_kanji"
               MOVE 0 TO WS-STYLE
               PERFORM F-KANJI
           WHEN "money.kanji_numbers.to_daiji"
               MOVE 1 TO WS-STYLE
               PERFORM F-KANJI
           WHEN "money.kanji_numbers.receipt_amount"
               PERFORM F-RECEIPT
           WHEN "money.kanji_numbers.with_commas"
               PERFORM F-COMMAS
           WHEN OTHER
               MOVE "N" TO RN-FOUND
           END-EVALUATE
           GOBACK.

       F-ROUND.
           CALL 'RNARGC' USING RN-CTX "30"
           CALL 'RNAINT' USING RN-CTX "1" WS-NUM WS-SPEC18
           CALL 'RNAINT' USING RN-CTX "2" WS-DEN WS-SPEC18
           CALL 'RNAINT' USING RN-CTX "3" WS-V WS-SPEC01
           IF RN-RES = 0
               MOVE WS-V TO WS-MODE
               CALL 'UFMNRND' USING WS-NUM WS-DEN WS-MODE WS-RES WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF
           IF RN-RES = 0
               CALL 'RNOINT' USING RN-CTX WS-RES
           END-IF.

      *    外税（金額・税率・方法）→ WS-TAX15・WS-GROSS16
       F-TAXNET.
           CALL 'RNARGC' USING RN-CTX "30"
           CALL 'RNAINT' USING RN-CTX "1" WS-V WS-SPEC15
           MOVE WS-V TO WS-NET15
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC03
           MOVE WS-V TO WS-RATE3
           CALL 'RNAINT' USING RN-CTX "3" WS-V WS-SPEC01
           MOVE WS-V TO WS-MODE
           IF RN-RES = 0
               CALL 'UFMNTAX' USING WS-NET15 WS-RATE3 WS-MODE
                                    WS-TAX15 WS-GROSS16 WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF.

      *    内税（税込金額・税率・方法）→ WS-TAX15・WS-NET15B
       F-TAXGROSS.
           CALL 'RNARGC' USING RN-CTX "30"
           CALL 'RNAINT' USING RN-CTX "1" WS-V WS-SPEC15
           MOVE WS-V TO WS-NET15
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC03
           MOVE WS-V TO WS-RATE3
           CALL 'RNAINT' USING RN-CTX "3" WS-V WS-SPEC01
           MOVE WS-V TO WS-MODE
           IF RN-RES = 0
               CALL 'UFMNTXI' USING WS-NET15 WS-RATE3 WS-MODE
                                    WS-TAX15 WS-NET15B WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF.

      *    lines（行は 税率|金額）・inclusive・mode
       F-INVOICE.
           CALL 'RNARGC' USING RN-CTX "30"
           CALL 'RNABOL' USING RN-CTX "2" WS-INCL
           CALL 'RNAINT' USING RN-CTX "3" WS-V WS-SPEC10
      *    端数処理の番号（0~3）が先。そのあと行ごとに 列の数 → 欄
           IF RN-RES = 0 AND (WS-V < 0 OR WS-V > 3)
               MOVE "I" TO WS-K
               MOVE "HK-COM-0001" TO UF-LAST-ERROR-CODE
               CALL 'RNFAIL' USING RN-CTX WS-K
           END-IF
           MOVE WS-V TO WS-MODE
           MOVE 0 TO WS-CNT
           MOVE 1 TO WS-POS
           MOVE 0 TO WS-EOF
           PERFORM UNTIL WS-EOF = 1 OR RN-RES NOT = 0
               CALL 'RNTROW' USING RN-CTX "1" WS-POS WS-NC WS-CELLS
                                   WS-EOF
               IF WS-EOF = 0 AND RN-RES = 0
                   PERFORM TAKE-LINE
               END-IF
           END-PERFORM
           IF RN-RES = 0
               MOVE 0 TO WS-RCNT
               CALL 'UFMNINV' USING WS-CNT UF-INV-LINES WS-INCL
                                    WS-MODE WS-RCNT UF-INV-RESULT
                                    WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF
           IF RN-RES = 0
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-RCNT
                   IF WS-I > 1
                       CALL 'RNPUT' USING RN-CTX WS-SEMI WS-L1
                   END-IF
                   MOVE UF-INV-RRATE (WS-I) TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
                   CALL 'RNPUT' USING RN-CTX WS-BAR WS-L1
                   MOVE UF-INV-RNET (WS-I) TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
                   CALL 'RNPUT' USING RN-CTX WS-BAR WS-L1
                   MOVE UF-INV-RTAX (WS-I) TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
                   CALL 'RNPUT' USING RN-CTX WS-BAR WS-L1
                   MOVE UF-INV-RGROSS (WS-I) TO WS-V
                   CALL 'RNOINT' USING RN-CTX WS-V
               END-PERFORM
           END-IF.

       TAKE-LINE.
           IF WS-NC NOT = 2
               MOVE "P" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
           ELSE
               IF WS-CNT >= 500
                   MOVE "U" TO WS-K
                   CALL 'RNFAIL' USING RN-CTX WS-K
               ELSE
                   ADD 1 TO WS-CNT
                   MOVE WS-CLEN (1) TO WS-CLEN6
                   CALL 'RNPINT' USING RN-CTX WS-CTXT (1) WS-CLEN6
                                       WS-V WS-SPEC03V WS-MODE-I
                   CALL 'RNWHY' USING RN-CTX WS-W-CELL
                   MOVE WS-V TO UF-INV-RATE (WS-CNT)
                   MOVE WS-CLEN (2) TO WS-CLEN6
                   CALL 'RNPINT' USING RN-CTX WS-CTXT (2) WS-CLEN6
                                       WS-V WS-SPEC15L WS-MODE-I
                   CALL 'RNWHY' USING RN-CTX WS-W-CELL
                   MOVE WS-V TO UF-INV-AMOUNT (WS-CNT)
               END-IF
           END-IF.

       F-KANJI.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNAINT' USING RN-CTX "1" WS-NUM WS-SPEC18
           IF RN-RES = 0
               CALL 'UFMNKAN' USING WS-NUM WS-STYLE WS-OUT WS-SIZE
                                    WS-OLEN WS-RC
               PERFORM PUT-OUT
           END-IF.

       F-RECEIPT.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNAINT' USING RN-CTX "1" WS-NUM WS-SPEC18
           IF RN-RES = 0
               CALL 'UFMNRCP' USING WS-NUM WS-OUT WS-SIZE WS-OLEN
                                    WS-RC
               PERFORM PUT-OUT
           END-IF.

       F-COMMAS.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNAINT' USING RN-CTX "1" WS-NUM WS-SPEC18
           IF RN-RES = 0
               CALL 'UFMNCOM' USING WS-NUM WS-OUT WS-SIZE WS-OLEN
                                    WS-RC
               PERFORM PUT-OUT
           END-IF.

       PUT-OUT.
           CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           IF RN-RES = 0 AND WS-OLEN > 0
               CALL 'RNOSTR' USING RN-CTX WS-OUT WS-OLEN
           END-IF.
