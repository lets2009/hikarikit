{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 帳票の組み立てモジュール（report。Python 版 hikarikit.report の Object Pascal 版）。
  キーが変わる所の小計・合計、改ページ、表示の整え（幅・桁区切り・全角）。 }
unit HikariKit.Report;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore;

type
  TBreak = class
  public
    class function InsertTotals(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
    class function BreakLevels(const Table: TBizTable; const Keys: UnicodeString): TI64Array;
    class function RunningTotal(const Table: TBizTable; const Spec: UnicodeString): TUniStringArray;
  end;

  TPage = class
  public
    class function Breaks(const Kinds: TUniStringArray; PerPage: Int64; const Spec: UnicodeString): TI64Array;
    class function Numbers(const Kinds: TUniStringArray; PerPage: Int64; const Spec: UnicodeString): TI64Array;
    class function Carry(const Amounts: TUniStringArray; const Pages: TI64Array): TBizTable;
  end;

  TFormat = class
  public
    class function BlankRepeats(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
    class function DisplayWidth(const Text: UnicodeString): Int64;
    class function Fit(const Text: UnicodeString; Width, Align, Overflow: Int64): UnicodeString;
    class function Amount(const Value: UnicodeString; Width, NegStyle: Int64; Comma, Fullwidth: Boolean): UnicodeString;
  end;

implementation

uses
  HikariKit.Report.ErrorCodes, HikariKit.ComErrorCodes;

const
  KEY_MAX = 8;
  PER_PAGE_MAX = 1000;

function SpecStr(const Sp: TSpec; const Name, Def: UnicodeString): UnicodeString;
begin
  if SpecHas(Sp, Name) then
    Result := SpecGet(Sp, Name)
  else
    Result := Def;
end;

function Digs(const S: UnicodeString): Boolean;
begin
  Result := IsAsciiDigits(S);
end;

{ 1,2,3（1 始まりの列番号）→ 配列。重複・0・形の誤りは !INVALID@What }
function Cols(const S, What: UnicodeString): TIntArray;
var
  Parts: TUniStringArray;
  I, J, V: Integer;
begin
  Result := nil;
  if S = '' then
    Exit;
  Parts := SplitChar(S, ',');
  SetLength(Result, Length(Parts));
  for I := 0 to High(Parts) do
  begin
    if (not Digs(Parts[I])) or (Length(Parts[I]) > 4) then
      RaiseInvalidAt(What, '列番号が不正です', REPORT_E_BAD_COLUMN_LIST);
    V := StrToInt(string(Parts[I]));
    if V < 1 then
      RaiseInvalidAt(What, '列番号が不正です', REPORT_E_BAD_COLUMN_LIST);
    for J := 0 to I - 1 do
      if Result[J] = V then
        RaiseInvalidAt(What, '列番号が重複しています', REPORT_E_BAD_COLUMN_LIST);
    Result[I] := V;
  end;
end;

function InArr(const A: TIntArray; V: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to High(A) do
    if A[I] = V then
      Result := True;
end;

function Rect(const Rows: TBizTable): Integer;
var
  I: Integer;
begin
  Result := 0;
  if Length(Rows) = 0 then
    Exit;
  Result := Length(Rows[0]);
  for I := 0 to High(Rows) do
    if Length(Rows[I]) <> Result then
      RaiseInvalid('行の列数がそろっていません', REPORT_E_RAGGED_ROWS);
  if Result < 1 then
    RaiseInvalid('列がありません', REPORT_E_NO_COLUMNS);
end;

function Levels(const Rows: TBizTable; const Keys: TIntArray): TIntArray;
var
  I, J, Lv: Integer;
begin
  Result := nil;
  SetLength(Result, Length(Rows));
  for I := 0 to High(Rows) do
  begin
    Lv := 0;
    if I > 0 then
      for J := 0 to High(Keys) do
        if Rows[I][Keys[J] - 1] <> Rows[I - 1][Keys[J] - 1] then
        begin
          Lv := J + 1;
          Break;
        end;
    Result[I] := Lv;
  end;
end;

function ToI64(const A: TIntArray): TI64Array;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(A));
  for I := 0 to High(A) do
    Result[I] := A[I];
end;

{ 合計する列の値を読む（共通の桁数にそろえる） }
procedure SumCol(const Rows: TBizTable; C: Integer; out Xs: TI64Array; out S: Integer);
var
  Ps: array of TDec;
  I: Integer;
begin
  SetLength(Ps, Length(Rows));
  S := 0;
  for I := 0 to High(Rows) do
  begin
    Ps[I] := ParseDec(Rows[I][C - 1]);
    if Ps[I].Sc > S then
      S := Ps[I].Sc;
  end;
  Xs := nil;
  SetLength(Xs, Length(Rows));
  for I := 0 to High(Rows) do
    Xs[I] := Rescale(Ps[I].M, Ps[I].Sc, S);
end;

class function TBreak.InsertTotals(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
const
  KNOWN: array[0..14] of UnicodeString = ('keys', 'sum', 'grand', 'labelcol', 'single', 'detail', 'g',
    's1', 's2', 's3', 's4', 's5', 's6', 's7', 's8');
var
  Sp: TSpec;
  Keys, Sums, Lcs: TIntArray;
  Grand, Single, Detail: Int64;
  LabelCol, NKeys, W, I, J, C, K, Lev, N: Integer;
  HasLabel: Boolean;
  Labels: TUniStringArray;
  GLabel: UnicodeString;
  Sc: TIntArray;
  Xs: array of TI64Array;
  Lv: TIntArray;
  Acc: array of array of TBig;
  Cnt: TIntArray;
  Buf: TRowBuf;
  Row: TUniStringArray;

  function TotalRow(Level, ILast: Integer): TUniStringArray;
  var
    Rw: TUniStringArray;
    Jj, Cc: Integer;
    Head: UnicodeString;
  begin
    SetLength(Rw, W + 1);
    for Jj := 0 to W do
      Rw[Jj] := '';
    for Jj := 0 to Level - 1 do
      Rw[Keys[Jj]] := Table[ILast][Keys[Jj] - 1];
    for Cc := 0 to High(Sums) do
      Rw[Sums[Cc]] := FmtAnsBig(Acc[Level][Cc], Sc[Cc]);
    if HasLabel then
    begin
      if Level >= 1 then
        Rw[LabelCol] := Labels[Level]
      else
        Rw[LabelCol] := GLabel;
    end;
    if Level >= 1 then
      Head := 'S' + IntStr(Level)
    else
      Head := 'G';
    Rw[0] := Head;
    Result := Rw;
  end;

  procedure Close(LevelFrom, ILast: Integer);
  var
    Lv2, Cc: Integer;
  begin
    for Lv2 := NKeys downto LevelFrom do
    begin
      if (Cnt[Lv2] >= 2) or (Single = 1) then
        RowAdd(Buf, TotalRow(Lv2, ILast));
      for Cc := 0 to High(Sums) do
        Acc[Lv2][Cc] := BigOf(0);
      Cnt[Lv2] := 0;
    end;
  end;

begin
  try
    NeedRows(Length(Table));
    Sp := ParseSpec(Spec, KNOWN, []);
    Keys := Cols(SpecStr(Sp, 'keys', ''), 'keys');
    Sums := Cols(SpecStr(Sp, 'sum', ''), 'sum');
    Grand := SpecIntDef(Sp, 'grand', 0, 1, 1);
    Single := SpecIntDef(Sp, 'single', 0, 1, 1);
    Detail := SpecIntDef(Sp, 'detail', 0, 1, 1);
    HasLabel := SpecHas(Sp, 'labelcol');
    LabelCol := 0;
    if HasLabel then
    begin
      Lcs := Cols(SpecGet(Sp, 'labelcol'), 'labelcol');
      if Length(Lcs) <> 1 then
        RaiseInvalidAt('labelcol', 'labelcol は列 1 つです', REPORT_E_BAD_LABEL_COLUMN);
      LabelCol := Lcs[0];
    end;
    if Length(Keys) > KEY_MAX then
      RaiseInvalidAt('keys', 'キーは 8 つまでです', REPORT_E_TOO_MANY_KEYS);
    for I := 0 to High(Sums) do
      if InArr(Keys, Sums[I]) then
        RaiseInvalidAt('sum', 'キーの列は合計できません', REPORT_E_SUM_KEY_OVERLAP);
    if HasLabel and (InArr(Keys, LabelCol) or InArr(Sums, LabelCol)) then
      RaiseInvalidAt('labelcol', '見出しの列がキー・合計の列と重なっています', REPORT_E_BAD_LABEL_COLUMN);
    NKeys := Length(Keys);
    SetLength(Labels, NKeys + 1);
    for J := 1 to NKeys do
      Labels[J] := SpecStr(Sp, 's' + IntStr(J), '小計');
    GLabel := SpecStr(Sp, 'g', '合計');
    for J := 0 to High(Sp.Names) do
      if (Length(Sp.Names[J]) >= 2) and (Sp.Names[J][1] = 's') and Digs(Copy(Sp.Names[J], 2, Length(Sp.Names[J]))) then
        if StrToInt(string(Copy(Sp.Names[J], 2, Length(Sp.Names[J])))) > NKeys then
          RaiseInvalidAt(Sp.Names[J], 'キーの数より大きい段の見出しです', REPORT_E_BAD_LEVEL_LABEL);
    W := Rect(Table);
    for I := 0 to High(Keys) do
      if Keys[I] > W then
        RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    for I := 0 to High(Sums) do
      if Sums[I] > W then
        RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    if HasLabel and (LabelCol > W) then
      RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    Result := nil;
    if Length(Table) = 0 then
      Exit;
    SetLength(Sc, Length(Sums));
    SetLength(Xs, Length(Sums));
    for C := 0 to High(Sums) do
      SumCol(Table, Sums[C], Xs[C], Sc[C]);
    Lv := Levels(Table, Keys);
    N := Length(Table);
    SetLength(Acc, NKeys + 1);
    SetLength(Cnt, NKeys + 1);
    for K := 0 to NKeys do
    begin
      SetLength(Acc[K], Length(Sums));
      for C := 0 to High(Sums) do
        Acc[K][C] := BigOf(0);
      Cnt[K] := 0;
    end;
    Buf.N := 0;
    Buf.A := nil;
    for I := 0 to N - 1 do
    begin
      if (I > 0) and (Lv[I] > 0) then
        Close(Lv[I], I - 1);
      if Detail = 1 then
      begin
        SetLength(Row, Length(Table[I]) + 1);
        Row[0] := 'D';
        for J := 0 to High(Table[I]) do
          Row[J + 1] := Table[I][J];
        RowAdd(Buf, Row);
        Row := nil;
      end;
      for Lev := 0 to NKeys do
      begin
        for C := 0 to High(Sums) do
          Acc[Lev][C] := Acc[Lev][C] + BigOf(Xs[C][I]);
        Inc(Cnt[Lev]);
      end;
    end;
    Close(1, N - 1);
    if Grand = 1 then
      RowAdd(Buf, TotalRow(0, N - 1));
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BREAK_INSERT_TOTALS, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

class function TBreak.BreakLevels(const Table: TBizTable; const Keys: UnicodeString): TI64Array;
var
  Ks: TIntArray;
  W, I: Integer;
begin
  try
    NeedRows(Length(Table));
    Ks := Cols(Keys, 'keys');
    if Length(Ks) > KEY_MAX then
      RaiseInvalidAt('keys', 'キーは 8 つまでです', REPORT_E_TOO_MANY_KEYS);
    W := Rect(Table);
    for I := 0 to High(Ks) do
      if Ks[I] > W then
        RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    Result := ToI64(Levels(Table, Ks));
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BREAK_BREAK_LEVELS, [LkCount(Length(Table)), Keys]);
      raise;
    end;
  end;
end;

class function TBreak.RunningTotal(const Table: TBizTable; const Spec: UnicodeString): TUniStringArray;
var
  Sp: TSpec;
  Keys, Sc: TIntArray;
  W, I, S: Integer;
  Xs: TI64Array;
  Lv: TIntArray;
  T: TBig;
begin
  try
    NeedRows(Length(Table));
    Sp := ParseSpec(Spec, ['keys', 'sum'], []);
    Keys := Cols(SpecStr(Sp, 'keys', ''), 'keys');
    Sc := Cols(SpecStr(Sp, 'sum', ''), 'sum');
    if Length(Sc) <> 1 then
      RaiseInvalidAt('sum', 'sum は列 1 つです', REPORT_E_BAD_SUM_COUNT);
    if Length(Keys) > KEY_MAX then
      RaiseInvalidAt('keys', 'キーは 8 つまでです', REPORT_E_TOO_MANY_KEYS);
    W := Rect(Table);
    for I := 0 to High(Keys) do
      if Keys[I] > W then
        RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    if Sc[0] > W then
      RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    Result := nil;
    if Length(Table) = 0 then
    begin
      Exit;
    end;
    SumCol(Table, Sc[0], Xs, S);
    Lv := Levels(Table, Keys);
    SetLength(Result, Length(Xs));
    T := BigOf(0);
    for I := 0 to High(Xs) do
    begin
      if Lv[I] > 0 then
        T := BigOf(0);
      T := T + BigOf(Xs[I]);
      Result[I] := FmtAnsBig(T, S);
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_BREAK_RUNNING_TOTAL, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

procedure NeedKinds(const Ks: TUniStringArray);
var
  I: Integer;
  K: UnicodeString;
begin
  for I := 0 to High(Ks) do
  begin
    K := Ks[I];
    if not ((K = 'D') or (K = 'G') or ((Length(K) = 2) and (K[1] = 'S') and (K[2] >= '1') and (K[2] <= '8'))) then
      RaiseInvalid('行の種類が不正です', REPORT_E_BAD_ROW_KIND);
  end;
end;

function PageStarts(const Kinds: TUniStringArray; PerPage: Integer; const Sp: TSpec): TIntArray;
var
  Head, Keep, Newpage, Cap, N, I, PageStart, Cnt, J, T, Ns: Integer;
  Forced, NewP: Boolean;
  Buf: TI64Buf;
  K: UnicodeString;
begin
  Head := Integer(SpecIntDef(Sp, 'head', 0, PER_PAGE_MAX, 0));
  Keep := Integer(SpecIntDef(Sp, 'keep', 0, 1, 1));
  Newpage := Integer(SpecIntDef(Sp, 'newpage', 0, KEY_MAX, 0));
  Cap := PerPage - Head;
  if Cap < 1 then
    RaiseInvalidAt('head', '見出しの行数が 1 ページの行数以上です', REPORT_E_HEAD_TOO_LARGE);
  N := Length(Kinds);
  Result := nil;
  if N = 0 then
    Exit;
  Buf.N := 0;
  Buf.A := nil;
  PageStart := 0;
  I64Add(Buf, 0);
  Forced := False;
  J := 0;
  for I := 0 to N - 1 do
  begin
    if I > PageStart then
    begin
      Cnt := I - PageStart;
      NewP := False;
      if Forced then
      begin
        NewP := True;
        J := I;
      end
      else if Cnt >= Cap then
      begin
        NewP := True;
        J := I;
        if (Keep = 1) and (Kinds[I] <> 'D') then
        begin
          T := I;
          while (T > PageStart + 1) and (Kinds[T] <> 'D') do
            Dec(T);
          if Kinds[T] = 'D' then
            J := T;
        end;
      end;
      if NewP then
      begin
        I64Add(Buf, J);
        PageStart := J;
      end;
    end;
    K := Kinds[I];
    Ns := 0;
    if K[1] = 'S' then
      Ns := Ord(K[2]) - Ord('0');
    Forced := (Newpage > 0) and (K[1] = 'S') and (Ns <= Newpage);
  end;
  SetLength(Result, Buf.N);
  for I := 0 to Buf.N - 1 do
    Result[I] := Integer(Buf.A[I]);
end;

function PerPageOf(V: Int64): Integer;
begin
  if V < 1 then
    RaiseInvalid('1 ページの行数は 1 以上です', REPORT_E_PER_PAGE_TOO_SMALL);
  if V > PER_PAGE_MAX then
    RaiseRange('1 ページの行数は 1000 までです', REPORT_E_PER_PAGE_TOO_LARGE);
  Result := Integer(V);
end;

class function TPage.Breaks(const Kinds: TUniStringArray; PerPage: Int64; const Spec: UnicodeString): TI64Array;
var
  Pp: Integer;
  Sp: TSpec;
  St: TIntArray;
  I: Integer;
begin
  try
    NeedList(Length(Kinds));
    NeedKinds(Kinds);
    Pp := PerPageOf(PerPage);
    Sp := ParseSpec(Spec, ['head', 'keep', 'newpage'], []);
    St := PageStarts(Kinds, Pp, Sp);
    Result := nil;
    SetLength(Result, Length(St));
    for I := 0 to High(St) do
      Result[I] := St[I] + 1;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PAGE_BREAKS, [LkCount(Length(Kinds)), PerPage, Spec]);
      raise;
    end;
  end;
end;

class function TPage.Numbers(const Kinds: TUniStringArray; PerPage: Int64; const Spec: UnicodeString): TI64Array;
var
  Pp, I, Pg, Nxt: Integer;
  Sp: TSpec;
  St: TIntArray;
begin
  try
    NeedList(Length(Kinds));
    NeedKinds(Kinds);
    Pp := PerPageOf(PerPage);
    Sp := ParseSpec(Spec, ['head', 'keep', 'newpage'], []);
    St := PageStarts(Kinds, Pp, Sp);
    Result := nil;
    SetLength(Result, Length(Kinds));
    Pg := 0;
    Nxt := 0;
    for I := 0 to High(Kinds) do
    begin
      while (Nxt < Length(St)) and (St[Nxt] <= I) do
      begin
        Inc(Pg);
        Inc(Nxt);
      end;
      Result[I] := Pg;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PAGE_NUMBERS, [LkCount(Length(Kinds)), PerPage, Spec]);
      raise;
    end;
  end;
end;

class function TPage.Carry(const Amounts: TUniStringArray; const Pages: TI64Array): TBizTable;
var
  I, S, J: Integer;
  Ps: array of TDec;
  Has: array of Boolean;
  Xs: TI64Array;
  Tot: TBigArray;
  Cin, Cout: TBig;
  NPage: Int64;
begin
  try
    NeedList(Length(Amounts));
    NeedList(Length(Pages));
    if Length(Amounts) <> Length(Pages) then
      RaiseInvalid('件数が違います', REPORT_E_COUNT_MISMATCH);
    Result := nil;
    if Length(Pages) = 0 then
      Exit;
    if Pages[0] <> 1 then
      RaiseInvalid('ページ番号は 1 から 0 か 1 ずつ増えます', REPORT_E_BAD_PAGE_NUMBERS);
    for I := 1 to High(Pages) do
      if (Pages[I] - Pages[I - 1] <> 0) and (Pages[I] - Pages[I - 1] <> 1) then
        RaiseInvalid('ページ番号は 1 から 0 か 1 ずつ増えます', REPORT_E_BAD_PAGE_NUMBERS);
    SetLength(Ps, Length(Amounts));
    SetLength(Has, Length(Amounts));
    S := 0;
    for I := 0 to High(Amounts) do
    begin
      Has[I] := Amounts[I] <> '';
      if Has[I] then
      begin
        Ps[I] := ParseDec(Amounts[I]);
        if Ps[I].Sc > S then
          S := Ps[I].Sc;
      end;
    end;
    SetLength(Xs, Length(Amounts));
    for I := 0 to High(Amounts) do
      if Has[I] then
        Xs[I] := Rescale(Ps[I].M, Ps[I].Sc, S)
      else
        Xs[I] := 0;
    NPage := Pages[High(Pages)];
    SetLength(Tot, Integer(NPage) + 1);
    for J := 0 to Integer(NPage) do
      Tot[J] := BigOf(0);
    for I := 0 to High(Pages) do
      Tot[Integer(Pages[I])] := Tot[Integer(Pages[I])] + BigOf(Xs[I]);
    SetLength(Result, Integer(NPage));
    Cin := BigOf(0);
    for J := 1 to Integer(NPage) do
    begin
      Cout := Cin + Tot[J];
      Result[J - 1] := Cells([IntStr(J), FmtAnsBig(Cin, S), FmtAnsBig(Tot[J], S), FmtAnsBig(Cout, S)]);
      Cin := Cout;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PAGE_CARRY, [LkCount(Length(Amounts)), LkCount(Length(Pages))]);
      raise;
    end;
  end;
end;

function CpWidth(O: Integer): Integer;
begin
  if (O < $20) or (O = $7F) then
    RaiseInvalid('制御文字は幅を決められません', REPORT_E_CONTROL_CHAR);
  if ((O >= $20) and (O <= $7E)) or ((O >= $FF61) and (O <= $FF9F)) then
    Result := 1
  else
    Result := 2;
end;

function WidthOf(const S: UnicodeString): Integer;
var
  I, L, Cp: Integer;
begin
  Result := 0;
  I := 1;
  while I <= Length(S) do
  begin
    Cp := CodePointAt(S, I, L);
    Inc(I, L);
    Inc(Result, CpWidth(Cp));
  end;
end;

function NeedRangeI(V, Lo, Hi: Int64; const Code: UnicodeString = COM_E_BAD_ENUM): Int64;
begin
  if (V < Lo) or (V > Hi) then
    RaiseInvalid('範囲の外です', Code);
  Result := V;
end;

class function TFormat.BlankRepeats(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Sp: TSpec;
  C, St: TIntArray;
  Mode: Int64;
  W, I, J, Cc: Integer;
  Same, Eq: Boolean;
begin
  try
    NeedRows(Length(Table));
    Sp := ParseSpec(Spec, ['cols', 'mode', 'starts'], []);
    C := Cols(SpecStr(Sp, 'cols', ''), 'cols');
    Mode := SpecIntDef(Sp, 'mode', 0, 1, 0);
    St := Cols(SpecStr(Sp, 'starts', ''), 'starts');
    W := Rect(Table);
    for I := 0 to High(C) do
      if C[I] > W then
        RaiseInvalid('列番号が列数を超えています', REPORT_E_COLUMN_OUT_OF_TABLE);
    Result := nil;
    SetLength(Result, Length(Table));
    for I := 0 to High(Table) do
    begin
      Result[I] := Copy(Table[I], 0, Length(Table[I]));
      if (I > 0) and not InArr(St, I + 1) then
      begin
        Same := True;
        for J := 0 to High(C) do
        begin
          Cc := C[J] - 1;
          Eq := Table[I][Cc] = Table[I - 1][Cc];
          if Mode = 0 then
          begin
            Same := Same and Eq;
            if Same then
              Result[I][Cc] := '';
          end
          else if Eq then
            Result[I][Cc] := '';
        end;
      end;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_BLANK_REPEATS, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

class function TFormat.DisplayWidth(const Text: UnicodeString): Int64;
begin
  try
    Result := WidthOf(Text);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_DISPLAY_WIDTH, [Text]);
      raise;
    end;
  end;
end;

function Spaces(N: Integer; const Ch: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to N do
    Result := Result + Ch;
end;

class function TFormat.Fit(const Text: UnicodeString; Width, Align, Overflow: Int64): UnicodeString;
var
  W, Al, Ov, Tw, Acc, Cw, I, L, Cp, Extra, Left: Integer;
  Txt: UnicodeString;
begin
  try
    W := Integer(NeedRangeI(Width, 0, 1000, REPORT_E_BAD_WIDTH));
    Al := Integer(NeedRangeI(Align, 0, 2));
    Ov := Integer(NeedRangeI(Overflow, 0, 1));
    Txt := Text;
    Tw := WidthOf(Txt);
    if Tw > W then
    begin
      if Ov = 0 then
        RaiseRange('幅に入りません', REPORT_E_TEXT_TOO_WIDE);
      Acc := 0;
      I := 1;
      while I <= Length(Text) do
      begin
        Cp := CodePointAt(Text, I, L);
        Cw := CpWidth(Cp);
        if Acc + Cw > W then
          Break;
        Inc(Acc, Cw);
        Inc(I, L);
      end;
      Txt := Copy(Text, 1, I - 1);
      Tw := Acc;
    end;
    Extra := W - Tw;
    if Al = 0 then
      Result := Txt + Spaces(Extra, ' ')
    else if Al = 1 then
      Result := Spaces(Extra, ' ') + Txt
    else
    begin
      Left := Extra div 2;
      Result := Spaces(Left, ' ') + Txt + Spaces(Extra - Left, ' ');
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_FIT, [Text, Width, Align, Overflow]);
      raise;
    end;
  end;
end;

class function TFormat.Amount(const Value: UnicodeString; Width, NegStyle: Int64; Comma, Fullwidth: Boolean): UnicodeString;
const
  FW_DIGIT = '０１２３４５６７８９';
var
  V: TDec;
  W, Ns, Tw, K, I, P: Integer;
  Neg: Boolean;
  Body, Ip, Fp, S, Res, Pad: UnicodeString;
  A: Int64;
begin
  try
    V := ParseDec(Value);
    W := Integer(NeedRangeI(Width, 0, 1000, REPORT_E_BAD_WIDTH));
    Ns := Integer(NeedRangeI(NegStyle, 0, 4));
    Neg := V.M < 0;
    A := V.M;
    if A < 0 then
      A := -A;
    Body := FmtDec(A, V.Sc);
    P := IndexOfChar(Body, '.');
    if P > 0 then
    begin
      Ip := Copy(Body, 1, P - 1);
      Fp := Copy(Body, P + 1, Length(Body));
    end
    else
    begin
      Ip := Body;
      Fp := '';
    end;
    if Comma then
    begin
      Res := '';
      while Length(Ip) > 3 do
      begin
        Res := ',' + Copy(Ip, Length(Ip) - 2, 3) + Res;
        Ip := Copy(Ip, 1, Length(Ip) - 3);
      end;
      Ip := Ip + Res;
    end;
    S := Ip;
    if Fp <> '' then
      S := S + '.' + Fp;
    if Fullwidth then
    begin
      Res := '';
      for I := 1 to Length(S) do
        if S[I] = ',' then
          Res := Res + '，'
        else if S[I] = '.' then
          Res := Res + '．'
        else
          Res := Res + FW_DIGIT[Ord(S[I]) - Ord('0') + 1];
      S := Res;
    end;
    if Neg then
    begin
      case Ns of
        0: if Fullwidth then S := '－' + S else S := '-' + S;
        1: S := '▲' + S;
        2: S := '△' + S;
        3: if Fullwidth then S := '（' + S + '）' else S := '(' + S + ')';
      else
        if Fullwidth then S := S + '－' else S := S + '-';
      end;
    end;
    Tw := WidthOf(S);
    if (Tw > W) and (W > 0) then
      RaiseRange('幅に入りません', REPORT_E_TEXT_TOO_WIDE);
    if Fullwidth then
      Pad := '　'
    else
      Pad := ' ';
    if W > 0 then
    begin
      if Fullwidth then
      begin
        K := (W - Tw) div 2;
        S := Spaces(K, Pad) + S;
        if (W - Tw) mod 2 <> 0 then
          S := ' ' + S;
      end
      else
      begin
        K := W - Tw;
        S := Spaces(K, Pad) + S;
      end;
    end;
    Result := S;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_FORMAT_AMOUNT, [Value, Width, NegStyle, Comma, Fullwidth]);
      raise;
    end;
  end;
end;

end.
