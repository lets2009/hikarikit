{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit CSV・TSV・Excel のセル番地のモジュール（csv。Python 版 hikarikit.csv の Object Pascal 版）。
  表は「行 × 文字列の列」。区切り delim: 0 ,・1 タブ・2 ;・3 |。仕様は 説明書_CSVモジュール.md。 }
unit HikariKit.Csv;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TCsvLine = class
  public
    class function QuoteField(const S: UnicodeString; Delim, Mode: Int64): UnicodeString;
    class function NeutralizeFormula(const S: UnicodeString; AllowNumbers: Boolean): UnicodeString;
    class function ParseRecord(const Text: UnicodeString; Delim: Int64): TBizTable;
    class function FormatRecord(const Table: TBizTable; Delim, Mode: Int64): UnicodeString;
  end;

  TCsvSheet = class
  public
    class function Parse(const Text: UnicodeString; Delim: Int64; Bom: Boolean): TBizTable;
    class function Format(const Table: TBizTable; Delim, Newline, Mode, Flags: Int64): UnicodeString;
    class function DetectDelimiter(const Text: UnicodeString): Int64;
    class function RecordCount(const Text: UnicodeString; Delim: Int64): Int64;
    class function ColumnCounts(const Text: UnicodeString; Delim: Int64): TI64Array;
    class function CheckColumns(const Text: UnicodeString; Delim, Expected: Int64): Int64;
    { 範囲の外は False（!NULL） }
    class function GetCell(const Text: UnicodeString; Delim, Row, Col: Int64; out Value: UnicodeString): Boolean;
  end;

  TCsvCell = class
  public
    class function ColumnToNumber(const Letters: UnicodeString): Int64;
    class function NumberToColumn(N: Int64): UnicodeString;
    class function ParseRef(const Ref: UnicodeString): TI64Array;
    class function FormatRef(Col, Row, Absolute: Int64): UnicodeString;
    class function ParseRange(const Ref: UnicodeString): TI64Array;
  end;

implementation

uses
  HikariKit.ComErrorCodes, HikariKit.Csv.ErrorCodes;

const
  MAX_COL = 16384;
  MAX_ROW = 1048576;
  MAX_RECORDS = 1000000;
  BOM_CH = WideChar($FEFF);

function DelimCh(D: Int64): WideChar;
begin
  case D of
    0: Result := ',';
    1: Result := #9;
    2: Result := ';';
    3: Result := '|';
  else
    Result := ',';
    RaiseInvalid('区切りの番号が不正です', COM_E_BAD_ENUM);
  end;
end;

function IsDigitsStr(const T: UnicodeString): Boolean;
begin
  Result := IsAsciiDigits(T);
end;

function IsPlainNumber(const S: UnicodeString): Boolean;
var
  T, A, B: UnicodeString;
  P: Integer;
begin
  Result := False;
  if (Length(S) > 0) and (S[1] = '-') then
    T := Copy(S, 2, MaxInt)
  else
    T := S;
  if T = '' then
    Exit;
  P := Pos('.', T);
  if P > 0 then
  begin
    A := Copy(T, 1, P - 1);
    B := Copy(T, P + 1, MaxInt);
    Result := IsDigitsStr(A) and IsDigitsStr(B);
  end
  else
    Result := IsDigitsStr(T);
end;

function Quote(const S: UnicodeString; D: WideChar; Mode: Int64): UnicodeString;
var
  Need: Boolean;
  I, K: Integer;
  R: UnicodeString;
begin
  if (Mode < 0) or (Mode > 2) then
    RaiseInvalid('引用の番号が不正です', COM_E_BAD_ENUM);
  Need := False;
  for I := 1 to Length(S) do
    if (S[I] = D) or (S[I] = '"') or (S[I] = #13) or (S[I] = #10) then
    begin
      Need := True;
      Break;
    end;
  if Mode = 1 then
    Need := True
  else if Mode = 2 then
    Need := Need or not ((S = '') or IsPlainNumber(S));
  if not Need then
  begin
    Result := S;
    Exit;
  end;
  R := '';
  SetLength(R, Length(S) * 2 + 2);
  K := 1;
  R[K] := '"';
  for I := 1 to Length(S) do
  begin
    if S[I] = '"' then
    begin
      Inc(K);
      R[K] := '"';
    end;
    Inc(K);
    R[K] := S[I];
  end;
  Inc(K);
  R[K] := '"';
  SetLength(R, K);
  Result := R;
end;

function ParseRecords(const Text: UnicodeString; D: WideChar): TBizTable;
var
  I, N, J, NRec, NF, Cap: Integer;
  Row: TUniStringArray;
  Buf: UnicodeString;
  K: Integer;
  C: WideChar;
begin
  Result := nil;
  NRec := 0;
  I := 1;
  N := Length(Text);
  while I <= N do
  begin
    Row := nil;
    NF := 0;
    while True do
    begin
      if (I <= N) and (Text[I] = '"') then
      begin
        Inc(I);
        Buf := '';
        K := 0;
        Cap := 0;
        while True do
        begin
          if I > N then
            RaiseParse('引用符が閉じていません', CSV_E_UNCLOSED_QUOTE);
          C := Text[I];
          if C = '"' then
          begin
            if (I < N) and (Text[I + 1] = '"') then
            begin
              if K >= Cap then
              begin
                Cap := Cap * 2 + 16;
                SetLength(Buf, Cap);
              end;
              Inc(K);
              Buf[K] := '"';
              Inc(I, 2);
              Continue;
            end;
            Inc(I);
            Break;
          end;
          if K >= Cap then
          begin
            Cap := Cap * 2 + 16;
            SetLength(Buf, Cap);
          end;
          Inc(K);
          Buf[K] := C;
          Inc(I);
        end;
        SetLength(Buf, K);
        if NF >= Length(Row) then
          SetLength(Row, Length(Row) * 2 + 4);
        Row[NF] := Buf;
        Inc(NF);
        if (I <= N) and (Text[I] <> D) and (Text[I] <> #13) and (Text[I] <> #10) then
          RaiseParse('閉じ引用符のあとに余計な文字があります', CSV_E_TEXT_AFTER_QUOTE);
      end
      else
      begin
        J := I;
        while (J <= N) and (Text[J] <> D) and (Text[J] <> #13) and (Text[J] <> #10) do
          Inc(J);
        if NF >= Length(Row) then
          SetLength(Row, Length(Row) * 2 + 4);
        Row[NF] := Copy(Text, I, J - I);
        Inc(NF);
        I := J;
      end;
      if (I <= N) and (Text[I] = D) then
      begin
        Inc(I);
        if I > N then
        begin
          if NF >= Length(Row) then
            SetLength(Row, Length(Row) * 2 + 4);
          Row[NF] := '';
          Inc(NF);
          Break;
        end;
        Continue;
      end;
      Break;
    end;
    SetLength(Row, NF);
    if NRec >= Length(Result) then
      SetLength(Result, Length(Result) * 2 + 16);
    Result[NRec] := Row;
    Inc(NRec);
    if NRec > MAX_RECORDS then
      RaiseRange('行が多すぎます', CSV_E_TOO_MANY_RECORDS);
    if I <= N then
    begin
      if Text[I] = #13 then
      begin
        if (I < N) and (Text[I + 1] = #10) then
          Inc(I, 2)
        else
          Inc(I);
      end
      else
        Inc(I);
    end;
  end;
  SetLength(Result, NRec);
end;

function SheetParse(const Text: UnicodeString; Delim: Int64; Bom: Boolean): TBizTable;
var
  D: WideChar;
  T: UnicodeString;
begin
  D := DelimCh(Delim);
  T := Text;
  if Bom and (Length(T) > 0) and (T[1] = BOM_CH) then
    T := Copy(T, 2, MaxInt);
  Result := ParseRecords(T, D);
end;

{ ---- TCsvLine ---- }

class function TCsvLine.QuoteField(const S: UnicodeString; Delim, Mode: Int64): UnicodeString;
begin
  try
    Result := Quote(S, DelimCh(Delim), Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_LINE_QUOTE_FIELD, [S, Delim, Mode]);
      raise;
    end;
  end;
end;

class function TCsvLine.NeutralizeFormula(const S: UnicodeString; AllowNumbers: Boolean): UnicodeString;
begin
  if (S <> '') and ((S[1] = '=') or (S[1] = '+') or (S[1] = '-') or (S[1] = '@') or (S[1] = #9) or (S[1] = #13)) then
  begin
    if AllowNumbers and IsPlainNumber(S) then
      Result := S
    else
      Result := '''' + S;
  end
  else
    Result := S;
end;

class function TCsvLine.ParseRecord(const Text: UnicodeString; Delim: Int64): TBizTable;
var
  D: WideChar;
begin
  try
    D := DelimCh(Delim);
    Result := ParseRecords(Text, D);
    if Length(Result) <> 1 then
      RaiseParse('1 件ではありません', CSV_E_NOT_ONE_RECORD);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_LINE_PARSE_RECORD, [Text, Delim]);
      raise;
    end;
  end;
end;

function JoinRow(const Row: TUniStringArray; D: WideChar; Mode: Int64): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(Row) do
  begin
    if I > 0 then
      Result := Result + D;
    Result := Result + Quote(Row[I], D, Mode);
  end;
end;

class function TCsvLine.FormatRecord(const Table: TBizTable; Delim, Mode: Int64): UnicodeString;
var
  D: WideChar;
begin
  try
    D := DelimCh(Delim);
    if Length(Table) <> 1 then
      RaiseInvalid('1 行ではありません', CSV_E_NOT_ONE_ROW);
    Result := JoinRow(Table[0], D, Mode);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_LINE_FORMAT_RECORD, [LkCount(Length(Table)), Delim, Mode]);
      raise;
    end;
  end;
end;

{ ---- TCsvSheet ---- }

class function TCsvSheet.Parse(const Text: UnicodeString; Delim: Int64; Bom: Boolean): TBizTable;
begin
  try
    Result := SheetParse(Text, Delim, Bom);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SHEET_PARSE, [Text, Delim, Bom]);
      raise;
    end;
  end;
end;

class function TCsvSheet.Format(const Table: TBizTable; Delim, Newline, Mode, Flags: Int64): UnicodeString;
var
  D: WideChar;
  Nl: UnicodeString;
  I, K, Tot, L: Integer;
  Rows: TUniStringArray;
  R: UnicodeString;
begin
  try
    D := DelimCh(Delim);
    case Newline of
      0: Nl := #13#10;
      1: Nl := #10;
      2: Nl := #13;
    else
      Nl := '';
      RaiseInvalid('改行の番号が不正です', COM_E_BAD_ENUM);
    end;
    if (Flags < 0) or (Flags > 3) then
      RaiseInvalid('flags が不正です', CSV_E_BAD_FLAGS);
    Rows := nil;
    SetLength(Rows, Length(Table));
    Tot := 0;
    for I := 0 to High(Table) do
    begin
      Rows[I] := JoinRow(Table[I], D, Mode);
      Inc(Tot, Length(Rows[I]) + Length(Nl));
    end;
    R := '';
    SetLength(R, Tot + 2);
    K := 0;
    if (Flags and 1) <> 0 then
    begin
      Inc(K);
      R[K] := BOM_CH;
    end;
    for I := 0 to High(Rows) do
    begin
      if I > 0 then
      begin
        Move(Nl[1], R[K + 1], Length(Nl) * SizeOf(WideChar));
        Inc(K, Length(Nl));
      end;
      L := Length(Rows[I]);
      if L > 0 then
        Move(Rows[I][1], R[K + 1], L * SizeOf(WideChar));
      Inc(K, L);
    end;
    if ((Flags and 2) <> 0) and (Length(Table) > 0) then
    begin
      Move(Nl[1], R[K + 1], Length(Nl) * SizeOf(WideChar));
      Inc(K, Length(Nl));
    end;
    SetLength(R, K);
    Result := R;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SHEET_FORMAT, [LkCount(Length(Table)), Delim, Newline, Mode, Flags]);
      raise;
    end;
  end;
end;

class function TCsvSheet.DetectDelimiter(const Text: UnicodeString): Int64;
var
  T: UnicodeString;
  Counts: array[0..3] of Integer;
  InQ: Boolean;
  I, K, Best, Bc: Integer;
  C: WideChar;
begin
  T := Text;
  if (Length(T) > 0) and (T[1] = BOM_CH) then
    T := Copy(T, 2, MaxInt);
  for K := 0 to 3 do
    Counts[K] := 0;
  InQ := False;
  I := 1;
  while I <= Length(T) do
  begin
    C := T[I];
    if C = '"' then
    begin
      if InQ and (I < Length(T)) and (T[I + 1] = '"') then
      begin
        Inc(I, 2);
        Continue;
      end;
      InQ := not InQ;
    end
    else if not InQ then
    begin
      if (C = #13) or (C = #10) then
      begin
        if (Counts[0] > 0) or (Counts[1] > 0) or (Counts[2] > 0) or (Counts[3] > 0) then
          Break;
      end
      else
        for K := 0 to 3 do
          if C = DelimCh(K) then
            Inc(Counts[K]);
    end;
    Inc(I);
  end;
  Best := 0;
  Bc := Counts[0];
  for K := 1 to 3 do
    if Counts[K] > Bc then
    begin
      Best := K;
      Bc := Counts[K];
    end;
  Result := Best;
end;

class function TCsvSheet.RecordCount(const Text: UnicodeString; Delim: Int64): Int64;
begin
  try
    Result := Length(SheetParse(Text, Delim, True));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SHEET_RECORD_COUNT, [Text, Delim]);
      raise;
    end;
  end;
end;

class function TCsvSheet.ColumnCounts(const Text: UnicodeString; Delim: Int64): TI64Array;
var
  Recs: TBizTable;
  I: Integer;
begin
  try
    Recs := SheetParse(Text, Delim, True);
    Result := nil;
    SetLength(Result, Length(Recs));
    for I := 0 to High(Recs) do
      Result[I] := Length(Recs[I]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SHEET_COLUMN_COUNTS, [Text, Delim]);
      raise;
    end;
  end;
end;

class function TCsvSheet.CheckColumns(const Text: UnicodeString; Delim, Expected: Int64): Int64;
var
  Counts: TI64Array;
  Want: Int64;
  I: Integer;
begin
  try
    if Expected < 0 then
      RaiseInvalid('項目の数が負です', CSV_E_NEGATIVE_COLUMN_COUNT);
    Counts := ColumnCounts(Text, Delim);
    Result := 0;
    if Length(Counts) = 0 then
      Exit;
    if Expected = 0 then
      Want := Counts[0]
    else
      Want := Expected;
    for I := 0 to High(Counts) do
      if Counts[I] <> Want then
      begin
        Result := I + 1;
        Exit;
      end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SHEET_CHECK_COLUMNS, [Text, Delim, Expected]);
      raise;
    end;
  end;
end;

class function TCsvSheet.GetCell(const Text: UnicodeString; Delim, Row, Col: Int64; out Value: UnicodeString): Boolean;
var
  Recs: TBizTable;
begin
  try
    Value := '';
    if (Row < 1) or (Col < 1) then
      RaiseInvalid('行・列は 1 以上です', CSV_E_ROW_COL_TOO_SMALL);
    Recs := SheetParse(Text, Delim, True);
    if (Row > Length(Recs)) or (Col > Length(Recs[Row - 1])) then
    begin
      Result := False;
      Exit;
    end;
    Value := Recs[Row - 1][Col - 1];
    Result := True;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_SHEET_GET_CELL, [Text, Delim, Row, Col]);
      raise;
    end;
  end;
end;

{ ---- TCsvCell ---- }

function IsAlpha(C: WideChar): Boolean;
begin
  Result := ((C >= 'A') and (C <= 'Z')) or ((C >= 'a') and (C <= 'z'));
end;

function ColNum(const Letters: UnicodeString): Int64;
var
  I: Integer;
  C: Integer;
begin
  Result := 0;
  for I := 1 to Length(Letters) do
  begin
    C := Ord(Letters[I]);
    if C >= 97 then
      C := C - 32;
    Result := Result * 26 + (C - 64);
    if Result > MAX_COL then
      RaiseRange('列が XFD を超えています', CSV_E_COLUMN_BEYOND_XFD);
  end;
end;

function ColName(N: Int64): UnicodeString;
var
  R: Int64;
begin
  if N < 1 then
    RaiseInvalid('列番号は 1 以上です', CSV_E_COLUMN_NUMBER_TOO_SMALL);
  if N > MAX_COL then
    RaiseRange('列番号が 16384 を超えています', CSV_E_COLUMN_BEYOND_XFD);
  Result := '';
  while N > 0 do
  begin
    R := (N - 1) mod 26;
    N := (N - 1) div 26;
    Result := WideChar(65 + Integer(R)) + Result;
  end;
end;

procedure ParseRefImpl(const S: UnicodeString; out Col, Row: Int64);
var
  I, J: Integer;
  Letters, Digits: UnicodeString;
begin
  I := 1;
  if (Length(S) > 0) and (S[1] = '$') then
    I := 2;
  J := I;
  while (J <= Length(S)) and IsAlpha(S[J]) do
    Inc(J);
  Letters := Copy(S, I, J - I);
  if Letters = '' then
    RaiseInvalid('列の英字がありません', CSV_E_BAD_COLUMN_NAME);
  if (J <= Length(S)) and (S[J] = '$') then
    Inc(J);
  Digits := Copy(S, J, MaxInt);
  if (Digits = '') or (not IsAsciiDigits(Digits)) or (Digits[1] = '0') then
    RaiseInvalid('行番号が不正です', CSV_E_BAD_ROW_NUMBER);
  Col := ColNum(Letters);
  if (Length(Digits) > 7) or (DigitsToInt(Digits) > MAX_ROW) then
    RaiseRange('行が 1048576 を超えています', CSV_E_ROW_BEYOND_LIMIT);
  Row := DigitsToInt(Digits);
end;

class function TCsvCell.ColumnToNumber(const Letters: UnicodeString): Int64;
var
  I: Integer;
  Ok: Boolean;
begin
  try
    Ok := Letters <> '';
    for I := 1 to Length(Letters) do
      if not IsAlpha(Letters[I]) then
        Ok := False;
    if not Ok then
      RaiseInvalid('列名ではありません', CSV_E_BAD_COLUMN_NAME);
    Result := ColNum(Letters);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CELL_COLUMN_TO_NUMBER, [Letters]);
      raise;
    end;
  end;
end;

class function TCsvCell.NumberToColumn(N: Int64): UnicodeString;
begin
  try
    Result := ColName(N);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CELL_NUMBER_TO_COLUMN, [N]);
      raise;
    end;
  end;
end;

class function TCsvCell.ParseRef(const Ref: UnicodeString): TI64Array;
var
  C, R: Int64;
begin
  try
    ParseRefImpl(Ref, C, R);
    Result := nil;
    SetLength(Result, 2);
    Result[0] := C;
    Result[1] := R;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CELL_PARSE_REF, [Ref]);
      raise;
    end;
  end;
end;

class function TCsvCell.FormatRef(Col, Row, Absolute: Int64): UnicodeString;
var
  Name, Ca, Ra: UnicodeString;
begin
  try
    if (Absolute < 0) or (Absolute > 3) then
      RaiseInvalid('絶対参照の番号が不正です', COM_E_BAD_ENUM);
    Name := ColName(Col);
    if Row < 1 then
      RaiseInvalid('行番号は 1 以上です', CSV_E_BAD_ROW_NUMBER);
    if Row > MAX_ROW then
      RaiseRange('行が 1048576 を超えています', CSV_E_ROW_BEYOND_LIMIT);
    Ca := '';
    Ra := '';
    if (Absolute = 1) or (Absolute = 2) then
      Ca := '$';
    if (Absolute = 1) or (Absolute = 3) then
      Ra := '$';
    Result := Ca + Name + Ra + IntStr(Row);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CELL_FORMAT_REF, [Col, Row, Absolute]);
      raise;
    end;
  end;
end;

class function TCsvCell.ParseRange(const Ref: UnicodeString): TI64Array;
var
  A, B: UnicodeString;
  P, I, Cnt: Integer;
  C1, R1, C2, R2: Int64;
begin
  try
    Cnt := 0;
    for I := 1 to Length(Ref) do
      if Ref[I] = ':' then
        Inc(Cnt);
    if Cnt > 1 then
      RaiseInvalid('範囲の書き方が不正です', CSV_E_BAD_RANGE);
    P := Pos(':', Ref);
    if P > 0 then
    begin
      A := Copy(Ref, 1, P - 1);
      B := Copy(Ref, P + 1, MaxInt);
    end
    else
    begin
      A := Ref;
      B := Ref;
    end;
    ParseRefImpl(A, C1, R1);
    ParseRefImpl(B, C2, R2);
    Result := nil;
    SetLength(Result, 4);
    if C1 < C2 then Result[0] := C1 else Result[0] := C2;
    if R1 < R2 then Result[1] := R1 else Result[1] := R2;
    if C1 > C2 then Result[2] := C1 else Result[2] := C2;
    if R1 > R2 then Result[3] := R1 else Result[3] := R2;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CELL_PARSE_RANGE, [Ref]);
      raise;
    end;
  end;
end;

end.
