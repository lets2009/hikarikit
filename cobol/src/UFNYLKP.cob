      *****************************************************************
      * UFNYLKP  名寄せの表を引く（他の名寄せモジュールの下請け）
      *   CALL 'UFNYLKP' USING 種類 X(1) 符号 9(5) 先の数 S9(4)
      *                        先 9(5) OCCURS 6
      *   種類は UFNYTAB.cpy の先頭の説明のとおり（C W N D P K ...）。
      *   符号は CP932 の符号（1 バイト文字はバイトの値、
      *   2 バイト文字は 先頭 * 256 + 2 バイト目）。
      *   先の数 = 表に無ければ -1、あれば置き換え先の字数（0 もある）。
      *****************************************************************
       IDENTIFICATION DIVISION.
       PROGRAM-ID. UFNYLKP.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY UFNYTAB.
       01  WS-KEY              PIC X(6).
       01  WS-LO               PIC S9(9).
       01  WS-HI               PIC S9(9).
       01  WS-MID              PIC S9(9).
       01  WS-K                PIC S9(4).
       LINKAGE SECTION.
       01  LK-KIND             PIC X(1).
       01  LK-CODE             PIC 9(5).
       01  LK-N                PIC S9(4).
       01  LK-TO.
           05  LK-T            PIC 9(5) OCCURS 6 TIMES.
       PROCEDURE DIVISION USING LK-KIND LK-CODE LK-N LK-TO.
       MAIN-PARA.
           MOVE -1 TO LK-N
           MOVE LK-KIND TO WS-KEY (1:1)
           MOVE LK-CODE TO WS-KEY (2:5)
           MOVE 1 TO WS-LO
           MOVE UF-NY-COUNT TO WS-HI
           PERFORM UNTIL WS-LO > WS-HI
               COMPUTE WS-MID = (WS-LO + WS-HI) / 2
               IF UF-NY-KEY (WS-MID) = WS-KEY
                   MOVE UF-NY-N (WS-MID) TO LK-N
                   PERFORM VARYING WS-K FROM 1 BY 1 UNTIL WS-K > 6
                       MOVE UF-NY-TO (WS-MID WS-K) TO LK-T (WS-K)
                   END-PERFORM
                   GOBACK
               END-IF
               IF UF-NY-KEY (WS-MID) < WS-KEY
                   COMPUTE WS-LO = WS-MID + 1
               ELSE
                   COMPUTE WS-HI = WS-MID - 1
               END-IF
           END-PERFORM
           GOBACK.
