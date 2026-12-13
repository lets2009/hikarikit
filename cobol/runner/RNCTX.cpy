      *****************************************************************
      * RNCTX  実行役の受け渡し領域（全プログラムに先頭の引数で渡す）
      *   RN-OP    : L=関数の一覧を RN-OUT に足す / C=呼び出す
      *   RN-FOUND : 呼び出す関数がそのモジュールのものなら Y
      *   RN-RES   : 0=成功（値は RN-OUT）/ 1=エラー（RN-ECODE・RN-EMSG）
      *   RN-LINE  : 受け取った 1 行（CP932 のバイトのまま）
      *   RN-AOFF/RN-ALEN : 各引数の RN-LINE 内の位置（1 始まり）と長さ
      *   RN-OUT / RN-OLEN : 戻り値の文字列（CP932）と長さ
      *****************************************************************
       01  RN-CTX.
           05  RN-OP           PIC X.
           05  RN-FOUND        PIC X.
           05  RN-RES          PIC 9.
           05  RN-ECODE        PIC X(4300).
           05  RN-EMSG         PIC X(100).
           05  RN-FN           PIC X(64).
           05  RN-NARGS        PIC 9(4).
           05  RN-AOFF         PIC 9(6) OCCURS 20 TIMES.
           05  RN-ALEN         PIC 9(6) OCCURS 20 TIMES.
           05  RN-OLEN         PIC 9(6).
           05  RN-LLEN         PIC 9(6).
           05  RN-LINE         PIC X(65536).
           05  RN-OUT          PIC X(131072).
