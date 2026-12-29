{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 }
unit HikariKit.Money.ErrorCodes;

interface

const
  // 金額が扱える範囲の外です
  MONEY_E_AMOUNT_OUT_OF_RANGE = 'HK-MONEY-0001';

  // 税率が 0〜100 の外です
  MONEY_E_RATE_OUT_OF_RANGE = 'HK-MONEY-0002';

  // 割る数が 0 以下です
  MONEY_E_DENOMINATOR_NOT_POSITIVE = 'HK-MONEY-0003';

  // 漢数字・大字にできる範囲の外です
  MONEY_E_KANJI_OUT_OF_RANGE = 'HK-MONEY-0004';

  // 領収書の金額が扱える範囲の外です
  MONEY_E_RECEIPT_AMOUNT_OUT_OF_RANGE = 'HK-MONEY-0005';

  // 表の欄が整数ではありません
  MONEY_E_CELL_NOT_INTEGER = 'HK-MONEY-0006';

  // エラーの文に足す引数の指定（内部用。LookDetail に渡す）
  LOOK_TAX_ROUND = 'numerator,denominator,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-MONEY-0003=1';
  LOOK_TAX_TAX_OF_NET = 'net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  LOOK_TAX_GROSS_OF_NET = 'net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  LOOK_TAX_TAX_IN_GROSS = 'gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  LOOK_TAX_NET_OF_GROSS = 'gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
  LOOK_TAX_INVOICE = 'lines,inclusive=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=0 HK-MONEY-0006=0';
  LOOK_KANJI_NUMBERS_TO_KANJI = 'number|HK-MONEY-0004=0';
  LOOK_KANJI_NUMBERS_TO_DAIJI = 'number|HK-MONEY-0004=0';
  LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT = 'number|HK-MONEY-0005=0';
  LOOK_KANJI_NUMBERS_WITH_COMMAS = 'number|HK-COM-0005=0';

implementation

end.
