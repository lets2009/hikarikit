-- JP Hikari Kit SQL 版（Oracle）: 番号モジュール（検査用数字・電話番号・郵便番号・公的コード）
-- 手本は Java 版 com.mileagetechno.hikarikit.number。
-- is_valid_* は形式の検査だけ（実在するかは分からない）。桁数違い・数字以外・NULL（Oracle では空文字も）は 0（偽）。真は 1。
-- *_check_digit は検査用数字を除いた部分から検査用数字（0〜9）を計算し、不正な入力は INVALID。

-- ---- 内部 -----------------------------------------------------------------------

create or replace package uf_number as
    function is_digits(p_s varchar2, p_len pls_integer) return boolean;
    procedure require_digits(p_s varchar2, p_len pls_integer, p_what varchar2);
    function digit(p_s varchar2, p_pos pls_integer) return pls_integer;
    function normalize(p_input varchar2) return varchar2;
    function phone_digits(p_input varchar2) return varchar2;
    function phone_format_or_null(p_input varchar2) return varchar2;
    function prefecture_name(p_code varchar2) return varchar2;
    function my_number_cd(p_body varchar2) return pls_integer;
    function corporate_cd(p_body varchar2) return pls_integer;
    function gtin_cd(p_body varchar2) return pls_integer;
    function luhn_cd(p_body varchar2) return pls_integer;
    function lg_cd(p_body varchar2) return pls_integer;
    function school_cd(p_code varchar2, p_split boolean) return pls_integer;
    function school_body_ok(p_b varchar2) return boolean;
    function insurer_cd(p_body varchar2) return pls_integer;
end uf_number;
/
create or replace package body uf_number as

    -- 半角数字だけで、len 桁（len<0 なら 1 桁以上）
    function is_digits(p_s varchar2, p_len pls_integer) return boolean is
    begin
        return p_s is not null and (p_len < 0 or length(p_s) = p_len)
            and translate(p_s, 'x0123456789', 'x') is null;
    end;

    procedure require_digits(p_s varchar2, p_len pls_integer, p_what varchar2) is
    begin
        if not is_digits(p_s, p_len) then
            uf_err.err_invalid('HK-NUM-0001', p_what || 'は半角数字' || case when p_len >= 0 then p_len || ' 桁' else '' end
                               || 'で指定してください: ' || nvl(p_s, '(null)'));
        end if;
    end;

    -- 数字 1 文字の値
    function digit(p_s varchar2, p_pos pls_integer) return pls_integer is
    begin
        return ascii(substr(p_s, p_pos, 1)) - 48;
    end;

    -- 入力の正規化: 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く
    function normalize(p_input varchar2) return varchar2 is
        out_ varchar2(32767);
        ch   varchar2(4);
        c    pls_integer;
    begin
        for i in 1 .. nvl(length(p_input), 0) loop
            ch := substr(p_input, i, 1);
            c := uf_char.cp(ch);
            -- 半角空白・全角空白・- ‐ − ー － ―
            if c in (32, 12288, 45, 8208, 8722, 12540, 65293, 8213) then
                null;
            else
                if (c between 65296 and 65305) or (c between 65313 and 65338) or (c between 65345 and 65370) then
                    ch := chr(c - 65248);
                end if;
                out_ := out_ || ch;
            end if;
        end loop;
        return out_;
    end;

    -- 数字だけにする（+81 は 0 に）。使えない文字があれば null
    function phone_digits(p_input varchar2) return varchar2 is
        d  varchar2(4000);
        ch varchar2(4);
        c  pls_integer;
    begin
        if p_input is null then
            return null;
        end if;
        for i in 1 .. length(p_input) loop
            ch := substr(p_input, i, 1);
            c := uf_char.cp(ch);
            if c between 65296 and 65305 then
                ch := chr(c - 65248);
            elsif c = 65291 then      -- ＋
                ch := '+';
            end if;
            c := uf_char.cp(ch);
            if (c between 48 and 57) or c = 43 then
                d := d || ch;
            elsif c not in (32, 12288, 45, 8208, 8722, 12540, 65293, 8213, 40, 41, 65288, 65289, 46) then
                return null;
            end if;
        end loop;
        if substr(d, 1, 3) = '+81' then
            d := '0' || substr(d, 4);
        end if;
        if instr(d, '+') > 0 then
            return null;
        end if;
        return d;
    end;

    -- 電話番号をハイフン区切りにして返す。整形できなければ null
    function phone_format_or_null(p_input varchar2) return varchar2 is
        d   varchar2(4000) := phone_digits(p_input);
        n   pls_integer;
        p   varchar2(10);
        len pls_integer;
    begin
        if d is null or substr(d, 1, 1) <> '0' then
            return null;
        end if;
        n := length(d);
        if n = 11 and substr(d, 1, 4) = '0800' then
            return substr(d, 1, 4) || '-' || substr(d, 5, 3) || '-' || substr(d, 8);
        end if;
        if n = 11 then
            p := substr(d, 1, 3);
            if p in ('070', '080', '090', '060', '050', '020') then
                return p || '-' || substr(d, 4, 4) || '-' || substr(d, 8);
            end if;
        end if;
        if n = 10 then
            p := substr(d, 1, 4);
            if p in ('0120', '0570', '0990', '0180') then
                return p || '-' || substr(d, 5, 3) || '-' || substr(d, 8);
            end if;
            if substr(d, 2, 1) <> '0' then
                for k in reverse 2 .. 6 loop
                    begin
                        select area_length into len from phone_area_rule where prefix = substr(d, 1, k);
                        return substr(d, 1, len) || '-' || substr(d, len + 1, 6 - len) || '-' || substr(d, 7);
                    exception
                        when no_data_found then
                            null;
                    end;
                end loop;
            end if;
        end if;
        return null;
    end;

    -- 都道府県コード（'01'〜'47'）から都道府県名。不正なら null
    function prefecture_name(p_code varchar2) return varchar2 is
        n pls_integer;
        names constant varchar2(2000) :=
            '北海道,青森県,岩手県,宮城県,秋田県,山形県,福島県,茨城県,栃木県,群馬県,'
         || '埼玉県,千葉県,東京都,神奈川県,新潟県,富山県,石川県,福井県,山梨県,長野県,'
         || '岐阜県,静岡県,愛知県,三重県,滋賀県,京都府,大阪府,兵庫県,奈良県,和歌山県,'
         || '鳥取県,島根県,岡山県,広島県,山口県,徳島県,香川県,愛媛県,高知県,福岡県,'
         || '佐賀県,長崎県,熊本県,大分県,宮崎県,鹿児島県,沖縄県';
    begin
        if not is_digits(p_code, 2) then
            return null;
        end if;
        n := to_number(p_code);
        if n < 1 or n > 47 then
            return null;
        end if;
        return regexp_substr(names, '[^,]+', 1, n);
    end;

    -- 個人番号の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁
    function my_number_cd(p_body varchar2) return pls_integer is
        sum_ pls_integer := 0;
        q    pls_integer;
        r    pls_integer;
    begin
        require_digits(p_body, 11, '個人番号の先頭 11 桁');
        for n in 1 .. 11 loop
            q := case when n <= 6 then n + 1 else n - 5 end;
            sum_ := sum_ + digit(p_body, 12 - n) * q;
        end loop;
        r := mod(sum_, 11);
        return case when r <= 1 then 0 else 11 - r end;
    end;

    -- 法人番号の検査用数字。body は基礎番号 12 桁
    function corporate_cd(p_body varchar2) return pls_integer is
        sum_ pls_integer := 0;
    begin
        require_digits(p_body, 12, '法人番号の基礎番号 12 桁');
        for n in 1 .. 12 loop
            sum_ := sum_ + digit(p_body, 13 - n) * case when mod(n, 2) = 1 then 1 else 2 end;
        end loop;
        return 9 - mod(sum_, 9);
    end;

    -- GTIN の検査用数字。body は検査用数字を除いた 7・11・12・13 桁
    function gtin_cd(p_body varchar2) return pls_integer is
        len  pls_integer;
        sum_ pls_integer := 0;
    begin
        require_digits(p_body, -1, 'GTIN');
        len := length(p_body);
        if len not in (7, 11, 12, 13) then
            uf_err.err_invalid('HK-NUM-0002', 'GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）: ' || len);
        end if;
        for n in 1 .. len loop
            sum_ := sum_ + digit(p_body, len - n + 1) * case when mod(n, 2) = 1 then 3 else 1 end;
        end loop;
        return mod(10 - mod(sum_, 10), 10);
    end;

    -- Luhn の検査用数字。body は 1 桁以上
    function luhn_cd(p_body varchar2) return pls_integer is
        len  pls_integer;
        sum_ pls_integer := 0;
        x    pls_integer;
    begin
        require_digits(p_body, -1, 'Luhn');
        len := length(p_body);
        for n in 1 .. len loop
            x := digit(p_body, len - n + 1);
            if mod(n, 2) = 1 then
                x := x * 2;
                if x > 9 then
                    x := x - 9;
                end if;
            end if;
            sum_ := sum_ + x;
        end loop;
        return mod(10 - mod(sum_, 10), 10);
    end;

    -- 全国地方公共団体コードの検査数字。body は第 1〜5 桁
    function lg_cd(p_body varchar2) return pls_integer is
        sum_ pls_integer := 0;
    begin
        if not is_digits(p_body, 5) then
            uf_err.err_invalid('HK-NUM-0003', '地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください: ' || nvl(p_body, '(null)'));
        end if;
        for i in 1 .. 5 loop
            sum_ := sum_ + digit(p_body, i) * (7 - i);
        end loop;
        return mod(11 - mod(sum_, 11), 10);
    end;

    -- 学校コードの検査数字の計算本体。split=true なら積の桁を足す（文部科学省の資料どおり）
    function school_cd(p_code varchar2, p_split boolean) return pls_integer is
        digits_ varchar2(100) := lpad(to_char(ascii(substr(p_code, 1, 1)) - 65 + 1), 2, '0') || substr(p_code, 2, 11);
        sum_    pls_integer := 0;
        p       pls_integer;
    begin
        for i in 0 .. length(digits_) - 1 loop
            p := digit(digits_, i + 1) * case when mod(i, 2) = 0 then 1 else 2 end;
            sum_ := sum_ + case when p_split then trunc(p / 10) + mod(p, 10) else p end;
        end loop;
        return mod(10 - mod(sum_, 10), 10);
    end;

    -- 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
    function school_body_ok(p_b varchar2) return boolean is
        k pls_integer;
    begin
        if p_b is null or length(p_b) <> 12 then
            return false;
        end if;
        k := instr('A1A2B1C1C2D1D2E1F1F2G1H1H2', substr(p_b, 1, 2));
        if k = 0 or mod(k - 1, 2) <> 0 then
            return false;
        end if;
        if prefecture_name(substr(p_b, 3, 2)) is null then
            return false;
        end if;
        if substr(p_b, 5, 1) not in ('1', '2', '3') then
            return false;
        end if;
        return is_digits(substr(p_b, 6, 7), 7) and substr(p_b, 6, 1) <> '0';
    end;

    -- 保険者番号の検証番号（末尾から 2・1 を交互に掛け、積の桁を足す）
    function insurer_cd(p_body varchar2) return pls_integer is
        sum_ pls_integer := 0;
        p    pls_integer;
        len  pls_integer;
    begin
        if not is_digits(p_body, 7) and not is_digits(p_body, 5) then
            uf_err.err_invalid('HK-NUM-0003', '保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください: ' || nvl(p_body, '(null)'));
        end if;
        len := length(p_body);
        for n in 1 .. len loop
            p := digit(p_body, len - n + 1) * case when mod(n, 2) = 1 then 2 else 1 end;
            sum_ := sum_ + trunc(p / 10) + mod(p, 10);
        end loop;
        return mod(10 - mod(sum_, 10), 10);
    end;

end uf_number;
/

-- ---- 検査用数字 -----------------------------------------------------------------------

-- 個人番号の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁
create or replace function number_check_digits_my_number_check_digit(body in varchar2) return number is
begin
    return uf_number.my_number_cd(body);
end;
/

create or replace function number_check_digits_is_valid_my_number(input in varchar2) return number is
begin
    return case when uf_number.is_digits(input, 12)
                 and uf_number.my_number_cd(substr(input, 1, 11)) = uf_number.digit(input, 12) then 1 else 0 end;
end;
/

-- 法人番号の検査用数字。body は基礎番号 12 桁。法人番号では先頭の 1 桁になる
create or replace function number_check_digits_corporate_number_check_digit(body in varchar2) return number is
begin
    return uf_number.corporate_cd(body);
end;
/

create or replace function number_check_digits_is_valid_corporate_number(input in varchar2) return number is
begin
    return case when uf_number.is_digits(input, 13)
                 and uf_number.corporate_cd(substr(input, 2)) = uf_number.digit(input, 1) then 1 else 0 end;
end;
/

-- 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ
create or replace function number_check_digits_is_valid_invoice_number(input in varchar2) return number is
begin
    return case when input is not null and length(input) = 14 and substr(input, 1, 1) = 'T'
                 and uf_number.is_digits(substr(input, 2), 13)
                 and uf_number.corporate_cd(substr(input, 3)) = uf_number.digit(input, 2) then 1 else 0 end;
end;
/

-- GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。body は検査用数字を除いた 7・11・12・13 桁
create or replace function number_check_digits_gtin_check_digit(body in varchar2) return number is
begin
    return uf_number.gtin_cd(body);
end;
/

-- GTIN（8・12・13・14 桁）として正しいか
create or replace function number_check_digits_is_valid_gtin(input in varchar2) return number is
    len pls_integer;
begin
    if not uf_number.is_digits(input, -1) then
        return 0;
    end if;
    len := length(input);
    if len not in (8, 12, 13, 14) then
        return 0;
    end if;
    return case when uf_number.gtin_cd(substr(input, 1, len - 1)) = uf_number.digit(input, len) then 1 else 0 end;
end;
/

-- Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
create or replace function number_check_digits_luhn_check_digit(body in varchar2) return number is
begin
    return uf_number.luhn_cd(body);
end;
/

-- Luhn で正しいか（2 桁以上）
create or replace function number_check_digits_is_valid_luhn(input in varchar2) return number is
begin
    if not uf_number.is_digits(input, -1) or length(input) < 2 then
        return 0;
    end if;
    return case when uf_number.luhn_cd(substr(input, 1, length(input) - 1)) = uf_number.digit(input, length(input))
                then 1 else 0 end;
end;
/

-- 入力の正規化: 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。NULL は NULL
create or replace function number_check_digits_normalize(input in varchar2) return varchar2 is
begin
    if input is null then return null; end if;
    return uf_number.normalize(input);
end;
/

-- ---- 電話番号・郵便番号 ----------------------------------------------------------------------

-- 電話番号をハイフン区切りにする。
--   受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
--   固定電話（10 桁）は 市外局番-市内局番-加入者番号（総務省「電気通信番号指定状況」による）、
--   携帯・IP（060/070/080/090/050/020 の 11 桁）は 090-1234-5678、0120・0570・0990・0180 は 0120-123-456、0800 は 0800-123-4567。
--   整形できないもの（空文字・NULL を含む）は INVALID
create or replace function number_phone_numbers_format_phone(input in varchar2) return varchar2 is
    r varchar2(100) := uf_number.phone_format_or_null(input);
begin
    if r is null then
        uf_err.err_invalid('HK-NUM-0004', '整形できない番号です: ' || nvl(input, '(null)'));
    end if;
    return r;
end;
/

-- 電話番号として整形できれば 1、できなければ 0
create or replace function number_phone_numbers_is_valid_phone(input in varchar2) return number is
begin
    return case when uf_number.phone_format_or_null(input) is not null then 1 else 0 end;
end;
/

-- 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。7 桁でなければ INVALID
create or replace function number_phone_numbers_format_postal_code(input in varchar2) return varchar2 is
    t varchar2(4000);
begin
    if input is null then
        uf_err.err_invalid('HK-NUM-0005', '整形できない番号です: (null)');
    end if;
    t := ltrim(rtrim(input, ' ' || uf_char.chr_(12288)), ' ' || uf_char.chr_(12288));
    if substr(t, 1, 1) = uf_char.chr_(12306) then      -- 〒
        t := substr(t, 2);
    end if;
    t := uf_number.normalize(t);
    if not uf_number.is_digits(t, 7) then
        uf_err.err_invalid('HK-NUM-0005', '整形できない番号です: ' || input);
    end if;
    return substr(t, 1, 3) || '-' || substr(t, 4);
end;
/

-- ---- 公的コード ----------------------------------------------------------------------------

-- 都道府県コード（JIS X 0401。'01'〜'47'）から都道府県名。不正なら null
create or replace function number_public_codes_prefecture_name(code in varchar2) return varchar2 is
begin
    return uf_number.prefecture_name(code);
end;
/

-- 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。body は第 1〜5 桁
create or replace function number_public_codes_local_government_code_check_digit(body in varchar2) return number is
begin
    return uf_number.lg_cd(body);
end;
/

-- 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
create or replace function number_public_codes_is_valid_local_government_code(code in varchar2) return number is
begin
    if not uf_number.is_digits(code, 6) or uf_number.prefecture_name(substr(code, 1, 2)) is null then
        return 0;
    end if;
    return case when uf_number.lg_cd(substr(code, 1, 5)) = uf_number.digit(code, 6) then 1 else 0 end;
end;
/

-- 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。body は先頭 12 桁（例 'B14821234567'）。
-- 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない
create or replace function number_public_codes_school_code_check_digit(body in varchar2) return number is
begin
    if body is null or length(body) <> 12 or ascii(substr(body, 1, 1)) not between 65 and 72
       or not uf_number.is_digits(substr(body, 2), 11) then
        uf_err.err_invalid('HK-NUM-0003', '学校コードの先頭 12 桁が不正です: ' || nvl(body, '(null)'));
    end if;
    return uf_number.school_cd(body, true);
end;
/

-- 学校コード（13 桁）として正しいか。
-- lenient が 1 なら「積の桁を足さない計算」の検査数字も正しいとする
-- （文部科学省の一覧には、この計算で付けられたとみられる番号が約 200 件ある）
create or replace function number_public_codes_is_valid_school_code(code in varchar2, lenient in number default 0) return number is
    cd pls_integer;
    c  varchar2(4);
begin
    if code is null or length(code) <> 13 or not uf_number.school_body_ok(substr(code, 1, 12)) then
        return 0;
    end if;
    c := substr(code, 13, 1);
    if ascii(c) not between 48 and 57 then
        return 0;
    end if;
    cd := ascii(c) - 48;
    return case when cd = uf_number.school_cd(code, true)
                  or (nvl(lenient, 0) <> 0 and cd = uf_number.school_cd(code, false)) then 1 else 0 end;
end;
/

-- 保険者番号の検証番号（末尾から 2・1 を交互に掛け、積の桁を足す）。body は検証番号を除いた 7 桁（国民健康保険は 5 桁）
create or replace function number_public_codes_insurer_number_check_digit(body in varchar2) return number is
begin
    return uf_number.insurer_cd(body);
end;
/

-- 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
create or replace function number_public_codes_is_valid_insurer_number(code in varchar2) return number is
begin
    if not uf_number.is_digits(code, 8) and not uf_number.is_digits(code, 6) then
        return 0;
    end if;
    return case when uf_number.insurer_cd(substr(code, 1, length(code) - 1)) = uf_number.digit(code, length(code))
                then 1 else 0 end;
end;
/
