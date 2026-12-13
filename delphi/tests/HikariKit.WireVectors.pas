{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 拡充の新しいモジュール（docs/porting-guide-4.md）の単体テストの共通部品。
  正解表（tests/vectors/<モジュール>_*.tsv。見出し fn・a〜h・expected）を全件照合する。
  引数・答えは実行役の書き方（wire）のままなので、実行役（runner/src の RunnerCore と Runner<モジュール>）に
  「関数の id＋引数」の 1 行を渡して答えを比べる（Python 版の check_wire・C 版の wire_vectors.h と同じ照合。
  実行役の読み取り・書き出しと製品の関数をまとめて通る）。 }
unit HikariKit.WireVectors;

interface

uses
  SysUtils, HikariKit.Common;

{ 正解表の名前が Prefix で始まる（Prefix は 'stats_' など）全ファイルを照合する。
  1 行ずつ、関数の引数の数だけ a〜h を左から使い、答え（OK の値・ERR の !種類@場所）を expected と比べる。
  正解表の関数が実行役に無い、行が 0 件のときは失敗にする。照合した件数を返す }
function CheckWireVectors(const Prefix: UnicodeString): Integer;

implementation

uses
  Classes, HikariKit.TestKit, RunnerCore;

type
  TCountRec = record
    Fn: UnicodeString;
    N: Integer;
  end;

function ReadWhole(const Path: string): TUniBytes;
var
  F: TFileStream;
begin
  F := TFileStream.Create(Path, fmOpenRead or fmShareDenyWrite);
  try
    Result := nil;
    SetLength(Result, F.Size);
    if F.Size > 0 then
      F.ReadBuffer(Result[0], F.Size);
  finally
    F.Free;
  end;
end;

function IndexOfName(const Header: TUniStringArray; const Name: UnicodeString): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to High(Header) do
    if Header[I] = Name then
    begin
      Result := I;
      Exit;
    end;
end;

function CheckWireVectors(const Prefix: UnicodeString): Integer;
var
  SR: TSearchRec;
  Names: array of string;
  Dir: string;
  NI, I, J, NArgs, Total: Integer;
  Text: UnicodeString;
  Lines, Cols, Header: TUniStringArray;
  Line, Req, Resp, Got, Expected, Fn: UnicodeString;
  Quit: Boolean;
  ExpCol: Integer;
  ArgCols: array[0..7] of Integer;
  HaveHeader: Boolean;
  Counts: array of TCountRec;
  Found: Boolean;
  Fails: Integer;

  procedure CountUp(const F: UnicodeString);
  var
    K: Integer;
  begin
    for K := 0 to High(Counts) do
      if Counts[K].Fn = F then
      begin
        Inc(Counts[K].N);
        Exit;
      end;
    SetLength(Counts, Length(Counts) + 1);
    Counts[High(Counts)].Fn := F;
    Counts[High(Counts)].N := 1;
  end;

begin
  Dir := string(VectorsDir);
  Names := nil;
  if FindFirst(Dir + '/' + string(Prefix) + '*.tsv', faAnyFile, SR) = 0 then
  begin
    repeat
      SetLength(Names, Length(Names) + 1);
      Names[High(Names)] := SR.Name;
    until FindNext(SR) <> 0;
    FindClose(SR);
  end;
  Check(Length(Names) > 0, '正解表が見つかりません: ' + Prefix + '*.tsv');
  // ファイル名の並びを固定する（並べ替え）
  for I := 0 to High(Names) do
    for J := I + 1 to High(Names) do
      if Names[J] < Names[I] then
      begin
        Req := UnicodeString(Names[I]);
        Names[I] := Names[J];
        Names[J] := string(Req);
      end;
  Total := 0;
  Fails := 0;
  Counts := nil;
  for NI := 0 to High(Names) do
  begin
    Text := Utf8ToUni(ReadWhole(Dir + '/' + Names[NI]));
    Lines := SplitChar(Text, #10);
    HaveHeader := False;
    ExpCol := -1;
    Header := nil;
    for I := 0 to High(Lines) do
    begin
      Line := Lines[I];
      if (Length(Line) > 0) and (Line[Length(Line)] = #13) then
        SetLength(Line, Length(Line) - 1);
      if Copy(Line, 1, 1) = '#' then
        Continue;
      if HaveHeader and (Line = '') then
        Continue;
      Cols := SplitChar(Line, #9);
      if not HaveHeader then
      begin
        HaveHeader := True;
        Header := Cols;
        ExpCol := IndexOfName(Header, 'expected');
        for J := 0 to 7 do
          ArgCols[J] := IndexOfName(Header, UnicodeString(Chr(Ord('a') + J)));
        Continue;
      end;
      Fn := Col(Cols, IndexOfName(Header, 'fn'));
      Expected := Col(Cols, ExpCol);
      NArgs := RunnerFnTypeCount(Fn);
      CountUp(Fn);
      Inc(Total);
      if NArgs < 0 then
      begin
        Inc(Fails);
        if Fails <= 20 then
          Check(False, '正解表にあるのに実行役に関数がありません: ' + Fn);
        Continue;
      end;
      Req := Fn;
      for J := 0 to NArgs - 1 do
      begin
        Req := Req + #9;
        if (J <= 7) and (ArgCols[J] >= 0) then
          Req := Req + Col(Cols, ArgCols[J]);
      end;
      Resp := HandleLine(Req, Quit);
      if Copy(Resp, 1, 3) = 'OK' + #9 then
        Got := Copy(Resp, 4, Length(Resp))
      else if Copy(Resp, 1, 4) = 'ERR' + #9 then
      begin
        Got := Copy(Resp, 5, Length(Resp));
        J := IndexOfChar(Got, #9);
        if J > 0 then
          Got := Copy(Got, 1, J - 1);
      end
      else
        Got := Resp;
      if Got <> Expected then
      begin
        Inc(Fails);
        if Fails <= 20 then
          Check(False, UnicodeString(Names[NI]) + ' ' + Fn + ' 行' + IntStr(I + 1) + #10 + '  入力=[' + Req + ']' + #10 + '  期待=[' + Expected
            + ']' + #10 + '  結果=[' + Got + ']');
      end
      else
        Check(True, '');
    end;
  end;
  // どの関数も 1 行以上ある（正解表にある関数すべて）ことは、上で実行役に無い関数を失敗にしているので足りる
  Found := Length(Counts) > 0;
  Check(Found, '正解表に行がありません: ' + Prefix);
  Say('  ' + Prefix + '* : ' + IntStr(Total) + ' 件・関数 ' + IntStr(Length(Counts)) + ' 個');
  Result := Total;
end;

end.
