{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 文字モジュールのテスト（Java 版 TextVectorsTest と同じ内容）。
  全言語共通の正解表 tests/vectors の text_*.tsv で照合する。 }
unit TestText;

interface

implementation

uses
  SysUtils, HikariKit.Common, HikariKit.Text, HikariKit.TestKit;

function ToInt(const S: UnicodeString): Integer;
var
  V: Int64;
begin
  TryParseInt(S, V);
  Result := Integer(V);
end;

function Hex(const B: TUniBytes): UnicodeString;
const
  Digits: UnicodeString = '0123456789ABCDEF';
var
  I: Integer;
begin
  Result := '';
  for I := 0 to High(B) do
    Result := Result + Digits[(B[I] shr 4) + 1] + Digits[(B[I] and 15) + 1];
end;

{ 成功なら結果、EHikariKitTextError なら "!INVALID@位置" }
function ZenginOrError(const S: UnicodeString; Ext: Boolean): UnicodeString;
begin
  try
    Result := TZengin.ToZengin(S, Ext);
  except
    on E: EHikariKitTextError do
      Result := '!INVALID@' + IntStr(E.Index);
  end;
end;

function ZenginBytesOrError(const S: UnicodeString; Ext: Boolean): UnicodeString;
begin
  try
    Result := Hex(TZengin.ToZenginBytes(S, Ext));
  except
    on E: EHikariKitTextError do
      Result := '!INVALID@' + IntStr(E.Index);
  end;
end;

function AccountOrError(const S: UnicodeString; Ext: Boolean): UnicodeString;
begin
  try
    Result := TZengin.AccountName(S, Ext);
  except
    on E: EHikariKitTextError do
      Result := '!INVALID@' + IntStr(E.Index);
  end;
end;

procedure TestHankaku;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('text_hankaku.tsv', #9, False);
  Check(Length(Rows) > 10, 'text_hankaku.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 2), TKana.ToHankaku(Rows[R][0], ToInt(Rows[R][1])),
      'hankaku [' + Rows[R][0] + '] flags=' + Rows[R][1]);
end;

procedure TestZenkaku;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('text_zenkaku.tsv', #9, False);
  Check(Length(Rows) > 10, 'text_zenkaku.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 2), TKana.ToZenkaku(Rows[R][0], ToInt(Rows[R][1])),
      'zenkaku [' + Rows[R][0] + '] flags=' + Rows[R][1]);
end;

procedure TestHiraKata;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('text_kana.tsv', #9, False);
  Check(Length(Rows) > 3, 'text_kana.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    CheckEq(Col(Rows[R], 1), TKana.HiraganaToKatakana(Rows[R][0]), 'hira→kata [' + Rows[R][0] + ']');
    CheckEq(Col(Rows[R], 2), TKana.KatakanaToHiragana(Rows[R][0]), 'kata→hira [' + Rows[R][0] + ']');
  end;
end;

procedure TestZengin;
var
  Rows: TVectorRows;
  R: Integer;
  Ext: Boolean;
begin
  Rows := ReadVectors('text_zengin.tsv', #9, False);
  Check(Length(Rows) > 20, 'text_zengin.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    Ext := Rows[R][1] = '1';
    CheckEq(Col(Rows[R], 2), ZenginOrError(Rows[R][0], Ext), 'zengin [' + Rows[R][0] + '] ext=' + Rows[R][1]);
    CheckEq(Col(Rows[R], 3), ZenginBytesOrError(Rows[R][0], Ext), 'zenginBytes [' + Rows[R][0] + ']');
  end;
end;

procedure TestAccountName;
var
  Rows: TVectorRows;
  R: Integer;
begin
  Rows := ReadVectors('text_zengin_name.tsv', #9, False);
  Check(Length(Rows) > 20, 'text_zengin_name.tsv の行数');
  for R := 0 to High(Rows) do
    CheckEq(Col(Rows[R], 2), AccountOrError(Rows[R][0], Rows[R][1] = '1'),
      'accountName [' + Rows[R][0] + '] ext=' + Rows[R][1]);
end;

procedure TestCp932;
var
  Rows: TVectorRows;
  R: Integer;
  Safe, Expect: UnicodeString;
begin
  Rows := ReadVectors('text_cp932.tsv', #9, False);
  Check(Length(Rows) > 10, 'text_cp932.tsv の行数');
  for R := 0 to High(Rows) do
  begin
    CheckEq(Rows[R][1], IntStr(TCp932.FindNonCp932(Rows[R][0])), 'find [' + Rows[R][0] + ']');
    Safe := TCp932.ToCp932Safe(Rows[R][0]);
    CheckEq(Col(Rows[R], 2), Safe, 'safe [' + Rows[R][0] + ']');
    CheckEq(Col(Rows[R], 3), IntStr(TCp932.FindNonCp932(Safe)), 'safe→find [' + Rows[R][0] + ']');
    if Rows[R][1] = '-1' then
      Expect := 'true'
    else
      Expect := 'false';
    if TCp932.IsCp932(Rows[R][0]) then
      CheckEq(Expect, 'true', 'is [' + Rows[R][0] + ']')
    else
      CheckEq(Expect, 'false', 'is [' + Rows[R][0] + ']');
  end;
end;

{ Java 版は MS932 と全コードポイントを突き合わせる。Pascal には MS932 が無いので、
  Python で数えた値（立っているビットの数）と、判明している代表的な文字で表を確かめる。 }
procedure TestCp932Table;
var
  C, Cnt: Integer;
begin
  Cnt := 0;
  for C := 0 to $FFFF do
    if TCp932.IsCp932Char(C) then
      Inc(Cnt);
  CheckEqInt(9397, Cnt, 'CP932 の表の立っているビットの数');
  Check(TCp932.IsCp932Char(Ord('A')), 'A');
  Check(TCp932.IsCp932Char($3042), 'あ');
  Check(TCp932.IsCp932Char($9AD9), '髙');
  Check(TCp932.IsCp932Char($FF5E), '～ FULLWIDTH TILDE');
  Check(not TCp932.IsCp932Char($301C), '〜 WAVE DASH');
  Check(not TCp932.IsCp932Char($2212), '− MINUS SIGN');
  Check(not TCp932.IsCp932Char($D800), 'サロゲート');
  Check(not TCp932.IsCp932Char($20BB7), '𠮷（BMP 外）');
  Check(not TCp932.IsCp932Char(-1), '負');
end;

procedure TestTextMisc;
var
  Idx: Integer;
  Abbr: TZenginAbbreviation;
  B: TUniBytes;
  Z: UnicodeString;
begin
  // タブは TSV に書けないのでここで
  Idx := -1;
  try
    TZengin.ToZengin('ﾔﾏﾀﾞ ' + #9 + 'ﾀﾛｳ', False);
  except
    on E: EHikariKitTextError do
      Idx := E.Index;
  end;
  CheckEqInt(5, Idx, 'タブの位置');
  // サロゲートペアを壊さない・位置はコードポイントで数える
  CheckEq('𠮷ABC', TKana.ToHankaku('𠮷ＡＢＣ', KANA_ALL), '𠮷 を壊さない');
  Idx := -1;
  try
    TZengin.ToZengin('ヤマ𠮷', False);
  except
    on E: EHikariKitTextError do
      Idx := E.Index;
  end;
  CheckEqInt(2, Idx, '𠮷 の位置');
  CheckEqInt(2, TCp932.FindNonCp932('あい𠮷う'), 'FindNonCp932 のコードポイント位置');
  // 略語表
  Check(TZengin.FindAbbreviation('株式会社', Abbr), '株式会社');
  CheckEq(#$FF76, Abbr.Kana, '株式会社 → ｶ');
  Check(TZengin.FindAbbreviation('生命保険', Abbr), '生命保険');
  Check(Abbr.Category = zcBusiness, '生命保険は事業略語');
  Check(not TZengin.FindAbbreviation('株式', Abbr), '株式 は無い');
  CheckEqInt(64, Length(TZengin.Abbreviations), '略語表の件数');
  // 全銀の結果は必ず 1 バイト文字
  B := TZengin.ToZenginBytes('ヤマダ' + #$FFE5 + 'タロウ', True);
  Z := TZengin.ToZengin('ヤマダ' + #$FFE5 + 'タロウ', True);
  CheckEqInt(Length(Z), Length(B), 'バイト数');
  CheckEq('', TKana.ToZenkaku('', KANA_ALL), '空文字列');
end;

initialization
  RegisterTest('文字: 全角から半角', TestHankaku);
  RegisterTest('文字: 半角から全角', TestZenkaku);
  RegisterTest('文字: ひらがなとカタカナ', TestHiraKata);
  RegisterTest('文字: 全銀カナ', TestZengin);
  RegisterTest('文字: 口座名義の略語', TestAccountName);
  RegisterTest('文字: CP932', TestCp932);
  RegisterTest('文字: CP932 の表', TestCp932Table);
  RegisterTest('文字: その他', TestTextMisc);

end.
