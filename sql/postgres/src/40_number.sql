-- JP Hikari Kit SQL 版: 番号モジュール（検査用数字・電話番号・郵便番号・公的コード）
-- 手本は Java 版 com.mileagetechno.hikarikit.number。
-- is_valid_* は形式の検査だけ（実在するかは分からない）。桁数違い・数字以外・NULL は false。
-- *_check_digit は検査用数字を除いた部分から検査用数字（0〜9）を計算し、不正な入力は INVALID。

-- ---- 内部 -----------------------------------------------------------------------

-- 半角数字だけで、len 桁（len<0 なら 1 桁以上）
create or replace function hikarikit._is_digits(s text, len int) returns boolean
language sql immutable as $$
    select s is not null and s <> '' and (len < 0 or char_length(s) = len) and s ~ '^[0-9]+$'
$$;

create or replace function hikarikit._require_digits(s text, len int, what text) returns void
language plpgsql immutable as $$
begin
    if not hikarikit._is_digits(s, len) then
        raise exception 'INVALID: [HK-NUM-0001] %は半角数字%で指定してください: %', what,
            case when len >= 0 then len || ' 桁' else '' end, coalesce(s, '(null)') using errcode = 'UF002';
    end if;
end
$$;

-- ---- 検査用数字 -----------------------------------------------------------------------

-- 個人番号の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁
create or replace function hikarikit.number_check_digits_my_number_check_digit(body text) returns int
language plpgsql immutable as $$
declare
    sum_ int := 0;
    q int;
    r int;
begin
    perform hikarikit._require_digits(body, 11, '個人番号の先頭 11 桁');
    for n in 1 .. 11 loop
        q := case when n <= 6 then n + 1 else n - 5 end;
        sum_ := sum_ + (ascii(substr(body, 12 - n, 1)) - 48) * q;
    end loop;
    r := sum_ % 11;
    return case when r <= 1 then 0 else 11 - r end;
end
$$;

create or replace function hikarikit.number_check_digits_is_valid_my_number(input text) returns boolean
language plpgsql immutable as $$
begin
    return hikarikit._is_digits(input, 12)
        and hikarikit.number_check_digits_my_number_check_digit(left(input, 11)) = ascii(substr(input, 12, 1)) - 48;
end
$$;

-- 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。body は基礎番号 12 桁。法人番号では先頭の 1 桁になる
create or replace function hikarikit.number_check_digits_corporate_number_check_digit(body text) returns int
language plpgsql immutable as $$
declare
    sum_ int := 0;
begin
    perform hikarikit._require_digits(body, 12, '法人番号の基礎番号 12 桁');
    for n in 1 .. 12 loop
        sum_ := sum_ + (ascii(substr(body, 13 - n, 1)) - 48) * case when n % 2 = 1 then 1 else 2 end;
    end loop;
    return 9 - sum_ % 9;
end
$$;

create or replace function hikarikit.number_check_digits_is_valid_corporate_number(input text) returns boolean
language plpgsql immutable as $$
begin
    return hikarikit._is_digits(input, 13)
        and hikarikit.number_check_digits_corporate_number_check_digit(substr(input, 2)) = ascii(substr(input, 1, 1)) - 48;
end
$$;

-- 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ
create or replace function hikarikit.number_check_digits_is_valid_invoice_number(input text) returns boolean
language plpgsql immutable as $$
begin
    return input is not null and char_length(input) = 14 and left(input, 1) = 'T'
        and hikarikit.number_check_digits_is_valid_corporate_number(substr(input, 2));
end
$$;

-- GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。body は検査用数字を除いた 7・11・12・13 桁
create or replace function hikarikit.number_check_digits_gtin_check_digit(body text) returns int
language plpgsql immutable as $$
declare
    len int;
    sum_ int := 0;
begin
    perform hikarikit._require_digits(body, -1, 'GTIN');
    len := char_length(body);
    if len not in (7, 11, 12, 13) then
        raise exception 'INVALID: [HK-NUM-0002] GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）: %', len using errcode = 'UF002';
    end if;
    for n in 1 .. len loop
        sum_ := sum_ + (ascii(substr(body, len - n + 1, 1)) - 48) * case when n % 2 = 1 then 3 else 1 end;
    end loop;
    return (10 - sum_ % 10) % 10;
end
$$;

-- GTIN（8・12・13・14 桁）として正しいか
create or replace function hikarikit.number_check_digits_is_valid_gtin(input text) returns boolean
language plpgsql immutable as $$
declare
    len int;
begin
    if not hikarikit._is_digits(input, -1) then
        return false;
    end if;
    len := char_length(input);
    if len not in (8, 12, 13, 14) then
        return false;
    end if;
    return hikarikit.number_check_digits_gtin_check_digit(left(input, len - 1)) = ascii(substr(input, len, 1)) - 48;
end
$$;

-- Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
create or replace function hikarikit.number_check_digits_luhn_check_digit(body text) returns int
language plpgsql immutable as $$
declare
    len int;
    sum_ int := 0;
    x int;
begin
    perform hikarikit._require_digits(body, -1, 'Luhn');
    len := char_length(body);
    for n in 1 .. len loop
        x := ascii(substr(body, len - n + 1, 1)) - 48;
        if n % 2 = 1 then
            x := x * 2;
            if x > 9 then
                x := x - 9;
            end if;
        end if;
        sum_ := sum_ + x;
    end loop;
    return (10 - sum_ % 10) % 10;
end
$$;

-- Luhn で正しいか（2 桁以上）
create or replace function hikarikit.number_check_digits_is_valid_luhn(input text) returns boolean
language plpgsql immutable as $$
begin
    if not hikarikit._is_digits(input, -1) or char_length(input) < 2 then
        return false;
    end if;
    return hikarikit.number_check_digits_luhn_check_digit(left(input, char_length(input) - 1))
         = ascii(substr(input, char_length(input), 1)) - 48;
end
$$;

-- 入力の正規化: 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。NULL は NULL
create or replace function hikarikit.number_check_digits_normalize(input text) returns text
language plpgsql immutable strict as $$
declare
    out_ text := '';
    ch text;
    c int;
begin
    for i in 1 .. char_length(input) loop
        ch := substr(input, i, 1);
        c := ascii(ch);
        -- 半角空白・全角空白・- ‐ − ー － ―
        if c in (32, 12288, 45, 8208, 8722, 12540, 65293, 8213) then
            continue;
        end if;
        if (c between 65296 and 65305) or (c between 65313 and 65338) or (c between 65345 and 65370) then
            ch := chr(c - 65248);
        end if;
        out_ := out_ || ch;
    end loop;
    return out_;
end
$$;

-- ---- 電話番号・郵便番号 ----------------------------------------------------------------------

-- 数字だけにする（+81 は 0 に）。使えない文字があれば null（内部）
create or replace function hikarikit._phone_digits(input text) returns text
language plpgsql immutable as $$
declare
    d text := '';
    ch text;
    c int;
begin
    if input is null then
        return null;
    end if;
    for i in 1 .. char_length(input) loop
        ch := substr(input, i, 1);
        c := ascii(ch);
        if c between 65296 and 65305 then
            ch := chr(c - 65248);
        elsif c = 65291 then      -- ＋
            ch := '+';
        end if;
        c := ascii(ch);
        if (c between 48 and 57) or c = 43 then
            d := d || ch;
        elsif c not in (32, 12288, 45, 8208, 8722, 12540, 65293, 8213, 40, 41, 65288, 65289, 46) then
            return null;
        end if;
    end loop;
    if left(d, 3) = '+81' then
        d := '0' || substr(d, 4);
    end if;
    if strpos(d, '+') > 0 then
        return null;
    end if;
    return d;
end
$$;

-- 電話番号をハイフン区切りにして返す。整形できなければ null（内部）
create or replace function hikarikit._phone_format_or_null(input text) returns text
language plpgsql stable as $$
declare
    d text := hikarikit._phone_digits(input);
    n int;
    p text;
    len int;
begin
    if d is null or left(d, 1) <> '0' then
        return null;
    end if;
    n := char_length(d);
    if n = 11 and left(d, 4) = '0800' then
        return substr(d, 1, 4) || '-' || substr(d, 5, 3) || '-' || substr(d, 8);
    end if;
    if n = 11 then
        p := left(d, 3);
        if p in ('070', '080', '090', '060', '050', '020') then
            return p || '-' || substr(d, 4, 4) || '-' || substr(d, 8);
        end if;
    end if;
    if n = 10 then
        p := left(d, 4);
        if p in ('0120', '0570', '0990', '0180') then
            return p || '-' || substr(d, 5, 3) || '-' || substr(d, 8);
        end if;
        if substr(d, 2, 1) <> '0' then
            for k in reverse 6 .. 2 loop
                select area_length into len from hikarikit.phone_area_rule where prefix = left(d, k);
                if found then
                    return left(d, len) || '-' || substr(d, len + 1, 6 - len) || '-' || substr(d, 7);
                end if;
            end loop;
        end if;
    end if;
    return null;
end
$$;

-- 電話番号をハイフン区切りにする。
--   受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
--   固定電話（10 桁）は 市外局番-市内局番-加入者番号（総務省「電気通信番号指定状況」による）、
--   携帯・IP（060/070/080/090/050/020 の 11 桁）は 090-1234-5678、0120・0570・0990・0180 は 0120-123-456、0800 は 0800-123-4567。
--   整形できないものは INVALID
create or replace function hikarikit.number_phone_numbers_format_phone(input text) returns text
language plpgsql stable as $$
declare
    r text := hikarikit._phone_format_or_null(input);
begin
    if r is null then
        raise exception 'INVALID: [HK-NUM-0004] 整形できない番号です: %', coalesce(input, '(null)') using errcode = 'UF002';
    end if;
    return r;
end
$$;

-- 電話番号として整形できれば true
create or replace function hikarikit.number_phone_numbers_is_valid_phone(input text) returns boolean
language sql stable as $$
    select hikarikit._phone_format_or_null(input) is not null
$$;

-- 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。7 桁でなければ INVALID
create or replace function hikarikit.number_phone_numbers_format_postal_code(input text) returns text
language plpgsql immutable as $$
declare
    t text;
begin
    if input is null then
        raise exception 'INVALID: [HK-NUM-0005] 整形できない番号です: (null)' using errcode = 'UF002';
    end if;
    t := btrim(input, ' ' || chr(12288));
    if left(t, 1) = chr(12306) then      -- 〒
        t := substr(t, 2);
    end if;
    t := hikarikit.number_check_digits_normalize(t);
    if char_length(t) <> 7 or t !~ '^[0-9]{7}$' then
        raise exception 'INVALID: [HK-NUM-0005] 整形できない番号です: %', input using errcode = 'UF002';
    end if;
    return left(t, 3) || '-' || substr(t, 4);
end
$$;

-- ---- 公的コード ----------------------------------------------------------------------------

-- 都道府県コード（JIS X 0401。'01'〜'47'）から都道府県名。不正なら null
create or replace function hikarikit.number_public_codes_prefecture_name(code text) returns text
language plpgsql immutable as $$
declare
    n int;
begin
    if not hikarikit._is_digits(code, 2) then
        return null;
    end if;
    n := code::int;
    if n < 1 or n > 47 then
        return null;
    end if;
    return (array['北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県', '茨城県', '栃木県', '群馬県',
                  '埼玉県', '千葉県', '東京都', '神奈川県', '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県',
                  '岐阜県', '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県', '奈良県', '和歌山県',
                  '鳥取県', '島根県', '岡山県', '広島県', '山口県', '徳島県', '香川県', '愛媛県', '高知県', '福岡県',
                  '佐賀県', '長崎県', '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県'])[n];
end
$$;

-- 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。body は第 1〜5 桁
create or replace function hikarikit.number_public_codes_local_government_code_check_digit(body text) returns int
language plpgsql immutable as $$
declare
    w int[] := array[6, 5, 4, 3, 2];
    sum_ int := 0;
begin
    if not hikarikit._is_digits(body, 5) then
        raise exception 'INVALID: [HK-NUM-0003] 地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください: %', coalesce(body, '(null)')
            using errcode = 'UF002';
    end if;
    for i in 1 .. 5 loop
        sum_ := sum_ + (ascii(substr(body, i, 1)) - 48) * w[i];
    end loop;
    return (11 - sum_ % 11) % 10;
end
$$;

-- 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
create or replace function hikarikit.number_public_codes_is_valid_local_government_code(code text) returns boolean
language plpgsql immutable as $$
begin
    if not hikarikit._is_digits(code, 6) or hikarikit.number_public_codes_prefecture_name(left(code, 2)) is null then
        return false;
    end if;
    return hikarikit.number_public_codes_local_government_code_check_digit(left(code, 5)) = ascii(substr(code, 6, 1)) - 48;
end
$$;

-- 学校コードの検査数字の計算本体。split=true なら積の桁を足す（文部科学省の資料どおり）
create or replace function hikarikit._school_cd(code text, split boolean) returns int
language plpgsql immutable as $$
declare
    digits text := lpad((ascii(left(code, 1)) - 65 + 1)::text, 2, '0') || substr(code, 2, 11);
    sum_ int := 0;
    p int;
begin
    for i in 0 .. char_length(digits) - 1 loop
        p := (ascii(substr(digits, i + 1, 1)) - 48) * case when i % 2 = 0 then 1 else 2 end;
        sum_ := sum_ + case when split then p / 10 + p % 10 else p end;
    end loop;
    return (10 - sum_ % 10) % 10;
end
$$;

-- 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。body は先頭 12 桁（例 'B14821234567'）。
-- 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない
create or replace function hikarikit.number_public_codes_school_code_check_digit(body text) returns int
language plpgsql immutable as $$
begin
    if body is null or char_length(body) <> 12 or ascii(left(body, 1)) not between 65 and 72
       or not hikarikit._is_digits(substr(body, 2), 11) then
        raise exception 'INVALID: [HK-NUM-0003] 学校コードの先頭 12 桁が不正です: %', coalesce(body, '(null)') using errcode = 'UF002';
    end if;
    return hikarikit._school_cd(body, true);
end
$$;

-- 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）（内部）
create or replace function hikarikit._school_body_ok(b text) returns boolean
language plpgsql immutable as $$
declare
    k int;
begin
    if b is null or char_length(b) <> 12 then
        return false;
    end if;
    k := strpos('A1A2B1C1C2D1D2E1F1F2G1H1H2', left(b, 2));
    if k = 0 or (k - 1) % 2 <> 0 then
        return false;
    end if;
    if hikarikit.number_public_codes_prefecture_name(substr(b, 3, 2)) is null then
        return false;
    end if;
    if substr(b, 5, 1) not in ('1', '2', '3') then
        return false;
    end if;
    return hikarikit._is_digits(substr(b, 6, 7), 7) and substr(b, 6, 1) <> '0';
end
$$;

-- 学校コード（13 桁）として正しいか。
-- lenient が true なら「積の桁を足さない計算」の検査数字も正しいとする
-- （文部科学省の一覧には、この計算で付けられたとみられる番号が約 200 件ある）
create or replace function hikarikit.number_public_codes_is_valid_school_code(code text, lenient boolean default false) returns boolean
language plpgsql immutable as $$
declare
    cd int;
    c text;
begin
    if code is null or char_length(code) <> 13 or not hikarikit._school_body_ok(left(code, 12)) then
        return false;
    end if;
    c := substr(code, 13, 1);
    if ascii(c) not between 48 and 57 then
        return false;
    end if;
    cd := ascii(c) - 48;
    return cd = hikarikit._school_cd(code, true) or (coalesce(lenient, false) and cd = hikarikit._school_cd(code, false));
end
$$;

-- 保険者番号の検証番号（末尾から 2・1 を交互に掛け、積の桁を足す）。body は検証番号を除いた 7 桁（国民健康保険は 5 桁）
create or replace function hikarikit.number_public_codes_insurer_number_check_digit(body text) returns int
language plpgsql immutable as $$
declare
    sum_ int := 0;
    p int;
    len int;
begin
    if not hikarikit._is_digits(body, 7) and not hikarikit._is_digits(body, 5) then
        raise exception 'INVALID: [HK-NUM-0003] 保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください: %', coalesce(body, '(null)')
            using errcode = 'UF002';
    end if;
    len := char_length(body);
    for n in 1 .. len loop
        p := (ascii(substr(body, len - n + 1, 1)) - 48) * case when n % 2 = 1 then 2 else 1 end;
        sum_ := sum_ + p / 10 + p % 10;
    end loop;
    return (10 - sum_ % 10) % 10;
end
$$;

-- 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
create or replace function hikarikit.number_public_codes_is_valid_insurer_number(code text) returns boolean
language plpgsql immutable as $$
begin
    if not hikarikit._is_digits(code, 8) and not hikarikit._is_digits(code, 6) then
        return false;
    end if;
    return hikarikit.number_public_codes_insurer_number_check_digit(left(code, char_length(code) - 1))
         = ascii(substr(code, char_length(code), 1)) - 48;
end
$$;
