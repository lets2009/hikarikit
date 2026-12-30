-- JP Hikari Kit SQL 版: 会社のカレンダーモジュール（dates_calendar）
-- 文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
-- 手本は Python 版 hikarikit/dates_calendar。定義の書き方・誤りの場所つきの INVALID は 説明書_日付の拡充モジュール.md。
-- 誤りの場所は 'INVALID@yearly:2: …' のようにメッセージの頭に付く（場所の無い INVALID は 'INVALID: …'）。
-- 祝日を使う定義（holiday=jp・base が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。祝日は表 hikarikit.calendar_holiday（既存の dates の祝日と同じ）。
-- 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
-- 営業日の一覧・休みの日の一覧・祝日の一覧は 3,700 個を超えると RANGE。

-- ---- 内部 ---------------------------------------------------------------

-- 祝日の名前（既存の dates の祝日の表を引く。祝日でなければ null。1955〜2099 年の外は RANGE）
create or replace function hikarikit._holiday_name(d date) returns text
language plpgsql immutable as $$
declare
    y int := extract(year from d)::int;
begin
    if y < 1955 or y > 2099 then
        perform hikarikit._e_range('HK-DATE-0001', '祝日は 1955〜2099 年だけです');
    end if;
    return (select h.hname from hikarikit.calendar_holiday h where h.hday = d);
end
$$;

-- 昇順で重複のない固定幅のキーの並び（, 区切り）にキーを足す
create or replace function hikarikit._keys_add(lst text, k text) returns text
language plpgsql immutable as $$
declare
    w int := length(k) + 1;
    n int;
    i int;
    c text;
begin
    if lst = '' then return k; end if;
    n := (length(lst) + 1) / w;
    c := substr(lst, (n - 1) * w + 1, w - 1);
    if c < k collate "C" then return lst || ',' || k; end if;
    for i in 0..n - 1 loop
        c := substr(lst, i * w + 1, w - 1);
        if c = k then return lst; end if;
        if c > k collate "C" then
            return substr(lst, 1, i * w) || k || ',' || substr(lst, i * w + 1);
        end if;
    end loop;
    return lst || ',' || k;
end
$$;

-- 月日（MM-DD）を読んでキーの 4 文字（MMDD）にする。誤りは INVALID@loc
create or replace function hikarikit._cal_md(t text, nm text, idx int) returns text
language plpgsql immutable as $$
declare
    m int;
    d int;
begin
    if t !~ '^[0-9]{2}-[0-9]{2}$' then perform hikarikit._e_invalid_at('HK-CAL-0005', nm || ':' || idx); end if;
    m := substr(t, 1, 2)::int;
    d := substr(t, 4, 2)::int;
    if m < 1 or m > 12 or d < 1 or d > hikarikit._dim(2000, m) then perform hikarikit._e_invalid_at('HK-CAL-0005', nm || ':' || idx); end if;
    return substr(t, 1, 2) || substr(t, 4, 2);
end
$$;

-- YYYY-MM-DD を読んでキーの 8 文字にする。誤りは null
create or replace function hikarikit._cal_iso(t text) returns text
language plpgsql immutable as $$
declare
    y int;
    m int;
    d int;
begin
    if t !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then return null; end if;
    y := substr(t, 1, 4)::int;
    m := substr(t, 6, 2)::int;
    d := substr(t, 9, 2)::int;
    if y < 1 or m < 1 or m > 12 or d < 1 or d > hikarikit._dim(y, m) then return null; end if;
    return substr(t, 1, 4) || substr(t, 6, 2) || substr(t, 9, 2);
end
$$;

-- 定義を読んで検査し、決まった形（base=…;weekly=…;nth=…;yearly=…;holiday=…;dates=…;work=…）の文字列にする
create or replace function hikarikit._cal_normalize(p_text text) returns text
language plpgsql immutable as $$
declare
    s text := translate(p_text, E' \t\r\n　', '');
    segs text[];
    seg text;
    nm text;
    val text;
    eq int;
    seen text := ',';
    items text[];
    t text;
    i int;
    k text;
    base_ text := 'none';
    hol text := 'none';
    weekly text := '';
    nth text := '';
    yearly text := '';
    dates_ text := '';
    work_ text := '';
    wds text[] := array['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    w int;
    head text;
    a text;
    b text;
    parts text[];
    ka text;
    kb text;
    out text := '';
    key text;
    sec text;
    n int;
begin
    segs := string_to_array(s, ';');
    foreach seg in array segs loop
        if seg = '' then continue; end if;
        eq := position('=' in seg);
        if eq = 0 then nm := seg; val := ''; else nm := substr(seg, 1, eq - 1); val := substr(seg, eq + 1); end if;
        if nm not in ('base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work') then
            perform hikarikit._e_invalid_at('HK-CAL-0001', nm);
        end if;
        if position(',' || nm || ',' in seen) > 0 then perform hikarikit._e_invalid_at('HK-CAL-0001', nm); end if;
        seen := seen || nm || ',';
        if eq = 0 then perform hikarikit._e_invalid_at('HK-CAL-0002', nm); end if;
        if nm = 'base' then
            if val not in ('none', 'std', 'bank', 'gov') then perform hikarikit._e_invalid_at('HK-CAL-0003', nm); end if;
            base_ := val;
        elsif nm = 'holiday' then
            if val not in ('jp', 'none') then perform hikarikit._e_invalid_at('HK-CAL-0003', nm); end if;
            hol := val;
        else
            items := case when val = '' then array[]::text[] else string_to_array(val, ',') end;
            if nm = 'weekly' then
                for i in 1..coalesce(array_length(items, 1), 0) loop
                    w := array_position(wds, items[i]);
                    if w is null then perform hikarikit._e_invalid_at('HK-CAL-0004', 'weekly:' || i); end if;
                    weekly := hikarikit._keys_add(weekly, w::text);
                end loop;
            elsif nm = 'nth' then
                for i in 1..coalesce(array_length(items, 1), 0) loop
                    t := items[i];
                    w := array_position(wds, right(t, 3));
                    head := case when length(t) >= 3 then left(t, length(t) - 3) else '' end;
                    if length(t) < 3 or w is null or head not in ('1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5') then
                        perform hikarikit._e_invalid_at('HK-CAL-0004', 'nth:' || i);
                    end if;
                    nth := hikarikit._keys_add(nth, w || lpad((head::int + 10)::text, 2, '0'));
                end loop;
            elsif nm = 'yearly' then
                for i in 1..coalesce(array_length(items, 1), 0) loop
                    parts := string_to_array(items[i], '..');
                    if items[i] = '' or array_length(parts, 1) > 2 then perform hikarikit._e_invalid_at('HK-CAL-0005', 'yearly:' || i); end if;
                    ka := hikarikit._cal_md(parts[1], 'yearly', i);
                    kb := case when array_length(parts, 1) = 1 then ka else hikarikit._cal_md(parts[2], 'yearly', i) end;
                    yearly := hikarikit._keys_add(yearly, ka || kb);
                end loop;
            else
                for i in 1..coalesce(array_length(items, 1), 0) loop
                    parts := string_to_array(items[i], '..');
                    if items[i] = '' or array_length(parts, 1) > 2 then perform hikarikit._e_invalid_at('HK-CAL-0006', nm || ':' || i); end if;
                    ka := hikarikit._cal_iso(parts[1]);
                    kb := case when array_length(parts, 1) = 1 then ka else hikarikit._cal_iso(parts[2]) end;
                    if ka is null or kb is null or ka > kb collate "C" then perform hikarikit._e_invalid_at('HK-CAL-0006', nm || ':' || i); end if;
                    if nm = 'dates' then dates_ := hikarikit._keys_add(dates_, ka || kb);
                    else work_ := hikarikit._keys_add(work_, ka || kb); end if;
                end loop;
            end if;
        end if;
    end loop;
    -- 決まった形
    if position(',base,' in seen) > 0 then out := out || ';base=' || base_; end if;
    if weekly <> '' then
        sec := '';
        n := (length(weekly) + 1) / 2;
        for i in 0..n - 1 loop
            sec := sec || case when i > 0 then ',' else '' end || wds[substr(weekly, i * 2 + 1, 1)::int];
        end loop;
        out := out || ';weekly=' || sec;
    end if;
    if nth <> '' then
        sec := '';
        n := (length(nth) + 1) / 4;
        for i in 0..n - 1 loop
            key := substr(nth, i * 4 + 1, 3);
            sec := sec || case when i > 0 then ',' else '' end || (substr(key, 2, 2)::int - 10) || wds[substr(key, 1, 1)::int];
        end loop;
        out := out || ';nth=' || sec;
    end if;
    if yearly <> '' then
        sec := '';
        n := (length(yearly) + 1) / 9;
        for i in 0..n - 1 loop
            key := substr(yearly, i * 9 + 1, 8);
            a := substr(key, 1, 2) || '-' || substr(key, 3, 2);
            b := substr(key, 5, 2) || '-' || substr(key, 7, 2);
            sec := sec || case when i > 0 then ',' else '' end || a || case when a = b then '' else '..' || b end;
        end loop;
        out := out || ';yearly=' || sec;
    end if;
    if position(',holiday,' in seen) > 0 then out := out || ';holiday=' || hol; end if;
    for i in 1..2 loop
        k := case when i = 1 then dates_ else work_ end;
        if k <> '' then
            sec := '';
            n := (length(k) + 1) / 17;
            for w in 0..n - 1 loop
                key := substr(k, w * 17 + 1, 16);
                a := substr(key, 1, 4) || '-' || substr(key, 5, 2) || '-' || substr(key, 7, 2);
                b := substr(key, 9, 4) || '-' || substr(key, 13, 2) || '-' || substr(key, 15, 2);
                sec := sec || case when w > 0 then ',' else '' end || a || case when a = b then '' else '..' || b end;
            end loop;
            out := out || ';' || case when i = 1 then 'dates' else 'work' end || '=' || sec;
        end if;
    end loop;
    return substr(out, 2);
end
$$;

-- 決まった形の定義から、名前の節の値を取り出す（無ければ null）
create or replace function hikarikit._cal_sec(nc text, nm text) returns text
language plpgsql immutable as $$
declare
    p int := position(';' || nm || '=' in ';' || nc);
    r text;
begin
    if p = 0 then return null; end if;
    r := substr(';' || nc, p + length(nm) + 2);
    p := position(';' in r);
    return case when p = 0 then r else substr(r, 1, p - 1) end;
end
$$;

-- 日付（YYYY-MM-DD）が範囲（, 区切りの `日付` か `日付..日付`）の中か
create or replace function hikarikit._cal_in_ranges(ds text, rs text) returns boolean
language plpgsql immutable as $$
declare
    r text;
    p int;
begin
    if rs is null or rs = '' then return false; end if;
    foreach r in array string_to_array(rs, ',') loop
        p := position('..' in r);
        if p = 0 then
            if ds = r then return true; end if;
        elsif ds >= substr(r, 1, p - 1) collate "C" and ds <= substr(r, p + 2) collate "C" then
            return true;
        end if;
    end loop;
    return false;
end
$$;

-- 休みの理由（営業日なら null）。nc は決まった形の定義
create or replace function hikarikit._cal_reason(d date, nc text) returns text
language plpgsql immutable as $$
declare
    ds text := to_char(d, 'YYYY-MM-DD');
    y int := extract(year from d)::int;
    m int := extract(month from d)::int;
    dd int := extract(day from d)::int;
    w int;
    base_ text := coalesce(hikarikit._cal_sec(nc, 'base'), 'none');
    uses boolean;
    h text;
    s text;
    k int;
    back int;
    it text;
    nn int;
    wn text;
    md text := to_char(d, 'MM-DD');
    p int;
    a text;
    b text;
    wds text[] := array['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
begin
    if hikarikit._cal_in_ranges(ds, hikarikit._cal_sec(nc, 'work')) then return null; end if;
    uses := base_ <> 'none' or coalesce(hikarikit._cal_sec(nc, 'holiday'), 'none') = 'jp';
    if uses and (y < 1955 or y > 2099) then perform hikarikit._e_range('HK-DATE-0001'); end if;
    w := extract(isodow from d)::int;
    if base_ <> 'none' then
        if w = 6 then return '土曜'; end if;
        if w = 7 then return '日曜'; end if;
    end if;
    if uses then
        h := hikarikit._holiday_name(d);
        if h is not null then return h; end if;
    end if;
    if base_ = 'bank' and ((m = 12 and dd = 31) or (m = 1 and dd <= 3)) then return '年末年始'; end if;
    if base_ = 'gov' and ((m = 12 and dd >= 29) or (m = 1 and dd <= 3)) then return '年末年始'; end if;
    s := hikarikit._cal_sec(nc, 'weekly');
    if s is not null and position(',' || wds[w] || ',' in ',' || s || ',') > 0 then return '毎週'; end if;
    s := hikarikit._cal_sec(nc, 'nth');
    if s is not null then
        k := (dd - 1) / 7 + 1;
        back := (hikarikit._dim(y, m) - dd) / 7 + 1;
        foreach it in array string_to_array(s, ',') loop
            nn := left(it, length(it) - 3)::int;
            wn := right(it, 3);
            if wn = wds[w] and (k = nn or back = -nn) then
                if nn > 0 then return '第' || nn || substr('月火水木金土日', w, 1) || '曜'; end if;
                if nn = -1 then return '最終' || substr('月火水木金土日', w, 1) || '曜'; end if;
                return '後ろから第' || (-nn) || substr('月火水木金土日', w, 1) || '曜';
            end if;
        end loop;
    end if;
    s := hikarikit._cal_sec(nc, 'yearly');
    if s is not null then
        foreach it in array string_to_array(s, ',') loop
            p := position('..' in it);
            a := case when p = 0 then it else substr(it, 1, p - 1) end;
            b := case when p = 0 then it else substr(it, p + 2) end;
            if (a <= b collate "C" and md >= a collate "C" and md <= b collate "C")
               or (a > b collate "C" and (md >= a collate "C" or md <= b collate "C")) then
                return '毎年';
            end if;
        end loop;
    end if;
    if hikarikit._cal_in_ranges(ds, hikarikit._cal_sec(nc, 'dates')) then return '指定日'; end if;
    return null;
end
$$;

-- n 日の次（direction=1）か前（-1）の営業日。3,700 日探して無ければ RANGE
create or replace function hikarikit._cal_step(d date, direction int, nc text) returns date
language plpgsql immutable as $$
declare
    c int := hikarikit._ord(d);
    i int;
begin
    for i in 1..3700 loop
        c := c + direction;
        if c < 1 or c > 3652059 then perform hikarikit._e_range('HK-DATE-0002'); end if;
        if hikarikit._cal_reason(hikarikit._dt(c), nc) is null then return hikarikit._dt(c); end if;
    end loop;
    perform hikarikit._e_range('HK-CAL-0010');
    return null;
end
$$;

-- 月の n 番目の営業日（k 負なら後ろから）。無ければ INVALID
create or replace function hikarikit._cal_nth_bd(y int, m int, k int, nc text) returns date
language plpgsql immutable as $$
declare
    first date;
    dm int;
    i int;
    c int := 0;
    d date;
begin
    if k = 0 then perform hikarikit._e_invalid_at('HK-DATE-0010'); end if;
    perform hikarikit._need_month(m);
    perform hikarikit._need_year(y);
    first := make_date(y, m, 1);
    dm := hikarikit._dim(y, m);
    for i in 0..dm - 1 loop
        d := case when k > 0 then first + i else first + (dm - 1 - i) end;
        if hikarikit._cal_reason(d, nc) is null then
            c := c + 1;
            if c = abs(k) then return d; end if;
        end if;
    end loop;
    perform hikarikit._e_invalid_at('HK-DATE-0012');
    return null;
end
$$;

-- 営業時間の定義 `09:00-12:00,13:00-18:00` → '開始分-終了分,…'。誤りは INVALID
create or replace function hikarikit._cal_hours(p_text text) returns text
language plpgsql immutable as $$
declare
    part text;
    a int;
    b int;
    last_end int := -1;
    out text := '';
begin
    if p_text = '' then perform hikarikit._e_invalid_at('HK-CAL-0007'); end if;
    foreach part in array string_to_array(p_text, ',') loop
        if length(part) <> 11 or substr(part, 6, 1) <> '-' then perform hikarikit._e_invalid_at('HK-CAL-0007'); end if;
        a := hikarikit._cal_hm(substr(part, 1, 5), false, 'HK-CAL-0007');
        b := hikarikit._cal_hm(substr(part, 7, 5), true, 'HK-CAL-0007');
        if a >= b or (last_end >= 0 and a < last_end) then perform hikarikit._e_invalid_at('HK-CAL-0007'); end if;
        last_end := b;
        out := out || case when out = '' then '' else ',' end || a || '-' || b;
    end loop;
    return out;
end
$$;

create or replace function hikarikit._cal_hm(t text, allow24 boolean, code text) returns int
language plpgsql immutable as $$
declare
    h int;
    mi int;
begin
    if t !~ '^[0-9]{2}:[0-9]{2}$' then perform hikarikit._e_invalid_at(code); end if;
    h := substr(t, 1, 2)::int;
    mi := substr(t, 4, 2)::int;
    if mi > 59 or h > 24 or (h = 24 and (mi <> 0 or not allow24)) then perform hikarikit._e_invalid_at(code); end if;
    return h * 60 + mi;
end
$$;

-- 日時 `YYYY-MM-DD HH:MM` を読む。戻りは 通日 * 10000 + 0 時からの分（形の誤りは INVALID）
create or replace function hikarikit._cal_dt(s text) returns bigint
language plpgsql immutable as $$
declare
    d date;
    iso text;
begin
    if length(s) <> 16 or substr(s, 11, 1) <> ' ' then perform hikarikit._e_invalid_at('HK-CAL-0008'); end if;
    iso := hikarikit._cal_iso(substr(s, 1, 10));
    if iso is null then
        -- 形の誤りと、存在しない日付で番号が分かれる（手本の parse_iso と同じ）
        if substr(s, 1, 10) !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then perform hikarikit._e_invalid('HK-CALC-0001'); end if;
        perform hikarikit._e_invalid('HK-COM-0002');
    end if;
    d := to_date(iso, 'YYYYMMDD');
    return hikarikit._ord(d)::bigint * 10000 + hikarikit._cal_hm(substr(s, 12, 5), false, 'HK-CAL-0008');
end
$$;

-- ---- 公開 ---------------------------------------------------------------

-- 定義を検査して決まった形に並べ直す。誤りは INVALID@場所
create or replace function hikarikit.dates_calendar_normalize(calendar text) returns text
language sql immutable strict as $$ select hikarikit._cal_normalize(calendar) $$;

create or replace function hikarikit.dates_calendar_is_business_day(d date, calendar text) returns boolean
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
begin
    perform hikarikit._ord(d);
    return hikarikit._cal_reason(d, nc) is null;
end
$$;

-- 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null
create or replace function hikarikit.dates_calendar_closed_reason(d date, calendar text) returns text
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
begin
    perform hikarikit._ord(d);
    return hikarikit._cal_reason(d, nc);
end
$$;

create or replace function hikarikit.dates_calendar_next_business_day(d date, calendar text) returns date
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
begin
    return hikarikit._cal_step(d, 1, nc);
end
$$;

create or replace function hikarikit.dates_calendar_prev_business_day(d date, calendar text) returns date
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
begin
    return hikarikit._cal_step(d, -1, nc);
end
$$;

-- n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）
create or replace function hikarikit.dates_calendar_add_business_days(d date, n int, calendar text) returns date
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
    c date := d;
    i int;
begin
    perform hikarikit._ord(d);
    for i in 1..abs(n) loop
        c := hikarikit._cal_step(c, case when n >= 0 then 1 else -1 end, nc);
    end loop;
    return c;
end
$$;

-- 寄せ方 mode: 0 寄せない・1 翌営業日・2 前営業日・3 翌（月をまたぐなら前）・4 前（月をまたぐなら翌）
create or replace function hikarikit.dates_calendar_adjust(d date, mode int, calendar text) returns date
language plpgsql immutable strict as $$
declare
    nc text;
    f date;
begin
    perform hikarikit._ord(d);
    if mode not in (0, 1, 2, 3, 4) then perform hikarikit._e_invalid_at('HK-COM-0001'); end if;
    nc := hikarikit._cal_normalize(calendar);
    if mode = 0 or hikarikit._cal_reason(d, nc) is null then return d; end if;
    if mode = 1 then return hikarikit._cal_step(d, 1, nc); end if;
    if mode = 2 then return hikarikit._cal_step(d, -1, nc); end if;
    if mode = 3 then
        f := hikarikit._cal_step(d, 1, nc);
        if date_trunc('month', f) = date_trunc('month', d) then return f; end if;
        return hikarikit._cal_step(d, -1, nc);
    end if;
    f := hikarikit._cal_step(d, -1, nc);
    if date_trunc('month', f) = date_trunc('month', d) then return f; end if;
    return hikarikit._cal_step(d, 1, nc);
end
$$;

-- 両端を含む営業日数。from が後なら負
create or replace function hikarikit.dates_calendar_count_business_days(from_date date, to_date date, calendar text) returns int
language plpgsql immutable strict as $$
declare
    nc text;
    a date := from_date;
    b date := to_date;
    sign int := 1;
    c date;
    k int := 0;
begin
    perform hikarikit._ord(from_date);
    perform hikarikit._ord(to_date);
    nc := hikarikit._cal_normalize(calendar);
    if a > b then a := to_date; b := from_date; sign := -1; end if;
    c := a;
    while c <= b loop
        if hikarikit._cal_reason(c, nc) is null then k := k + 1; end if;
        c := c + 1;
    end loop;
    return k * sign;
end
$$;

create or replace function hikarikit.dates_calendar_list_business_days(from_date date, to_date date, calendar text)
returns table (ord int, value date)
language plpgsql immutable strict as $$
declare
    nc text;
    c date := from_date;
    k int := 0;
begin
    perform hikarikit._ord(from_date);
    perform hikarikit._ord(to_date);
    nc := hikarikit._cal_normalize(calendar);
    while c <= to_date loop
        if hikarikit._cal_reason(c, nc) is null then
            k := k + 1;
            if k > 3700 then perform hikarikit._e_range('HK-CALC-0009'); end if;
            ord := k;
            value := c;
            return next;
        end if;
        c := c + 1;
    end loop;
end
$$;

-- 休みの日と理由の表
create or replace function hikarikit.dates_calendar_list_closed_days(from_date date, to_date date, calendar text)
returns table (ord int, day date, reason text)
language plpgsql immutable strict as $$
declare
    nc text;
    c date := from_date;
    k int := 0;
    r text;
begin
    perform hikarikit._ord(from_date);
    perform hikarikit._ord(to_date);
    nc := hikarikit._cal_normalize(calendar);
    while c <= to_date loop
        r := hikarikit._cal_reason(c, nc);
        if r is not null then
            k := k + 1;
            if k > 3700 then perform hikarikit._e_range('HK-CALC-0009'); end if;
            ord := k;
            day := c;
            reason := r;
            return next;
        end if;
        c := c + 1;
    end loop;
end
$$;

create or replace function hikarikit.dates_calendar_business_days_in_month(year int, month int, calendar text) returns int
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
    first date;
    i int;
    k int := 0;
begin
    perform hikarikit._need_month(month);
    perform hikarikit._need_year(year);
    first := make_date(year, month, 1);
    for i in 0..hikarikit._dim(year, month) - 1 loop
        if hikarikit._cal_reason(first + i, nc) is null then k := k + 1; end if;
    end loop;
    return k;
end
$$;

-- 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID
create or replace function hikarikit.dates_calendar_nth_business_day(year int, month int, n int, calendar text) returns date
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
begin
    return hikarikit._cal_nth_bd(year, month, n, nc);
end
$$;

create or replace function hikarikit.dates_calendar_last_business_day(year int, month int, calendar text) returns date
language plpgsql immutable strict as $$
declare
    nc text := hikarikit._cal_normalize(calendar);
begin
    return hikarikit._cal_nth_bd(year, month, -1, nc);
end
$$;

-- 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形
create or replace function hikarikit.dates_calendar_add_business_minutes(datetime_text text, minutes int, hours text, calendar text) returns text
language plpgsql immutable strict as $$
declare
    dt bigint := hikarikit._cal_dt(datetime_text);
    nc text;
    ph text;
    periods text[];
    pr text;
    day date := hikarikit._dt(dt / 10000);
    t int := (dt % 10000)::int;
    remaining int := minutes;
    s int;
    e int;
    st int;
    mm int;
begin
    if minutes < 0 then perform hikarikit._e_invalid_at('HK-CAL-0009'); end if;
    ph := hikarikit._cal_hours(hours);
    nc := hikarikit._cal_normalize(calendar);
    periods := string_to_array(ph, ',');
    if hikarikit._cal_reason(day, nc) is not null then
        day := hikarikit._cal_step(day, 1, nc);
        t := 0;
    end if;
    loop
        foreach pr in array periods loop
            s := split_part(pr, '-', 1)::int;
            e := split_part(pr, '-', 2)::int;
            if e <= t then continue; end if;
            st := greatest(s, t);
            if remaining <= e - st then
                mm := st + remaining;
                if mm >= 1440 then
                    day := hikarikit._dt(hikarikit._ord(day)::bigint + 1);
                    mm := mm - 1440;
                end if;
                return to_char(day, 'YYYY-MM-DD') || ' ' || lpad((mm / 60)::text, 2, '0') || ':' || lpad((mm % 60)::text, 2, '0');
            end if;
            remaining := remaining - (e - st);
        end loop;
        day := hikarikit._cal_step(day, 1, nc);
        t := 0;
    end loop;
end
$$;

-- 2 つの日時の間の営業時間（分）。from が後なら負
create or replace function hikarikit.dates_calendar_business_minutes_between(from_datetime text, to_datetime text, hours text, calendar text) returns int
language plpgsql immutable strict as $$
declare
    fa bigint := hikarikit._cal_dt(from_datetime);
    fb bigint := hikarikit._cal_dt(to_datetime);
    ph text := hikarikit._cal_hours(hours);
    nc text := hikarikit._cal_normalize(calendar);
    periods text[] := string_to_array(ph, ',');
    pr text;
    a bigint;
    b bigint;
    sign int := 1;
    n bigint;
    lo int;
    hi int;
    total int := 0;
begin
    if fa > fb then a := fb; b := fa; sign := -1; else a := fa; b := fb; end if;
    for n in a / 10000..b / 10000 loop
        if hikarikit._cal_reason(hikarikit._dt(n), nc) is not null then continue; end if;
        lo := case when n = a / 10000 then (a % 10000)::int else 0 end;
        hi := case when n = b / 10000 then (b % 10000)::int else 1440 end;
        foreach pr in array periods loop
            total := total + greatest(0, least(split_part(pr, '-', 2)::int, hi) - greatest(split_part(pr, '-', 1)::int, lo));
        end loop;
    end loop;
    return total * sign;
end
$$;

-- ---- 祝日の一覧 -----------------------------------------------------------------

create or replace function hikarikit.dates_holidays_list_year(year int) returns table (ord int, day date, name text)
language plpgsql immutable strict as $$
begin
    if year < 1955 or year > 2099 then perform hikarikit._e_range('HK-DATE-0001'); end if;
    return query select (row_number() over (order by h.hday))::int, h.hday, h.hname
                   from hikarikit.calendar_holiday h
                  where h.hday between make_date(year, 1, 1) and make_date(year, 12, 31) order by h.hday;
end
$$;

create or replace function hikarikit.dates_holidays_list_range(from_date date, to_date date) returns table (ord int, day date, name text)
language plpgsql immutable strict as $$
begin
    perform hikarikit._ord(from_date);
    perform hikarikit._ord(to_date);
    if extract(year from from_date) < 1955 or extract(year from from_date) > 2099
       or extract(year from to_date) < 1955 or extract(year from to_date) > 2099 then
        perform hikarikit._e_range('HK-DATE-0001');
    end if;
    if (select count(*) from hikarikit.calendar_holiday h where h.hday between from_date and to_date) > 3700 then
        perform hikarikit._e_range('HK-CALC-0009');
    end if;
    return query select (row_number() over (order by h.hday))::int, h.hday, h.hname
                   from hikarikit.calendar_holiday h where h.hday between from_date and to_date order by h.hday;
end
$$;

-- その日より後の最初の祝日（1 行）。2099 年を超えるなら RANGE
create or replace function hikarikit.dates_holidays_next_holiday(d date) returns table (ord int, day date, name text)
language plpgsql immutable strict as $$
declare
    r record;
begin
    perform hikarikit._ord(d);
    if extract(year from d) < 1955 or extract(year from d) > 2099 then perform hikarikit._e_range('HK-DATE-0001'); end if;
    select h.hday as dd, h.hname as nn into r from hikarikit.calendar_holiday h where h.hday > d order by h.hday limit 1;
    if not found then perform hikarikit._e_range('HK-DATE-0001'); end if;
    ord := 1; day := r.dd; name := r.nn;
    return next;
end
$$;
