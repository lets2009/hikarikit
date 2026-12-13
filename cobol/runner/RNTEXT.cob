      *****************************************************************
      * RNTEXT  文字モジュールの実行役（text.kana.*・text.zengin.*）
      *   text.cp932.* は COBOL 版にない（文字は最初から CP932 なので）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNTEXT.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-IDS-V.
           05  FILLER  PIC X(64) VALUE "text.kana.to_hankaku".
           05  FILLER  PIC X(64) VALUE "text.kana.to_zenkaku".
           05  FILLER  PIC X(64) VALUE "text.kana.hiragana_to_katakana".
           05  FILLER  PIC X(64) VALUE "text.kana.katakana_to_hiragana".
           05  FILLER  PIC X(64) VALUE "text.zengin.to_zengin".
           05  FILLER  PIC X(64) VALUE "text.zengin.to_zengin_bytes".
           05  FILLER  PIC X(64) VALUE "text.zengin.account_name".
       01  WS-IDS REDEFINES WS-IDS-V.
           05  WS-ID           PIC X(64) OCCURS 7 TIMES.
       01  WS-I                PIC 9(4).
       01  WS-RC               PIC S9(4).
       01  WS-V                PIC S9(18).
       01  WS-IN               PIC X(4096).
       01  WS-OUT              PIC X(4096).
       01  WS-LEN              PIC S9(9).
       01  WS-SIZE             PIC S9(9) VALUE 4096.
       01  WS-OLEN             PIC S9(9).
       01  WS-EPOS             PIC S9(9).
       01  WS-EXT              PIC 9.
       01  WS-FLAGS            PIC 9(2).
       01  WS-SPEC02           PIC X(3) VALUE "V02".
       01  WS-SIZE4096         PIC X(4) VALUE "4096".
       01  WS-MODE-S           PIC X VALUE "S".
       01  WS-K                PIC X.
       01  WS-PED              PIC Z(8)9.
       01  WS-PTXT             PIC X(10).
       01  WS-PL               PIC 99.
       LINKAGE SECTION.
       COPY RNCTX.
       PROCEDURE DIVISION USING RN-CTX.
       MAIN-PARA.
           IF RN-OP = "L"
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 7
                   CALL 'RNLID' USING RN-CTX WS-ID (WS-I)
               END-PERFORM
               GOBACK
           END-IF
           MOVE "Y" TO RN-FOUND
           EVALUATE RN-FN
           WHEN "text.kana.to_hankaku"
               PERFORM F-TOHAN
           WHEN "text.kana.to_zenkaku"
               PERFORM F-TOZEN
           WHEN "text.kana.hiragana_to_katakana"
               PERFORM F-HIRKAT
           WHEN "text.kana.katakana_to_hiragana"
               PERFORM F-KATHIR
           WHEN "text.zengin.to_zengin"
               PERFORM F-ZENGIN
           WHEN "text.zengin.to_zengin_bytes"
               PERFORM F-ZENGIN
               IF RN-RES = 0
                   PERFORM PUT-HEX
               END-IF
           WHEN "text.zengin.account_name"
               PERFORM F-ZGNAME
           WHEN OTHER
               MOVE "N" TO RN-FOUND
           END-EVALUATE
           GOBACK.

      *    入力の文字列（引数 1）を読む
       GET-INPUT.
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096.

      *    変換の結果（rc が 0 なら文字列として足す）
       PUT-STR.
           CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           IF RN-RES = 0 AND WS-OLEN > 0
               CALL 'RNOSTR' USING RN-CTX WS-OUT WS-OLEN
           END-IF.

       PUT-HEX.
           IF WS-OLEN > 0
               CALL 'RNOHEX' USING RN-CTX WS-OUT WS-OLEN
           END-IF.

       F-TOHAN.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC02
           IF RN-RES = 0
               MOVE WS-V TO WS-FLAGS
               CALL 'UFTOHAN' USING WS-IN WS-LEN WS-FLAGS WS-OUT
                                    WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-TOZEN.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC02
           IF RN-RES = 0
               MOVE WS-V TO WS-FLAGS
               CALL 'UFTOZEN' USING WS-IN WS-LEN WS-FLAGS WS-OUT
                                    WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-HIRKAT.
           CALL 'RNARGC' USING RN-CTX "10"
           PERFORM GET-INPUT
           IF RN-RES = 0
               CALL 'UFHIRKAT' USING WS-IN WS-LEN WS-OUT WS-SIZE
                                     WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-KATHIR.
           CALL 'RNARGC' USING RN-CTX "10"
           PERFORM GET-INPUT
           IF RN-RES = 0
               CALL 'UFKATHIR' USING WS-IN WS-LEN WS-OUT WS-SIZE
                                     WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

      *    to_zengin / to_zengin_bytes（bytes は呼び出し側で 16 進にする）
       F-ZENGIN.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           CALL 'RNABOL' USING RN-CTX "2" WS-EXT
           IF RN-RES = 0
               CALL 'UFZENGIN' USING WS-IN WS-LEN WS-EXT WS-OUT
                                     WS-SIZE WS-OLEN WS-EPOS WS-RC
               PERFORM ZENGIN-RESULT
           END-IF
           IF RN-RES = 0 AND RN-FN = "text.zengin.to_zengin"
               PERFORM PUT-STR
           END-IF.

       F-ZGNAME.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           CALL 'RNABOL' USING RN-CTX "2" WS-EXT
           IF RN-RES = 0
               CALL 'UFZGNAME' USING WS-IN WS-LEN WS-EXT WS-OUT
                                     WS-SIZE WS-OLEN WS-EPOS WS-RC
               PERFORM ZENGIN-RESULT
           END-IF
           IF RN-RES = 0
               PERFORM PUT-STR
           END-IF.

      *    rc -2 は !INVALID@文字位置。それ以外は PUT-STR と同じ扱い
       ZENGIN-RESULT.
           IF WS-RC = -2
               MOVE WS-EPOS TO WS-PED
               MOVE 1 TO WS-PL
               PERFORM UNTIL WS-PED (WS-PL:1) NOT = SPACE
                   ADD 1 TO WS-PL
               END-PERFORM
               MOVE SPACES TO RN-ECODE
               STRING "!INVALID@" WS-PED (WS-PL:)
                   DELIMITED BY SIZE INTO RN-ECODE
               MOVE "F" TO WS-K
               CALL 'RNFAIL' USING RN-CTX WS-K
           ELSE
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-S
           END-IF.
