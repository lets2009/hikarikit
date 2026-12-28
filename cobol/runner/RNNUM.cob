      *****************************************************************
      * RNNUM  番号モジュールの実行役（number.*）
      *   検査用数字・番号の正規化・電話・郵便・公的なコード。
      *   COBOL 版のサブプログラムの rc が負ならすべて !INVALID。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNNUM.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFERRCD.
       01  WS-SAVE-ERR         PIC X(16).
       01  WS-IDS-V.
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.is_valid_my_number".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.is_valid_corporate_number".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.is_valid_invoice_number".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.is_valid_gtin".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.is_valid_luhn".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.my_number_check_digit".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.corporate_number_check_digit".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.gtin_check_digit".
           05  FILLER  PIC X(64)
               VALUE "number.check_digits.luhn_check_digit".
           05  FILLER  PIC X(64) VALUE "number.check_digits.normalize".
           05  FILLER  PIC X(64)
               VALUE "number.phone_numbers.format_phone".
           05  FILLER  PIC X(64)
               VALUE "number.phone_numbers.is_valid_phone".
           05  FILLER  PIC X(64)
               VALUE "number.phone_numbers.format_postal_code".
           05  FILLER  PIC X(64)
               VALUE "number.public_codes.prefecture_name".
           05  FILLER  PIC X(64)
             VALUE "number.public_codes.is_valid_local_government_code".
           05  FILLER  PIC X(64)
       VALUE "number.public_codes.local_government_code_check_digit".
           05  FILLER  PIC X(64)
               VALUE "number.public_codes.is_valid_school_code".
           05  FILLER  PIC X(64)
               VALUE "number.public_codes.school_code_check_digit".
           05  FILLER  PIC X(64)
               VALUE "number.public_codes.is_valid_insurer_number".
           05  FILLER  PIC X(64)
               VALUE "number.public_codes.insurer_number_check_digit".
       01  WS-IDS REDEFINES WS-IDS-V.
           05  WS-ID           PIC X(64) OCCURS 20 TIMES.
       01  WS-I                PIC 9(4).
       01  WS-RC               PIC S9(4).
       01  WS-V                PIC S9(18).
       01  WS-IN               PIC X(4096).
       01  WS-OUT              PIC X(4096).
       01  WS-LEN              PIC S9(9).
       01  WS-SIZE             PIC S9(9) VALUE 4096.
       01  WS-OLEN             PIC S9(9).
       01  WS-KIND             PIC 9.
       01  WS-RES9             PIC 9.
       01  WS-RES4             PIC S9(4).
       01  WS-DIGIT            PIC 9.
       01  WS-NAME16           PIC X(16).
       01  WS-LEN16            PIC S9(9).
       01  WS-LENIENT          PIC 9.
       01  WS-SIZE4096         PIC X(4) VALUE "4096".
       01  WS-MODE-I           PIC X VALUE "I".
       01  WS-FLAG             PIC 9.
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           IF RN-OP = "L"
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 20
                   CALL 'RNLID' USING RN-CTX WS-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "Y" TO RN-FOUND
           EVALUATE RN-FN
           WHEN "number.check_digits.is_valid_my_number"
               MOVE 1 TO WS-KIND
               PERFORM F-VALID
           WHEN "number.check_digits.is_valid_corporate_number"
               MOVE 2 TO WS-KIND
               PERFORM F-VALID
           WHEN "number.check_digits.is_valid_invoice_number"
               MOVE 3 TO WS-KIND
               PERFORM F-VALID
           WHEN "number.check_digits.is_valid_gtin"
               MOVE 4 TO WS-KIND
               PERFORM F-VALID
           WHEN "number.check_digits.is_valid_luhn"
               MOVE 5 TO WS-KIND
               PERFORM F-VALID
           WHEN "number.check_digits.my_number_check_digit"
               MOVE 1 TO WS-KIND
               PERFORM F-CHECK
           WHEN "number.check_digits.corporate_number_check_digit"
               MOVE 2 TO WS-KIND
               PERFORM F-CHECK
           WHEN "number.check_digits.gtin_check_digit"
               MOVE 3 TO WS-KIND
               PERFORM F-CHECK
           WHEN "number.check_digits.luhn_check_digit"
               MOVE 4 TO WS-KIND
               PERFORM F-CHECK
           WHEN "number.check_digits.normalize"
               MOVE 1 TO WS-KIND
               PERFORM F-STRING
           WHEN "number.phone_numbers.format_phone"
               MOVE 2 TO WS-KIND
               PERFORM F-STRING
           WHEN "number.phone_numbers.is_valid_phone"
               MOVE 2 TO WS-KIND
               PERFORM F-STRING-OK
           WHEN "number.phone_numbers.format_postal_code"
               MOVE 3 TO WS-KIND
               PERFORM F-STRING
           WHEN "number.public_codes.prefecture_name"
               PERFORM F-PREF
           WHEN "number.public_codes.is_valid_local_government_code"
               MOVE 1 TO WS-KIND
               PERFORM F-PUB-BOOL
           WHEN "number.public_codes.local_government_code_check_digit"
               MOVE 2 TO WS-KIND
               PERFORM F-PUB-DIGIT
           WHEN "number.public_codes.is_valid_school_code"
               PERFORM F-SCHOOL
           WHEN "number.public_codes.school_code_check_digit"
               MOVE 5 TO WS-KIND
               PERFORM F-PUB-DIGIT
           WHEN "number.public_codes.is_valid_insurer_number"
               MOVE 6 TO WS-KIND
               PERFORM F-PUB-BOOL
           WHEN "number.public_codes.insurer_number_check_digit"
               MOVE 7 TO WS-KIND
               PERFORM F-PUB-DIGIT
           WHEN OTHER
               MOVE "N" TO RN-FOUND
           END-EVALUATE
           GOBACK.

       F-VALID.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           IF RN-RES = 0
               CALL 'UFNUMVAL' USING WS-KIND WS-IN WS-LEN WS-RES9
                                     WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF
           IF RN-RES = 0
               CALL 'RNOBOL' USING RN-CTX WS-RES9
           END-IF.

       F-CHECK.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           IF RN-RES = 0
               CALL 'UFCHKDIG' USING WS-KIND WS-IN WS-LEN WS-DIGIT
                                     WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF
           IF RN-RES = 0
               MOVE WS-DIGIT TO WS-V
               CALL 'RNOINT' USING RN-CTX WS-V
           END-IF.

      *    正規化（1）・電話（2）・郵便（3）。成功なら文字列を返す
       F-STRING.
           PERFORM CALL-STRING
           IF RN-RES = 0 AND WS-OLEN > 0
               CALL 'RNOSTR' USING RN-CTX WS-OUT WS-OLEN
           END-IF.

      *    整形できれば true
       F-STRING-OK.
           MOVE UF-LAST-ERROR-CODE TO WS-SAVE-ERR
           PERFORM CALL-STRING
           IF RN-RES = 1 AND RN-ECODE = "!INVALID"
               MOVE WS-SAVE-ERR TO UF-LAST-ERROR-CODE
               MOVE 0 TO RN-RES
               MOVE 0 TO WS-FLAG
               CALL 'RNOBOL' USING RN-CTX WS-FLAG
           ELSE
               IF RN-RES = 0
                   MOVE 1 TO WS-FLAG
                   CALL 'RNOBOL' USING RN-CTX WS-FLAG
               END-IF
           END-IF.

       CALL-STRING.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           IF RN-RES = 0
               EVALUATE WS-KIND
               WHEN 1
                   CALL 'UFNUMNRM' USING WS-IN WS-LEN WS-OUT WS-SIZE
                                         WS-OLEN WS-RC
               WHEN 2
                   CALL 'UFPHONE' USING WS-IN WS-LEN WS-OUT WS-SIZE
                                        WS-OLEN WS-RC
               WHEN OTHER
                   CALL 'UFPOSTAL' USING WS-IN WS-LEN WS-OUT WS-SIZE
                                         WS-OLEN WS-RC
               END-EVALUATE
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF.

      *    UFPUBCD を呼ぶ（WS-KIND・WS-IN・WS-LEN は用意済み）
       CALL-PUBCD.
           MOVE 0 TO WS-RES4
           MOVE SPACES TO WS-NAME16
           CALL 'UFPUBCD' USING WS-KIND WS-IN WS-LEN WS-RES4
                                WS-NAME16 WS-RC
           CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I.

       F-PUB-BOOL.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           IF RN-RES = 0
               PERFORM CALL-PUBCD
           END-IF
           IF RN-RES = 0
               MOVE WS-RES4 TO WS-FLAG
               CALL 'RNOBOL' USING RN-CTX WS-FLAG
           END-IF.

       F-PUB-DIGIT.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           IF RN-RES = 0
               PERFORM CALL-PUBCD
           END-IF
           IF RN-RES = 0
               MOVE WS-RES4 TO WS-V
               CALL 'RNOINT' USING RN-CTX WS-V
           END-IF.

       F-SCHOOL.
           CALL 'RNARGC' USING RN-CTX "20"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           CALL 'RNABOL' USING RN-CTX "2" WS-LENIENT
           IF RN-RES = 0
               IF WS-LENIENT = 1
                   MOVE 4 TO WS-KIND
               ELSE
                   MOVE 3 TO WS-KIND
               END-IF
               PERFORM CALL-PUBCD
           END-IF
           IF RN-RES = 0
               MOVE WS-RES4 TO WS-FLAG
               CALL 'RNOBOL' USING RN-CTX WS-FLAG
           END-IF.

       F-PREF.
           CALL 'RNARGC' USING RN-CTX "10"
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096
           IF RN-RES = 0
               MOVE 8 TO WS-KIND
               MOVE 0 TO WS-RES4
               MOVE SPACES TO WS-NAME16
               CALL 'UFPUBCD' USING WS-KIND WS-IN WS-LEN WS-RES4
                                    WS-NAME16 WS-RC
      *        コードが不正（rc -2）なら値なし（!NULL。!INVALID にしない）
               IF WS-RC = -2
                   MOVE 0 TO WS-RC
                   MOVE SPACES TO WS-NAME16
               END-IF
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF
           IF RN-RES = 0
               MOVE 16 TO WS-LEN16
               PERFORM UNTIL WS-LEN16 = 0
                          OR WS-NAME16 (WS-LEN16:1) NOT = SPACE
                   SUBTRACT 1 FROM WS-LEN16
               END-PERFORM
               IF WS-LEN16 = 0
                   CALL 'RNONUL' USING RN-CTX
               ELSE
                   CALL 'RNOSTR' USING RN-CTX WS-NAME16 WS-LEN16
               END-IF
           END-IF.
