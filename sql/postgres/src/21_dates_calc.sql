-- JP Hikari Kit SQL 版: 日付の計算モジュール（dates_calc）
-- 曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。手本は Python 版 hikarikit/dates_calc。
-- 日付は date 型。範囲は 0001-01-01〜9999-12-31（外は RANGE）。列挙の番号の誤りは INVALID。浮動小数点は使わない。
-- 一覧を返す関数（list）は returns table (ord int, value …)、表を返す関数は列つきの表値関数。
-- 引数の省略: 曜日の style=0・include=false・end_mode=0・leap_mode=0・start=0・start_month=4・weekdays=127 など。

-- ---- 内部 ---------------------------------------------------------------

-- エラーのメッセージは「種類: [番号] 文面」。番号（HK-DATE-0002 など）は呼ぶ側が渡す。種類は頭で見分けられるので、番号を付ける前と同じ使い方ができる。
create or replace function hikarikit._e_range(code text, msg text default '日付が範囲外です') returns void
language plpgsql as $$
begin
    raise exception 'RANGE: [%] %', code, msg using errcode = 'UF001';
end
$$;

create or replace function hikarikit._e_invalid(code text, msg text default '不正な値です') returns void
language plpgsql as $$
begin
    raise exception 'INVALID: [%] %', code, msg using errcode = 'UF002';
end
$$;

create or replace function hikarikit._e_parse(code text, msg text default '読み取れません') returns void
language plpgsql as $$
begin
    raise exception 'PARSE: [%] %', code, msg using errcode = 'UF003';
end
$$;

-- カレンダーの定義の誤り。場所（yearly:2 など）が付く。場所が null なら付けない（空文字なら 'INVALID@:' になる）
create or replace function hikarikit._e_invalid_at(code text, loc text default null, msg text default 'カレンダーの定義が不正です') returns void
language plpgsql as $$
begin
    if loc is null then
        raise exception 'INVALID: [%] %', code, msg using errcode = 'UF002';
    end if;
    raise exception 'INVALID@%: [%] %', loc, code, msg using errcode = 'UF002';
end
$$;

-- 切り下げの商と、割る数と同じ符号の余り
create or replace function hikarikit._fdiv(a bigint, b bigint) returns bigint
language sql immutable as $$ select (a - (((a % b) + b) % b)) / b $$;

create or replace function hikarikit._fmod(a bigint, b bigint) returns bigint
language sql immutable as $$ select ((a % b) + b) % b $$;

-- 0001-01-01 を 1 とする通日（範囲外の日付は RANGE）
create or replace function hikarikit._ord(d date) returns int
language plpgsql immutable as $$
begin
    if d < date '0001-01-01' or d > date '9999-12-31' then
        perform hikarikit._e_range('HK-DATE-0002');
    end if;
    return d - date '0001-01-01' + 1;
end
$$;

-- 通日 → 日付（0001-01-01〜9999-12-31 の外は RANGE）
create or replace function hikarikit._dt(n bigint) returns date
language plpgsql immutable as $$
begin
    if n < 1 or n > 3652059 then
        perform hikarikit._e_range('HK-DATE-0002');
    end if;
    return date '0001-01-01' + (n - 1)::int;
end
$$;

-- 年月日 → 通日（年は 1 以上なら 9999 を超えてもよい。表の外の年を読むときの内部用）
create or replace function hikarikit._to_ord(y bigint, m int, d int) returns bigint
language sql immutable as $$
    select (y - 1) * 365 + (y - 1) / 4 - (y - 1) / 100 + (y - 1) / 400
           + (array[0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334])[m]
           + case when m > 2 and ((y % 4 = 0 and y % 100 <> 0) or y % 400 = 0) then 1 else 0 end + d
$$;

create or replace function hikarikit._is_leap(y bigint) returns boolean
language sql immutable as $$ select (y % 4 = 0 and y % 100 <> 0) or y % 400 = 0 $$;

create or replace function hikarikit._dim(y bigint, m int) returns int
language sql immutable as $$
    select case m when 2 then case when hikarikit._is_leap(y) then 29 else 28 end
                  when 4 then 30 when 6 then 30 when 9 then 30 when 11 then 30 else 31 end
$$;

create or replace function hikarikit._need_year(y bigint) returns void
language plpgsql immutable as $$
begin
    if y < 1 or y > 9999 then perform hikarikit._e_range('HK-DATE-0011', '年は 1〜9999 です'); end if;
end
$$;

create or replace function hikarikit._need_month(m int) returns void
language plpgsql immutable as $$
begin
    if m < 1 or m > 12 then perform hikarikit._e_invalid('HK-CALC-0003', '月は 1〜12 です'); end if;
end
$$;

create or replace function hikarikit._need_start(sm int) returns void
language plpgsql immutable as $$
begin
    if sm < 1 or sm > 12 then perform hikarikit._e_invalid('HK-CALC-0004', '年度の始まりの月は 1〜12 です'); end if;
end
$$;

-- ISO の曜日（月=1 … 日=7）
create or replace function hikarikit._wd(d date) returns int language sql immutable as $$ select extract(isodow from d)::int $$;

create or replace function hikarikit._yi(d date) returns int language sql immutable as $$ select extract(year from d)::int $$;
create or replace function hikarikit._mi(d date) returns int language sql immutable as $$ select extract(month from d)::int $$;
create or replace function hikarikit._di(d date) returns int language sql immutable as $$ select extract(day from d)::int $$;

-- 年月（YYYY-MM）を読む。戻りは 年*100+月。形の誤り・月の誤りは INVALID、0000 年は RANGE
create or replace function hikarikit._parse_ym(s text) returns int
language plpgsql immutable as $$
declare
    y int;
    m int;
begin
    if s !~ '^[0-9]{4}-[0-9]{2}$' then
        perform hikarikit._e_invalid('HK-CALC-0002', 'YYYY-MM の形ではありません');
    end if;
    y := substr(s, 1, 4)::int;
    m := substr(s, 6, 2)::int;
    if m < 1 or m > 12 then perform hikarikit._e_invalid('HK-CALC-0003', '月は 1〜12 です'); end if;
    if y < 1 then perform hikarikit._e_range('HK-DATE-0002'); end if;
    return y * 100 + m;
end
$$;

create or replace function hikarikit._fmt_ym(y bigint, m int) returns text
language sql immutable as $$ select lpad(y::text, 4, '0') || '-' || lpad(m::text, 2, '0') $$;

-- 年月に k か月を足す。戻りは 年*100+月（年が 1〜9999 の外なら RANGE）
create or replace function hikarikit._ym_add(y int, m int, k bigint) returns int
language plpgsql immutable as $$
declare
    t  bigint := y::bigint * 12 + (m - 1) + k;
    y2 bigint := hikarikit._fdiv(t, 12);
begin
    if y2 < 1 or y2 > 9999 then perform hikarikit._e_range('HK-DATE-0002'); end if;
    return (y2 * 100 + hikarikit._fmod(t, 12) + 1)::int;
end
$$;

-- 月を足す（end_mode: 0 丸める・1 あふれる・2 月末を保つ）
create or replace function hikarikit._add_months(d date, k bigint, mode int) returns date
language plpgsql immutable as $$
declare
    y int := hikarikit._yi(d);
    m int := hikarikit._mi(d);
    dd int := hikarikit._di(d);
    ym int;
    y2 int;
    m2 int;
    dm int;
begin
    if mode not in (0, 1, 2) then perform hikarikit._e_invalid('HK-COM-0001', '月末の扱いは 0・1・2 です'); end if;
    ym := hikarikit._ym_add(y, m, k);
    y2 := ym / 100;
    m2 := ym % 100;
    dm := hikarikit._dim(y2, m2);
    if mode = 1 and dd > dm then
        return hikarikit._dt(hikarikit._to_ord(y2, m2, dm) + (dd - dm));
    end if;
    if mode = 2 and dd = hikarikit._dim(y, m) then
        return make_date(y2, m2, dm);
    end if;
    return make_date(y2, m2, least(dd, dm));
end
$$;

-- 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）
create or replace function hikarikit._diff_months(a date, b date) returns int
language plpgsql immutable as $$
declare
    m0 int;
begin
    if b < a then
        return -hikarikit._diff_months(b, a);
    end if;
    m0 := (hikarikit._yi(b) * 12 + hikarikit._mi(b)) - (hikarikit._yi(a) * 12 + hikarikit._mi(a));
    if hikarikit._add_months(a, m0, 0) <= b then return m0; end if;
    return m0 - 1;
end
$$;

-- 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
create or replace function hikarikit._week_offset(d date, start int) returns int
language plpgsql immutable as $$
begin
    if start = 0 then return hikarikit._wd(d) - 1; end if;
    if start = 1 then return hikarikit._wd(d) % 7; end if;
    perform hikarikit._e_invalid('HK-COM-0001', '週の始まりは 0（月曜）か 1（日曜）です');
    return 0;
end
$$;

-- ---- 曜日 ---------------------------------------------------------------

-- 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土
create or replace function hikarikit.dates_calc_weekday(d date, style int default 0) returns int
language plpgsql immutable strict as $$
declare
    w int := hikarikit._wd(d);
begin
    if style = 0 then return w; end if;
    if style = 1 then return w % 7; end if;
    perform hikarikit._e_invalid('HK-COM-0001', 'style は 0 か 1 です');
    return 0;
end
$$;

-- 曜日の名前。style 0 月・1 月曜日・2 Mon・3 Monday
create or replace function hikarikit.dates_calc_weekday_name(d date, style int default 0) returns text
language plpgsql immutable strict as $$
declare
    w int := hikarikit._wd(d);
begin
    if style = 0 then return substr('月火水木金土日', w, 1); end if;
    if style = 1 then return substr('月火水木金土日', w, 1) || '曜日'; end if;
    if style = 2 then return (array['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])[w]; end if;
    if style = 3 then return (array['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'])[w]; end if;
    perform hikarikit._e_invalid('HK-COM-0001', 'style は 0〜3 です');
    return null;
end
$$;

create or replace function hikarikit.dates_calc_is_weekend(d date) returns boolean
language sql immutable strict as $$ select hikarikit._wd(d) >= 6 $$;

-- その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める
create or replace function hikarikit.dates_calc_next_weekday(d date, weekday int, include boolean default false) returns date
language plpgsql immutable strict as $$
declare
    n int := hikarikit._ord(d);
    delta int;
begin
    if weekday < 1 or weekday > 7 then perform hikarikit._e_invalid('HK-COM-0001', '曜日は 1〜7 です'); end if;
    delta := hikarikit._fmod(weekday - hikarikit._wd(d), 7);
    if delta = 0 and not include then delta := 7; end if;
    return hikarikit._dt(n + delta);
end
$$;

create or replace function hikarikit.dates_calc_prev_weekday(d date, weekday int, include boolean default false) returns date
language plpgsql immutable strict as $$
declare
    n int := hikarikit._ord(d);
    delta int;
begin
    if weekday < 1 or weekday > 7 then perform hikarikit._e_invalid('HK-COM-0001', '曜日は 1〜7 です'); end if;
    delta := hikarikit._fmod(hikarikit._wd(d) - weekday, 7);
    if delta = 0 and not include then delta := 7; end if;
    return hikarikit._dt(n - delta);
end
$$;

-- 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID
create or replace function hikarikit.dates_calc_nth_weekday(year int, month int, n int, weekday int) returns date
language plpgsql immutable strict as $$
declare
    first date;
    dm int;
    day int;
begin
    perform hikarikit._need_month(month);
    if weekday < 1 or weekday > 7 or n = 0 or n > 5 or n < -5 then
        perform hikarikit._e_invalid('HK-CALC-0005', 'n か曜日が範囲外です');
    end if;
    perform hikarikit._need_year(year);
    first := make_date(year, month, 1);
    dm := hikarikit._dim(year, month);
    if n > 0 then
        day := 1 + hikarikit._fmod(weekday - hikarikit._wd(first), 7) + 7 * (n - 1);
    else
        day := dm - hikarikit._fmod(hikarikit._wd(first + (dm - 1)) - weekday, 7) - 7 * (-n - 1);
    end if;
    if day < 1 or day > dm then
        perform hikarikit._e_invalid('HK-CALC-0006', 'その月に該当の日がありません');
    end if;
    return first + (day - 1);
end
$$;

-- ---- 足し引き -------------------------------------------------------------

create or replace function hikarikit.dates_calc_add_days(d date, n int) returns date
language sql immutable strict as $$ select hikarikit._dt(hikarikit._ord(d)::bigint + n) $$;

create or replace function hikarikit.dates_calc_add_weeks(d date, n int) returns date
language sql immutable strict as $$ select hikarikit._dt(hikarikit._ord(d)::bigint + 7::bigint * n) $$;

create or replace function hikarikit.dates_calc_add_months(d date, n int, end_mode int default 0) returns date
language sql immutable strict as $$ select hikarikit._add_months(d, n, end_mode) $$;

-- 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う
create or replace function hikarikit.dates_calc_add_years(d date, n int, leap_mode int default 0) returns date
language plpgsql immutable strict as $$
declare
    y2 bigint;
    m int := hikarikit._mi(d);
    dd int := hikarikit._di(d);
begin
    if leap_mode not in (0, 1) then perform hikarikit._e_invalid('HK-COM-0001', 'leap_mode は 0 か 1 です'); end if;
    y2 := hikarikit._yi(d)::bigint + n;
    perform hikarikit._need_year(y2);
    if m = 2 and dd = 29 and not hikarikit._is_leap(y2) then
        if leap_mode = 0 then return make_date(y2::int, 2, 28); end if;
        return make_date(y2::int, 3, 1);
    end if;
    return make_date(y2::int, m, dd);
end
$$;

create or replace function hikarikit.dates_calc_add_ymd(d date, years int, months int, days int, end_mode int default 0) returns date
language plpgsql immutable strict as $$
declare
    r date := hikarikit._add_months(d, years::bigint * 12 + months, end_mode);
begin
    return hikarikit._dt(hikarikit._ord(r)::bigint + days);
end
$$;

-- ---- 差 -----------------------------------------------------------------

create or replace function hikarikit.dates_calc_diff_days(from_date date, to_date date) returns int
language sql immutable strict as $$ select hikarikit._ord(to_date) - hikarikit._ord(from_date) $$;

-- 0 の方へ切り捨てる
create or replace function hikarikit.dates_calc_diff_weeks(from_date date, to_date date) returns int
language sql immutable strict as $$ select (hikarikit._ord(to_date) - hikarikit._ord(from_date)) / 7 $$;

create or replace function hikarikit.dates_calc_diff_months(from_date date, to_date date) returns int
language sql immutable strict as $$
    select hikarikit._diff_months(from_date, to_date) + 0 * hikarikit._ord(from_date) + 0 * hikarikit._ord(to_date)
$$;

create or replace function hikarikit.dates_calc_diff_years(from_date date, to_date date) returns int
language sql immutable strict as $$
    select hikarikit._diff_months(from_date, to_date) / 12 + 0 * hikarikit._ord(from_date) + 0 * hikarikit._ord(to_date)
$$;

-- [年, 月, 日]。to が from より前なら INVALID
create or replace function hikarikit.dates_calc_diff_ymd(from_date date, to_date date) returns table (ord int, value int)
language plpgsql immutable strict as $$
declare
    a int := hikarikit._ord(from_date);
    b int := hikarikit._ord(to_date);
    m int;
    base date;
begin
    if b < a then perform hikarikit._e_invalid('HK-CALC-0007', '終了日が開始日より前です'); end if;
    m := hikarikit._diff_months(from_date, to_date);
    base := hikarikit._add_months(from_date, m, 0);
    return query values (1, m / 12), (2, m % 12), (3, to_date - base);
end
$$;

-- ---- 月・年 ---------------------------------------------------------------

create or replace function hikarikit.dates_calc_first_of_month(d date) returns date
language sql immutable strict as $$ select (date_trunc('month', d))::date + 0 * hikarikit._ord(d) $$;

create or replace function hikarikit.dates_calc_end_of_month(d date) returns date
language sql immutable strict as $$
    select make_date(hikarikit._yi(d), hikarikit._mi(d), hikarikit._dim(hikarikit._yi(d), hikarikit._mi(d))) + 0 * hikarikit._ord(d)
$$;

create or replace function hikarikit.dates_calc_days_in_month(year int, month int) returns int
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_month(month);
    perform hikarikit._need_year(year);
    return hikarikit._dim(year, month);
end
$$;

create or replace function hikarikit.dates_calc_is_leap_year(year int) returns boolean
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_year(year);
    return hikarikit._is_leap(year);
end
$$;

create or replace function hikarikit.dates_calc_day_of_year(d date) returns int
language sql immutable strict as $$
    select d - make_date(hikarikit._yi(d), 1, 1) + 1 + 0 * hikarikit._ord(d)
$$;

create or replace function hikarikit.dates_calc_add_year_month(ym text, n int) returns text
language plpgsql immutable strict as $$
declare
    p int := hikarikit._parse_ym(ym);
    r int := hikarikit._ym_add(p / 100, p % 100, n);
begin
    return hikarikit._fmt_ym(r / 100, r % 100);
end
$$;

create or replace function hikarikit.dates_calc_diff_year_month(from_ym text, to_ym text) returns int
language plpgsql immutable strict as $$
declare
    f int := hikarikit._parse_ym(from_ym);
    t int := hikarikit._parse_ym(to_ym);
begin
    return ((t / 100) * 12 + t % 100) - ((f / 100) * 12 + f % 100);
end
$$;

-- 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE
create or replace function hikarikit.dates_calc_list_year_months(from_ym text, to_ym text) returns table (ord int, value text)
language plpgsql immutable strict as $$
declare
    f int := hikarikit._parse_ym(from_ym);
    t int := hikarikit._parse_ym(to_ym);
    cnt int := ((t / 100) * 12 + t % 100) - ((f / 100) * 12 + f % 100) + 1;
    r int;
    i int;
begin
    if cnt <= 0 then return; end if;
    if cnt > 3700 then perform hikarikit._e_range('HK-CALC-0009', '一覧が 3,700 個を超えます'); end if;
    for i in 0..cnt - 1 loop
        r := hikarikit._ym_add(f / 100, f % 100, i);
        ord := i + 1;
        value := hikarikit._fmt_ym(r / 100, r % 100);
        return next;
    end loop;
end
$$;

-- ---- 週 -----------------------------------------------------------------

create or replace function hikarikit.dates_calc_week_start(d date, start int default 0) returns date
language sql immutable strict as $$
    select hikarikit._dt(hikarikit._ord(d)::bigint - hikarikit._week_offset(d, start))
$$;

create or replace function hikarikit.dates_calc_week_end(d date, start int default 0) returns date
language sql immutable strict as $$
    select hikarikit._dt(hikarikit._ord(d)::bigint - hikarikit._week_offset(d, start) + 6)
$$;

create or replace function hikarikit.dates_calc_iso_week(d date) returns int
language plpgsql immutable strict as $$
declare
    th date := d - hikarikit._wd(d) + 4 + 0 * hikarikit._ord(d);
begin
    return (th - make_date(hikarikit._yi(th), 1, 1)) / 7 + 1;
end
$$;

create or replace function hikarikit.dates_calc_iso_week_year(d date) returns int
language sql immutable strict as $$
    select hikarikit._yi(d - hikarikit._wd(d) + 4) + 0 * hikarikit._ord(d)
$$;

-- 1 日を含む週を第 1 週として、何週目か
create or replace function hikarikit.dates_calc_week_of_month(d date, start int default 0) returns int
language plpgsql immutable strict as $$
declare
    off int;
begin
    perform hikarikit._ord(d);
    off := hikarikit._week_offset(make_date(hikarikit._yi(d), hikarikit._mi(d), 1), start);
    return (off + hikarikit._di(d) - 1) / 7 + 1;
end
$$;

-- ---- 年度・期 ---------------------------------------------------------------

-- 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）
create or replace function hikarikit.dates_calc_fiscal_year(d date, start_month int default 4) returns int
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._ord(d);
    return case when hikarikit._mi(d) >= start_month then hikarikit._yi(d) else hikarikit._yi(d) - 1 end;
end
$$;

create or replace function hikarikit.dates_calc_fiscal_year_start(fiscal_year int, start_month int default 4) returns date
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._need_year(fiscal_year);
    return make_date(fiscal_year, start_month, 1);
end
$$;

create or replace function hikarikit.dates_calc_fiscal_year_end(fiscal_year int, start_month int default 4) returns date
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._need_year(fiscal_year);
    if start_month = 1 then return make_date(fiscal_year, 12, 31); end if;
    perform hikarikit._need_year(fiscal_year::bigint + 1);
    return make_date(fiscal_year + 1, start_month, 1) - 1;
end
$$;

create or replace function hikarikit.dates_calc_fiscal_quarter(d date, start_month int default 4) returns int
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._ord(d);
    return hikarikit._fmod(hikarikit._mi(d) - start_month, 12)::int / 3 + 1;
end
$$;

create or replace function hikarikit.dates_calc_quarter_start(d date, start_month int default 4) returns date
language plpgsql immutable strict as $$
declare
    k int;
    r int;
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._ord(d);
    k := hikarikit._fmod(hikarikit._mi(d) - start_month, 12);
    r := hikarikit._ym_add(hikarikit._yi(d), hikarikit._mi(d), -(k % 3));
    return make_date(r / 100, r % 100, 1);
end
$$;

create or replace function hikarikit.dates_calc_quarter_end(d date, start_month int default 4) returns date
language plpgsql immutable strict as $$
declare
    k int;
    r int;
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._ord(d);
    k := hikarikit._fmod(hikarikit._mi(d) - start_month, 12);
    r := hikarikit._ym_add(hikarikit._yi(d), hikarikit._mi(d), 3 - (k % 3));
    return make_date(r / 100, r % 100, 1) - 1;
end
$$;

-- 1 上期・2 下期
create or replace function hikarikit.dates_calc_fiscal_half(d date, start_month int default 4) returns int
language plpgsql immutable strict as $$
begin
    perform hikarikit._need_start(start_month);
    perform hikarikit._ord(d);
    return case when hikarikit._fmod(hikarikit._mi(d) - start_month, 12) < 6 then 1 else 2 end;
end
$$;

-- ---- 期間 ---------------------------------------------------------------

create or replace function hikarikit.dates_calc_overlaps(a_from date, a_to date, b_from date, b_to date) returns boolean
language plpgsql immutable strict as $$
begin
    perform hikarikit._ord(a_from); perform hikarikit._ord(a_to); perform hikarikit._ord(b_from); perform hikarikit._ord(b_to);
    if a_from > a_to or b_from > b_to then perform hikarikit._e_invalid('HK-CALC-0008', '期間の始めが終わりより後です'); end if;
    return greatest(a_from, b_from) <= least(a_to, b_to);
end
$$;

create or replace function hikarikit.dates_calc_overlap_days(a_from date, a_to date, b_from date, b_to date) returns int
language plpgsql immutable strict as $$
begin
    perform hikarikit._ord(a_from); perform hikarikit._ord(a_to); perform hikarikit._ord(b_from); perform hikarikit._ord(b_to);
    if a_from > a_to or b_from > b_to then perform hikarikit._e_invalid('HK-CALC-0008', '期間の始めが終わりより後です'); end if;
    return greatest(0, least(a_to, b_to) - greatest(a_from, b_from) + 1);
end
$$;

-- 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE
create or replace function hikarikit.dates_calc_list_days(from_date date, to_date date, weekdays int default 127) returns table (ord int, value date)
language plpgsql immutable strict as $$
declare
    f int := hikarikit._ord(from_date);
    t int := hikarikit._ord(to_date);
    c date;
    k int := 0;
begin
    if weekdays < 1 or weekdays > 127 then perform hikarikit._e_invalid('HK-CALC-0010', 'weekdays は 1〜127 です'); end if;
    c := from_date;
    while c <= to_date loop
        if (weekdays & (1 << (hikarikit._wd(c) - 1))) <> 0 then
            k := k + 1;
            if k > 3700 then perform hikarikit._e_range('HK-CALC-0009', '一覧が 3,700 個を超えます'); end if;
            ord := k;
            value := c;
            return next;
        end if;
        c := c + 1;
    end loop;
end
$$;

-- YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true
create or replace function hikarikit.dates_calc_is_valid_date(text_ text) returns boolean
language plpgsql immutable strict as $$
declare
    y int;
    m int;
    d int;
begin
    if text_ !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then return false; end if;
    y := substr(text_, 1, 4)::int;
    m := substr(text_, 6, 2)::int;
    d := substr(text_, 9, 2)::int;
    if y < 1 or m < 1 or m > 12 or d < 1 or d > hikarikit._dim(y, m) then return false; end if;
    return true;
end
$$;

-- ---- 暦の周辺（元号・干支・学年）-------------------------------------------------

-- 元号の番号（1 明治 … 5 令和）。1873-01-01〜2099-12-31 の外は RANGE
create or replace function hikarikit._era_idx(d date) returns int
language plpgsql immutable as $$
begin
    if d < date '1873-01-01' or d > date '2099-12-31' then
        perform hikarikit._e_range('HK-DATE-0003', '和暦は 1873-01-01〜2099-12-31 だけです');
    end if;
    return case when d >= date '2019-05-01' then 5 when d >= date '1989-01-08' then 4
                when d >= date '1926-12-25' then 3 when d >= date '1912-07-30' then 2 else 1 end;
end
$$;

create or replace function hikarikit.dates_wareki_era_of(d date) returns text
language sql immutable strict as $$
    select (array['明治', '大正', '昭和', '平成', '令和'])[hikarikit._era_idx(d)]
$$;

create or replace function hikarikit.dates_wareki_era_year(d date) returns int
language sql immutable strict as $$
    select hikarikit._yi(d) - hikarikit._yi(hikarikit._era_start(hikarikit._era_idx(d))) + 1
$$;

-- 元号の表（元号・略記・初日・末日。末日の無い令和は null）
create or replace function hikarikit.dates_wareki_eras() returns table (ord int, era text, abbr text, first_day date, last_day date)
language sql immutable as $$
    select * from (values
        (1, '明治', 'M', date '1868-01-25', date '1912-07-29'),
        (2, '大正', 'T', date '1912-07-30', date '1926-12-24'),
        (3, '昭和', 'S', date '1926-12-25', date '1989-01-07'),
        (4, '平成', 'H', date '1989-01-08', date '2019-04-30'),
        (5, '令和', 'R', date '2019-05-01', null::date)
    ) v(ord, era, abbr, first_day, last_day)
$$;

-- 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE
create or replace function hikarikit.dates_wareki_to_seireki(era text, year int) returns int
language plpgsql immutable strict as $$
declare
    e int := 0;
    i int;
    gy bigint;
    names text[] := array['明治', '大正', '昭和', '平成', '令和'];
    starts int[] := array[1868, 1912, 1926, 1989, 2019];
    ends int[] := array[1912, 1926, 1989, 2019, null];
begin
    for i in 1..5 loop
        if era = names[i] or era = substr(names[i], 1, 1)
           or (length(era) = 1 and era ~ '^[A-Za-z]$' and upper(era) = substr('MTSHR', i, 1)) then
            e := i;
            exit;
        end if;
    end loop;
    if e = 0 or year < 1 then perform hikarikit._e_invalid('HK-CALC-0011', '元号か年が不正です'); end if;
    gy := starts[e] + year::bigint - 1;
    if ends[e] is not null and gy > ends[e] then perform hikarikit._e_invalid('HK-CALC-0012', 'その元号にない年です'); end if;
    if gy < 1873 or gy > 2099 then perform hikarikit._e_range('HK-DATE-0003', '和暦は 1873〜2099 年だけです'); end if;
    return gy;
end
$$;

-- ---- 元号の番号つきの和暦（1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え）----

-- 半角数字 w けたの文字を確かめ、元号の番号 g と年 yy にする。けた・文字の誤りは PARSE、番号が 1〜5 の外・年が 00 は INVALID
create or replace function hikarikit._split_code(t text, w int, out g int, out yy int)
language plpgsql immutable as $$
begin
    if length(t) <> w or t !~ '^[0-9]+$' then
        perform hikarikit._e_parse('HK-CALC-0013', '半角数字 ' || w || ' けたで書いてください');
    end if;
    g := substr(t, 1, 1)::int;
    yy := substr(t, 2, 2)::int;
    if g < 1 or g > 5 or yy < 1 then
        perform hikarikit._e_invalid('HK-CALC-0014', '元号の番号（1〜5）か年が不正です');
    end if;
end
$$;

create or replace function hikarikit._need_era_rule(rule_ int) returns void
language plpgsql immutable as $$
begin
    if rule_ is null or rule_ not in (0, 1) then
        perform hikarikit._e_invalid('HK-COM-0001', 'rule は 0（法律どおり）か 1（年度で切り替え）です');
    end if;
end
$$;

-- 改元の日 start 以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）
create or replace function hikarikit._fiscal_first_year(start date) returns int
language sql immutable as $$
    select case when hikarikit._mi(start) * 100 + hikarikit._di(start) <= 401 then hikarikit._yi(start) else hikarikit._yi(start) + 1 end
$$;

-- 元号 g（1〜5）の年 yy がルールで何年か。その元号に無い年は INVALID、1873〜2099 年の外は RANGE
create or replace function hikarikit._code_year(g int, yy int, rule_ int) returns int
language plpgsql immutable as $$
declare
    first_y int;
    last_y int;
    gy int;
begin
    if rule_ = 0 then
        first_y := hikarikit._yi(hikarikit._era_start(g));
        last_y := case when g < 5 then hikarikit._yi(hikarikit._era_start(g + 1) - 1) else null end;
    else
        first_y := hikarikit._fiscal_first_year(hikarikit._era_start(g));
        last_y := case when g < 5 then hikarikit._fiscal_first_year(hikarikit._era_start(g + 1)) else null end;
    end if;
    gy := hikarikit._yi(hikarikit._era_start(g)) + yy - 1;
    if gy < first_y or (last_y is not null and gy > last_y) then
        perform hikarikit._e_invalid('HK-CALC-0012', 'その元号にない年です');
    end if;
    if gy < 1873 or gy > 2099 then
        perform hikarikit._e_range('HK-DATE-0003', '和暦は 1873〜2099 年だけです');
    end if;
    return gy;
end
$$;

-- 日付 d の元号の番号（1〜5）。rule が 1 なら年度の初日の元号。1873-01-01〜2099-12-31 の外は RANGE
create or replace function hikarikit._era_idx_rule(d date, rule_ int) returns int
language plpgsql immutable as $$
declare
    k date := d;
    i int;
begin
    perform hikarikit._era_idx(d);
    if rule_ = 1 then
        k := make_date(case when hikarikit._mi(d) >= 4 then hikarikit._yi(d) else hikarikit._yi(d) - 1 end, 4, 1);
    end if;
    for i in reverse 5..1 loop
        if k >= hikarikit._era_start(i) then return i; end if;
    end loop;
    return 1;
end
$$;

-- 元号の番号つきの年 GYY（"504" = 令和 4 年）から西暦の年
create or replace function hikarikit.dates_wareki_year_from_code(text_ text, rule_ int default 0) returns int
language plpgsql immutable strict as $$
declare
    g int;
    yy int;
begin
    select s.g, s.yy into g, yy from hikarikit._split_code(text_, 3) s;
    perform hikarikit._need_era_rule(rule_);
    return hikarikit._code_year(g, yy, rule_);
end
$$;

-- 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）を日付にする
create or replace function hikarikit.dates_wareki_from_code(text_ text, rule_ int default 0) returns date
language plpgsql immutable strict as $$
declare
    g int;
    yy int;
    gy int;
    m int;
    dd int;
    d date;
begin
    select s.g, s.yy into g, yy from hikarikit._split_code(text_, 7) s;
    perform hikarikit._need_era_rule(rule_);
    gy := hikarikit._code_year(g, yy, rule_);
    m := substr(text_, 4, 2)::int;
    dd := substr(text_, 6, 2)::int;
    if m < 1 or m > 12 or dd < 1 or dd > hikarikit._dim(gy, m) then
        perform hikarikit._e_invalid('HK-COM-0002', '存在しない日です');
    end if;
    d := make_date(gy, m, dd);
    if hikarikit._era_idx_rule(d, rule_) <> g then
        perform hikarikit._e_invalid('HK-DATE-0004', 'その元号の期間にない日です');
    end if;
    return d;
end
$$;

-- 日付を元号の番号つきの 7 けた GYYMMDD にする。1873-01-01〜2099-12-31 の外は RANGE（rule より先）
create or replace function hikarikit.dates_wareki_to_code(d date, rule_ int default 0) returns text
language plpgsql immutable strict as $$
declare
    g int;
begin
    perform hikarikit._era_idx(d);
    perform hikarikit._need_era_rule(rule_);
    g := hikarikit._era_idx_rule(d, rule_);
    return g::text || lpad((hikarikit._yi(d) - hikarikit._yi(hikarikit._era_start(g)) + 1)::text, 2, '0')
        || lpad(hikarikit._mi(d)::text, 2, '0') || lpad(hikarikit._di(d)::text, 2, '0');
end
$$;

-- 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは dates_wareki_from_code と同じ
create or replace function hikarikit.dates_wareki_code_to_ymd(text_ text, rule_ int default 0) returns text
language plpgsql immutable strict as $$
declare
    d date;
begin
    d := hikarikit.dates_wareki_from_code(text_, rule_);
    return lpad(hikarikit._yi(d)::text, 4, '0') || lpad(hikarikit._mi(d)::text, 2, '0') || lpad(hikarikit._di(d)::text, 2, '0');
end
$$;

-- 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
-- 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
create or replace function hikarikit.dates_wareki_ymd_to_code(text_ text, rule_ int default 0) returns text
language plpgsql immutable strict as $$
declare
    y int;
    m int;
    dd int;
begin
    if length(text_) <> 8 or text_ !~ '^[0-9]+$' then
        perform hikarikit._e_parse('HK-CALC-0013', '半角数字 8 けたで書いてください');
    end if;
    y := substr(text_, 1, 4)::int;
    m := substr(text_, 5, 2)::int;
    dd := substr(text_, 7, 2)::int;
    if y < 1 or m < 1 or m > 12 or dd < 1 or dd > hikarikit._dim(y, m) then
        perform hikarikit._e_invalid('HK-COM-0002', '存在しない日です');
    end if;
    return hikarikit.dates_wareki_to_code(make_date(y, m, dd), rule_);
end
$$;

-- 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates_wareki_format と同じ（0〜3）。範囲外は INVALID
create or replace function hikarikit.dates_wareki_format_with_rule(d date, style int, rule_ int) returns text
language plpgsql immutable strict as $$
declare
    g int;
    ey int;
    m int;
    dd int;
    nm text;
    lt text;
begin
    perform hikarikit._era_idx(d);
    if style < 0 or style > 3 then perform hikarikit._e_invalid('HK-COM-0001', 'style は 0〜3 です'); end if;
    perform hikarikit._need_era_rule(rule_);
    g := hikarikit._era_idx_rule(d, rule_);
    ey := hikarikit._yi(d) - hikarikit._yi(hikarikit._era_start(g)) + 1;
    m := hikarikit._mi(d);
    dd := hikarikit._di(d);
    nm := (array['明治', '大正', '昭和', '平成', '令和'])[g];
    lt := substr('MTSHR', g, 1);
    if style = 0 then
        return nm || case when ey = 1 then '元' else ey::text end || '年' || m || '月' || dd || '日';
    elsif style = 1 then
        return nm || ey || '年' || m || '月' || dd || '日';
    elsif style = 2 then
        return lt || ey || '.' || m || '.' || dd;
    end if;
    return lt || lpad(ey::text, 2, '0') || '.' || lpad(m::text, 2, '0') || '.' || lpad(dd::text, 2, '0');
end
$$;

-- 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）
create or replace function hikarikit.dates_calc_eto_of_year(year int) returns text
language plpgsql immutable strict as $$
declare
    i int;
begin
    perform hikarikit._need_year(year);
    i := hikarikit._fmod(year - 4, 60);
    return substr('甲乙丙丁戊己庚辛壬癸', i % 10 + 1, 1) || substr('子丑寅卯辰巳午未申酉戌亥', i % 12 + 1, 1);
end
$$;

-- 日の干支（60 日の周期。2000-01-01 は戊午）
create or replace function hikarikit.dates_calc_eto_of_day(d date) returns text
language plpgsql immutable strict as $$
declare
    i int := ((hikarikit._ord(d)::bigint + 1721425 + 49) % 60)::int;
begin
    return substr('甲乙丙丁戊己庚辛壬癸', i % 10 + 1, 1) || substr('子丑寅卯辰巳午未申酉戌亥', i % 12 + 1, 1);
end
$$;

-- 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）
create or replace function hikarikit.dates_ages_school_grade(birth date, on_date date) returns int
language plpgsql immutable strict as $$
declare
    byr int;
    bm int;
    bd int;
    oy int;
    om int;
    sy int;
    entry int;
    g int;
begin
    if hikarikit._ord(on_date) < hikarikit._ord(birth) then
        perform hikarikit._e_invalid('HK-DATE-0007', '基準日が生年月日より前です');
    end if;
    byr := hikarikit._yi(birth); bm := hikarikit._mi(birth); bd := hikarikit._di(birth);
    oy := hikarikit._yi(on_date); om := hikarikit._mi(on_date);
    sy := case when om >= 4 then oy else oy - 1 end;
    entry := case when bm * 100 + bd <= 401 then byr + 6 else byr + 7 end;
    g := sy - entry + 1;
    if g < 1 then return 0; end if;
    return case when g > 12 then 13 else g end;
end
$$;
