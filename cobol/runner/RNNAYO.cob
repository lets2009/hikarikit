      *****************************************************************
      * RNNAYO  名寄せモジュールの実行役（nayose.nayose.*）
      *   文字列の引数は 4096 バイトまで（超えると !UNSUPPORTED）。
      *   サブプログラムの rc が負ならすべて !INVALID（-3 だけ
      *   !INTERNAL）。company_parts は 1 行 種類|位置|本体 の表。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RNNAYO.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-IDS-V.
           05  FILLER  PIC X(64) VALUE "nayose.nayose.normalize_text".
           05  FILLER  PIC X(64)
               VALUE "nayose.nayose.normalize_company".
           05  FILLER  PIC X(64) VALUE "nayose.nayose.company_parts".
           05  FILLER  PIC X(64)
               VALUE "nayose.nayose.normalize_person".
           05  FILLER  PIC X(64) VALUE "nayose.nayose.normalize_kana".
           05  FILLER  PIC X(64)
               VALUE "nayose.nayose.normalize_address".
           05  FILLER  PIC X(64) VALUE "nayose.nayose.standard_kanji".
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
       01  WS-FLAGS            PIC S9(4).
       01  WS-CMODE            PIC S9(4).
       01  WS-SPEC04           PIC X(3) VALUE "C04".
       01  WS-SIZE4096         PIC X(4) VALUE "4096".
       01  WS-MODE-I           PIC X VALUE "I".
       01  WS-K5               PIC X.
       01  WS-L1               PIC S9(9) VALUE 1.
       01  WS-BAR              PIC X VALUE "|".
       01  WS-N                PIC S9(18).
       COPY UFNYCP.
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
           WHEN "nayose.nayose.normalize_text"
               PERFORM F-TEXT
           WHEN "nayose.nayose.normalize_company"
               PERFORM F-COMPANY
           WHEN "nayose.nayose.company_parts"
               PERFORM F-PARTS
           WHEN "nayose.nayose.normalize_person"
               PERFORM F-PERSON
           WHEN "nayose.nayose.normalize_kana"
               PERFORM F-KANA
           WHEN "nayose.nayose.normalize_address"
               PERFORM F-ADDRESS
           WHEN "nayose.nayose.standard_kanji"
               PERFORM F-KANJI
           WHEN OTHER
               MOVE "N" TO RN-FOUND
           END-EVALUATE
           GOBACK.

      *    入力の文字列（引数 1）を読む
       GET-INPUT.
           CALL 'RNASTR' USING RN-CTX "1" WS-IN WS-LEN WS-SIZE4096.

      *    flags（引数 2）を読む
       GET-FLAGS.
           CALL 'RNAINT' USING RN-CTX "2" WS-V WS-SPEC04
           MOVE WS-V TO WS-FLAGS.

      *    変換の結果（rc が 0 なら文字列として足す）
       PUT-STR.
           IF WS-RC = -5
               MOVE "U" TO WS-K5
               CALL 'RNFAIL' USING RN-CTX WS-K5
           END-IF
           CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           IF RN-RES = 0 AND WS-OLEN > 0
               CALL 'RNOSTR' USING RN-CTX WS-OUT WS-OLEN
           END-IF.

       F-TEXT.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           PERFORM GET-FLAGS
           IF RN-RES = 0
               CALL 'UFNYTXT' USING WS-IN WS-LEN WS-FLAGS WS-OUT
                                    WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-COMPANY.
           CALL 'RNARGC' USING RN-CTX "30"
           PERFORM GET-INPUT
           PERFORM GET-FLAGS
           CALL 'RNAINT' USING RN-CTX "3" WS-V WS-SPEC04
           MOVE WS-V TO WS-CMODE
           IF RN-RES = 0
               CALL 'UFNYCOM' USING WS-IN WS-LEN WS-FLAGS WS-CMODE
                                    WS-OUT WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-PERSON.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           PERFORM GET-FLAGS
           IF RN-RES = 0
               CALL 'UFNYPER' USING WS-IN WS-LEN WS-FLAGS WS-OUT
                                    WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-KANA.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           PERFORM GET-FLAGS
           IF RN-RES = 0
               CALL 'UFNYKAN' USING WS-IN WS-LEN WS-FLAGS WS-OUT
                                    WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-ADDRESS.
           CALL 'RNARGC' USING RN-CTX "20"
           PERFORM GET-INPUT
           PERFORM GET-FLAGS
           IF RN-RES = 0
               CALL 'UFNYADR' USING WS-IN WS-LEN WS-FLAGS WS-OUT
                                    WS-SIZE WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-KANJI.
           CALL 'RNARGC' USING RN-CTX "10"
           PERFORM GET-INPUT
           IF RN-RES = 0
               CALL 'UFNYKNJ' USING WS-IN WS-LEN WS-OUT WS-SIZE
                                    WS-OLEN WS-RC
               PERFORM PUT-STR
           END-IF.

       F-PARTS.
           CALL 'RNARGC' USING RN-CTX "10"
           PERFORM GET-INPUT
           IF RN-RES = 0
               CALL 'UFNYCPT' USING WS-IN WS-LEN UF-NY-PARTS WS-RC
               CALL 'RNORC' USING RN-CTX WS-RC WS-MODE-I
           END-IF
           IF RN-RES = 0
               MOVE UF-NY-P-TYPE TO WS-N
               CALL 'RNOINT' USING RN-CTX WS-N
               CALL 'RNPUT' USING RN-CTX WS-BAR WS-L1
               MOVE UF-NY-P-POS TO WS-N
               CALL 'RNOINT' USING RN-CTX WS-N
               CALL 'RNPUT' USING RN-CTX WS-BAR WS-L1
               IF UF-NY-P-LEN > 0
                   CALL 'RNOCEL' USING RN-CTX UF-NY-P-BODY
                                       UF-NY-P-LEN
               END-IF
           END-IF.
