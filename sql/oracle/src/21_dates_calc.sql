-- JP Hikari Kit SQL 版（Oracle）: 日付の計算モジュール（dates_calc）
-- 曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。手本は PostgreSQL 版 21_dates_calc.sql（Python 版 hikarikit/dates_calc）。
-- 日付は DATE 型。範囲は 0001-01-01〜9999-12-31（先発グレゴリオ暦。外は RANGE）。列挙の番号の誤りは INVALID。浮動小数点は使わない。
-- Oracle の DATE は 1582-10-15 より前がユリウス暦なので、日付の足し算・曜日は DATE に頼らず、通日（0001-01-01 を 1 とする整数）で計算する。
--   DATE の引数は年・月・日の数字を取り出して読む（グレゴリオ暦に無い日。例 0100-02-29 は INVALID）。
--   1582-10-05〜14 は Oracle の DATE で表せないので、戻り値がその日になるときは RANGE。
-- 一覧（list）は pipelined 表関数（列 ord, value）、表は列つきの pipelined 表関数。
-- 真偽の引数・戻り値は NUMBER（1=真 0=偽）。text の引数の NULL（Oracle では空文字）は空文字として扱う。
-- 引数の省略: 曜日の style=0・include=0・end_mode=0・leap_mode=0・start=0・start_month=4・weekdays=127 など。
-- ほかの日付モジュール（dates_text・dates_calendar・koyomi）は、このファイルの uf_dc・型だけを使う。

-- ---- 型 ---------------------------------------------------------------------

create or replace type dc_int_row as object (ord number, value number);
/
create or replace type dc_int_list as table of dc_int_row;
/
create or replace type dc_str_row as object (ord number, value varchar2(4000 char));
/
create or replace type dc_str_list as table of dc_str_row;
/
create or replace type dc_date_row as object (ord number, value date);
/
create or replace type dc_date_list as table of dc_date_row;
/
create or replace type dc_eras_row as object (ord number, era varchar2(20 char), abbr varchar2(10 char), first_day date, last_day date);
/
create or replace type dc_eras_list as table of dc_eras_row;
/

-- ---- 内部 ---------------------------------------------------------------

create or replace package uf_dc as
    -- エラー（誤りの場所つきは e_invalid_at。場所が null なら付けない）
    -- 先頭の引数は理由ごとの番号（'HK-DATE-0002' など）
    procedure e_range(p_code varchar2, p_msg varchar2 default '日付が範囲外です');
    procedure e_invalid(p_code varchar2, p_msg varchar2 default '不正な値です');
    procedure e_parse(p_code varchar2, p_msg varchar2 default '読み取れません');
    procedure e_invalid_at(p_code varchar2, p_loc varchar2 default null, p_msg varchar2 default 'カレンダーの定義が不正です');
    -- 切り下げの商と、割る数と同じ符号の余り
    function fdiv(a number, b number) return number;
    function fmod(a number, b number) return number;
    function is_leap(y number) return boolean;
    function dim(y number, m number) return number;
    -- 年月日 → 通日（0001-01-01 が 1。年は 1 以上なら 9999 を超えてもよい）
    function to_ord(y number, m number, d number) return number;
    procedure from_ord(n number, y out number, m out number, d out number);
    -- DATE → 通日（範囲外は RANGE・グレゴリオ暦に無い日は INVALID）。y・m・d も返す
    function ymd(p_d date, y out number, m out number, d out number) return number;
    function ordn(p_d date) return number;
    -- 通日 → DATE（範囲外・1582-10-05〜14 は RANGE）
    function dt(n number) return date;
    function mk(y number, m number, d number) return date;
    function iso(n number) return number;
    procedure need_year(y number);
    procedure need_month(m number);
    procedure need_start(sm number);
    function parse_ym(s varchar2) return number;
    function fmt_ym(y number, m number) return varchar2;
    function ym_add(y number, m number, k number) return number;
    function add_months_n(n number, k number, p_mode number) return number;
    function diff_months_n(a number, b number) return number;
    function week_offset(n number, p_start number) return number;
    function era_idx(n number) return number;
    function era_start_year(e number) return number;
    function era_name(e number) return varchar2;
    -- 元号の番号つきの和暦（rule は 0 法律どおり・1 年度で切り替え）
    -- 半角数字 w けたの文字を確かめ、元号の番号 g と年 yy にする。けた・文字の誤りは PARSE、番号・年の誤りは INVALID
    procedure code_split(p_text varchar2, w number, g out number, yy out number);
    procedure need_era_rule(p_rule number);
    function era_start_n(e number) return number;
    -- 元号 g の年 yy がルールで何年か。その元号に無い年は INVALID、1873〜2099 年の外は RANGE
    function code_year(g number, yy number, p_rule number) return number;
    -- 通日 n の元号の番号（rule が 1 なら年度の初日の元号）。1873-01-01〜2099-12-31 の外は RANGE
    function era_idx_rule(n number, p_rule number) return number;
    function pick(p_list varchar2, p_i number) return varchar2;
end uf_dc;
/
create or replace package body uf_dc as

    procedure e_range(p_code varchar2, p_msg varchar2 default '日付が範囲外です') is
    begin
        uf_err.err_range(p_code, p_msg);
    end;

    procedure e_invalid(p_code varchar2, p_msg varchar2 default '不正な値です') is
    begin
        uf_err.err_invalid(p_code, p_msg);
    end;

    procedure e_parse(p_code varchar2, p_msg varchar2 default '読み取れません') is
    begin
        uf_err.err_parse(p_code, p_msg);
    end;

    procedure e_invalid_at(p_code varchar2, p_loc varchar2 default null, p_msg varchar2 default 'カレンダーの定義が不正です') is
    begin
        if p_loc is null then
            raise_application_error(-20002, 'INVALID: [' || p_code || '] ' || p_msg);
        end if;
        raise_application_error(-20002, 'INVALID@' || p_loc || ': [' || p_code || '] ' || p_msg);
    end;

    function fdiv(a number, b number) return number is
    begin
        return floor(a / b);
    end;

    function fmod(a number, b number) return number is
    begin
        return a - b * floor(a / b);
    end;

    function is_leap(y number) return boolean is
    begin
        return (mod(y, 4) = 0 and mod(y, 100) <> 0) or mod(y, 400) = 0;
    end;

    function dim(y number, m number) return number is
    begin
        return case m
            when 2 then case when is_leap(y) then 29 else 28 end
            when 4 then 30 when 6 then 30 when 9 then 30 when 11 then 30
            else 31 end;
    end;

    function to_ord(y number, m number, d number) return number is
        yy  number := y - 1;
        cum number;
    begin
        cum := case m when 1 then 0 when 2 then 31 when 3 then 59 when 4 then 90 when 5 then 120 when 6 then 151
                      when 7 then 181 when 8 then 212 when 9 then 243 when 10 then 273 when 11 then 304 else 334 end;
        return yy * 365 + floor(yy / 4) - floor(yy / 100) + floor(yy / 400) + cum
               + case when m > 2 and is_leap(y) then 1 else 0 end + d;
    end;

    procedure from_ord(n number, y out number, m out number, d out number) is
        n0 number := n - 1;
        n400 number;
        n100 number;
        n4 number;
        n1 number;
        r number;
        dm number;
    begin
        n400 := floor(n0 / 146097);
        r := n0 - n400 * 146097;
        n100 := least(floor(r / 36524), 3);
        r := r - n100 * 36524;
        n4 := floor(r / 1461);
        r := r - n4 * 1461;
        n1 := least(floor(r / 365), 3);
        r := r - n1 * 365;
        y := n400 * 400 + n100 * 100 + n4 * 4 + n1 + 1;
        m := 1;
        loop
            dm := dim(y, m);
            exit when r < dm or m = 12;
            r := r - dm;
            m := m + 1;
        end loop;
        d := r + 1;
    end;

    function ymd(p_d date, y out number, m out number, d out number) return number is
    begin
        y := extract(year from p_d);
        m := extract(month from p_d);
        d := extract(day from p_d);
        if y < 1 or y > 9999 then
            e_range('HK-DATE-0002');
        end if;
        if d > dim(y, m) then
            e_invalid('HK-COM-0002', 'グレゴリオ暦に存在しない日付です');
        end if;
        return to_ord(y, m, d);
    end;

    function ordn(p_d date) return number is
        y number;
        m number;
        d number;
    begin
        return ymd(p_d, y, m, d);
    end;

    function mk(y number, m number, d number) return date is
    begin
        if y = 1582 and m = 10 and d between 5 and 14 then
            e_range('HK-DATE-0002', 'Oracle の DATE では 1582-10-05〜14 を表せません');
        end if;
        return to_date(to_char(y, 'FM0000') || to_char(m, 'FM00') || to_char(d, 'FM00'), 'YYYYMMDD');
    end;

    function dt(n number) return date is
        y number;
        m number;
        d number;
    begin
        if n < 1 or n > 3652059 then
            e_range('HK-DATE-0002');
        end if;
        from_ord(n, y, m, d);
        return mk(y, m, d);
    end;

    -- ISO の曜日（月=1 … 日=7）
    function iso(n number) return number is
    begin
        return fmod(n - 1, 7) + 1;
    end;

    procedure need_year(y number) is
    begin
        if y < 1 or y > 9999 then
            e_range('HK-DATE-0011', '年は 1〜9999 です');
        end if;
    end;

    procedure need_month(m number) is
    begin
        if m < 1 or m > 12 then
            e_invalid('HK-CALC-0003', '月は 1〜12 です');
        end if;
    end;

    procedure need_start(sm number) is
    begin
        if sm < 1 or sm > 12 then
            e_invalid('HK-CALC-0004', '年度の始まりの月は 1〜12 です');
        end if;
    end;

    -- 年月（YYYY-MM）を読む。戻りは 年*100+月。形の誤り・月の誤りは INVALID、0000 年は RANGE
    function parse_ym(s varchar2) return number is
        y number;
        m number;
    begin
        if s is null or not regexp_like(s, '^[0-9]{4}-[0-9]{2}$') then
            e_invalid('HK-CALC-0002', 'YYYY-MM の形ではありません');
        end if;
        y := to_number(substr(s, 1, 4));
        m := to_number(substr(s, 6, 2));
        if m < 1 or m > 12 then
            e_invalid('HK-CALC-0003', '月は 1〜12 です');
        end if;
        if y < 1 then
            e_range('HK-DATE-0002');
        end if;
        return y * 100 + m;
    end;

    function fmt_ym(y number, m number) return varchar2 is
    begin
        return lpad(to_char(y), 4, '0') || '-' || lpad(to_char(m), 2, '0');
    end;

    -- 年月に k か月を足す。戻りは 年*100+月（年が 1〜9999 の外なら RANGE）
    function ym_add(y number, m number, k number) return number is
        t  number := y * 12 + (m - 1) + k;
        y2 number := fdiv(t, 12);
    begin
        if y2 < 1 or y2 > 9999 then
            e_range('HK-DATE-0002');
        end if;
        return y2 * 100 + fmod(t, 12) + 1;
    end;

    -- 月を足す（end_mode: 0 丸める・1 あふれる・2 月末を保つ）。通日 → 通日
    function add_months_n(n number, k number, p_mode number) return number is
        y number; m number; dd number;
        ym number; y2 number; m2 number; dm number;
    begin
        from_ord(n, y, m, dd);
        if p_mode not in (0, 1, 2) then
            e_invalid('HK-COM-0001', '月末の扱いは 0・1・2 です');
        end if;
        ym := ym_add(y, m, k);
        y2 := trunc(ym / 100);
        m2 := mod(ym, 100);
        dm := dim(y2, m2);
        if p_mode = 1 and dd > dm then
            return to_ord(y2, m2, dm) + (dd - dm);
        end if;
        if p_mode = 2 and dd = dim(y, m) then
            return to_ord(y2, m2, dm);
        end if;
        return to_ord(y2, m2, least(dd, dm));
    end;

    -- 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）
    function diff_months_n(a number, b number) return number is
        ya number; ma number; da number;
        yb number; mb number; db number;
        m0 number;
    begin
        if b < a then
            return -diff_months_n(b, a);
        end if;
        from_ord(a, ya, ma, da);
        from_ord(b, yb, mb, db);
        m0 := (yb * 12 + mb) - (ya * 12 + ma);
        if add_months_n(a, m0, 0) <= b then
            return m0;
        end if;
        return m0 - 1;
    end;

    -- 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
    function week_offset(n number, p_start number) return number is
    begin
        if p_start = 0 then
            return iso(n) - 1;
        end if;
        if p_start = 1 then
            return mod(iso(n), 7);
        end if;
        e_invalid('HK-COM-0001', '週の始まりは 0（月曜）か 1（日曜）です');
        return 0;
    end;

    -- 元号の番号（1 明治 … 5 令和）。1873-01-01〜2099-12-31 の外は RANGE
    function era_idx(n number) return number is
    begin
        if n < to_ord(1873, 1, 1) or n > to_ord(2099, 12, 31) then
            e_range('HK-DATE-0003', '和暦は 1873-01-01〜2099-12-31 だけです');
        end if;
        return case when n >= to_ord(2019, 5, 1) then 5 when n >= to_ord(1989, 1, 8) then 4
                    when n >= to_ord(1926, 12, 25) then 3 when n >= to_ord(1912, 7, 30) then 2 else 1 end;
    end;

    function era_start_year(e number) return number is
    begin
        return case e when 1 then 1868 when 2 then 1912 when 3 then 1926 when 4 then 1989 else 2019 end;
    end;

    function era_name(e number) return varchar2 is
    begin
        return substr('明治大正昭和平成令和', (e - 1) * 2 + 1, 2);
    end;

    procedure code_split(p_text varchar2, w number, g out number, yy out number) is
    begin
        if nvl(length(p_text), 0) <> w or regexp_like(p_text, '[^0-9]') then
            e_parse('HK-CALC-0013', '半角数字で決まったけた数で書いてください');
        end if;
        g := to_number(substr(p_text, 1, 1));
        yy := to_number(substr(p_text, 2, 2));
        if g < 1 or g > 5 or yy < 1 then
            e_invalid('HK-CALC-0014', '元号の番号（1〜5）か年が不正です');
        end if;
    end;

    procedure need_era_rule(p_rule number) is
    begin
        if p_rule not in (0, 1) then
            e_invalid('HK-COM-0001', 'rule は 0（法律どおり）か 1（年度で切り替え）です');
        end if;
    end;

    -- 元号 e の初日の通日
    function era_start_n(e number) return number is
    begin
        return case e when 1 then to_ord(1868, 1, 25) when 2 then to_ord(1912, 7, 30) when 3 then to_ord(1926, 12, 25)
                      when 4 then to_ord(1989, 1, 8) else to_ord(2019, 5, 1) end;
    end;

    -- 通日 n 以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）
    function fiscal_first_year(n number) return number is
        y number; m number; d number;
    begin
        from_ord(n, y, m, d);
        return case when m * 100 + d <= 401 then y else y + 1 end;
    end;

    function code_year(g number, yy number, p_rule number) return number is
        first_y number;
        last_y  number;
        gy      number;
    begin
        if p_rule = 0 then
            first_y := era_start_year(g);
            if g < 5 then last_y := era_start_year(g + 1); end if;
        else
            first_y := fiscal_first_year(era_start_n(g));
            if g < 5 then last_y := fiscal_first_year(era_start_n(g + 1)); end if;
        end if;
        gy := era_start_year(g) + yy - 1;
        if gy < first_y or (last_y is not null and gy > last_y) then
            e_invalid('HK-CALC-0012', 'その元号にない年です');
        end if;
        if gy < 1873 or gy > 2099 then
            e_range('HK-DATE-0003', '和暦は 1873〜2099 年だけです');
        end if;
        return gy;
    end;

    function era_idx_rule(n number, p_rule number) return number is
        y number; m number; d number; k number; i number;
    begin
        i := era_idx(n);
        k := n;
        if p_rule = 1 then
            from_ord(n, y, m, d);
            if m < 4 then y := y - 1; end if;
            k := to_ord(y, 4, 1);
        end if;
        for j in reverse 2 .. 5 loop
            if k >= era_start_n(j) then return j; end if;
        end loop;
        return 1;
    end;

    -- '|' 区切りの一覧の p_i 番目（1 始まり）
    function pick(p_list varchar2, p_i number) return varchar2 is
    begin
        return regexp_substr(p_list, '[^|]+', 1, p_i);
    end;

end uf_dc;
/

-- ---- 曜日 ---------------------------------------------------------------

-- 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土
create or replace function dates_calc_weekday(d in date, style in number default 0) return number is
    w number;
begin
    if d is null or style is null then return null; end if;
    w := uf_dc.iso(uf_dc.ordn(d));
    if style = 0 then return w; end if;
    if style = 1 then return mod(w, 7); end if;
    uf_dc.e_invalid('HK-COM-0001', 'style は 0 か 1 です');
    return 0;
end;
/

-- 曜日の名前。style 0 月・1 月曜日・2 Mon・3 Monday
create or replace function dates_calc_weekday_name(d in date, style in number default 0) return varchar2 is
    w number;
begin
    if d is null or style is null then return null; end if;
    w := uf_dc.iso(uf_dc.ordn(d));
    if style = 0 then return substr('月火水木金土日', w, 1); end if;
    if style = 1 then return substr('月火水木金土日', w, 1) || '曜日'; end if;
    if style = 2 then return uf_dc.pick('Mon|Tue|Wed|Thu|Fri|Sat|Sun', w); end if;
    if style = 3 then return uf_dc.pick('Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday', w); end if;
    uf_dc.e_invalid('HK-COM-0001', 'style は 0〜3 です');
    return null;
end;
/

create or replace function dates_calc_is_weekend(d in date) return number is
begin
    if d is null then return null; end if;
    return case when uf_dc.iso(uf_dc.ordn(d)) >= 6 then 1 else 0 end;
end;
/

-- その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める
create or replace function dates_calc_next_weekday(d in date, weekday in number, include in number default 0) return date is
    n     number;
    delta number;
begin
    if d is null or weekday is null or include is null then return null; end if;
    n := uf_dc.ordn(d);
    if weekday < 1 or weekday > 7 then uf_dc.e_invalid('HK-COM-0001', '曜日は 1〜7 です'); end if;
    delta := uf_dc.fmod(weekday - uf_dc.iso(n), 7);
    if delta = 0 and include = 0 then delta := 7; end if;
    return uf_dc.dt(n + delta);
end;
/

create or replace function dates_calc_prev_weekday(d in date, weekday in number, include in number default 0) return date is
    n     number;
    delta number;
begin
    if d is null or weekday is null or include is null then return null; end if;
    n := uf_dc.ordn(d);
    if weekday < 1 or weekday > 7 then uf_dc.e_invalid('HK-COM-0001', '曜日は 1〜7 です'); end if;
    delta := uf_dc.fmod(uf_dc.iso(n) - weekday, 7);
    if delta = 0 and include = 0 then delta := 7; end if;
    return uf_dc.dt(n - delta);
end;
/

-- 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID
create or replace function dates_calc_nth_weekday(p_year in number, p_month in number, n in number, weekday in number) return date is
    f   number;
    dm  number;
    day number;
begin
    if p_year is null or p_month is null or n is null or weekday is null then return null; end if;
    uf_dc.need_month(p_month);
    if weekday < 1 or weekday > 7 or n = 0 or n > 5 or n < -5 then
        uf_dc.e_invalid('HK-CALC-0005', 'n か曜日が範囲外です');
    end if;
    uf_dc.need_year(p_year);
    f := uf_dc.to_ord(p_year, p_month, 1);
    dm := uf_dc.dim(p_year, p_month);
    if n > 0 then
        day := 1 + uf_dc.fmod(weekday - uf_dc.iso(f), 7) + 7 * (n - 1);
    else
        day := dm - uf_dc.fmod(uf_dc.iso(f + dm - 1) - weekday, 7) - 7 * (-n - 1);
    end if;
    if day < 1 or day > dm then
        uf_dc.e_invalid('HK-CALC-0006', 'その月に該当の日がありません');
    end if;
    return uf_dc.dt(f + day - 1);
end;
/

-- ---- 足し引き -------------------------------------------------------------

create or replace function dates_calc_add_days(d in date, n in number) return date is
begin
    if d is null or n is null then return null; end if;
    return uf_dc.dt(uf_dc.ordn(d) + n);
end;
/

create or replace function dates_calc_add_weeks(d in date, n in number) return date is
begin
    if d is null or n is null then return null; end if;
    return uf_dc.dt(uf_dc.ordn(d) + 7 * n);
end;
/

create or replace function dates_calc_add_months(d in date, n in number, end_mode in number default 0) return date is
begin
    if d is null or n is null or end_mode is null then return null; end if;
    return uf_dc.dt(uf_dc.add_months_n(uf_dc.ordn(d), n, end_mode));
end;
/

-- 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う
create or replace function dates_calc_add_years(d in date, n in number, leap_mode in number default 0) return date is
    y  number; m number; dd number;
    y2 number;
    x  number;
begin
    if d is null or n is null or leap_mode is null then return null; end if;
    x := uf_dc.ymd(d, y, m, dd);
    if leap_mode not in (0, 1) then uf_dc.e_invalid('HK-COM-0001', 'leap_mode は 0 か 1 です'); end if;
    y2 := y + n;
    uf_dc.need_year(y2);
    if m = 2 and dd = 29 and not uf_dc.is_leap(y2) then
        if leap_mode = 0 then return uf_dc.mk(y2, 2, 28); end if;
        return uf_dc.mk(y2, 3, 1);
    end if;
    return uf_dc.mk(y2, m, dd);
end;
/

create or replace function dates_calc_add_ymd(d in date, years in number, months in number, days in number,
                                              end_mode in number default 0) return date is
    r number;
begin
    if d is null or years is null or months is null or days is null or end_mode is null then return null; end if;
    r := uf_dc.add_months_n(uf_dc.ordn(d), years * 12 + months, end_mode);
    return uf_dc.dt(r + days);
end;
/

-- ---- 差 -----------------------------------------------------------------

create or replace function dates_calc_diff_days(p_from in date, p_to in date) return number is
begin
    if p_from is null or p_to is null then return null; end if;
    return uf_dc.ordn(p_to) - uf_dc.ordn(p_from);
end;
/

-- 0 の方へ切り捨てる
create or replace function dates_calc_diff_weeks(p_from in date, p_to in date) return number is
begin
    if p_from is null or p_to is null then return null; end if;
    return trunc((uf_dc.ordn(p_to) - uf_dc.ordn(p_from)) / 7);
end;
/

create or replace function dates_calc_diff_months(p_from in date, p_to in date) return number is
begin
    if p_from is null or p_to is null then return null; end if;
    return uf_dc.diff_months_n(uf_dc.ordn(p_from), uf_dc.ordn(p_to));
end;
/

create or replace function dates_calc_diff_years(p_from in date, p_to in date) return number is
begin
    if p_from is null or p_to is null then return null; end if;
    return trunc(uf_dc.diff_months_n(uf_dc.ordn(p_from), uf_dc.ordn(p_to)) / 12);
end;
/

-- [年, 月, 日]。to が from より前なら INVALID
create or replace function dates_calc_diff_ymd(p_from in date, p_to in date) return dc_int_list pipelined is
    a number;
    b number;
    m number;
    base number;
begin
    if p_from is null or p_to is null then return; end if;
    a := uf_dc.ordn(p_from);
    b := uf_dc.ordn(p_to);
    if b < a then uf_dc.e_invalid('HK-CALC-0007', '終了日が開始日より前です'); end if;
    m := uf_dc.diff_months_n(a, b);
    base := uf_dc.add_months_n(a, m, 0);
    pipe row (dc_int_row(1, trunc(m / 12)));
    pipe row (dc_int_row(2, mod(m, 12)));
    pipe row (dc_int_row(3, b - base));
    return;
end;
/

-- ---- 月・年 ---------------------------------------------------------------

create or replace function dates_calc_first_of_month(d in date) return date is
    y number; m number; dd number; n number;
begin
    if d is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    return uf_dc.dt(n - dd + 1);
end;
/

create or replace function dates_calc_end_of_month(d in date) return date is
    y number; m number; dd number; n number;
begin
    if d is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    return uf_dc.dt(n - dd + uf_dc.dim(y, m));
end;
/

create or replace function dates_calc_days_in_month(p_year in number, p_month in number) return number is
begin
    if p_year is null or p_month is null then return null; end if;
    uf_dc.need_month(p_month);
    uf_dc.need_year(p_year);
    return uf_dc.dim(p_year, p_month);
end;
/

create or replace function dates_calc_is_leap_year(p_year in number) return number is
begin
    if p_year is null then return null; end if;
    uf_dc.need_year(p_year);
    return case when uf_dc.is_leap(p_year) then 1 else 0 end;
end;
/

create or replace function dates_calc_day_of_year(d in date) return number is
    y number; m number; dd number; n number;
begin
    if d is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    return n - uf_dc.to_ord(y, 1, 1) + 1;
end;
/

create or replace function dates_calc_add_year_month(ym in varchar2, n in number) return varchar2 is
    p number;
    r number;
begin
    if n is null then return null; end if;
    p := uf_dc.parse_ym(ym);
    r := uf_dc.ym_add(trunc(p / 100), mod(p, 100), n);
    return uf_dc.fmt_ym(trunc(r / 100), mod(r, 100));
end;
/

create or replace function dates_calc_diff_year_month(from_ym in varchar2, to_ym in varchar2) return number is
    f number := uf_dc.parse_ym(from_ym);
    t number := uf_dc.parse_ym(to_ym);
begin
    return (trunc(t / 100) * 12 + mod(t, 100)) - (trunc(f / 100) * 12 + mod(f, 100));
end;
/

-- 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE
create or replace function dates_calc_list_year_months(from_ym in varchar2, to_ym in varchar2) return dc_str_list pipelined is
    f   number := uf_dc.parse_ym(from_ym);
    t   number := uf_dc.parse_ym(to_ym);
    cnt number := (trunc(t / 100) * 12 + mod(t, 100)) - (trunc(f / 100) * 12 + mod(f, 100)) + 1;
    r   number;
begin
    if cnt <= 0 then return; end if;
    if cnt > 3700 then uf_dc.e_range('HK-CALC-0009', '一覧が 3,700 個を超えます'); end if;
    for i in 0 .. cnt - 1 loop
        r := uf_dc.ym_add(trunc(f / 100), mod(f, 100), i);
        pipe row (dc_str_row(i + 1, uf_dc.fmt_ym(trunc(r / 100), mod(r, 100))));
    end loop;
    return;
end;
/

-- ---- 週 -----------------------------------------------------------------

create or replace function dates_calc_week_start(d in date, p_start in number default 0) return date is
    n number;
begin
    if d is null or p_start is null then return null; end if;
    n := uf_dc.ordn(d);
    return uf_dc.dt(n - uf_dc.week_offset(n, p_start));
end;
/

create or replace function dates_calc_week_end(d in date, p_start in number default 0) return date is
    n number;
begin
    if d is null or p_start is null then return null; end if;
    n := uf_dc.ordn(d);
    return uf_dc.dt(n - uf_dc.week_offset(n, p_start) + 6);
end;
/

create or replace function dates_calc_iso_week(d in date) return number is
    n  number;
    th number;
    y number; m number; dd number;
begin
    if d is null then return null; end if;
    n := uf_dc.ordn(d);
    th := n - uf_dc.iso(n) + 4;
    uf_dc.from_ord(th, y, m, dd);
    return floor((th - uf_dc.to_ord(y, 1, 1)) / 7) + 1;
end;
/

create or replace function dates_calc_iso_week_year(d in date) return number is
    n  number;
    y number; m number; dd number;
begin
    if d is null then return null; end if;
    n := uf_dc.ordn(d);
    uf_dc.from_ord(n - uf_dc.iso(n) + 4, y, m, dd);
    return y;
end;
/

-- 1 日を含む週を第 1 週として、何週目か
create or replace function dates_calc_week_of_month(d in date, p_start in number default 0) return number is
    n number; y number; m number; dd number;
    off number;
begin
    if d is null or p_start is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    off := uf_dc.week_offset(uf_dc.to_ord(y, m, 1), p_start);
    return floor((off + dd - 1) / 7) + 1;
end;
/

-- ---- 年度・期 ---------------------------------------------------------------

-- 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）
create or replace function dates_calc_fiscal_year(d in date, start_month in number default 4) return number is
    n number; y number; m number; dd number;
begin
    if d is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    n := uf_dc.ymd(d, y, m, dd);
    return case when m >= start_month then y else y - 1 end;
end;
/

create or replace function dates_calc_fiscal_year_start(fiscal_year in number, start_month in number default 4) return date is
begin
    if fiscal_year is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    uf_dc.need_year(fiscal_year);
    return uf_dc.mk(fiscal_year, start_month, 1);
end;
/

create or replace function dates_calc_fiscal_year_end(fiscal_year in number, start_month in number default 4) return date is
begin
    if fiscal_year is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    uf_dc.need_year(fiscal_year);
    if start_month = 1 then return uf_dc.mk(fiscal_year, 12, 31); end if;
    uf_dc.need_year(fiscal_year + 1);
    return uf_dc.dt(uf_dc.to_ord(fiscal_year + 1, start_month, 1) - 1);
end;
/

create or replace function dates_calc_fiscal_quarter(d in date, start_month in number default 4) return number is
    n number; y number; m number; dd number;
begin
    if d is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    n := uf_dc.ymd(d, y, m, dd);
    return trunc(uf_dc.fmod(m - start_month, 12) / 3) + 1;
end;
/

create or replace function dates_calc_quarter_start(d in date, start_month in number default 4) return date is
    n number; y number; m number; dd number;
    k number; r number;
begin
    if d is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    n := uf_dc.ymd(d, y, m, dd);
    k := uf_dc.fmod(m - start_month, 12);
    r := uf_dc.ym_add(y, m, -mod(k, 3));
    return uf_dc.mk(trunc(r / 100), mod(r, 100), 1);
end;
/

create or replace function dates_calc_quarter_end(d in date, start_month in number default 4) return date is
    n number; y number; m number; dd number;
    k number; r number;
begin
    if d is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    n := uf_dc.ymd(d, y, m, dd);
    k := uf_dc.fmod(m - start_month, 12);
    r := uf_dc.ym_add(y, m, 3 - mod(k, 3));
    return uf_dc.dt(uf_dc.to_ord(trunc(r / 100), mod(r, 100), 1) - 1);
end;
/

-- 1 上期・2 下期
create or replace function dates_calc_fiscal_half(d in date, start_month in number default 4) return number is
    n number; y number; m number; dd number;
begin
    if d is null or start_month is null then return null; end if;
    uf_dc.need_start(start_month);
    n := uf_dc.ymd(d, y, m, dd);
    return case when uf_dc.fmod(m - start_month, 12) < 6 then 1 else 2 end;
end;
/

-- ---- 期間 ---------------------------------------------------------------

create or replace function dates_calc_overlaps(a_from in date, a_to in date, b_from in date, b_to in date) return number is
    x1 number; x2 number; y1 number; y2 number;
begin
    if a_from is null or a_to is null or b_from is null or b_to is null then return null; end if;
    x1 := uf_dc.ordn(a_from); x2 := uf_dc.ordn(a_to); y1 := uf_dc.ordn(b_from); y2 := uf_dc.ordn(b_to);
    if x1 > x2 or y1 > y2 then uf_dc.e_invalid('HK-CALC-0008', '期間の始めが終わりより後です'); end if;
    return case when greatest(x1, y1) <= least(x2, y2) then 1 else 0 end;
end;
/

create or replace function dates_calc_overlap_days(a_from in date, a_to in date, b_from in date, b_to in date) return number is
    x1 number; x2 number; y1 number; y2 number;
begin
    if a_from is null or a_to is null or b_from is null or b_to is null then return null; end if;
    x1 := uf_dc.ordn(a_from); x2 := uf_dc.ordn(a_to); y1 := uf_dc.ordn(b_from); y2 := uf_dc.ordn(b_to);
    if x1 > x2 or y1 > y2 then uf_dc.e_invalid('HK-CALC-0008', '期間の始めが終わりより後です'); end if;
    return greatest(0, least(x2, y2) - greatest(x1, y1) + 1);
end;
/

-- 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE
create or replace function dates_calc_list_days(p_from in date, p_to in date, weekdays in number default 127)
return dc_date_list pipelined is
    f number;
    t number;
    k number := 0;
begin
    if p_from is null or p_to is null or weekdays is null then return; end if;
    f := uf_dc.ordn(p_from);
    t := uf_dc.ordn(p_to);
    if weekdays < 1 or weekdays > 127 then uf_dc.e_invalid('HK-CALC-0010', 'weekdays は 1〜127 です'); end if;
    for c in f .. t loop
        if bitand(weekdays, power(2, uf_dc.iso(c) - 1)) <> 0 then
            k := k + 1;
            if k > 3700 then uf_dc.e_range('HK-CALC-0009', '一覧が 3,700 個を超えます'); end if;
            pipe row (dc_date_row(k, uf_dc.dt(c)));
        end if;
    end loop;
    return;
end;
/

-- YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら 1
create or replace function dates_calc_is_valid_date(p_text in varchar2) return number is
    y number;
    m number;
    d number;
begin
    if p_text is null or not regexp_like(p_text, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') then return 0; end if;
    y := to_number(substr(p_text, 1, 4));
    m := to_number(substr(p_text, 6, 2));
    d := to_number(substr(p_text, 9, 2));
    if y < 1 or m < 1 or m > 12 or d < 1 or d > uf_dc.dim(y, m) then return 0; end if;
    return 1;
end;
/

-- ---- 暦の周辺（元号・干支・学年）-------------------------------------------------

create or replace function dates_wareki_era_of(d in date) return varchar2 is
begin
    if d is null then return null; end if;
    return uf_dc.era_name(uf_dc.era_idx(uf_dc.ordn(d)));
end;
/

-- 和暦の年（元年は 1）。1873-01-01〜2099-12-31 の外は RANGE
create or replace function dates_wareki_era_year(d in date) return number is
    y number; m number; dd number; n number;
begin
    if d is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    return y - uf_dc.era_start_year(uf_dc.era_idx(n)) + 1;
end;
/

-- 元号の表（元号・略記・初日・末日。末日の無い令和は null）
create or replace function dates_wareki_eras return dc_eras_list pipelined is
begin
    pipe row (dc_eras_row(1, '明治', 'M', date '1868-01-25', date '1912-07-29'));
    pipe row (dc_eras_row(2, '大正', 'T', date '1912-07-30', date '1926-12-24'));
    pipe row (dc_eras_row(3, '昭和', 'S', date '1926-12-25', date '1989-01-07'));
    pipe row (dc_eras_row(4, '平成', 'H', date '1989-01-08', date '2019-04-30'));
    pipe row (dc_eras_row(5, '令和', 'R', date '2019-05-01', null));
    return;
end;
/

-- 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE
create or replace function dates_wareki_to_seireki(era in varchar2, p_year in number) return number is
    e  number := 0;
    gy number;
begin
    if p_year is null then return null; end if;
    for i in 1 .. 5 loop
        if era = uf_dc.era_name(i) or era = substr(uf_dc.era_name(i), 1, 1)
           or (length(era) = 1 and regexp_like(era, '^[A-Za-z]$') and upper(era) = substr('MTSHR', i, 1)) then
            e := i;
            exit;
        end if;
    end loop;
    if e = 0 or p_year < 1 then uf_dc.e_invalid('HK-CALC-0011', '元号か年が不正です'); end if;
    gy := uf_dc.era_start_year(e) + p_year - 1;
    if e < 5 and gy > uf_dc.era_start_year(e + 1) then uf_dc.e_invalid('HK-CALC-0012', 'その元号にない年です'); end if;
    if gy < 1873 or gy > 2099 then uf_dc.e_range('HK-DATE-0003', '和暦は 1873〜2099 年だけです'); end if;
    return gy;
end;
/

-- 元号の番号つきの年 GYY（"504" = 令和 4 年）から西暦の年（元号の番号は 1 明治〜5 令和。rule は 0 法律どおり・1 年度で切り替え）
-- 空文字は Oracle では NULL。text の NULL は空文字として PARSE にする
create or replace function dates_wareki_year_from_code(p_text in varchar2, p_rule in number default 0) return number is
    g number; yy number;
begin
    uf_dc.code_split(p_text, 3, g, yy);
    if p_rule is null then return null; end if;
    uf_dc.need_era_rule(p_rule);
    return uf_dc.code_year(g, yy, p_rule);
end;
/

-- 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）を日付にする
create or replace function dates_wareki_from_code(p_text in varchar2, p_rule in number default 0) return date is
    g number; yy number; y number; m number; d number; n number;
begin
    uf_dc.code_split(p_text, 7, g, yy);
    if p_rule is null then return null; end if;
    uf_dc.need_era_rule(p_rule);
    y := uf_dc.code_year(g, yy, p_rule);
    m := to_number(substr(p_text, 4, 2));
    d := to_number(substr(p_text, 6, 2));
    if m < 1 or m > 12 then uf_dc.e_invalid('HK-COM-0002', '存在しない日です'); end if;
    if d < 1 or d > uf_dc.dim(y, m) then uf_dc.e_invalid('HK-COM-0002', '存在しない日です'); end if;
    n := uf_dc.to_ord(y, m, d);
    if uf_dc.era_idx_rule(n, p_rule) <> g then uf_dc.e_invalid('HK-DATE-0004', 'その元号の期間にない日です'); end if;
    return uf_dc.dt(n);
end;
/

-- 日付を元号の番号つきの 7 けた GYYMMDD にする。1873-01-01〜2099-12-31 の外は RANGE（rule より先）
create or replace function dates_wareki_to_code(d in date, p_rule in number default 0) return varchar2 is
    y number; m number; dd number; n number; g number;
begin
    if d is null or p_rule is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    g := uf_dc.era_idx(n);
    uf_dc.need_era_rule(p_rule);
    g := uf_dc.era_idx_rule(n, p_rule);
    return to_char(g) || to_char(y - uf_dc.era_start_year(g) + 1, 'FM00') || to_char(m, 'FM00') || to_char(dd, 'FM00');
end;
/

-- 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは dates_wareki_from_code と同じ
create or replace function dates_wareki_code_to_ymd(p_text in varchar2, p_rule in number default 0) return varchar2 is
    y number; m number; dd number; n number; v date;
begin
    v := dates_wareki_from_code(p_text, p_rule);
    if v is null then return null; end if;
    n := uf_dc.ymd(v, y, m, dd);
    return to_char(y, 'FM0000') || to_char(m, 'FM00') || to_char(dd, 'FM00');
end;
/

-- 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
-- 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
create or replace function dates_wareki_ymd_to_code(p_text in varchar2, p_rule in number default 0) return varchar2 is
    y number; m number; d number;
begin
    if nvl(length(p_text), 0) <> 8 or regexp_like(p_text, '[^0-9]') then
        uf_dc.e_parse('HK-CALC-0013', '半角数字 8 けたで書いてください');
    end if;
    y := to_number(substr(p_text, 1, 4));
    m := to_number(substr(p_text, 5, 2));
    d := to_number(substr(p_text, 7, 2));
    if y < 1 or m < 1 or m > 12 then uf_dc.e_invalid('HK-COM-0002', '存在しない日です'); end if;
    if d < 1 or d > uf_dc.dim(y, m) then uf_dc.e_invalid('HK-COM-0002', '存在しない日です'); end if;
    return dates_wareki_to_code(uf_dc.dt(uf_dc.to_ord(y, m, d)), p_rule);
end;
/

-- 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates_wareki_format と同じ（0〜3）。範囲外は INVALID
create or replace function dates_wareki_format_with_rule(d in date, p_style in number, p_rule in number) return varchar2 is
    y number; m number; dd number; n number; g number; ey number;
    nm varchar2(10 char);
    lt varchar2(1);
begin
    if d is null or p_style is null or p_rule is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    g := uf_dc.era_idx(n);
    if p_style < 0 or p_style > 3 then uf_dc.e_invalid('HK-COM-0001', 'style は 0〜3 です'); end if;
    uf_dc.need_era_rule(p_rule);
    g := uf_dc.era_idx_rule(n, p_rule);
    ey := y - uf_dc.era_start_year(g) + 1;
    nm := uf_dc.era_name(g);
    lt := substr('MTSHR', g, 1);
    if p_style = 0 then
        return nm || case when ey = 1 then '元' else to_char(ey) end || '年' || m || '月' || dd || '日';
    elsif p_style = 1 then
        return nm || ey || '年' || m || '月' || dd || '日';
    elsif p_style = 2 then
        return lt || ey || '.' || m || '.' || dd;
    end if;
    return lt || to_char(ey, 'FM00') || '.' || to_char(m, 'FM00') || '.' || to_char(dd, 'FM00');
end;
/

-- 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）
create or replace function dates_calc_eto_of_year(p_year in number) return varchar2 is
    i number;
begin
    if p_year is null then return null; end if;
    uf_dc.need_year(p_year);
    i := uf_dc.fmod(p_year - 4, 60);
    return substr('甲乙丙丁戊己庚辛壬癸', mod(i, 10) + 1, 1) || substr('子丑寅卯辰巳午未申酉戌亥', mod(i, 12) + 1, 1);
end;
/

-- 日の干支（60 日の周期。2000-01-01 は戊午）
create or replace function dates_calc_eto_of_day(d in date) return varchar2 is
    i number;
begin
    if d is null then return null; end if;
    i := mod(uf_dc.ordn(d) + 1721425 + 49, 60);
    return substr('甲乙丙丁戊己庚辛壬癸', mod(i, 10) + 1, 1) || substr('子丑寅卯辰巳午未申酉戌亥', mod(i, 12) + 1, 1);
end;
/

-- 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）
create or replace function dates_ages_school_grade(birth in date, on_date in date) return number is
    nb number; no_ number;
    byr number; bm number; bd number;
    oy number; om number; od number;
    sy number; entry number; g number;
begin
    if birth is null or on_date is null then return null; end if;
    if uf_dc.ordn(on_date) < uf_dc.ordn(birth) then
        uf_dc.e_invalid('HK-DATE-0007', '基準日が生年月日より前です');
    end if;
    nb := uf_dc.ymd(birth, byr, bm, bd);
    no_ := uf_dc.ymd(on_date, oy, om, od);
    sy := case when om >= 4 then oy else oy - 1 end;
    entry := case when bm * 100 + bd <= 401 then byr + 6 else byr + 7 end;
    g := sy - entry + 1;
    if g < 1 then return 0; end if;
    return case when g > 12 then 13 else g end;
end;
/
