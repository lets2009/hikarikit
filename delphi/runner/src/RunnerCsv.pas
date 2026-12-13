{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: csv モジュールの関数。python/runner/runner.py の _csv() と同じ表。 }
unit RunnerCsv;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore,
  HikariKit.Csv;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCsvCell.ColumnToNumber(ArgStr(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCsvCell.FormatRef(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCsvCell.NumberToColumn(ArgLong(A, 0)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TCsvCell.ParseRange(ArgStr(A, 0)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TCsvCell.ParseRef(ArgStr(A, 0)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCsvLine.FormatRecord(ArgTable(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCsvLine.NeutralizeFormula(ArgStr(A, 0), ArgBool(A, 1)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCsvLine.ParseRecord(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCsvLine.QuoteField(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCsvSheet.CheckColumns(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvLongList(TCsvSheet.ColumnCounts(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCsvSheet.DetectDelimiter(ArgStr(A, 0)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TCsvSheet.Format(ArgTable(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3), ArgLong(A, 4)));
end;

function F13(const A: TRunArgs): TRunValue;
var
  V: UnicodeString;
begin
  if TCsvSheet.GetCell(ArgStr(A, 0), ArgLong(A, 1), ArgLong(A, 2), ArgLong(A, 3), V) then
    Result := RvStr(V)
  else
    Result := RvNull;
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvTable(TCsvSheet.Parse(ArgStr(A, 0), ArgLong(A, 1), ArgBool(A, 2)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TCsvSheet.RecordCount(ArgStr(A, 0), ArgLong(A, 1)));
end;

initialization
  RegisterFn('csv.cell.column_to_number', 'string', 'int', F0);
  RegisterFn('csv.cell.format_ref', 'long long enum', 'string', F1);
  RegisterFn('csv.cell.number_to_column', 'long', 'string', F2);
  RegisterFn('csv.cell.parse_range', 'string', 'list:int', F3);
  RegisterFn('csv.cell.parse_ref', 'string', 'list:int', F4);
  RegisterFn('csv.line.format_record', 'table enum enum', 'string', F5);
  RegisterFn('csv.line.neutralize_formula', 'string bool', 'string', F6);
  RegisterFn('csv.line.parse_record', 'string enum', 'table', F7);
  RegisterFn('csv.line.quote_field', 'string enum enum', 'string', F8);
  RegisterFn('csv.sheet.check_columns', 'string enum long', 'long', F9);
  RegisterFn('csv.sheet.column_counts', 'string enum', 'list:int', F10);
  RegisterFn('csv.sheet.detect_delimiter', 'string', 'int', F11);
  RegisterFn('csv.sheet.format', 'table enum enum enum int', 'string', F12);
  RegisterFn('csv.sheet.get_cell', 'string enum long long', 'string', F13);
  RegisterFn('csv.sheet.parse', 'string enum bool', 'table', F14);
  RegisterFn('csv.sheet.record_count', 'string enum', 'long', F15);

end.
