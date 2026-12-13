      *****************************************************************
      * UFERA  元号表（番号 1=明治 2=大正 3=昭和 4=平成 5=令和）
      *   名称は X(8)。UTF-8 なら 6 バイト、Shift_JIS なら 4 バイト。
      *****************************************************************
       01  UF-ERA-TABLE-V.
           05  FILLER              PIC X(8) VALUE "明治".
           05  FILLER              PIC X(1) VALUE "M".
           05  FILLER              PIC 9(8) VALUE 18680125.
           05  FILLER              PIC X(8) VALUE "大正".
           05  FILLER              PIC X(1) VALUE "T".
           05  FILLER              PIC 9(8) VALUE 19120730.
           05  FILLER              PIC X(8) VALUE "昭和".
           05  FILLER              PIC X(1) VALUE "S".
           05  FILLER              PIC 9(8) VALUE 19261225.
           05  FILLER              PIC X(8) VALUE "平成".
           05  FILLER              PIC X(1) VALUE "H".
           05  FILLER              PIC 9(8) VALUE 19890108.
           05  FILLER              PIC X(8) VALUE "令和".
           05  FILLER              PIC X(1) VALUE "R".
           05  FILLER              PIC 9(8) VALUE 20190501.
       01  UF-ERA-TABLE REDEFINES UF-ERA-TABLE-V.
           05  UF-ERA-ENT          OCCURS 5 TIMES.
               10  UF-ERA-NAME     PIC X(8).
               10  UF-ERA-LETTER   PIC X(1).
               10  UF-ERA-START    PIC 9(8).
