{$IFDEF FPC}{$MODE DELPHI}{$H+}{$CODEPAGE UTF8}{$ENDIF}
{ 64 ビットを超える途中の積の計算（Java 版の BigInteger に当たる部分）。
  A × B ÷ C の商と余りを、途中の積が Int64 を超えても正確に求める（2 進の筆算。浮動小数点は使わない）。
  法律・金融モジュールの日割り利息・月利に使う。 }
unit HikariKit.Wide;

interface

{ A × B を C で割った商 Q（切り捨て）と余り R。A・B は 0 以上、C は 1 以上 10^18 以下。
  引数が範囲外、または商が Int64 に収まらないときは False（Q・R は 0）。 }
function MulDivMod64(A, B, C: Int64; out Q, R: Int64): Boolean;

implementation

function MulDivMod64(A, B, C: Int64; out Q, R: Int64): Boolean;
var
  QA, RA, QQ, RR: Int64;
  Bit: Integer;
begin
  Q := 0;
  R := 0;
  Result := False;
  if (A < 0) or (B < 0) or (C <= 0) or (C > Int64(1000000000000000000)) then
    Exit;
  // X = QQ×C + RR の形を保ちながら、B の上の桁から X = A×(B の上の桁まで) を作る
  QA := A div C;
  RA := A mod C;
  QQ := 0;
  RR := 0;
  for Bit := 62 downto 0 do
  begin
    if QQ > High(Int64) div 2 then
      Exit;
    QQ := QQ * 2;
    RR := RR * 2;
    if RR >= C then
    begin
      RR := RR - C;
      Inc(QQ);
    end;
    if ((B shr Bit) and 1) = 1 then
    begin
      if QQ > High(Int64) - QA then
        Exit;
      QQ := QQ + QA;
      RR := RR + RA;
      if RR >= C then
      begin
        RR := RR - C;
        if QQ = High(Int64) then
          Exit;
        Inc(QQ);
      end;
    end;
  end;
  Q := QQ;
  R := RR;
  Result := True;
end;

end.
