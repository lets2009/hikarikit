-- JP Hikari Kit SQL 版（Oracle）: 日付モジュール（和暦・祝日・営業日・年齢）
-- 手本は Java 版 com.mileagetechno.hikarikit.date。日付は DATE 型（時刻の部分は使わない）。
-- 真偽の引数・戻り値は NUMBER（1=真 0=偽。Oracle 19c では SQL から BOOLEAN を使えないため）。
--
-- 営業日の休みの指定 flags: 1=土 2=日 4=祝日 8=年末年始(12/29〜1/3) 16=銀行(12/31〜1/3)
--   標準（土日祝休み）=7、官公庁=15、銀行=23。会社独自の休みは closed_days（date_list）で渡す。
-- 寄せ方 mode: 0=寄せない 1=翌営業日 2=前営業日 3=翌（月をまたぐなら前） 4=前（月をまたぐなら翌）
-- 和暦の書式 style: 0=令和元年5月1日 1=令和1年5月1日 2=R1.5.1 3=R01.05.01

-- ---- 内部 ---------------------------------------------------------------

create or replace package uf_dates as
    function days_in_month(p_y number, p_m number) return number;
    function year_of(p_d date) return number;
    function month_of(p_d date) return number;
    function day_of(p_d date) return number;
    function isodow(p_d date) return number;
    function make_date(p_y number, p_m number, p_d number) return date;
    function era_start(p_era number) return date;
    function era_name(p_era number) return varchar2;
    function nth_monday(p_y number, p_m number, p_n number) return number;
    function vernal_equinox(p_y number) return number;
    function autumnal_equinox(p_y number) return number;
    function holiday_national(p_d date) return varchar2;
    function holiday_name(p_d date) return varchar2;
    function is_business_day(p_d date, p_flags number, p_closed date_list) return boolean;
    function bd_step(p_d date, p_step number, p_flags number, p_closed date_list) return date;
    function adjust(p_d date, p_mode number, p_flags number, p_closed date_list) return date;
end uf_dates;
/
create or replace package body uf_dates as

    function days_in_month(p_y number, p_m number) return number is
    begin
        return case p_m
            when 2 then case when (mod(p_y, 4) = 0 and mod(p_y, 100) <> 0) or mod(p_y, 400) = 0 then 29 else 28 end
            when 4 then 30 when 6 then 30 when 9 then 30 when 11 then 30
            else 31 end;
    end;

    function year_of(p_d date) return number is
    begin
        return extract(year from p_d);
    end;

    function month_of(p_d date) return number is
    begin
        return extract(month from p_d);
    end;

    function day_of(p_d date) return number is
    begin
        return extract(day from p_d);
    end;

    -- ISO の曜日（月=1 … 日=7）。2000-01-03 は月曜
    -- Oracle の DATE は 1582-10-15 より前をユリウス暦で数えるので、その前は年月日からグレゴリオ暦の曜日を求める（他の言語と同じ）
    function isodow(p_d date) return number is
        y number;
        m number;
    begin
        if p_d < date '1582-10-15' then
            m := extract(month from p_d);
            y := extract(year from p_d) - case when m < 3 then 1 else 0 end;
            return mod(y + floor(y / 4) - floor(y / 100) + floor(y / 400)
                       + to_number(substr('032503514624', m, 1)) + extract(day from p_d) + 6, 7) + 1;
        end if;
        return mod(mod(trunc(p_d) - date '2000-01-03', 7) + 7, 7) + 1;
    end;

    function make_date(p_y number, p_m number, p_d number) return date is
    begin
        return to_date(to_char(p_y, 'FM0000') || to_char(p_m, 'FM00') || to_char(p_d, 'FM00'), 'YYYYMMDD');
    end;

    function era_start(p_era number) return date is
    begin
        return case p_era when 1 then date '1868-01-25' when 2 then date '1912-07-30' when 3 then date '1926-12-25'
                          when 4 then date '1989-01-08' else date '2019-05-01' end;
    end;

    function era_name(p_era number) return varchar2 is
    begin
        return substr('明治大正昭和平成令和', (p_era - 1) * 2 + 1, 2);
    end;

    -- y 年 m 月の第 n 月曜日の日
    function nth_monday(p_y number, p_m number, p_n number) return number is
    begin
        return 1 + mod(8 - isodow(make_date(p_y, p_m, 1)), 7) + 7 * (p_n - 1);
    end;

    -- 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）
    function vernal_equinox(p_y number) return number is
    begin
        if p_y <= 1979 then
            return trunc(20.8357 + 0.242194 * (p_y - 1980) - trunc((p_y - 1983) / 4));
        end if;
        return trunc(20.8431 + 0.242194 * (p_y - 1980) - trunc((p_y - 1980) / 4));
    end;

    function autumnal_equinox(p_y number) return number is
    begin
        if p_y <= 1979 then
            return trunc(23.2588 + 0.242194 * (p_y - 1980) - trunc((p_y - 1983) / 4));
        end if;
        return trunc(23.2488 + 0.242194 * (p_y - 1980) - trunc((p_y - 1980) / 4));
    end;

    -- 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null
    function holiday_national(p_d date) return varchar2 is
        y number := year_of(p_d);
        m number := month_of(p_d);
        d number := day_of(p_d);
    begin
        if y < 1955 or y > 2099 then
            return null;
        end if;
        if m = 1 then
            if d = 1 then return '元日'; end if;
            if (y <= 1999 and d = 15) or (y > 1999 and d = nth_monday(y, 1, 2)) then
                return '成人の日';
            end if;
        elsif m = 2 then
            if d = 11 and y >= 1967 then return '建国記念の日'; end if;
            if d = 23 and y >= 2020 then return '天皇誕生日'; end if;
            if y = 1989 and d = 24 then return '大喪の礼'; end if;
        elsif m = 3 then
            if d = vernal_equinox(y) then return '春分の日'; end if;
        elsif m = 4 then
            if d = 29 then
                return case when y <= 1988 then '天皇誕生日' when y <= 2006 then 'みどりの日' else '昭和の日' end;
            end if;
            if y = 1959 and d = 10 then return '結婚の儀'; end if;
        elsif m = 5 then
            if d = 3 then return '憲法記念日'; end if;
            if d = 4 and y >= 2007 then return 'みどりの日'; end if;
            if d = 5 then return 'こどもの日'; end if;
            if y = 2019 and d = 1 then return '休日（祝日扱い）'; end if;
        elsif m = 6 then
            if y = 1993 and d = 9 then return '結婚の儀'; end if;
        elsif m = 7 then
            if y = 2020 then
                return case when d = 23 then '海の日' when d = 24 then 'スポーツの日' else null end;
            end if;
            if y = 2021 then
                return case when d = 22 then '海の日' when d = 23 then 'スポーツの日' else null end;
            end if;
            if y >= 1996 and y <= 2002 and d = 20 then return '海の日'; end if;
            if y >= 2003 and d = nth_monday(y, 7, 3) then return '海の日'; end if;
        elsif m = 8 then
            if y = 2020 then
                return case when d = 10 then '山の日' else null end;
            end if;
            if y = 2021 then
                return case when d = 8 then '山の日' else null end;
            end if;
            if y >= 2016 and d = 11 then return '山の日'; end if;
        elsif m = 9 then
            if d = autumnal_equinox(y) then return '秋分の日'; end if;
            if y >= 1966 and y <= 2002 and d = 15 then return '敬老の日'; end if;
            if y >= 2003 and d = nth_monday(y, 9, 3) then return '敬老の日'; end if;
        elsif m = 10 then
            if y = 2020 or y = 2021 then
                return null;   -- 五輪の年は 7 月へ移動
            end if;
            if y >= 1966 and y <= 1999 and d = 10 then return '体育の日'; end if;
            if y >= 2000 and d = nth_monday(y, 10, 2) then
                return case when y <= 2018 then '体育の日' when y = 2019 then '体育の日（スポーツの日）' else 'スポーツの日' end;
            end if;
            if y = 2019 and d = 22 then return '休日（祝日扱い）'; end if;
        elsif m = 11 then
            if d = 3 then return '文化の日'; end if;
            if d = 23 then return '勤労感謝の日'; end if;
            if y = 1990 and d = 12 then return '即位礼正殿の儀'; end if;
        elsif m = 12 then
            if d = 23 and y >= 1989 and y <= 2018 then return '天皇誕生日'; end if;
        end if;
        return null;
    end;

    -- 祝日・休日の名称。祝日でなければ null。1955〜2099 年だけ扱い、範囲外は RANGE
    function holiday_name(p_d date) return varchar2 is
        d    date := trunc(p_d);
        name varchar2(100);
        k    date;
        prev date;
        y    number := year_of(d);
    begin
        if y < 1955 or y > 2099 then
            uf_err.err_range('HK-DATE-0001', '祝日は 1955〜2099 年だけ扱えます: ' || to_char(d, 'YYYY-MM-DD'));
        end if;
        prev := d - 1;
        name := holiday_national(d);
        if name is not null then
            return name;
        end if;
        -- 振替休日（2007 年〜: 日曜の祝日の次の、祝日でない最初の日）
        if d >= date '2007-01-02' then
            k := prev;
            while holiday_national(k) is not null loop
                if isodow(k) = 7 and k >= date '2007-01-01' then
                    return '休日';
                end if;
                k := k - 1;
            end loop;
        end if;
        -- 振替休日（1973-04-12〜2006 年: 日曜の祝日の翌日）
        if prev >= date '1973-04-12' and prev < date '2007-01-01'
           and isodow(prev) = 7 and holiday_national(prev) is not null then
            return '休日';
        end if;
        -- 国民の休日（前後が祝日の日）
        if d >= date '1985-12-27' and holiday_national(prev) is not null
           and holiday_national(d + 1) is not null then
            if d >= date '2007-01-01' or isodow(d) <> 7 then
                return '休日';
            end if;
        end if;
        return null;
    end;

    function is_business_day(p_d date, p_flags number, p_closed date_list) return boolean is
        d  date := trunc(p_d);
        w  number := isodow(d);
        m  number := month_of(d);
        dd number := day_of(d);
        fl number := nvl(p_flags, 0);
    begin
        if bitand(fl, 1) <> 0 and w = 6 then return false; end if;
        if bitand(fl, 2) <> 0 and w = 7 then return false; end if;
        if bitand(fl, 8) <> 0 and ((m = 12 and dd >= 29) or (m = 1 and dd <= 3)) then return false; end if;
        if bitand(fl, 16) <> 0 and ((m = 12 and dd = 31) or (m = 1 and dd <= 3)) then return false; end if;
        if bitand(fl, 4) <> 0 and holiday_name(d) is not null then return false; end if;
        if p_closed is not null then
            for i in 1 .. p_closed.count loop
                if trunc(p_closed(i)) = d then
                    return false;
                end if;
            end loop;
        end if;
        return true;
    end;

    -- step 日ずつ動いて最初の営業日
    function bd_step(p_d date, p_step number, p_flags number, p_closed date_list) return date is
        x date := p_d;
    begin
        for i in 1 .. 366 loop
            if (p_step > 0 and x >= date '9999-12-31') or (p_step < 0 and x <= date '0001-01-01') then
                uf_err.err_range('HK-DATE-0002', '日付が範囲外になりました');
            end if;
            x := x + p_step;
            if is_business_day(x, p_flags, p_closed) then
                return x;
            end if;
        end loop;
        uf_err.err_invalid('HK-DATE-0008', '営業日が見つかりません（休みが続きすぎます）');
        return null;
    end;

    function adjust(p_d date, p_mode number, p_flags number, p_closed date_list) return date is
        f date;
        p date;
        d date := trunc(p_d);
    begin
        if p_mode is null or p_mode < 0 or p_mode > 4 or p_mode <> trunc(p_mode) then
            uf_err.err_invalid('HK-COM-0001', '寄せ方の番号が不正です: ' || nvl(to_char(p_mode), '(null)'));
        end if;
        if p_mode = 0 or is_business_day(d, p_flags, p_closed) then
            return d;
        end if;
        if p_mode = 1 then
            return bd_step(d, 1, p_flags, p_closed);
        elsif p_mode = 2 then
            return bd_step(d, -1, p_flags, p_closed);
        elsif p_mode = 3 then
            f := bd_step(d, 1, p_flags, p_closed);
            if month_of(f) = month_of(d) then return f; end if;
            return bd_step(d, -1, p_flags, p_closed);
        else
            p := bd_step(d, -1, p_flags, p_closed);
            if month_of(p) = month_of(d) then return p; end if;
            return bd_step(d, 1, p_flags, p_closed);
        end if;
    end;

end uf_dates;
/

-- ---- 和暦 -------------------------------------------------------------------

-- 元号の番号（明治=1 大正=2 昭和=3 平成=4 令和=5）。1873-01-01 より前は RANGE
create or replace function dates_wareki_era_code(d in date) return number is
begin
    if d is null then return null; end if;
    if d < date '1873-01-01' then
        uf_err.err_range('HK-DATE-0003', '1873-01-01 より前は扱えません: ' || to_char(d, 'YYYY-MM-DD'));
    end if;
    return case when d >= date '2019-05-01' then 5
                when d >= date '1989-01-08' then 4
                when d >= date '1926-12-25' then 3
                when d >= date '1912-07-30' then 2
                else 1 end;
end;
/

-- 元号の名前（明治 … 令和）。番号が不正なら INVALID
create or replace function dates_wareki_era_kanji(era in number) return varchar2 is
begin
    if era is null then return null; end if;
    if era < 1 or era > 5 or era <> trunc(era) then
        uf_err.err_invalid('HK-COM-0001', '元号の番号が不正です: ' || era);
    end if;
    return uf_dates.era_name(era);
end;
/

-- 元号の番号・和暦年・月・日 → 日付。その元号の期間に無い日付（平成31年5月1日 など）は INVALID
create or replace function dates_wareki_to_date(era in number, era_year in number, p_month in number, p_day in number)
return date is
    sy number;
    y  number;
    d  date;
    nm varchar2(10);
    txt varchar2(400);
begin
    if era is null or era_year is null or p_month is null or p_day is null then return null; end if;
    if era < 1 or era > 5 or era <> trunc(era) then
        uf_err.err_invalid('HK-COM-0001', '元号の番号が不正です: ' || era);
    end if;
    nm := uf_dates.era_name(era);
    sy := uf_dates.year_of(uf_dates.era_start(era));
    if era_year < 1 or era_year > 9999 - sy + 1 or era_year <> trunc(era_year) then
        uf_err.err_invalid('HK-DATE-0005', '和暦の年が不正です: ' || era_year);
    end if;
    y := sy + era_year - 1;
    txt := nm || era_year || '年' || p_month || '月' || p_day || '日';
    if p_month < 1 or p_month > 12 or p_day < 1 or p_month <> trunc(p_month) or p_day <> trunc(p_day)
       or p_day > uf_dates.days_in_month(y, p_month) then
        uf_err.err_invalid('HK-COM-0002', '存在しない日付です: ' || txt);
    end if;
    d := uf_dates.make_date(y, p_month, p_day);
    if d < date '1873-01-01' then
        uf_err.err_range('HK-DATE-0003', '1873-01-01 より前は扱えません: ' || to_char(d, 'YYYY-MM-DD'));
    end if;
    if dates_wareki_era_code(d) <> era then
        uf_err.err_invalid('HK-DATE-0004', nm || 'の期間外です: ' || txt);
    end if;
    return d;
end;
/

-- 和暦の文字列にする（style は上の表）
create or replace function dates_wareki_format(d in date, style in number default 0) return varchar2 is
    code number;
    ey   number;
    m    number;
    dd   number;
    nm   varchar2(10);
    lt   varchar2(1);
begin
    if d is null or style is null then return null; end if;
    code := dates_wareki_era_code(d);
    ey := uf_dates.year_of(d) - uf_dates.year_of(uf_dates.era_start(code)) + 1;
    m := uf_dates.month_of(d);
    dd := uf_dates.day_of(d);
    nm := uf_dates.era_name(code);
    lt := substr('MTSHR', code, 1);
    if style = 0 then
        return nm || case when ey = 1 then '元' else to_char(ey) end || '年' || m || '月' || dd || '日';
    elsif style = 1 then
        return nm || ey || '年' || m || '月' || dd || '日';
    elsif style = 2 then
        return lt || ey || '.' || m || '.' || dd;
    elsif style = 3 then
        return lt || case when ey < 10 then '0' || ey else to_char(ey) end || '.' || to_char(m, 'FM00') || '.' || to_char(dd, 'FM00');
    end if;
    uf_err.err_invalid('HK-COM-0001', '書式の番号が不正です: ' || style);
    return null;
end;
/

-- 和暦の文字列を読む。
--   令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日 / R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１
-- 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。（Oracle は空文字を NULL として扱うので、空文字も PARSE）
create or replace function dates_wareki_parse(input in varchar2) return date is
    s      varchar2(4000) := '';
    ch     varchar2(4);
    c      pls_integer;
    n      pls_integer;
    pos    pls_integer := 1;
    era    pls_integer := 0;
    ey     number;
    m      number;
    dd     number;
    sep1   pls_integer;
    sep2   pls_integer;
    slen   pls_integer;
    procedure bad is
    begin
        uf_err.err_parse('HK-DATE-0006', '和暦として読めません: ' || nvl(input, '(null)'));
    end;
begin
    if input is null then
        bad;
    end if;
    -- 正規化: 空白を除き、全角英数記号を半角にする
    for i in 1 .. length(input) loop
        ch := substr(input, i, 1);
        c := uf_char.cp(ch);
        if ch in (' ', chr(9), chr(13), chr(10), '　') then
            null;
        else
            if c >= 65281 and c <= 65374 then   -- U+FF01〜U+FF5E
                ch := chr(c - 65248);
            end if;
            s := s || ch;
        end if;
    end loop;
    if s is null then
        bad;
    end if;
    -- 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
    if length(s) = 7 and substr(s, 1, 1) in ('1', '2', '3', '4', '5') and not regexp_like(s, '[^0-9]') then
        s := substr('MTSHR', to_number(substr(s, 1, 1)), 1) || substr(s, 2, 2) || '.' || substr(s, 4, 2) || '.' || substr(s, 6, 2);
    end if;
    slen := length(s);

    for i in 1 .. 5 loop
        if substr(s, 1, 2) = uf_dates.era_name(i) then
            era := i;
            pos := 3;
            exit;
        end if;
    end loop;
    if era = 0 then
        for i in 1 .. 5 loop
            if substr(s, 1, 1) = substr('明大昭平令', i, 1) then
                era := i;
                pos := 2;
                exit;
            end if;
        end loop;
    end if;
    if era = 0 and ascii(substr(s, 1, 1)) < 128 then
        era := instr('MTSHR', upper(substr(s, 1, 1)));
        if era > 0 then
            pos := 2;
        end if;
    end if;
    if era = 0 then
        bad;
    end if;

    -- 和暦の年
    if substr(s, pos, 1) = '元' then
        ey := 1;
        pos := pos + 1;
    else
        n := 0; ey := 0;
        while pos <= slen and ascii(substr(s, pos, 1)) between 48 and 57 loop
            if n >= 4 then bad; end if;
            ey := ey * 10 + (ascii(substr(s, pos, 1)) - 48);
            pos := pos + 1; n := n + 1;
        end loop;
        if n = 0 then bad; end if;
    end if;

    -- 区切り（1=漢字 2=記号 0=なし）
    ch := substr(s, pos, 1);
    sep1 := case when ch = '年' then 1 when ch in ('.', '/', '-') then 2 else 0 end;
    if sep1 = 0 then bad; end if;
    pos := pos + 1;

    n := 0; m := 0;
    while pos <= slen and ascii(substr(s, pos, 1)) between 48 and 57 loop
        if n >= 4 then bad; end if;
        m := m * 10 + (ascii(substr(s, pos, 1)) - 48);
        pos := pos + 1; n := n + 1;
    end loop;
    if n = 0 then bad; end if;

    ch := substr(s, pos, 1);
    sep2 := case when ch = '月' then 1 when ch in ('.', '/', '-') then 2 else 0 end;
    if sep2 = 0 or sep1 <> sep2 then bad; end if;
    pos := pos + 1;

    n := 0; dd := 0;
    while pos <= slen and ascii(substr(s, pos, 1)) between 48 and 57 loop
        if n >= 4 then bad; end if;
        dd := dd * 10 + (ascii(substr(s, pos, 1)) - 48);
        pos := pos + 1; n := n + 1;
    end loop;
    if n = 0 then bad; end if;
    if sep1 = 1 and substr(s, pos, 1) = '日' then
        pos := pos + 1;
    end if;
    if pos <> slen + 1 then bad; end if;
    return dates_wareki_to_date(era, ey, m, dd);
end;
/

-- ---- 祝日 -------------------------------------------------------------------

-- 祝日・休日の名称（振替休日・国民の休日は「休日」）。祝日でなければ null。1955〜2099 年だけ扱い、範囲外は RANGE
create or replace function dates_holidays_name_of(d in date) return varchar2 is
begin
    if d is null then return null; end if;
    return uf_dates.holiday_name(d);
end;
/

-- 祝日・休日なら 1、そうでなければ 0。範囲外は RANGE
create or replace function dates_holidays_is_holiday(d in date) return number is
begin
    if d is null then return null; end if;
    return case when uf_dates.holiday_name(d) is not null then 1 else 0 end;
end;
/

-- ---- 営業日 -----------------------------------------------------------------

-- 営業日なら 1、休みなら 0。祝日を見る設定（flags に 4）で範囲外の年は RANGE
create or replace function dates_business_calendar_is_business_day(d in date, flags in number default 7,
                                                                   closed_days in date_list default date_list())
return number is
begin
    if d is null then return null; end if;
    return case when uf_dates.is_business_day(d, flags, closed_days) then 1 else 0 end;
end;
/

-- n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）
create or replace function dates_business_calendar_add_business_days(d in date, n in number, flags in number default 7,
                                                                     closed_days in date_list default date_list())
return date is
    x date := trunc(d);
    s number;
begin
    if d is null or n is null then return null; end if;
    s := case when n >= 0 then 1 else -1 end;
    for i in 1 .. abs(n) loop
        x := uf_dates.bd_step(x, s, flags, closed_days);
    end loop;
    return x;
end;
/

-- 休みの日を営業日に寄せる。営業日ならそのまま
create or replace function dates_business_calendar_adjust(d in date, p_mode in number, flags in number default 7,
                                                          closed_days in date_list default date_list())
return date is
begin
    if d is null then return null; end if;
    return uf_dates.adjust(d, p_mode, flags, closed_days);
end;
/

-- from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）
create or replace function dates_business_calendar_count_business_days(from_date in date, to_date in date,
                                                                       flags in number default 7,
                                                                       closed_days in date_list default date_list())
return number is
    a date;
    b date;
    sg number := 1;
    c number := 0;
begin
    if from_date is null or to_date is null then return null; end if;
    if from_date > to_date then
        a := trunc(to_date); b := trunc(from_date); sg := -1;
    else
        a := trunc(from_date); b := trunc(to_date);
    end if;
    for i in 0 .. (b - a) loop
        if uf_dates.is_business_day(a + i, flags, closed_days) then
            c := c + 1;
        end if;
    end loop;
    return c * sg;
end;
/

-- 締め日・支払日の計算（例: 20日締め翌月10日払い）。
--   closing_day: 締め日（0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末））
--   months_after: 締めの月から何か月後に払うか（0=当月 1=翌月 2=翌々月）
--   pay_day: 支払日（0 なら月末）。mode: 支払日が休みのときの寄せ方
create or replace function dates_business_calendar_payment_date(d in date, closing_day in number, months_after in number,
                                                                pay_day in number, p_mode in number,
                                                                flags in number default 7,
                                                                closed_days in date_list default date_list())
return date is
    y     number;
    m     number;
    dim   number;
    close_ number;
    pd    number;
begin
    if d is null then return null; end if;
    -- 寄せ方の番号は、手本と同じく締め日・支払日の検査より先（番号が分かれる。止まる入力は変わらない: 最後の adjust が同じ検査をする）
    if p_mode is null or p_mode < 0 or p_mode > 4 or p_mode <> trunc(p_mode) then
        uf_err.err_invalid('HK-COM-0001', '寄せ方の番号が不正です: ' || nvl(to_char(p_mode), '(null)'));
    end if;
    if closing_day < 0 or (closing_day > 31 and closing_day <> 99) or pay_day < 0 or (pay_day > 31 and pay_day <> 99) or months_after < 0 or months_after > 120 then
        uf_err.err_invalid('HK-DATE-0009', '締め日・支払日の指定が不正です');
    end if;
    y := uf_dates.year_of(d);
    m := uf_dates.month_of(d);
    dim := uf_dates.days_in_month(y, m);
    close_ := case when closing_day = 0 or closing_day > dim then dim else closing_day end;
    if uf_dates.day_of(d) > close_ then
        m := m + 1;
    end if;
    m := m + months_after;
    y := y + trunc((m - 1) / 12);
    m := mod(m - 1, 12) + 1;
    if y > 9999 then
        uf_err.err_range('HK-DATE-0002', '日付が範囲外になりました');
    end if;
    dim := uf_dates.days_in_month(y, m);
    pd := case when pay_day = 0 or pay_day > dim then dim else pay_day end;
    return uf_dates.adjust(uf_dates.make_date(y, m, pd), p_mode, flags, closed_days);
end;
/

-- その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
-- n=0 や、その月の営業日の数を超える n は INVALID
create or replace function dates_business_calendar_nth_business_day_of_month(p_year in number, p_month in number, n in number,
                                                                             flags in number default 7,
                                                                             closed_days in date_list default date_list())
return date is
    dim    number;
    cnt    number := 0;
    target number;
    x      date;
begin
    if n is null or n = 0 or p_month is null or p_month < 1 or p_month > 12 or p_year is null then
        uf_err.err_invalid('HK-DATE-0010', '年・月・n が不正です');
    end if;
    if p_year < 1 or p_year > 9999 then
        uf_err.err_range('HK-DATE-0011', '年が範囲外です: ' || p_year);
    end if;
    dim := uf_dates.days_in_month(p_year, p_month);
    target := abs(n);
    for i in 1 .. dim loop
        x := uf_dates.make_date(p_year, p_month, case when n > 0 then i else dim + 1 - i end);
        if uf_dates.is_business_day(x, flags, closed_days) then
            cnt := cnt + 1;
            if cnt = target then
                return x;
            end if;
        end if;
    end loop;
    uf_err.err_invalid('HK-DATE-0012', p_year || '年' || p_month || '月の営業日は ' || cnt || ' 日しかありません');
    return null;
end;
/

-- その月の最初の営業日
create or replace function dates_business_calendar_first_business_day(p_year in number, p_month in number,
                                                                      flags in number default 7,
                                                                      closed_days in date_list default date_list())
return date is
begin
    return dates_business_calendar_nth_business_day_of_month(p_year, p_month, 1, flags, closed_days);
end;
/

-- その月の最後の営業日
create or replace function dates_business_calendar_last_business_day(p_year in number, p_month in number,
                                                                     flags in number default 7,
                                                                     closed_days in date_list default date_list())
return date is
begin
    return dates_business_calendar_nth_business_day_of_month(p_year, p_month, -1, flags, closed_days);
end;
/

-- ---- 年齢・学年 -----------------------------------------------------------------

-- 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。基準日が生年月日より前なら INVALID
create or replace function dates_ages_age(birth in date, on_date in date) return number is
    a number;
begin
    if birth is null or on_date is null then return null; end if;
    if on_date < birth then
        uf_err.err_invalid('HK-DATE-0007', '基準日が生年月日より前です');
    end if;
    a := uf_dates.year_of(on_date) - uf_dates.year_of(birth);
    if uf_dates.month_of(on_date) * 100 + uf_dates.day_of(on_date)
       < uf_dates.month_of(birth) * 100 + uf_dates.day_of(birth) then
        a := a - 1;
    end if;
    return a;
end;
/

-- 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる
create or replace function dates_ages_school_entry_year(birth in date) return number is
begin
    if birth is null then return null; end if;
    return case when uf_dates.month_of(birth) * 100 + uf_dates.day_of(birth) <= 401
                then uf_dates.year_of(birth) + 6 else uf_dates.year_of(birth) + 7 end;
end;
/

-- 整数まわりの内部部品（税金・法律・医療・金融で共通なので日付モジュールに置く（uf_dates を使う）。直接は呼ばないでください）
create or replace package uf_int as
    function idiv(a number, b number) return number;
    function is_leap(p_y number) return boolean;
    function add_months_clamp(p_d date, p_n number) return date;
end uf_int;
/
create or replace package body uf_int as
    -- 0 に向かって切り捨てる整数の割り算（b は正）。NUMBER の割り算の丸めを避けるため mod を使う
    function idiv(a number, b number) return number is
    begin
        return (a - mod(a, b)) / b;
    end;

    function is_leap(p_y number) return boolean is
    begin
        return mod(p_y, 4) = 0 and (mod(p_y, 100) <> 0 or mod(p_y, 400) = 0);
    end;

    -- n か月後（その月に同じ日が無ければ月末。PostgreSQL の interval と同じ。Oracle の add_months は月末を月末へ寄せるので使えない）
    function add_months_clamp(p_d date, p_n number) return date is
        y  number := uf_dates.year_of(p_d);
        m  number := uf_dates.month_of(p_d) - 1 + p_n;
        dd number := uf_dates.day_of(p_d);
        dim number;
    begin
        y := y + floor(m / 12);
        m := mod(m, 12) + 1;
        dim := uf_dates.days_in_month(y, m);
        return uf_dates.make_date(y, m, least(dd, dim));
    end;
end uf_int;
/
