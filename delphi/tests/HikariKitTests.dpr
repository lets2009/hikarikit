{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit Delphi 版のテストの本体。
  モジュールを足すときは、下の uses にテストのユニット（例 TestMoney）を足すだけ。
  各テストのユニットは initialization で HikariKit.TestKit.RegisterTest に登録する。
  最後の SysUtils は、組み立てツールが選ばなかったモジュールの行を消しても uses の終わり（;）が残るための置き場。 }
program HikariKitTests;

{$APPTYPE CONSOLE}

uses
  HikariKit.TestKit,
  TestDates,
  TestText,
  TestNumber,
  TestMoney,
  TestNayose,
  TestTsugo,
  TestDoitsu,
  TestDatesCalc,
  TestDatesText,
  TestDatesCalendar,
  TestDatesTerms,
  TestTime,
  TestStats,
  TestRanking,
  TestAggregate,
  TestRatio,
  TestTree,
  TestHiercode,
  TestReport,
  TestEncoding,
  TestTextCheck,
  TestFixed,
  TestCsv,
  TestNumtext,
  TestAllocate,
  TestDecimalFormat,
  TestMigrate,
  TestCodemap,
  TestReconcileTotals,
  TestDelta,
  TestValidate,
  SysUtils;

begin
  ExitCode := RunAllTests;
end.
