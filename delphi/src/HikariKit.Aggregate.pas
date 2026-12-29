{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 期間・分類の集計モジュール（aggregate。Python 版 hikarikit.aggregate の Object Pascal 版）。
  期間の名前・年齢階級・度数分布・クロス集計・キーごとの集計。日付は通日（DxToOrd）で計算する。 }
unit HikariKit.Aggregate;

interface

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, HikariKit.DatesCalc, HikariKit.DatesTerms;

type
  TPeriod = class
  public
    class function PeriodOf(const ADate: UnicodeString; Unit_: Int64; const Spec: UnicodeString): UnicodeString;
    class function ListPeriods(const FromDate, ToDate: UnicodeString; Unit_: Int64; const Spec: UnicodeString): TUniStringArray;
    class function ByPeriod(const Table: TBizTable; Unit_: Int64; const Spec: UnicodeString): TBizTable;
  end;

  TAge = class
  public
    class function AgeBand(Age, Width, OpenFrom: Int64): UnicodeString;
    class function ByAgeBand(const Births: TUniStringArray; const AsOf: UnicodeString; Width, OpenFrom: Int64): TBizTable;
  end;

  THistogram = class
  public
    class function Bins(const Values: TUniStringArray; const Spec: UnicodeString): TBizTable;
    class function ClassOf(const Value, Width, Start: UnicodeString; Right: Int64): TUniStringArray;
  end;

  TCross = class
  public
    class function Crosstab(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
  end;

  TGroup = class
  public
    class function GroupBy(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
  end;

implementation

uses
  HikariKit.Aggregate.ErrorCodes, HikariKit.Bizcore.ErrorCodes, HikariKit.ComErrorCodes, HikariKit.DatesCalc.ErrorCodes;

const
  SPAN_MAX = 36600;       // 期間の一覧・欠けた期間の補いで数える日数の上限
  AGE_MAX = 200;
  HIST_MAX = 10000;

{ YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID }
function PDate(const S: UnicodeString): Int64;
var
  I, Y, M, D: Integer;
begin
  if (Length(S) <> 10) or (S[5] <> '-') or (S[8] <> '-') then
    RaiseInvalid('日付の形が不正です', DATES_CALC_E_DATE_FORMAT);
  for I := 1 to 10 do
    if (I <> 5) and (I <> 8) and ((S[I] < '0') or (S[I] > '9')) then
      RaiseInvalid('日付の形が不正です', DATES_CALC_E_DATE_FORMAT);
  Y := StrToInt(string(Copy(S, 1, 4)));
  M := StrToInt(string(Copy(S, 6, 2)));
  D := StrToInt(string(Copy(S, 9, 2)));
  if (Y < 1) or (M < 1) or (M > 12) or (D < 1) or (D > DxDim(Y, M)) then
    RaiseInvalid('存在しない日付です', COM_E_NO_SUCH_DATE);
  Result := DxToOrd(Y, M, D);
end;

procedure ColDec(const Rows: TBizTable; C: Integer; out Xs: TI64Array; out S: Integer);
var
  Ps: array of TDec;
  I: Integer;
begin
  Xs := nil;
  S := 0;
  SetLength(Ps, Length(Rows));
  for I := 0 to High(Rows) do
  begin
    if Length(Rows[I]) <= C then
      RaiseInvalid('行の列が足りません', AGGREGATE_E_ROW_TOO_SHORT);
    Ps[I] := ParseDec(Rows[I][C]);
  end;
  if Length(Ps) = 0 then
    Exit;
  for I := 0 to High(Ps) do
    if Ps[I].Sc > S then
      S := Ps[I].Sc;
  SetLength(Xs, Length(Ps));
  for I := 0 to High(Ps) do
    Xs[I] := Rescale(Ps[I].M, Ps[I].Sc, S);
end;

procedure PeriodArgs(const Spec: UnicodeString; Unit_: Int64; out Start, Closing, Naming, Fill: Int64);
var
  Sp: TSpec;
begin
  Sp := ParseSpec(Spec, ['start', 'closing', 'naming', 'fill'], []);
  if (Unit_ in [3, 4, 5]) and not SpecHas(Sp, 'start') then
    RaiseInvalidAt('start', 'start が必要です', BIZCORE_E_SPEC_MISSING_NAME);
  if (Unit_ = 7) and not SpecHas(Sp, 'closing') then
    RaiseInvalidAt('closing', 'closing が必要です', BIZCORE_E_SPEC_MISSING_NAME);
  Start := SpecIntDef(Sp, 'start', 1, 12, 4);
  Closing := SpecIntDef(Sp, 'closing', 0, 31, 31);
  Naming := SpecIntDef(Sp, 'naming', 0, 1, 0);
  if (Unit_ = 7) and (Naming = 1) and (Closing > 28) then
    RaiseInvalidAt('naming', 'naming=1 の締め日は 0〜28 です', AGGREGATE_E_BAD_NAMING_CLOSING);
  Fill := SpecIntDef(Sp, 'fill', 0, 1, 0);
end;

procedure NeedUnit(U: Int64);
begin
  if (U < 0) or (U > 7) then
    RaiseInvalid('単位は 0〜7 です', COM_E_BAD_ENUM);
end;

function PeriodLabel(N: Int64; Unit_, Start, Closing, Naming: Int64): UnicodeString;
var
  Y: Int64;
  M, D: Integer;
  Dt: TCalcDate;
begin
  DxFromOrd(N, Y, M, D);
  Dt := DxDateOf(N);
  case Unit_ of
    0: Result := DxFmtDate(N);
    1: Result := PadInt(TDateCalc.IsoWeekYear(Dt), 4) + '-W' + PadInt(TDateCalc.IsoWeek(Dt), 2);
    2: Result := PadInt(Y, 4) + '-' + PadInt(M, 2);
    3: Result := PadInt(TDateCalc.FiscalYear(Dt, Start), 4) + '-Q' + IntStr(TDateCalc.FiscalQuarter(Dt, Start));
    4: Result := PadInt(TDateCalc.FiscalYear(Dt, Start), 4) + '-H' + IntStr(TDateCalc.FiscalHalf(Dt, Start));
    5: Result := PadInt(TDateCalc.FiscalYear(Dt, Start), 4);
    6: Result := PadInt(Y, 4);
  else
    Result := TTerms.FiscalMonth(Dt, Closing, Naming);
  end;
end;

function AllLabels(N1, N2, Unit_, Start, Closing, Naming: Int64): TUniStringArray;
var
  N: Int64;
  Buf: TStrBuf;
  G: TGrouping;
begin
  if N2 - N1 > SPAN_MAX then
    RaiseRange('期間が長すぎます', AGGREGATE_E_PERIOD_TOO_LONG);
  Buf.N := 0;
  Buf.A := nil;
  for N := N1 to N2 do
    StrAdd(Buf, PeriodLabel(N, Unit_, Start, Closing, Naming));
  G := GroupKeys(StrDone(Buf));
  Result := G.Keys;
end;

class function TPeriod.PeriodOf(const ADate: UnicodeString; Unit_: Int64; const Spec: UnicodeString): UnicodeString;
var
  N, Start, Closing, Naming, Fill: Int64;
begin
  try
    N := PDate(ADate);
    NeedUnit(Unit_);
    PeriodArgs(Spec, Unit_, Start, Closing, Naming, Fill);
    Result := PeriodLabel(N, Unit_, Start, Closing, Naming);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PERIOD_PERIOD_OF, [ADate, Unit_, Spec]);
      raise;
    end;
  end;
end;

class function TPeriod.ListPeriods(const FromDate, ToDate: UnicodeString; Unit_: Int64; const Spec: UnicodeString): TUniStringArray;
var
  A, B, Start, Closing, Naming, Fill: Int64;
begin
  try
    A := PDate(FromDate);
    B := PDate(ToDate);
    NeedUnit(Unit_);
    PeriodArgs(Spec, Unit_, Start, Closing, Naming, Fill);
    if A > B then
      RaiseInvalid('開始が終了より後です', DATES_CALC_E_PERIOD_REVERSED);
    Result := AllLabels(A, B, Unit_, Start, Closing, Naming);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PERIOD_LIST_PERIODS, [FromDate, ToDate, Unit_, Spec]);
      raise;
    end;
  end;
end;

class function TPeriod.ByPeriod(const Table: TBizTable; Unit_: Int64; const Spec: UnicodeString): TBizTable;
var
  Start, Closing, Naming, Fill: Int64;
  Dates: TI64Array;
  Xs: TI64Array;
  S, I, J: Integer;
  Labels: TUniStringArray;
  G: TGrouping;
  Cnt: TIntArray;
  Sums: TBigArray;
  Labs: TUniStringArray;
  Mn, Mx: Int64;
  Buf: TRowBuf;
  K: Integer;
begin
  try
    NeedRows(Length(Table));
    NeedUnit(Unit_);
    PeriodArgs(Spec, Unit_, Start, Closing, Naming, Fill);
    Dates := nil;
    SetLength(Dates, Length(Table));
    for I := 0 to High(Table) do
    begin
      if Length(Table[I]) < 2 then
        RaiseInvalid('行の列が足りません', AGGREGATE_E_ROW_TOO_SHORT);
      Dates[I] := PDate(Table[I][0]);
    end;
    ColDec(Table, 1, Xs, S);
    Result := nil;
    if Length(Table) = 0 then
      Exit;
    Labels := nil;
    SetLength(Labels, Length(Table));
    for I := 0 to High(Table) do
      Labels[I] := PeriodLabel(Dates[I], Unit_, Start, Closing, Naming);
    G := GroupKeys(Labels);
    SetLength(Cnt, G.Count);
    SetLength(Sums, G.Count);
    for J := 0 to G.Count - 1 do
    begin
      Cnt[J] := 0;
      Sums[J] := BigOf(0);
    end;
    for I := 0 to High(Table) do
    begin
      Inc(Cnt[G.GroupOf[I]]);
      Sums[G.GroupOf[I]] := Sums[G.GroupOf[I]] + BigOf(Xs[I]);
    end;
    if Fill = 1 then
    begin
      Mn := Dates[0];
      Mx := Dates[0];
      for I := 1 to High(Dates) do
      begin
        if Dates[I] < Mn then
          Mn := Dates[I];
        if Dates[I] > Mx then
          Mx := Dates[I];
      end;
      Labs := AllLabels(Mn, Mx, Unit_, Start, Closing, Naming);
    end
    else
      Labs := G.Keys;
    Buf.N := 0;
    Buf.A := nil;
    for I := 0 to High(Labs) do
    begin
      K := FindKey(G.Keys, Labs[I]);
      if K >= 0 then
        RowAdd(Buf, Cells([Labs[I], IntStr(Cnt[K]), FmtAnsBig(Sums[K], S)]))
      else
        RowAdd(Buf, Cells([Labs[I], '0', FmtAnsBig(BigOf(0), S)]));
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_PERIOD_BY_PERIOD, [LkCount(Length(Table)), Unit_, Spec]);
      raise;
    end;
  end;
end;

function AgeOf(BirthOrd, OnOrd: Int64): Int64;
var
  By, Oy: Int64;
  Bm, Bd, Om, Od: Integer;
begin
  DxFromOrd(BirthOrd, By, Bm, Bd);
  DxFromOrd(OnOrd, Oy, Om, Od);
  Result := Oy - By;
  if Om * 100 + Od < Bm * 100 + Bd then
    Dec(Result);
end;

procedure NeedBand(Width, OpenFrom: Int64);
begin
  if (Width < 1) or (Width > 100) then
    RaiseInvalid('幅は 1〜100 です', AGGREGATE_E_BAD_BAND_WIDTH);
  if (OpenFrom < 0) or (OpenFrom > AGE_MAX) then
    RaiseInvalid('まとめる年齢は 0〜200 です', AGGREGATE_E_BAD_OPEN_FROM);
  if (OpenFrom > 0) and (OpenFrom mod Width <> 0) then
    RaiseInvalid('まとめる年齢は幅の倍数です', AGGREGATE_E_BAD_OPEN_FROM);
end;

class function TAge.AgeBand(Age, Width, OpenFrom: Int64): UnicodeString;
var
  Lo: Int64;
begin
  try
    if Age < 0 then
      RaiseInvalid('年齢が負です', AGGREGATE_E_AGE_NEGATIVE);
    if Age > AGE_MAX then
      RaiseRange('年齢は 200 までです', AGGREGATE_E_AGE_TOO_LARGE);
    NeedBand(Width, OpenFrom);
    if (OpenFrom > 0) and (Age >= OpenFrom) then
    begin
      Result := IntStr(OpenFrom) + '+';
      Exit;
    end;
    Lo := Age div Width * Width;
    Result := IntStr(Lo) + '-' + IntStr(Lo + Width - 1);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AGE_AGE_BAND, [Age, Width, OpenFrom]);
      raise;
    end;
  end;
end;

class function TAge.ByAgeBand(const Births: TUniStringArray; const AsOf: UnicodeString; Width, OpenFrom: Int64): TBizTable;
var
  On_: Int64;
  Ds: TI64Array;
  Ages, Key: TI64Array;
  I: Integer;
  Lo, Hi, K, MaxAge: Int64;
  Cnt: TIntArray;
  Buf: TRowBuf;
  Lab: UnicodeString;
begin
  try
    NeedList(Length(Births));
    On_ := PDate(AsOf);
    NeedBand(Width, OpenFrom);
    Ds := nil;
    SetLength(Ds, Length(Births));
    for I := 0 to High(Births) do
      Ds[I] := PDate(Births[I]);
    for I := 0 to High(Ds) do
      if Ds[I] > On_ then
        RaiseInvalid('基準日より後の生年月日があります', AGGREGATE_E_BIRTH_AFTER_BASE_DATE);
    Result := nil;
    if Length(Ds) = 0 then
      Exit;
    Ages := nil;
    SetLength(Ages, Length(Ds));
    MaxAge := -1;
    for I := 0 to High(Ds) do
    begin
      Ages[I] := AgeOf(Ds[I], On_);
      if Ages[I] > MaxAge then
        MaxAge := Ages[I];
    end;
    if MaxAge > AGE_MAX then
      RaiseRange('年齢は 200 までです', AGGREGATE_E_AGE_TOO_LARGE);
    Key := nil;
    SetLength(Key, Length(Ages));
    Lo := High(Int64);
    Hi := Low(Int64);
    for I := 0 to High(Ages) do
    begin
      if (OpenFrom > 0) and (Ages[I] >= OpenFrom) then
        Key[I] := OpenFrom
      else
        Key[I] := Ages[I] div Width * Width;
      if Key[I] < Lo then
        Lo := Key[I];
      if Key[I] > Hi then
        Hi := Key[I];
    end;
    SetLength(Cnt, Integer(Hi) + 1);
    for I := 0 to High(Cnt) do
      Cnt[I] := 0;
    for I := 0 to High(Key) do
      Inc(Cnt[Key[I]]);
    Buf.N := 0;
    Buf.A := nil;
    K := Lo;
    while K <= Hi do
    begin
      if (OpenFrom > 0) and (K >= OpenFrom) then
        Lab := IntStr(OpenFrom) + '+'
      else
        Lab := IntStr(K) + '-' + IntStr(K + Width - 1);
      RowAdd(Buf, Cells([Lab, IntStr(Cnt[K])]));
      K := K + Width;
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_AGE_BY_AGE_BAND, [LkCount(Length(Births)), AsOf, Width, OpenFrom]);
      raise;
    end;
  end;
end;

{ 階級の番号（右閉じなら (lo, hi]） }
function ClassIndex(X, W, St: Int64; Right: Int64): Int64;
var
  Q: Int64;
begin
  Q := X - St;
  if Right = 0 then
    Result := FloorDiv(Q, W)
  else
    Result := -FloorDiv(-Q, W) - 1;
end;

class function THistogram.Bins(const Values: TUniStringArray; const Spec: UnicodeString): TBizTable;
var
  Xs, Xs2, Ks: TI64Array;
  S, Ss, Ws, Sh, I: Integer;
  Sp: TSpec;
  Wd, St: TDec;
  Right, W, Stt, K0, K1, K, Lo: Int64;
  Cnt: TIntArray;
  Buf: TRowBuf;
begin
  try
    ParseDList(Values, Xs, S);
    Sp := ParseSpec(Spec, ['width', 'start', 'right'], ['width']);
    Wd := SDec(Sp, 'width');
    if SpecHas(Sp, 'start') then
      St := SDec(Sp, 'start')
    else
    begin
      St.M := 0;
      St.Sc := 0;
    end;
    Right := SpecIntDef(Sp, 'right', 0, 1, 0);
    if Wd.M <= 0 then
      RaiseInvalidAt('width', '階級の幅は正です', AGGREGATE_E_BAD_CLASS_WIDTH);
    Result := nil;
    if Length(Xs) = 0 then
      Exit;
    Ws := Wd.Sc;
    Ss := St.Sc;
    Sh := S;
    if Ws > Sh then
      Sh := Ws;
    if Ss > Sh then
      Sh := Ss;
    Xs2 := Realign(Xs, S, Sh);
    W := Rescale(Wd.M, Ws, Sh);
    Stt := Rescale(St.M, Ss, Sh);
    Ks := nil;
    SetLength(Ks, Length(Xs2));
    K0 := High(Int64);
    K1 := Low(Int64);
    for I := 0 to High(Xs2) do
    begin
      Ks[I] := ClassIndex(Xs2[I], W, Stt, Right);
      if Ks[I] < K0 then
        K0 := Ks[I];
      if Ks[I] > K1 then
        K1 := Ks[I];
    end;
    if K1 - K0 + 1 > HIST_MAX then
      RaiseRange('階級が多すぎます', AGGREGATE_E_TOO_MANY_CLASSES);
    SetLength(Cnt, Integer(K1 - K0) + 1);
    for I := 0 to High(Cnt) do
      Cnt[I] := 0;
    for I := 0 to High(Ks) do
      Inc(Cnt[Integer(Ks[I] - K0)]);
    Buf.N := 0;
    Buf.A := nil;
    for K := K0 to K1 do
    begin
      Lo := Stt + K * W;
      RowAdd(Buf, Cells([FmtAns(Lo, Sh), FmtAns(Lo + W, Sh), IntStr(Cnt[Integer(K - K0)])]));
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HISTOGRAM_BINS, [LkCount(Length(Values)), Spec]);
      raise;
    end;
  end;
end;

class function THistogram.ClassOf(const Value, Width, Start: UnicodeString; Right: Int64): TUniStringArray;
var
  V, Wd, St: TDec;
  Sh: Integer;
  X, W, Stt, K, Lo: Int64;
begin
  try
    V := ParseDec(Value);
    Wd := ParseDec(Width);
    St := ParseDec(Start);
    if (Right < 0) or (Right > 1) then
      RaiseInvalid('right は 0 か 1 です', COM_E_BAD_ENUM);
    if Wd.M <= 0 then
      RaiseInvalid('階級の幅は正です', AGGREGATE_E_BAD_CLASS_WIDTH);
    Sh := V.Sc;
    if Wd.Sc > Sh then
      Sh := Wd.Sc;
    if St.Sc > Sh then
      Sh := St.Sc;
    X := Rescale(V.M, V.Sc, Sh);
    W := Rescale(Wd.M, Wd.Sc, Sh);
    Stt := Rescale(St.M, St.Sc, Sh);
    K := ClassIndex(X, W, Stt, Right);
    Lo := Stt + K * W;
    Result := Cells([FmtAns(Lo, Sh), FmtAns(Lo + W, Sh)]);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_HISTOGRAM_CLASS_OF, [Value, Width, Start, Right]);
      raise;
    end;
  end;
end;

class function TCross.Crosstab(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Sp: TSpec;
  Agg, Order, Label_: UnicodeString;
  Total: Int64;
  Xs: TI64Array;
  S, I, J, R, C: Integer;
  Rks, Cks: TUniStringArray;
  Gr, Gc: TGrouping;
  RowOrd, ColOrd: TIntArray;
  Cell: array of TBigArray;
  ColTot: TBigArray;
  Grand, Rt, V: TBig;
  Line: TUniStringArray;
  Buf: TRowBuf;
  IsSum: Boolean;

  function F(const Vv: TBig): UnicodeString;
  begin
    if IsSum then
      Result := FmtAnsBig(Vv, S)
    else
      Result := IntStr(Ck(Vv));
  end;

begin
  try
    NeedRows(Length(Table));
    Sp := ParseSpec(Spec, ['agg', 'order', 'total', 'label'], []);
    if SpecHas(Sp, 'agg') then
      Agg := SpecGet(Sp, 'agg')
    else
      Agg := 'sum';
    if SpecHas(Sp, 'order') then
      Order := SpecGet(Sp, 'order')
    else
      Order := 'first';
    Total := SpecIntDef(Sp, 'total', 0, 1, 0);
    if SpecHas(Sp, 'label') then
      Label_ := SpecGet(Sp, 'label')
    else
      Label_ := '合計';
    if (Agg <> 'sum') and (Agg <> 'count') then
      RaiseInvalidAt('agg', 'agg は sum か count です', AGGREGATE_E_BAD_AGG);
    if (Order <> 'first') and (Order <> 'asc') then
      RaiseInvalidAt('order', 'order は first か asc です', AGGREGATE_E_BAD_ORDER);
    IsSum := Agg = 'sum';
    for I := 0 to High(Table) do
      if Length(Table[I]) < 2 + Ord(IsSum) then
        RaiseInvalid('行の列が足りません', AGGREGATE_E_ROW_TOO_SHORT);
    if IsSum then
      ColDec(Table, 2, Xs, S)
    else
    begin
      Xs := nil;
      SetLength(Xs, Length(Table));
      for I := 0 to High(Xs) do
        Xs[I] := 0;
      S := 0;
    end;
    Result := nil;
    if Length(Table) = 0 then
      Exit;
    Rks := nil;
    Cks := nil;
    SetLength(Rks, Length(Table));
    SetLength(Cks, Length(Table));
    for I := 0 to High(Table) do
    begin
      Rks[I] := Table[I][0];
      Cks[I] := Table[I][1];
    end;
    Gr := GroupKeys(Rks);
    Gc := GroupKeys(Cks);
    // 並び: first は最初に現れた順、asc は昇順（グループの番号が昇順）
    if Order = 'first' then
    begin
      RowOrd := Gr.FirstOrder;
      ColOrd := Gc.FirstOrder;
    end
    else
    begin
      SetLength(RowOrd, Gr.Count);
      for I := 0 to Gr.Count - 1 do
        RowOrd[I] := I;
      SetLength(ColOrd, Gc.Count);
      for I := 0 to Gc.Count - 1 do
        ColOrd[I] := I;
    end;
    SetLength(Cell, Gr.Count);
    for R := 0 to Gr.Count - 1 do
    begin
      SetLength(Cell[R], Gc.Count);
      for C := 0 to Gc.Count - 1 do
        Cell[R][C] := BigOf(0);
    end;
    for I := 0 to High(Table) do
    begin
      R := Gr.GroupOf[I];
      C := Gc.GroupOf[I];
      if IsSum then
        Cell[R][C] := Cell[R][C] + BigOf(Xs[I])
      else
        Cell[R][C] := Cell[R][C] + BigOf(1);
    end;
    Buf.N := 0;
    Buf.A := nil;
    Line := nil;
    SetLength(Line, 1 + Gc.Count + Total);
    Line[0] := '';
    for J := 0 to Gc.Count - 1 do
      Line[1 + J] := Gc.Keys[ColOrd[J]];
    if Total = 1 then
      Line[1 + Gc.Count] := Label_;
    RowAdd(Buf, Line);
    SetLength(ColTot, Gc.Count);
    for J := 0 to Gc.Count - 1 do
      ColTot[J] := BigOf(0);
    Grand := BigOf(0);
    for I := 0 to Gr.Count - 1 do
    begin
      R := RowOrd[I];
      Line := nil;
      SetLength(Line, 1 + Gc.Count + Total);
      Line[0] := Gr.Keys[R];
      Rt := BigOf(0);
      for J := 0 to Gc.Count - 1 do
      begin
        V := Cell[R][ColOrd[J]];
        Line[1 + J] := F(V);
        Rt := Rt + V;
        ColTot[J] := ColTot[J] + V;
      end;
      Grand := Grand + Rt;
      if Total = 1 then
        Line[1 + Gc.Count] := F(Rt);
      RowAdd(Buf, Line);
    end;
    if Total = 1 then
    begin
      Line := nil;
      SetLength(Line, 2 + Gc.Count);
      Line[0] := Label_;
      for J := 0 to Gc.Count - 1 do
        Line[1 + J] := F(ColTot[J]);
      Line[1 + Gc.Count] := F(Grand);
      RowAdd(Buf, Line);
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_CROSS_CROSSTAB, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

class function TGroup.GroupBy(const Table: TBizTable; const Spec: UnicodeString): TBizTable;
var
  Sp: TSpec;
  Order: UnicodeString;
  D, M: Int64;
  Xs: TI64Array;
  S, I, J, K: Integer;
  Keys: TUniStringArray;
  G: TGrouping;
  Cnt: TIntArray;
  Sums: TBigArray;
  Mn, Mx: TI64Array;
  OrdG: TIntArray;
  Buf: TRowBuf;
  Mean: Int64;
begin
  try
    NeedRows(Length(Table));
    Sp := ParseSpec(Spec, ['order', 'digits', 'mode'], []);
    if SpecHas(Sp, 'order') then
      Order := SpecGet(Sp, 'order')
    else
      Order := 'first';
    D := SpecIntDef(Sp, 'digits', 0, SC_DIG_FRAC, 2);
    M := SpecIntDef(Sp, 'mode', 0, 3, 1);
    if (Order <> 'first') and (Order <> 'asc') then
      RaiseInvalidAt('order', 'order は first か asc です', AGGREGATE_E_BAD_ORDER);
    ColDec(Table, 1, Xs, S);
    Result := nil;
    if Length(Table) = 0 then
      Exit;
    Keys := nil;
    SetLength(Keys, Length(Table));
    for I := 0 to High(Table) do
      Keys[I] := Table[I][0];
    G := GroupKeys(Keys);
    SetLength(Cnt, G.Count);
    SetLength(Sums, G.Count);
    SetLength(Mn, G.Count);
    SetLength(Mx, G.Count);
    for J := 0 to G.Count - 1 do
    begin
      Cnt[J] := 0;
      Sums[J] := BigOf(0);
    end;
    for I := 0 to High(Table) do
    begin
      K := G.GroupOf[I];
      if Cnt[K] = 0 then
      begin
        Mn[K] := Xs[I];
        Mx[K] := Xs[I];
      end
      else
      begin
        if Xs[I] < Mn[K] then
          Mn[K] := Xs[I];
        if Xs[I] > Mx[K] then
          Mx[K] := Xs[I];
      end;
      Inc(Cnt[K]);
      Sums[K] := Sums[K] + BigOf(Xs[I]);
    end;
    if Order = 'first' then
      OrdG := G.FirstOrder
    else
    begin
      OrdG := nil;
      SetLength(OrdG, G.Count);
      for J := 0 to G.Count - 1 do
        OrdG[J] := J;
    end;
    Buf.N := 0;
    Buf.A := nil;
    for J := 0 to High(OrdG) do
    begin
      K := OrdG[J];
      Mean := ScaledDiv(Sums[K], BigOf(Cnt[K]), S, Integer(D), Integer(M));
      RowAdd(Buf, Cells([G.Keys[K], IntStr(Cnt[K]), FmtAnsBig(Sums[K], S), FmtDec(Mn[K], S), FmtDec(Mx[K], S),
        FmtDec(Mean, Integer(D))]));
    end;
    Result := RowDone(Buf);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_GROUP_GROUP_BY, [LkCount(Length(Table)), Spec]);
      raise;
    end;
  end;
end;

end.
