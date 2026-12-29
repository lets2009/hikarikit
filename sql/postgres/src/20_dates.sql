-- JP Hikari Kit SQL 版: 日付モジュール（和暦・祝日・営業日・年齢）
-- 手本は Java 版 com.mileagetechno.hikarikit.date。日付は date 型（時刻・タイムゾーンに左右されない）。
--
-- 営業日の休みの指定 flags: 1=土 2=日 4=祝日 8=年末年始(12/29〜1/3) 16=銀行(12/31〜1/3)
--   標準（土日祝休み）=7、官公庁=15、銀行=23。会社独自の休みは closed_days（date の配列）で渡す。
-- 寄せ方 mode: 0=寄せない 1=翌営業日 2=前営業日 3=翌（月をまたぐなら前） 4=前（月をまたぐなら翌）
-- 和暦の書式 style: 0=令和元年5月1日 1=令和1年5月1日 2=R1.5.1 3=R01.05.01

-- ---- 内部 ---------------------------------------------------------------

create or replace function hikarikit._days_in_month(y int, m int) returns int
language sql immutable as $$
    select case m
        when 2 then case when (y % 4 = 0 and y % 100 <> 0) or y % 400 = 0 then 29 else 28 end
        when 4 then 30 when 6 then 30 when 9 then 30 when 11 then 30
        else 31 end
$$;

-- 西暦の年（紀元前でも正の数にならないよう date から取る）
create or replace function hikarikit._year(d date) returns int
language sql immutable as $$ select extract(year from d)::int $$;

-- ISO の曜日（月=1 … 日=7）
create or replace function hikarikit._isodow(d date) returns int
language sql immutable as $$ select extract(isodow from d)::int $$;

-- 元号の開始日（1=明治 … 5=令和）
create or replace function hikarikit._era_start(era int) returns date
language sql immutable as $$
    select (array['1868-01-25', '1912-07-30', '1926-12-25', '1989-01-08', '2019-05-01'])[era]::date
$$;

-- ---- 和暦 -------------------------------------------------------------------

-- 元号の番号（明治=1 大正=2 昭和=3 平成=4 令和=5）。1873-01-01 より前は RANGE
create or replace function hikarikit.dates_wareki_era_code(d date) returns int
language plpgsql immutable strict as $$
begin
    if d < date '1873-01-01' then
        raise exception 'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません: %', d using errcode = 'UF001';
    end if;
    return case when d >= date '2019-05-01' then 5
                when d >= date '1989-01-08' then 4
                when d >= date '1926-12-25' then 3
                when d >= date '1912-07-30' then 2
                else 1 end;
end
$$;

-- 元号の名前（明治 … 令和）。番号が不正なら INVALID
create or replace function hikarikit.dates_wareki_era_kanji(era int) returns text
language plpgsql immutable strict as $$
begin
    if era < 1 or era > 5 then
        raise exception 'INVALID: [HK-COM-0001] 元号の番号が不正です: %', era using errcode = 'UF002';
    end if;
    return (array['明治', '大正', '昭和', '平成', '令和'])[era];
end
$$;

-- 和暦の年（元年は 1）は dates_wareki_era_year（日付の計算モジュール dates_calc）


-- 元号の番号・和暦年・月・日 → 日付。その元号の期間に無い日付（平成31年5月1日 など）は INVALID
create or replace function hikarikit.dates_wareki_to_date(era int, era_year int, month int, day int) returns date
language plpgsql immutable strict as $$
declare
    sy int;
    y  int;
    d  date;
    nm text;
begin
    if era < 1 or era > 5 then
        raise exception 'INVALID: [HK-COM-0001] 元号の番号が不正です: %', era using errcode = 'UF002';
    end if;
    nm := (array['明治', '大正', '昭和', '平成', '令和'])[era];
    sy := hikarikit._year(hikarikit._era_start(era));
    if era_year < 1 or era_year > 9999 - sy + 1 then
        raise exception 'INVALID: [HK-DATE-0005] 和暦の年が不正です: %', era_year using errcode = 'UF002';
    end if;
    y := sy + era_year - 1;
    if month < 1 or month > 12 or day < 1 or day > hikarikit._days_in_month(y, month) then
        raise exception 'INVALID: [HK-COM-0002] 存在しない日付です: %', nm || era_year || '年' || month || '月' || day || '日' using errcode = 'UF002';
    end if;
    d := make_date(y, month, day);
    if d < date '1873-01-01' then
        raise exception 'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません: %', d using errcode = 'UF001';
    end if;
    if hikarikit.dates_wareki_era_code(d) <> era then
        raise exception 'INVALID: [HK-DATE-0004] %の期間外です: %', nm, nm || era_year || '年' || month || '月' || day || '日' using errcode = 'UF002';
    end if;
    return d;
end
$$;

-- 和暦の文字列にする（style は上の表）
create or replace function hikarikit.dates_wareki_format(d date, style int default 0) returns text
language plpgsql immutable strict as $$
declare
    code int := hikarikit.dates_wareki_era_code(d);
    ey   int := hikarikit._year(d) - hikarikit._year(hikarikit._era_start(code)) + 1;
    m    int := extract(month from d)::int;
    dd   int := extract(day from d)::int;
    nm   text := (array['明治', '大正', '昭和', '平成', '令和'])[code];
    lt   text := (array['M', 'T', 'S', 'H', 'R'])[code];
begin
    case style
        when 0 then
            return nm || case when ey = 1 then '元' else ey::text end || '年' || m || '月' || dd || '日';
        when 1 then
            return nm || ey || '年' || m || '月' || dd || '日';
        when 2 then
            return lt || ey || '.' || m || '.' || dd;
        when 3 then
            return lt || case when ey < 10 then '0' || ey else ey::text end || '.' || lpad(m::text, 2, '0') || '.' || lpad(dd::text, 2, '0');
        else
            raise exception 'INVALID: [HK-COM-0001] 書式の番号が不正です: %', style using errcode = 'UF002';
    end case;
end
$$;

-- 和暦の文字列を読む。
--   令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日 / R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１
-- 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
create or replace function hikarikit.dates_wareki_parse(input text) returns date
language plpgsql immutable as $$
declare
    s    text := '';
    ch   text;
    c    int;
    i    int;
    n    int;
    pos  int := 1;          -- 1 始まり
    era  int := 0;
    kanji text[] := array['明治', '大正', '昭和', '平成', '令和'];
    shortk text := '明大昭平令';
    letters text := 'MTSHR';
    ey int; m int; dd int;
    sep1 int; sep2 int;
begin
    if input is null then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: (null)' using errcode = 'UF003';
    end if;
    -- 正規化: 空白を除き、全角英数記号を半角にする
    for i in 1 .. length(input) loop
        ch := substr(input, i, 1);
        c := ascii(ch);
        if ch in (' ', E'\t', E'\r', E'\n', E'　') then
            continue;
        end if;
        if c >= 65281 and c <= 65374 then   -- U+FF01〜U+FF5E
            ch := chr(c - 65248);
        end if;
        s := s || ch;
    end loop;
    -- 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
    if s ~ '^[1-5][0-9]{6}$' then
        s := substr(letters, left(s, 1)::int, 1) || substr(s, 2, 2) || '.' || substr(s, 4, 2) || '.' || substr(s, 6, 2);
    end if;

    for i in 1 .. 5 loop
        if left(s, 2) = kanji[i] then
            era := i;
            pos := 3;
            exit;
        end if;
    end loop;
    if era = 0 then
        for i in 1 .. 5 loop
            if left(s, 1) = substr(shortk, i, 1) then
                era := i;
                pos := 2;
                exit;
            end if;
        end loop;
    end if;
    if era = 0 and s <> '' and ascii(left(s, 1)) < 128 then
        era := strpos(letters, upper(left(s, 1)));
        if era > 0 then
            pos := 2;
        end if;
    end if;
    if era = 0 then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
    end if;

    -- 和暦の年
    if substr(s, pos, 1) = '元' then
        ey := 1;
        pos := pos + 1;
    else
        n := 0; ey := 0;
        while pos <= length(s) and ascii(substr(s, pos, 1)) between 48 and 57 loop
            if n >= 4 then
                raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
            end if;
            ey := ey * 10 + (ascii(substr(s, pos, 1)) - 48);
            pos := pos + 1; n := n + 1;
        end loop;
        if n = 0 then
            raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
        end if;
    end if;

    -- 区切り（1=漢字 2=記号 0=なし）
    ch := substr(s, pos, 1);
    sep1 := case when ch = '年' then 1 when ch in ('.', '/', '-') then 2 else 0 end;
    if sep1 = 0 then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
    end if;
    pos := pos + 1;

    n := 0; m := 0;
    while pos <= length(s) and ascii(substr(s, pos, 1)) between 48 and 57 loop
        if n >= 4 then
            raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
        end if;
        m := m * 10 + (ascii(substr(s, pos, 1)) - 48);
        pos := pos + 1; n := n + 1;
    end loop;
    if n = 0 then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
    end if;

    ch := substr(s, pos, 1);
    sep2 := case when ch = '月' then 1 when ch in ('.', '/', '-') then 2 else 0 end;
    if sep2 = 0 or sep1 <> sep2 then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
    end if;
    pos := pos + 1;

    n := 0; dd := 0;
    while pos <= length(s) and ascii(substr(s, pos, 1)) between 48 and 57 loop
        if n >= 4 then
            raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
        end if;
        dd := dd * 10 + (ascii(substr(s, pos, 1)) - 48);
        pos := pos + 1; n := n + 1;
    end loop;
    if n = 0 then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
    end if;
    if sep1 = 1 and substr(s, pos, 1) = '日' then
        pos := pos + 1;
    end if;
    if pos <> length(s) + 1 then
        raise exception 'PARSE: [HK-DATE-0006] 和暦として読めません: %', input using errcode = 'UF003';
    end if;
    return hikarikit.dates_wareki_to_date(era, ey, m, dd);
end
$$;

-- ---- 祝日 -------------------------------------------------------------------

-- y 年 m 月の第 n 月曜日の日
create or replace function hikarikit._nth_monday(y int, m int, n int) returns int
language sql immutable as $$
    select 1 + ((8 - hikarikit._isodow(make_date(y, m, 1))) % 7) + 7 * (n - 1)
$$;

-- 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）
create or replace function hikarikit._vernal_equinox(y int) returns int
language sql immutable as $$
    select case when y <= 1979
        then trunc(20.8357 + 0.242194 * (y - 1980) - ((y - 1983) / 4))::int
        else trunc(20.8431 + 0.242194 * (y - 1980) - ((y - 1980) / 4))::int end
$$;

-- 秋分日
create or replace function hikarikit._autumnal_equinox(y int) returns int
language sql immutable as $$
    select case when y <= 1979
        then trunc(23.2588 + 0.242194 * (y - 1980) - ((y - 1983) / 4))::int
        else trunc(23.2488 + 0.242194 * (y - 1980) - ((y - 1980) / 4))::int end
$$;

-- 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null
create or replace function hikarikit._holiday_national(date_ date) returns text
language plpgsql immutable as $$
declare
    y int := hikarikit._year(date_);
    m int := extract(month from date_)::int;
    d int := extract(day from date_)::int;
begin
    if y < 1955 or y > 2099 then
        return null;
    end if;
    case m
    when 1 then
        if d = 1 then return '元日'; end if;
        if (case when y <= 1999 then d = 15 else d = hikarikit._nth_monday(y, 1, 2) end) then
            return '成人の日';
        end if;
    when 2 then
        if d = 11 and y >= 1967 then return '建国記念の日'; end if;
        if d = 23 and y >= 2020 then return '天皇誕生日'; end if;
        if y = 1989 and d = 24 then return '大喪の礼'; end if;
    when 3 then
        if d = hikarikit._vernal_equinox(y) then return '春分の日'; end if;
    when 4 then
        if d = 29 then
            return case when y <= 1988 then '天皇誕生日' when y <= 2006 then 'みどりの日' else '昭和の日' end;
        end if;
        if y = 1959 and d = 10 then return '結婚の儀'; end if;
    when 5 then
        if d = 3 then return '憲法記念日'; end if;
        if d = 4 and y >= 2007 then return 'みどりの日'; end if;
        if d = 5 then return 'こどもの日'; end if;
        if y = 2019 and d = 1 then return '休日（祝日扱い）'; end if;
    when 6 then
        if y = 1993 and d = 9 then return '結婚の儀'; end if;
    when 7 then
        if y = 2020 then
            return case when d = 23 then '海の日' when d = 24 then 'スポーツの日' else null end;
        end if;
        if y = 2021 then
            return case when d = 22 then '海の日' when d = 23 then 'スポーツの日' else null end;
        end if;
        if y >= 1996 and y <= 2002 and d = 20 then return '海の日'; end if;
        if y >= 2003 and d = hikarikit._nth_monday(y, 7, 3) then return '海の日'; end if;
    when 8 then
        if y = 2020 then
            return case when d = 10 then '山の日' else null end;
        end if;
        if y = 2021 then
            return case when d = 8 then '山の日' else null end;
        end if;
        if y >= 2016 and d = 11 then return '山の日'; end if;
    when 9 then
        if d = hikarikit._autumnal_equinox(y) then return '秋分の日'; end if;
        if y >= 1966 and y <= 2002 and d = 15 then return '敬老の日'; end if;
        if y >= 2003 and d = hikarikit._nth_monday(y, 9, 3) then return '敬老の日'; end if;
    when 10 then
        if y = 2020 or y = 2021 then
            return null;   -- 五輪の年は 7 月へ移動
        end if;
        if y >= 1966 and y <= 1999 and d = 10 then return '体育の日'; end if;
        if y >= 2000 and d = hikarikit._nth_monday(y, 10, 2) then
            return case when y <= 2018 then '体育の日' when y = 2019 then '体育の日（スポーツの日）' else 'スポーツの日' end;
        end if;
        if y = 2019 and d = 22 then return '休日（祝日扱い）'; end if;
    when 11 then
        if d = 3 then return '文化の日'; end if;
        if d = 23 then return '勤労感謝の日'; end if;
        if y = 1990 and d = 12 then return '即位礼正殿の儀'; end if;
    when 12 then
        if d = 23 and y >= 1989 and y <= 2018 then return '天皇誕生日'; end if;
    else
        null;
    end case;
    return null;
end
$$;

-- 祝日・休日の名称（振替休日・国民の休日は「休日」）。祝日でなければ null。1955〜2099 年だけ扱い、範囲外は RANGE
create or replace function hikarikit.dates_holidays_name_of(d date) returns text
language plpgsql immutable strict as $$
declare
    name text;
    k    date;
    prev date := d - 1;
    y    int := hikarikit._year(d);
begin
    if d < date '0001-01-01' or y < 1955 or y > 2099 then
        raise exception 'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけ扱えます: %', d using errcode = 'UF001';
    end if;
    name := hikarikit._holiday_national(d);
    if name is not null then
        return name;
    end if;
    -- 振替休日（2007 年〜: 日曜の祝日の次の、祝日でない最初の日）
    if d >= date '2007-01-02' then
        k := prev;
        while hikarikit._holiday_national(k) is not null loop
            if hikarikit._isodow(k) = 7 and k >= date '2007-01-01' then
                return '休日';
            end if;
            k := k - 1;
        end loop;
    end if;
    -- 振替休日（1973-04-12〜2006 年: 日曜の祝日の翌日）
    if prev >= date '1973-04-12' and prev < date '2007-01-01'
       and hikarikit._isodow(prev) = 7 and hikarikit._holiday_national(prev) is not null then
        return '休日';
    end if;
    -- 国民の休日（前後が祝日の日）
    if d >= date '1985-12-27' and hikarikit._holiday_national(prev) is not null
       and hikarikit._holiday_national(d + 1) is not null then
        if d >= date '2007-01-01' or hikarikit._isodow(d) <> 7 then
            return '休日';
        end if;
    end if;
    return null;
end
$$;

-- 祝日・休日なら true。範囲外は RANGE
create or replace function hikarikit.dates_holidays_is_holiday(d date) returns boolean
language sql immutable strict as $$
    select hikarikit.dates_holidays_name_of(d) is not null
$$;

-- ---- 営業日 -----------------------------------------------------------------

-- 営業日なら true。祝日を見る設定（flags に 4）で範囲外の年は RANGE
create or replace function hikarikit.dates_business_calendar_is_business_day(d date, flags int default 7, closed_days date[] default '{}')
returns boolean
language plpgsql immutable as $$
declare
    w int;
    m int;
    dd int;
begin
    if d is null then
        return null;
    end if;
    w := hikarikit._isodow(d);
    m := extract(month from d)::int;
    dd := extract(day from d)::int;
    if (flags & 1) <> 0 and w = 6 then return false; end if;
    if (flags & 2) <> 0 and w = 7 then return false; end if;
    if (flags & 8) <> 0 and ((m = 12 and dd >= 29) or (m = 1 and dd <= 3)) then return false; end if;
    if (flags & 16) <> 0 and ((m = 12 and dd = 31) or (m = 1 and dd <= 3)) then return false; end if;
    if (flags & 4) <> 0 and hikarikit.dates_holidays_is_holiday(d) then return false; end if;
    return not coalesce(d = any (closed_days), false);
end
$$;

-- step 日ずつ動いて最初の営業日（内部）
create or replace function hikarikit._bd_step(d date, step int, flags int, closed_days date[]) returns date
language plpgsql immutable as $$
declare
    x date := d;
begin
    for i in 1 .. 366 loop
        x := x + step;
        if x < date '0001-01-01' or x > date '9999-12-31' then
            raise exception 'RANGE: [HK-DATE-0002] 日付が範囲外になりました' using errcode = 'UF001';
        end if;
        if hikarikit.dates_business_calendar_is_business_day(x, flags, closed_days) then
            return x;
        end if;
    end loop;
    raise exception 'INVALID: [HK-DATE-0008] 営業日が見つかりません（休みが続きすぎます）' using errcode = 'UF002';
end
$$;

-- n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）
create or replace function hikarikit.dates_business_calendar_add_business_days(d date, n int, flags int default 7, closed_days date[] default '{}')
returns date
language plpgsql immutable as $$
declare
    x date := d;
    s int := case when n >= 0 then 1 else -1 end;
begin
    if d is null or n is null then
        return null;
    end if;
    for i in 1 .. abs(n) loop
        x := hikarikit._bd_step(x, s, flags, closed_days);
    end loop;
    return x;
end
$$;

-- 休みの日を営業日に寄せる。営業日ならそのまま
create or replace function hikarikit.dates_business_calendar_adjust(d date, mode int, flags int default 7, closed_days date[] default '{}')
returns date
language plpgsql immutable as $$
declare
    f date;
    p date;
begin
    if d is null then
        return null;
    end if;
    if mode is null or mode < 0 or mode > 4 then
        raise exception 'INVALID: [HK-COM-0001] 寄せ方の番号が不正です: %', mode using errcode = 'UF002';
    end if;
    if mode = 0 or hikarikit.dates_business_calendar_is_business_day(d, flags, closed_days) then
        return d;
    end if;
    case mode
        when 1 then
            return hikarikit._bd_step(d, 1, flags, closed_days);
        when 2 then
            return hikarikit._bd_step(d, -1, flags, closed_days);
        when 3 then
            f := hikarikit._bd_step(d, 1, flags, closed_days);
            if extract(month from f) = extract(month from d) then return f; end if;
            return hikarikit._bd_step(d, -1, flags, closed_days);
        else
            p := hikarikit._bd_step(d, -1, flags, closed_days);
            if extract(month from p) = extract(month from d) then return p; end if;
            return hikarikit._bd_step(d, 1, flags, closed_days);
    end case;
end
$$;

-- from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）
create or replace function hikarikit.dates_business_calendar_count_business_days(from_date date, to_date date, flags int default 7, closed_days date[] default '{}')
returns bigint
language plpgsql immutable as $$
declare
    a date;
    b date;
    sign int := 1;
    c bigint := 0;
    x date;
begin
    if from_date is null or to_date is null then
        return null;
    end if;
    if from_date > to_date then
        a := to_date; b := from_date; sign := -1;
    else
        a := from_date; b := to_date;
    end if;
    x := a;
    while x <= b loop
        if hikarikit.dates_business_calendar_is_business_day(x, flags, closed_days) then
            c := c + 1;
        end if;
        x := x + 1;
    end loop;
    return c * sign;
end
$$;

-- 締め日・支払日の計算（例: 20日締め翌月10日払い）。
--   closing_day: 締め日（0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末））
--   months_after: 締めの月から何か月後に払うか（0=当月 1=翌月 2=翌々月）
--   pay_day: 支払日（0 なら月末）。mode: 支払日が休みのときの寄せ方
create or replace function hikarikit.dates_business_calendar_payment_date(d date, closing_day int, months_after int, pay_day int, mode int,
                                                       flags int default 7, closed_days date[] default '{}')
returns date
language plpgsql immutable as $$
declare
    ym date;
    dim int;
    close_ int;
    pd int;
begin
    if d is null then
        return null;
    end if;
    if closing_day < 0 or (closing_day > 31 and closing_day <> 99) or pay_day < 0 or (pay_day > 31 and pay_day <> 99) or months_after < 0 or months_after > 120 then
        -- 寄せ方の番号も不正なら、手本の実行役と同じく番号の誤りを先に言う（止まる入力・種類は変わらない）
        if mode is null or mode < 0 or mode > 4 then
            raise exception 'INVALID: [HK-COM-0001] 寄せ方の番号が不正です: %', mode using errcode = 'UF002';
        end if;
        raise exception 'INVALID: [HK-DATE-0009] 締め日・支払日の指定が不正です' using errcode = 'UF002';
    end if;
    ym := date_trunc('month', d)::date;
    dim := hikarikit._days_in_month(hikarikit._year(ym), extract(month from ym)::int);
    close_ := case when closing_day = 0 or closing_day > dim then dim else closing_day end;
    if extract(day from d) > close_ then
        ym := (ym + interval '1 month')::date;
    end if;
    ym := (ym + months_after * interval '1 month')::date;
    if hikarikit._year(ym) > 9999 then
        raise exception 'RANGE: [HK-DATE-0002] 日付が範囲外になりました' using errcode = 'UF001';
    end if;
    dim := hikarikit._days_in_month(hikarikit._year(ym), extract(month from ym)::int);
    pd := case when pay_day = 0 or pay_day > dim then dim else pay_day end;
    return hikarikit.dates_business_calendar_adjust(ym + (pd - 1), mode, flags, closed_days);
end
$$;

-- その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
-- n=0 や、その月の営業日の数を超える n は INVALID
create or replace function hikarikit.dates_business_calendar_nth_business_day_of_month(year int, month int, n int, flags int default 7, closed_days date[] default '{}')
returns date
language plpgsql immutable as $$
declare
    dim int;
    cnt int := 0;
    target int;
    x date;
begin
    if n is null or n = 0 or month < 1 or month > 12 then
        raise exception 'INVALID: [HK-DATE-0010] n または月が不正です' using errcode = 'UF002';
    end if;
    if year < 1 or year > 9999 then
        raise exception 'RANGE: [HK-DATE-0011] 年が範囲外です: %', year using errcode = 'UF001';
    end if;
    dim := hikarikit._days_in_month(year, month);
    target := abs(n);
    for i in 1 .. dim loop
        x := make_date(year, month, case when n > 0 then i else dim + 1 - i end);
        if hikarikit.dates_business_calendar_is_business_day(x, flags, closed_days) then
            cnt := cnt + 1;
            if cnt = target then
                return x;
            end if;
        end if;
    end loop;
    raise exception 'INVALID: [HK-DATE-0012] %年%月の営業日は % 日しかありません', year, month, cnt using errcode = 'UF002';
end
$$;

-- その月の最初の営業日
create or replace function hikarikit.dates_business_calendar_first_business_day(year int, month int, flags int default 7, closed_days date[] default '{}')
returns date language sql immutable as $$
    select hikarikit.dates_business_calendar_nth_business_day_of_month(year, month, 1, flags, closed_days)
$$;

-- その月の最後の営業日
create or replace function hikarikit.dates_business_calendar_last_business_day(year int, month int, flags int default 7, closed_days date[] default '{}')
returns date language sql immutable as $$
    select hikarikit.dates_business_calendar_nth_business_day_of_month(year, month, -1, flags, closed_days)
$$;

-- ---- 年齢・学年 -----------------------------------------------------------------

-- 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。基準日が生年月日より前なら INVALID
create or replace function hikarikit.dates_ages_age(birth date, on_date date) returns int
language plpgsql immutable strict as $$
declare
    a int;
begin
    if on_date < birth then
        raise exception 'INVALID: [HK-DATE-0007] 基準日が生年月日より前です' using errcode = 'UF002';
    end if;
    a := hikarikit._year(on_date) - hikarikit._year(birth);
    if extract(month from on_date)::int * 100 + extract(day from on_date)::int
       < extract(month from birth)::int * 100 + extract(day from birth)::int then
        a := a - 1;
    end if;
    return a;
end
$$;

-- 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる
create or replace function hikarikit.dates_ages_school_entry_year(birth date) returns int
language sql immutable strict as $$
    select case when extract(month from birth)::int * 100 + extract(day from birth)::int <= 401
                then hikarikit._year(birth) + 6 else hikarikit._year(birth) + 7 end
$$;
