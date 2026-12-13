{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 名寄せモジュールのテスト（Java 版 NayoseVectorsTest と同じ内容）。
  全言語共通の正解表 tests/vectors の nayose_*.tsv で照合する。 }
unit TestNayose;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Nayose, HikariKit.TestKit;

const
  INV = '!INVALID';

function L(const S: UnicodeString): Integer;
begin
  Result := StrToInt(string(S));
end;

{ 成功なら結果、EHikariKitNayoseError なら '!INVALID' }
function RunText(const S: UnicodeString; Flags: Integer): UnicodeString;
begin
  try
    Result := TNayose.NormalizeText(S, Flags);
  except
    on E: EHikariKitNayoseError do
      Result := INV;
  end;
end;

procedure TestConstants;
begin
  CheckEqInt(63, NAYOSE_STANDARD, 'STANDARD');
  CheckEqInt(255, NAYOSE_LOOSE, 'LOOSE');
  CheckEqInt(NAYOSE_WIDTH or NAYOSE_COMPAT or NAYOSE_KANJI or NAYOSE_SPACE or NAYOSE_CASE or NAYOSE_HYPHEN,
    NAYOSE_STANDARD, 'STANDARD の中身');
  CheckEqInt(NAYOSE_STANDARD or NAYOSE_SYMBOL or NAYOSE_KANA_LOOSE, NAYOSE_LOOSE, 'LOOSE の中身');
end;

procedure TestText;
var
  Rows: TVectorRows;
  R, F, N: Integer;
  Files: array[0..1] of UnicodeString;
begin
  Files[0] := 'nayose_text.tsv';
  Files[1] := 'nayose_text_table.tsv';
  N := 0;
  for F := 0 to 1 do
  begin
    Rows := ReadVectors(Files[F], #9, True);
    for R := 0 to High(Rows) do
    begin
      Inc(N);
      CheckEq(Rows[R][2], RunText(Rows[R][0], L(Rows[R][1])), Files[F] + ' [' + Rows[R][0] + '] flags=' + Rows[R][1]);
    end;
  end;
  Check(N > 2000, 'テキストの行数');
end;

procedure TestKanji;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('nayose_kanji.tsv', #9, True);
  Check(Length(Rows) > 500, 'nayose_kanji.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][1], TNayose.StandardKanji(Rows[R][0]), 'kanji [' + Rows[R][0] + ']');
end;

function RunCompany(const S: UnicodeString; Flags, Mode: Integer): UnicodeString;
begin
  try
    Result := TNayose.NormalizeCompany(S, Flags, Mode);
  except
    on E: EHikariKitNayoseError do
      Result := INV;
  end;
end;

procedure TestCompany;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('nayose_company.tsv', #9, True);
  Check(Length(Rows) > 1000, 'nayose_company.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Rows[R][3], RunCompany(Rows[R][0], L(Rows[R][1]), L(Rows[R][2])),
      'company [' + Rows[R][0] + '] flags=' + Rows[R][1] + ' mode=' + Rows[R][2]);
end;

procedure TestCompanyParts;
var
  Rows: TVectorRows;
  R: Integer;
  P: TCompanyParts;
begin
  Rows := ReadVectors('nayose_company_parts.tsv', #9, True);
  Check(Length(Rows) > 200, 'nayose_company_parts.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    P := TNayose.CompanyParts(Rows[R][0]);
    CheckEq(Rows[R][1] + #9 + Rows[R][2] + #9 + Rows[R][3], IntStr(P.CorpType) + #9 + IntStr(P.Position) + #9 + P.Body,
      'parts [' + Rows[R][0] + ']');
  end;
end;

procedure TestPerson;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('nayose_person.tsv', #9, True);
  Check(Length(Rows) > 20, 'nayose_person.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    try
      Got := TNayose.NormalizePerson(Rows[R][0], L(Rows[R][1]));
    except
      on E: EHikariKitNayoseError do
        Got := INV;
    end;
    CheckEq(Rows[R][2], Got, 'person [' + Rows[R][0] + '] flags=' + Rows[R][1]);
  end;
end;

procedure TestKana;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('nayose_kana.tsv', #9, True);
  Check(Length(Rows) > 40, 'nayose_kana.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    try
      Got := TNayose.NormalizeKana(Rows[R][0], L(Rows[R][1]));
    except
      on E: EHikariKitNayoseError do
        Got := INV;
    end;
    CheckEq(Rows[R][2], Got, 'kana [' + Rows[R][0] + '] flags=' + Rows[R][1]);
  end;
end;

procedure TestAddress;
var
  Rows: TVectorRows;
  R: Integer;
  Got: UnicodeString;
begin
  Rows := ReadVectors('nayose_address.tsv', #9, True);
  Check(Length(Rows) > 200, 'nayose_address.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    try
      Got := TNayose.NormalizeAddress(Rows[R][0], L(Rows[R][1]));
    except
      on E: EHikariKitNayoseError do
        Got := INV;
    end;
    CheckEq(Rows[R][2], Got, 'address [' + Rows[R][0] + '] flags=' + Rows[R][1]);
  end;
end;

procedure ExpectInvalid(const What: UnicodeString; Which: Integer);
var
  Ok: Boolean;
begin
  Ok := False;
  try
    case Which of
      0: TNayose.NormalizeText('a', -1);
      1: TNayose.NormalizeText('a', 256);
      2: TNayose.NormalizeCompany('a', 0, 3);
    else
      TNayose.NormalizeCompany('a', 0, -1);
    end;
  except
    on E: EHikariKitNayoseError do
      Ok := True;
  end;
  Check(Ok, What);
end;

procedure TestEdges;
begin
  ExpectInvalid('flags -1 はエラー', 0);
  ExpectInvalid('flags 256 はエラー', 1);
  ExpectInvalid('corp_mode 3 はエラー', 2);
  ExpectInvalid('corp_mode -1 はエラー', 3);
  CheckEq('', TNayose.NormalizeText('', 255), '空文字列');
  // タブと改行も空白として取り除く
  CheckEq('山田太郎花子', TNayose.NormalizeText('山田' + #9 + '太郎' + #10 + '花子', NAYOSE_SPACE), 'タブと改行の除去');
  CheckEq('山田 太郎', TNayose.NormalizePerson(#9 + '山田 太郎' + #13 + #10, 0), '氏名の前後の空白');
  // BMP 外の字（サロゲートペア）は 1 文字として扱い、壊さない
  CheckEq('𠮷野家', TNayose.NormalizeText('𠮷野家', NAYOSE_WIDTH or NAYOSE_SPACE), '𠮷 をそのまま');
  CheckEq('𠮷ABC', TNayose.NormalizeText('𠮷ａｂｃ', NAYOSE_WIDTH or NAYOSE_CASE), '𠮷 のあとの全角英字');
  CheckEq('吉野家', TNayose.NormalizeText('𠮷野家', NAYOSE_KANJI), '𠮷 は吉に標準化');
  CheckEq('吉野家', TNayose.StandardKanji('𠮷野家'), 'StandardKanji の 𠮷');
end;

initialization
  RegisterTest('nayose 定数', TestConstants);
  RegisterTest('nayose テキストのそろえ', TestText);
  RegisterTest('nayose 標準の漢字', TestKanji);
  RegisterTest('nayose 会社名', TestCompany);
  RegisterTest('nayose 法人格の分解', TestCompanyParts);
  RegisterTest('nayose 氏名', TestPerson);
  RegisterTest('nayose 読みのカナ', TestKana);
  RegisterTest('nayose 住所', TestAddress);
  RegisterTest('nayose 範囲外とその他', TestEdges);

end.
