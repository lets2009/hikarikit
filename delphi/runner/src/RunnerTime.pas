{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 実行役: time モジュール（HikariKit.Time）の関数。python/runner/runner.py の _time() と同じ表。 }
unit RunnerTime;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Bizcore, RunnerCore, RunnerBizcore, HikariKit.Time;

function F0(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClock.Parse(ArgStr(A, 0)));
end;

function F1(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClock.Format(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F2(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TClock.ToMinutes(ArgStr(A, 0)));
end;

function F3(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClock.FromMinutes(ArgLong(A, 0)));
end;

function F4(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TClock.DiffMinutes(ArgStr(A, 0), ArgStr(A, 1), ArgBool(A, 2)));
end;

function F5(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TClock.AddMinutes(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F6(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TClock.OverlapMinutes(ArgStr(A, 0), ArgStr(A, 1), ArgStr(A, 2), ArgStr(A, 3)));
end;

function F7(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDuration.Parse(ArgStr(A, 0)));
end;

function F8(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDuration.Format(ArgLong(A, 0), ArgLong(A, 1)));
end;

function F9(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDuration.ToDecimal(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F10(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDuration.FromDecimal(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F11(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDuration.HmsToSeconds(ArgStr(A, 0)));
end;

function F12(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDuration.SecondsToHms(ArgLong(A, 0)));
end;

function F13(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDuration.RoundMinutes(ArgLong(A, 0), ArgLong(A, 1), ArgLong(A, 2)));
end;

function F14(const A: TRunArgs): TRunValue;
begin
  Result := RvStr(TDateTimeCalc.AddMinutes(ArgStr(A, 0), ArgLong(A, 1)));
end;

function F15(const A: TRunArgs): TRunValue;
begin
  Result := RvInt(TDateTimeCalc.DiffMinutes(ArgStr(A, 0), ArgStr(A, 1)));
end;

initialization
  RegisterFn('time.clock.parse', 'string', 'string', F0);
  RegisterFn('time.clock.format', 'string enum', 'string', F1);
  RegisterFn('time.clock.to_minutes', 'string', 'int', F2);
  RegisterFn('time.clock.from_minutes', 'long', 'string', F3);
  RegisterFn('time.clock.diff_minutes', 'string string bool', 'int', F4);
  RegisterFn('time.clock.add_minutes', 'string long', 'string', F5);
  RegisterFn('time.clock.overlap_minutes', 'string string string string', 'int', F6);
  RegisterFn('time.duration.parse', 'string', 'int', F7);
  RegisterFn('time.duration.format', 'long enum', 'string', F8);
  RegisterFn('time.duration.to_decimal', 'long int enum', 'string', F9);
  RegisterFn('time.duration.from_decimal', 'string enum', 'int', F10);
  RegisterFn('time.duration.hms_to_seconds', 'string', 'int', F11);
  RegisterFn('time.duration.seconds_to_hms', 'long', 'string', F12);
  RegisterFn('time.duration.round_minutes', 'long int enum', 'long', F13);
  RegisterFn('time.datetime.add_minutes', 'string long', 'string', F14);
  RegisterFn('time.datetime.diff_minutes', 'string string', 'long', F15);

end.
