{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ JP Hikari Kit 文字モジュール（Java 版 com.mileagetechno.hikarikit.text の Object Pascal 版）。
  全角⇔半角・ひらがな⇔カタカナ（TKana）、全銀フォーマット用の半角カナと口座名義（TZengin）、
  CP932（Windows の Shift_JIS）で表せない文字の検出（TCp932）。
  文字列は UnicodeString（UTF-16）。位置はコードポイント単位（サロゲートペアは 1 文字）で数える。 }
unit HikariKit.Text;

interface

uses
  SysUtils, HikariKit.Common;

type
  { 文字モジュールの例外。Index に、変換できなかった文字の位置（コードポイント単位・0 始まり）が入る。 }
  EHikariKitTextError = class(EHikariKitError)
  private
    FIndex: Integer;
  public
    constructor CreateAt(AIndex: Integer; const AMessage: UnicodeString; const ACode: UnicodeString = '');
    property Index: Integer read FIndex;
  end;

  { 口座名義の略語の種類 }
  TZenginCategory = (
    zcCorp,      // 法人略語（株式会社 → ｶ など）。かっこを付ける
    zcOffice,    // 営業所略語（営業所 → ｴｲ など）。かっこを付ける
    zcBusiness   // 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない
  );

  { 略語表の 1 行 }
  TZenginAbbreviation = record
    Category: TZenginCategory;
    Name: UnicodeString;  // 正式名称（漢字）
    Kana: UnicodeString;  // 略語（半角カナ）
  end;

  TZenginAbbreviationArray = array of TZenginAbbreviation;

const
  { 変換の対象（組み合わせて使う） }
  KANA_ALNUM = 1;    // 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
  KANA_SYMBOL = 2;   // 英数字以外の記号（！-～ ⇔ !-~。コード位置で対応）
  KANA_SPACE = 4;    // 空白（全角空白 U+3000 ⇔ 半角空白）
  KANA_KANA = 8;     // カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）
  KANA_ALL = KANA_ALNUM or KANA_SYMBOL or KANA_SPACE or KANA_KANA;

type
  { 全角⇔半角、ひらがな⇔カタカナの変換。
    変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。 }
  TKana = class
  public
    { 全角 → 半角。Flags は KANA_ALNUM・KANA_SYMBOL・KANA_SPACE・KANA_KANA の組み合わせ }
    class function ToHankaku(const S: UnicodeString; Flags: Integer): UnicodeString;
    { 半角 → 全角。ｶﾞ のような 2 文字は 1 文字にまとめる }
    class function ToZenkaku(const S: UnicodeString; Flags: Integer): UnicodeString;
    { ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない }
    class function HiraganaToKatakana(const S: UnicodeString): UnicodeString;
    { カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま }
    class function KatakanaToHiragana(const S: UnicodeString): UnicodeString;
    { 全角カナ（コードポイント）に対応する半角カナ。濁点つきは 2 文字。変換できなければ False（内部用） }
    class function HalfKana(C: Integer; out Half: UnicodeString): Boolean;
    { ひらがなならカタカナにした文字（内部用） }
    class function HiraToKata(C: WideChar): WideChar;
  end;

  { 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
    使える文字は数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
    Ext を True にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
    変換できない文字（漢字・、 。 , & など）は EHikariKitTextError（位置は Index）。 }
  TZengin = class
  public
    { 全銀フォーマット用の半角カナにする }
    class function ToZengin(const S: UnicodeString; Ext: Boolean): UnicodeString;
    { 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す }
    class function ToZenginBytes(const S: UnicodeString; Ext: Boolean): TUniBytes;
    { 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語） }
    class function Abbreviations: TZenginAbbreviationArray;
    { 正式名称（漢字）から略語を探す。見つかれば True }
    class function FindAbbreviation(const Name: UnicodeString; out Abbr: TZenginAbbreviation): Boolean;
    { 口座名義を作る。名前の中の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
        株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
        ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
      法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
      略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら EHikariKitTextError。
      漢字の名称（商事 など）が残っていても EHikariKitTextError（名称部分はカナで渡す）。 }
    class function AccountName(const S: UnicodeString; Ext: Boolean): UnicodeString;
  end;

  { CP932（Windows の Shift_JIS）で表せない文字の検出。
    「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
    〜（波ダッシュ U+301C）や −（マイナス U+2212）は読み戻すと ～ や － に化けるので「表せない」として扱い、
    ToCp932Safe で化けない字に置き換えられる。 }
  TCp932 = class
  public
    { そのコードポイントを CP932 で表せるか }
    class function IsCp932Char(CodePoint: Integer): Boolean;
    { 全部 CP932 で表せるなら True }
    class function IsCp932(const S: UnicodeString): Boolean;
    { CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1 }
    class function FindNonCp932(const S: UnicodeString): Integer;
    { 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える }
    class function ToCp932Safe(const S: UnicodeString): UnicodeString;
  end;

implementation

uses
  HikariKit.Text.Cp932Table, HikariKit.Text.ErrorCodes;

constructor EHikariKitTextError.CreateAt(AIndex: Integer; const AMessage: UnicodeString; const ACode: UnicodeString);
begin
  CreateCoded(ukInvalid, ACode, AMessage);
  FIndex := AIndex;
end;

// ---- TKana -----------------------------------------------------------------

const
  { U+FF61〜U+FF9D の半角カナに対応する全角の文字 }
  FULL_OF_HALF =
    '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
  HALF_DAKUTEN = #$FF9E;
  HALF_HANDAKUTEN = #$FF9F;

function IsAsciiAlnum(C: Integer): Boolean;
begin
  Result := ((C >= Ord('0')) and (C <= Ord('9'))) or ((C >= Ord('A')) and (C <= Ord('Z')))
    or ((C >= Ord('a')) and (C <= Ord('z')));
end;

{ 全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0 }
function HalfOf(Full: Integer): Integer;
var
  I: Integer;
begin
  Result := 0;
  if (Full < 0) or (Full > $FFFF) then
    Exit;
  for I := 1 to Length(FULL_OF_HALF) do
    if Ord(FULL_OF_HALF[I]) = Full then
    begin
      Result := $FF61 + I - 1;
      Exit;
    end;
end;

{ カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド） }
function IsVoicedKa(C: Integer): Boolean;
begin
  if C <= $30C2 then
    Result := (C - $30AB) mod 2 = 1
  else
    Result := (C = $30C5) or (C = $30C7) or (C = $30C9);
end;

{ 半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0 }
function Combine(Half, Mark: Integer): Integer;
var
  I, Full: Integer;
begin
  Result := 0;
  I := Half - $FF61;
  if (I < 0) or (I >= Length(FULL_OF_HALF)) then
    Exit;
  Full := Ord(FULL_OF_HALF[I + 1]);
  if Mark = Ord(HALF_DAKUTEN) then
  begin
    if Full = $30A6 then
      Result := $30F4 // ウ → ヴ
    else if Full = $30EF then
      Result := $30F7 // ワ → ヷ
    else if Full = $30F2 then
      Result := $30FA // ヲ → ヺ
    else if ((Full >= $30AB) and (Full <= $30C1) and ((Full - $30AB) mod 2 = 0))
      or (Full = $30C4) or (Full = $30C6) or (Full = $30C8) then
      Result := Full + 1
    else if (Full >= $30CF) and (Full <= $30DB) and ((Full - $30CF) mod 3 = 0) then
      Result := Full + 1;
  end
  else if Mark = Ord(HALF_HANDAKUTEN) then
  begin
    if (Full >= $30CF) and (Full <= $30DB) and ((Full - $30CF) mod 3 = 0) then
      Result := Full + 2;
  end;
end;

class function TKana.HalfKana(C: Integer; out Half: UnicodeString): Boolean;
var
  H, K, Base: Integer;
begin
  Result := True;
  H := HalfOf(C);
  if H <> 0 then
  begin
    Half := WideChar(H);
    Exit;
  end;
  case C of
    $30F4: begin Half := #$FF73#$FF9E; Exit; end; // ヴ → ｳﾞ
    $30F7: begin Half := #$FF9C#$FF9E; Exit; end; // ヷ → ﾜﾞ
    $30FA: begin Half := #$FF66#$FF9E; Exit; end; // ヺ → ｦﾞ
    $309B, $3099: begin Half := HALF_DAKUTEN; Exit; end;     // ゛ と結合用の濁点
    $309C, $309A: begin Half := HALF_HANDAKUTEN; Exit; end;  // ゜ と結合用の半濁点
  end;
  // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
  if (C >= $30AC) and (C <= $30C9) and IsVoicedKa(C) then
  begin
    Half := WideChar(HalfOf(C - 1)) + HALF_DAKUTEN;
    Exit;
  end;
  if (C >= $30CF) and (C <= $30DD) then
  begin
    K := (C - $30CF) mod 3;
    Base := C - K;
    if K = 1 then
    begin
      Half := WideChar(HalfOf(Base)) + HALF_DAKUTEN;
      Exit;
    end;
    if K = 2 then
    begin
      Half := WideChar(HalfOf(Base)) + HALF_HANDAKUTEN;
      Exit;
    end;
  end;
  Half := '';
  Result := False;
end;

class function TKana.HiraToKata(C: WideChar): WideChar;
begin
  if ((C >= #$3041) and (C <= #$3096)) or (C = #$309D) or (C = #$309E) then
    Result := WideChar(Ord(C) + $60)
  else
    Result := C;
end;

class function TKana.ToHankaku(const S: UnicodeString; Flags: Integer): UnicodeString;
var
  I, Len, C, A: Integer;
  Alnum, Done: Boolean;
  H: UnicodeString;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    C := CodePointAt(S, I, Len);
    Inc(I, Len);
    Done := False;
    if (C >= $FF01) and (C <= $FF5E) then
    begin
      A := C - $FEE0;
      Alnum := IsAsciiAlnum(A);
      if (Alnum and ((Flags and KANA_ALNUM) <> 0)) or ((not Alnum) and ((Flags and KANA_SYMBOL) <> 0)) then
      begin
        Result := Result + WideChar(A);
        Done := True;
      end;
    end
    else if C = $3000 then
    begin
      if (Flags and KANA_SPACE) <> 0 then
      begin
        Result := Result + ' ';
        Done := True;
      end;
    end
    else if (Flags and KANA_KANA) <> 0 then
    begin
      if HalfKana(C, H) then
      begin
        Result := Result + H;
        Done := True;
      end;
    end;
    if not Done then
      AppendCodePoint(Result, C);
  end;
end;

class function TKana.ToZenkaku(const S: UnicodeString; Flags: Integer): UnicodeString;
var
  I, Len, C, M, Comb: Integer;
  Alnum, Done: Boolean;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    C := CodePointAt(S, I, Len);
    Inc(I, Len);
    Done := False;
    if (C >= $21) and (C <= $7E) then
    begin
      Alnum := IsAsciiAlnum(C);
      if (Alnum and ((Flags and KANA_ALNUM) <> 0)) or ((not Alnum) and ((Flags and KANA_SYMBOL) <> 0)) then
      begin
        Result := Result + WideChar(C + $FEE0);
        Done := True;
      end;
    end
    else if C = Ord(' ') then
    begin
      if (Flags and KANA_SPACE) <> 0 then
      begin
        Result := Result + #$3000;
        Done := True;
      end;
    end
    else if ((Flags and KANA_KANA) <> 0) and (C >= $FF61) and (C <= $FF9D) then
    begin
      Done := True;
      Comb := 0;
      if I <= Length(S) then
      begin
        M := Ord(S[I]);
        if (M = Ord(HALF_DAKUTEN)) or (M = Ord(HALF_HANDAKUTEN)) then
          Comb := Combine(C, M);
      end;
      if Comb <> 0 then
      begin
        Result := Result + WideChar(Comb);
        Inc(I);
      end
      else
        Result := Result + FULL_OF_HALF[C - $FF61 + 1];
    end
    else if ((Flags and KANA_KANA) <> 0) and (C = Ord(HALF_DAKUTEN)) then
    begin
      Result := Result + #$309B;
      Done := True;
    end
    else if ((Flags and KANA_KANA) <> 0) and (C = Ord(HALF_HANDAKUTEN)) then
    begin
      Result := Result + #$309C;
      Done := True;
    end;
    if not Done then
      AppendCodePoint(Result, C);
  end;
end;

class function TKana.HiraganaToKatakana(const S: UnicodeString): UnicodeString;
var
  I: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
    Result[I] := HiraToKata(Result[I]);
end;

class function TKana.KatakanaToHiragana(const S: UnicodeString): UnicodeString;
var
  I: Integer;
  C: WideChar;
begin
  Result := S;
  for I := 1 to Length(Result) do
  begin
    C := Result[I];
    if ((C >= #$30A1) and (C <= #$30F6)) or (C = #$30FD) or (C = #$30FE) then
      Result[I] := WideChar(Ord(C) - $60);
  end;
end;

// ---- TZengin ---------------------------------------------------------------

const
  SMALL_FULL = 'ァィゥェォッャュョヮヵヶヰヱ';
  LARGE_FULL = 'アイウエオツヤユヨワカケイエ';
  SMALL_HALF = 'ｧｨｩｪｫｯｬｭｮ';
  LARGE_HALF = 'ｱｲｳｴｵﾂﾔﾕﾖ';
  DASHES = 'ーｰ-‐‑–—―−';

  ABBR_COUNT = 64;
  { 略語表: 種類（C=法人・O=営業所・B=事業）、正式名称、略語（全角カナ。下で半角に変換する） }
  ABBR_TABLE: array[0..ABBR_COUNT - 1] of array[0..2] of UnicodeString = (
    ('C', '株式会社', 'カ'), ('C', '有限会社', 'ユ'), ('C', '合名会社', 'メ'), ('C', '合資会社', 'シ'),
    ('C', '合同会社', 'ド'), ('C', '医療法人', 'イ'), ('C', '医療法人社団', 'イ'), ('C', '医療法人財団', 'イ'),
    ('C', '社会医療法人', 'イ'), ('C', '財団法人', 'ザイ'), ('C', '一般財団法人', 'ザイ'),
    ('C', '公益財団法人', 'ザイ'), ('C', '社団法人', 'シヤ'), ('C', '一般社団法人', 'シヤ'),
    ('C', '公益社団法人', 'シヤ'), ('C', '宗教法人', 'シユウ'), ('C', '学校法人', 'ガク'),
    ('C', '社会福祉法人', 'フク'), ('C', '更生保護法人', 'ホゴ'), ('C', '相互会社', 'ソ'),
    ('C', '特定非営利活動法人', 'トクヒ'), ('C', '独立行政法人', 'ドク'), ('C', '地方独立行政法人', 'チドク'),
    ('C', '中期目標管理法人', 'モク'), ('C', '国立研究開発法人', 'ケン'), ('C', '行政執行法人', 'シツ'),
    ('C', '弁護士法人', 'ベン'), ('C', '有限責任中間法人', 'チユウ'), ('C', '無限責任中間法人', 'チユウ'),
    ('C', '行政書士法人', 'ギヨ'), ('C', '司法書士法人', 'シホウ'), ('C', '税理士法人', 'ゼイ'),
    ('C', '国立大学法人', 'ダイ'), ('C', '公立大学法人', 'ダイ'), ('C', '農事組合法人', 'ノウ'),
    ('C', '管理組合法人', 'カンリ'), ('C', '社会保険労務士法人', 'ロウム'),
    ('O', '営業所', 'エイ'), ('O', '出張所', 'シユツ'),
    ('B', '連合会', 'レン'), ('B', '共済組合', 'キヨウサイ'), ('B', '協同組合', 'キヨウクミ'),
    ('B', '生命保険', 'セイメイ'), ('B', '海上火災保険', 'カイジヨウ'), ('B', '火災海上保険', 'カサイ'),
    ('B', '健康保険組合', 'ケンポ'), ('B', '国民健康保険組合', 'コクホ'),
    ('B', '国民健康保険団体連合会', 'コクホレン'), ('B', '社会保険診療報酬支払基金', 'シヤホ'),
    ('B', '厚生年金基金', 'コウネン'), ('B', '従業員組合', 'ジユウクミ'), ('B', '労働組合', 'ロウクミ'),
    ('B', '生活協同組合', 'セイキヨウ'), ('B', '食糧販売協同組合', 'シヨクハンキヨウ'),
    ('B', '国家公務員共済組合連合会', 'コクキヨウレン'), ('B', '農業協同組合連合会', 'ノウキヨウレン'),
    ('B', '経済農業協同組合連合会', 'ケイザイレン'), ('B', '共済農業協同組合連合会', 'キヨウサイレン'),
    ('B', '漁業協同組合', 'ギヨキヨウ'), ('B', '漁業協同組合連合会', 'ギヨレン'),
    ('B', '公共職業安定所', 'シヨクアン'), ('B', '社会福祉協議会', 'シヤキヨウ'),
    ('B', '特別養護老人ホーム', 'トクヨウ'), ('B', '有限責任事業組合', 'ユウクミ')
  );

var
  GAbbreviations: TZenginAbbreviationArray;  // 表の順
  GByLength: TZenginAbbreviationArray;       // 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）

function InvalidChar(Index, C: Integer): EHikariKitTextError;
begin
  Result := EHikariKitTextError.CreateAt(Index,
    'Character not allowed in Zengin format: position ' + IntStr(Index) + ' "' + CodePointStr(C) + '"', TEXT_E_CHAR_NOT_ZENGIN);
end;

function ZenginAllowed(X: WideChar; Ext: Boolean): Boolean;
begin
  Result := True;
  if ((X >= '0') and (X <= '9')) or ((X >= 'A') and (X <= 'Z')) then
    Exit;
  if (X = ' ') or (X = '(') or (X = ')') or (X = '-') or (X = '.') then
    Exit;
  if (X >= #$FF66) and (X <= #$FF9F) and (X <> #$FF70) then
    Exit; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
  Result := Ext and ((X = '\') or (X = '/') or (X = #$FF62) or (X = #$FF63));
end;

function ZenginConvert(const S: UnicodeString; Ext: Boolean; Offset: Integer): UnicodeString;
var
  I, Len, C, K, J, Idx: Integer;
  Seq, H: UnicodeString;
  X: WideChar;
begin
  Result := '';
  Idx := 0;
  I := 1;
  while I <= Length(S) do
  begin
    C := CodePointAt(S, I, Len);
    Inc(I, Len);
    try
      if (C >= $FF01) and (C <= $FF5E) then
        C := C - $FEE0
      else if C = $3000 then
        C := Ord(' ');
      if (C >= Ord('a')) and (C <= Ord('z')) then
        C := C - $20;
      if C < $10000 then
        C := Ord(TKana.HiraToKata(WideChar(C)));
      if (C < $10000) and (IndexOfChar(DASHES, WideChar(C)) > 0) then
      begin
        Result := Result + '-';
        Continue;
      end;
      if (C = $30FB) or (C = $FF65) then
      begin
        Result := Result + '.';
        Continue;
      end;
      if (C = Ord('\')) or (C = $A5) or (C = $FFE5) then
      begin
        if not Ext then
          raise InvalidChar(Offset + Idx, C);
        Result := Result + '\';
        Continue;
      end;
      if C = $300C then
        C := $FF62
      else if C = $300D then
        C := $FF63;
      // 全角カナ: 大きい字にしてから半角へ
      if C = $30F8 then
        Seq := #$FF72#$FF9E // ヸ → ｲﾞ
      else if C = $30F9 then
        Seq := #$FF74#$FF9E // ヹ → ｴﾞ
      else
      begin
        if C < $10000 then
        begin
          K := IndexOfChar(SMALL_FULL, WideChar(C));
          if K > 0 then
            C := Ord(LARGE_FULL[K]);
        end;
        if (C < $10000) and TKana.HalfKana(C, H) then
          Seq := H
        else
          Seq := CodePointStr(C);
      end;
      for J := 1 to Length(Seq) do
      begin
        X := Seq[J];
        K := IndexOfChar(SMALL_HALF, X);
        if K > 0 then
          X := LARGE_HALF[K];
        if not ZenginAllowed(X, Ext) then
          raise InvalidChar(Offset + Idx, C);
        Result := Result + X;
      end;
    finally
      Inc(Idx);
    end;
  end;
end;

class function TZengin.ToZengin(const S: UnicodeString; Ext: Boolean): UnicodeString;
begin
  try
    Result := ZenginConvert(S, Ext, 0);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ZENGIN_TO_ZENGIN, [S, Ext]);
      raise;
    end;
  end;
end;

class function TZengin.ToZenginBytes(const S: UnicodeString; Ext: Boolean): TUniBytes;
var
  Z: UnicodeString;
  I, C: Integer;
begin
  try
    Z := ToZengin(S, Ext);
    Result := nil;
    SetLength(Result, Length(Z));
    for I := 1 to Length(Z) do
    begin
      C := Ord(Z[I]);
      if C < $80 then
        Result[I - 1] := C
      else
        Result[I - 1] := (C - $FF61 + $A1) and $FF;
    end;
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ZENGIN_TO_ZENGIN_BYTES, [S, Ext]);
      raise;
    end;
  end;
end;

procedure InitAbbreviations;
var
  I, J, N: Integer;
  A, T: TZenginAbbreviation;
  Cat: UnicodeString;
begin
  N := ABBR_COUNT;
  SetLength(GAbbreviations, N);
  for I := 0 to N - 1 do
  begin
    Cat := ABBR_TABLE[I][0];
    if Cat = 'C' then
      A.Category := zcCorp
    else if Cat = 'O' then
      A.Category := zcOffice
    else
      A.Category := zcBusiness;
    A.Name := ABBR_TABLE[I][1];
    A.Kana := ZenginConvert(ABBR_TABLE[I][2], False, 0);
    GAbbreviations[I] := A;
  end;
  // 名称の長い順に並べる（同じ長さは表の順を保つ挿入ソート）
  GByLength := Copy(GAbbreviations, 0, N);
  for I := 1 to N - 1 do
  begin
    T := GByLength[I];
    J := I - 1;
    while (J >= 0) and (Length(GByLength[J].Name) < Length(T.Name)) do
    begin
      GByLength[J + 1] := GByLength[J];
      Dec(J);
    end;
    GByLength[J + 1] := T;
  end;
end;

class function TZengin.Abbreviations: TZenginAbbreviationArray;
begin
  Result := Copy(GAbbreviations, 0, Length(GAbbreviations));
end;

class function TZengin.FindAbbreviation(const Name: UnicodeString; out Abbr: TZenginAbbreviation): Boolean;
var
  I: Integer;
begin
  Result := False;
  Abbr.Name := '';
  Abbr.Kana := '';
  Abbr.Category := zcCorp;
  for I := 0 to High(GAbbreviations) do
    if GAbbreviations[I].Name = Name then
    begin
      Abbr := GAbbreviations[I];
      Result := True;
      Exit;
    end;
end;

function IsSpaceCp(C: Integer): Boolean;
begin
  Result := (C = Ord(' ')) or (C = $3000);
end;

function MatchesAt(const Cps, W: TUniCodePoints; At, EndPos: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  if At + Length(W) > EndPos then
    Exit;
  for I := 0 to High(W) do
    if Cps[At + I] <> W[I] then
      Exit;
  Result := True;
end;

{ Cps[From, To) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす }
procedure AppendText(var Output: UnicodeString; const Cps: TUniCodePoints; From, ToPos: Integer;
  AfterAbbrev, BeforeAbbrev, Ext: Boolean);
begin
  if AfterAbbrev then
    while (From < ToPos) and IsSpaceCp(Cps[From]) do
      Inc(From);
  if BeforeAbbrev then
    while (ToPos > From) and IsSpaceCp(Cps[ToPos - 1]) do
      Dec(ToPos);
  Output := Output + ZenginConvert(FromCodePoints(Cps, From, ToPos), Ext, From);
end;

class function TZengin.AccountName(const S: UnicodeString; Ext: Boolean): UnicodeString;
var
  Cps, W: TUniCodePoints;
  Start, EndPos, BufStart, I, K, Len: Integer;
  Used: array[TZenginCategory] of Boolean;
  Hit: TZenginAbbreviation;
  Found, AfterAbbrev, Head, Tail: Boolean;
  Cat: TZenginCategory;
begin
  try
    Cps := ToCodePoints(S);
    Start := 0;
    EndPos := Length(Cps);
    while (Start < EndPos) and IsSpaceCp(Cps[Start]) do
      Inc(Start);
    while (EndPos > Start) and IsSpaceCp(Cps[EndPos - 1]) do
      Dec(EndPos);
    Result := '';
    Hit.Category := zcCorp;
    Hit.Name := '';
    Hit.Kana := '';
    for Cat := Low(TZenginCategory) to High(TZenginCategory) do
      Used[Cat] := False;
    BufStart := Start;
    AfterAbbrev := False;
    I := Start;
    while I < EndPos do
    begin
      Found := False;
      for K := 0 to High(GByLength) do
      begin
        W := ToCodePoints(GByLength[K].Name);
        if MatchesAt(Cps, W, I, EndPos) then
        begin
          Hit := GByLength[K];
          Found := True;
          Break;
        end;
      end;
      if not Found then
      begin
        Inc(I);
        Continue;
      end;
      if Used[Hit.Category] then
        raise EHikariKitTextError.CreateAt(I,
          'The same kind of abbreviation appears twice: position ' + IntStr(I) + ' "' + Hit.Name + '"',
          TEXT_E_DUPLICATE_ABBREVIATION);
      Used[Hit.Category] := True;
      AppendText(Result, Cps, BufStart, I, AfterAbbrev, True, Ext);
      Len := CodePointCount(Hit.Name);
      Head := I = Start;
      Tail := I + Len = EndPos;
      if Hit.Category = zcBusiness then
        Result := Result + Hit.Kana
      else if Head then
        Result := Result + Hit.Kana + ')'
      else if Tail then
        Result := Result + '(' + Hit.Kana
      else
        Result := Result + '(' + Hit.Kana + ')';
      Inc(I, Len);
      BufStart := I;
      AfterAbbrev := True;
    end;
    AppendText(Result, Cps, BufStart, EndPos, AfterAbbrev, False, Ext);
  except
    on LookE: Exception do
    begin
      LookDetail(LookE, LOOK_ZENGIN_ACCOUNT_NAME, [S, Ext]);
      raise;
    end;
  end;
end;

// ---- TCp932 ----------------------------------------------------------------

const
  UNSAFE_CHARS = '〜−‖¢£¬—';
  SAFE_CHARS = '～－∥￠￡￢―';

var
  GCp932Bits: TUniBytes;

class function TCp932.IsCp932Char(CodePoint: Integer): Boolean;
begin
  if (CodePoint < 0) or (CodePoint > $FFFF) then
  begin
    Result := False;
    Exit;
  end;
  Result := (GCp932Bits[CodePoint shr 3] and (1 shl (CodePoint and 7))) <> 0;
end;

class function TCp932.FindNonCp932(const S: UnicodeString): Integer;
var
  I, Len, C, Idx: Integer;
begin
  Result := -1;
  Idx := 0;
  I := 1;
  while I <= Length(S) do
  begin
    C := CodePointAt(S, I, Len);
    if not IsCp932Char(C) then
    begin
      Result := Idx;
      Exit;
    end;
    Inc(I, Len);
    Inc(Idx);
  end;
end;

class function TCp932.IsCp932(const S: UnicodeString): Boolean;
begin
  Result := FindNonCp932(S) < 0;
end;

class function TCp932.ToCp932Safe(const S: UnicodeString): UnicodeString;
var
  I, K: Integer;
begin
  Result := S;
  for I := 1 to Length(Result) do
  begin
    K := IndexOfChar(UNSAFE_CHARS, Result[I]);
    if K > 0 then
      Result[I] := SAFE_CHARS[K];
  end;
end;

initialization
  InitAbbreviations;
  GCp932Bits := Base64Decode(AnsiString(Cp932BitsBase64));

end.
