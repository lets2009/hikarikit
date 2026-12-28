-- JP Hikari Kit SQL 版: 日付の読み書きモジュール（dates_text）
-- いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。手本は Python 版 hikarikit/dates_text。
-- 読み取りの誤り: 読めない形は PARSE、存在しない日・元号の期間外・曜日の食い違いは INVALID、範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）は RANGE。
-- 全角英数・記号（U+FF01〜U+FF5E）だけ半角にする（NFKC は使わない）。数字は半角 0〜9 と漢数字だけ。

-- ---- 内部 ---------------------------------------------------------------

-- 全角の記号・英数（U+FF01〜U+FF5E）を半角にする
create or replace function hikarikit._tx_norm(s text) returns text
language plpgsql immutable as $$
declare
    out text := '';
    i int;
    o int;
begin
    for i in 1..length(s) loop
        o := ascii(substr(s, i, 1));
        if o between 65281 and 65374 then
            out := out || chr(o - 65248);
        else
            out := out || substr(s, i, 1);
        end if;
    end loop;
    return out;
end
$$;

create or replace function hikarikit._tx_strip(s text) returns text
language sql immutable as $$ select btrim(s, E' \t\r\n　') $$;

-- 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0
create or replace function hikarikit._tx_weekday_token(tok text) returns int
language plpgsql immutable as $$
declare
    low text := lower(tok);
    en3 text[] := array['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
    en text[] := array['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
    i int;
begin
    if length(tok) = 1 and position(tok in '月火水木金土日') > 0 then
        return position(tok in '月火水木金土日');
    end if;
    if length(tok) = 3 and position(substr(tok, 1, 1) in '月火水木金土日') > 0 and substr(tok, 2) = '曜日' then
        return position(substr(tok, 1, 1) in '月火水木金土日');
    end if;
    for i in 1..7 loop
        if low = en3[i] or low = en[i] then return i; end if;
    end loop;
    return 0;
end
$$;

-- 語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE
create or replace function hikarikit._tx_squeeze(s text) returns text
language plpgsql immutable as $$
declare
    ws text := E' \t\r\n　';
    kall text := '〇一二三四五六七八九十百千';
    out text := '';
    i int;
    j int;
    n int := length(s);
    c text;
    a text;
    b text;
begin
    for i in 1..n loop
        c := substr(s, i, 1);
        if position(c in ws) > 0 then
            if i > 1 and i < n then
                a := substr(s, i - 1, 1);
                j := i + 1;
                while j <= n and position(substr(s, j, 1) in ws) > 0 loop
                    j := j + 1;
                end loop;
                b := case when j <= n then substr(s, j, 1) else '' end;
                if (ascii(a) between 48 and 57 or position(a in kall) > 0)
                   and b <> '' and (ascii(b) between 48 and 57 or position(b in kall) > 0) then
                    perform hikarikit._e_parse('HK-DTEXT-0001');
                end if;
            end if;
        else
            out := out || c;
        end if;
    end loop;
    return out;
end
$$;

-- 漢数字の並びの値。戻りは '値|形'（形は p<文字数> か l<千があるか 0/1>）。読めなければ ''
create or replace function hikarikit._tx_kanji_value(tok text) returns text
language plpgsql immutable as $$
declare
    kpos text := '〇一二三四五六七八九';
    units text[] := array['千', '百', '十'];
    mults int[] := array[1000, 100, 10];
    i int;
    v bigint := 0;
    pos int := 1;
    total bigint := 0;
    has_sen int := 0;
    n int := length(tok);
    c text;
begin
    for i in 1..n loop
        if position(substr(tok, i, 1) in kpos) = 0 then
            v := -1;
            exit;
        end if;
        v := least(v * 10 + position(substr(tok, i, 1) in kpos) - 1, 1000000);
    end loop;
    if v >= 0 and n > 0 then
        return v || '|p' || n;
    end if;
    for i in 1..3 loop
        if pos + 1 <= n and position(substr(tok, pos, 1) in '一二三四五六七八九') > 0 and substr(tok, pos + 1, 1) = units[i] then
            total := total + (position(substr(tok, pos, 1) in kpos) - 1) * mults[i];
            pos := pos + 2;
            if i = 1 then has_sen := 1; end if;
        elsif pos <= n and substr(tok, pos, 1) = units[i] then
            total := total + mults[i];
            pos := pos + 1;
            if i = 1 then has_sen := 1; end if;
        end if;
    end loop;
    if pos <= n and position(substr(tok, pos, 1) in '一二三四五六七八九') > 0 then
        total := total + position(substr(tok, pos, 1) in kpos) - 1;
        pos := pos + 1;
    end if;
    if pos <> n + 1 then return ''; end if;
    return total || '|l' || has_sen;
end
$$;

-- 位置 i（1 始まり）から数を読む。戻りは '種類|値|形|次の位置'（種類 a=半角数字 k=漢数字）。数でなければ ''。漢数字の文法違反は PARSE
create or replace function hikarikit._tx_read_num(s text, i int) returns text
language plpgsql immutable as $$
declare
    kall text := '〇一二三四五六七八九十百千';
    n int := length(s);
    c text;
    j int;
    r text;
    ds text;
begin
    if i > n then return ''; end if;
    c := substr(s, i, 1);
    if ascii(c) between 48 and 57 then
        j := i;
        while j <= n and ascii(substr(s, j, 1)) between 48 and 57 loop
            j := j + 1;
        end loop;
        ds := substr(s, i, j - i);
        return 'a|' || case when length(ds) <= 4 then ds::int else 0 end || '|' || length(ds) || '|' || j;
    end if;
    if position(c in kall) > 0 then
        j := i;
        while j <= n and position(substr(s, j, 1) in kall) > 0 loop
            j := j + 1;
        end loop;
        r := hikarikit._tx_kanji_value(substr(s, i, j - i));
        if r = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
        return 'k|' || r || '|' || j;
    end if;
    return '';
end
$$;

-- 日付（with_day = 1）か年月（0）を読んで、'YYYY-MM-DD' か 'YYYY-MM' にする
create or replace function hikarikit._tx_parse(p_text text, with_day int) returns text
language plpgsql immutable as $$
declare
    s text;
    wd int := 0;
    n int;
    i int;
    k int;
    era int := 0;
    yv bigint;
    mv bigint;
    dv bigint := 0;
    ykind text;
    gan boolean := false;
    marker boolean;
    sep text;
    t text;
    tk text;
    tv bigint;
    tf text;
    tn int;
    names text[] := array['明治', '大正', '昭和', '平成', '令和'];
    ones text := '明大昭平令';
    letters text := 'MTSHR';
    starts bigint[] := array[hikarikit._to_ord(1868, 1, 25), hikarikit._to_ord(1912, 7, 30), hikarikit._to_ord(1926, 12, 25),
                             hikarikit._to_ord(1989, 1, 8), hikarikit._to_ord(2019, 5, 1)];
    ends bigint[] := array[hikarikit._to_ord(1912, 7, 29), hikarikit._to_ord(1926, 12, 24), hikarikit._to_ord(1989, 1, 7),
                           hikarikit._to_ord(2019, 4, 30), null];
    start_years int[] := array[1868, 1912, 1926, 1989, 2019];
    wmin bigint := hikarikit._to_ord(1873, 1, 1);
    wmax bigint := hikarikit._to_ord(2099, 12, 31);
    gy bigint;
    ord_ bigint;
    first_ bigint;
    last_ bigint;
    cur text;
    p int;
begin
    s := hikarikit._tx_strip(hikarikit._tx_norm(p_text));
    if with_day = 1 then
        -- 末尾の曜日を取り除く
        if right(s, 1) = ')' and position('(' in s) > 0 then
            p := length(s) - position('(' in reverse(s)) + 1;
            k := hikarikit._tx_weekday_token(substr(s, p + 1, length(s) - p - 1));
            if k > 0 then
                wd := k;
                s := hikarikit._tx_strip(substr(s, 1, p - 1));
            end if;
        end if;
        if wd = 0 and length(s) >= 3 and right(s, 2) = '曜日' and position(substr(s, length(s) - 2, 1) in '月火水木金土日') > 0 then
            wd := position(substr(s, length(s) - 2, 1) in '月火水木金土日');
            s := hikarikit._tx_strip(substr(s, 1, length(s) - 3));
        end if;
    end if;
    if with_day = 1 and s = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
    s := hikarikit._tx_squeeze(s);
    if with_day = 0 and length(s) > 1 and right(s, 1) in ('分', '度') then
        s := substr(s, 1, length(s) - 1);
    end if;
    if s = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
    n := length(s);

    -- ---- 書き方を読む（_scan）
    if with_day = 1 and n = 8 and s ~ '^[0-9]+$' then
        yv := substr(s, 1, 4)::int; mv := substr(s, 5, 2)::int; dv := substr(s, 7, 2)::int;
    elsif with_day = 0 and n = 6 and s ~ '^[0-9]+$' then
        yv := substr(s, 1, 4)::int; mv := substr(s, 5, 2)::int;
    else
        k := 0;
        for i in 1..5 loop
            if left(s, 2) = names[i] then era := i; k := 2; exit; end if;
        end loop;
        if era = 0 then
            for i in 1..5 loop
                if left(s, 1) = substr(ones, i, 1) then era := i; k := 1; exit; end if;
            end loop;
        end if;
        if era = 0 and s ~ '^[A-Za-z]' then
            for i in 1..5 loop
                if upper(left(s, 1)) = substr(letters, i, 1) then era := i; k := 1; exit; end if;
            end loop;
        end if;
        i := k + 1;
        if era > 0 then
            if substr(s, i, 1) = '元' then
                gan := true; yv := 1; ykind := 'g'; i := i + 1;
            else
                t := hikarikit._tx_read_num(s, i);
                if t = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
                tk := split_part(t, '|', 1);
                if tk = 'a' and split_part(t, '|', 3)::int > 3 then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
                ykind := tk; yv := split_part(t, '|', 2)::bigint; i := split_part(t, '|', 4)::int;
            end if;
        else
            t := hikarikit._tx_read_num(s, i);
            if t = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
            tk := split_part(t, '|', 1);
            tf := split_part(t, '|', 3);
            -- 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り
            if tk = 'a' then
                if tf::int <> 4 then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
            elsif not (tf = 'p4' or tf = 'l1') then
                perform hikarikit._e_parse('HK-DTEXT-0001');
            end if;
            ykind := tk; yv := split_part(t, '|', 2)::bigint; i := split_part(t, '|', 4)::int;
        end if;
        if i > n then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
        sep := substr(s, i, 1);
        if sep = '年' then
            marker := true;
        elsif sep in ('.', '/', '-') and not gan and ykind = 'a' then
            marker := false;
        else
            perform hikarikit._e_parse('HK-DTEXT-0001');
        end if;
        i := i + 1;
        t := hikarikit._tx_read_num(s, i);
        if t = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
        tk := split_part(t, '|', 1);
        if (tk = 'a' and split_part(t, '|', 3)::int > 2) or (not marker and tk <> 'a') then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
        mv := split_part(t, '|', 2)::bigint; i := split_part(t, '|', 4)::int;
        if marker then
            if substr(s, i, 1) <> '月' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
            i := i + 1;
            if with_day = 1 then
                t := hikarikit._tx_read_num(s, i);
                if t = '' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
                if split_part(t, '|', 1) = 'a' and split_part(t, '|', 3)::int > 2 then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
                dv := split_part(t, '|', 2)::bigint; i := split_part(t, '|', 4)::int;
                if substr(s, i, 1) <> '日' then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
                i := i + 1;
            end if;
        elsif with_day = 1 then
            if substr(s, i, 1) <> sep then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
            t := hikarikit._tx_read_num(s, i + 1);
            if t = '' or split_part(t, '|', 1) <> 'a' or split_part(t, '|', 3)::int > 2 then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
            dv := split_part(t, '|', 2)::bigint; i := split_part(t, '|', 4)::int;
        end if;
        if i <> n + 1 then perform hikarikit._e_parse('HK-DTEXT-0001'); end if;
    end if;

    -- ---- 意味を確かめる
    if with_day = 1 then
        if era = 0 then
            if mv < 1 or mv > 12 or dv < 1 or dv > hikarikit._dim(yv, mv::int) then perform hikarikit._e_invalid('HK-COM-0002'); end if;
            if yv < 1 or yv > 9999 then perform hikarikit._e_range('HK-DATE-0011'); end if;
            ord_ := hikarikit._to_ord(yv, mv::int, dv::int);
        else
            if yv < 1 then perform hikarikit._e_invalid('HK-DATE-0005'); end if;
            gy := start_years[era] + yv - 1;
            if mv < 1 or mv > 12 or dv < 1 or dv > hikarikit._dim(gy, mv::int) then perform hikarikit._e_invalid('HK-COM-0002'); end if;
            ord_ := hikarikit._to_ord(gy, mv::int, dv::int);
            if ord_ < wmin then perform hikarikit._e_range('HK-DATE-0003'); end if;
            if ord_ < starts[era] or (ends[era] is not null and ord_ > ends[era]) then perform hikarikit._e_invalid('HK-DATE-0004'); end if;
            if ord_ > wmax then perform hikarikit._e_range('HK-DATE-0003'); end if;
        end if;
        if wd > 0 and (ord_ - 1) % 7 + 1 <> wd then perform hikarikit._e_invalid('HK-DTEXT-0002'); end if;
        return to_char(hikarikit._dt(ord_), 'YYYY-MM-DD');
    end if;
    -- 年月
    if mv < 1 or mv > 12 then perform hikarikit._e_invalid('HK-CALC-0003'); end if;
    if era = 0 then
        if yv < 1 or yv > 9999 then perform hikarikit._e_range('HK-DATE-0011'); end if;
        return hikarikit._fmt_ym(yv, mv::int);
    end if;
    if yv < 1 then perform hikarikit._e_invalid('HK-DATE-0005'); end if;
    gy := start_years[era] + yv - 1;
    first_ := hikarikit._to_ord(gy, mv::int, 1);
    last_ := hikarikit._to_ord(gy, mv::int, hikarikit._dim(gy, mv::int));
    if last_ < wmin then perform hikarikit._e_range('HK-DATE-0003'); end if;
    if last_ < starts[era] or (ends[era] is not null and first_ > ends[era]) then perform hikarikit._e_invalid('HK-DATE-0004'); end if;
    if first_ > wmax then perform hikarikit._e_range('HK-DATE-0003'); end if;
    return hikarikit._fmt_ym(gy, mv::int);
end
$$;

-- 元号の年（元年は「元」）
create or replace function hikarikit._tx_era_year(ey int) returns text
language sql immutable as $$ select case when ey = 1 then '元' else ey::text end $$;

-- ---- 公開 ---------------------------------------------------------------

-- 西暦・和暦・漢数字・曜日つきの日付を読む
create or replace function hikarikit.dates_text_parse_date(text_ text) returns date
language sql immutable strict as $$ select hikarikit._tx_parse(text_, 1)::date $$;

-- Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く
create or replace function hikarikit.dates_text_format_date(d date, pattern text) returns text
language plpgsql immutable strict as $$
declare
    n int := hikarikit._ord(d);
    y int := hikarikit._yi(d);
    m int := hikarikit._mi(d);
    dd int := hikarikit._di(d);
    wd int := hikarikit._wd(d);
    toks text[] := array['yyyy', 'dddd', 'aaaa', 'ddd', 'ggg', 'aaa', 'yy', 'mm', 'dd', 'gg', 'ee', 'm', 'd', 'g', 'e', 'E'];
    out text := '';
    i int := 1;
    len int := length(pattern);
    j int;
    t text;
    tok text;
    e int;
    ey int;
    c text;
begin
    while i <= len loop
        c := substr(pattern, i, 1);
        if c = '"' then
            j := position('"' in substr(pattern, i + 1));
            if j = 0 then perform hikarikit._e_invalid('HK-DTEXT-0003'); end if;
            out := out || substr(pattern, i + 1, j - 1);
            i := i + j + 1;
            continue;
        end if;
        tok := null;
        foreach t in array toks loop
            if substr(pattern, i, length(t)) = t then tok := t; exit; end if;
        end loop;
        if tok is null then
            out := out || c;
            i := i + 1;
            continue;
        end if;
        i := i + length(tok);
        if tok = 'yyyy' then out := out || lpad(y::text, 4, '0');
        elsif tok = 'yy' then out := out || lpad((y % 100)::text, 2, '0');
        elsif tok = 'm' then out := out || m;
        elsif tok = 'mm' then out := out || lpad(m::text, 2, '0');
        elsif tok = 'd' then out := out || dd;
        elsif tok = 'dd' then out := out || lpad(dd::text, 2, '0');
        elsif tok = 'dddd' then out := out || (array['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'])[wd];
        elsif tok = 'ddd' then out := out || (array['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])[wd];
        elsif tok = 'aaaa' then out := out || substr('月火水木金土日', wd, 1) || '曜日';
        elsif tok = 'aaa' then out := out || substr('月火水木金土日', wd, 1);
        else
            e := hikarikit._era_idx(d);
            ey := y - (array[1868, 1912, 1926, 1989, 2019])[e] + 1;
            if tok = 'ggg' then out := out || (array['明治', '大正', '昭和', '平成', '令和'])[e];
            elsif tok = 'gg' then out := out || substr('明大昭平令', e, 1);
            elsif tok = 'g' then out := out || substr('MTSHR', e, 1);
            elsif tok = 'e' then out := out || ey;
            elsif tok = 'ee' then out := out || lpad(ey::text, 2, '0');
            else out := out || hikarikit._tx_era_year(ey);
            end if;
        end if;
    end loop;
    return out;
end
$$;

-- 期間を文字にする。from が後なら INVALID
create or replace function hikarikit.dates_text_format_range(from_date date, to_date date, style int default 0) returns text
language plpgsql immutable strict as $$
declare
    ay int := hikarikit._yi(from_date); am int := hikarikit._mi(from_date); ad int := hikarikit._di(from_date);
    byr int := hikarikit._yi(to_date);   bm int := hikarikit._mi(to_date);   bd int := hikarikit._di(to_date);
    ea int; eb int; eya int; eyb int;
    left_ text;
    right_ text;
    ys int[] := array[1868, 1912, 1926, 1989, 2019];
    nm text[] := array['明治', '大正', '昭和', '平成', '令和'];
begin
    perform hikarikit._ord(from_date);
    perform hikarikit._ord(to_date);
    if style not in (0, 1, 2, 3) then perform hikarikit._e_invalid('HK-COM-0001'); end if;
    if from_date > to_date then perform hikarikit._e_invalid('HK-CALC-0007'); end if;
    if style in (0, 1) then
        left_ := ay || '年' || am || '月' || ad || '日';
        if style = 1 and from_date = to_date then return left_; end if;
        if style = 0 or ay <> byr then
            right_ := byr || '年' || bm || '月' || bd || '日';
        elsif am <> bm then
            right_ := bm || '月' || bd || '日';
        else
            right_ := bd || '日';
        end if;
        return left_ || '〜' || right_;
    end if;
    ea := hikarikit._era_idx(from_date); eb := hikarikit._era_idx(to_date);
    eya := ay - ys[ea] + 1; eyb := byr - ys[eb] + 1;
    left_ := nm[ea] || hikarikit._tx_era_year(eya) || '年' || am || '月' || ad || '日';
    if style = 3 and from_date = to_date then return left_; end if;
    if style = 2 or ea <> eb or eya <> eyb then
        right_ := nm[eb] || hikarikit._tx_era_year(eyb) || '年' || bm || '月' || bd || '日';
    elsif am <> bm then
        right_ := bm || '月' || bd || '日';
    else
        right_ := bd || '日';
    end if;
    return left_ || '〜' || right_;
end
$$;

-- 年月を読んで YYYY-MM にする
create or replace function hikarikit.dates_text_parse_year_month(text_ text) returns text
language sql immutable strict as $$ select hikarikit._tx_parse(text_, 0) $$;

-- YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）
create or replace function hikarikit.dates_text_format_year_month(ym text, style int default 0) returns text
language plpgsql immutable strict as $$
declare
    p int := hikarikit._parse_ym(ym);
    y int := p / 100;
    m int := p % 100;
    last_ date;
    e int;
    ey int;
begin
    if style = 0 then return y || '年' || m || '月'; end if;
    if style not in (1, 2, 3) then perform hikarikit._e_invalid('HK-COM-0001'); end if;
    last_ := make_date(y, m, hikarikit._dim(y, m));
    e := hikarikit._era_idx(last_);
    ey := y - (array[1868, 1912, 1926, 1989, 2019])[e] + 1;
    if style = 1 then return (array['明治', '大正', '昭和', '平成', '令和'])[e] || hikarikit._tx_era_year(ey) || '年' || m || '月'; end if;
    if style = 2 then return substr('MTSHR', e, 1) || ey || '.' || m; end if;
    return substr('MTSHR', e, 1) || lpad(ey::text, 2, '0') || '.' || lpad(m::text, 2, '0');
end
$$;
