{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 自前の小さなテストの仕組み（外部ライブラリなし）と、正解表の読み込み。
  テストは unit の initialization で RegisterTest に登録し、プログラム本体が RunAllTests を呼ぶ。 }
unit HikariKit.TestKit;

interface

uses
  SysUtils, Classes, HikariKit.Common;

type
  TTestProc = procedure;
  TVectorRows = array of TUniStringArray;

{ テストを登録する（登録順に実行する） }
procedure RegisterTest(const Name: UnicodeString; Proc: TTestProc);
{ 検査 1 件。偽なら失敗として記録する }
procedure Check(Cond: Boolean; const Msg: UnicodeString);
{ 文字列の比較 1 件 }
procedure CheckEq(const Expect, Got, Msg: UnicodeString);
procedure CheckEqInt(Expect, Got: Int64; const Msg: UnicodeString);
{ 正解表の置き場所（環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors） }
function VectorsDir: UnicodeString;
{ 正解表（見出しとコメント行を除いた行）。Sep は列の区切り（TSV は #9、CSV は ','）。
  SkipEmpty が True なら空行も除く（CSV）。 }
function ReadVectors(const Name: UnicodeString; Sep: WideChar; SkipEmpty: Boolean): TVectorRows;
{ 行の列 I（無ければ空文字列） }
function Col(const Row: TUniStringArray; I: Integer): UnicodeString;
{ 全テストを流して結果を表示する。失敗があれば 1、無ければ 0 を返す }
function RunAllTests: Integer;
{ 標準出力に 1 行出す（UTF-8） }
procedure Say(const S: UnicodeString);

implementation

type
  TTestEntry = record
    Name: UnicodeString;
    Proc: TTestProc;
  end;

var
  GTests: array of TTestEntry;
  GChecks: Int64;
  GFailures: array of UnicodeString;
  GTotalChecks: Int64;
  GTotalFailed: Int64;

procedure Say(const S: UnicodeString);
var
  B: TUniBytes;
  Line: AnsiString;
begin
  B := UniToUtf8(S);
  SetLength(Line, Length(B));
  if Length(B) > 0 then
    Move(B[0], Line[1], Length(B));
  WriteLn(Line);
end;

procedure RegisterTest(const Name: UnicodeString; Proc: TTestProc);
begin
  SetLength(GTests, Length(GTests) + 1);
  GTests[High(GTests)].Name := Name;
  GTests[High(GTests)].Proc := Proc;
end;

procedure Fail(const Msg: UnicodeString);
begin
  SetLength(GFailures, Length(GFailures) + 1);
  GFailures[High(GFailures)] := Msg;
end;

procedure Check(Cond: Boolean; const Msg: UnicodeString);
begin
  Inc(GChecks);
  if not Cond then
    Fail(Msg);
end;

procedure CheckEq(const Expect, Got, Msg: UnicodeString);
begin
  Inc(GChecks);
  if Expect <> Got then
    Fail(Msg + #10 + '  期待=[' + Expect + ']' + #10 + '  結果=[' + Got + ']');
end;

procedure CheckEqInt(Expect, Got: Int64; const Msg: UnicodeString);
begin
  Inc(GChecks);
  if Expect <> Got then
    Fail(Msg + ' 期待=' + IntStr(Expect) + ' 結果=' + IntStr(Got));
end;

function VectorsDir: UnicodeString;
var
  E: string;
begin
  E := GetEnvironmentVariable('HIKARIKIT_VECTORS');
  if E <> '' then
    Result := UnicodeString(E)
  else
    Result := '../tests/vectors';
end;

function ReadAllBytes(const Path: UnicodeString): TUniBytes;
var
  F: TFileStream;
begin
  F := TFileStream.Create(string(Path), fmOpenRead or fmShareDenyWrite);
  try
    Result := nil;
  SetLength(Result, F.Size);
    if F.Size > 0 then
      F.ReadBuffer(Result[0], F.Size);
  finally
    F.Free;
  end;
end;

function ReadVectors(const Name: UnicodeString; Sep: WideChar; SkipEmpty: Boolean): TVectorRows;
var
  Text: UnicodeString;
  Lines: TUniStringArray;
  I, N, L: Integer;
  Line: UnicodeString;
  Header: Boolean;
begin
  Text := Utf8ToUni(ReadAllBytes(VectorsDir + '/' + Name));
  Lines := SplitChar(Text, #10);
  L := Length(Lines);
  if (L > 0) and (Lines[L - 1] = '') then
    Dec(L); // 末尾の改行の後ろ
  Result := nil;
  SetLength(Result, L);
  N := 0;
  Header := True;
  for I := 0 to L - 1 do
  begin
    Line := Lines[I];
    if (Length(Line) > 0) and (Line[Length(Line)] = #13) then
      SetLength(Line, Length(Line) - 1);
    if (Copy(Line, 1, 1) = '#') or (SkipEmpty and (Line = '')) then
      Continue;
    if Header then
    begin
      Header := False;
      Continue;
    end;
    Result[N] := SplitChar(Line, Sep);
    Inc(N);
  end;
  SetLength(Result, N);
end;

function Col(const Row: TUniStringArray; I: Integer): UnicodeString;
begin
  if (I >= 0) and (I < Length(Row)) then
    Result := Row[I]
  else
    Result := '';
end;

function RunAllTests: Integer;
var
  I, J, Shown: Integer;
  Failed: Boolean;
begin
  GTotalChecks := 0;
  GTotalFailed := 0;
  for I := 0 to High(GTests) do
  begin
    GChecks := 0;
    SetLength(GFailures, 0);
    try
      GTests[I].Proc;
    except
      on E: Exception do
        Fail('例外: ' + UnicodeString(E.ClassName) + ' ' + UnicodeString(E.Message));
    end;
    Failed := Length(GFailures) > 0;
    if Failed then
    begin
      Say('NG ' + GTests[I].Name + '（検査 ' + IntStr(GChecks) + ' 件・失敗 ' + IntStr(Length(GFailures)) + ' 件）');
      Shown := Length(GFailures);
      if Shown > 20 then
        Shown := 20;
      for J := 0 to Shown - 1 do
        Say('    ' + GFailures[J]);
      Inc(GTotalFailed);
    end
    else
      Say('ok ' + GTests[I].Name + '（検査 ' + IntStr(GChecks) + ' 件）');
    GTotalChecks := GTotalChecks + GChecks;
  end;
  Say('');
  Say('テスト ' + IntStr(Length(GTests)) + ' 本・検査 ' + IntStr(GTotalChecks) + ' 件・失敗したテスト ' + IntStr(GTotalFailed) + ' 本');
  if GTotalFailed = 0 then
    Result := 0
  else
    Result := 1;
end;

end.
