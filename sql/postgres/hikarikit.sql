-- JP Hikari Kit SQL 版（PostgreSQL 13 以上）
-- 含むモジュール: dates, text, number, money, nayose, dates_calc, dates_text, dates_calendar
-- sql/postgres/src/*.sql を順につないだもの（組み立てツールが作る）。
-- 使い方: psql -v ON_ERROR_STOP=1 -f hikarikit.sql データベース名
-- やり直すとき: drop schema hikarikit cascade; のあとでもう一度流す。

-- ==== 00_schema.sql ====
-- JP Hikari Kit SQL 版（PostgreSQL 13 以上）: スキーマと型
-- このファイルは手で編集してよい（90_data_number.sql・91_data_text.sql・92_nayose_data.sql は tools/sql/ の生成物）。
--
-- エラーの決まり（RAISE EXCEPTION）:
--   SQLSTATE  UF001 = RANGE（対応範囲の外）
--             UF002 = INVALID（存在しない日付・不正な引数・使えない文字）
--             UF003 = PARSE（文字列を読み取れない）
--   メッセージの頭は 'RANGE: ' 'INVALID: ' 'PARSE: '。文字の位置が分かるもの（text モジュールの全銀変換）は
--   'INVALID@3: ' のように @位置（0 始まり・コードポイント単位）が付く。
--   種類のあとに、理由ごとの番号が付く: 'INVALID: [HK-TAX-0001] 文面'（'INVALID@3: [HK-TEXT-0001] 文面'）。番号の一覧は docs/error-codes.md。

create schema if not exists hikarikit;
comment on schema hikarikit is 'JP Hikari Kit: 日本の業務計算の部品（日付・文字・番号・金額ほか）';

do $$
begin
    create type hikarikit.money_line as (rate int, amount bigint);
exception when duplicate_object then
    null;
end
$$;
comment on type hikarikit.money_line is 'インボイス計算の明細 1 行（税率 %・金額）';

-- ==== 10_tables_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（日付の拡充: dates_calendar）: 祝日の表
-- 1955〜2099 年の祝日（振替休日・国民の休日は「休日」）。中身は 93_data_dates_calendar.sql（tools/sql/gen_dates_ext.py の生成物）。
create table if not exists hikarikit.calendar_holiday (
    hday  date primary key,
    hname text not null
);

-- ==== 10_tables_nayose.sql ====
-- JP Hikari Kit SQL 版（名寄せモジュール）: 埋め込みデータの表（中身は 92_nayose_data.sql が入れる。元は tests/vectors/nayose_table_*.tsv）

-- 幅・互換の分解 2,100 件。class: wide・narrow=WIDTH、compose=半角カナ＋濁点の合成（cp=合成後の 1 文字、to_text=基本の字＋U+3099/309A）、
-- ほかは COMPAT（to_text は空のこともある）
create table if not exists hikarikit.nayose_compat (
    cp      int  primary key,
    class   text not null,
    to_text text not null
);
create unique index if not exists nayose_compat_compose on hikarikit.nayose_compat (to_text) where class = 'compose';

-- 旧字体・異体字 378 件（旧 → 標準）
create table if not exists hikarikit.nayose_kanji (
    old_cp int primary key,
    new_cp int not null
);

-- カナのゆれ 49 件（step: first → small → voice の順に当てる）
create table if not exists hikarikit.nayose_kana (
    step    text not null check (step in ('first', 'small', 'voice')),
    from_cp int  not null,
    to_cp   int  not null,
    primary key (step, from_cp)
);

-- 法人格 43 種（short: 括弧つき略記の中身の並び、zengin: 全銀の略語。無ければ空）
create table if not exists hikarikit.nayose_corp (
    id     int  primary key,
    formal text not null,
    short  text[] not null,
    zengin text not null
);

-- 法人格の検出用の形（COMPAT・WIDTH・KANJI をかけたもの）。pos: A=前にも後ろにも付く F=前だけ（カ)） B=後ろだけ（(カ）
create table if not exists hikarikit.nayose_corp_variant (
    ord  int  primary key,
    norm text not null,
    id   int  not null,
    pos  char(1) not null check (pos in ('A', 'F', 'B'))
);

-- ==== 10_tables_number.sql ====
-- JP Hikari Kit SQL 版（番号モジュール）: 埋め込みデータの表（中身は 90_data_number.sql が入れる）

-- 市外局番の長さの規則（先頭の 0 を含む桁数。長い先頭ほど優先）
create table if not exists hikarikit.phone_area_rule (
    prefix      text primary key,
    area_length int  not null
);

-- ==== 10_tables_text.sql ====
-- JP Hikari Kit SQL 版（文字モジュール）: 埋め込みデータの表（中身は 91_data_text.sql が入れる）

-- CP932（Windows の Shift_JIS）で表せる文字のビット表。U+0000〜U+FFFF の 65536 ビット（8192 バイト）
-- バイト i のビット j（下位が 0）が コードポイント i*8+j
create table if not exists hikarikit.cp932_bitmap (
    id   int primary key check (id = 1),
    bits bytea not null
);

-- 口座名義の略語表（ゆうちょ銀行の公開表）。category: C=法人 O=営業所 B=事業
create table if not exists hikarikit.zengin_abbreviation (
    ord      int  primary key,
    category char(1) not null check (category in ('C', 'O', 'B')),
    name     text not null unique,
    kana     text not null
);

-- ==== 20_dates.sql ====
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

-- ==== 21_dates_calc.sql ====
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

-- ==== 22_dates_text.sql ====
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

-- ==== 23_dates_calendar.sql ====
-- JP Hikari Kit SQL 版: 会社のカレンダーモジュール（dates_calendar）
-- 文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
-- 手本は Python 版 hikarikit/dates_calendar。定義の書き方・誤りの場所つきの INVALID は docs/dates-ext.md。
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

-- ==== 30_text.sql ====
-- JP Hikari Kit SQL 版: 文字モジュール（全角・半角・かな、全銀カナ、CP932）
-- 手本は Java 版 com.mileagetechno.hikarikit.text。文字の位置はコードポイント単位（0 始まり）。
-- データベースの文字コードは UTF8 であること（chr()・ascii() をコードポイントとして使う）。
--
-- 変換の対象 flags: 1=英数字 2=記号 4=空白 8=カナ（15=全部）

-- ---- 内部（半角カナの表） -------------------------------------------------------

-- U+FF61〜U+FF9D の半角カナに対応する全角の文字（61 文字）
create or replace function hikarikit._full_of_half() returns text
language sql immutable as $$
    select '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン'::text
$$;

-- 全角の文字（コードポイント）に対応する半角カナ（濁点つきは 2 文字）。無ければ null
create or replace function hikarikit._half_kana(c int) returns text
language plpgsql immutable as $$
declare
    i int;
    k int;
    base int;
    dk text := chr(65438);   -- ﾞ U+FF9E
    hd text := chr(65439);   -- ﾟ U+FF9F
begin
    i := strpos(hikarikit._full_of_half(), chr(c));
    if i > 0 then
        return chr(65376 + i);
    end if;
    case c
        when 12532 then return chr(65395) || dk;   -- ヴ → ｳﾞ
        when 12535 then return chr(65436) || dk;   -- ヷ → ﾜﾞ
        when 12538 then return chr(65382) || dk;   -- ヺ → ｦﾞ
        when 12443 then return dk;                 -- ゛
        when 12441 then return dk;                 -- 結合用の濁点
        when 12444 then return hd;                 -- ゜
        when 12442 then return hd;                 -- 結合用の半濁点
        else null;
    end case;
    -- ガ〜ド
    if c >= 12460 and c <= 12489 then
        if (case when c <= 12482 then (c - 12459) % 2 = 1 else c in (12485, 12487, 12489) end) then
            return hikarikit._half_kana(c - 1) || dk;
        end if;
    end if;
    -- バ〜ボ・パ〜ポ
    if c >= 12495 and c <= 12509 then   -- 0x30CF〜0x30DD
        k := (c - 12495) % 3;
        base := c - k;
        if k = 1 then
            return hikarikit._half_kana(base) || dk;
        elsif k = 2 then
            return hikarikit._half_kana(base) || hd;
        end if;
    end if;
    return null;
end
$$;

-- 半角カナ（コードポイント）＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0
create or replace function hikarikit._combine_kana(half int, mark int) returns int
language plpgsql immutable as $$
declare
    i int := half - 65377;   -- 0xFF61
    f int;
begin
    if i < 0 or i >= char_length(hikarikit._full_of_half()) then
        return 0;
    end if;
    f := ascii(substr(hikarikit._full_of_half(), i + 1, 1));
    if mark = 65438 then          -- ﾞ
        if f = 12454 then return 12532; end if;   -- ウ → ヴ
        if f = 12527 then return 12535; end if;   -- ワ → ヷ
        if f = 12530 then return 12538; end if;   -- ヲ → ヺ
        if (f >= 12459 and f <= 12481 and (f - 12459) % 2 = 0) or f in (12484, 12486, 12488) then
            return f + 1;
        end if;
        if f >= 12495 and f <= 12507 and (f - 12495) % 3 = 0 then
            return f + 1;
        end if;
    elsif mark = 65439 then       -- ﾟ
        if f >= 12495 and f <= 12507 and (f - 12495) % 3 = 0 then
            return f + 2;
        end if;
    end if;
    return 0;
end
$$;

-- ---- かな・全角半角 ---------------------------------------------------------------

-- 全角 → 半角。flags は 1=英数字 2=記号 4=空白 8=カナ。漢字などはそのまま
create or replace function hikarikit.text_kana_to_hankaku(input text, flags int default 15) returns text
language plpgsql immutable strict as $$
declare
    out_ text := '';
    ch text;
    c int;
    a int;
    h text;
    alnum boolean;
begin
    for i in 1 .. char_length(input) loop
        ch := substr(input, i, 1);
        c := ascii(ch);
        if c >= 65281 and c <= 65374 then              -- ！〜～
            a := c - 65248;
            alnum := (a between 48 and 57) or (a between 65 and 90) or (a between 97 and 122);
            if (alnum and (flags & 1) <> 0) or (not alnum and (flags & 2) <> 0) then
                out_ := out_ || chr(a);
                continue;
            end if;
        elsif c = 12288 then                            -- 全角空白
            if (flags & 4) <> 0 then
                out_ := out_ || ' ';
                continue;
            end if;
        elsif (flags & 8) <> 0 then
            h := hikarikit._half_kana(c);
            if h is not null then
                out_ := out_ || h;
                continue;
            end if;
        end if;
        out_ := out_ || ch;
    end loop;
    return out_;
end
$$;

-- 半角 → 全角。flags は text_kana_to_hankaku と同じ。ｶﾞ のような 2 文字は 1 文字にまとめる
create or replace function hikarikit.text_kana_to_zenkaku(input text, flags int default 15) returns text
language plpgsql immutable strict as $$
declare
    out_ text := '';
    ch text;
    c int;
    m int;
    comb int;
    alnum boolean;
    i int := 1;
    n int := char_length(input);
begin
    while i <= n loop
        ch := substr(input, i, 1);
        c := ascii(ch);
        i := i + 1;
        if c >= 33 and c <= 126 then
            alnum := (c between 48 and 57) or (c between 65 and 90) or (c between 97 and 122);
            if (alnum and (flags & 1) <> 0) or (not alnum and (flags & 2) <> 0) then
                out_ := out_ || chr(c + 65248);
                continue;
            end if;
        elsif c = 32 then
            if (flags & 4) <> 0 then
                out_ := out_ || chr(12288);
                continue;
            end if;
        elsif (flags & 8) <> 0 and c >= 65377 and c <= 65437 then   -- ｡〜ﾝ
            if i <= n then
                m := ascii(substr(input, i, 1));
                if m = 65438 or m = 65439 then
                    comb := hikarikit._combine_kana(c, m);
                    if comb <> 0 then
                        out_ := out_ || chr(comb);
                        i := i + 1;
                        continue;
                    end if;
                end if;
            end if;
            out_ := out_ || substr(hikarikit._full_of_half(), c - 65376, 1);
            continue;
        elsif (flags & 8) <> 0 and c = 65438 then
            out_ := out_ || chr(12443);   -- ゛
            continue;
        elsif (flags & 8) <> 0 and c = 65439 then
            out_ := out_ || chr(12444);   -- ゜
            continue;
        end if;
        out_ := out_ || ch;
    end loop;
    return out_;
end
$$;

-- ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
create or replace function hikarikit.text_kana_hiragana_to_katakana(input text) returns text
language plpgsql immutable strict as $$
declare
    out_ text := '';
    c int;
begin
    for i in 1 .. char_length(input) loop
        c := ascii(substr(input, i, 1));
        if (c >= 12353 and c <= 12438) or c = 12445 or c = 12446 then
            out_ := out_ || chr(c + 96);
        else
            out_ := out_ || substr(input, i, 1);
        end if;
    end loop;
    return out_;
end
$$;

-- カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
create or replace function hikarikit.text_kana_katakana_to_hiragana(input text) returns text
language plpgsql immutable strict as $$
declare
    out_ text := '';
    c int;
begin
    for i in 1 .. char_length(input) loop
        c := ascii(substr(input, i, 1));
        if (c >= 12449 and c <= 12534) or c = 12541 or c = 12542 then
            out_ := out_ || chr(c - 96);
        else
            out_ := out_ || substr(input, i, 1);
        end if;
    end loop;
    return out_;
end
$$;

-- ---- 全銀カナ -----------------------------------------------------------------------

-- 全銀フォーマットで使える半角の 1 文字か（コードポイント）
create or replace function hikarikit._zengin_allowed(x int, ext boolean) returns boolean
language sql immutable as $$
    select (x between 48 and 57) or (x between 65 and 90)
        or x in (32, 40, 41, 45, 46)
        or (x between 65382 and 65439 and x <> 65392)
        or (ext and x in (92, 47, 65378, 65379))
$$;

-- 全銀カナに変換する本体。offset は位置の数え始め（エラーの位置用）
create or replace function hikarikit._zengin_convert(input text, ext boolean, offset_ int) returns text
language plpgsql immutable as $$
declare
    small_full  text := 'ァィゥェォッャュョヮヵヶヰヱ';
    large_full  text := 'アイウエオツヤユヨワカケイエ';
    small_half  text := 'ｧｨｩｪｫｯｬｭｮ';
    large_half  text := 'ｱｲｳｴｵﾂﾔﾕﾖ';
    out_ text := '';
    c int;
    c0 int;
    idx int;
    k int;
    seq text;
    x text;
    xc int;
    h text;
begin
    for idx in 0 .. char_length(input) - 1 loop
        c := ascii(substr(input, idx + 1, 1));
        c0 := c;
        if c >= 65281 and c <= 65374 then
            c := c - 65248;
        elsif c = 12288 then
            c := 32;
        end if;
        if c >= 97 and c <= 122 then
            c := c - 32;
        end if;
        if (c >= 12353 and c <= 12438) or c = 12445 or c = 12446 then   -- ひらがな → カタカナ
            c := c + 96;
        end if;
        -- ハイフン類・長音 → -（ー ｰ - ‐ ‑ – — ― −）
        if c in (12540, 65392, 45, 8208, 8209, 8211, 8212, 8213, 8722) then
            out_ := out_ || '-';
            continue;
        end if;
        if c = 12539 or c = 65381 then     -- ・ ･ → .
            out_ := out_ || '.';
            continue;
        end if;
        if c = 92 or c = 165 or c = 65509 then   -- \ ¥ ￥
            if not ext then
                raise exception 'INVALID@%: [HK-TEXT-0001] 全銀フォーマットで使えない文字です: 位置 % 「%」', offset_ + idx, offset_ + idx, chr(c)
                    using errcode = 'UF002';
            end if;
            out_ := out_ || '\';
            continue;
        end if;
        if c = 12300 then
            c := 65378;
        elsif c = 12301 then
            c := 65379;
        end if;
        if c = 12536 then
            seq := chr(65394) || chr(65438);    -- ヸ → ｲﾞ
        elsif c = 12537 then
            seq := chr(65396) || chr(65438);    -- ヹ → ｴﾞ
        else
            k := strpos(small_full, chr(c));
            if k > 0 then
                c := ascii(substr(large_full, k, 1));
            end if;
            h := hikarikit._half_kana(c);
            seq := coalesce(h, chr(c));
        end if;
        for j in 1 .. char_length(seq) loop
            x := substr(seq, j, 1);
            k := strpos(small_half, x);
            if k > 0 then
                x := substr(large_half, k, 1);
            end if;
            xc := ascii(x);
            if not hikarikit._zengin_allowed(xc, ext) then
                raise exception 'INVALID@%: [HK-TEXT-0001] 全銀フォーマットで使えない文字です: 位置 % 「%」', offset_ + idx, offset_ + idx, chr(c)
                    using errcode = 'UF002';
            end if;
            out_ := out_ || x;
        end loop;
    end loop;
    return out_;
end
$$;

-- 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナにする。
-- 全角英数・ひらがな・全角カナ → 半角、英小文字 → 大文字、小さい字 → 大きい字、長音・ハイフン類 → -、中黒 → .。
-- 使えない文字（漢字など）は INVALID@位置。ext が true なら \ / ｢ ｣ も通す
create or replace function hikarikit.text_zengin_to_zengin(input text, ext boolean default false) returns text
language sql immutable strict as $$
    select hikarikit._zengin_convert(input, coalesce(ext, false), 0)
$$;

-- 全銀カナにして、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す
create or replace function hikarikit.text_zengin_to_zengin_bytes(input text, ext boolean default false) returns bytea
language plpgsql immutable strict as $$
declare
    z text := hikarikit._zengin_convert(input, coalesce(ext, false), 0);
    b bytea := ''::bytea;
    c int;
begin
    for i in 1 .. char_length(z) loop
        c := ascii(substr(z, i, 1));
        b := b || set_byte('\x00'::bytea, 0, case when c < 128 then c else c - 65377 + 161 end);
    end loop;
    return b;
end
$$;

-- 口座名義の略語（法人・営業所・事業）を、漢字の名称から探す。無ければ null
create or replace function hikarikit.text_zengin_abbreviation(name text) returns text
language sql stable strict as $$
    select kana from hikarikit.zengin_abbreviation where zengin_abbreviation.name = text_zengin_abbreviation.name
$$;

-- cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす（内部）
create or replace function hikarikit._zengin_append(input text, from_ int, to_ int, after_abbrev boolean,
                                                   before_abbrev boolean, ext boolean) returns text
language plpgsql stable as $$
declare
    f int := from_;
    t int := to_;
    ch text;
begin
    if after_abbrev then
        while f < t loop
            ch := substr(input, f + 1, 1);
            exit when ch not in (' ', E'　');
            f := f + 1;
        end loop;
    end if;
    if before_abbrev then
        while t > f loop
            ch := substr(input, t, 1);
            exit when ch not in (' ', E'　');
            t := t - 1;
        end loop;
    end if;
    return hikarikit._zengin_convert(substr(input, f + 1, t - f), ext, f);
end
$$;

-- 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
--   株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
--   ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
-- 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
-- 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら INVALID@位置。漢字の名称が残っていても INVALID@位置。
create or replace function hikarikit.text_zengin_account_name(input text, ext boolean default false) returns text
language plpgsql stable strict as $$
declare
    e boolean := coalesce(ext, false);
    start_ int := 0;
    end_ int := char_length(input);
    out_ text := '';
    used text := '';
    buf int;
    after_ boolean := false;
    i int;
    hit record;
    len int;
begin
    while start_ < end_ and substr(input, start_ + 1, 1) in (' ', E'　') loop
        start_ := start_ + 1;
    end loop;
    while end_ > start_ and substr(input, end_, 1) in (' ', E'　') loop
        end_ := end_ - 1;
    end loop;
    buf := start_;
    i := start_;
    while i < end_ loop
        select a.category, a.name, a.kana into hit
          from hikarikit.zengin_abbreviation a
         where i + char_length(a.name) <= end_
           and substr(input, i + 1, char_length(a.name)) = a.name
         order by char_length(a.name) desc, a.ord
         limit 1;
        if not found then
            i := i + 1;
            continue;
        end if;
        if strpos(used, hit.category) > 0 then
            raise exception 'INVALID@%: [HK-TEXT-0002] 同じ種類の略語が 2 回あります: 位置 % 「%」', i, i, hit.name using errcode = 'UF002';
        end if;
        used := used || hit.category;
        out_ := out_ || hikarikit._zengin_append(input, buf, i, after_, true, e);
        len := char_length(hit.name);
        if hit.category = 'B' then
            out_ := out_ || hit.kana;
        elsif i = start_ then
            out_ := out_ || hit.kana || ')';
        elsif i + len = end_ then
            out_ := out_ || '(' || hit.kana;
        else
            out_ := out_ || '(' || hit.kana || ')';
        end if;
        i := i + len;
        buf := i;
        after_ := true;
    end loop;
    out_ := out_ || hikarikit._zengin_append(input, buf, end_, after_, false, e);
    return out_;
end
$$;

-- ---- CP932 --------------------------------------------------------------------------

-- CP932（Windows の Shift_JIS）で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。
-- 〜（U+301C）や −（U+2212）のように、保存して読み戻すと別の文字に化けるものも「表せない」。
create or replace function hikarikit.text_cp932_find_non_cp932(input text) returns int
language plpgsql stable strict as $$
declare
    bm bytea;
    c int;
begin
    select bits into bm from hikarikit.cp932_bitmap where id = 1;
    if bm is null then
        raise exception 'INVALID: cp932_bitmap が空です（90_data.sql を流してください）' using errcode = 'UF002';
    end if;
    for i in 1 .. char_length(input) loop
        c := ascii(substr(input, i, 1));
        if c > 65535 or (get_byte(bm, c >> 3) & (1 << (c & 7))) = 0 then
            return i - 1;
        end if;
    end loop;
    return -1;
end
$$;

-- 全部 CP932 で表せるなら true
create or replace function hikarikit.text_cp932_is_cp932(input text) returns boolean
language sql stable strict as $$
    select hikarikit.text_cp932_find_non_cp932(input) < 0
$$;

-- 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
create or replace function hikarikit.text_cp932_to_cp932_safe(input text) returns text
language sql immutable strict as $$
    select translate(input,
        E'〜−‖¢£¬—',
        E'～－∥￠￡￢―')
$$;

-- ==== 40_number.sql ====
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

-- ==== 50_money.sql ====
-- JP Hikari Kit SQL 版: 金額モジュール（消費税・端数処理・漢数字）
-- 手本は Java 版 com.mileagetechno.hikarikit.money。すべて整数（bigint）で計算し、浮動小数点は使わない。
-- 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外・不正な引数は INVALID。
-- 端数処理 mode: 0=切り捨て（0 に近いほう） 1=四捨五入（0.5 は 0 から遠いほう） 2=切り上げ（0 から遠いほう） 3=銀行型（0.5 は偶数へ）

-- numerator / denominator を端数処理して整数にする（denominator は正）
create or replace function hikarikit.money_tax_round(numerator bigint, denominator bigint, mode int) returns bigint
language plpgsql immutable strict as $$
declare
    a bigint;
    q bigint;
    r bigint;
    up boolean;
    v bigint;
begin
    if mode is null or mode < 0 or mode > 3 then
        raise exception 'INVALID: [HK-COM-0001] 端数処理の番号が不正です: %', mode using errcode = 'UF002';
    end if;
    if denominator <= 0 then
        raise exception 'INVALID: [HK-MONEY-0003] 割る数は正にしてください: %', denominator using errcode = 'UF002';
    end if;
    if numerator = -9223372036854775808 then
        raise exception 'INVALID: [HK-COM-0005] 範囲外です' using errcode = 'UF002';
    end if;
    a := abs(numerator);
    q := a / denominator;
    r := a % denominator;
    up := case mode
        when 0 then false
        when 2 then r > 0
        when 1 then r >= denominator - r
        else r > denominator - r or (r = denominator - r and q % 2 = 1)
    end;
    v := case when up then q + 1 else q end;
    return case when numerator < 0 then -v else v end;
end
$$;

-- 端数処理の番号の検査。手本の実行役と同じく、金額・税率の検査より先に呼ぶ（番号が分かれる。止まる入力は変わらない: 最後の money_tax_round が同じ検査をする）
create or replace function hikarikit._money_check_mode(mode int) returns void
language plpgsql immutable as $$
begin
    if mode is null or mode < 0 or mode > 3 then
        raise exception 'INVALID: [HK-COM-0001] 端数処理の番号が不正です: %', mode using errcode = 'UF002';
    end if;
end
$$;

create or replace function hikarikit._money_check_amount(a bigint) returns void
language plpgsql immutable as $$
begin
    if a <= -1000000000000000 or a >= 1000000000000000 then
        raise exception 'INVALID: [HK-MONEY-0001] 金額が範囲外です（絶対値 1,000 兆円未満）: %', a using errcode = 'UF002';
    end if;
end
$$;

create or replace function hikarikit._money_check_rate(rate int) returns void
language plpgsql immutable as $$
begin
    if rate < 0 or rate > 100 then
        raise exception 'INVALID: [HK-MONEY-0002] 税率が範囲外です（0〜100）: %', rate using errcode = 'UF002';
    end if;
end
$$;

-- 税抜金額の消費税（外税）。税込は net ＋ 戻り値
create or replace function hikarikit.money_tax_tax_of_net(net bigint, rate int, mode int default 0) returns bigint
language plpgsql immutable strict as $$
begin
    perform hikarikit._money_check_mode(mode);
    perform hikarikit._money_check_amount(net);
    perform hikarikit._money_check_rate(rate);
    return hikarikit.money_tax_round(net * rate, 100, mode);
end
$$;

-- 税抜 → 税込
create or replace function hikarikit.money_tax_gross_of_net(net bigint, rate int, mode int default 0) returns bigint
language sql immutable strict as $$
    select net + hikarikit.money_tax_tax_of_net(net, rate, mode)
$$;

-- 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
create or replace function hikarikit.money_tax_tax_in_gross(gross bigint, rate int, mode int default 0) returns bigint
language plpgsql immutable strict as $$
begin
    perform hikarikit._money_check_mode(mode);
    perform hikarikit._money_check_amount(gross);
    perform hikarikit._money_check_rate(rate);
    return hikarikit.money_tax_round(gross * rate, 100 + rate, mode);
end
$$;

-- 税込 → 税抜
create or replace function hikarikit.money_tax_net_of_gross(gross bigint, rate int, mode int default 0) returns bigint
language sql immutable strict as $$
    select gross - hikarikit.money_tax_tax_in_gross(gross, rate, mode)
$$;

-- インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
-- lines: 明細（税率 %・金額）の配列。inclusive が true なら明細の金額は税込、false なら税抜。
-- 戻り値は税率の大きい順の合計（10% → 8% → …）
--   select * from hikarikit.money_tax_invoice(array[row(10, 1000), row(8, 500)]::hikarikit.money_line[], false, 0);
create or replace function hikarikit.money_tax_invoice(lines hikarikit.money_line[], inclusive boolean default false, mode int default 0)
returns table (rate int, net bigint, tax bigint, gross bigint)
language plpgsql immutable as $$
declare
    l hikarikit.money_line;
    t record;
    tx bigint;
begin
    if lines is not null then
        if array_length(lines, 1) > 0 then
            perform hikarikit._money_check_mode(mode);   -- 手本の実行役と同じく、明細の検査より先（明細が空なら、今までどおり検査しない）
        end if;
        foreach l in array lines loop
            perform hikarikit._money_check_amount(l.amount);
            perform hikarikit._money_check_rate(l.rate);
        end loop;
        for t in
            select x.rate as r, sum(x.amount)::bigint as total
              from unnest(lines) as x
             group by x.rate
             order by x.rate desc
        loop
            if inclusive then
                tx := hikarikit.money_tax_tax_in_gross(t.total, t.r, mode);
                rate := t.r; net := t.total - tx; tax := tx; gross := t.total;
            else
                tx := hikarikit.money_tax_tax_of_net(t.total, t.r, mode);
                rate := t.r; net := t.total; tax := tx; gross := t.total + tx;
            end if;
            return next;
        end loop;
    end if;
    return;
end
$$;

-- 数を漢数字・大字で書く内部（0 以上 1 京未満）
create or replace function hikarikit._kanji_build(n bigint, daiji boolean) returns text
language plpgsql immutable as $$
declare
    out_ text := '';
    group_units text[] := array['', '万', '億', '兆'];
    pow bigint[] := array[1, 10000, 100000000, 1000000000000];
    vals int[] := array[1000, 100, 10, 1];
    units text[] := array['千', '百', '十', ''];
    digits text := '〇一二三四五六七八九';
    dg text;
    g int;
    d int;
begin
    if n < 0 or n >= 10000000000000000 then
        raise exception 'INVALID: [HK-MONEY-0004] 範囲外です（0 以上 1 京未満）: %', n using errcode = 'UF002';
    end if;
    if n = 0 then
        return '零';
    end if;
    for gi in reverse 4 .. 1 loop
        g := (n / pow[gi] % 10000)::int;
        if g = 0 then
            continue;
        end if;
        for k in 1 .. 4 loop
            d := g / vals[k] % 10;
            if d = 0 then
                continue;
            end if;
            if not (d = 1 and k < 4 and not daiji) then
                dg := substr(digits, d + 1, 1);
                if daiji then
                    dg := case d when 1 then '壱' when 2 then '弐' when 3 then '参' else dg end;
                end if;
                out_ := out_ || dg;
            end if;
            out_ := out_ || case when daiji and k = 3 then '拾' else units[k] end;
        end loop;
        out_ := out_ || group_units[gi];
    end loop;
    return out_;
end
$$;

-- 漢数字（12345 → 一万二千三百四十五）。0 は「零」。0 以上 1 京未満
create or replace function hikarikit.money_kanji_numbers_to_kanji(n bigint) returns text
language sql immutable strict as $$ select hikarikit._kanji_build(n, false) $$;

-- 大字（12345 → 壱万弐千参百四拾五）。0 は「零」。0 以上 1 京未満
create or replace function hikarikit.money_kanji_numbers_to_daiji(n bigint) returns text
language sql immutable strict as $$ select hikarikit._kanji_build(n, true) $$;

-- 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上 1 京未満）
create or replace function hikarikit.money_kanji_numbers_receipt_amount(n bigint) returns text
language plpgsql immutable strict as $$
begin
    if n <= 0 or n >= 10000000000000000 then
        raise exception 'INVALID: [HK-MONEY-0005] 金額が範囲外です（1 以上 1 京未満）: %', n using errcode = 'UF002';
    end if;
    return '金' || hikarikit._kanji_build(n, true) || '円也';
end
$$;

-- 3 桁区切り（-1234567 → -1,234,567）
create or replace function hikarikit.money_kanji_numbers_with_commas(n bigint) returns text
language plpgsql immutable strict as $$
begin
    if n = -9223372036854775808 then
        raise exception 'INVALID: [HK-COM-0005] 範囲外です' using errcode = 'UF002';
    end if;
    return case when n < 0 then '-' else '' end
        || regexp_replace(abs(n)::text, '(\d)(?=(\d{3})+$)', '\1,', 'g');
end
$$;

-- ==== 70_nayose.sql ====
-- JP Hikari Kit SQL 版: 名寄せモジュール（ゆれをそろえる正規化）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose.Nayose。手順は docs/nayose.md。
-- 表（幅・互換 2,100・旧字体 378・法人格 43・カナ 49）は hikarikit.nayose_* （10_tables.sql が作り、92_nayose_data.sql が入れる）。
-- PostgreSQL の normalize() などは使わない（全言語で同じ結果にするため）。文字は Unicode の符号位置で扱うので 𠮷 も 1 文字。
--
-- flags: 1=WIDTH 2=COMPAT 4=KANJI 8=SPACE 16=CASE 32=HYPHEN 64=SYMBOL 128=KANA_LOOSE（STANDARD=63 LOOSE=255）
-- corp_mode: 0=そのまま 1=取り除く 2=統一表記。NULL を渡すと NULL（company_parts は 0 行）。

-- ---- 内部（文字の集まり・部品） ---------------------------------------------------

-- 取り除く空白（U+0009〜000D・0020・00A0・1680・2000〜200A・2028・2029・202F・205F・3000）
create or replace function hikarikit._nayose_spaces() returns text
language sql immutable as $$
    select chr(9) || chr(10) || chr(11) || chr(12) || chr(13) || ' ' || chr(160) || chr(5760)
        || chr(8192) || chr(8193) || chr(8194) || chr(8195) || chr(8196) || chr(8197) || chr(8198) || chr(8199)
        || chr(8200) || chr(8201) || chr(8202) || chr(8232) || chr(8233) || chr(8239) || chr(8287) || chr(12288)
$$;

-- SYMBOL で取り除く区切り記号
create or replace function hikarikit._nayose_symbols() returns text
language sql immutable as $$
    select '・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》'::text
$$;

-- ハイフン・長音・ダッシュの類（- ‐ ‑ ‒ – — ― − － ー ｰ ─ ━ ﹘ ﹣）
create or replace function hikarikit._nayose_hyphens() returns text
language sql immutable as $$
    select '-‐‑‒–—―−－ーｰ─━﹘﹣'::text
$$;

create or replace function hikarikit._nayose_cps(s text) returns int[]
language sql immutable as $$
    select coalesce(array(select ascii(ch) from unnest(string_to_array(s, null)) with ordinality as t(ch, o) order by o), '{}'::int[])
$$;

create or replace function hikarikit._nayose_text(a int[]) returns text
language sql immutable as $$
    select coalesce(string_agg(chr(x), '' order by o), '') from unnest(a) with ordinality as t(x, o)
$$;

create or replace function hikarikit._nayose_is_kana(c int) returns boolean
language sql immutable as $$
    select (c between 12353 and 12438) or (c between 12445 and 12447) or (c between 12449 and 12538)
        or (c between 12540 and 12543) or (c between 12784 and 12799) or (c between 65382 and 65439)
$$;

create or replace function hikarikit._nayose_is_kanji(c int) returns boolean
language sql immutable as $$
    select (c between 13312 and 19903) or (c between 19968 and 40959) or (c between 63744 and 64255)
        or (c between 131072 and 195103) or c = 12293
$$;

create or replace function hikarikit._nayose_check_flags(flags int) returns void
language plpgsql immutable as $$
begin
    if flags < 0 or flags > 255 then
        raise exception 'INVALID: [HK-NAYOSE-0001] flags は 0〜255' using errcode = 'UF002';
    end if;
end
$$;

-- ---- 段階ごとの変換（表を引く） ---------------------------------------------------------

-- COMPAT: 囲み文字・単位記号・互換漢字などの分解（1 文字を 0 文字以上に）
create or replace function hikarikit._nayose_compat(s text) returns text
language plpgsql stable as $$
begin
    if s !~ '[ -\U0010ffff]' then
        return s;
    end if;
    return coalesce((select string_agg(coalesce(m.to_text, t.ch), '' order by t.o)
                       from unnest(string_to_array(s, null)) with ordinality as t(ch, o)
                       left join hikarikit.nayose_compat m
                              on m.cp = ascii(t.ch) and m.class not in ('wide', 'narrow', 'compose')), '');
end
$$;

-- WIDTH: 全角の英数字・記号 → 半角、半角カナ・記号 → 全角。ﾞ ﾟ は直前の字と合成できれば 1 文字
create or replace function hikarikit._nayose_width(s text) returns text
language plpgsql stable as $$
declare
    ch   text;
    c    int;
    m    text;
    prev text;
    comp int;
    res  text := '';
begin
    if s !~ '[ -\U0010ffff]' then
        return s;
    end if;
    if strpos(s, chr(65438)) = 0 and strpos(s, chr(65439)) = 0 then
        return coalesce((select string_agg(coalesce(m2.to_text, t.ch), '' order by t.o)
                           from unnest(string_to_array(s, null)) with ordinality as t(ch, o)
                           left join hikarikit.nayose_compat m2
                                  on m2.cp = ascii(t.ch) and m2.class in ('wide', 'narrow')), '');
    end if;
    foreach ch in array string_to_array(s, null) loop
        c := ascii(ch);
        select to_text into m from hikarikit.nayose_compat where cp = c and class in ('wide', 'narrow');
        if m is null then
            res := res || ch;
            continue;
        end if;
        if c in (65438, 65439) and res <> '' then
            prev := right(res, 1);
            select cp into comp from hikarikit.nayose_compat
             where class = 'compose' and to_text = prev || chr(case when c = 65438 then 12441 else 12442 end);
            if found then
                res := left(res, -1) || chr(comp);
                continue;
            end if;
        end if;
        res := res || m;
    end loop;
    return res;
end
$$;

-- KANJI: 旧字体・異体字 → 標準の字（1 回だけ）
create or replace function hikarikit._nayose_kanji(s text) returns text
language plpgsql stable as $$
begin
    if s !~ '[ -\U0010ffff]' then
        return s;
    end if;
    return coalesce((select string_agg(coalesce(chr(k.new_cp), t.ch), '' order by t.o)
                       from unnest(string_to_array(s, null)) with ordinality as t(ch, o)
                       left join hikarikit.nayose_kanji k on k.old_cp = ascii(t.ch)), '');
end
$$;

-- HYPHEN: ハイフン類を 1 文字ごとに、直前（変換後）の字がかななら ー、そうでなければ -
create or replace function hikarikit._nayose_hyphen(s text) returns text
language plpgsql immutable as $$
declare
    ch   text;
    last int := 0;
    res  text := '';
    hy   text := hikarikit._nayose_hyphens();
begin
    if translate(s, hy, '') = s then
        return s;
    end if;
    foreach ch in array string_to_array(s, null) loop
        if strpos(hy, ch) > 0 then
            if last > 0 and hikarikit._nayose_is_kana(last) then
                ch := chr(12540);
            else
                ch := '-';
            end if;
        end if;
        last := ascii(ch);
        res := res || ch;
    end loop;
    return res;
end
$$;

-- KANA_LOOSE: first → small → voice の順に置き換え、長音と単独の濁点・半濁点を取り除く（ひらがなはひらがなのまま）
create or replace function hikarikit._nayose_loose(s text) returns text
language plpgsql stable as $$
begin
    if s !~ '[ぁ-\U0010ffff]' then
        return s;
    end if;
    return coalesce((
        select string_agg(chr(r.c), '' order by t.o)
          from unnest(string_to_array(s, null)) with ordinality as t(ch, o)
         cross join lateral (select ascii(t.ch) as c0) a
         cross join lateral (select (a.c0 between 12353 and 12438 or a.c0 in (12445, 12446)) as hira) b
         cross join lateral (select case when b.hira then a.c0 + 96 else a.c0 end as c1) c
         cross join lateral (select coalesce((select to_cp from hikarikit.nayose_kana where step = 'first' and from_cp = c.c1), c.c1) as c2) d
         cross join lateral (select coalesce((select to_cp from hikarikit.nayose_kana where step = 'small' and from_cp = d.c2), d.c2) as c3) e
         cross join lateral (select coalesce((select to_cp from hikarikit.nayose_kana where step = 'voice' and from_cp = e.c3), e.c3) as c4) f
         cross join lateral (select case when b.hira then f.c4 - 96 else f.c4 end as c) r
         where not (a.c0 = 12540 or a.c0 between 12441 and 12444)), '');
end
$$;

-- 全部の段階（flags は 0〜255 であること）。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE
create or replace function hikarikit._nayose_normalize(s text, flags int) returns text
language plpgsql stable as $$
begin
    if flags & 2 <> 0 then s := hikarikit._nayose_compat(s); end if;
    if flags & 1 <> 0 then s := hikarikit._nayose_width(s); end if;
    if flags & 4 <> 0 then s := hikarikit._nayose_kanji(s); end if;
    if flags & 32 <> 0 then s := hikarikit._nayose_hyphen(s); end if;
    if flags & 128 <> 0 then s := hikarikit._nayose_loose(s); end if;
    if flags & 64 <> 0 then s := translate(s, hikarikit._nayose_symbols(), ''); end if;
    if flags & 8 <> 0 then s := translate(s, hikarikit._nayose_spaces(), ''); end if;
    if flags & 16 <> 0 then
        s := translate(s, 'abcdefghijklmnopqrstuvwxyzａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ',
                          'ABCDEFGHIJKLMNOPQRSTUVWXYZＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺ');
    end if;
    return s;
end
$$;

-- ---- 公開の関数 --------------------------------------------------------------------

-- 汎用のそろえ
create or replace function hikarikit.nayose_nayose_normalize_text(input text, flags int) returns text
language plpgsql stable strict as $$
begin
    perform hikarikit._nayose_check_flags(flags);
    return hikarikit._nayose_normalize(input, flags);
end
$$;

-- 旧字体・異体字を標準の字に置き換えるだけ
create or replace function hikarikit.nayose_nayose_standard_kanji(input text) returns text
language sql stable strict as $$
    select hikarikit._nayose_kanji(input)
$$;

-- 法人格の種類（0=なし）・位置（0=なし 1=前 2=後）・本体。本体は COMPAT・WIDTH・KANJI をかけ前後の空白を取り除いた形
create or replace function hikarikit.nayose_nayose_company_parts(input text)
returns table (corp_type int, corp_position int, body text)
language plpgsql stable strict as $$
declare
    d   text;
    v   record;
    sp  text := hikarikit._nayose_spaces();
begin
    d := btrim(hikarikit._nayose_normalize(input, 7), sp);
    select x.id, x.len into v
      from (select cv.id, char_length(cv.norm) as len from hikarikit.nayose_corp_variant cv
             where cv.pos in ('A', 'F') and starts_with(d, cv.norm)) x
     order by x.len desc, x.id limit 1;
    if found then
        return query select v.id, 1, btrim(substr(d, v.len + 1), sp);
        return;
    end if;
    select x.id, x.len into v
      from (select cv.id, char_length(cv.norm) as len from hikarikit.nayose_corp_variant cv
             where cv.pos in ('A', 'B') and right(d, char_length(cv.norm)) = cv.norm) x
     order by x.len desc, x.id limit 1;
    if found then
        return query select v.id, 2, btrim(left(d, char_length(d) - v.len), sp);
        return;
    end if;
    return query select 0, 0, d;
end
$$;

-- 同じものを「種類|位置|本体」の文字列で（正解表・実行役の取り決めの形）
create or replace function hikarikit.nayose_nayose_company_parts_text(input text) returns text
language sql stable strict as $$
    select p.corp_type || '|' || p.corp_position || '|' || p.body from hikarikit.nayose_nayose_company_parts(input) p
$$;

-- 会社・法人名。corp_mode 1・2 は法人格を見つけるため先に COMPAT・WIDTH・KANJI をかける
create or replace function hikarikit.nayose_nayose_normalize_company(input text, flags int, corp_mode int) returns text
language plpgsql stable strict as $$
declare
    p      record;
    body   text;
    formal text;
begin
    perform hikarikit._nayose_check_flags(flags);
    if corp_mode < 0 or corp_mode > 2 then
        raise exception 'INVALID: [HK-COM-0001] corp_mode は 0〜2' using errcode = 'UF002';
    end if;
    if corp_mode = 0 then
        return hikarikit._nayose_normalize(input, flags);
    end if;
    select * into p from hikarikit.nayose_nayose_company_parts(input);
    body := p.body;
    if corp_mode = 2 and p.corp_type <> 0 then
        select c.formal into formal from hikarikit.nayose_corp c where c.id = p.corp_type;
        if p.corp_position = 1 then body := formal || body; else body := body || formal; end if;
    end if;
    return hikarikit._nayose_normalize(body, flags);
end
$$;

-- 個人の氏名。前後の空白を取り除いてから normalize_text
create or replace function hikarikit.nayose_nayose_normalize_person(input text, flags int) returns text
language plpgsql stable strict as $$
begin
    perform hikarikit._nayose_check_flags(flags);
    return hikarikit._nayose_normalize(btrim(input, hikarikit._nayose_spaces()), flags);
end
$$;

-- 読みのカナ。ひらがな → カタカナを行い、WIDTH を必ず付ける
create or replace function hikarikit.nayose_nayose_normalize_kana(input text, flags int) returns text
language plpgsql stable strict as $$
begin
    perform hikarikit._nayose_check_flags(flags);
    return hikarikit._nayose_normalize(translate(input, 'ぁあぃいぅうぇえぉおかがきぎくぐけげこごさざしじすずせぜそぞただちぢっつづてでとどなにぬねのはばぱひびぴふぶぷへべぺほぼぽまみむめもゃやゅゆょよらりるれろゎわゐゑをんゔゕゖゝゞ', 'ァアィイゥウェエォオカガキギクグケゲコゴサザシジスズセゼソゾタダチヂッツヅテデトドナニヌネノハバパヒビピフブプヘベペホボポマミムメモャヤュユョヨラリルレロヮワヰヱヲンヴヵヶヽヾ'), flags | 1);
end
$$;

-- ---- 住所 ----------------------------------------------------------------------------

create or replace function hikarikit._nayose_has(t int[], i int, lit text) returns boolean
language sql immutable as $$
    select i >= 1 and t[i : i + char_length(lit) - 1] = hikarikit._nayose_cps(lit)
$$;

-- 漢数字の並び（t の from〜to-1、1 始まり）→ 数の文字列。位取り（十百千）が無ければ 1 字ずつ。決められなければ NULL
create or replace function hikarikit._nayose_kanji_number(t int[], from_i int, to_i int) returns text
language plpgsql immutable as $$
declare
    digits text := '〇一二三四五六七八九';
    i     int;
    c     int;
    u     int;
    pos   boolean := false;
    res   text := '';
    total int := 0;
    cur   int := -1;
    last  int := 10000;
begin
    for i in from_i .. to_i - 1 loop
        if t[i] in (ascii('十'), ascii('百'), ascii('千')) then pos := true; end if;
    end loop;
    if not pos then
        for i in from_i .. to_i - 1 loop
            res := res || (strpos(digits, chr(t[i])) - 1);
        end loop;
        return res;
    end if;
    for i in from_i .. to_i - 1 loop
        c := t[i];
        u := case c when ascii('十') then 10 when ascii('百') then 100 when ascii('千') then 1000 else 0 end;
        if u = 0 then
            if cur <> -1 then return null; end if;
            cur := strpos(digits, chr(c)) - 1;
        else
            if u >= last then return null; end if;
            total := total + (case when cur = -1 then 1 else cur end) * u;
            cur := -1;
            last := u;
        end if;
    end loop;
    if cur <> -1 then total := total + cur; end if;
    return total::text;
end
$$;

create or replace function hikarikit._nayose_address_rules(s text) returns text
language plpgsql immutable as $$
declare
    t      int[] := hikarikit._nayose_cps(s);
    n      int := coalesce(array_length(t, 1), 0);
    o      int[] := '{}';
    i      int;
    j      int;
    k      int;
    nn     int;
    c      int;
    conv   text;
    unit   text;
    afterno boolean;
    prevk  boolean;
    nextk  boolean;
    knum   text := '〇一二三四五六七八九十百千';
    c_no1  int := ascii('の');
    c_no2  int := ascii('ノ');
    c_no3  int := ascii('之');
begin
    -- 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
    i := 1;
    while i <= n loop
        if t[i] < 65536 and strpos(knum, chr(t[i])) > 0 then
            j := i;
            while j <= n and t[j] < 65536 and strpos(knum, chr(t[j])) > 0 loop
                j := j + 1;
            end loop;
            conv := null;
            nn := coalesce(array_length(o, 1), 0);
            afterno := nn >= 2 and o[nn] in (c_no1, c_no2, c_no3)
                and (o[nn - 1] = ascii('番')
                     or (nn >= 3 and o[nn - 2] = ascii('丁') and o[nn - 1] = ascii('目'))
                     or (nn >= 3 and o[nn - 2] = ascii('番') and o[nn - 1] = ascii('地')));
            if coalesce(afterno, false) then
                conv := hikarikit._nayose_kanji_number(t, i, j);
            elsif hikarikit._nayose_has(t, j, '丁目') or hikarikit._nayose_has(t, j, '番地')
               or hikarikit._nayose_has(t, j, '号') or hikarikit._nayose_has(t, j, '階') then
                conv := hikarikit._nayose_kanji_number(t, i, j);
            elsif hikarikit._nayose_has(t, j, '番') and not (j - i = 1 and t[i] = ascii('十')) then
                if j + 1 <= n and ((t[j + 1] between 48 and 57)
                                   or (t[j + 1] < 65536 and strpos(knum, chr(t[j + 1])) > 0)) then
                    conv := hikarikit._nayose_kanji_number(t, i, j);
                end if;
            end if;
            if conv is not null then
                o := o || hikarikit._nayose_cps(conv);
            else
                o := o || t[i : j - 1];
            end if;
            i := j;
        else
            o := o || t[i];
            i := i + 1;
        end if;
    end loop;
    t := o;
    n := coalesce(array_length(t, 1), 0);
    -- 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
    o := '{}';
    i := 1;
    while i <= n loop
        c := t[i];
        if i > 1 and t[i - 1] between 48 and 57 then
            unit := null;
            if hikarikit._nayose_has(t, i, '丁目') then unit := '丁目';
            elsif hikarikit._nayose_has(t, i, '番地') then unit := '番地';
            elsif hikarikit._nayose_has(t, i, '番') then unit := '番';
            end if;
            if unit is not null then
                k := i + char_length(unit);
                if k <= n and t[k] between 48 and 57 then
                    o := o || 45;
                    i := k;
                    continue;
                end if;
                if k + 1 <= n and t[k] in (c_no1, c_no2, c_no3) and t[k + 1] between 48 and 57 then
                    o := o || 45;
                    i := k + 1;
                    continue;
                end if;
            end if;
            if c in (c_no1, c_no2, c_no3) and i + 1 <= n and t[i + 1] between 48 and 57 then
                o := o || 45;
                i := i + 1;
                continue;
            end if;
            if c = ascii('号') then
                if i = n then
                    i := i + 1;
                    continue;
                elsif t[i + 1] <> ascii('室') then
                    -- 直前が「-数字」か
                    nn := coalesce(array_length(o, 1), 0);
                    k := nn;
                    while k > 0 and o[k] between 48 and 57 loop k := k - 1; end loop;
                    if k > 0 and o[k] = 45 then
                        i := i + 1;
                        continue;
                    end if;
                end if;
            end if;
        end if;
        o := o || c;
        i := i + 1;
    end loop;
    t := o;
    n := coalesce(array_length(t, 1), 0);
    -- 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
    o := '{}';
    for i in 1 .. n loop
        c := t[i];
        prevk := i > 1 and hikarikit._nayose_is_kanji(t[i - 1]);
        nextk := i < n and hikarikit._nayose_is_kanji(t[i + 1]);
        if c in (ascii('ヶ'), ascii('ゖ')) then
            o := o || ascii('ケ');
        elsif c = ascii('が') and prevk and nextk then
            o := o || ascii('ケ');
        elsif c in (c_no1, c_no2, c_no3) and prevk and nextk then
            o := o || c_no2;
        else
            o := o || c;
        end if;
    end loop;
    return hikarikit._nayose_text(o);
end
$$;

-- 住所。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、漢数字・丁目番地号・ヶ・ノ をそろえる
create or replace function hikarikit.nayose_nayose_normalize_address(input text, flags int) returns text
language plpgsql stable strict as $$
begin
    perform hikarikit._nayose_check_flags(flags);
    return hikarikit._nayose_address_rules(hikarikit._nayose_normalize(input, flags | 35));
end
$$;

-- ==== 90_data_number.sql ====
-- JP Hikari Kit SQL 版（番号モジュール）: 埋め込みデータ（市外局番の規則）
-- tools/sql/gen_postgres.py で生成。手で編集しない。
-- 元データ: data/phone_area_rules.tsv（総務省「電気通信番号指定状況」）

truncate hikarikit.phone_area_rule;
insert into hikarikit.phone_area_rule (prefix, area_length) values
  ('011', 3),
  ('0123', 4),
  ('0124', 4),
  ('0125', 4),
  ('01262', 4),
  ('01263', 4),
  ('01264', 4),
  ('01265', 4),
  ('01266', 4),
  ('01267', 5),
  ('0133', 4),
  ('0134', 4),
  ('0135', 4),
  ('0136', 4),
  ('01372', 5),
  ('01374', 5),
  ('01375', 4),
  ('01376', 4),
  ('01377', 5),
  ('01378', 4),
  ('0138', 4),
  ('01392', 5),
  ('01393', 4),
  ('01394', 4),
  ('01395', 4),
  ('01396', 4),
  ('01397', 5),
  ('01398', 5),
  ('0142', 4),
  ('0143', 4),
  ('0144', 4),
  ('01452', 4),
  ('01453', 4),
  ('01454', 4),
  ('01455', 4),
  ('01456', 5),
  ('01457', 5),
  ('01462', 4),
  ('01463', 4),
  ('01464', 4),
  ('01465', 4),
  ('01466', 5),
  ('0152', 4),
  ('0153', 4),
  ('01541', 3),
  ('01542', 4),
  ('01543', 4),
  ('01544', 4),
  ('01545', 4),
  ('01546', 4),
  ('01547', 5),
  ('01548', 3),
  ('01549', 4),
  ('01551', 3),
  ('01552', 4),
  ('01553', 4),
  ('01554', 4),
  ('01555', 4),
  ('01556', 4),
  ('01557', 3),
  ('01558', 5),
  ('01559', 4),
  ('01562', 4),
  ('01563', 4),
  ('01564', 5),
  ('01566', 4),
  ('01567', 4),
  ('0157', 4),
  ('01582', 4),
  ('01583', 4),
  ('01584', 4),
  ('01585', 4),
  ('01586', 5),
  ('01587', 5),
  ('01588', 4),
  ('01589', 4),
  ('0162', 4),
  ('01632', 5),
  ('01634', 5),
  ('01635', 5),
  ('01636', 4),
  ('01637', 4),
  ('01638', 4),
  ('01639', 4),
  ('01642', 4),
  ('01643', 4),
  ('01644', 4),
  ('01645', 4),
  ('01646', 4),
  ('01647', 4),
  ('01648', 5),
  ('01652', 4),
  ('01653', 4),
  ('01654', 5),
  ('01655', 5),
  ('01656', 5),
  ('01658', 5),
  ('0166', 4),
  ('0167', 4),
  ('0172', 4),
  ('0173', 4),
  ('0174', 4),
  ('0175', 4),
  ('0176', 4),
  ('0177', 3),
  ('0178', 4),
  ('0179', 4),
  ('0182', 4),
  ('0183', 4),
  ('0184', 4),
  ('0185', 4),
  ('0186', 4),
  ('0187', 4),
  ('0188', 3),
  ('0191', 4),
  ('0192', 4),
  ('0193', 4),
  ('0194', 4),
  ('0195', 4),
  ('0196', 3),
  ('0197', 4),
  ('0198', 4),
  ('0199', 3),
  ('0220', 4),
  ('0222', 3),
  ('02230', 3),
  ('02232', 4),
  ('02233', 4),
  ('02234', 3),
  ('02235', 3),
  ('02236', 3),
  ('02237', 3),
  ('02238', 3),
  ('02239', 3),
  ('0224', 4),
  ('0225', 4),
  ('0226', 4),
  ('0227', 3),
  ('0228', 4),
  ('0229', 4),
  ('0233', 4),
  ('0234', 4),
  ('0235', 4),
  ('0236', 3),
  ('0237', 4),
  ('0238', 4),
  ('0240', 4),
  ('0241', 4),
  ('0242', 4),
  ('0243', 4),
  ('0244', 4),
  ('0245', 3),
  ('0246', 4),
  ('0247', 4),
  ('0248', 4),
  ('0249', 3),
  ('0250', 4),
  ('0252', 3),
  ('0253', 3),
  ('0254', 4),
  ('02550', 3),
  ('02551', 3),
  ('02552', 3),
  ('02553', 3),
  ('02554', 3),
  ('02555', 3),
  ('02556', 3),
  ('02557', 4),
  ('02558', 4),
  ('02559', 3),
  ('02560', 3),
  ('02562', 4),
  ('02563', 4),
  ('02564', 4),
  ('02565', 4),
  ('02566', 4),
  ('02567', 4),
  ('02568', 4),
  ('02569', 4),
  ('02570', 3),
  ('02571', 3),
  ('02572', 4),
  ('02573', 4),
  ('02574', 4),
  ('02575', 3),
  ('02576', 3),
  ('02577', 3),
  ('02578', 3),
  ('02579', 3),
  ('02580', 3),
  ('02582', 4),
  ('02583', 4),
  ('02584', 4),
  ('02585', 4),
  ('02586', 4),
  ('02587', 4),
  ('02588', 4),
  ('02589', 4),
  ('0259', 4),
  ('0260', 4);
insert into hikarikit.phone_area_rule (prefix, area_length) values
  ('0261', 4),
  ('0262', 3),
  ('0263', 4),
  ('02640', 3),
  ('02642', 4),
  ('02643', 4),
  ('02644', 4),
  ('02645', 4),
  ('02646', 3),
  ('02647', 3),
  ('02648', 3),
  ('02649', 3),
  ('0265', 4),
  ('0266', 4),
  ('0267', 4),
  ('0268', 4),
  ('0269', 4),
  ('0270', 4),
  ('0272', 3),
  ('0273', 3),
  ('0274', 4),
  ('0276', 4),
  ('0277', 4),
  ('02780', 3),
  ('02782', 4),
  ('02783', 4),
  ('02784', 4),
  ('02785', 4),
  ('02786', 4),
  ('02787', 4),
  ('02788', 3),
  ('02789', 3),
  ('0279', 4),
  ('0280', 4),
  ('0282', 4),
  ('02830', 3),
  ('02832', 4),
  ('02833', 3),
  ('02834', 3),
  ('02835', 4),
  ('02836', 4),
  ('02837', 4),
  ('02838', 4),
  ('02839', 4),
  ('0284', 4),
  ('0285', 4),
  ('0286', 3),
  ('0287', 4),
  ('0288', 4),
  ('02890', 3),
  ('02892', 3),
  ('02893', 3),
  ('02894', 3),
  ('02895', 3),
  ('02896', 4),
  ('02897', 4),
  ('02898', 4),
  ('02899', 4),
  ('0291', 4),
  ('0292', 3),
  ('02930', 3),
  ('02932', 4),
  ('02933', 4),
  ('02934', 4),
  ('02935', 3),
  ('02936', 3),
  ('02937', 3),
  ('02938', 3),
  ('02939', 3),
  ('0294', 4),
  ('0295', 4),
  ('0296', 4),
  ('0297', 4),
  ('0298', 3),
  ('0299', 4),
  ('03', 2),
  ('0420', 2),
  ('04220', 3),
  ('04222', 4),
  ('04223', 4),
  ('04224', 4),
  ('04225', 4),
  ('04226', 4),
  ('04227', 4),
  ('04228', 4),
  ('04229', 4),
  ('0423', 3),
  ('0424', 3),
  ('0425', 3),
  ('0426', 3),
  ('0427', 3),
  ('04280', 3),
  ('04281', 3),
  ('04282', 4),
  ('04283', 4),
  ('04284', 3),
  ('04285', 3),
  ('04286', 3),
  ('04287', 4),
  ('04288', 4),
  ('04289', 4),
  ('04290', 2),
  ('04291', 3),
  ('04292', 2),
  ('04293', 2),
  ('04294', 2),
  ('04295', 2),
  ('04296', 2),
  ('04297', 3),
  ('04298', 3),
  ('04299', 2),
  ('0432', 3),
  ('0433', 3),
  ('0434', 3),
  ('0436', 4),
  ('0438', 4),
  ('0439', 4),
  ('044', 3),
  ('045', 3),
  ('0460', 4),
  ('0462', 3),
  ('0463', 4),
  ('0464', 3),
  ('0465', 4),
  ('0466', 4),
  ('0467', 4),
  ('0468', 3),
  ('04700', 2),
  ('04702', 4),
  ('04703', 4),
  ('04704', 4),
  ('04705', 4),
  ('04706', 4),
  ('04707', 4),
  ('04708', 4),
  ('04709', 2),
  ('0471', 2),
  ('0473', 3),
  ('0474', 3),
  ('0475', 4),
  ('0476', 4),
  ('0477', 3),
  ('0478', 4),
  ('0479', 4),
  ('0480', 4),
  ('0482', 3),
  ('0484', 3),
  ('0485', 3),
  ('0486', 3),
  ('0487', 3),
  ('0488', 3),
  ('0489', 3),
  ('0492', 3),
  ('0493', 4),
  ('0494', 4),
  ('0495', 4),
  ('0499', 5),
  ('052', 3),
  ('0531', 4),
  ('0532', 4),
  ('0533', 4),
  ('0534', 3),
  ('0535', 3),
  ('0536', 4),
  ('0537', 4),
  ('0538', 4),
  ('05392', 3),
  ('05393', 3),
  ('05394', 3),
  ('05395', 3),
  ('053960', 4),
  ('053961', 4),
  ('053962', 4),
  ('053963', 4),
  ('053964', 3),
  ('053965', 3),
  ('053966', 3),
  ('053967', 3),
  ('053968', 3),
  ('053969', 3),
  ('053970', 3),
  ('053971', 3),
  ('053972', 3),
  ('053973', 3),
  ('053974', 4),
  ('053975', 3),
  ('053976', 3),
  ('053977', 4),
  ('053978', 3),
  ('053979', 3),
  ('05398', 3),
  ('05399', 4),
  ('0542', 3),
  ('0543', 3),
  ('0544', 4),
  ('0545', 4),
  ('0546', 3),
  ('0547', 4),
  ('0548', 4),
  ('0549', 3);
insert into hikarikit.phone_area_rule (prefix, area_length) values
  ('0550', 4),
  ('0551', 4),
  ('0552', 3),
  ('0553', 4),
  ('0554', 4),
  ('0555', 4),
  ('0556', 4),
  ('0557', 4),
  ('0558', 4),
  ('0559', 3),
  ('056', 4),
  ('0572', 4),
  ('0573', 4),
  ('0574', 4),
  ('0575', 4),
  ('05762', 4),
  ('05763', 4),
  ('05764', 4),
  ('05765', 4),
  ('05766', 4),
  ('05767', 4),
  ('05768', 4),
  ('05769', 5),
  ('0577', 4),
  ('0578', 4),
  ('0581', 4),
  ('0582', 3),
  ('0583', 3),
  ('0584', 4),
  ('0585', 4),
  ('0586', 4),
  ('0587', 4),
  ('0592', 3),
  ('0593', 3),
  ('0594', 4),
  ('0595', 4),
  ('0596', 4),
  ('05972', 4),
  ('05973', 4),
  ('05974', 4),
  ('05977', 4),
  ('05978', 4),
  ('059790', 4),
  ('059792', 5),
  ('059793', 5),
  ('059794', 5),
  ('059795', 5),
  ('059796', 5),
  ('059797', 4),
  ('059798', 4),
  ('059799', 5),
  ('0598', 4),
  ('05992', 4),
  ('05993', 4),
  ('05994', 4),
  ('05995', 4),
  ('05996', 4),
  ('05997', 4),
  ('05998', 4),
  ('05999', 3),
  ('06', 2),
  ('0721', 4),
  ('0722', 3),
  ('0723', 3),
  ('0724', 3),
  ('0725', 4),
  ('0726', 3),
  ('0727', 3),
  ('0728', 3),
  ('0729', 3),
  ('0734', 3),
  ('0735', 4),
  ('0736', 4),
  ('0737', 4),
  ('0738', 4),
  ('0739', 4),
  ('0740', 4),
  ('0742', 4),
  ('0743', 4),
  ('0744', 4),
  ('0745', 4),
  ('07463', 4),
  ('07464', 4),
  ('07465', 4),
  ('07466', 4),
  ('07468', 5),
  ('0747', 4),
  ('0748', 4),
  ('0749', 4),
  ('075', 3),
  ('0761', 4),
  ('0762', 3),
  ('0763', 4),
  ('0764', 3),
  ('0765', 4),
  ('0766', 4),
  ('0767', 4),
  ('0768', 4),
  ('0770', 4),
  ('0771', 4),
  ('0772', 4),
  ('0773', 4),
  ('0774', 4),
  ('0775', 3),
  ('0776', 4),
  ('0778', 4),
  ('0779', 4),
  ('078', 3),
  ('0790', 4),
  ('0791', 4),
  ('0792', 3),
  ('0793', 3),
  ('07940', 3),
  ('07942', 3),
  ('07943', 3),
  ('07944', 3),
  ('07945', 3),
  ('07946', 4),
  ('07947', 4),
  ('07948', 4),
  ('07949', 3),
  ('07950', 3),
  ('07952', 4),
  ('07953', 4),
  ('07954', 4),
  ('07955', 3),
  ('07956', 3),
  ('07957', 4),
  ('07958', 4),
  ('07959', 3),
  ('07960', 3),
  ('07962', 4),
  ('07963', 4),
  ('07964', 4),
  ('07965', 4),
  ('07966', 3),
  ('07967', 3),
  ('07968', 4),
  ('07969', 4),
  ('0797', 4),
  ('0798', 4),
  ('0799', 4),
  ('0820', 4),
  ('0822', 3),
  ('0823', 4),
  ('08240', 3),
  ('08242', 3),
  ('08243', 3),
  ('08244', 4),
  ('08245', 4),
  ('08246', 4),
  ('08247', 4),
  ('08248', 4),
  ('08249', 3),
  ('0825', 3),
  ('0826', 4),
  ('0827', 4),
  ('0828', 3),
  ('08290', 3),
  ('082920', 4),
  ('082921', 3),
  ('082922', 3),
  ('082923', 3),
  ('082924', 3),
  ('082925', 3),
  ('082926', 3),
  ('082927', 3),
  ('082928', 3),
  ('082929', 3),
  ('08293', 4),
  ('082940', 4),
  ('082941', 3),
  ('082942', 3),
  ('082943', 3),
  ('082944', 4),
  ('082945', 4),
  ('082946', 4),
  ('082947', 4),
  ('082948', 4),
  ('082949', 4),
  ('08295', 4),
  ('08296', 3),
  ('08297', 4),
  ('08298', 4),
  ('08299', 3),
  ('0832', 3),
  ('0833', 4),
  ('0834', 4),
  ('0835', 4),
  ('08360', 3),
  ('08362', 4),
  ('08363', 4),
  ('08364', 4),
  ('08365', 4),
  ('08366', 4),
  ('08367', 4),
  ('08368', 4),
  ('08369', 4),
  ('08372', 4),
  ('08373', 4);
insert into hikarikit.phone_area_rule (prefix, area_length) values
  ('08374', 4),
  ('08375', 4),
  ('083760', 4),
  ('083761', 4),
  ('083762', 4),
  ('083763', 4),
  ('083764', 4),
  ('083765', 4),
  ('083766', 3),
  ('083767', 3),
  ('083768', 3),
  ('083769', 4),
  ('08377', 3),
  ('08378', 3),
  ('08382', 4),
  ('08383', 4),
  ('08384', 4),
  ('08385', 4),
  ('08387', 5),
  ('08388', 5),
  ('08390', 3),
  ('08391', 3),
  ('08392', 3),
  ('08393', 3),
  ('08394', 3),
  ('08395', 3),
  ('083960', 3),
  ('083962', 5),
  ('083963', 3),
  ('083964', 5),
  ('083965', 5),
  ('083966', 3),
  ('083967', 5),
  ('083968', 5),
  ('083969', 5),
  ('08397', 3),
  ('08398', 3),
  ('08399', 3),
  ('0845', 4),
  ('0846', 4),
  ('08472', 4),
  ('08473', 4),
  ('08474', 4),
  ('08475', 4),
  ('08476', 4),
  ('08477', 5),
  ('08478', 4),
  ('08479', 4),
  ('0848', 4),
  ('0849', 3),
  ('0851', 5),
  ('0852', 4),
  ('0853', 4),
  ('0854', 4),
  ('0855', 4),
  ('0856', 4),
  ('0857', 4),
  ('0858', 4),
  ('0859', 4),
  ('0862', 3),
  ('08632', 4),
  ('08633', 4),
  ('08634', 4),
  ('08635', 4),
  ('086362', 3),
  ('086363', 3),
  ('086364', 3),
  ('086365', 3),
  ('086366', 4),
  ('086367', 3),
  ('086368', 3),
  ('086369', 3),
  ('08637', 4),
  ('08638', 4),
  ('0864', 3),
  ('08652', 3),
  ('08654', 4),
  ('086550', 4),
  ('086551', 4),
  ('086552', 3),
  ('086553', 3),
  ('086554', 4),
  ('086555', 4),
  ('086556', 4),
  ('086557', 4),
  ('086558', 4),
  ('086559', 4),
  ('08656', 4),
  ('08657', 4),
  ('08660', 3),
  ('08662', 4),
  ('08663', 4),
  ('08664', 4),
  ('08665', 4),
  ('08666', 4),
  ('08667', 4),
  ('08668', 4),
  ('086690', 4),
  ('086691', 3),
  ('086692', 4),
  ('086693', 4),
  ('086694', 4),
  ('086695', 4),
  ('086696', 4),
  ('086697', 3),
  ('086698', 3),
  ('086699', 4),
  ('086720', 4),
  ('086721', 4),
  ('086722', 3),
  ('086723', 3),
  ('086724', 3),
  ('086725', 4),
  ('086726', 3),
  ('086727', 4),
  ('086728', 3),
  ('086729', 4),
  ('086730', 4),
  ('086731', 4),
  ('086732', 4),
  ('086733', 4),
  ('086734', 4),
  ('086735', 4),
  ('086736', 4),
  ('086737', 3),
  ('086738', 3),
  ('086739', 4),
  ('08674', 4),
  ('08675', 4),
  ('08676', 4),
  ('08677', 4),
  ('08678', 4),
  ('08679', 4),
  ('08680', 3),
  ('08682', 4),
  ('08683', 4),
  ('08684', 4),
  ('08685', 4),
  ('08686', 4),
  ('08687', 4),
  ('08688', 4),
  ('08689', 3),
  ('08690', 3),
  ('08692', 4),
  ('08693', 4),
  ('08694', 3),
  ('08695', 3),
  ('08696', 4),
  ('08697', 4),
  ('08698', 4),
  ('086992', 4),
  ('086993', 4),
  ('086994', 3),
  ('086995', 3),
  ('086996', 3),
  ('086997', 3),
  ('086998', 3),
  ('086999', 3),
  ('0875', 4),
  ('0877', 4),
  ('0878', 3),
  ('0879', 4),
  ('0880', 4),
  ('0883', 4),
  ('0884', 4),
  ('0885', 4),
  ('0886', 3),
  ('0887', 4),
  ('0888', 3),
  ('0889', 4),
  ('0892', 4),
  ('0893', 4),
  ('0894', 4),
  ('0895', 4),
  ('0896', 4),
  ('0897', 4),
  ('0898', 4),
  ('0899', 3),
  ('0920', 4),
  ('0922', 3),
  ('0923', 3),
  ('0924', 3),
  ('0925', 3),
  ('0926', 3),
  ('0927', 3),
  ('0928', 3),
  ('0929', 3),
  ('0930', 4),
  ('0932', 3),
  ('0933', 3),
  ('0934', 3),
  ('0935', 3),
  ('0936', 3),
  ('0937', 3),
  ('0938', 3),
  ('0939', 3),
  ('094', 4),
  ('0950', 4),
  ('0952', 4),
  ('0954', 4);
insert into hikarikit.phone_area_rule (prefix, area_length) values
  ('0955', 4),
  ('0956', 4),
  ('0957', 4),
  ('0958', 3),
  ('0959', 4),
  ('0962', 3),
  ('0963', 3),
  ('0964', 4),
  ('0965', 4),
  ('0966', 4),
  ('0967', 4),
  ('0968', 4),
  ('0969', 4),
  ('0972', 4),
  ('0973', 4),
  ('0974', 4),
  ('0975', 3),
  ('0977', 4),
  ('0978', 4),
  ('0979', 4),
  ('09802', 5),
  ('09803', 4),
  ('09804', 4),
  ('09805', 4),
  ('09806', 4),
  ('09807', 4),
  ('09808', 4),
  ('09809', 4),
  ('0982', 4),
  ('0983', 4),
  ('0984', 4),
  ('0985', 4),
  ('0986', 4),
  ('0987', 4),
  ('0988', 3),
  ('0989', 3),
  ('0991', 5),
  ('0992', 3),
  ('09932', 4),
  ('099330', 4),
  ('099331', 3),
  ('099332', 4),
  ('099333', 4),
  ('099334', 4),
  ('099335', 4),
  ('099336', 4),
  ('099337', 4),
  ('099338', 4),
  ('099339', 4),
  ('099340', 4),
  ('099341', 4),
  ('099342', 4),
  ('099343', 3),
  ('099344', 4),
  ('099345', 3),
  ('099346', 4),
  ('099347', 3),
  ('099348', 4),
  ('099349', 4),
  ('09935', 4),
  ('09936', 4),
  ('09937', 4),
  ('09938', 4),
  ('09940', 3),
  ('09942', 4),
  ('09943', 4),
  ('09944', 4),
  ('09945', 4),
  ('09946', 4),
  ('09947', 3),
  ('09948', 3),
  ('09949', 4),
  ('0995', 4),
  ('09962', 4),
  ('09963', 4),
  ('09964', 4),
  ('09965', 4),
  ('09966', 4),
  ('09967', 4),
  ('09968', 4),
  ('09969', 5),
  ('0997', 4),
  ('0998', 3);

-- ==== 91_data_text.sql ====
-- JP Hikari Kit SQL 版（文字モジュール）: 埋め込みデータ（CP932 の表・口座名義の略語）
-- tools/sql/gen_postgres.py で生成。手で編集しない。
-- 元データ: data/cp932_bmp.b64・Zengin の略語表

truncate hikarikit.cp932_bitmap;
insert into hikarikit.cp932_bitmap (id, bits) values (1, '\xffffffffffffffffffffffffffffffff0000000080015300000080000000800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000fefffb03fefffb030000000000000200ffffffffffffffff020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000213363000d08000000000000000000000000000000000000000000000000080040000208000000000000ff03ff0300000f000000000000001400000000008d0902e4a15f302000000400c30c0000cc0000002000008000000000000000000000040000000000000000000000000000000000000000000000000000000000000000000000000000000000ffff0f00000000000000000000000000000000000f9099393999999904080000000000000000000003000c30c0c800000080000060000000000000000500000000a4000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000efff3fa000000000feffffffffffffffffff0f78feffffffffffffffffff7f7800000000000000000000000000000000000000000000000000000000000000000000000000000602000000000000000000000000f0010000000000000000000008201001cc084008002682000000007800c00070020000001020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000008b6ff3434225469b2ce8e0e304000a40655f36db77794904d7ecf0e33a60c5180be6033400805137c8e0eb7e0082699848ad562d03e860801c6693ad3ac068c560aa56c67e3f4002cd83611420107521212012070030bc4024a66245a860300a170274850204849cfb7f1514347fe21165b6ef22751fff60703a4038c3366367d94db220b046c90f98bc504838863fa08823169849be3252ab22a4ebdd002cc7e7a1e1261b840a8feb279e5541c2bf891400488561634d080c7fd0aa3effcf051aff03a8417a407b454702800005eb3851dc0510349b0c7197030001666304a4d080510000c00a437190c83008000058d90e00f7805f4100b0001094180080624002d0090082560104500108101d1005c1841000254050100f418a4d09400da619ab4c91c021810985c4030272060080040b08001d140900c9495c9009009016650c202212843324030c9647040a2542280088d000490c4fa214aad330d8873e048e611fa47e864190c3bb2dad5718211e24482a3811044e400a1b16600d40880a0202952182601043020004441400800000040c00000070061ac1004a02000c001a4000041445402900f3bd780a2b05a9bba0bf7c407983fd121de9f65b69c5f6ef4a44152102ff63ed2b4033d0420200101300421bca5da000000203a7612c8048f28f8402000004580d1000b24800941801200450803700324d68ea49be684c18422e20a8c921b950b0801e007cff9a84e014c128e0010e8749ac0f13dbdd1abefb89e2a2b2512255ca32c63e8b92bf1d8f43036798322830c073110823a900c0653ae38f02044e2c25a63dbfa1003a3ed48cc9067c31e0002ad58b01df0e4be3228c831191f0947d28a7acc9fb4084445307905a4444c83f01004800d4f501775fec42c41d89836b2849094142d21d06fe594018223ae4b79f3b03f0eac086130282808900e400b2a110804bc40c09d34489af1f34485982450c0a42700440a0c81040315044044000018182400508012c64306a051aa6601405cf90566421000031189cf0cb20e1e2634c10b5018c53839ab2b881327a98840ae733020ccdd638d0b1e172981e8a84e2f4c359049a43c223454814d3920240364102bdff09ebf0e8c07dd2a542c24bd27fa4afd0a01aa1344782d80b53c41b6594d23ac81e00c840060e14335f611fb28800d0c02aa098a8c5a16b1650afb4858bc0040633f9041e6e0551a20004387607edb87306443219814016c88a7c0963842904aa241c9cca0e4e6127d009008346080cc1116081100d5408090e000acc1405000c300444a08b0084678852198a5e86188b592e6041108cbe9c61685c890098080000819a08180090c10740a1f405850d644e314d0e06480aff3216a82e2e850b00101884ca200e6c693200001658d69003a051681a00902411e1982643525dae1fa00f28aefbfa00570864409980c844c0059041b12484c4a4341a3a60009094c146823a000d1806c12200109950e01115574182001a042a024f00308913d86a44a28a22edc011054000100201088801312046040200f8080f008900a2000002221082101642004010c0526012f452002010853082001102420a43b580e17020da40200108003565fcc11904ab8602146287004400859046425c40850a073280330004c0b830ced0c030c080000805a50d900a400000020c280567444029642241e802000064467c84020020de1d864940080a00c08400012000841010cd42c7013a702ad568998f1d50be123ef5aed981c4ce122428082e73ac24344b0c021dd4022a008097001108c41144118617457ddd49495e404091874c25c4d8ba441449921b00c871028015c100000c6a0900c200480240213049ba8020801cace2081004103400e30014842040002010981414c270aa0488862054620c13048091102082400602401c01548303e9e42521808433e41028c04409e6030a2681da12010801699097014086f84de281000e0a51a61a01ec8100c64184b8ad2eb6efac4187548d024b6111680260bb5720a0503304c0a8b4f702241201d39a00207122c80081209e808a0c80e109b05181311028400e2aa589b6690e62254444d18580544d752cb11f07d82d867cd941584e416e220082089e0df8b7ed808c667513931408320e04c84e48a66e4a2c7466c02601ba0cd75d180000000000000000000000000000000000004005a0703381814fa503ec5510641ac3442362143400430a091a7b18a513020148a8400444c50681dde2f01a482d26b616045850406e32801231e407000c08820a4240483b80604813870d852834190329e545230a87a925185ca677c5d9005ee803810000a754cdc641002804a260b80a2b20009edaea081a0e7e42c01108897603218605010400a898a04648c4050d2220a2544891018ad7289878080005162231404380084efaa206140811920220149b522e4316005010904100ba85423020200b4fa807082f80409105931a50df010602a221303006804ec40cc80404a00180006031d48008020a001c2800188e4100d06a10ca10f2004b4d27061520029088005aa88249455081042000800488082cd10805000180c44aa0e062008e00420a55308c6a0e09a5e00629c4421448b3803e8030b302013c7394140d70200c40091a3040c051a494c0ca8dc805c2960ca401000434c80010010d55cda92824da1c420137484d7a0f12b4322a45fb3105d294b844dcd768ca459750d12e4319084202d2489d409897a009544d06000000000000000000000000000000000000808442552104061c00172476106187ffddb99f650a5c5d24113cb0ad5d000000000000000000d028db002204000208010844049840ac0a8d2890008701e0000431009417218219005410b22c1a02029c034060bd04880c08007928163cba408608cb747280901e000000000000d888e1879c3440120464ae91276be8fbe68f406653a6ee7f53abe3e4b59f86020048852201024400481621a0200400240280200500007e54012c16ac01842a8510148c3005c3fbc3fdfa6060904064334000129096314b834ed400824129016a1d802080020080ad0291260c9f448001676fd9240c1029d018015021500010d004907001024801c36132010001880019070208620532010e4c0504a1f002000000000000000000000000000000000000000000000000000000000080008d8e5e03bd21045a88347011260000000000001002c5048815b801f87c14ed2560edb03b8985d71bf37a621a0c0dc50ad1e54a5290040d6b5ca36652572b121672a80111492918004809081000606c886e918f051230903940f8b049a0881b0000000000008542005800009804ea147028161d6193510060241aa700000000000000c04320711810720127a90460068922c00c02000981402d60a08c340e0000000000000021011111801ad34cec920840000085acc706183ee012050080340008c0ce80016d120a418656081e01270051373d0832e0054ec001840481004001000000000000000000000000a01a5900c8432488481d00c8520103721398050480820004108a140d5680080240a004270000004e0000000000000000000020a30219aea0602600df10f0177b2181d03a804128000310004800cc1480cf14c400002020300100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000100000000000c0ffffff3f00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000feffffffffffffffffffff7ffeffffffffffffff00000000000000003f000000'::bytea);

truncate hikarikit.zengin_abbreviation;
insert into hikarikit.zengin_abbreviation (ord, category, name, kana)
select v.ord, v.category, v.name, hikarikit._zengin_convert(v.kana, false, 0)
  from (values
    (1, 'C', '株式会社', 'カ'),
    (2, 'C', '有限会社', 'ユ'),
    (3, 'C', '合名会社', 'メ'),
    (4, 'C', '合資会社', 'シ'),
    (5, 'C', '合同会社', 'ド'),
    (6, 'C', '医療法人', 'イ'),
    (7, 'C', '医療法人社団', 'イ'),
    (8, 'C', '医療法人財団', 'イ'),
    (9, 'C', '社会医療法人', 'イ'),
    (10, 'C', '財団法人', 'ザイ'),
    (11, 'C', '一般財団法人', 'ザイ'),
    (12, 'C', '公益財団法人', 'ザイ'),
    (13, 'C', '社団法人', 'シヤ'),
    (14, 'C', '一般社団法人', 'シヤ'),
    (15, 'C', '公益社団法人', 'シヤ'),
    (16, 'C', '宗教法人', 'シユウ'),
    (17, 'C', '学校法人', 'ガク'),
    (18, 'C', '社会福祉法人', 'フク'),
    (19, 'C', '更生保護法人', 'ホゴ'),
    (20, 'C', '相互会社', 'ソ'),
    (21, 'C', '特定非営利活動法人', 'トクヒ'),
    (22, 'C', '独立行政法人', 'ドク'),
    (23, 'C', '地方独立行政法人', 'チドク'),
    (24, 'C', '中期目標管理法人', 'モク'),
    (25, 'C', '国立研究開発法人', 'ケン'),
    (26, 'C', '行政執行法人', 'シツ'),
    (27, 'C', '弁護士法人', 'ベン'),
    (28, 'C', '有限責任中間法人', 'チユウ'),
    (29, 'C', '無限責任中間法人', 'チユウ'),
    (30, 'C', '行政書士法人', 'ギヨ'),
    (31, 'C', '司法書士法人', 'シホウ'),
    (32, 'C', '税理士法人', 'ゼイ'),
    (33, 'C', '国立大学法人', 'ダイ'),
    (34, 'C', '公立大学法人', 'ダイ'),
    (35, 'C', '農事組合法人', 'ノウ'),
    (36, 'C', '管理組合法人', 'カンリ'),
    (37, 'C', '社会保険労務士法人', 'ロウム'),
    (38, 'O', '営業所', 'エイ'),
    (39, 'O', '出張所', 'シユツ'),
    (40, 'B', '連合会', 'レン'),
    (41, 'B', '共済組合', 'キヨウサイ'),
    (42, 'B', '協同組合', 'キヨウクミ'),
    (43, 'B', '生命保険', 'セイメイ'),
    (44, 'B', '海上火災保険', 'カイジヨウ'),
    (45, 'B', '火災海上保険', 'カサイ'),
    (46, 'B', '健康保険組合', 'ケンポ'),
    (47, 'B', '国民健康保険組合', 'コクホ'),
    (48, 'B', '国民健康保険団体連合会', 'コクホレン'),
    (49, 'B', '社会保険診療報酬支払基金', 'シヤホ'),
    (50, 'B', '厚生年金基金', 'コウネン'),
    (51, 'B', '従業員組合', 'ジユウクミ'),
    (52, 'B', '労働組合', 'ロウクミ'),
    (53, 'B', '生活協同組合', 'セイキヨウ'),
    (54, 'B', '食糧販売協同組合', 'シヨクハンキヨウ'),
    (55, 'B', '国家公務員共済組合連合会', 'コクキヨウレン'),
    (56, 'B', '農業協同組合連合会', 'ノウキヨウレン'),
    (57, 'B', '経済農業協同組合連合会', 'ケイザイレン'),
    (58, 'B', '共済農業協同組合連合会', 'キヨウサイレン'),
    (59, 'B', '漁業協同組合', 'ギヨキヨウ'),
    (60, 'B', '漁業協同組合連合会', 'ギヨレン'),
    (61, 'B', '公共職業安定所', 'シヨクアン'),
    (62, 'B', '社会福祉協議会', 'シヤキヨウ'),
    (63, 'B', '特別養護老人ホーム', 'トクヨウ'),
    (64, 'B', '有限責任事業組合', 'ユウクミ')
  ) as v(ord, category, name, kana);

-- ==== 92_nayose_data.sql ====
-- JP Hikari Kit SQL 版: 名寄せモジュールの表の中身（幅・互換 / 旧字体 / カナ / 法人格）
-- tools/sql/pg_nayose.py で生成。手で編集しない。
-- 元データ: tests/vectors/nayose_table_*.tsv（docs/nayose.md の第 3 節）

truncate hikarikit.nayose_corp_variant;
truncate hikarikit.nayose_corp;
truncate hikarikit.nayose_kana;
truncate hikarikit.nayose_kanji;
truncate hikarikit.nayose_compat;
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (65281, 'wide', U&'\+000021'),
  (65282, 'wide', U&'\+000022'),
  (65283, 'wide', U&'\+000023'),
  (65284, 'wide', U&'\+000024'),
  (65285, 'wide', U&'\+000025'),
  (65286, 'wide', U&'\+000026'),
  (65287, 'wide', U&'\+000027'),
  (65288, 'wide', U&'\+000028'),
  (65289, 'wide', U&'\+000029'),
  (65290, 'wide', U&'\+00002A'),
  (65291, 'wide', U&'\+00002B'),
  (65292, 'wide', U&'\+00002C'),
  (65293, 'wide', U&'\+00002D'),
  (65294, 'wide', U&'\+00002E'),
  (65295, 'wide', U&'\+00002F'),
  (65296, 'wide', U&'\+000030'),
  (65297, 'wide', U&'\+000031'),
  (65298, 'wide', U&'\+000032'),
  (65299, 'wide', U&'\+000033'),
  (65300, 'wide', U&'\+000034'),
  (65301, 'wide', U&'\+000035'),
  (65302, 'wide', U&'\+000036'),
  (65303, 'wide', U&'\+000037'),
  (65304, 'wide', U&'\+000038'),
  (65305, 'wide', U&'\+000039'),
  (65306, 'wide', U&'\+00003A'),
  (65307, 'wide', U&'\+00003B'),
  (65308, 'wide', U&'\+00003C'),
  (65309, 'wide', U&'\+00003D'),
  (65310, 'wide', U&'\+00003E'),
  (65311, 'wide', U&'\+00003F'),
  (65312, 'wide', U&'\+000040'),
  (65313, 'wide', U&'\+000041'),
  (65314, 'wide', U&'\+000042'),
  (65315, 'wide', U&'\+000043'),
  (65316, 'wide', U&'\+000044'),
  (65317, 'wide', U&'\+000045'),
  (65318, 'wide', U&'\+000046'),
  (65319, 'wide', U&'\+000047'),
  (65320, 'wide', U&'\+000048'),
  (65321, 'wide', U&'\+000049'),
  (65322, 'wide', U&'\+00004A'),
  (65323, 'wide', U&'\+00004B'),
  (65324, 'wide', U&'\+00004C'),
  (65325, 'wide', U&'\+00004D'),
  (65326, 'wide', U&'\+00004E'),
  (65327, 'wide', U&'\+00004F'),
  (65328, 'wide', U&'\+000050'),
  (65329, 'wide', U&'\+000051'),
  (65330, 'wide', U&'\+000052'),
  (65331, 'wide', U&'\+000053'),
  (65332, 'wide', U&'\+000054'),
  (65333, 'wide', U&'\+000055'),
  (65334, 'wide', U&'\+000056'),
  (65335, 'wide', U&'\+000057'),
  (65336, 'wide', U&'\+000058'),
  (65337, 'wide', U&'\+000059'),
  (65338, 'wide', U&'\+00005A'),
  (65339, 'wide', U&'\+00005B'),
  (65340, 'wide', U&'\+00005C'),
  (65341, 'wide', U&'\+00005D'),
  (65342, 'wide', U&'\+00005E'),
  (65343, 'wide', U&'\+00005F'),
  (65344, 'wide', U&'\+000060'),
  (65345, 'wide', U&'\+000061'),
  (65346, 'wide', U&'\+000062'),
  (65347, 'wide', U&'\+000063'),
  (65348, 'wide', U&'\+000064'),
  (65349, 'wide', U&'\+000065'),
  (65350, 'wide', U&'\+000066'),
  (65351, 'wide', U&'\+000067'),
  (65352, 'wide', U&'\+000068'),
  (65353, 'wide', U&'\+000069'),
  (65354, 'wide', U&'\+00006A'),
  (65355, 'wide', U&'\+00006B'),
  (65356, 'wide', U&'\+00006C'),
  (65357, 'wide', U&'\+00006D'),
  (65358, 'wide', U&'\+00006E'),
  (65359, 'wide', U&'\+00006F'),
  (65360, 'wide', U&'\+000070'),
  (65361, 'wide', U&'\+000071'),
  (65362, 'wide', U&'\+000072'),
  (65363, 'wide', U&'\+000073'),
  (65364, 'wide', U&'\+000074'),
  (65365, 'wide', U&'\+000075'),
  (65366, 'wide', U&'\+000076'),
  (65367, 'wide', U&'\+000077'),
  (65368, 'wide', U&'\+000078'),
  (65369, 'wide', U&'\+000079'),
  (65370, 'wide', U&'\+00007A'),
  (65371, 'wide', U&'\+00007B'),
  (65372, 'wide', U&'\+00007C'),
  (65373, 'wide', U&'\+00007D'),
  (65374, 'wide', U&'\+00007E'),
  (65504, 'wide', U&'\+0000A2'),
  (65505, 'wide', U&'\+0000A3'),
  (65506, 'wide', U&'\+0000AC'),
  (65507, 'wide', U&'\+0000AF'),
  (65508, 'wide', U&'\+0000A6'),
  (65509, 'wide', U&'\+0000A5'),
  (65510, 'wide', U&'\+0020A9'),
  (12288, 'wide', U&'\+000020'),
  (65377, 'narrow', U&'\+003002'),
  (65378, 'narrow', U&'\+00300C'),
  (65379, 'narrow', U&'\+00300D'),
  (65380, 'narrow', U&'\+003001'),
  (65381, 'narrow', U&'\+0030FB'),
  (65382, 'narrow', U&'\+0030F2'),
  (65383, 'narrow', U&'\+0030A1'),
  (65384, 'narrow', U&'\+0030A3'),
  (65385, 'narrow', U&'\+0030A5'),
  (65386, 'narrow', U&'\+0030A7'),
  (65387, 'narrow', U&'\+0030A9'),
  (65388, 'narrow', U&'\+0030E3'),
  (65389, 'narrow', U&'\+0030E5'),
  (65390, 'narrow', U&'\+0030E7'),
  (65391, 'narrow', U&'\+0030C3'),
  (65392, 'narrow', U&'\+0030FC'),
  (65393, 'narrow', U&'\+0030A2'),
  (65394, 'narrow', U&'\+0030A4'),
  (65395, 'narrow', U&'\+0030A6'),
  (65396, 'narrow', U&'\+0030A8'),
  (65397, 'narrow', U&'\+0030AA'),
  (65398, 'narrow', U&'\+0030AB'),
  (65399, 'narrow', U&'\+0030AD'),
  (65400, 'narrow', U&'\+0030AF'),
  (65401, 'narrow', U&'\+0030B1'),
  (65402, 'narrow', U&'\+0030B3'),
  (65403, 'narrow', U&'\+0030B5'),
  (65404, 'narrow', U&'\+0030B7'),
  (65405, 'narrow', U&'\+0030B9'),
  (65406, 'narrow', U&'\+0030BB'),
  (65407, 'narrow', U&'\+0030BD'),
  (65408, 'narrow', U&'\+0030BF'),
  (65409, 'narrow', U&'\+0030C1'),
  (65410, 'narrow', U&'\+0030C4'),
  (65411, 'narrow', U&'\+0030C6'),
  (65412, 'narrow', U&'\+0030C8'),
  (65413, 'narrow', U&'\+0030CA'),
  (65414, 'narrow', U&'\+0030CB'),
  (65415, 'narrow', U&'\+0030CC'),
  (65416, 'narrow', U&'\+0030CD'),
  (65417, 'narrow', U&'\+0030CE'),
  (65418, 'narrow', U&'\+0030CF'),
  (65419, 'narrow', U&'\+0030D2'),
  (65420, 'narrow', U&'\+0030D5'),
  (65421, 'narrow', U&'\+0030D8'),
  (65422, 'narrow', U&'\+0030DB'),
  (65423, 'narrow', U&'\+0030DE'),
  (65424, 'narrow', U&'\+0030DF'),
  (65425, 'narrow', U&'\+0030E0'),
  (65426, 'narrow', U&'\+0030E1'),
  (65427, 'narrow', U&'\+0030E2'),
  (65428, 'narrow', U&'\+0030E4'),
  (65429, 'narrow', U&'\+0030E6'),
  (65430, 'narrow', U&'\+0030E8'),
  (65431, 'narrow', U&'\+0030E9'),
  (65432, 'narrow', U&'\+0030EA'),
  (65433, 'narrow', U&'\+0030EB'),
  (65434, 'narrow', U&'\+0030EC'),
  (65435, 'narrow', U&'\+0030ED'),
  (65436, 'narrow', U&'\+0030EF'),
  (65437, 'narrow', U&'\+0030F3'),
  (65438, 'narrow', U&'\+00309B'),
  (65439, 'narrow', U&'\+00309C'),
  (65512, 'narrow', U&'\+002502'),
  (65513, 'narrow', U&'\+002190'),
  (65514, 'narrow', U&'\+002191'),
  (65515, 'narrow', U&'\+002192'),
  (65516, 'narrow', U&'\+002193'),
  (65517, 'narrow', U&'\+0025A0'),
  (65518, 'narrow', U&'\+0025CB'),
  (12460, 'compose', U&'\+0030AB\+003099'),
  (12462, 'compose', U&'\+0030AD\+003099'),
  (12464, 'compose', U&'\+0030AF\+003099'),
  (12466, 'compose', U&'\+0030B1\+003099'),
  (12468, 'compose', U&'\+0030B3\+003099'),
  (12470, 'compose', U&'\+0030B5\+003099'),
  (12472, 'compose', U&'\+0030B7\+003099'),
  (12474, 'compose', U&'\+0030B9\+003099'),
  (12476, 'compose', U&'\+0030BB\+003099'),
  (12478, 'compose', U&'\+0030BD\+003099'),
  (12480, 'compose', U&'\+0030BF\+003099'),
  (12482, 'compose', U&'\+0030C1\+003099'),
  (12485, 'compose', U&'\+0030C4\+003099'),
  (12487, 'compose', U&'\+0030C6\+003099'),
  (12489, 'compose', U&'\+0030C8\+003099'),
  (12496, 'compose', U&'\+0030CF\+003099'),
  (12497, 'compose', U&'\+0030CF\+00309A'),
  (12499, 'compose', U&'\+0030D2\+003099'),
  (12500, 'compose', U&'\+0030D2\+00309A'),
  (12502, 'compose', U&'\+0030D5\+003099'),
  (12503, 'compose', U&'\+0030D5\+00309A'),
  (12505, 'compose', U&'\+0030D8\+003099'),
  (12506, 'compose', U&'\+0030D8\+00309A'),
  (12508, 'compose', U&'\+0030DB\+003099'),
  (12509, 'compose', U&'\+0030DB\+00309A'),
  (12532, 'compose', U&'\+0030A6\+003099'),
  (12535, 'compose', U&'\+0030EF\+003099'),
  (12536, 'compose', U&'\+0030F0\+003099'),
  (12537, 'compose', U&'\+0030F1\+003099'),
  (12538, 'compose', U&'\+0030F2\+003099'),
  (12542, 'compose', U&'\+0030FD\+003099'),
  (160, 'space', U&'\+000020'),
  (178, 'super', U&'\+000032'),
  (179, 'super', U&'\+000033'),
  (185, 'super', U&'\+000031'),
  (8192, 'space', U&'\+000020'),
  (8193, 'space', U&'\+000020'),
  (8194, 'space', U&'\+000020'),
  (8195, 'space', U&'\+000020'),
  (8196, 'space', U&'\+000020'),
  (8197, 'space', U&'\+000020'),
  (8198, 'space', U&'\+000020'),
  (8200, 'space', U&'\+000020'),
  (8201, 'space', U&'\+000020'),
  (8202, 'space', U&'\+000020'),
  (8228, 'compat', U&'\+00002E'),
  (8229, 'compat', U&'\+00002E\+00002E'),
  (8230, 'compat', U&'\+00002E\+00002E\+00002E'),
  (8239, 'space', U&'\+000020'),
  (8252, 'compat', U&'\+000021\+000021'),
  (8263, 'compat', U&'\+00003F\+00003F'),
  (8264, 'compat', U&'\+00003F\+000021'),
  (8265, 'compat', U&'\+000021\+00003F'),
  (8287, 'space', U&'\+000020'),
  (8304, 'super', U&'\+000030'),
  (8308, 'super', U&'\+000034'),
  (8309, 'super', U&'\+000035'),
  (8310, 'super', U&'\+000036'),
  (8311, 'super', U&'\+000037'),
  (8312, 'super', U&'\+000038'),
  (8313, 'super', U&'\+000039'),
  (8320, 'sub', U&'\+000030'),
  (8321, 'sub', U&'\+000031'),
  (8322, 'sub', U&'\+000032'),
  (8323, 'sub', U&'\+000033'),
  (8324, 'sub', U&'\+000034'),
  (8325, 'sub', U&'\+000035'),
  (8326, 'sub', U&'\+000036'),
  (8327, 'sub', U&'\+000037'),
  (8328, 'sub', U&'\+000038'),
  (8329, 'sub', U&'\+000039'),
  (8448, 'compat', U&'\+000061\+00002F\+000063'),
  (8449, 'compat', U&'\+000061\+00002F\+000073'),
  (8451, 'compat', U&'\+0000B0\+000043'),
  (8453, 'compat', U&'\+000063\+00002F\+00006F'),
  (8454, 'compat', U&'\+000063\+00002F\+000075'),
  (8455, 'compat', U&'\+000190'),
  (8457, 'compat', U&'\+0000B0\+000046'),
  (8470, 'compat', U&'\+00004E\+00006F'),
  (8481, 'compat', U&'\+000054\+000045\+00004C'),
  (8486, 'canon', U&'\+0003A9'),
  (8490, 'canon', U&'\+00004B'),
  (8491, 'canon', U&'\+0000C5'),
  (8501, 'compat', U&'\+0005D0'),
  (8502, 'compat', U&'\+0005D1'),
  (8503, 'compat', U&'\+0005D2'),
  (8504, 'compat', U&'\+0005D3'),
  (8507, 'compat', U&'\+000046\+000041\+000058'),
  (8544, 'compat', U&'\+000049'),
  (8545, 'compat', U&'\+000049\+000049'),
  (8546, 'compat', U&'\+000049\+000049\+000049'),
  (8547, 'compat', U&'\+000049\+000056'),
  (8548, 'compat', U&'\+000056'),
  (8549, 'compat', U&'\+000056\+000049'),
  (8550, 'compat', U&'\+000056\+000049\+000049'),
  (8551, 'compat', U&'\+000056\+000049\+000049\+000049'),
  (8552, 'compat', U&'\+000049\+000058'),
  (8553, 'compat', U&'\+000058'),
  (8554, 'compat', U&'\+000058\+000049'),
  (8555, 'compat', U&'\+000058\+000049\+000049'),
  (8556, 'compat', U&'\+00004C'),
  (8557, 'compat', U&'\+000043'),
  (8558, 'compat', U&'\+000044'),
  (8559, 'compat', U&'\+00004D'),
  (8560, 'compat', U&'\+000069'),
  (8561, 'compat', U&'\+000069\+000069'),
  (8562, 'compat', U&'\+000069\+000069\+000069'),
  (8563, 'compat', U&'\+000069\+000076'),
  (8564, 'compat', U&'\+000076'),
  (8565, 'compat', U&'\+000076\+000069'),
  (8566, 'compat', U&'\+000076\+000069\+000069'),
  (8567, 'compat', U&'\+000076\+000069\+000069\+000069'),
  (8568, 'compat', U&'\+000069\+000078'),
  (8569, 'compat', U&'\+000078'),
  (8570, 'compat', U&'\+000078\+000069'),
  (8571, 'compat', U&'\+000078\+000069\+000069'),
  (8572, 'compat', U&'\+00006C'),
  (8573, 'compat', U&'\+000063'),
  (8574, 'compat', U&'\+000064'),
  (8575, 'compat', U&'\+00006D'),
  (9312, 'circle', U&'\+000031'),
  (9313, 'circle', U&'\+000032'),
  (9314, 'circle', U&'\+000033'),
  (9315, 'circle', U&'\+000034'),
  (9316, 'circle', U&'\+000035'),
  (9317, 'circle', U&'\+000036'),
  (9318, 'circle', U&'\+000037'),
  (9319, 'circle', U&'\+000038');
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (9320, 'circle', U&'\+000039'),
  (9321, 'circle', U&'\+000031\+000030'),
  (9322, 'circle', U&'\+000031\+000031'),
  (9323, 'circle', U&'\+000031\+000032'),
  (9324, 'circle', U&'\+000031\+000033'),
  (9325, 'circle', U&'\+000031\+000034'),
  (9326, 'circle', U&'\+000031\+000035'),
  (9327, 'circle', U&'\+000031\+000036'),
  (9328, 'circle', U&'\+000031\+000037'),
  (9329, 'circle', U&'\+000031\+000038'),
  (9330, 'circle', U&'\+000031\+000039'),
  (9331, 'circle', U&'\+000032\+000030'),
  (9332, 'compat', U&'\+000028\+000031\+000029'),
  (9333, 'compat', U&'\+000028\+000032\+000029'),
  (9334, 'compat', U&'\+000028\+000033\+000029'),
  (9335, 'compat', U&'\+000028\+000034\+000029'),
  (9336, 'compat', U&'\+000028\+000035\+000029'),
  (9337, 'compat', U&'\+000028\+000036\+000029'),
  (9338, 'compat', U&'\+000028\+000037\+000029'),
  (9339, 'compat', U&'\+000028\+000038\+000029'),
  (9340, 'compat', U&'\+000028\+000039\+000029'),
  (9341, 'compat', U&'\+000028\+000031\+000030\+000029'),
  (9342, 'compat', U&'\+000028\+000031\+000031\+000029'),
  (9343, 'compat', U&'\+000028\+000031\+000032\+000029'),
  (9344, 'compat', U&'\+000028\+000031\+000033\+000029'),
  (9345, 'compat', U&'\+000028\+000031\+000034\+000029'),
  (9346, 'compat', U&'\+000028\+000031\+000035\+000029'),
  (9347, 'compat', U&'\+000028\+000031\+000036\+000029'),
  (9348, 'compat', U&'\+000028\+000031\+000037\+000029'),
  (9349, 'compat', U&'\+000028\+000031\+000038\+000029'),
  (9350, 'compat', U&'\+000028\+000031\+000039\+000029'),
  (9351, 'compat', U&'\+000028\+000032\+000030\+000029'),
  (9352, 'compat', U&'\+000031\+00002E'),
  (9353, 'compat', U&'\+000032\+00002E'),
  (9354, 'compat', U&'\+000033\+00002E'),
  (9355, 'compat', U&'\+000034\+00002E'),
  (9356, 'compat', U&'\+000035\+00002E'),
  (9357, 'compat', U&'\+000036\+00002E'),
  (9358, 'compat', U&'\+000037\+00002E'),
  (9359, 'compat', U&'\+000038\+00002E'),
  (9360, 'compat', U&'\+000039\+00002E'),
  (9361, 'compat', U&'\+000031\+000030\+00002E'),
  (9362, 'compat', U&'\+000031\+000031\+00002E'),
  (9363, 'compat', U&'\+000031\+000032\+00002E'),
  (9364, 'compat', U&'\+000031\+000033\+00002E'),
  (9365, 'compat', U&'\+000031\+000034\+00002E'),
  (9366, 'compat', U&'\+000031\+000035\+00002E'),
  (9367, 'compat', U&'\+000031\+000036\+00002E'),
  (9368, 'compat', U&'\+000031\+000037\+00002E'),
  (9369, 'compat', U&'\+000031\+000038\+00002E'),
  (9370, 'compat', U&'\+000031\+000039\+00002E'),
  (9371, 'compat', U&'\+000032\+000030\+00002E'),
  (9372, 'compat', U&'\+000028\+000061\+000029'),
  (9373, 'compat', U&'\+000028\+000062\+000029'),
  (9374, 'compat', U&'\+000028\+000063\+000029'),
  (9375, 'compat', U&'\+000028\+000064\+000029'),
  (9376, 'compat', U&'\+000028\+000065\+000029'),
  (9377, 'compat', U&'\+000028\+000066\+000029'),
  (9378, 'compat', U&'\+000028\+000067\+000029'),
  (9379, 'compat', U&'\+000028\+000068\+000029'),
  (9380, 'compat', U&'\+000028\+000069\+000029'),
  (9381, 'compat', U&'\+000028\+00006A\+000029'),
  (9382, 'compat', U&'\+000028\+00006B\+000029'),
  (9383, 'compat', U&'\+000028\+00006C\+000029'),
  (9384, 'compat', U&'\+000028\+00006D\+000029'),
  (9385, 'compat', U&'\+000028\+00006E\+000029'),
  (9386, 'compat', U&'\+000028\+00006F\+000029'),
  (9387, 'compat', U&'\+000028\+000070\+000029'),
  (9388, 'compat', U&'\+000028\+000071\+000029'),
  (9389, 'compat', U&'\+000028\+000072\+000029'),
  (9390, 'compat', U&'\+000028\+000073\+000029'),
  (9391, 'compat', U&'\+000028\+000074\+000029'),
  (9392, 'compat', U&'\+000028\+000075\+000029'),
  (9393, 'compat', U&'\+000028\+000076\+000029'),
  (9394, 'compat', U&'\+000028\+000077\+000029'),
  (9395, 'compat', U&'\+000028\+000078\+000029'),
  (9396, 'compat', U&'\+000028\+000079\+000029'),
  (9397, 'compat', U&'\+000028\+00007A\+000029'),
  (9398, 'circle', U&'\+000041'),
  (9399, 'circle', U&'\+000042'),
  (9400, 'circle', U&'\+000043'),
  (9401, 'circle', U&'\+000044'),
  (9402, 'circle', U&'\+000045'),
  (9403, 'circle', U&'\+000046'),
  (9404, 'circle', U&'\+000047'),
  (9405, 'circle', U&'\+000048'),
  (9406, 'circle', U&'\+000049'),
  (9407, 'circle', U&'\+00004A'),
  (9408, 'circle', U&'\+00004B'),
  (9409, 'circle', U&'\+00004C'),
  (9410, 'circle', U&'\+00004D'),
  (9411, 'circle', U&'\+00004E'),
  (9412, 'circle', U&'\+00004F'),
  (9413, 'circle', U&'\+000050'),
  (9414, 'circle', U&'\+000051'),
  (9415, 'circle', U&'\+000052'),
  (9416, 'circle', U&'\+000053'),
  (9417, 'circle', U&'\+000054'),
  (9418, 'circle', U&'\+000055'),
  (9419, 'circle', U&'\+000056'),
  (9420, 'circle', U&'\+000057'),
  (9421, 'circle', U&'\+000058'),
  (9422, 'circle', U&'\+000059'),
  (9423, 'circle', U&'\+00005A'),
  (9424, 'circle', U&'\+000061'),
  (9425, 'circle', U&'\+000062'),
  (9426, 'circle', U&'\+000063'),
  (9427, 'circle', U&'\+000064'),
  (9428, 'circle', U&'\+000065'),
  (9429, 'circle', U&'\+000066'),
  (9430, 'circle', U&'\+000067'),
  (9431, 'circle', U&'\+000068'),
  (9432, 'circle', U&'\+000069'),
  (9433, 'circle', U&'\+00006A'),
  (9434, 'circle', U&'\+00006B'),
  (9435, 'circle', U&'\+00006C'),
  (9436, 'circle', U&'\+00006D'),
  (9437, 'circle', U&'\+00006E'),
  (9438, 'circle', U&'\+00006F'),
  (9439, 'circle', U&'\+000070'),
  (9440, 'circle', U&'\+000071'),
  (9441, 'circle', U&'\+000072'),
  (9442, 'circle', U&'\+000073'),
  (9443, 'circle', U&'\+000074'),
  (9444, 'circle', U&'\+000075'),
  (9445, 'circle', U&'\+000076'),
  (9446, 'circle', U&'\+000077'),
  (9447, 'circle', U&'\+000078'),
  (9448, 'circle', U&'\+000079'),
  (9449, 'circle', U&'\+00007A'),
  (9450, 'circle', U&'\+000030'),
  (11935, 'radical', U&'\+006BCD'),
  (12019, 'radical', U&'\+009F9F'),
  (12032, 'radical', U&'\+004E00'),
  (12033, 'radical', U&'\+004E28'),
  (12034, 'radical', U&'\+004E36'),
  (12035, 'radical', U&'\+004E3F'),
  (12036, 'radical', U&'\+004E59'),
  (12037, 'radical', U&'\+004E85'),
  (12038, 'radical', U&'\+004E8C'),
  (12039, 'radical', U&'\+004EA0'),
  (12040, 'radical', U&'\+004EBA'),
  (12041, 'radical', U&'\+00513F'),
  (12042, 'radical', U&'\+005165'),
  (12043, 'radical', U&'\+00516B'),
  (12044, 'radical', U&'\+005182'),
  (12045, 'radical', U&'\+005196'),
  (12046, 'radical', U&'\+0051AB'),
  (12047, 'radical', U&'\+0051E0'),
  (12048, 'radical', U&'\+0051F5'),
  (12049, 'radical', U&'\+005200'),
  (12050, 'radical', U&'\+00529B'),
  (12051, 'radical', U&'\+0052F9'),
  (12052, 'radical', U&'\+005315'),
  (12053, 'radical', U&'\+00531A'),
  (12054, 'radical', U&'\+005338'),
  (12055, 'radical', U&'\+005341'),
  (12056, 'radical', U&'\+00535C'),
  (12057, 'radical', U&'\+005369'),
  (12058, 'radical', U&'\+005382'),
  (12059, 'radical', U&'\+0053B6'),
  (12060, 'radical', U&'\+0053C8'),
  (12061, 'radical', U&'\+0053E3'),
  (12062, 'radical', U&'\+0056D7'),
  (12063, 'radical', U&'\+00571F'),
  (12064, 'radical', U&'\+0058EB'),
  (12065, 'radical', U&'\+005902'),
  (12066, 'radical', U&'\+00590A'),
  (12067, 'radical', U&'\+005915'),
  (12068, 'radical', U&'\+005927'),
  (12069, 'radical', U&'\+005973'),
  (12070, 'radical', U&'\+005B50'),
  (12071, 'radical', U&'\+005B80'),
  (12072, 'radical', U&'\+005BF8'),
  (12073, 'radical', U&'\+005C0F'),
  (12074, 'radical', U&'\+005C22'),
  (12075, 'radical', U&'\+005C38'),
  (12076, 'radical', U&'\+005C6E'),
  (12077, 'radical', U&'\+005C71'),
  (12078, 'radical', U&'\+005DDB'),
  (12079, 'radical', U&'\+005DE5'),
  (12080, 'radical', U&'\+005DF1'),
  (12081, 'radical', U&'\+005DFE'),
  (12082, 'radical', U&'\+005E72'),
  (12083, 'radical', U&'\+005E7A'),
  (12084, 'radical', U&'\+005E7F'),
  (12085, 'radical', U&'\+005EF4'),
  (12086, 'radical', U&'\+005EFE'),
  (12087, 'radical', U&'\+005F0B'),
  (12088, 'radical', U&'\+005F13'),
  (12089, 'radical', U&'\+005F50'),
  (12090, 'radical', U&'\+005F61'),
  (12091, 'radical', U&'\+005F73'),
  (12092, 'radical', U&'\+005FC3'),
  (12093, 'radical', U&'\+006208'),
  (12094, 'radical', U&'\+006236'),
  (12095, 'radical', U&'\+00624B'),
  (12096, 'radical', U&'\+00652F'),
  (12097, 'radical', U&'\+006534'),
  (12098, 'radical', U&'\+006587'),
  (12099, 'radical', U&'\+006597'),
  (12100, 'radical', U&'\+0065A4'),
  (12101, 'radical', U&'\+0065B9'),
  (12102, 'radical', U&'\+0065E0'),
  (12103, 'radical', U&'\+0065E5'),
  (12104, 'radical', U&'\+0066F0'),
  (12105, 'radical', U&'\+006708'),
  (12106, 'radical', U&'\+006728'),
  (12107, 'radical', U&'\+006B20'),
  (12108, 'radical', U&'\+006B62'),
  (12109, 'radical', U&'\+006B79'),
  (12110, 'radical', U&'\+006BB3'),
  (12111, 'radical', U&'\+006BCB'),
  (12112, 'radical', U&'\+006BD4'),
  (12113, 'radical', U&'\+006BDB'),
  (12114, 'radical', U&'\+006C0F'),
  (12115, 'radical', U&'\+006C14'),
  (12116, 'radical', U&'\+006C34'),
  (12117, 'radical', U&'\+00706B'),
  (12118, 'radical', U&'\+00722A'),
  (12119, 'radical', U&'\+007236'),
  (12120, 'radical', U&'\+00723B'),
  (12121, 'radical', U&'\+00723F'),
  (12122, 'radical', U&'\+007247'),
  (12123, 'radical', U&'\+007259'),
  (12124, 'radical', U&'\+00725B'),
  (12125, 'radical', U&'\+0072AC'),
  (12126, 'radical', U&'\+007384'),
  (12127, 'radical', U&'\+007389'),
  (12128, 'radical', U&'\+0074DC'),
  (12129, 'radical', U&'\+0074E6'),
  (12130, 'radical', U&'\+007518'),
  (12131, 'radical', U&'\+00751F'),
  (12132, 'radical', U&'\+007528'),
  (12133, 'radical', U&'\+007530'),
  (12134, 'radical', U&'\+00758B'),
  (12135, 'radical', U&'\+007592'),
  (12136, 'radical', U&'\+007676'),
  (12137, 'radical', U&'\+00767D'),
  (12138, 'radical', U&'\+0076AE'),
  (12139, 'radical', U&'\+0076BF'),
  (12140, 'radical', U&'\+0076EE'),
  (12141, 'radical', U&'\+0077DB'),
  (12142, 'radical', U&'\+0077E2'),
  (12143, 'radical', U&'\+0077F3'),
  (12144, 'radical', U&'\+00793A'),
  (12145, 'radical', U&'\+0079B8'),
  (12146, 'radical', U&'\+0079BE'),
  (12147, 'radical', U&'\+007A74'),
  (12148, 'radical', U&'\+007ACB'),
  (12149, 'radical', U&'\+007AF9'),
  (12150, 'radical', U&'\+007C73'),
  (12151, 'radical', U&'\+007CF8'),
  (12152, 'radical', U&'\+007F36'),
  (12153, 'radical', U&'\+007F51'),
  (12154, 'radical', U&'\+007F8A'),
  (12155, 'radical', U&'\+007FBD'),
  (12156, 'radical', U&'\+008001'),
  (12157, 'radical', U&'\+00800C'),
  (12158, 'radical', U&'\+008012'),
  (12159, 'radical', U&'\+008033'),
  (12160, 'radical', U&'\+00807F'),
  (12161, 'radical', U&'\+008089'),
  (12162, 'radical', U&'\+0081E3'),
  (12163, 'radical', U&'\+0081EA'),
  (12164, 'radical', U&'\+0081F3'),
  (12165, 'radical', U&'\+0081FC'),
  (12166, 'radical', U&'\+00820C'),
  (12167, 'radical', U&'\+00821B'),
  (12168, 'radical', U&'\+00821F'),
  (12169, 'radical', U&'\+00826E'),
  (12170, 'radical', U&'\+008272'),
  (12171, 'radical', U&'\+008278'),
  (12172, 'radical', U&'\+00864D'),
  (12173, 'radical', U&'\+00866B'),
  (12174, 'radical', U&'\+008840'),
  (12175, 'radical', U&'\+00884C'),
  (12176, 'radical', U&'\+008863'),
  (12177, 'radical', U&'\+00897E'),
  (12178, 'radical', U&'\+00898B'),
  (12179, 'radical', U&'\+0089D2'),
  (12180, 'radical', U&'\+008A00'),
  (12181, 'radical', U&'\+008C37'),
  (12182, 'radical', U&'\+008C46'),
  (12183, 'radical', U&'\+008C55'),
  (12184, 'radical', U&'\+008C78'),
  (12185, 'radical', U&'\+008C9D'),
  (12186, 'radical', U&'\+008D64'),
  (12187, 'radical', U&'\+008D70'),
  (12188, 'radical', U&'\+008DB3'),
  (12189, 'radical', U&'\+008EAB'),
  (12190, 'radical', U&'\+008ECA'),
  (12191, 'radical', U&'\+008F9B'),
  (12192, 'radical', U&'\+008FB0'),
  (12193, 'radical', U&'\+008FB5'),
  (12194, 'radical', U&'\+009091'),
  (12195, 'radical', U&'\+009149'),
  (12196, 'radical', U&'\+0091C6'),
  (12197, 'radical', U&'\+0091CC'),
  (12198, 'radical', U&'\+0091D1');
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (12199, 'radical', U&'\+009577'),
  (12200, 'radical', U&'\+009580'),
  (12201, 'radical', U&'\+00961C'),
  (12202, 'radical', U&'\+0096B6'),
  (12203, 'radical', U&'\+0096B9'),
  (12204, 'radical', U&'\+0096E8'),
  (12205, 'radical', U&'\+009751'),
  (12206, 'radical', U&'\+00975E'),
  (12207, 'radical', U&'\+009762'),
  (12208, 'radical', U&'\+009769'),
  (12209, 'radical', U&'\+0097CB'),
  (12210, 'radical', U&'\+0097ED'),
  (12211, 'radical', U&'\+0097F3'),
  (12212, 'radical', U&'\+009801'),
  (12213, 'radical', U&'\+0098A8'),
  (12214, 'radical', U&'\+0098DB'),
  (12215, 'radical', U&'\+0098DF'),
  (12216, 'radical', U&'\+009996'),
  (12217, 'radical', U&'\+009999'),
  (12218, 'radical', U&'\+0099AC'),
  (12219, 'radical', U&'\+009AA8'),
  (12220, 'radical', U&'\+009AD8'),
  (12221, 'radical', U&'\+009ADF'),
  (12222, 'radical', U&'\+009B25'),
  (12223, 'radical', U&'\+009B2F'),
  (12224, 'radical', U&'\+009B32'),
  (12225, 'radical', U&'\+009B3C'),
  (12226, 'radical', U&'\+009B5A'),
  (12227, 'radical', U&'\+009CE5'),
  (12228, 'radical', U&'\+009E75'),
  (12229, 'radical', U&'\+009E7F'),
  (12230, 'radical', U&'\+009EA5'),
  (12231, 'radical', U&'\+009EBB'),
  (12232, 'radical', U&'\+009EC3'),
  (12233, 'radical', U&'\+009ECD'),
  (12234, 'radical', U&'\+009ED1'),
  (12235, 'radical', U&'\+009EF9'),
  (12236, 'radical', U&'\+009EFD'),
  (12237, 'radical', U&'\+009F0E'),
  (12238, 'radical', U&'\+009F13'),
  (12239, 'radical', U&'\+009F20'),
  (12240, 'radical', U&'\+009F3B'),
  (12241, 'radical', U&'\+009F4A'),
  (12242, 'radical', U&'\+009F52'),
  (12243, 'radical', U&'\+009F8D'),
  (12244, 'radical', U&'\+009F9C'),
  (12245, 'radical', U&'\+009FA0'),
  (12342, 'compat', U&'\+003012'),
  (12344, 'compat', U&'\+005341'),
  (12345, 'compat', U&'\+005344'),
  (12346, 'compat', U&'\+005345'),
  (12832, 'compat', U&'\+000028\+004E00\+000029'),
  (12833, 'compat', U&'\+000028\+004E8C\+000029'),
  (12834, 'compat', U&'\+000028\+004E09\+000029'),
  (12835, 'compat', U&'\+000028\+0056DB\+000029'),
  (12836, 'compat', U&'\+000028\+004E94\+000029'),
  (12837, 'compat', U&'\+000028\+00516D\+000029'),
  (12838, 'compat', U&'\+000028\+004E03\+000029'),
  (12839, 'compat', U&'\+000028\+00516B\+000029'),
  (12840, 'compat', U&'\+000028\+004E5D\+000029'),
  (12841, 'compat', U&'\+000028\+005341\+000029'),
  (12842, 'compat', U&'\+000028\+006708\+000029'),
  (12843, 'compat', U&'\+000028\+00706B\+000029'),
  (12844, 'compat', U&'\+000028\+006C34\+000029'),
  (12845, 'compat', U&'\+000028\+006728\+000029'),
  (12846, 'compat', U&'\+000028\+0091D1\+000029'),
  (12847, 'compat', U&'\+000028\+00571F\+000029'),
  (12848, 'compat', U&'\+000028\+0065E5\+000029'),
  (12849, 'compat', U&'\+000028\+00682A\+000029'),
  (12850, 'compat', U&'\+000028\+006709\+000029'),
  (12851, 'compat', U&'\+000028\+00793E\+000029'),
  (12852, 'compat', U&'\+000028\+00540D\+000029'),
  (12853, 'compat', U&'\+000028\+007279\+000029'),
  (12854, 'compat', U&'\+000028\+008CA1\+000029'),
  (12855, 'compat', U&'\+000028\+00795D\+000029'),
  (12856, 'compat', U&'\+000028\+0052B4\+000029'),
  (12857, 'compat', U&'\+000028\+004EE3\+000029'),
  (12858, 'compat', U&'\+000028\+00547C\+000029'),
  (12859, 'compat', U&'\+000028\+005B66\+000029'),
  (12860, 'compat', U&'\+000028\+0076E3\+000029'),
  (12861, 'compat', U&'\+000028\+004F01\+000029'),
  (12862, 'compat', U&'\+000028\+008CC7\+000029'),
  (12863, 'compat', U&'\+000028\+005354\+000029'),
  (12864, 'compat', U&'\+000028\+00796D\+000029'),
  (12865, 'compat', U&'\+000028\+004F11\+000029'),
  (12866, 'compat', U&'\+000028\+0081EA\+000029'),
  (12867, 'compat', U&'\+000028\+0081F3\+000029'),
  (12868, 'circle', U&'\+00554F'),
  (12869, 'circle', U&'\+005E7C'),
  (12870, 'circle', U&'\+006587'),
  (12871, 'circle', U&'\+007B8F'),
  (12880, 'square', U&'\+000050\+000054\+000045'),
  (12881, 'circle', U&'\+000032\+000031'),
  (12882, 'circle', U&'\+000032\+000032'),
  (12883, 'circle', U&'\+000032\+000033'),
  (12884, 'circle', U&'\+000032\+000034'),
  (12885, 'circle', U&'\+000032\+000035'),
  (12886, 'circle', U&'\+000032\+000036'),
  (12887, 'circle', U&'\+000032\+000037'),
  (12888, 'circle', U&'\+000032\+000038'),
  (12889, 'circle', U&'\+000032\+000039'),
  (12890, 'circle', U&'\+000033\+000030'),
  (12891, 'circle', U&'\+000033\+000031'),
  (12892, 'circle', U&'\+000033\+000032'),
  (12893, 'circle', U&'\+000033\+000033'),
  (12894, 'circle', U&'\+000033\+000034'),
  (12895, 'circle', U&'\+000033\+000035'),
  (12928, 'circle', U&'\+004E00'),
  (12929, 'circle', U&'\+004E8C'),
  (12930, 'circle', U&'\+004E09'),
  (12931, 'circle', U&'\+0056DB'),
  (12932, 'circle', U&'\+004E94'),
  (12933, 'circle', U&'\+00516D'),
  (12934, 'circle', U&'\+004E03'),
  (12935, 'circle', U&'\+00516B'),
  (12936, 'circle', U&'\+004E5D'),
  (12937, 'circle', U&'\+005341'),
  (12938, 'circle', U&'\+006708'),
  (12939, 'circle', U&'\+00706B'),
  (12940, 'circle', U&'\+006C34'),
  (12941, 'circle', U&'\+006728'),
  (12942, 'circle', U&'\+0091D1'),
  (12943, 'circle', U&'\+00571F'),
  (12944, 'circle', U&'\+0065E5'),
  (12945, 'circle', U&'\+00682A'),
  (12946, 'circle', U&'\+006709'),
  (12947, 'circle', U&'\+00793E'),
  (12948, 'circle', U&'\+00540D'),
  (12949, 'circle', U&'\+007279'),
  (12950, 'circle', U&'\+008CA1'),
  (12951, 'circle', U&'\+00795D'),
  (12952, 'circle', U&'\+0052B4'),
  (12953, 'circle', U&'\+0079D8'),
  (12954, 'circle', U&'\+007537'),
  (12955, 'circle', U&'\+005973'),
  (12956, 'circle', U&'\+009069'),
  (12957, 'circle', U&'\+00512A'),
  (12958, 'circle', U&'\+005370'),
  (12959, 'circle', U&'\+006CE8'),
  (12960, 'circle', U&'\+009805'),
  (12961, 'circle', U&'\+004F11'),
  (12962, 'circle', U&'\+005199'),
  (12963, 'circle', U&'\+006B63'),
  (12964, 'circle', U&'\+004E0A'),
  (12965, 'circle', U&'\+004E2D'),
  (12966, 'circle', U&'\+004E0B'),
  (12967, 'circle', U&'\+005DE6'),
  (12968, 'circle', U&'\+0053F3'),
  (12969, 'circle', U&'\+00533B'),
  (12970, 'circle', U&'\+005B97'),
  (12971, 'circle', U&'\+005B66'),
  (12972, 'circle', U&'\+0076E3'),
  (12973, 'circle', U&'\+004F01'),
  (12974, 'circle', U&'\+008CC7'),
  (12975, 'circle', U&'\+005354'),
  (12976, 'circle', U&'\+00591C'),
  (12977, 'circle', U&'\+000033\+000036'),
  (12978, 'circle', U&'\+000033\+000037'),
  (12979, 'circle', U&'\+000033\+000038'),
  (12980, 'circle', U&'\+000033\+000039'),
  (12981, 'circle', U&'\+000034\+000030'),
  (12982, 'circle', U&'\+000034\+000031'),
  (12983, 'circle', U&'\+000034\+000032'),
  (12984, 'circle', U&'\+000034\+000033'),
  (12985, 'circle', U&'\+000034\+000034'),
  (12986, 'circle', U&'\+000034\+000035'),
  (12987, 'circle', U&'\+000034\+000036'),
  (12988, 'circle', U&'\+000034\+000037'),
  (12989, 'circle', U&'\+000034\+000038'),
  (12990, 'circle', U&'\+000034\+000039'),
  (12991, 'circle', U&'\+000035\+000030'),
  (12992, 'compat', U&'\+000031\+006708'),
  (12993, 'compat', U&'\+000032\+006708'),
  (12994, 'compat', U&'\+000033\+006708'),
  (12995, 'compat', U&'\+000034\+006708'),
  (12996, 'compat', U&'\+000035\+006708'),
  (12997, 'compat', U&'\+000036\+006708'),
  (12998, 'compat', U&'\+000037\+006708'),
  (12999, 'compat', U&'\+000038\+006708'),
  (13000, 'compat', U&'\+000039\+006708'),
  (13001, 'compat', U&'\+000031\+000030\+006708'),
  (13002, 'compat', U&'\+000031\+000031\+006708'),
  (13003, 'compat', U&'\+000031\+000032\+006708'),
  (13004, 'square', U&'\+000048\+000067'),
  (13005, 'square', U&'\+000065\+000072\+000067'),
  (13006, 'square', U&'\+000065\+000056'),
  (13007, 'square', U&'\+00004C\+000054\+000044'),
  (13008, 'circle', U&'\+0030A2'),
  (13009, 'circle', U&'\+0030A4'),
  (13010, 'circle', U&'\+0030A6'),
  (13011, 'circle', U&'\+0030A8'),
  (13012, 'circle', U&'\+0030AA'),
  (13013, 'circle', U&'\+0030AB'),
  (13014, 'circle', U&'\+0030AD'),
  (13015, 'circle', U&'\+0030AF'),
  (13016, 'circle', U&'\+0030B1'),
  (13017, 'circle', U&'\+0030B3'),
  (13018, 'circle', U&'\+0030B5'),
  (13019, 'circle', U&'\+0030B7'),
  (13020, 'circle', U&'\+0030B9'),
  (13021, 'circle', U&'\+0030BB'),
  (13022, 'circle', U&'\+0030BD'),
  (13023, 'circle', U&'\+0030BF'),
  (13024, 'circle', U&'\+0030C1'),
  (13025, 'circle', U&'\+0030C4'),
  (13026, 'circle', U&'\+0030C6'),
  (13027, 'circle', U&'\+0030C8'),
  (13028, 'circle', U&'\+0030CA'),
  (13029, 'circle', U&'\+0030CB'),
  (13030, 'circle', U&'\+0030CC'),
  (13031, 'circle', U&'\+0030CD'),
  (13032, 'circle', U&'\+0030CE'),
  (13033, 'circle', U&'\+0030CF'),
  (13034, 'circle', U&'\+0030D2'),
  (13035, 'circle', U&'\+0030D5'),
  (13036, 'circle', U&'\+0030D8'),
  (13037, 'circle', U&'\+0030DB'),
  (13038, 'circle', U&'\+0030DE'),
  (13039, 'circle', U&'\+0030DF'),
  (13040, 'circle', U&'\+0030E0'),
  (13041, 'circle', U&'\+0030E1'),
  (13042, 'circle', U&'\+0030E2'),
  (13043, 'circle', U&'\+0030E4'),
  (13044, 'circle', U&'\+0030E6'),
  (13045, 'circle', U&'\+0030E8'),
  (13046, 'circle', U&'\+0030E9'),
  (13047, 'circle', U&'\+0030EA'),
  (13048, 'circle', U&'\+0030EB'),
  (13049, 'circle', U&'\+0030EC'),
  (13050, 'circle', U&'\+0030ED'),
  (13051, 'circle', U&'\+0030EF'),
  (13052, 'circle', U&'\+0030F0'),
  (13053, 'circle', U&'\+0030F1'),
  (13054, 'circle', U&'\+0030F2'),
  (13055, 'square', U&'\+004EE4\+00548C'),
  (13056, 'square', U&'\+0030A2\+0030D1\+0030FC\+0030C8'),
  (13057, 'square', U&'\+0030A2\+0030EB\+0030D5\+0030A1'),
  (13058, 'square', U&'\+0030A2\+0030F3\+0030DA\+0030A2'),
  (13059, 'square', U&'\+0030A2\+0030FC\+0030EB'),
  (13060, 'square', U&'\+0030A4\+0030CB\+0030F3\+0030B0'),
  (13061, 'square', U&'\+0030A4\+0030F3\+0030C1'),
  (13062, 'square', U&'\+0030A6\+0030A9\+0030F3'),
  (13063, 'square', U&'\+0030A8\+0030B9\+0030AF\+0030FC\+0030C9'),
  (13064, 'square', U&'\+0030A8\+0030FC\+0030AB\+0030FC'),
  (13065, 'square', U&'\+0030AA\+0030F3\+0030B9'),
  (13066, 'square', U&'\+0030AA\+0030FC\+0030E0'),
  (13067, 'square', U&'\+0030AB\+0030A4\+0030EA'),
  (13068, 'square', U&'\+0030AB\+0030E9\+0030C3\+0030C8'),
  (13069, 'square', U&'\+0030AB\+0030ED\+0030EA\+0030FC'),
  (13070, 'square', U&'\+0030AC\+0030ED\+0030F3'),
  (13071, 'square', U&'\+0030AC\+0030F3\+0030DE'),
  (13072, 'square', U&'\+0030AE\+0030AC'),
  (13073, 'square', U&'\+0030AE\+0030CB\+0030FC'),
  (13074, 'square', U&'\+0030AD\+0030E5\+0030EA\+0030FC'),
  (13075, 'square', U&'\+0030AE\+0030EB\+0030C0\+0030FC'),
  (13076, 'square', U&'\+0030AD\+0030ED'),
  (13077, 'square', U&'\+0030AD\+0030ED\+0030B0\+0030E9\+0030E0'),
  (13078, 'square', U&'\+0030AD\+0030ED\+0030E1\+0030FC\+0030C8\+0030EB'),
  (13079, 'square', U&'\+0030AD\+0030ED\+0030EF\+0030C3\+0030C8'),
  (13080, 'square', U&'\+0030B0\+0030E9\+0030E0'),
  (13081, 'square', U&'\+0030B0\+0030E9\+0030E0\+0030C8\+0030F3'),
  (13082, 'square', U&'\+0030AF\+0030EB\+0030BC\+0030A4\+0030ED'),
  (13083, 'square', U&'\+0030AF\+0030ED\+0030FC\+0030CD'),
  (13084, 'square', U&'\+0030B1\+0030FC\+0030B9'),
  (13085, 'square', U&'\+0030B3\+0030EB\+0030CA'),
  (13086, 'square', U&'\+0030B3\+0030FC\+0030DD'),
  (13087, 'square', U&'\+0030B5\+0030A4\+0030AF\+0030EB'),
  (13088, 'square', U&'\+0030B5\+0030F3\+0030C1\+0030FC\+0030E0'),
  (13089, 'square', U&'\+0030B7\+0030EA\+0030F3\+0030B0'),
  (13090, 'square', U&'\+0030BB\+0030F3\+0030C1'),
  (13091, 'square', U&'\+0030BB\+0030F3\+0030C8'),
  (13092, 'square', U&'\+0030C0\+0030FC\+0030B9'),
  (13093, 'square', U&'\+0030C7\+0030B7'),
  (13094, 'square', U&'\+0030C9\+0030EB'),
  (13095, 'square', U&'\+0030C8\+0030F3'),
  (13096, 'square', U&'\+0030CA\+0030CE'),
  (13097, 'square', U&'\+0030CE\+0030C3\+0030C8'),
  (13098, 'square', U&'\+0030CF\+0030A4\+0030C4'),
  (13099, 'square', U&'\+0030D1\+0030FC\+0030BB\+0030F3\+0030C8'),
  (13100, 'square', U&'\+0030D1\+0030FC\+0030C4'),
  (13101, 'square', U&'\+0030D0\+0030FC\+0030EC\+0030EB'),
  (13102, 'square', U&'\+0030D4\+0030A2\+0030B9\+0030C8\+0030EB'),
  (13103, 'square', U&'\+0030D4\+0030AF\+0030EB'),
  (13104, 'square', U&'\+0030D4\+0030B3'),
  (13105, 'square', U&'\+0030D3\+0030EB'),
  (13106, 'square', U&'\+0030D5\+0030A1\+0030E9\+0030C3\+0030C9'),
  (13107, 'square', U&'\+0030D5\+0030A3\+0030FC\+0030C8'),
  (13108, 'square', U&'\+0030D6\+0030C3\+0030B7\+0030A7\+0030EB'),
  (13109, 'square', U&'\+0030D5\+0030E9\+0030F3'),
  (13110, 'square', U&'\+0030D8\+0030AF\+0030BF\+0030FC\+0030EB'),
  (13111, 'square', U&'\+0030DA\+0030BD'),
  (13112, 'square', U&'\+0030DA\+0030CB\+0030D2'),
  (13113, 'square', U&'\+0030D8\+0030EB\+0030C4'),
  (13114, 'square', U&'\+0030DA\+0030F3\+0030B9'),
  (13115, 'square', U&'\+0030DA\+0030FC\+0030B8'),
  (13116, 'square', U&'\+0030D9\+0030FC\+0030BF'),
  (13117, 'square', U&'\+0030DD\+0030A4\+0030F3\+0030C8'),
  (13118, 'square', U&'\+0030DC\+0030EB\+0030C8'),
  (13119, 'square', U&'\+0030DB\+0030F3'),
  (13120, 'square', U&'\+0030DD\+0030F3\+0030C9');
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (13121, 'square', U&'\+0030DB\+0030FC\+0030EB'),
  (13122, 'square', U&'\+0030DB\+0030FC\+0030F3'),
  (13123, 'square', U&'\+0030DE\+0030A4\+0030AF\+0030ED'),
  (13124, 'square', U&'\+0030DE\+0030A4\+0030EB'),
  (13125, 'square', U&'\+0030DE\+0030C3\+0030CF'),
  (13126, 'square', U&'\+0030DE\+0030EB\+0030AF'),
  (13127, 'square', U&'\+0030DE\+0030F3\+0030B7\+0030E7\+0030F3'),
  (13128, 'square', U&'\+0030DF\+0030AF\+0030ED\+0030F3'),
  (13129, 'square', U&'\+0030DF\+0030EA'),
  (13130, 'square', U&'\+0030DF\+0030EA\+0030D0\+0030FC\+0030EB'),
  (13131, 'square', U&'\+0030E1\+0030AC'),
  (13132, 'square', U&'\+0030E1\+0030AC\+0030C8\+0030F3'),
  (13133, 'square', U&'\+0030E1\+0030FC\+0030C8\+0030EB'),
  (13134, 'square', U&'\+0030E4\+0030FC\+0030C9'),
  (13135, 'square', U&'\+0030E4\+0030FC\+0030EB'),
  (13136, 'square', U&'\+0030E6\+0030A2\+0030F3'),
  (13137, 'square', U&'\+0030EA\+0030C3\+0030C8\+0030EB'),
  (13138, 'square', U&'\+0030EA\+0030E9'),
  (13139, 'square', U&'\+0030EB\+0030D4\+0030FC'),
  (13140, 'square', U&'\+0030EB\+0030FC\+0030D6\+0030EB'),
  (13141, 'square', U&'\+0030EC\+0030E0'),
  (13142, 'square', U&'\+0030EC\+0030F3\+0030C8\+0030B2\+0030F3'),
  (13143, 'square', U&'\+0030EF\+0030C3\+0030C8'),
  (13144, 'compat', U&'\+000030\+0070B9'),
  (13145, 'compat', U&'\+000031\+0070B9'),
  (13146, 'compat', U&'\+000032\+0070B9'),
  (13147, 'compat', U&'\+000033\+0070B9'),
  (13148, 'compat', U&'\+000034\+0070B9'),
  (13149, 'compat', U&'\+000035\+0070B9'),
  (13150, 'compat', U&'\+000036\+0070B9'),
  (13151, 'compat', U&'\+000037\+0070B9'),
  (13152, 'compat', U&'\+000038\+0070B9'),
  (13153, 'compat', U&'\+000039\+0070B9'),
  (13154, 'compat', U&'\+000031\+000030\+0070B9'),
  (13155, 'compat', U&'\+000031\+000031\+0070B9'),
  (13156, 'compat', U&'\+000031\+000032\+0070B9'),
  (13157, 'compat', U&'\+000031\+000033\+0070B9'),
  (13158, 'compat', U&'\+000031\+000034\+0070B9'),
  (13159, 'compat', U&'\+000031\+000035\+0070B9'),
  (13160, 'compat', U&'\+000031\+000036\+0070B9'),
  (13161, 'compat', U&'\+000031\+000037\+0070B9'),
  (13162, 'compat', U&'\+000031\+000038\+0070B9'),
  (13163, 'compat', U&'\+000031\+000039\+0070B9'),
  (13164, 'compat', U&'\+000032\+000030\+0070B9'),
  (13165, 'compat', U&'\+000032\+000031\+0070B9'),
  (13166, 'compat', U&'\+000032\+000032\+0070B9'),
  (13167, 'compat', U&'\+000032\+000033\+0070B9'),
  (13168, 'compat', U&'\+000032\+000034\+0070B9'),
  (13169, 'square', U&'\+000068\+000050\+000061'),
  (13170, 'square', U&'\+000064\+000061'),
  (13171, 'square', U&'\+000041\+000055'),
  (13172, 'square', U&'\+000062\+000061\+000072'),
  (13173, 'square', U&'\+00006F\+000056'),
  (13174, 'square', U&'\+000070\+000063'),
  (13175, 'square', U&'\+000064\+00006D'),
  (13176, 'square', U&'\+000064\+00006D\+000032'),
  (13177, 'square', U&'\+000064\+00006D\+000033'),
  (13178, 'square', U&'\+000049\+000055'),
  (13179, 'square', U&'\+005E73\+006210'),
  (13180, 'square', U&'\+00662D\+00548C'),
  (13181, 'square', U&'\+005927\+006B63'),
  (13182, 'square', U&'\+00660E\+006CBB'),
  (13183, 'square', U&'\+00682A\+005F0F\+004F1A\+00793E'),
  (13184, 'square', U&'\+000070\+000041'),
  (13185, 'square', U&'\+00006E\+000041'),
  (13186, 'square', U&'\+0003BC\+000041'),
  (13187, 'square', U&'\+00006D\+000041'),
  (13188, 'square', U&'\+00006B\+000041'),
  (13189, 'square', U&'\+00004B\+000042'),
  (13190, 'square', U&'\+00004D\+000042'),
  (13191, 'square', U&'\+000047\+000042'),
  (13192, 'square', U&'\+000063\+000061\+00006C'),
  (13193, 'square', U&'\+00006B\+000063\+000061\+00006C'),
  (13194, 'square', U&'\+000070\+000046'),
  (13195, 'square', U&'\+00006E\+000046'),
  (13196, 'square', U&'\+0003BC\+000046'),
  (13197, 'square', U&'\+0003BC\+000067'),
  (13198, 'square', U&'\+00006D\+000067'),
  (13199, 'square', U&'\+00006B\+000067'),
  (13200, 'square', U&'\+000048\+00007A'),
  (13201, 'square', U&'\+00006B\+000048\+00007A'),
  (13202, 'square', U&'\+00004D\+000048\+00007A'),
  (13203, 'square', U&'\+000047\+000048\+00007A'),
  (13204, 'square', U&'\+000054\+000048\+00007A'),
  (13205, 'square', U&'\+0003BC\+002113'),
  (13206, 'square', U&'\+00006D\+002113'),
  (13207, 'square', U&'\+000064\+002113'),
  (13208, 'square', U&'\+00006B\+002113'),
  (13209, 'square', U&'\+000066\+00006D'),
  (13210, 'square', U&'\+00006E\+00006D'),
  (13211, 'square', U&'\+0003BC\+00006D'),
  (13212, 'square', U&'\+00006D\+00006D'),
  (13213, 'square', U&'\+000063\+00006D'),
  (13214, 'square', U&'\+00006B\+00006D'),
  (13215, 'square', U&'\+00006D\+00006D\+000032'),
  (13216, 'square', U&'\+000063\+00006D\+000032'),
  (13217, 'square', U&'\+00006D\+000032'),
  (13218, 'square', U&'\+00006B\+00006D\+000032'),
  (13219, 'square', U&'\+00006D\+00006D\+000033'),
  (13220, 'square', U&'\+000063\+00006D\+000033'),
  (13221, 'square', U&'\+00006D\+000033'),
  (13222, 'square', U&'\+00006B\+00006D\+000033'),
  (13223, 'square', U&'\+00006D\+002215\+000073'),
  (13224, 'square', U&'\+00006D\+002215\+000073\+000032'),
  (13225, 'square', U&'\+000050\+000061'),
  (13226, 'square', U&'\+00006B\+000050\+000061'),
  (13227, 'square', U&'\+00004D\+000050\+000061'),
  (13228, 'square', U&'\+000047\+000050\+000061'),
  (13229, 'square', U&'\+000072\+000061\+000064'),
  (13230, 'square', U&'\+000072\+000061\+000064\+002215\+000073'),
  (13231, 'square', U&'\+000072\+000061\+000064\+002215\+000073\+000032'),
  (13232, 'square', U&'\+000070\+000073'),
  (13233, 'square', U&'\+00006E\+000073'),
  (13234, 'square', U&'\+0003BC\+000073'),
  (13235, 'square', U&'\+00006D\+000073'),
  (13236, 'square', U&'\+000070\+000056'),
  (13237, 'square', U&'\+00006E\+000056'),
  (13238, 'square', U&'\+0003BC\+000056'),
  (13239, 'square', U&'\+00006D\+000056'),
  (13240, 'square', U&'\+00006B\+000056'),
  (13241, 'square', U&'\+00004D\+000056'),
  (13242, 'square', U&'\+000070\+000057'),
  (13243, 'square', U&'\+00006E\+000057'),
  (13244, 'square', U&'\+0003BC\+000057'),
  (13245, 'square', U&'\+00006D\+000057'),
  (13246, 'square', U&'\+00006B\+000057'),
  (13247, 'square', U&'\+00004D\+000057'),
  (13248, 'square', U&'\+00006B\+0003A9'),
  (13249, 'square', U&'\+00004D\+0003A9'),
  (13250, 'square', U&'\+000061\+00002E\+00006D\+00002E'),
  (13251, 'square', U&'\+000042\+000071'),
  (13252, 'square', U&'\+000063\+000063'),
  (13253, 'square', U&'\+000063\+000064'),
  (13254, 'square', U&'\+000043\+002215\+00006B\+000067'),
  (13255, 'square', U&'\+000043\+00006F\+00002E'),
  (13256, 'square', U&'\+000064\+000042'),
  (13257, 'square', U&'\+000047\+000079'),
  (13258, 'square', U&'\+000068\+000061'),
  (13259, 'square', U&'\+000048\+000050'),
  (13260, 'square', U&'\+000069\+00006E'),
  (13261, 'square', U&'\+00004B\+00004B'),
  (13262, 'square', U&'\+00004B\+00004D'),
  (13263, 'square', U&'\+00006B\+000074'),
  (13264, 'square', U&'\+00006C\+00006D'),
  (13265, 'square', U&'\+00006C\+00006E'),
  (13266, 'square', U&'\+00006C\+00006F\+000067'),
  (13267, 'square', U&'\+00006C\+000078'),
  (13268, 'square', U&'\+00006D\+000062'),
  (13269, 'square', U&'\+00006D\+000069\+00006C'),
  (13270, 'square', U&'\+00006D\+00006F\+00006C'),
  (13271, 'square', U&'\+000050\+000048'),
  (13272, 'square', U&'\+000070\+00002E\+00006D\+00002E'),
  (13273, 'square', U&'\+000050\+000050\+00004D'),
  (13274, 'square', U&'\+000050\+000052'),
  (13275, 'square', U&'\+000073\+000072'),
  (13276, 'square', U&'\+000053\+000076'),
  (13277, 'square', U&'\+000057\+000062'),
  (13278, 'square', U&'\+000056\+002215\+00006D'),
  (13279, 'square', U&'\+000041\+002215\+00006D'),
  (13280, 'compat', U&'\+000031\+0065E5'),
  (13281, 'compat', U&'\+000032\+0065E5'),
  (13282, 'compat', U&'\+000033\+0065E5'),
  (13283, 'compat', U&'\+000034\+0065E5'),
  (13284, 'compat', U&'\+000035\+0065E5'),
  (13285, 'compat', U&'\+000036\+0065E5'),
  (13286, 'compat', U&'\+000037\+0065E5'),
  (13287, 'compat', U&'\+000038\+0065E5'),
  (13288, 'compat', U&'\+000039\+0065E5'),
  (13289, 'compat', U&'\+000031\+000030\+0065E5'),
  (13290, 'compat', U&'\+000031\+000031\+0065E5'),
  (13291, 'compat', U&'\+000031\+000032\+0065E5'),
  (13292, 'compat', U&'\+000031\+000033\+0065E5'),
  (13293, 'compat', U&'\+000031\+000034\+0065E5'),
  (13294, 'compat', U&'\+000031\+000035\+0065E5'),
  (13295, 'compat', U&'\+000031\+000036\+0065E5'),
  (13296, 'compat', U&'\+000031\+000037\+0065E5'),
  (13297, 'compat', U&'\+000031\+000038\+0065E5'),
  (13298, 'compat', U&'\+000031\+000039\+0065E5'),
  (13299, 'compat', U&'\+000032\+000030\+0065E5'),
  (13300, 'compat', U&'\+000032\+000031\+0065E5'),
  (13301, 'compat', U&'\+000032\+000032\+0065E5'),
  (13302, 'compat', U&'\+000032\+000033\+0065E5'),
  (13303, 'compat', U&'\+000032\+000034\+0065E5'),
  (13304, 'compat', U&'\+000032\+000035\+0065E5'),
  (13305, 'compat', U&'\+000032\+000036\+0065E5'),
  (13306, 'compat', U&'\+000032\+000037\+0065E5'),
  (13307, 'compat', U&'\+000032\+000038\+0065E5'),
  (13308, 'compat', U&'\+000032\+000039\+0065E5'),
  (13309, 'compat', U&'\+000033\+000030\+0065E5'),
  (13310, 'compat', U&'\+000033\+000031\+0065E5'),
  (13311, 'square', U&'\+000067\+000061\+00006C'),
  (63744, 'cjk', U&'\+008C48'),
  (63745, 'cjk', U&'\+0066F4'),
  (63746, 'cjk', U&'\+008ECA'),
  (63747, 'cjk', U&'\+008CC8'),
  (63748, 'cjk', U&'\+006ED1'),
  (63749, 'cjk', U&'\+004E32'),
  (63750, 'cjk', U&'\+0053E5'),
  (63751, 'cjk', U&'\+009F9C'),
  (63752, 'cjk', U&'\+009F9C'),
  (63753, 'cjk', U&'\+005951'),
  (63754, 'cjk', U&'\+0091D1'),
  (63755, 'cjk', U&'\+005587'),
  (63756, 'cjk', U&'\+005948'),
  (63757, 'cjk', U&'\+0061F6'),
  (63758, 'cjk', U&'\+007669'),
  (63759, 'cjk', U&'\+007F85'),
  (63760, 'cjk', U&'\+00863F'),
  (63761, 'cjk', U&'\+0087BA'),
  (63762, 'cjk', U&'\+0088F8'),
  (63763, 'cjk', U&'\+00908F'),
  (63764, 'cjk', U&'\+006A02'),
  (63765, 'cjk', U&'\+006D1B'),
  (63766, 'cjk', U&'\+0070D9'),
  (63767, 'cjk', U&'\+0073DE'),
  (63768, 'cjk', U&'\+00843D'),
  (63769, 'cjk', U&'\+00916A'),
  (63770, 'cjk', U&'\+0099F1'),
  (63771, 'cjk', U&'\+004E82'),
  (63772, 'cjk', U&'\+005375'),
  (63773, 'cjk', U&'\+006B04'),
  (63774, 'cjk', U&'\+00721B'),
  (63775, 'cjk', U&'\+00862D'),
  (63776, 'cjk', U&'\+009E1E'),
  (63777, 'cjk', U&'\+005D50'),
  (63778, 'cjk', U&'\+006FEB'),
  (63779, 'cjk', U&'\+0085CD'),
  (63780, 'cjk', U&'\+008964'),
  (63781, 'cjk', U&'\+0062C9'),
  (63782, 'cjk', U&'\+0081D8'),
  (63783, 'cjk', U&'\+00881F'),
  (63784, 'cjk', U&'\+005ECA'),
  (63785, 'cjk', U&'\+006717'),
  (63786, 'cjk', U&'\+006D6A'),
  (63787, 'cjk', U&'\+0072FC'),
  (63788, 'cjk', U&'\+0090CE'),
  (63789, 'cjk', U&'\+004F86'),
  (63790, 'cjk', U&'\+0051B7'),
  (63791, 'cjk', U&'\+0052DE'),
  (63792, 'cjk', U&'\+0064C4'),
  (63793, 'cjk', U&'\+006AD3'),
  (63794, 'cjk', U&'\+007210'),
  (63795, 'cjk', U&'\+0076E7'),
  (63796, 'cjk', U&'\+008001'),
  (63797, 'cjk', U&'\+008606'),
  (63798, 'cjk', U&'\+00865C'),
  (63799, 'cjk', U&'\+008DEF'),
  (63800, 'cjk', U&'\+009732'),
  (63801, 'cjk', U&'\+009B6F'),
  (63802, 'cjk', U&'\+009DFA'),
  (63803, 'cjk', U&'\+00788C'),
  (63804, 'cjk', U&'\+00797F'),
  (63805, 'cjk', U&'\+007DA0'),
  (63806, 'cjk', U&'\+0083C9'),
  (63807, 'cjk', U&'\+009304'),
  (63808, 'cjk', U&'\+009E7F'),
  (63809, 'cjk', U&'\+008AD6'),
  (63810, 'cjk', U&'\+0058DF'),
  (63811, 'cjk', U&'\+005F04'),
  (63812, 'cjk', U&'\+007C60'),
  (63813, 'cjk', U&'\+00807E'),
  (63814, 'cjk', U&'\+007262'),
  (63815, 'cjk', U&'\+0078CA'),
  (63816, 'cjk', U&'\+008CC2'),
  (63817, 'cjk', U&'\+0096F7'),
  (63818, 'cjk', U&'\+0058D8'),
  (63819, 'cjk', U&'\+005C62'),
  (63820, 'cjk', U&'\+006A13'),
  (63821, 'cjk', U&'\+006DDA'),
  (63822, 'cjk', U&'\+006F0F'),
  (63823, 'cjk', U&'\+007D2F'),
  (63824, 'cjk', U&'\+007E37'),
  (63825, 'cjk', U&'\+00964B'),
  (63826, 'cjk', U&'\+0052D2'),
  (63827, 'cjk', U&'\+00808B'),
  (63828, 'cjk', U&'\+0051DC'),
  (63829, 'cjk', U&'\+0051CC'),
  (63830, 'cjk', U&'\+007A1C'),
  (63831, 'cjk', U&'\+007DBE'),
  (63832, 'cjk', U&'\+0083F1'),
  (63833, 'cjk', U&'\+009675'),
  (63834, 'cjk', U&'\+008B80'),
  (63835, 'cjk', U&'\+0062CF'),
  (63836, 'cjk', U&'\+006A02'),
  (63837, 'cjk', U&'\+008AFE'),
  (63838, 'cjk', U&'\+004E39'),
  (63839, 'cjk', U&'\+005BE7'),
  (63840, 'cjk', U&'\+006012'),
  (63841, 'cjk', U&'\+007387'),
  (63842, 'cjk', U&'\+007570'),
  (63843, 'cjk', U&'\+005317'),
  (63844, 'cjk', U&'\+0078FB'),
  (63845, 'cjk', U&'\+004FBF'),
  (63846, 'cjk', U&'\+005FA9'),
  (63847, 'cjk', U&'\+004E0D'),
  (63848, 'cjk', U&'\+006CCC'),
  (63849, 'cjk', U&'\+006578'),
  (63850, 'cjk', U&'\+007D22'),
  (63851, 'cjk', U&'\+0053C3'),
  (63852, 'cjk', U&'\+00585E');
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (63853, 'cjk', U&'\+007701'),
  (63854, 'cjk', U&'\+008449'),
  (63855, 'cjk', U&'\+008AAA'),
  (63856, 'cjk', U&'\+006BBA'),
  (63857, 'cjk', U&'\+008FB0'),
  (63858, 'cjk', U&'\+006C88'),
  (63859, 'cjk', U&'\+0062FE'),
  (63860, 'cjk', U&'\+0082E5'),
  (63861, 'cjk', U&'\+0063A0'),
  (63862, 'cjk', U&'\+007565'),
  (63863, 'cjk', U&'\+004EAE'),
  (63864, 'cjk', U&'\+005169'),
  (63865, 'cjk', U&'\+0051C9'),
  (63866, 'cjk', U&'\+006881'),
  (63867, 'cjk', U&'\+007CE7'),
  (63868, 'cjk', U&'\+00826F'),
  (63869, 'cjk', U&'\+008AD2'),
  (63870, 'cjk', U&'\+0091CF'),
  (63871, 'cjk', U&'\+0052F5'),
  (63872, 'cjk', U&'\+005442'),
  (63873, 'cjk', U&'\+005973'),
  (63874, 'cjk', U&'\+005EEC'),
  (63875, 'cjk', U&'\+0065C5'),
  (63876, 'cjk', U&'\+006FFE'),
  (63877, 'cjk', U&'\+00792A'),
  (63878, 'cjk', U&'\+0095AD'),
  (63879, 'cjk', U&'\+009A6A'),
  (63880, 'cjk', U&'\+009E97'),
  (63881, 'cjk', U&'\+009ECE'),
  (63882, 'cjk', U&'\+00529B'),
  (63883, 'cjk', U&'\+0066C6'),
  (63884, 'cjk', U&'\+006B77'),
  (63885, 'cjk', U&'\+008F62'),
  (63886, 'cjk', U&'\+005E74'),
  (63887, 'cjk', U&'\+006190'),
  (63888, 'cjk', U&'\+006200'),
  (63889, 'cjk', U&'\+00649A'),
  (63890, 'cjk', U&'\+006F23'),
  (63891, 'cjk', U&'\+007149'),
  (63892, 'cjk', U&'\+007489'),
  (63893, 'cjk', U&'\+0079CA'),
  (63894, 'cjk', U&'\+007DF4'),
  (63895, 'cjk', U&'\+00806F'),
  (63896, 'cjk', U&'\+008F26'),
  (63897, 'cjk', U&'\+0084EE'),
  (63898, 'cjk', U&'\+009023'),
  (63899, 'cjk', U&'\+00934A'),
  (63900, 'cjk', U&'\+005217'),
  (63901, 'cjk', U&'\+0052A3'),
  (63902, 'cjk', U&'\+0054BD'),
  (63903, 'cjk', U&'\+0070C8'),
  (63904, 'cjk', U&'\+0088C2'),
  (63905, 'cjk', U&'\+008AAA'),
  (63906, 'cjk', U&'\+005EC9'),
  (63907, 'cjk', U&'\+005FF5'),
  (63908, 'cjk', U&'\+00637B'),
  (63909, 'cjk', U&'\+006BAE'),
  (63910, 'cjk', U&'\+007C3E'),
  (63911, 'cjk', U&'\+007375'),
  (63912, 'cjk', U&'\+004EE4'),
  (63913, 'cjk', U&'\+0056F9'),
  (63914, 'cjk', U&'\+005BE7'),
  (63915, 'cjk', U&'\+005DBA'),
  (63916, 'cjk', U&'\+00601C'),
  (63917, 'cjk', U&'\+0073B2'),
  (63918, 'cjk', U&'\+007469'),
  (63919, 'cjk', U&'\+007F9A'),
  (63920, 'cjk', U&'\+008046'),
  (63921, 'cjk', U&'\+009234'),
  (63922, 'cjk', U&'\+0096F6'),
  (63923, 'cjk', U&'\+009748'),
  (63924, 'cjk', U&'\+009818'),
  (63925, 'cjk', U&'\+004F8B'),
  (63926, 'cjk', U&'\+0079AE'),
  (63927, 'cjk', U&'\+0091B4'),
  (63928, 'cjk', U&'\+0096B8'),
  (63929, 'cjk', U&'\+0060E1'),
  (63930, 'cjk', U&'\+004E86'),
  (63931, 'cjk', U&'\+0050DA'),
  (63932, 'cjk', U&'\+005BEE'),
  (63933, 'cjk', U&'\+005C3F'),
  (63934, 'cjk', U&'\+006599'),
  (63935, 'cjk', U&'\+006A02'),
  (63936, 'cjk', U&'\+0071CE'),
  (63937, 'cjk', U&'\+007642'),
  (63938, 'cjk', U&'\+0084FC'),
  (63939, 'cjk', U&'\+00907C'),
  (63940, 'cjk', U&'\+009F8D'),
  (63941, 'cjk', U&'\+006688'),
  (63942, 'cjk', U&'\+00962E'),
  (63943, 'cjk', U&'\+005289'),
  (63944, 'cjk', U&'\+00677B'),
  (63945, 'cjk', U&'\+0067F3'),
  (63946, 'cjk', U&'\+006D41'),
  (63947, 'cjk', U&'\+006E9C'),
  (63948, 'cjk', U&'\+007409'),
  (63949, 'cjk', U&'\+007559'),
  (63950, 'cjk', U&'\+00786B'),
  (63951, 'cjk', U&'\+007D10'),
  (63952, 'cjk', U&'\+00985E'),
  (63953, 'cjk', U&'\+00516D'),
  (63954, 'cjk', U&'\+00622E'),
  (63955, 'cjk', U&'\+009678'),
  (63956, 'cjk', U&'\+00502B'),
  (63957, 'cjk', U&'\+005D19'),
  (63958, 'cjk', U&'\+006DEA'),
  (63959, 'cjk', U&'\+008F2A'),
  (63960, 'cjk', U&'\+005F8B'),
  (63961, 'cjk', U&'\+006144'),
  (63962, 'cjk', U&'\+006817'),
  (63963, 'cjk', U&'\+007387'),
  (63964, 'cjk', U&'\+009686'),
  (63965, 'cjk', U&'\+005229'),
  (63966, 'cjk', U&'\+00540F'),
  (63967, 'cjk', U&'\+005C65'),
  (63968, 'cjk', U&'\+006613'),
  (63969, 'cjk', U&'\+00674E'),
  (63970, 'cjk', U&'\+0068A8'),
  (63971, 'cjk', U&'\+006CE5'),
  (63972, 'cjk', U&'\+007406'),
  (63973, 'cjk', U&'\+0075E2'),
  (63974, 'cjk', U&'\+007F79'),
  (63975, 'cjk', U&'\+0088CF'),
  (63976, 'cjk', U&'\+0088E1'),
  (63977, 'cjk', U&'\+0091CC'),
  (63978, 'cjk', U&'\+0096E2'),
  (63979, 'cjk', U&'\+00533F'),
  (63980, 'cjk', U&'\+006EBA'),
  (63981, 'cjk', U&'\+00541D'),
  (63982, 'cjk', U&'\+0071D0'),
  (63983, 'cjk', U&'\+007498'),
  (63984, 'cjk', U&'\+0085FA'),
  (63985, 'cjk', U&'\+0096A3'),
  (63986, 'cjk', U&'\+009C57'),
  (63987, 'cjk', U&'\+009E9F'),
  (63988, 'cjk', U&'\+006797'),
  (63989, 'cjk', U&'\+006DCB'),
  (63990, 'cjk', U&'\+0081E8'),
  (63991, 'cjk', U&'\+007ACB'),
  (63992, 'cjk', U&'\+007B20'),
  (63993, 'cjk', U&'\+007C92'),
  (63994, 'cjk', U&'\+0072C0'),
  (63995, 'cjk', U&'\+007099'),
  (63996, 'cjk', U&'\+008B58'),
  (63997, 'cjk', U&'\+004EC0'),
  (63998, 'cjk', U&'\+008336'),
  (63999, 'cjk', U&'\+00523A'),
  (64000, 'cjk', U&'\+005207'),
  (64001, 'cjk', U&'\+005EA6'),
  (64002, 'cjk', U&'\+0062D3'),
  (64003, 'cjk', U&'\+007CD6'),
  (64004, 'cjk', U&'\+005B85'),
  (64005, 'cjk', U&'\+006D1E'),
  (64006, 'cjk', U&'\+0066B4'),
  (64007, 'cjk', U&'\+008F3B'),
  (64008, 'cjk', U&'\+00884C'),
  (64009, 'cjk', U&'\+00964D'),
  (64010, 'cjk', U&'\+00898B'),
  (64011, 'cjk', U&'\+005ED3'),
  (64012, 'cjk', U&'\+005140'),
  (64013, 'cjk', U&'\+0055C0'),
  (64016, 'cjk', U&'\+00585A'),
  (64018, 'cjk', U&'\+006674'),
  (64021, 'cjk', U&'\+0051DE'),
  (64022, 'cjk', U&'\+00732A'),
  (64023, 'cjk', U&'\+0076CA'),
  (64024, 'cjk', U&'\+00793C'),
  (64025, 'cjk', U&'\+00795E'),
  (64026, 'cjk', U&'\+007965'),
  (64027, 'cjk', U&'\+00798F'),
  (64028, 'cjk', U&'\+009756'),
  (64029, 'cjk', U&'\+007CBE'),
  (64030, 'cjk', U&'\+007FBD'),
  (64032, 'cjk', U&'\+008612'),
  (64034, 'cjk', U&'\+008AF8'),
  (64037, 'cjk', U&'\+009038'),
  (64038, 'cjk', U&'\+0090FD'),
  (64042, 'cjk', U&'\+0098EF'),
  (64043, 'cjk', U&'\+0098FC'),
  (64044, 'cjk', U&'\+009928'),
  (64045, 'cjk', U&'\+009DB4'),
  (64046, 'cjk', U&'\+0090DE'),
  (64047, 'cjk', U&'\+0096B7'),
  (64048, 'cjk', U&'\+004FAE'),
  (64049, 'cjk', U&'\+0050E7'),
  (64050, 'cjk', U&'\+00514D'),
  (64051, 'cjk', U&'\+0052C9'),
  (64052, 'cjk', U&'\+0052E4'),
  (64053, 'cjk', U&'\+005351'),
  (64054, 'cjk', U&'\+00559D'),
  (64055, 'cjk', U&'\+005606'),
  (64056, 'cjk', U&'\+005668'),
  (64057, 'cjk', U&'\+005840'),
  (64058, 'cjk', U&'\+0058A8'),
  (64059, 'cjk', U&'\+005C64'),
  (64060, 'cjk', U&'\+005C6E'),
  (64061, 'cjk', U&'\+006094'),
  (64062, 'cjk', U&'\+006168'),
  (64063, 'cjk', U&'\+00618E'),
  (64064, 'cjk', U&'\+0061F2'),
  (64065, 'cjk', U&'\+00654F'),
  (64066, 'cjk', U&'\+0065E2'),
  (64067, 'cjk', U&'\+006691'),
  (64068, 'cjk', U&'\+006885'),
  (64069, 'cjk', U&'\+006D77'),
  (64070, 'cjk', U&'\+006E1A'),
  (64071, 'cjk', U&'\+006F22'),
  (64072, 'cjk', U&'\+00716E'),
  (64073, 'cjk', U&'\+00722B'),
  (64074, 'cjk', U&'\+007422'),
  (64075, 'cjk', U&'\+007891'),
  (64076, 'cjk', U&'\+00793E'),
  (64077, 'cjk', U&'\+007949'),
  (64078, 'cjk', U&'\+007948'),
  (64079, 'cjk', U&'\+007950'),
  (64080, 'cjk', U&'\+007956'),
  (64081, 'cjk', U&'\+00795D'),
  (64082, 'cjk', U&'\+00798D'),
  (64083, 'cjk', U&'\+00798E'),
  (64084, 'cjk', U&'\+007A40'),
  (64085, 'cjk', U&'\+007A81'),
  (64086, 'cjk', U&'\+007BC0'),
  (64087, 'cjk', U&'\+007DF4'),
  (64088, 'cjk', U&'\+007E09'),
  (64089, 'cjk', U&'\+007E41'),
  (64090, 'cjk', U&'\+007F72'),
  (64091, 'cjk', U&'\+008005'),
  (64092, 'cjk', U&'\+0081ED'),
  (64093, 'cjk', U&'\+008279'),
  (64094, 'cjk', U&'\+008279'),
  (64095, 'cjk', U&'\+008457'),
  (64096, 'cjk', U&'\+008910'),
  (64097, 'cjk', U&'\+008996'),
  (64098, 'cjk', U&'\+008B01'),
  (64099, 'cjk', U&'\+008B39'),
  (64100, 'cjk', U&'\+008CD3'),
  (64101, 'cjk', U&'\+008D08'),
  (64102, 'cjk', U&'\+008FB6'),
  (64103, 'cjk', U&'\+009038'),
  (64104, 'cjk', U&'\+0096E3'),
  (64105, 'cjk', U&'\+0097FF'),
  (64106, 'cjk', U&'\+00983B'),
  (64107, 'cjk', U&'\+006075'),
  (64108, 'cjk', U&'\+0242EE'),
  (64109, 'cjk', U&'\+008218'),
  (64112, 'cjk', U&'\+004E26'),
  (64113, 'cjk', U&'\+0051B5'),
  (64114, 'cjk', U&'\+005168'),
  (64115, 'cjk', U&'\+004F80'),
  (64116, 'cjk', U&'\+005145'),
  (64117, 'cjk', U&'\+005180'),
  (64118, 'cjk', U&'\+0052C7'),
  (64119, 'cjk', U&'\+0052FA'),
  (64120, 'cjk', U&'\+00559D'),
  (64121, 'cjk', U&'\+005555'),
  (64122, 'cjk', U&'\+005599'),
  (64123, 'cjk', U&'\+0055E2'),
  (64124, 'cjk', U&'\+00585A'),
  (64125, 'cjk', U&'\+0058B3'),
  (64126, 'cjk', U&'\+005944'),
  (64127, 'cjk', U&'\+005954'),
  (64128, 'cjk', U&'\+005A62'),
  (64129, 'cjk', U&'\+005B28'),
  (64130, 'cjk', U&'\+005ED2'),
  (64131, 'cjk', U&'\+005ED9'),
  (64132, 'cjk', U&'\+005F69'),
  (64133, 'cjk', U&'\+005FAD'),
  (64134, 'cjk', U&'\+0060D8'),
  (64135, 'cjk', U&'\+00614E'),
  (64136, 'cjk', U&'\+006108'),
  (64137, 'cjk', U&'\+00618E'),
  (64138, 'cjk', U&'\+006160'),
  (64139, 'cjk', U&'\+0061F2'),
  (64140, 'cjk', U&'\+006234'),
  (64141, 'cjk', U&'\+0063C4'),
  (64142, 'cjk', U&'\+00641C'),
  (64143, 'cjk', U&'\+006452'),
  (64144, 'cjk', U&'\+006556'),
  (64145, 'cjk', U&'\+006674'),
  (64146, 'cjk', U&'\+006717'),
  (64147, 'cjk', U&'\+00671B'),
  (64148, 'cjk', U&'\+006756'),
  (64149, 'cjk', U&'\+006B79'),
  (64150, 'cjk', U&'\+006BBA'),
  (64151, 'cjk', U&'\+006D41'),
  (64152, 'cjk', U&'\+006EDB'),
  (64153, 'cjk', U&'\+006ECB'),
  (64154, 'cjk', U&'\+006F22'),
  (64155, 'cjk', U&'\+00701E'),
  (64156, 'cjk', U&'\+00716E'),
  (64157, 'cjk', U&'\+0077A7'),
  (64158, 'cjk', U&'\+007235'),
  (64159, 'cjk', U&'\+0072AF'),
  (64160, 'cjk', U&'\+00732A'),
  (64161, 'cjk', U&'\+007471'),
  (64162, 'cjk', U&'\+007506'),
  (64163, 'cjk', U&'\+00753B'),
  (64164, 'cjk', U&'\+00761D'),
  (64165, 'cjk', U&'\+00761F'),
  (64166, 'cjk', U&'\+0076CA');
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (64167, 'cjk', U&'\+0076DB'),
  (64168, 'cjk', U&'\+0076F4'),
  (64169, 'cjk', U&'\+00774A'),
  (64170, 'cjk', U&'\+007740'),
  (64171, 'cjk', U&'\+0078CC'),
  (64172, 'cjk', U&'\+007AB1'),
  (64173, 'cjk', U&'\+007BC0'),
  (64174, 'cjk', U&'\+007C7B'),
  (64175, 'cjk', U&'\+007D5B'),
  (64176, 'cjk', U&'\+007DF4'),
  (64177, 'cjk', U&'\+007F3E'),
  (64178, 'cjk', U&'\+008005'),
  (64179, 'cjk', U&'\+008352'),
  (64180, 'cjk', U&'\+0083EF'),
  (64181, 'cjk', U&'\+008779'),
  (64182, 'cjk', U&'\+008941'),
  (64183, 'cjk', U&'\+008986'),
  (64184, 'cjk', U&'\+008996'),
  (64185, 'cjk', U&'\+008ABF'),
  (64186, 'cjk', U&'\+008AF8'),
  (64187, 'cjk', U&'\+008ACB'),
  (64188, 'cjk', U&'\+008B01'),
  (64189, 'cjk', U&'\+008AFE'),
  (64190, 'cjk', U&'\+008AED'),
  (64191, 'cjk', U&'\+008B39'),
  (64192, 'cjk', U&'\+008B8A'),
  (64193, 'cjk', U&'\+008D08'),
  (64194, 'cjk', U&'\+008F38'),
  (64195, 'cjk', U&'\+009072'),
  (64196, 'cjk', U&'\+009199'),
  (64197, 'cjk', U&'\+009276'),
  (64198, 'cjk', U&'\+00967C'),
  (64199, 'cjk', U&'\+0096E3'),
  (64200, 'cjk', U&'\+009756'),
  (64201, 'cjk', U&'\+0097DB'),
  (64202, 'cjk', U&'\+0097FF'),
  (64203, 'cjk', U&'\+00980B'),
  (64204, 'cjk', U&'\+00983B'),
  (64205, 'cjk', U&'\+009B12'),
  (64206, 'cjk', U&'\+009F9C'),
  (64207, 'cjk', U&'\+02284A'),
  (64208, 'cjk', U&'\+022844'),
  (64209, 'cjk', U&'\+0233D5'),
  (64210, 'cjk', U&'\+003B9D'),
  (64211, 'cjk', U&'\+004018'),
  (64212, 'cjk', U&'\+004039'),
  (64213, 'cjk', U&'\+025249'),
  (64214, 'cjk', U&'\+025CD0'),
  (64215, 'cjk', U&'\+027ED3'),
  (64216, 'cjk', U&'\+009F43'),
  (64217, 'cjk', U&'\+009F8E'),
  (64256, 'compat', U&'\+000066\+000066'),
  (64257, 'compat', U&'\+000066\+000069'),
  (64258, 'compat', U&'\+000066\+00006C'),
  (64259, 'compat', U&'\+000066\+000066\+000069'),
  (64260, 'compat', U&'\+000066\+000066\+00006C'),
  (64261, 'compat', U&'\+00017F\+000074'),
  (64262, 'compat', U&'\+000073\+000074'),
  (194560, 'cjk', U&'\+004E3D'),
  (194561, 'cjk', U&'\+004E38'),
  (194562, 'cjk', U&'\+004E41'),
  (194563, 'cjk', U&'\+020122'),
  (194564, 'cjk', U&'\+004F60'),
  (194565, 'cjk', U&'\+004FAE'),
  (194566, 'cjk', U&'\+004FBB'),
  (194567, 'cjk', U&'\+005002'),
  (194568, 'cjk', U&'\+00507A'),
  (194569, 'cjk', U&'\+005099'),
  (194570, 'cjk', U&'\+0050E7'),
  (194571, 'cjk', U&'\+0050CF'),
  (194572, 'cjk', U&'\+00349E'),
  (194573, 'cjk', U&'\+02063A'),
  (194574, 'cjk', U&'\+00514D'),
  (194575, 'cjk', U&'\+005154'),
  (194576, 'cjk', U&'\+005164'),
  (194577, 'cjk', U&'\+005177'),
  (194578, 'cjk', U&'\+02051C'),
  (194579, 'cjk', U&'\+0034B9'),
  (194580, 'cjk', U&'\+005167'),
  (194581, 'cjk', U&'\+00518D'),
  (194582, 'cjk', U&'\+02054B'),
  (194583, 'cjk', U&'\+005197'),
  (194584, 'cjk', U&'\+0051A4'),
  (194585, 'cjk', U&'\+004ECC'),
  (194586, 'cjk', U&'\+0051AC'),
  (194587, 'cjk', U&'\+0051B5'),
  (194588, 'cjk', U&'\+0291DF'),
  (194589, 'cjk', U&'\+0051F5'),
  (194590, 'cjk', U&'\+005203'),
  (194591, 'cjk', U&'\+0034DF'),
  (194592, 'cjk', U&'\+00523B'),
  (194593, 'cjk', U&'\+005246'),
  (194594, 'cjk', U&'\+005272'),
  (194595, 'cjk', U&'\+005277'),
  (194596, 'cjk', U&'\+003515'),
  (194597, 'cjk', U&'\+0052C7'),
  (194598, 'cjk', U&'\+0052C9'),
  (194599, 'cjk', U&'\+0052E4'),
  (194600, 'cjk', U&'\+0052FA'),
  (194601, 'cjk', U&'\+005305'),
  (194602, 'cjk', U&'\+005306'),
  (194603, 'cjk', U&'\+005317'),
  (194604, 'cjk', U&'\+005349'),
  (194605, 'cjk', U&'\+005351'),
  (194606, 'cjk', U&'\+00535A'),
  (194607, 'cjk', U&'\+005373'),
  (194608, 'cjk', U&'\+00537D'),
  (194609, 'cjk', U&'\+00537F'),
  (194610, 'cjk', U&'\+00537F'),
  (194611, 'cjk', U&'\+00537F'),
  (194612, 'cjk', U&'\+020A2C'),
  (194613, 'cjk', U&'\+007070'),
  (194614, 'cjk', U&'\+0053CA'),
  (194615, 'cjk', U&'\+0053DF'),
  (194616, 'cjk', U&'\+020B63'),
  (194617, 'cjk', U&'\+0053EB'),
  (194618, 'cjk', U&'\+0053F1'),
  (194619, 'cjk', U&'\+005406'),
  (194620, 'cjk', U&'\+00549E'),
  (194621, 'cjk', U&'\+005438'),
  (194622, 'cjk', U&'\+005448'),
  (194623, 'cjk', U&'\+005468'),
  (194624, 'cjk', U&'\+0054A2'),
  (194625, 'cjk', U&'\+0054F6'),
  (194626, 'cjk', U&'\+005510'),
  (194627, 'cjk', U&'\+005553'),
  (194628, 'cjk', U&'\+005563'),
  (194629, 'cjk', U&'\+005584'),
  (194630, 'cjk', U&'\+005584'),
  (194631, 'cjk', U&'\+005599'),
  (194632, 'cjk', U&'\+0055AB'),
  (194633, 'cjk', U&'\+0055B3'),
  (194634, 'cjk', U&'\+0055C2'),
  (194635, 'cjk', U&'\+005716'),
  (194636, 'cjk', U&'\+005606'),
  (194637, 'cjk', U&'\+005717'),
  (194638, 'cjk', U&'\+005651'),
  (194639, 'cjk', U&'\+005674'),
  (194640, 'cjk', U&'\+005207'),
  (194641, 'cjk', U&'\+0058EE'),
  (194642, 'cjk', U&'\+0057CE'),
  (194643, 'cjk', U&'\+0057F4'),
  (194644, 'cjk', U&'\+00580D'),
  (194645, 'cjk', U&'\+00578B'),
  (194646, 'cjk', U&'\+005832'),
  (194647, 'cjk', U&'\+005831'),
  (194648, 'cjk', U&'\+0058AC'),
  (194649, 'cjk', U&'\+0214E4'),
  (194650, 'cjk', U&'\+0058F2'),
  (194651, 'cjk', U&'\+0058F7'),
  (194652, 'cjk', U&'\+005906'),
  (194653, 'cjk', U&'\+00591A'),
  (194654, 'cjk', U&'\+005922'),
  (194655, 'cjk', U&'\+005962'),
  (194656, 'cjk', U&'\+0216A8'),
  (194657, 'cjk', U&'\+0216EA'),
  (194658, 'cjk', U&'\+0059EC'),
  (194659, 'cjk', U&'\+005A1B'),
  (194660, 'cjk', U&'\+005A27'),
  (194661, 'cjk', U&'\+0059D8'),
  (194662, 'cjk', U&'\+005A66'),
  (194663, 'cjk', U&'\+0036EE'),
  (194664, 'cjk', U&'\+0036FC'),
  (194665, 'cjk', U&'\+005B08'),
  (194666, 'cjk', U&'\+005B3E'),
  (194667, 'cjk', U&'\+005B3E'),
  (194668, 'cjk', U&'\+0219C8'),
  (194669, 'cjk', U&'\+005BC3'),
  (194670, 'cjk', U&'\+005BD8'),
  (194671, 'cjk', U&'\+005BE7'),
  (194672, 'cjk', U&'\+005BF3'),
  (194673, 'cjk', U&'\+021B18'),
  (194674, 'cjk', U&'\+005BFF'),
  (194675, 'cjk', U&'\+005C06'),
  (194676, 'cjk', U&'\+005F53'),
  (194677, 'cjk', U&'\+005C22'),
  (194678, 'cjk', U&'\+003781'),
  (194679, 'cjk', U&'\+005C60'),
  (194680, 'cjk', U&'\+005C6E'),
  (194681, 'cjk', U&'\+005CC0'),
  (194682, 'cjk', U&'\+005C8D'),
  (194683, 'cjk', U&'\+021DE4'),
  (194684, 'cjk', U&'\+005D43'),
  (194685, 'cjk', U&'\+021DE6'),
  (194686, 'cjk', U&'\+005D6E'),
  (194687, 'cjk', U&'\+005D6B'),
  (194688, 'cjk', U&'\+005D7C'),
  (194689, 'cjk', U&'\+005DE1'),
  (194690, 'cjk', U&'\+005DE2'),
  (194691, 'cjk', U&'\+00382F'),
  (194692, 'cjk', U&'\+005DFD'),
  (194693, 'cjk', U&'\+005E28'),
  (194694, 'cjk', U&'\+005E3D'),
  (194695, 'cjk', U&'\+005E69'),
  (194696, 'cjk', U&'\+003862'),
  (194697, 'cjk', U&'\+022183'),
  (194698, 'cjk', U&'\+00387C'),
  (194699, 'cjk', U&'\+005EB0'),
  (194700, 'cjk', U&'\+005EB3'),
  (194701, 'cjk', U&'\+005EB6'),
  (194702, 'cjk', U&'\+005ECA'),
  (194703, 'cjk', U&'\+02A392'),
  (194704, 'cjk', U&'\+005EFE'),
  (194705, 'cjk', U&'\+022331'),
  (194706, 'cjk', U&'\+022331'),
  (194707, 'cjk', U&'\+008201'),
  (194708, 'cjk', U&'\+005F22'),
  (194709, 'cjk', U&'\+005F22'),
  (194710, 'cjk', U&'\+0038C7'),
  (194711, 'cjk', U&'\+0232B8'),
  (194712, 'cjk', U&'\+0261DA'),
  (194713, 'cjk', U&'\+005F62'),
  (194714, 'cjk', U&'\+005F6B'),
  (194715, 'cjk', U&'\+0038E3'),
  (194716, 'cjk', U&'\+005F9A'),
  (194717, 'cjk', U&'\+005FCD'),
  (194718, 'cjk', U&'\+005FD7'),
  (194719, 'cjk', U&'\+005FF9'),
  (194720, 'cjk', U&'\+006081'),
  (194721, 'cjk', U&'\+00393A'),
  (194722, 'cjk', U&'\+00391C'),
  (194723, 'cjk', U&'\+006094'),
  (194724, 'cjk', U&'\+0226D4'),
  (194725, 'cjk', U&'\+0060C7'),
  (194726, 'cjk', U&'\+006148'),
  (194727, 'cjk', U&'\+00614C'),
  (194728, 'cjk', U&'\+00614E'),
  (194729, 'cjk', U&'\+00614C'),
  (194730, 'cjk', U&'\+00617A'),
  (194731, 'cjk', U&'\+00618E'),
  (194732, 'cjk', U&'\+0061B2'),
  (194733, 'cjk', U&'\+0061A4'),
  (194734, 'cjk', U&'\+0061AF'),
  (194735, 'cjk', U&'\+0061DE'),
  (194736, 'cjk', U&'\+0061F2'),
  (194737, 'cjk', U&'\+0061F6'),
  (194738, 'cjk', U&'\+006210'),
  (194739, 'cjk', U&'\+00621B'),
  (194740, 'cjk', U&'\+00625D'),
  (194741, 'cjk', U&'\+0062B1'),
  (194742, 'cjk', U&'\+0062D4'),
  (194743, 'cjk', U&'\+006350'),
  (194744, 'cjk', U&'\+022B0C'),
  (194745, 'cjk', U&'\+00633D'),
  (194746, 'cjk', U&'\+0062FC'),
  (194747, 'cjk', U&'\+006368'),
  (194748, 'cjk', U&'\+006383'),
  (194749, 'cjk', U&'\+0063E4'),
  (194750, 'cjk', U&'\+022BF1'),
  (194751, 'cjk', U&'\+006422'),
  (194752, 'cjk', U&'\+0063C5'),
  (194753, 'cjk', U&'\+0063A9'),
  (194754, 'cjk', U&'\+003A2E'),
  (194755, 'cjk', U&'\+006469'),
  (194756, 'cjk', U&'\+00647E'),
  (194757, 'cjk', U&'\+00649D'),
  (194758, 'cjk', U&'\+006477'),
  (194759, 'cjk', U&'\+003A6C'),
  (194760, 'cjk', U&'\+00654F'),
  (194761, 'cjk', U&'\+00656C'),
  (194762, 'cjk', U&'\+02300A'),
  (194763, 'cjk', U&'\+0065E3'),
  (194764, 'cjk', U&'\+0066F8'),
  (194765, 'cjk', U&'\+006649'),
  (194766, 'cjk', U&'\+003B19'),
  (194767, 'cjk', U&'\+006691'),
  (194768, 'cjk', U&'\+003B08'),
  (194769, 'cjk', U&'\+003AE4'),
  (194770, 'cjk', U&'\+005192'),
  (194771, 'cjk', U&'\+005195'),
  (194772, 'cjk', U&'\+006700'),
  (194773, 'cjk', U&'\+00669C'),
  (194774, 'cjk', U&'\+0080AD'),
  (194775, 'cjk', U&'\+0043D9'),
  (194776, 'cjk', U&'\+006717'),
  (194777, 'cjk', U&'\+00671B'),
  (194778, 'cjk', U&'\+006721'),
  (194779, 'cjk', U&'\+00675E'),
  (194780, 'cjk', U&'\+006753'),
  (194781, 'cjk', U&'\+0233C3'),
  (194782, 'cjk', U&'\+003B49'),
  (194783, 'cjk', U&'\+0067FA'),
  (194784, 'cjk', U&'\+006785'),
  (194785, 'cjk', U&'\+006852'),
  (194786, 'cjk', U&'\+006885'),
  (194787, 'cjk', U&'\+02346D'),
  (194788, 'cjk', U&'\+00688E'),
  (194789, 'cjk', U&'\+00681F'),
  (194790, 'cjk', U&'\+006914'),
  (194791, 'cjk', U&'\+003B9D'),
  (194792, 'cjk', U&'\+006942'),
  (194793, 'cjk', U&'\+0069A3'),
  (194794, 'cjk', U&'\+0069EA'),
  (194795, 'cjk', U&'\+006AA8'),
  (194796, 'cjk', U&'\+0236A3'),
  (194797, 'cjk', U&'\+006ADB'),
  (194798, 'cjk', U&'\+003C18'),
  (194799, 'cjk', U&'\+006B21'),
  (194800, 'cjk', U&'\+0238A7'),
  (194801, 'cjk', U&'\+006B54');
insert into hikarikit.nayose_compat (cp, class, to_text) values
  (194802, 'cjk', U&'\+003C4E'),
  (194803, 'cjk', U&'\+006B72'),
  (194804, 'cjk', U&'\+006B9F'),
  (194805, 'cjk', U&'\+006BBA'),
  (194806, 'cjk', U&'\+006BBB'),
  (194807, 'cjk', U&'\+023A8D'),
  (194808, 'cjk', U&'\+021D0B'),
  (194809, 'cjk', U&'\+023AFA'),
  (194810, 'cjk', U&'\+006C4E'),
  (194811, 'cjk', U&'\+023CBC'),
  (194812, 'cjk', U&'\+006CBF'),
  (194813, 'cjk', U&'\+006CCD'),
  (194814, 'cjk', U&'\+006C67'),
  (194815, 'cjk', U&'\+006D16'),
  (194816, 'cjk', U&'\+006D3E'),
  (194817, 'cjk', U&'\+006D77'),
  (194818, 'cjk', U&'\+006D41'),
  (194819, 'cjk', U&'\+006D69'),
  (194820, 'cjk', U&'\+006D78'),
  (194821, 'cjk', U&'\+006D85'),
  (194822, 'cjk', U&'\+023D1E'),
  (194823, 'cjk', U&'\+006D34'),
  (194824, 'cjk', U&'\+006E2F'),
  (194825, 'cjk', U&'\+006E6E'),
  (194826, 'cjk', U&'\+003D33'),
  (194827, 'cjk', U&'\+006ECB'),
  (194828, 'cjk', U&'\+006EC7'),
  (194829, 'cjk', U&'\+023ED1'),
  (194830, 'cjk', U&'\+006DF9'),
  (194831, 'cjk', U&'\+006F6E'),
  (194832, 'cjk', U&'\+023F5E'),
  (194833, 'cjk', U&'\+023F8E'),
  (194834, 'cjk', U&'\+006FC6'),
  (194835, 'cjk', U&'\+007039'),
  (194836, 'cjk', U&'\+00701E'),
  (194837, 'cjk', U&'\+00701B'),
  (194838, 'cjk', U&'\+003D96'),
  (194839, 'cjk', U&'\+00704A'),
  (194840, 'cjk', U&'\+00707D'),
  (194841, 'cjk', U&'\+007077'),
  (194842, 'cjk', U&'\+0070AD'),
  (194843, 'cjk', U&'\+020525'),
  (194844, 'cjk', U&'\+007145'),
  (194845, 'cjk', U&'\+024263'),
  (194846, 'cjk', U&'\+00719C'),
  (194847, 'cjk', U&'\+0243AB'),
  (194848, 'cjk', U&'\+007228'),
  (194849, 'cjk', U&'\+007235'),
  (194850, 'cjk', U&'\+007250'),
  (194851, 'cjk', U&'\+024608'),
  (194852, 'cjk', U&'\+007280'),
  (194853, 'cjk', U&'\+007295'),
  (194854, 'cjk', U&'\+024735'),
  (194855, 'cjk', U&'\+024814'),
  (194856, 'cjk', U&'\+00737A'),
  (194857, 'cjk', U&'\+00738B'),
  (194858, 'cjk', U&'\+003EAC'),
  (194859, 'cjk', U&'\+0073A5'),
  (194860, 'cjk', U&'\+003EB8'),
  (194861, 'cjk', U&'\+003EB8'),
  (194862, 'cjk', U&'\+007447'),
  (194863, 'cjk', U&'\+00745C'),
  (194864, 'cjk', U&'\+007471'),
  (194865, 'cjk', U&'\+007485'),
  (194866, 'cjk', U&'\+0074CA'),
  (194867, 'cjk', U&'\+003F1B'),
  (194868, 'cjk', U&'\+007524'),
  (194869, 'cjk', U&'\+024C36'),
  (194870, 'cjk', U&'\+00753E'),
  (194871, 'cjk', U&'\+024C92'),
  (194872, 'cjk', U&'\+007570'),
  (194873, 'cjk', U&'\+02219F'),
  (194874, 'cjk', U&'\+007610'),
  (194875, 'cjk', U&'\+024FA1'),
  (194876, 'cjk', U&'\+024FB8'),
  (194877, 'cjk', U&'\+025044'),
  (194878, 'cjk', U&'\+003FFC'),
  (194879, 'cjk', U&'\+004008'),
  (194880, 'cjk', U&'\+0076F4'),
  (194881, 'cjk', U&'\+0250F3'),
  (194882, 'cjk', U&'\+0250F2'),
  (194883, 'cjk', U&'\+025119'),
  (194884, 'cjk', U&'\+025133'),
  (194885, 'cjk', U&'\+00771E'),
  (194886, 'cjk', U&'\+00771F'),
  (194887, 'cjk', U&'\+00771F'),
  (194888, 'cjk', U&'\+00774A'),
  (194889, 'cjk', U&'\+004039'),
  (194890, 'cjk', U&'\+00778B'),
  (194891, 'cjk', U&'\+004046'),
  (194892, 'cjk', U&'\+004096'),
  (194893, 'cjk', U&'\+02541D'),
  (194894, 'cjk', U&'\+00784E'),
  (194895, 'cjk', U&'\+00788C'),
  (194896, 'cjk', U&'\+0078CC'),
  (194897, 'cjk', U&'\+0040E3'),
  (194898, 'cjk', U&'\+025626'),
  (194899, 'cjk', U&'\+007956'),
  (194900, 'cjk', U&'\+02569A'),
  (194901, 'cjk', U&'\+0256C5'),
  (194902, 'cjk', U&'\+00798F'),
  (194903, 'cjk', U&'\+0079EB'),
  (194904, 'cjk', U&'\+00412F'),
  (194905, 'cjk', U&'\+007A40'),
  (194906, 'cjk', U&'\+007A4A'),
  (194907, 'cjk', U&'\+007A4F'),
  (194908, 'cjk', U&'\+02597C'),
  (194909, 'cjk', U&'\+025AA7'),
  (194910, 'cjk', U&'\+025AA7'),
  (194911, 'cjk', U&'\+007AEE'),
  (194912, 'cjk', U&'\+004202'),
  (194913, 'cjk', U&'\+025BAB'),
  (194914, 'cjk', U&'\+007BC6'),
  (194915, 'cjk', U&'\+007BC9'),
  (194916, 'cjk', U&'\+004227'),
  (194917, 'cjk', U&'\+025C80'),
  (194918, 'cjk', U&'\+007CD2'),
  (194919, 'cjk', U&'\+0042A0'),
  (194920, 'cjk', U&'\+007CE8'),
  (194921, 'cjk', U&'\+007CE3'),
  (194922, 'cjk', U&'\+007D00'),
  (194923, 'cjk', U&'\+025F86'),
  (194924, 'cjk', U&'\+007D63'),
  (194925, 'cjk', U&'\+004301'),
  (194926, 'cjk', U&'\+007DC7'),
  (194927, 'cjk', U&'\+007E02'),
  (194928, 'cjk', U&'\+007E45'),
  (194929, 'cjk', U&'\+004334'),
  (194930, 'cjk', U&'\+026228'),
  (194931, 'cjk', U&'\+026247'),
  (194932, 'cjk', U&'\+004359'),
  (194933, 'cjk', U&'\+0262D9'),
  (194934, 'cjk', U&'\+007F7A'),
  (194935, 'cjk', U&'\+02633E'),
  (194936, 'cjk', U&'\+007F95'),
  (194937, 'cjk', U&'\+007FFA'),
  (194938, 'cjk', U&'\+008005'),
  (194939, 'cjk', U&'\+0264DA'),
  (194940, 'cjk', U&'\+026523'),
  (194941, 'cjk', U&'\+008060'),
  (194942, 'cjk', U&'\+0265A8'),
  (194943, 'cjk', U&'\+008070'),
  (194944, 'cjk', U&'\+02335F'),
  (194945, 'cjk', U&'\+0043D5'),
  (194946, 'cjk', U&'\+0080B2'),
  (194947, 'cjk', U&'\+008103'),
  (194948, 'cjk', U&'\+00440B'),
  (194949, 'cjk', U&'\+00813E'),
  (194950, 'cjk', U&'\+005AB5'),
  (194951, 'cjk', U&'\+0267A7'),
  (194952, 'cjk', U&'\+0267B5'),
  (194953, 'cjk', U&'\+023393'),
  (194954, 'cjk', U&'\+02339C'),
  (194955, 'cjk', U&'\+008201'),
  (194956, 'cjk', U&'\+008204'),
  (194957, 'cjk', U&'\+008F9E'),
  (194958, 'cjk', U&'\+00446B'),
  (194959, 'cjk', U&'\+008291'),
  (194960, 'cjk', U&'\+00828B'),
  (194961, 'cjk', U&'\+00829D'),
  (194962, 'cjk', U&'\+0052B3'),
  (194963, 'cjk', U&'\+0082B1'),
  (194964, 'cjk', U&'\+0082B3'),
  (194965, 'cjk', U&'\+0082BD'),
  (194966, 'cjk', U&'\+0082E6'),
  (194967, 'cjk', U&'\+026B3C'),
  (194968, 'cjk', U&'\+0082E5'),
  (194969, 'cjk', U&'\+00831D'),
  (194970, 'cjk', U&'\+008363'),
  (194971, 'cjk', U&'\+0083AD'),
  (194972, 'cjk', U&'\+008323'),
  (194973, 'cjk', U&'\+0083BD'),
  (194974, 'cjk', U&'\+0083E7'),
  (194975, 'cjk', U&'\+008457'),
  (194976, 'cjk', U&'\+008353'),
  (194977, 'cjk', U&'\+0083CA'),
  (194978, 'cjk', U&'\+0083CC'),
  (194979, 'cjk', U&'\+0083DC'),
  (194980, 'cjk', U&'\+026C36'),
  (194981, 'cjk', U&'\+026D6B'),
  (194982, 'cjk', U&'\+026CD5'),
  (194983, 'cjk', U&'\+00452B'),
  (194984, 'cjk', U&'\+0084F1'),
  (194985, 'cjk', U&'\+0084F3'),
  (194986, 'cjk', U&'\+008516'),
  (194987, 'cjk', U&'\+0273CA'),
  (194988, 'cjk', U&'\+008564'),
  (194989, 'cjk', U&'\+026F2C'),
  (194990, 'cjk', U&'\+00455D'),
  (194991, 'cjk', U&'\+004561'),
  (194992, 'cjk', U&'\+026FB1'),
  (194993, 'cjk', U&'\+0270D2'),
  (194994, 'cjk', U&'\+00456B'),
  (194995, 'cjk', U&'\+008650'),
  (194996, 'cjk', U&'\+00865C'),
  (194997, 'cjk', U&'\+008667'),
  (194998, 'cjk', U&'\+008669'),
  (194999, 'cjk', U&'\+0086A9'),
  (195000, 'cjk', U&'\+008688'),
  (195001, 'cjk', U&'\+00870E'),
  (195002, 'cjk', U&'\+0086E2'),
  (195003, 'cjk', U&'\+008779'),
  (195004, 'cjk', U&'\+008728'),
  (195005, 'cjk', U&'\+00876B'),
  (195006, 'cjk', U&'\+008786'),
  (195007, 'cjk', U&'\+0045D7'),
  (195008, 'cjk', U&'\+0087E1'),
  (195009, 'cjk', U&'\+008801'),
  (195010, 'cjk', U&'\+0045F9'),
  (195011, 'cjk', U&'\+008860'),
  (195012, 'cjk', U&'\+008863'),
  (195013, 'cjk', U&'\+027667'),
  (195014, 'cjk', U&'\+0088D7'),
  (195015, 'cjk', U&'\+0088DE'),
  (195016, 'cjk', U&'\+004635'),
  (195017, 'cjk', U&'\+0088FA'),
  (195018, 'cjk', U&'\+0034BB'),
  (195019, 'cjk', U&'\+0278AE'),
  (195020, 'cjk', U&'\+027966'),
  (195021, 'cjk', U&'\+0046BE'),
  (195022, 'cjk', U&'\+0046C7'),
  (195023, 'cjk', U&'\+008AA0'),
  (195024, 'cjk', U&'\+008AED'),
  (195025, 'cjk', U&'\+008B8A'),
  (195026, 'cjk', U&'\+008C55'),
  (195027, 'cjk', U&'\+027CA8'),
  (195028, 'cjk', U&'\+008CAB'),
  (195029, 'cjk', U&'\+008CC1'),
  (195030, 'cjk', U&'\+008D1B'),
  (195031, 'cjk', U&'\+008D77'),
  (195032, 'cjk', U&'\+027F2F'),
  (195033, 'cjk', U&'\+020804'),
  (195034, 'cjk', U&'\+008DCB'),
  (195035, 'cjk', U&'\+008DBC'),
  (195036, 'cjk', U&'\+008DF0'),
  (195037, 'cjk', U&'\+0208DE'),
  (195038, 'cjk', U&'\+008ED4'),
  (195039, 'cjk', U&'\+008F38'),
  (195040, 'cjk', U&'\+0285D2'),
  (195041, 'cjk', U&'\+0285ED'),
  (195042, 'cjk', U&'\+009094'),
  (195043, 'cjk', U&'\+0090F1'),
  (195044, 'cjk', U&'\+009111'),
  (195045, 'cjk', U&'\+02872E'),
  (195046, 'cjk', U&'\+00911B'),
  (195047, 'cjk', U&'\+009238'),
  (195048, 'cjk', U&'\+0092D7'),
  (195049, 'cjk', U&'\+0092D8'),
  (195050, 'cjk', U&'\+00927C'),
  (195051, 'cjk', U&'\+0093F9'),
  (195052, 'cjk', U&'\+009415'),
  (195053, 'cjk', U&'\+028BFA'),
  (195054, 'cjk', U&'\+00958B'),
  (195055, 'cjk', U&'\+004995'),
  (195056, 'cjk', U&'\+0095B7'),
  (195057, 'cjk', U&'\+028D77'),
  (195058, 'cjk', U&'\+0049E6'),
  (195059, 'cjk', U&'\+0096C3'),
  (195060, 'cjk', U&'\+005DB2'),
  (195061, 'cjk', U&'\+009723'),
  (195062, 'cjk', U&'\+029145'),
  (195063, 'cjk', U&'\+02921A'),
  (195064, 'cjk', U&'\+004A6E'),
  (195065, 'cjk', U&'\+004A76'),
  (195066, 'cjk', U&'\+0097E0'),
  (195067, 'cjk', U&'\+02940A'),
  (195068, 'cjk', U&'\+004AB2'),
  (195069, 'cjk', U&'\+029496'),
  (195070, 'cjk', U&'\+00980B'),
  (195071, 'cjk', U&'\+00980B'),
  (195072, 'cjk', U&'\+009829'),
  (195073, 'cjk', U&'\+0295B6'),
  (195074, 'cjk', U&'\+0098E2'),
  (195075, 'cjk', U&'\+004B33'),
  (195076, 'cjk', U&'\+009929'),
  (195077, 'cjk', U&'\+0099A7'),
  (195078, 'cjk', U&'\+0099C2'),
  (195079, 'cjk', U&'\+0099FE'),
  (195080, 'cjk', U&'\+004BCE'),
  (195081, 'cjk', U&'\+029B30'),
  (195082, 'cjk', U&'\+009B12'),
  (195083, 'cjk', U&'\+009C40'),
  (195084, 'cjk', U&'\+009CFD'),
  (195085, 'cjk', U&'\+004CCE'),
  (195086, 'cjk', U&'\+004CED'),
  (195087, 'cjk', U&'\+009D67'),
  (195088, 'cjk', U&'\+02A0CE'),
  (195089, 'cjk', U&'\+004CF8'),
  (195090, 'cjk', U&'\+02A105'),
  (195091, 'cjk', U&'\+02A20E'),
  (195092, 'cjk', U&'\+02A291'),
  (195093, 'cjk', U&'\+009EBB'),
  (195094, 'cjk', U&'\+004D56'),
  (195095, 'cjk', U&'\+009EF9'),
  (195096, 'cjk', U&'\+009EFE'),
  (195097, 'cjk', U&'\+009F05'),
  (195098, 'cjk', U&'\+009F0F'),
  (195099, 'cjk', U&'\+009F16'),
  (195100, 'cjk', U&'\+009F3B'),
  (195101, 'cjk', U&'\+02A600');
insert into hikarikit.nayose_kanji (old_cp, new_cp) values
  (20126, 20124),
  (24801, 24746),
  (22739, 22311),
  (22285, 22258),
  (37291, 21307),
  (29234, 28858),
  (22777, 22769),
  (64103, 36920),
  (38577, 38560),
  (27054, 26628),
  (29151, 21942),
  (34910, 34907),
  (39515, 39365),
  (64098, 35585),
  (22291, 20870),
  (40573, 22633),
  (32227, 32257),
  (33399, 33398),
  (25033, 24540),
  (27472, 27431),
  (27590, 27572),
  (27387, 26716),
  (22887, 22885),
  (27243, 27178),
  (28331, 28201),
  (31337, 31311),
  (20551, 20206),
  (20729, 20385),
  (64082, 31117),
  (30059, 30011),
  (26371, 20250),
  (64061, 24724),
  (64069, 28023),
  (32362, 32117),
  (22750, 22730),
  (25079, 25040),
  (64062, 24936),
  (27114, 27010),
  (25844, 25313),
  (27580, 27579),
  (35258, 35226),
  (23416, 23398),
  (23997, 23731),
  (27138, 27005),
  (64054, 21917),
  (28212, 28167),
  (64096, 35088),
  (32592, 32566),
  (21367, 24059),
  (38519, 38501),
  (21240, 21223),
  (23532, 23515),
  (64071, 28450),
  (38364, 38306),
  (27489, 27475),
  (35264, 35251),
  (27683, 27671),
  (64078, 31048),
  (64066, 26082),
  (27512, 24112),
  (64056, 22120),
  (20702, 20605),
  (25138, 25135),
  (29351, 29344),
  (33290, 26087),
  (25818, 25312),
  (25831, 25369),
  (34395, 34394),
  (23805, 23777),
  (25406, 25375),
  (29433, 29421),
  (37141, 37111),
  (64105, 38911),
  (26313, 26241),
  (64052, 21220),
  (64099, 35641),
  (21312, 21306),
  (39493, 39366),
  (21235, 21234),
  (34224, 34219),
  (24465, 24452),
  (33686, 33550),
  (24800, 24693),
  (25581, 25522),
  (28330, 28179),
  (32147, 32076),
  (34722, 34509),
  (36629, 36605),
  (32380, 32153),
  (40388, 40335),
  (34269, 33464),
  (25802, 25731),
  (32570, 27424),
  (30799, 30740),
  (32291, 30476),
  (20745, 20537),
  (21133, 21091),
  (38570, 38522),
  (22280, 22287),
  (27298, 26908),
  (29563, 29486),
  (27402, 27177),
  (39023, 38997),
  (39511, 39443),
  (22196, 21427),
  (24291, 24195),
  (25928, 21177),
  (24646, 24658),
  (40643, 40644),
  (37979, 37489),
  (34399, 21495),
  (22283, 22269),
  (40657, 40658),
  (64084, 31296),
  (30862, 30741),
  (28639, 28168),
  (40779, 25998),
  (21137, 21092),
  (63856, 27578),
  (38620, 38609),
  (21443, 21442),
  (26855, 26719),
  (34870, 34453),
  (24920, 24808),
  (36106, 36059),
  (27544, 27531),
  (32114, 31992),
  (64077, 31049),
  (64097, 35222),
  (40786, 27503),
  (20818, 20816),
  (36781, 36766),
  (28629, 28287),
  (23526, 23455),
  (23531, 20889),
  (64076, 31038),
  (64091, 32773),
  (64072, 29038),
  (37323, 37320),
  (22781, 23551),
  (25910, 21454),
  (64092, 33261),
  (24478, 24467),
  (28545, 28171),
  (29560, 29539),
  (32305, 32294),
  (64081, 31069),
  (32901, 31899),
  (34389, 20966),
  (64067, 26257),
  (64090, 32626),
  (32214, 32210),
  (64034, 35576),
  (25933, 21465),
  (23559, 23558),
  (64026, 31077),
  (31281, 31216),
  (28041, 28169),
  (29138, 28988),
  (35657, 35388),
  (22892, 22888),
  (26781, 26465),
  (29376, 29366),
  (20056, 20055),
  (28136, 27972),
  (21097, 21104),
  (30090, 30067),
  (32361, 32260),
  (22756, 22732),
  (23363, 23330),
  (35731, 35698),
  (37312, 37304),
  (35320, 35302),
  (22225, 22065),
  (64025, 31070),
  (30494, 30495),
  (23522, 23517),
  (24892, 24910),
  (30433, 23613),
  (22294, 22259),
  (31929, 31883),
  (37257, 37204),
  (31319, 31298),
  (38568, 38543),
  (39635, 39620),
  (27166, 26530),
  (25976, 25968),
  (28712, 28716),
  (32882, 22768),
  (40778, 25993),
  (38748, 38745),
  (31434, 31363),
  (25885, 25666),
  (64086, 31680),
  (23560, 23554),
  (28154, 27973),
  (25136, 25126),
  (36368, 36341),
  (37666, 37549),
  (28507, 28508),
  (32406, 32330),
  (31146, 31109),
  (64080, 31062),
  (38617, 21452),
  (22767, 22766),
  (29229, 20105),
  (33674, 33624),
  (25628, 25436),
  (25554, 25407),
  (24034, 24035),
  (26366, 26365),
  (30246, 30185),
  (35037, 35013),
  (64049, 20711),
  (64059, 23652),
  (32317, 32207),
  (39479, 39442),
  (22686, 22679),
  (64063, 24974),
  (34255, 34101),
  (64101, 36104),
  (33247, 33235),
  (21373, 21363),
  (23660, 23646),
  (32396, 32154),
  (22702, 22549),
  (23565, 23550),
  (39636, 20307),
  (24118, 24111),
  (28399, 28382),
  (33274, 21488),
  (28711, 28381),
  (25799, 25246),
  (28580, 27810),
  (25812, 25285),
  (21934, 21336),
  (33213, 32966),
  (64055, 22022),
  (22296, 22243),
  (26039, 26029),
  (24392, 24382),
  (36978, 36933),
  (30305, 30196),
  (34802, 34411),
  (26205, 26172),
  (37956, 37619),
  (64095, 33879),
  (24307, 24193),
  (24501, 24500),
  (32893, 32884),
  (64064, 25074),
  (25941, 21189),
  (37805, 37806),
  (64016, 22618),
  (36958, 36883),
  (37941, 37444),
  (40670, 28857),
  (36681, 36578),
  (20659, 20253),
  (64038, 37117),
  (29128, 28783),
  (30070, 24403),
  (40680, 20826),
  (30428, 30423),
  (31291, 31282),
  (39725, 38360),
  (24503, 24499),
  (29544, 29420),
  (35712, 35501),
  (64085, 31361),
  (23622, 23626),
  (64104, 38627),
  (36019, 24336),
  (24817, 24745),
  (33126, 33075),
  (38712, 35207),
  (25308, 25309),
  (24290, 24259),
  (36067, 22770),
  (64068, 26757),
  (40613, 40614),
  (30332, 30330),
  (39662, 39658),
  (25300, 25244),
  (64089, 32321),
  (26202, 26217),
  (34875, 34542),
  (64053, 21329),
  (31061, 31192),
  (64075, 30865),
  (28657, 27996),
  (64100, 36051),
  (64106, 38971),
  (64065, 25935),
  (29953, 29942),
  (64048, 20398),
  (64027, 31119),
  (25282, 25173),
  (20315, 20175),
  (20482, 20341),
  (31453, 20006),
  (64057, 22592),
  (37002, 36794),
  (35722, 22793),
  (64051, 21193),
  (27493, 27497),
  (23542, 23453),
  (35920, 35914),
  (35139, 35090),
  (64058, 22696),
  (39132, 32763),
  (27599, 27598),
  (33836, 19975),
  (28415, 28288),
  (64050, 20813),
  (40629, 40634),
  (40664, 40665),
  (24396, 24357),
  (35695, 35379),
  (34277, 34220),
  (33287, 19982),
  (35947, 20104),
  (39192, 20313),
  (35709, 35465),
  (25622, 25594),
  (27171, 27096),
  (35616, 35617),
  (20358, 26469),
  (36084, 38972),
  (20098, 20081),
  (35261, 35239),
  (63773, 27396),
  (40845, 31452),
  (63964, 38534),
  (63798, 34396),
  (20841, 20001),
  (29557, 29471),
  (32160, 32209),
  (28122, 28057),
  (22744, 22593),
  (63952, 39006),
  (31150, 31036),
  (21237, 21169),
  (25150, 25147),
  (38728, 38666),
  (40801, 40802),
  (26310, 26278),
  (27511, 27508),
  (25088, 24651),
  (64087, 32244),
  (37706, 37676),
  (29200, 28809),
  (21214, 21172),
  (37086, 37070),
  (63785, 26391),
  (63784, 24266),
  (27155, 27004),
  (37636, 37682),
  (28771, 28286),
  (40860, 20096),
  (29518, 22888),
  (34199, 22290),
  (22492, 37326),
  (30403, 26479),
  (20904, 23500),
  (23947, 23798),
  (23791, 23792),
  (39641, 39640),
  (64017, 23822),
  (23900, 23822),
  (37001, 36794),
  (28661, 27996),
  (23948, 23798),
  (26625, 26611),
  (33304, 39208),
  (40407, 40206),
  (134071, 21513),
  (24421, 24422);
insert into hikarikit.nayose_kana (step, from_cp, to_cp) values
  ('first', 12532, 12502),
  ('first', 12482, 12472),
  ('first', 12485, 12474),
  ('first', 12528, 12452),
  ('first', 12529, 12456),
  ('first', 12530, 12458),
  ('first', 12535, 12496),
  ('first', 12536, 12499),
  ('first', 12537, 12505),
  ('first', 12538, 12508),
  ('small', 12449, 12450),
  ('small', 12451, 12452),
  ('small', 12453, 12454),
  ('small', 12455, 12456),
  ('small', 12457, 12458),
  ('small', 12483, 12484),
  ('small', 12515, 12516),
  ('small', 12517, 12518),
  ('small', 12519, 12520),
  ('small', 12526, 12527),
  ('small', 12533, 12459),
  ('small', 12534, 12465),
  ('voice', 12460, 12459),
  ('voice', 12462, 12461),
  ('voice', 12464, 12463),
  ('voice', 12466, 12465),
  ('voice', 12468, 12467),
  ('voice', 12470, 12469),
  ('voice', 12472, 12471),
  ('voice', 12474, 12473),
  ('voice', 12476, 12475),
  ('voice', 12478, 12477),
  ('voice', 12480, 12479),
  ('voice', 12482, 12481),
  ('voice', 12485, 12484),
  ('voice', 12487, 12486),
  ('voice', 12489, 12488),
  ('voice', 12496, 12495),
  ('voice', 12499, 12498),
  ('voice', 12502, 12501),
  ('voice', 12505, 12504),
  ('voice', 12508, 12507),
  ('voice', 12497, 12495),
  ('voice', 12500, 12498),
  ('voice', 12503, 12501),
  ('voice', 12506, 12504),
  ('voice', 12509, 12507),
  ('voice', 12542, 12541),
  ('voice', 12446, 12445);
insert into hikarikit.nayose_corp (id, formal, short, zengin) values
  (1, U&'\+00682A\+005F0F\+004F1A\+00793E', array[U&'\+00682A']::text[], U&'\+0030AB'),
  (2, U&'\+006709\+009650\+004F1A\+00793E', array[U&'\+006709']::text[], U&'\+0030E6'),
  (3, U&'\+005408\+00540D\+004F1A\+00793E', array[U&'\+00540D']::text[], U&'\+0030E1'),
  (4, U&'\+005408\+008CC7\+004F1A\+00793E', array[U&'\+008CC7']::text[], U&'\+0030B7'),
  (5, U&'\+005408\+00540C\+004F1A\+00793E', array[U&'\+00540C']::text[], U&'\+0030C9'),
  (6, U&'\+0076F8\+004E92\+004F1A\+00793E', array[U&'\+0076F8']::text[], U&'\+0030BD'),
  (7, U&'\+00793E\+0056E3\+006CD5\+004EBA', array[U&'\+00793E']::text[], U&'\+0030B7\+0030E4'),
  (8, U&'\+008CA1\+0056E3\+006CD5\+004EBA', array[U&'\+008CA1']::text[], U&'\+0030B6\+0030A4'),
  (9, U&'\+004E00\+00822C\+00793E\+0056E3\+006CD5\+004EBA', array[U&'\+004E00\+00793E']::text[], U&'\+0030B7\+0030E4'),
  (10, U&'\+004E00\+00822C\+008CA1\+0056E3\+006CD5\+004EBA', array[U&'\+004E00\+008CA1']::text[], U&'\+0030B6\+0030A4'),
  (11, U&'\+00516C\+0076CA\+00793E\+0056E3\+006CD5\+004EBA', array[U&'\+00516C\+00793E']::text[], U&'\+0030B7\+0030E4'),
  (12, U&'\+00516C\+0076CA\+008CA1\+0056E3\+006CD5\+004EBA', array[U&'\+00516C\+008CA1']::text[], U&'\+0030B6\+0030A4'),
  (13, U&'\+007279\+005B9A\+00975E\+0055B6\+005229\+006D3B\+0052D5\+006CD5\+004EBA', array[U&'\+007279\+00975E']::text[], U&'\+0030C8\+0030AF\+0030D2'),
  (14, U&'\+00533B\+007642\+006CD5\+004EBA', array[U&'\+00533B']::text[], U&'\+0030A4'),
  (15, U&'\+00533B\+007642\+006CD5\+004EBA\+00793E\+0056E3', array[]::text[], U&'\+0030A4'),
  (16, U&'\+00533B\+007642\+006CD5\+004EBA\+008CA1\+0056E3', array[]::text[], U&'\+0030A4'),
  (17, U&'\+00793E\+004F1A\+00533B\+007642\+006CD5\+004EBA', array[]::text[], U&'\+0030A4'),
  (18, U&'\+00793E\+004F1A\+00798F\+007949\+006CD5\+004EBA', array[U&'\+00798F']::text[], U&'\+0030D5\+0030AF'),
  (19, U&'\+005B66\+006821\+006CD5\+004EBA', array[U&'\+005B66']::text[], U&'\+0030AC\+0030AF'),
  (20, U&'\+005B97\+006559\+006CD5\+004EBA', array[U&'\+005B97']::text[], U&'\+0030B7\+0030E6\+0030A6'),
  (21, U&'\+0066F4\+00751F\+004FDD\+008B77\+006CD5\+004EBA', array[]::text[], U&'\+0030DB\+0030B4'),
  (22, U&'\+0072EC\+007ACB\+00884C\+00653F\+006CD5\+004EBA', array[]::text[], U&'\+0030C9\+0030AF'),
  (23, U&'\+005730\+0065B9\+0072EC\+007ACB\+00884C\+00653F\+006CD5\+004EBA', array[]::text[], U&'\+0030C1\+0030C9\+0030AF'),
  (24, U&'\+004E2D\+00671F\+0076EE\+006A19\+007BA1\+007406\+006CD5\+004EBA', array[]::text[], U&'\+0030E2\+0030AF'),
  (25, U&'\+0056FD\+007ACB\+007814\+007A76\+00958B\+00767A\+006CD5\+004EBA', array[]::text[], U&'\+0030B1\+0030F3'),
  (26, U&'\+00884C\+00653F\+0057F7\+00884C\+006CD5\+004EBA', array[]::text[], U&'\+0030B7\+0030C4'),
  (27, U&'\+0056FD\+007ACB\+005927\+005B66\+006CD5\+004EBA', array[]::text[], U&'\+0030C0\+0030A4'),
  (28, U&'\+00516C\+007ACB\+005927\+005B66\+006CD5\+004EBA', array[]::text[], U&'\+0030C0\+0030A4'),
  (29, U&'\+005F01\+008B77\+0058EB\+006CD5\+004EBA', array[]::text[], U&'\+0030D9\+0030F3'),
  (30, U&'\+00884C\+00653F\+0066F8\+0058EB\+006CD5\+004EBA', array[]::text[], U&'\+0030AE\+0030E8'),
  (31, U&'\+0053F8\+006CD5\+0066F8\+0058EB\+006CD5\+004EBA', array[]::text[], U&'\+0030B7\+0030DB\+0030A6'),
  (32, U&'\+007A0E\+007406\+0058EB\+006CD5\+004EBA', array[]::text[], U&'\+0030BC\+0030A4'),
  (33, U&'\+00793E\+004F1A\+004FDD\+00967A\+0052B4\+0052D9\+0058EB\+006CD5\+004EBA', array[]::text[], U&'\+0030ED\+0030A6\+0030E0'),
  (34, U&'\+008FB2\+004E8B\+007D44\+005408\+006CD5\+004EBA', array[]::text[], U&'\+0030CE\+0030A6'),
  (35, U&'\+007BA1\+007406\+007D44\+005408\+006CD5\+004EBA', array[]::text[], U&'\+0030AB\+0030F3\+0030EA'),
  (36, U&'\+006709\+009650\+008CAC\+004EFB\+004E2D\+009593\+006CD5\+004EBA', array[]::text[], U&'\+0030C1\+0030E6\+0030A6'),
  (37, U&'\+007121\+009650\+008CAC\+004EFB\+004E2D\+009593\+006CD5\+004EBA', array[]::text[], U&'\+0030C1\+0030E6\+0030A6'),
  (38, U&'\+006709\+009650\+008CAC\+004EFB\+004E8B\+00696D\+007D44\+005408', array[]::text[], ''),
  (39, U&'\+005354\+00540C\+007D44\+005408', array[U&'\+005354']::text[], ''),
  (40, U&'\+008FB2\+00696D\+005354\+00540C\+007D44\+005408', array[]::text[], ''),
  (41, U&'\+006F01\+00696D\+005354\+00540C\+007D44\+005408', array[]::text[], ''),
  (42, U&'\+00751F\+006D3B\+005354\+00540C\+007D44\+005408', array[]::text[], ''),
  (43, U&'\+004FE1\+007528\+0091D1\+005EAB', array[]::text[], '');
insert into hikarikit.nayose_corp_variant (ord, norm, id, pos)
select row_number() over (order by v.id, v.k), hikarikit._nayose_normalize(v.s, 7), v.id, v.pos
  from (
    select 1 as id, 0 as k, U&'\+00682A\+005F0F\+004F1A\+00793E' as s, 'A' as pos
    union all select 1, 1, '(' || U&'\+00682A' || ')', 'A'
    union all select 1, 2, U&'\+0030AB' || ')', 'F'
    union all select 1, 3, '(' || U&'\+0030AB', 'B'
    union all select 2 as id, 0 as k, U&'\+006709\+009650\+004F1A\+00793E' as s, 'A' as pos
    union all select 2, 1, '(' || U&'\+006709' || ')', 'A'
    union all select 2, 2, U&'\+0030E6' || ')', 'F'
    union all select 2, 3, '(' || U&'\+0030E6', 'B'
    union all select 3 as id, 0 as k, U&'\+005408\+00540D\+004F1A\+00793E' as s, 'A' as pos
    union all select 3, 1, '(' || U&'\+00540D' || ')', 'A'
    union all select 3, 2, U&'\+0030E1' || ')', 'F'
    union all select 3, 3, '(' || U&'\+0030E1', 'B'
    union all select 4 as id, 0 as k, U&'\+005408\+008CC7\+004F1A\+00793E' as s, 'A' as pos
    union all select 4, 1, '(' || U&'\+008CC7' || ')', 'A'
    union all select 4, 2, U&'\+0030B7' || ')', 'F'
    union all select 4, 3, '(' || U&'\+0030B7', 'B'
    union all select 5 as id, 0 as k, U&'\+005408\+00540C\+004F1A\+00793E' as s, 'A' as pos
    union all select 5, 1, '(' || U&'\+00540C' || ')', 'A'
    union all select 5, 2, U&'\+0030C9' || ')', 'F'
    union all select 5, 3, '(' || U&'\+0030C9', 'B'
    union all select 6 as id, 0 as k, U&'\+0076F8\+004E92\+004F1A\+00793E' as s, 'A' as pos
    union all select 6, 1, '(' || U&'\+0076F8' || ')', 'A'
    union all select 6, 2, U&'\+0030BD' || ')', 'F'
    union all select 6, 3, '(' || U&'\+0030BD', 'B'
    union all select 7 as id, 0 as k, U&'\+00793E\+0056E3\+006CD5\+004EBA' as s, 'A' as pos
    union all select 7, 1, '(' || U&'\+00793E' || ')', 'A'
    union all select 7, 2, U&'\+0030B7\+0030E4' || ')', 'F'
    union all select 7, 3, '(' || U&'\+0030B7\+0030E4', 'B'
    union all select 8 as id, 0 as k, U&'\+008CA1\+0056E3\+006CD5\+004EBA' as s, 'A' as pos
    union all select 8, 1, '(' || U&'\+008CA1' || ')', 'A'
    union all select 8, 2, U&'\+0030B6\+0030A4' || ')', 'F'
    union all select 8, 3, '(' || U&'\+0030B6\+0030A4', 'B'
    union all select 9 as id, 0 as k, U&'\+004E00\+00822C\+00793E\+0056E3\+006CD5\+004EBA' as s, 'A' as pos
    union all select 9, 1, '(' || U&'\+004E00\+00793E' || ')', 'A'
    union all select 9, 2, U&'\+0030B7\+0030E4' || ')', 'F'
    union all select 9, 3, '(' || U&'\+0030B7\+0030E4', 'B'
    union all select 10 as id, 0 as k, U&'\+004E00\+00822C\+008CA1\+0056E3\+006CD5\+004EBA' as s, 'A' as pos
    union all select 10, 1, '(' || U&'\+004E00\+008CA1' || ')', 'A'
    union all select 10, 2, U&'\+0030B6\+0030A4' || ')', 'F'
    union all select 10, 3, '(' || U&'\+0030B6\+0030A4', 'B'
    union all select 11 as id, 0 as k, U&'\+00516C\+0076CA\+00793E\+0056E3\+006CD5\+004EBA' as s, 'A' as pos
    union all select 11, 1, '(' || U&'\+00516C\+00793E' || ')', 'A'
    union all select 11, 2, U&'\+0030B7\+0030E4' || ')', 'F'
    union all select 11, 3, '(' || U&'\+0030B7\+0030E4', 'B'
    union all select 12 as id, 0 as k, U&'\+00516C\+0076CA\+008CA1\+0056E3\+006CD5\+004EBA' as s, 'A' as pos
    union all select 12, 1, '(' || U&'\+00516C\+008CA1' || ')', 'A'
    union all select 12, 2, U&'\+0030B6\+0030A4' || ')', 'F'
    union all select 12, 3, '(' || U&'\+0030B6\+0030A4', 'B'
    union all select 13 as id, 0 as k, U&'\+007279\+005B9A\+00975E\+0055B6\+005229\+006D3B\+0052D5\+006CD5\+004EBA' as s, 'A' as pos
    union all select 13, 1, '(' || U&'\+007279\+00975E' || ')', 'A'
    union all select 13, 2, U&'\+0030C8\+0030AF\+0030D2' || ')', 'F'
    union all select 13, 3, '(' || U&'\+0030C8\+0030AF\+0030D2', 'B'
    union all select 14 as id, 0 as k, U&'\+00533B\+007642\+006CD5\+004EBA' as s, 'A' as pos
    union all select 14, 1, '(' || U&'\+00533B' || ')', 'A'
    union all select 14, 2, U&'\+0030A4' || ')', 'F'
    union all select 14, 3, '(' || U&'\+0030A4', 'B'
    union all select 15 as id, 0 as k, U&'\+00533B\+007642\+006CD5\+004EBA\+00793E\+0056E3' as s, 'A' as pos
    union all select 15, 1, U&'\+0030A4' || ')', 'F'
    union all select 15, 2, '(' || U&'\+0030A4', 'B'
    union all select 16 as id, 0 as k, U&'\+00533B\+007642\+006CD5\+004EBA\+008CA1\+0056E3' as s, 'A' as pos
    union all select 16, 1, U&'\+0030A4' || ')', 'F'
    union all select 16, 2, '(' || U&'\+0030A4', 'B'
    union all select 17 as id, 0 as k, U&'\+00793E\+004F1A\+00533B\+007642\+006CD5\+004EBA' as s, 'A' as pos
    union all select 17, 1, U&'\+0030A4' || ')', 'F'
    union all select 17, 2, '(' || U&'\+0030A4', 'B'
    union all select 18 as id, 0 as k, U&'\+00793E\+004F1A\+00798F\+007949\+006CD5\+004EBA' as s, 'A' as pos
    union all select 18, 1, '(' || U&'\+00798F' || ')', 'A'
    union all select 18, 2, U&'\+0030D5\+0030AF' || ')', 'F'
    union all select 18, 3, '(' || U&'\+0030D5\+0030AF', 'B'
    union all select 19 as id, 0 as k, U&'\+005B66\+006821\+006CD5\+004EBA' as s, 'A' as pos
    union all select 19, 1, '(' || U&'\+005B66' || ')', 'A'
    union all select 19, 2, U&'\+0030AC\+0030AF' || ')', 'F'
    union all select 19, 3, '(' || U&'\+0030AC\+0030AF', 'B'
    union all select 20 as id, 0 as k, U&'\+005B97\+006559\+006CD5\+004EBA' as s, 'A' as pos
    union all select 20, 1, '(' || U&'\+005B97' || ')', 'A'
    union all select 20, 2, U&'\+0030B7\+0030E6\+0030A6' || ')', 'F'
    union all select 20, 3, '(' || U&'\+0030B7\+0030E6\+0030A6', 'B'
    union all select 21 as id, 0 as k, U&'\+0066F4\+00751F\+004FDD\+008B77\+006CD5\+004EBA' as s, 'A' as pos
    union all select 21, 1, U&'\+0030DB\+0030B4' || ')', 'F'
    union all select 21, 2, '(' || U&'\+0030DB\+0030B4', 'B'
    union all select 22 as id, 0 as k, U&'\+0072EC\+007ACB\+00884C\+00653F\+006CD5\+004EBA' as s, 'A' as pos
    union all select 22, 1, U&'\+0030C9\+0030AF' || ')', 'F'
    union all select 22, 2, '(' || U&'\+0030C9\+0030AF', 'B'
    union all select 23 as id, 0 as k, U&'\+005730\+0065B9\+0072EC\+007ACB\+00884C\+00653F\+006CD5\+004EBA' as s, 'A' as pos
    union all select 23, 1, U&'\+0030C1\+0030C9\+0030AF' || ')', 'F'
    union all select 23, 2, '(' || U&'\+0030C1\+0030C9\+0030AF', 'B'
    union all select 24 as id, 0 as k, U&'\+004E2D\+00671F\+0076EE\+006A19\+007BA1\+007406\+006CD5\+004EBA' as s, 'A' as pos
    union all select 24, 1, U&'\+0030E2\+0030AF' || ')', 'F'
    union all select 24, 2, '(' || U&'\+0030E2\+0030AF', 'B'
    union all select 25 as id, 0 as k, U&'\+0056FD\+007ACB\+007814\+007A76\+00958B\+00767A\+006CD5\+004EBA' as s, 'A' as pos
    union all select 25, 1, U&'\+0030B1\+0030F3' || ')', 'F'
    union all select 25, 2, '(' || U&'\+0030B1\+0030F3', 'B'
    union all select 26 as id, 0 as k, U&'\+00884C\+00653F\+0057F7\+00884C\+006CD5\+004EBA' as s, 'A' as pos
    union all select 26, 1, U&'\+0030B7\+0030C4' || ')', 'F'
    union all select 26, 2, '(' || U&'\+0030B7\+0030C4', 'B'
    union all select 27 as id, 0 as k, U&'\+0056FD\+007ACB\+005927\+005B66\+006CD5\+004EBA' as s, 'A' as pos
    union all select 27, 1, U&'\+0030C0\+0030A4' || ')', 'F'
    union all select 27, 2, '(' || U&'\+0030C0\+0030A4', 'B'
    union all select 28 as id, 0 as k, U&'\+00516C\+007ACB\+005927\+005B66\+006CD5\+004EBA' as s, 'A' as pos
    union all select 28, 1, U&'\+0030C0\+0030A4' || ')', 'F'
    union all select 28, 2, '(' || U&'\+0030C0\+0030A4', 'B'
    union all select 29 as id, 0 as k, U&'\+005F01\+008B77\+0058EB\+006CD5\+004EBA' as s, 'A' as pos
    union all select 29, 1, U&'\+0030D9\+0030F3' || ')', 'F'
    union all select 29, 2, '(' || U&'\+0030D9\+0030F3', 'B'
    union all select 30 as id, 0 as k, U&'\+00884C\+00653F\+0066F8\+0058EB\+006CD5\+004EBA' as s, 'A' as pos
    union all select 30, 1, U&'\+0030AE\+0030E8' || ')', 'F'
    union all select 30, 2, '(' || U&'\+0030AE\+0030E8', 'B'
    union all select 31 as id, 0 as k, U&'\+0053F8\+006CD5\+0066F8\+0058EB\+006CD5\+004EBA' as s, 'A' as pos
    union all select 31, 1, U&'\+0030B7\+0030DB\+0030A6' || ')', 'F'
    union all select 31, 2, '(' || U&'\+0030B7\+0030DB\+0030A6', 'B'
    union all select 32 as id, 0 as k, U&'\+007A0E\+007406\+0058EB\+006CD5\+004EBA' as s, 'A' as pos
    union all select 32, 1, U&'\+0030BC\+0030A4' || ')', 'F'
    union all select 32, 2, '(' || U&'\+0030BC\+0030A4', 'B'
    union all select 33 as id, 0 as k, U&'\+00793E\+004F1A\+004FDD\+00967A\+0052B4\+0052D9\+0058EB\+006CD5\+004EBA' as s, 'A' as pos
    union all select 33, 1, U&'\+0030ED\+0030A6\+0030E0' || ')', 'F'
    union all select 33, 2, '(' || U&'\+0030ED\+0030A6\+0030E0', 'B'
    union all select 34 as id, 0 as k, U&'\+008FB2\+004E8B\+007D44\+005408\+006CD5\+004EBA' as s, 'A' as pos
    union all select 34, 1, U&'\+0030CE\+0030A6' || ')', 'F'
    union all select 34, 2, '(' || U&'\+0030CE\+0030A6', 'B'
    union all select 35 as id, 0 as k, U&'\+007BA1\+007406\+007D44\+005408\+006CD5\+004EBA' as s, 'A' as pos
    union all select 35, 1, U&'\+0030AB\+0030F3\+0030EA' || ')', 'F'
    union all select 35, 2, '(' || U&'\+0030AB\+0030F3\+0030EA', 'B'
    union all select 36 as id, 0 as k, U&'\+006709\+009650\+008CAC\+004EFB\+004E2D\+009593\+006CD5\+004EBA' as s, 'A' as pos
    union all select 36, 1, U&'\+0030C1\+0030E6\+0030A6' || ')', 'F'
    union all select 36, 2, '(' || U&'\+0030C1\+0030E6\+0030A6', 'B'
    union all select 37 as id, 0 as k, U&'\+007121\+009650\+008CAC\+004EFB\+004E2D\+009593\+006CD5\+004EBA' as s, 'A' as pos
    union all select 37, 1, U&'\+0030C1\+0030E6\+0030A6' || ')', 'F'
    union all select 37, 2, '(' || U&'\+0030C1\+0030E6\+0030A6', 'B'
    union all select 38 as id, 0 as k, U&'\+006709\+009650\+008CAC\+004EFB\+004E8B\+00696D\+007D44\+005408' as s, 'A' as pos
    union all select 39 as id, 0 as k, U&'\+005354\+00540C\+007D44\+005408' as s, 'A' as pos
    union all select 39, 1, '(' || U&'\+005354' || ')', 'A'
    union all select 40 as id, 0 as k, U&'\+008FB2\+00696D\+005354\+00540C\+007D44\+005408' as s, 'A' as pos
    union all select 41 as id, 0 as k, U&'\+006F01\+00696D\+005354\+00540C\+007D44\+005408' as s, 'A' as pos
    union all select 42 as id, 0 as k, U&'\+00751F\+006D3B\+005354\+00540C\+007D44\+005408' as s, 'A' as pos
    union all select 43 as id, 0 as k, U&'\+004FE1\+007528\+0091D1\+005EAB' as s, 'A' as pos
  ) v;

-- ==== 93_data_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（PostgreSQL）: 祝日の表（1955〜2099 年。dates_calendar 用）
-- tools/sql/gen_dates_ext.py で生成。手で編集しない。

truncate hikarikit.calendar_holiday;
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('1955-01-01', '元日'),
  ('1955-01-15', '成人の日'),
  ('1955-03-21', '春分の日'),
  ('1955-04-29', '天皇誕生日'),
  ('1955-05-03', '憲法記念日'),
  ('1955-05-05', 'こどもの日'),
  ('1955-09-24', '秋分の日'),
  ('1955-11-03', '文化の日'),
  ('1955-11-23', '勤労感謝の日'),
  ('1956-01-01', '元日'),
  ('1956-01-15', '成人の日'),
  ('1956-03-21', '春分の日'),
  ('1956-04-29', '天皇誕生日'),
  ('1956-05-03', '憲法記念日'),
  ('1956-05-05', 'こどもの日'),
  ('1956-09-23', '秋分の日'),
  ('1956-11-03', '文化の日'),
  ('1956-11-23', '勤労感謝の日'),
  ('1957-01-01', '元日'),
  ('1957-01-15', '成人の日'),
  ('1957-03-21', '春分の日'),
  ('1957-04-29', '天皇誕生日'),
  ('1957-05-03', '憲法記念日'),
  ('1957-05-05', 'こどもの日'),
  ('1957-09-23', '秋分の日'),
  ('1957-11-03', '文化の日'),
  ('1957-11-23', '勤労感謝の日'),
  ('1958-01-01', '元日'),
  ('1958-01-15', '成人の日'),
  ('1958-03-21', '春分の日'),
  ('1958-04-29', '天皇誕生日'),
  ('1958-05-03', '憲法記念日'),
  ('1958-05-05', 'こどもの日'),
  ('1958-09-23', '秋分の日'),
  ('1958-11-03', '文化の日'),
  ('1958-11-23', '勤労感謝の日'),
  ('1959-01-01', '元日'),
  ('1959-01-15', '成人の日'),
  ('1959-03-21', '春分の日'),
  ('1959-04-10', '結婚の儀'),
  ('1959-04-29', '天皇誕生日'),
  ('1959-05-03', '憲法記念日'),
  ('1959-05-05', 'こどもの日'),
  ('1959-09-24', '秋分の日'),
  ('1959-11-03', '文化の日'),
  ('1959-11-23', '勤労感謝の日'),
  ('1960-01-01', '元日'),
  ('1960-01-15', '成人の日'),
  ('1960-03-20', '春分の日'),
  ('1960-04-29', '天皇誕生日'),
  ('1960-05-03', '憲法記念日'),
  ('1960-05-05', 'こどもの日'),
  ('1960-09-23', '秋分の日'),
  ('1960-11-03', '文化の日'),
  ('1960-11-23', '勤労感謝の日'),
  ('1961-01-01', '元日'),
  ('1961-01-15', '成人の日'),
  ('1961-03-21', '春分の日'),
  ('1961-04-29', '天皇誕生日'),
  ('1961-05-03', '憲法記念日'),
  ('1961-05-05', 'こどもの日'),
  ('1961-09-23', '秋分の日'),
  ('1961-11-03', '文化の日'),
  ('1961-11-23', '勤労感謝の日'),
  ('1962-01-01', '元日'),
  ('1962-01-15', '成人の日'),
  ('1962-03-21', '春分の日'),
  ('1962-04-29', '天皇誕生日'),
  ('1962-05-03', '憲法記念日'),
  ('1962-05-05', 'こどもの日'),
  ('1962-09-23', '秋分の日'),
  ('1962-11-03', '文化の日'),
  ('1962-11-23', '勤労感謝の日'),
  ('1963-01-01', '元日'),
  ('1963-01-15', '成人の日'),
  ('1963-03-21', '春分の日'),
  ('1963-04-29', '天皇誕生日'),
  ('1963-05-03', '憲法記念日'),
  ('1963-05-05', 'こどもの日'),
  ('1963-09-24', '秋分の日'),
  ('1963-11-03', '文化の日'),
  ('1963-11-23', '勤労感謝の日'),
  ('1964-01-01', '元日'),
  ('1964-01-15', '成人の日'),
  ('1964-03-20', '春分の日'),
  ('1964-04-29', '天皇誕生日'),
  ('1964-05-03', '憲法記念日'),
  ('1964-05-05', 'こどもの日'),
  ('1964-09-23', '秋分の日'),
  ('1964-11-03', '文化の日'),
  ('1964-11-23', '勤労感謝の日'),
  ('1965-01-01', '元日'),
  ('1965-01-15', '成人の日'),
  ('1965-03-21', '春分の日'),
  ('1965-04-29', '天皇誕生日'),
  ('1965-05-03', '憲法記念日'),
  ('1965-05-05', 'こどもの日'),
  ('1965-09-23', '秋分の日'),
  ('1965-11-03', '文化の日'),
  ('1965-11-23', '勤労感謝の日'),
  ('1966-01-01', '元日'),
  ('1966-01-15', '成人の日'),
  ('1966-03-21', '春分の日'),
  ('1966-04-29', '天皇誕生日'),
  ('1966-05-03', '憲法記念日'),
  ('1966-05-05', 'こどもの日'),
  ('1966-09-15', '敬老の日'),
  ('1966-09-23', '秋分の日'),
  ('1966-10-10', '体育の日'),
  ('1966-11-03', '文化の日'),
  ('1966-11-23', '勤労感謝の日'),
  ('1967-01-01', '元日'),
  ('1967-01-15', '成人の日'),
  ('1967-02-11', '建国記念の日'),
  ('1967-03-21', '春分の日'),
  ('1967-04-29', '天皇誕生日'),
  ('1967-05-03', '憲法記念日'),
  ('1967-05-05', 'こどもの日'),
  ('1967-09-15', '敬老の日'),
  ('1967-09-24', '秋分の日'),
  ('1967-10-10', '体育の日'),
  ('1967-11-03', '文化の日'),
  ('1967-11-23', '勤労感謝の日'),
  ('1968-01-01', '元日'),
  ('1968-01-15', '成人の日'),
  ('1968-02-11', '建国記念の日'),
  ('1968-03-20', '春分の日'),
  ('1968-04-29', '天皇誕生日'),
  ('1968-05-03', '憲法記念日'),
  ('1968-05-05', 'こどもの日'),
  ('1968-09-15', '敬老の日'),
  ('1968-09-23', '秋分の日'),
  ('1968-10-10', '体育の日'),
  ('1968-11-03', '文化の日'),
  ('1968-11-23', '勤労感謝の日'),
  ('1969-01-01', '元日'),
  ('1969-01-15', '成人の日'),
  ('1969-02-11', '建国記念の日'),
  ('1969-03-21', '春分の日'),
  ('1969-04-29', '天皇誕生日'),
  ('1969-05-03', '憲法記念日'),
  ('1969-05-05', 'こどもの日'),
  ('1969-09-15', '敬老の日'),
  ('1969-09-23', '秋分の日'),
  ('1969-10-10', '体育の日'),
  ('1969-11-03', '文化の日'),
  ('1969-11-23', '勤労感謝の日'),
  ('1970-01-01', '元日'),
  ('1970-01-15', '成人の日'),
  ('1970-02-11', '建国記念の日'),
  ('1970-03-21', '春分の日'),
  ('1970-04-29', '天皇誕生日'),
  ('1970-05-03', '憲法記念日'),
  ('1970-05-05', 'こどもの日'),
  ('1970-09-15', '敬老の日'),
  ('1970-09-23', '秋分の日'),
  ('1970-10-10', '体育の日'),
  ('1970-11-03', '文化の日'),
  ('1970-11-23', '勤労感謝の日'),
  ('1971-01-01', '元日'),
  ('1971-01-15', '成人の日'),
  ('1971-02-11', '建国記念の日'),
  ('1971-03-21', '春分の日'),
  ('1971-04-29', '天皇誕生日'),
  ('1971-05-03', '憲法記念日'),
  ('1971-05-05', 'こどもの日'),
  ('1971-09-15', '敬老の日'),
  ('1971-09-24', '秋分の日'),
  ('1971-10-10', '体育の日'),
  ('1971-11-03', '文化の日'),
  ('1971-11-23', '勤労感謝の日'),
  ('1972-01-01', '元日'),
  ('1972-01-15', '成人の日'),
  ('1972-02-11', '建国記念の日'),
  ('1972-03-20', '春分の日'),
  ('1972-04-29', '天皇誕生日'),
  ('1972-05-03', '憲法記念日'),
  ('1972-05-05', 'こどもの日'),
  ('1972-09-15', '敬老の日'),
  ('1972-09-23', '秋分の日'),
  ('1972-10-10', '体育の日'),
  ('1972-11-03', '文化の日'),
  ('1972-11-23', '勤労感謝の日'),
  ('1973-01-01', '元日'),
  ('1973-01-15', '成人の日'),
  ('1973-02-11', '建国記念の日'),
  ('1973-03-21', '春分の日'),
  ('1973-04-29', '天皇誕生日'),
  ('1973-04-30', '休日'),
  ('1973-05-03', '憲法記念日'),
  ('1973-05-05', 'こどもの日'),
  ('1973-09-15', '敬老の日'),
  ('1973-09-23', '秋分の日'),
  ('1973-09-24', '休日'),
  ('1973-10-10', '体育の日'),
  ('1973-11-03', '文化の日'),
  ('1973-11-23', '勤労感謝の日'),
  ('1974-01-01', '元日'),
  ('1974-01-15', '成人の日'),
  ('1974-02-11', '建国記念の日'),
  ('1974-03-21', '春分の日'),
  ('1974-04-29', '天皇誕生日'),
  ('1974-05-03', '憲法記念日'),
  ('1974-05-05', 'こどもの日'),
  ('1974-05-06', '休日'),
  ('1974-09-15', '敬老の日'),
  ('1974-09-16', '休日'),
  ('1974-09-23', '秋分の日'),
  ('1974-10-10', '体育の日'),
  ('1974-11-03', '文化の日'),
  ('1974-11-04', '休日'),
  ('1974-11-23', '勤労感謝の日'),
  ('1975-01-01', '元日'),
  ('1975-01-15', '成人の日'),
  ('1975-02-11', '建国記念の日'),
  ('1975-03-21', '春分の日'),
  ('1975-04-29', '天皇誕生日'),
  ('1975-05-03', '憲法記念日'),
  ('1975-05-05', 'こどもの日'),
  ('1975-09-15', '敬老の日'),
  ('1975-09-24', '秋分の日'),
  ('1975-10-10', '体育の日'),
  ('1975-11-03', '文化の日'),
  ('1975-11-23', '勤労感謝の日'),
  ('1975-11-24', '休日'),
  ('1976-01-01', '元日'),
  ('1976-01-15', '成人の日'),
  ('1976-02-11', '建国記念の日'),
  ('1976-03-20', '春分の日'),
  ('1976-04-29', '天皇誕生日'),
  ('1976-05-03', '憲法記念日'),
  ('1976-05-05', 'こどもの日'),
  ('1976-09-15', '敬老の日'),
  ('1976-09-23', '秋分の日'),
  ('1976-10-10', '体育の日'),
  ('1976-10-11', '休日'),
  ('1976-11-03', '文化の日'),
  ('1976-11-23', '勤労感謝の日'),
  ('1977-01-01', '元日'),
  ('1977-01-15', '成人の日'),
  ('1977-02-11', '建国記念の日'),
  ('1977-03-21', '春分の日'),
  ('1977-04-29', '天皇誕生日'),
  ('1977-05-03', '憲法記念日'),
  ('1977-05-05', 'こどもの日'),
  ('1977-09-15', '敬老の日'),
  ('1977-09-23', '秋分の日'),
  ('1977-10-10', '体育の日'),
  ('1977-11-03', '文化の日'),
  ('1977-11-23', '勤労感謝の日'),
  ('1978-01-01', '元日'),
  ('1978-01-02', '休日'),
  ('1978-01-15', '成人の日'),
  ('1978-01-16', '休日'),
  ('1978-02-11', '建国記念の日'),
  ('1978-03-21', '春分の日'),
  ('1978-04-29', '天皇誕生日'),
  ('1978-05-03', '憲法記念日'),
  ('1978-05-05', 'こどもの日'),
  ('1978-09-15', '敬老の日'),
  ('1978-09-23', '秋分の日'),
  ('1978-10-10', '体育の日'),
  ('1978-11-03', '文化の日'),
  ('1978-11-23', '勤労感謝の日'),
  ('1979-01-01', '元日'),
  ('1979-01-15', '成人の日'),
  ('1979-02-11', '建国記念の日'),
  ('1979-02-12', '休日'),
  ('1979-03-21', '春分の日'),
  ('1979-04-29', '天皇誕生日'),
  ('1979-04-30', '休日'),
  ('1979-05-03', '憲法記念日'),
  ('1979-05-05', 'こどもの日'),
  ('1979-09-15', '敬老の日'),
  ('1979-09-24', '秋分の日'),
  ('1979-10-10', '体育の日'),
  ('1979-11-03', '文化の日'),
  ('1979-11-23', '勤労感謝の日'),
  ('1980-01-01', '元日'),
  ('1980-01-15', '成人の日'),
  ('1980-02-11', '建国記念の日'),
  ('1980-03-20', '春分の日'),
  ('1980-04-29', '天皇誕生日'),
  ('1980-05-03', '憲法記念日'),
  ('1980-05-05', 'こどもの日'),
  ('1980-09-15', '敬老の日'),
  ('1980-09-23', '秋分の日'),
  ('1980-10-10', '体育の日'),
  ('1980-11-03', '文化の日'),
  ('1980-11-23', '勤労感謝の日'),
  ('1980-11-24', '休日'),
  ('1981-01-01', '元日'),
  ('1981-01-15', '成人の日'),
  ('1981-02-11', '建国記念の日'),
  ('1981-03-21', '春分の日'),
  ('1981-04-29', '天皇誕生日'),
  ('1981-05-03', '憲法記念日'),
  ('1981-05-04', '休日'),
  ('1981-05-05', 'こどもの日'),
  ('1981-09-15', '敬老の日'),
  ('1981-09-23', '秋分の日'),
  ('1981-10-10', '体育の日'),
  ('1981-11-03', '文化の日'),
  ('1981-11-23', '勤労感謝の日'),
  ('1982-01-01', '元日'),
  ('1982-01-15', '成人の日'),
  ('1982-02-11', '建国記念の日'),
  ('1982-03-21', '春分の日'),
  ('1982-03-22', '休日'),
  ('1982-04-29', '天皇誕生日'),
  ('1982-05-03', '憲法記念日'),
  ('1982-05-05', 'こどもの日'),
  ('1982-09-15', '敬老の日'),
  ('1982-09-23', '秋分の日'),
  ('1982-10-10', '体育の日'),
  ('1982-10-11', '休日'),
  ('1982-11-03', '文化の日'),
  ('1982-11-23', '勤労感謝の日'),
  ('1983-01-01', '元日'),
  ('1983-01-15', '成人の日'),
  ('1983-02-11', '建国記念の日'),
  ('1983-03-21', '春分の日'),
  ('1983-04-29', '天皇誕生日'),
  ('1983-05-03', '憲法記念日'),
  ('1983-05-05', 'こどもの日'),
  ('1983-09-15', '敬老の日'),
  ('1983-09-23', '秋分の日'),
  ('1983-10-10', '体育の日'),
  ('1983-11-03', '文化の日'),
  ('1983-11-23', '勤労感謝の日'),
  ('1984-01-01', '元日'),
  ('1984-01-02', '休日'),
  ('1984-01-15', '成人の日'),
  ('1984-01-16', '休日'),
  ('1984-02-11', '建国記念の日'),
  ('1984-03-20', '春分の日'),
  ('1984-04-29', '天皇誕生日'),
  ('1984-04-30', '休日'),
  ('1984-05-03', '憲法記念日'),
  ('1984-05-05', 'こどもの日'),
  ('1984-09-15', '敬老の日'),
  ('1984-09-23', '秋分の日'),
  ('1984-09-24', '休日'),
  ('1984-10-10', '体育の日'),
  ('1984-11-03', '文化の日'),
  ('1984-11-23', '勤労感謝の日'),
  ('1985-01-01', '元日'),
  ('1985-01-15', '成人の日'),
  ('1985-02-11', '建国記念の日'),
  ('1985-03-21', '春分の日'),
  ('1985-04-29', '天皇誕生日'),
  ('1985-05-03', '憲法記念日'),
  ('1985-05-05', 'こどもの日'),
  ('1985-05-06', '休日'),
  ('1985-09-15', '敬老の日'),
  ('1985-09-16', '休日'),
  ('1985-09-23', '秋分の日'),
  ('1985-10-10', '体育の日'),
  ('1985-11-03', '文化の日'),
  ('1985-11-04', '休日'),
  ('1985-11-23', '勤労感謝の日'),
  ('1986-01-01', '元日'),
  ('1986-01-15', '成人の日'),
  ('1986-02-11', '建国記念の日'),
  ('1986-03-21', '春分の日'),
  ('1986-04-29', '天皇誕生日'),
  ('1986-05-03', '憲法記念日'),
  ('1986-05-05', 'こどもの日'),
  ('1986-09-15', '敬老の日'),
  ('1986-09-23', '秋分の日'),
  ('1986-10-10', '体育の日'),
  ('1986-11-03', '文化の日'),
  ('1986-11-23', '勤労感謝の日'),
  ('1986-11-24', '休日'),
  ('1987-01-01', '元日'),
  ('1987-01-15', '成人の日'),
  ('1987-02-11', '建国記念の日'),
  ('1987-03-21', '春分の日'),
  ('1987-04-29', '天皇誕生日'),
  ('1987-05-03', '憲法記念日'),
  ('1987-05-04', '休日'),
  ('1987-05-05', 'こどもの日'),
  ('1987-09-15', '敬老の日'),
  ('1987-09-23', '秋分の日'),
  ('1987-10-10', '体育の日'),
  ('1987-11-03', '文化の日'),
  ('1987-11-23', '勤労感謝の日'),
  ('1988-01-01', '元日'),
  ('1988-01-15', '成人の日'),
  ('1988-02-11', '建国記念の日'),
  ('1988-03-20', '春分の日'),
  ('1988-03-21', '休日'),
  ('1988-04-29', '天皇誕生日'),
  ('1988-05-03', '憲法記念日'),
  ('1988-05-04', '休日'),
  ('1988-05-05', 'こどもの日'),
  ('1988-09-15', '敬老の日'),
  ('1988-09-23', '秋分の日'),
  ('1988-10-10', '体育の日'),
  ('1988-11-03', '文化の日'),
  ('1988-11-23', '勤労感謝の日'),
  ('1989-01-01', '元日'),
  ('1989-01-02', '休日'),
  ('1989-01-15', '成人の日'),
  ('1989-01-16', '休日'),
  ('1989-02-11', '建国記念の日'),
  ('1989-02-24', '大喪の礼'),
  ('1989-03-21', '春分の日'),
  ('1989-04-29', 'みどりの日'),
  ('1989-05-03', '憲法記念日'),
  ('1989-05-04', '休日'),
  ('1989-05-05', 'こどもの日'),
  ('1989-09-15', '敬老の日'),
  ('1989-09-23', '秋分の日'),
  ('1989-10-10', '体育の日'),
  ('1989-11-03', '文化の日'),
  ('1989-11-23', '勤労感謝の日'),
  ('1989-12-23', '天皇誕生日'),
  ('1990-01-01', '元日'),
  ('1990-01-15', '成人の日'),
  ('1990-02-11', '建国記念の日'),
  ('1990-02-12', '休日'),
  ('1990-03-21', '春分の日'),
  ('1990-04-29', 'みどりの日'),
  ('1990-04-30', '休日'),
  ('1990-05-03', '憲法記念日'),
  ('1990-05-04', '休日'),
  ('1990-05-05', 'こどもの日'),
  ('1990-09-15', '敬老の日'),
  ('1990-09-23', '秋分の日'),
  ('1990-09-24', '休日'),
  ('1990-10-10', '体育の日'),
  ('1990-11-03', '文化の日'),
  ('1990-11-12', '即位礼正殿の儀'),
  ('1990-11-23', '勤労感謝の日'),
  ('1990-12-23', '天皇誕生日'),
  ('1990-12-24', '休日'),
  ('1991-01-01', '元日'),
  ('1991-01-15', '成人の日'),
  ('1991-02-11', '建国記念の日'),
  ('1991-03-21', '春分の日'),
  ('1991-04-29', 'みどりの日'),
  ('1991-05-03', '憲法記念日'),
  ('1991-05-04', '休日'),
  ('1991-05-05', 'こどもの日'),
  ('1991-05-06', '休日'),
  ('1991-09-15', '敬老の日'),
  ('1991-09-16', '休日'),
  ('1991-09-23', '秋分の日'),
  ('1991-10-10', '体育の日'),
  ('1991-11-03', '文化の日'),
  ('1991-11-04', '休日'),
  ('1991-11-23', '勤労感謝の日'),
  ('1991-12-23', '天皇誕生日'),
  ('1992-01-01', '元日'),
  ('1992-01-15', '成人の日'),
  ('1992-02-11', '建国記念の日'),
  ('1992-03-20', '春分の日'),
  ('1992-04-29', 'みどりの日'),
  ('1992-05-03', '憲法記念日'),
  ('1992-05-04', '休日'),
  ('1992-05-05', 'こどもの日'),
  ('1992-09-15', '敬老の日'),
  ('1992-09-23', '秋分の日'),
  ('1992-10-10', '体育の日'),
  ('1992-11-03', '文化の日'),
  ('1992-11-23', '勤労感謝の日'),
  ('1992-12-23', '天皇誕生日'),
  ('1993-01-01', '元日'),
  ('1993-01-15', '成人の日'),
  ('1993-02-11', '建国記念の日'),
  ('1993-03-20', '春分の日'),
  ('1993-04-29', 'みどりの日'),
  ('1993-05-03', '憲法記念日'),
  ('1993-05-04', '休日'),
  ('1993-05-05', 'こどもの日'),
  ('1993-06-09', '結婚の儀'),
  ('1993-09-15', '敬老の日'),
  ('1993-09-23', '秋分の日'),
  ('1993-10-10', '体育の日'),
  ('1993-10-11', '休日'),
  ('1993-11-03', '文化の日'),
  ('1993-11-23', '勤労感謝の日'),
  ('1993-12-23', '天皇誕生日'),
  ('1994-01-01', '元日'),
  ('1994-01-15', '成人の日'),
  ('1994-02-11', '建国記念の日'),
  ('1994-03-21', '春分の日'),
  ('1994-04-29', 'みどりの日'),
  ('1994-05-03', '憲法記念日'),
  ('1994-05-04', '休日'),
  ('1994-05-05', 'こどもの日'),
  ('1994-09-15', '敬老の日'),
  ('1994-09-23', '秋分の日'),
  ('1994-10-10', '体育の日'),
  ('1994-11-03', '文化の日'),
  ('1994-11-23', '勤労感謝の日'),
  ('1994-12-23', '天皇誕生日'),
  ('1995-01-01', '元日'),
  ('1995-01-02', '休日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('1995-01-15', '成人の日'),
  ('1995-01-16', '休日'),
  ('1995-02-11', '建国記念の日'),
  ('1995-03-21', '春分の日'),
  ('1995-04-29', 'みどりの日'),
  ('1995-05-03', '憲法記念日'),
  ('1995-05-04', '休日'),
  ('1995-05-05', 'こどもの日'),
  ('1995-09-15', '敬老の日'),
  ('1995-09-23', '秋分の日'),
  ('1995-10-10', '体育の日'),
  ('1995-11-03', '文化の日'),
  ('1995-11-23', '勤労感謝の日'),
  ('1995-12-23', '天皇誕生日'),
  ('1996-01-01', '元日'),
  ('1996-01-15', '成人の日'),
  ('1996-02-11', '建国記念の日'),
  ('1996-02-12', '休日'),
  ('1996-03-20', '春分の日'),
  ('1996-04-29', 'みどりの日'),
  ('1996-05-03', '憲法記念日'),
  ('1996-05-04', '休日'),
  ('1996-05-05', 'こどもの日'),
  ('1996-05-06', '休日'),
  ('1996-07-20', '海の日'),
  ('1996-09-15', '敬老の日'),
  ('1996-09-16', '休日'),
  ('1996-09-23', '秋分の日'),
  ('1996-10-10', '体育の日'),
  ('1996-11-03', '文化の日'),
  ('1996-11-04', '休日'),
  ('1996-11-23', '勤労感謝の日'),
  ('1996-12-23', '天皇誕生日'),
  ('1997-01-01', '元日'),
  ('1997-01-15', '成人の日'),
  ('1997-02-11', '建国記念の日'),
  ('1997-03-20', '春分の日'),
  ('1997-04-29', 'みどりの日'),
  ('1997-05-03', '憲法記念日'),
  ('1997-05-05', 'こどもの日'),
  ('1997-07-20', '海の日'),
  ('1997-07-21', '休日'),
  ('1997-09-15', '敬老の日'),
  ('1997-09-23', '秋分の日'),
  ('1997-10-10', '体育の日'),
  ('1997-11-03', '文化の日'),
  ('1997-11-23', '勤労感謝の日'),
  ('1997-11-24', '休日'),
  ('1997-12-23', '天皇誕生日'),
  ('1998-01-01', '元日'),
  ('1998-01-15', '成人の日'),
  ('1998-02-11', '建国記念の日'),
  ('1998-03-21', '春分の日'),
  ('1998-04-29', 'みどりの日'),
  ('1998-05-03', '憲法記念日'),
  ('1998-05-04', '休日'),
  ('1998-05-05', 'こどもの日'),
  ('1998-07-20', '海の日'),
  ('1998-09-15', '敬老の日'),
  ('1998-09-23', '秋分の日'),
  ('1998-10-10', '体育の日'),
  ('1998-11-03', '文化の日'),
  ('1998-11-23', '勤労感謝の日'),
  ('1998-12-23', '天皇誕生日'),
  ('1999-01-01', '元日'),
  ('1999-01-15', '成人の日'),
  ('1999-02-11', '建国記念の日'),
  ('1999-03-21', '春分の日'),
  ('1999-03-22', '休日'),
  ('1999-04-29', 'みどりの日'),
  ('1999-05-03', '憲法記念日'),
  ('1999-05-04', '休日'),
  ('1999-05-05', 'こどもの日'),
  ('1999-07-20', '海の日'),
  ('1999-09-15', '敬老の日'),
  ('1999-09-23', '秋分の日'),
  ('1999-10-10', '体育の日'),
  ('1999-10-11', '休日'),
  ('1999-11-03', '文化の日'),
  ('1999-11-23', '勤労感謝の日'),
  ('1999-12-23', '天皇誕生日'),
  ('2000-01-01', '元日'),
  ('2000-01-10', '成人の日'),
  ('2000-02-11', '建国記念の日'),
  ('2000-03-20', '春分の日'),
  ('2000-04-29', 'みどりの日'),
  ('2000-05-03', '憲法記念日'),
  ('2000-05-04', '休日'),
  ('2000-05-05', 'こどもの日'),
  ('2000-07-20', '海の日'),
  ('2000-09-15', '敬老の日'),
  ('2000-09-23', '秋分の日'),
  ('2000-10-09', '体育の日'),
  ('2000-11-03', '文化の日'),
  ('2000-11-23', '勤労感謝の日'),
  ('2000-12-23', '天皇誕生日'),
  ('2001-01-01', '元日'),
  ('2001-01-08', '成人の日'),
  ('2001-02-11', '建国記念の日'),
  ('2001-02-12', '休日'),
  ('2001-03-20', '春分の日'),
  ('2001-04-29', 'みどりの日'),
  ('2001-04-30', '休日'),
  ('2001-05-03', '憲法記念日'),
  ('2001-05-04', '休日'),
  ('2001-05-05', 'こどもの日'),
  ('2001-07-20', '海の日'),
  ('2001-09-15', '敬老の日'),
  ('2001-09-23', '秋分の日'),
  ('2001-09-24', '休日'),
  ('2001-10-08', '体育の日'),
  ('2001-11-03', '文化の日'),
  ('2001-11-23', '勤労感謝の日'),
  ('2001-12-23', '天皇誕生日'),
  ('2001-12-24', '休日'),
  ('2002-01-01', '元日'),
  ('2002-01-14', '成人の日'),
  ('2002-02-11', '建国記念の日'),
  ('2002-03-21', '春分の日'),
  ('2002-04-29', 'みどりの日'),
  ('2002-05-03', '憲法記念日'),
  ('2002-05-04', '休日'),
  ('2002-05-05', 'こどもの日'),
  ('2002-05-06', '休日'),
  ('2002-07-20', '海の日'),
  ('2002-09-15', '敬老の日'),
  ('2002-09-16', '休日'),
  ('2002-09-23', '秋分の日'),
  ('2002-10-14', '体育の日'),
  ('2002-11-03', '文化の日'),
  ('2002-11-04', '休日'),
  ('2002-11-23', '勤労感謝の日'),
  ('2002-12-23', '天皇誕生日'),
  ('2003-01-01', '元日'),
  ('2003-01-13', '成人の日'),
  ('2003-02-11', '建国記念の日'),
  ('2003-03-21', '春分の日'),
  ('2003-04-29', 'みどりの日'),
  ('2003-05-03', '憲法記念日'),
  ('2003-05-05', 'こどもの日'),
  ('2003-07-21', '海の日'),
  ('2003-09-15', '敬老の日'),
  ('2003-09-23', '秋分の日'),
  ('2003-10-13', '体育の日'),
  ('2003-11-03', '文化の日'),
  ('2003-11-23', '勤労感謝の日'),
  ('2003-11-24', '休日'),
  ('2003-12-23', '天皇誕生日'),
  ('2004-01-01', '元日'),
  ('2004-01-12', '成人の日'),
  ('2004-02-11', '建国記念の日'),
  ('2004-03-20', '春分の日'),
  ('2004-04-29', 'みどりの日'),
  ('2004-05-03', '憲法記念日'),
  ('2004-05-04', '休日'),
  ('2004-05-05', 'こどもの日'),
  ('2004-07-19', '海の日'),
  ('2004-09-20', '敬老の日'),
  ('2004-09-23', '秋分の日'),
  ('2004-10-11', '体育の日'),
  ('2004-11-03', '文化の日'),
  ('2004-11-23', '勤労感謝の日'),
  ('2004-12-23', '天皇誕生日'),
  ('2005-01-01', '元日'),
  ('2005-01-10', '成人の日'),
  ('2005-02-11', '建国記念の日'),
  ('2005-03-20', '春分の日'),
  ('2005-03-21', '休日'),
  ('2005-04-29', 'みどりの日'),
  ('2005-05-03', '憲法記念日'),
  ('2005-05-04', '休日'),
  ('2005-05-05', 'こどもの日'),
  ('2005-07-18', '海の日'),
  ('2005-09-19', '敬老の日'),
  ('2005-09-23', '秋分の日'),
  ('2005-10-10', '体育の日'),
  ('2005-11-03', '文化の日'),
  ('2005-11-23', '勤労感謝の日'),
  ('2005-12-23', '天皇誕生日'),
  ('2006-01-01', '元日'),
  ('2006-01-02', '休日'),
  ('2006-01-09', '成人の日'),
  ('2006-02-11', '建国記念の日'),
  ('2006-03-21', '春分の日'),
  ('2006-04-29', 'みどりの日'),
  ('2006-05-03', '憲法記念日'),
  ('2006-05-04', '休日'),
  ('2006-05-05', 'こどもの日'),
  ('2006-07-17', '海の日'),
  ('2006-09-18', '敬老の日'),
  ('2006-09-23', '秋分の日'),
  ('2006-10-09', '体育の日'),
  ('2006-11-03', '文化の日'),
  ('2006-11-23', '勤労感謝の日'),
  ('2006-12-23', '天皇誕生日'),
  ('2007-01-01', '元日'),
  ('2007-01-08', '成人の日'),
  ('2007-02-11', '建国記念の日'),
  ('2007-02-12', '休日'),
  ('2007-03-21', '春分の日'),
  ('2007-04-29', '昭和の日'),
  ('2007-04-30', '休日'),
  ('2007-05-03', '憲法記念日'),
  ('2007-05-04', 'みどりの日'),
  ('2007-05-05', 'こどもの日'),
  ('2007-07-16', '海の日'),
  ('2007-09-17', '敬老の日'),
  ('2007-09-23', '秋分の日'),
  ('2007-09-24', '休日'),
  ('2007-10-08', '体育の日'),
  ('2007-11-03', '文化の日'),
  ('2007-11-23', '勤労感謝の日'),
  ('2007-12-23', '天皇誕生日'),
  ('2007-12-24', '休日'),
  ('2008-01-01', '元日'),
  ('2008-01-14', '成人の日'),
  ('2008-02-11', '建国記念の日'),
  ('2008-03-20', '春分の日'),
  ('2008-04-29', '昭和の日'),
  ('2008-05-03', '憲法記念日'),
  ('2008-05-04', 'みどりの日'),
  ('2008-05-05', 'こどもの日'),
  ('2008-05-06', '休日'),
  ('2008-07-21', '海の日'),
  ('2008-09-15', '敬老の日'),
  ('2008-09-23', '秋分の日'),
  ('2008-10-13', '体育の日'),
  ('2008-11-03', '文化の日'),
  ('2008-11-23', '勤労感謝の日'),
  ('2008-11-24', '休日'),
  ('2008-12-23', '天皇誕生日'),
  ('2009-01-01', '元日'),
  ('2009-01-12', '成人の日'),
  ('2009-02-11', '建国記念の日'),
  ('2009-03-20', '春分の日'),
  ('2009-04-29', '昭和の日'),
  ('2009-05-03', '憲法記念日'),
  ('2009-05-04', 'みどりの日'),
  ('2009-05-05', 'こどもの日'),
  ('2009-05-06', '休日'),
  ('2009-07-20', '海の日'),
  ('2009-09-21', '敬老の日'),
  ('2009-09-22', '休日'),
  ('2009-09-23', '秋分の日'),
  ('2009-10-12', '体育の日'),
  ('2009-11-03', '文化の日'),
  ('2009-11-23', '勤労感謝の日'),
  ('2009-12-23', '天皇誕生日'),
  ('2010-01-01', '元日'),
  ('2010-01-11', '成人の日'),
  ('2010-02-11', '建国記念の日'),
  ('2010-03-21', '春分の日'),
  ('2010-03-22', '休日'),
  ('2010-04-29', '昭和の日'),
  ('2010-05-03', '憲法記念日'),
  ('2010-05-04', 'みどりの日'),
  ('2010-05-05', 'こどもの日'),
  ('2010-07-19', '海の日'),
  ('2010-09-20', '敬老の日'),
  ('2010-09-23', '秋分の日'),
  ('2010-10-11', '体育の日'),
  ('2010-11-03', '文化の日'),
  ('2010-11-23', '勤労感謝の日'),
  ('2010-12-23', '天皇誕生日'),
  ('2011-01-01', '元日'),
  ('2011-01-10', '成人の日'),
  ('2011-02-11', '建国記念の日'),
  ('2011-03-21', '春分の日'),
  ('2011-04-29', '昭和の日'),
  ('2011-05-03', '憲法記念日'),
  ('2011-05-04', 'みどりの日'),
  ('2011-05-05', 'こどもの日'),
  ('2011-07-18', '海の日'),
  ('2011-09-19', '敬老の日'),
  ('2011-09-23', '秋分の日'),
  ('2011-10-10', '体育の日'),
  ('2011-11-03', '文化の日'),
  ('2011-11-23', '勤労感謝の日'),
  ('2011-12-23', '天皇誕生日'),
  ('2012-01-01', '元日'),
  ('2012-01-02', '休日'),
  ('2012-01-09', '成人の日'),
  ('2012-02-11', '建国記念の日'),
  ('2012-03-20', '春分の日'),
  ('2012-04-29', '昭和の日'),
  ('2012-04-30', '休日'),
  ('2012-05-03', '憲法記念日'),
  ('2012-05-04', 'みどりの日'),
  ('2012-05-05', 'こどもの日'),
  ('2012-07-16', '海の日'),
  ('2012-09-17', '敬老の日'),
  ('2012-09-22', '秋分の日'),
  ('2012-10-08', '体育の日'),
  ('2012-11-03', '文化の日'),
  ('2012-11-23', '勤労感謝の日'),
  ('2012-12-23', '天皇誕生日'),
  ('2012-12-24', '休日'),
  ('2013-01-01', '元日'),
  ('2013-01-14', '成人の日'),
  ('2013-02-11', '建国記念の日'),
  ('2013-03-20', '春分の日'),
  ('2013-04-29', '昭和の日'),
  ('2013-05-03', '憲法記念日'),
  ('2013-05-04', 'みどりの日'),
  ('2013-05-05', 'こどもの日'),
  ('2013-05-06', '休日'),
  ('2013-07-15', '海の日'),
  ('2013-09-16', '敬老の日'),
  ('2013-09-23', '秋分の日'),
  ('2013-10-14', '体育の日'),
  ('2013-11-03', '文化の日'),
  ('2013-11-04', '休日'),
  ('2013-11-23', '勤労感謝の日'),
  ('2013-12-23', '天皇誕生日'),
  ('2014-01-01', '元日'),
  ('2014-01-13', '成人の日'),
  ('2014-02-11', '建国記念の日'),
  ('2014-03-21', '春分の日'),
  ('2014-04-29', '昭和の日'),
  ('2014-05-03', '憲法記念日'),
  ('2014-05-04', 'みどりの日'),
  ('2014-05-05', 'こどもの日'),
  ('2014-05-06', '休日'),
  ('2014-07-21', '海の日'),
  ('2014-09-15', '敬老の日'),
  ('2014-09-23', '秋分の日'),
  ('2014-10-13', '体育の日'),
  ('2014-11-03', '文化の日'),
  ('2014-11-23', '勤労感謝の日'),
  ('2014-11-24', '休日'),
  ('2014-12-23', '天皇誕生日'),
  ('2015-01-01', '元日'),
  ('2015-01-12', '成人の日'),
  ('2015-02-11', '建国記念の日'),
  ('2015-03-21', '春分の日'),
  ('2015-04-29', '昭和の日'),
  ('2015-05-03', '憲法記念日'),
  ('2015-05-04', 'みどりの日'),
  ('2015-05-05', 'こどもの日'),
  ('2015-05-06', '休日'),
  ('2015-07-20', '海の日'),
  ('2015-09-21', '敬老の日'),
  ('2015-09-22', '休日'),
  ('2015-09-23', '秋分の日'),
  ('2015-10-12', '体育の日'),
  ('2015-11-03', '文化の日'),
  ('2015-11-23', '勤労感謝の日'),
  ('2015-12-23', '天皇誕生日'),
  ('2016-01-01', '元日'),
  ('2016-01-11', '成人の日'),
  ('2016-02-11', '建国記念の日'),
  ('2016-03-20', '春分の日'),
  ('2016-03-21', '休日'),
  ('2016-04-29', '昭和の日'),
  ('2016-05-03', '憲法記念日'),
  ('2016-05-04', 'みどりの日'),
  ('2016-05-05', 'こどもの日'),
  ('2016-07-18', '海の日'),
  ('2016-08-11', '山の日'),
  ('2016-09-19', '敬老の日'),
  ('2016-09-22', '秋分の日'),
  ('2016-10-10', '体育の日'),
  ('2016-11-03', '文化の日'),
  ('2016-11-23', '勤労感謝の日'),
  ('2016-12-23', '天皇誕生日'),
  ('2017-01-01', '元日'),
  ('2017-01-02', '休日'),
  ('2017-01-09', '成人の日'),
  ('2017-02-11', '建国記念の日'),
  ('2017-03-20', '春分の日'),
  ('2017-04-29', '昭和の日'),
  ('2017-05-03', '憲法記念日'),
  ('2017-05-04', 'みどりの日'),
  ('2017-05-05', 'こどもの日'),
  ('2017-07-17', '海の日'),
  ('2017-08-11', '山の日'),
  ('2017-09-18', '敬老の日'),
  ('2017-09-23', '秋分の日'),
  ('2017-10-09', '体育の日'),
  ('2017-11-03', '文化の日'),
  ('2017-11-23', '勤労感謝の日'),
  ('2017-12-23', '天皇誕生日'),
  ('2018-01-01', '元日'),
  ('2018-01-08', '成人の日'),
  ('2018-02-11', '建国記念の日'),
  ('2018-02-12', '休日'),
  ('2018-03-21', '春分の日'),
  ('2018-04-29', '昭和の日'),
  ('2018-04-30', '休日'),
  ('2018-05-03', '憲法記念日'),
  ('2018-05-04', 'みどりの日'),
  ('2018-05-05', 'こどもの日'),
  ('2018-07-16', '海の日'),
  ('2018-08-11', '山の日'),
  ('2018-09-17', '敬老の日'),
  ('2018-09-23', '秋分の日'),
  ('2018-09-24', '休日'),
  ('2018-10-08', '体育の日'),
  ('2018-11-03', '文化の日'),
  ('2018-11-23', '勤労感謝の日'),
  ('2018-12-23', '天皇誕生日'),
  ('2018-12-24', '休日'),
  ('2019-01-01', '元日'),
  ('2019-01-14', '成人の日'),
  ('2019-02-11', '建国記念の日'),
  ('2019-03-21', '春分の日'),
  ('2019-04-29', '昭和の日'),
  ('2019-04-30', '休日'),
  ('2019-05-01', '休日（祝日扱い）'),
  ('2019-05-02', '休日'),
  ('2019-05-03', '憲法記念日'),
  ('2019-05-04', 'みどりの日'),
  ('2019-05-05', 'こどもの日'),
  ('2019-05-06', '休日'),
  ('2019-07-15', '海の日'),
  ('2019-08-11', '山の日'),
  ('2019-08-12', '休日'),
  ('2019-09-16', '敬老の日'),
  ('2019-09-23', '秋分の日'),
  ('2019-10-14', '体育の日（スポーツの日）'),
  ('2019-10-22', '休日（祝日扱い）'),
  ('2019-11-03', '文化の日'),
  ('2019-11-04', '休日'),
  ('2019-11-23', '勤労感謝の日'),
  ('2020-01-01', '元日'),
  ('2020-01-13', '成人の日'),
  ('2020-02-11', '建国記念の日'),
  ('2020-02-23', '天皇誕生日'),
  ('2020-02-24', '休日'),
  ('2020-03-20', '春分の日'),
  ('2020-04-29', '昭和の日'),
  ('2020-05-03', '憲法記念日'),
  ('2020-05-04', 'みどりの日'),
  ('2020-05-05', 'こどもの日'),
  ('2020-05-06', '休日'),
  ('2020-07-23', '海の日'),
  ('2020-07-24', 'スポーツの日'),
  ('2020-08-10', '山の日'),
  ('2020-09-21', '敬老の日'),
  ('2020-09-22', '秋分の日'),
  ('2020-11-03', '文化の日'),
  ('2020-11-23', '勤労感謝の日'),
  ('2021-01-01', '元日'),
  ('2021-01-11', '成人の日'),
  ('2021-02-11', '建国記念の日'),
  ('2021-02-23', '天皇誕生日'),
  ('2021-03-20', '春分の日'),
  ('2021-04-29', '昭和の日'),
  ('2021-05-03', '憲法記念日'),
  ('2021-05-04', 'みどりの日'),
  ('2021-05-05', 'こどもの日'),
  ('2021-07-22', '海の日'),
  ('2021-07-23', 'スポーツの日'),
  ('2021-08-08', '山の日'),
  ('2021-08-09', '休日'),
  ('2021-09-20', '敬老の日'),
  ('2021-09-23', '秋分の日'),
  ('2021-11-03', '文化の日'),
  ('2021-11-23', '勤労感謝の日'),
  ('2022-01-01', '元日'),
  ('2022-01-10', '成人の日'),
  ('2022-02-11', '建国記念の日'),
  ('2022-02-23', '天皇誕生日'),
  ('2022-03-21', '春分の日'),
  ('2022-04-29', '昭和の日'),
  ('2022-05-03', '憲法記念日'),
  ('2022-05-04', 'みどりの日'),
  ('2022-05-05', 'こどもの日'),
  ('2022-07-18', '海の日'),
  ('2022-08-11', '山の日'),
  ('2022-09-19', '敬老の日'),
  ('2022-09-23', '秋分の日'),
  ('2022-10-10', 'スポーツの日'),
  ('2022-11-03', '文化の日'),
  ('2022-11-23', '勤労感謝の日'),
  ('2023-01-01', '元日'),
  ('2023-01-02', '休日'),
  ('2023-01-09', '成人の日'),
  ('2023-02-11', '建国記念の日'),
  ('2023-02-23', '天皇誕生日'),
  ('2023-03-21', '春分の日'),
  ('2023-04-29', '昭和の日'),
  ('2023-05-03', '憲法記念日'),
  ('2023-05-04', 'みどりの日'),
  ('2023-05-05', 'こどもの日'),
  ('2023-07-17', '海の日'),
  ('2023-08-11', '山の日'),
  ('2023-09-18', '敬老の日'),
  ('2023-09-23', '秋分の日'),
  ('2023-10-09', 'スポーツの日'),
  ('2023-11-03', '文化の日'),
  ('2023-11-23', '勤労感謝の日'),
  ('2024-01-01', '元日'),
  ('2024-01-08', '成人の日'),
  ('2024-02-11', '建国記念の日'),
  ('2024-02-12', '休日'),
  ('2024-02-23', '天皇誕生日'),
  ('2024-03-20', '春分の日'),
  ('2024-04-29', '昭和の日'),
  ('2024-05-03', '憲法記念日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('2024-05-04', 'みどりの日'),
  ('2024-05-05', 'こどもの日'),
  ('2024-05-06', '休日'),
  ('2024-07-15', '海の日'),
  ('2024-08-11', '山の日'),
  ('2024-08-12', '休日'),
  ('2024-09-16', '敬老の日'),
  ('2024-09-22', '秋分の日'),
  ('2024-09-23', '休日'),
  ('2024-10-14', 'スポーツの日'),
  ('2024-11-03', '文化の日'),
  ('2024-11-04', '休日'),
  ('2024-11-23', '勤労感謝の日'),
  ('2025-01-01', '元日'),
  ('2025-01-13', '成人の日'),
  ('2025-02-11', '建国記念の日'),
  ('2025-02-23', '天皇誕生日'),
  ('2025-02-24', '休日'),
  ('2025-03-20', '春分の日'),
  ('2025-04-29', '昭和の日'),
  ('2025-05-03', '憲法記念日'),
  ('2025-05-04', 'みどりの日'),
  ('2025-05-05', 'こどもの日'),
  ('2025-05-06', '休日'),
  ('2025-07-21', '海の日'),
  ('2025-08-11', '山の日'),
  ('2025-09-15', '敬老の日'),
  ('2025-09-23', '秋分の日'),
  ('2025-10-13', 'スポーツの日'),
  ('2025-11-03', '文化の日'),
  ('2025-11-23', '勤労感謝の日'),
  ('2025-11-24', '休日'),
  ('2026-01-01', '元日'),
  ('2026-01-12', '成人の日'),
  ('2026-02-11', '建国記念の日'),
  ('2026-02-23', '天皇誕生日'),
  ('2026-03-20', '春分の日'),
  ('2026-04-29', '昭和の日'),
  ('2026-05-03', '憲法記念日'),
  ('2026-05-04', 'みどりの日'),
  ('2026-05-05', 'こどもの日'),
  ('2026-05-06', '休日'),
  ('2026-07-20', '海の日'),
  ('2026-08-11', '山の日'),
  ('2026-09-21', '敬老の日'),
  ('2026-09-22', '休日'),
  ('2026-09-23', '秋分の日'),
  ('2026-10-12', 'スポーツの日'),
  ('2026-11-03', '文化の日'),
  ('2026-11-23', '勤労感謝の日'),
  ('2027-01-01', '元日'),
  ('2027-01-11', '成人の日'),
  ('2027-02-11', '建国記念の日'),
  ('2027-02-23', '天皇誕生日'),
  ('2027-03-21', '春分の日'),
  ('2027-03-22', '休日'),
  ('2027-04-29', '昭和の日'),
  ('2027-05-03', '憲法記念日'),
  ('2027-05-04', 'みどりの日'),
  ('2027-05-05', 'こどもの日'),
  ('2027-07-19', '海の日'),
  ('2027-08-11', '山の日'),
  ('2027-09-20', '敬老の日'),
  ('2027-09-23', '秋分の日'),
  ('2027-10-11', 'スポーツの日'),
  ('2027-11-03', '文化の日'),
  ('2027-11-23', '勤労感謝の日'),
  ('2028-01-01', '元日'),
  ('2028-01-10', '成人の日'),
  ('2028-02-11', '建国記念の日'),
  ('2028-02-23', '天皇誕生日'),
  ('2028-03-20', '春分の日'),
  ('2028-04-29', '昭和の日'),
  ('2028-05-03', '憲法記念日'),
  ('2028-05-04', 'みどりの日'),
  ('2028-05-05', 'こどもの日'),
  ('2028-07-17', '海の日'),
  ('2028-08-11', '山の日'),
  ('2028-09-18', '敬老の日'),
  ('2028-09-22', '秋分の日'),
  ('2028-10-09', 'スポーツの日'),
  ('2028-11-03', '文化の日'),
  ('2028-11-23', '勤労感謝の日'),
  ('2029-01-01', '元日'),
  ('2029-01-08', '成人の日'),
  ('2029-02-11', '建国記念の日'),
  ('2029-02-12', '休日'),
  ('2029-02-23', '天皇誕生日'),
  ('2029-03-20', '春分の日'),
  ('2029-04-29', '昭和の日'),
  ('2029-04-30', '休日'),
  ('2029-05-03', '憲法記念日'),
  ('2029-05-04', 'みどりの日'),
  ('2029-05-05', 'こどもの日'),
  ('2029-07-16', '海の日'),
  ('2029-08-11', '山の日'),
  ('2029-09-17', '敬老の日'),
  ('2029-09-23', '秋分の日'),
  ('2029-09-24', '休日'),
  ('2029-10-08', 'スポーツの日'),
  ('2029-11-03', '文化の日'),
  ('2029-11-23', '勤労感謝の日'),
  ('2030-01-01', '元日'),
  ('2030-01-14', '成人の日'),
  ('2030-02-11', '建国記念の日'),
  ('2030-02-23', '天皇誕生日'),
  ('2030-03-20', '春分の日'),
  ('2030-04-29', '昭和の日'),
  ('2030-05-03', '憲法記念日'),
  ('2030-05-04', 'みどりの日'),
  ('2030-05-05', 'こどもの日'),
  ('2030-05-06', '休日'),
  ('2030-07-15', '海の日'),
  ('2030-08-11', '山の日'),
  ('2030-08-12', '休日'),
  ('2030-09-16', '敬老の日'),
  ('2030-09-23', '秋分の日'),
  ('2030-10-14', 'スポーツの日'),
  ('2030-11-03', '文化の日'),
  ('2030-11-04', '休日'),
  ('2030-11-23', '勤労感謝の日'),
  ('2031-01-01', '元日'),
  ('2031-01-13', '成人の日'),
  ('2031-02-11', '建国記念の日'),
  ('2031-02-23', '天皇誕生日'),
  ('2031-02-24', '休日'),
  ('2031-03-21', '春分の日'),
  ('2031-04-29', '昭和の日'),
  ('2031-05-03', '憲法記念日'),
  ('2031-05-04', 'みどりの日'),
  ('2031-05-05', 'こどもの日'),
  ('2031-05-06', '休日'),
  ('2031-07-21', '海の日'),
  ('2031-08-11', '山の日'),
  ('2031-09-15', '敬老の日'),
  ('2031-09-23', '秋分の日'),
  ('2031-10-13', 'スポーツの日'),
  ('2031-11-03', '文化の日'),
  ('2031-11-23', '勤労感謝の日'),
  ('2031-11-24', '休日'),
  ('2032-01-01', '元日'),
  ('2032-01-12', '成人の日'),
  ('2032-02-11', '建国記念の日'),
  ('2032-02-23', '天皇誕生日'),
  ('2032-03-20', '春分の日'),
  ('2032-04-29', '昭和の日'),
  ('2032-05-03', '憲法記念日'),
  ('2032-05-04', 'みどりの日'),
  ('2032-05-05', 'こどもの日'),
  ('2032-07-19', '海の日'),
  ('2032-08-11', '山の日'),
  ('2032-09-20', '敬老の日'),
  ('2032-09-21', '休日'),
  ('2032-09-22', '秋分の日'),
  ('2032-10-11', 'スポーツの日'),
  ('2032-11-03', '文化の日'),
  ('2032-11-23', '勤労感謝の日'),
  ('2033-01-01', '元日'),
  ('2033-01-10', '成人の日'),
  ('2033-02-11', '建国記念の日'),
  ('2033-02-23', '天皇誕生日'),
  ('2033-03-20', '春分の日'),
  ('2033-03-21', '休日'),
  ('2033-04-29', '昭和の日'),
  ('2033-05-03', '憲法記念日'),
  ('2033-05-04', 'みどりの日'),
  ('2033-05-05', 'こどもの日'),
  ('2033-07-18', '海の日'),
  ('2033-08-11', '山の日'),
  ('2033-09-19', '敬老の日'),
  ('2033-09-23', '秋分の日'),
  ('2033-10-10', 'スポーツの日'),
  ('2033-11-03', '文化の日'),
  ('2033-11-23', '勤労感謝の日'),
  ('2034-01-01', '元日'),
  ('2034-01-02', '休日'),
  ('2034-01-09', '成人の日'),
  ('2034-02-11', '建国記念の日'),
  ('2034-02-23', '天皇誕生日'),
  ('2034-03-20', '春分の日'),
  ('2034-04-29', '昭和の日'),
  ('2034-05-03', '憲法記念日'),
  ('2034-05-04', 'みどりの日'),
  ('2034-05-05', 'こどもの日'),
  ('2034-07-17', '海の日'),
  ('2034-08-11', '山の日'),
  ('2034-09-18', '敬老の日'),
  ('2034-09-23', '秋分の日'),
  ('2034-10-09', 'スポーツの日'),
  ('2034-11-03', '文化の日'),
  ('2034-11-23', '勤労感謝の日'),
  ('2035-01-01', '元日'),
  ('2035-01-08', '成人の日'),
  ('2035-02-11', '建国記念の日'),
  ('2035-02-12', '休日'),
  ('2035-02-23', '天皇誕生日'),
  ('2035-03-21', '春分の日'),
  ('2035-04-29', '昭和の日'),
  ('2035-04-30', '休日'),
  ('2035-05-03', '憲法記念日'),
  ('2035-05-04', 'みどりの日'),
  ('2035-05-05', 'こどもの日'),
  ('2035-07-16', '海の日'),
  ('2035-08-11', '山の日'),
  ('2035-09-17', '敬老の日'),
  ('2035-09-23', '秋分の日'),
  ('2035-09-24', '休日'),
  ('2035-10-08', 'スポーツの日'),
  ('2035-11-03', '文化の日'),
  ('2035-11-23', '勤労感謝の日'),
  ('2036-01-01', '元日'),
  ('2036-01-14', '成人の日'),
  ('2036-02-11', '建国記念の日'),
  ('2036-02-23', '天皇誕生日'),
  ('2036-03-20', '春分の日'),
  ('2036-04-29', '昭和の日'),
  ('2036-05-03', '憲法記念日'),
  ('2036-05-04', 'みどりの日'),
  ('2036-05-05', 'こどもの日'),
  ('2036-05-06', '休日'),
  ('2036-07-21', '海の日'),
  ('2036-08-11', '山の日'),
  ('2036-09-15', '敬老の日'),
  ('2036-09-22', '秋分の日'),
  ('2036-10-13', 'スポーツの日'),
  ('2036-11-03', '文化の日'),
  ('2036-11-23', '勤労感謝の日'),
  ('2036-11-24', '休日'),
  ('2037-01-01', '元日'),
  ('2037-01-12', '成人の日'),
  ('2037-02-11', '建国記念の日'),
  ('2037-02-23', '天皇誕生日'),
  ('2037-03-20', '春分の日'),
  ('2037-04-29', '昭和の日'),
  ('2037-05-03', '憲法記念日'),
  ('2037-05-04', 'みどりの日'),
  ('2037-05-05', 'こどもの日'),
  ('2037-05-06', '休日'),
  ('2037-07-20', '海の日'),
  ('2037-08-11', '山の日'),
  ('2037-09-21', '敬老の日'),
  ('2037-09-22', '休日'),
  ('2037-09-23', '秋分の日'),
  ('2037-10-12', 'スポーツの日'),
  ('2037-11-03', '文化の日'),
  ('2037-11-23', '勤労感謝の日'),
  ('2038-01-01', '元日'),
  ('2038-01-11', '成人の日'),
  ('2038-02-11', '建国記念の日'),
  ('2038-02-23', '天皇誕生日'),
  ('2038-03-20', '春分の日'),
  ('2038-04-29', '昭和の日'),
  ('2038-05-03', '憲法記念日'),
  ('2038-05-04', 'みどりの日'),
  ('2038-05-05', 'こどもの日'),
  ('2038-07-19', '海の日'),
  ('2038-08-11', '山の日'),
  ('2038-09-20', '敬老の日'),
  ('2038-09-23', '秋分の日'),
  ('2038-10-11', 'スポーツの日'),
  ('2038-11-03', '文化の日'),
  ('2038-11-23', '勤労感謝の日'),
  ('2039-01-01', '元日'),
  ('2039-01-10', '成人の日'),
  ('2039-02-11', '建国記念の日'),
  ('2039-02-23', '天皇誕生日'),
  ('2039-03-21', '春分の日'),
  ('2039-04-29', '昭和の日'),
  ('2039-05-03', '憲法記念日'),
  ('2039-05-04', 'みどりの日'),
  ('2039-05-05', 'こどもの日'),
  ('2039-07-18', '海の日'),
  ('2039-08-11', '山の日'),
  ('2039-09-19', '敬老の日'),
  ('2039-09-23', '秋分の日'),
  ('2039-10-10', 'スポーツの日'),
  ('2039-11-03', '文化の日'),
  ('2039-11-23', '勤労感謝の日'),
  ('2040-01-01', '元日'),
  ('2040-01-02', '休日'),
  ('2040-01-09', '成人の日'),
  ('2040-02-11', '建国記念の日'),
  ('2040-02-23', '天皇誕生日'),
  ('2040-03-20', '春分の日'),
  ('2040-04-29', '昭和の日'),
  ('2040-04-30', '休日'),
  ('2040-05-03', '憲法記念日'),
  ('2040-05-04', 'みどりの日'),
  ('2040-05-05', 'こどもの日'),
  ('2040-07-16', '海の日'),
  ('2040-08-11', '山の日'),
  ('2040-09-17', '敬老の日'),
  ('2040-09-22', '秋分の日'),
  ('2040-10-08', 'スポーツの日'),
  ('2040-11-03', '文化の日'),
  ('2040-11-23', '勤労感謝の日'),
  ('2041-01-01', '元日'),
  ('2041-01-14', '成人の日'),
  ('2041-02-11', '建国記念の日'),
  ('2041-02-23', '天皇誕生日'),
  ('2041-03-20', '春分の日'),
  ('2041-04-29', '昭和の日'),
  ('2041-05-03', '憲法記念日'),
  ('2041-05-04', 'みどりの日'),
  ('2041-05-05', 'こどもの日'),
  ('2041-05-06', '休日'),
  ('2041-07-15', '海の日'),
  ('2041-08-11', '山の日'),
  ('2041-08-12', '休日'),
  ('2041-09-16', '敬老の日'),
  ('2041-09-23', '秋分の日'),
  ('2041-10-14', 'スポーツの日'),
  ('2041-11-03', '文化の日'),
  ('2041-11-04', '休日'),
  ('2041-11-23', '勤労感謝の日'),
  ('2042-01-01', '元日'),
  ('2042-01-13', '成人の日'),
  ('2042-02-11', '建国記念の日'),
  ('2042-02-23', '天皇誕生日'),
  ('2042-02-24', '休日'),
  ('2042-03-20', '春分の日'),
  ('2042-04-29', '昭和の日'),
  ('2042-05-03', '憲法記念日'),
  ('2042-05-04', 'みどりの日'),
  ('2042-05-05', 'こどもの日'),
  ('2042-05-06', '休日'),
  ('2042-07-21', '海の日'),
  ('2042-08-11', '山の日'),
  ('2042-09-15', '敬老の日'),
  ('2042-09-23', '秋分の日'),
  ('2042-10-13', 'スポーツの日'),
  ('2042-11-03', '文化の日'),
  ('2042-11-23', '勤労感謝の日'),
  ('2042-11-24', '休日'),
  ('2043-01-01', '元日'),
  ('2043-01-12', '成人の日'),
  ('2043-02-11', '建国記念の日'),
  ('2043-02-23', '天皇誕生日'),
  ('2043-03-21', '春分の日'),
  ('2043-04-29', '昭和の日'),
  ('2043-05-03', '憲法記念日'),
  ('2043-05-04', 'みどりの日'),
  ('2043-05-05', 'こどもの日'),
  ('2043-05-06', '休日'),
  ('2043-07-20', '海の日'),
  ('2043-08-11', '山の日'),
  ('2043-09-21', '敬老の日'),
  ('2043-09-22', '休日'),
  ('2043-09-23', '秋分の日'),
  ('2043-10-12', 'スポーツの日'),
  ('2043-11-03', '文化の日'),
  ('2043-11-23', '勤労感謝の日'),
  ('2044-01-01', '元日'),
  ('2044-01-11', '成人の日'),
  ('2044-02-11', '建国記念の日'),
  ('2044-02-23', '天皇誕生日'),
  ('2044-03-20', '春分の日'),
  ('2044-03-21', '休日'),
  ('2044-04-29', '昭和の日'),
  ('2044-05-03', '憲法記念日'),
  ('2044-05-04', 'みどりの日'),
  ('2044-05-05', 'こどもの日'),
  ('2044-07-18', '海の日'),
  ('2044-08-11', '山の日'),
  ('2044-09-19', '敬老の日'),
  ('2044-09-22', '秋分の日'),
  ('2044-10-10', 'スポーツの日'),
  ('2044-11-03', '文化の日'),
  ('2044-11-23', '勤労感謝の日'),
  ('2045-01-01', '元日'),
  ('2045-01-02', '休日'),
  ('2045-01-09', '成人の日'),
  ('2045-02-11', '建国記念の日'),
  ('2045-02-23', '天皇誕生日'),
  ('2045-03-20', '春分の日'),
  ('2045-04-29', '昭和の日'),
  ('2045-05-03', '憲法記念日'),
  ('2045-05-04', 'みどりの日'),
  ('2045-05-05', 'こどもの日'),
  ('2045-07-17', '海の日'),
  ('2045-08-11', '山の日'),
  ('2045-09-18', '敬老の日'),
  ('2045-09-22', '秋分の日'),
  ('2045-10-09', 'スポーツの日'),
  ('2045-11-03', '文化の日'),
  ('2045-11-23', '勤労感謝の日'),
  ('2046-01-01', '元日'),
  ('2046-01-08', '成人の日'),
  ('2046-02-11', '建国記念の日'),
  ('2046-02-12', '休日'),
  ('2046-02-23', '天皇誕生日'),
  ('2046-03-20', '春分の日'),
  ('2046-04-29', '昭和の日'),
  ('2046-04-30', '休日'),
  ('2046-05-03', '憲法記念日'),
  ('2046-05-04', 'みどりの日'),
  ('2046-05-05', 'こどもの日'),
  ('2046-07-16', '海の日'),
  ('2046-08-11', '山の日'),
  ('2046-09-17', '敬老の日'),
  ('2046-09-23', '秋分の日'),
  ('2046-09-24', '休日'),
  ('2046-10-08', 'スポーツの日'),
  ('2046-11-03', '文化の日'),
  ('2046-11-23', '勤労感謝の日'),
  ('2047-01-01', '元日'),
  ('2047-01-14', '成人の日'),
  ('2047-02-11', '建国記念の日'),
  ('2047-02-23', '天皇誕生日'),
  ('2047-03-21', '春分の日'),
  ('2047-04-29', '昭和の日'),
  ('2047-05-03', '憲法記念日'),
  ('2047-05-04', 'みどりの日'),
  ('2047-05-05', 'こどもの日'),
  ('2047-05-06', '休日'),
  ('2047-07-15', '海の日'),
  ('2047-08-11', '山の日'),
  ('2047-08-12', '休日'),
  ('2047-09-16', '敬老の日'),
  ('2047-09-23', '秋分の日'),
  ('2047-10-14', 'スポーツの日'),
  ('2047-11-03', '文化の日'),
  ('2047-11-04', '休日'),
  ('2047-11-23', '勤労感謝の日'),
  ('2048-01-01', '元日'),
  ('2048-01-13', '成人の日'),
  ('2048-02-11', '建国記念の日'),
  ('2048-02-23', '天皇誕生日'),
  ('2048-02-24', '休日'),
  ('2048-03-20', '春分の日'),
  ('2048-04-29', '昭和の日'),
  ('2048-05-03', '憲法記念日'),
  ('2048-05-04', 'みどりの日'),
  ('2048-05-05', 'こどもの日'),
  ('2048-05-06', '休日'),
  ('2048-07-20', '海の日'),
  ('2048-08-11', '山の日'),
  ('2048-09-21', '敬老の日'),
  ('2048-09-22', '秋分の日'),
  ('2048-10-12', 'スポーツの日'),
  ('2048-11-03', '文化の日'),
  ('2048-11-23', '勤労感謝の日'),
  ('2049-01-01', '元日'),
  ('2049-01-11', '成人の日'),
  ('2049-02-11', '建国記念の日'),
  ('2049-02-23', '天皇誕生日'),
  ('2049-03-20', '春分の日'),
  ('2049-04-29', '昭和の日'),
  ('2049-05-03', '憲法記念日'),
  ('2049-05-04', 'みどりの日'),
  ('2049-05-05', 'こどもの日'),
  ('2049-07-19', '海の日'),
  ('2049-08-11', '山の日'),
  ('2049-09-20', '敬老の日'),
  ('2049-09-21', '休日'),
  ('2049-09-22', '秋分の日'),
  ('2049-10-11', 'スポーツの日'),
  ('2049-11-03', '文化の日'),
  ('2049-11-23', '勤労感謝の日'),
  ('2050-01-01', '元日'),
  ('2050-01-10', '成人の日'),
  ('2050-02-11', '建国記念の日'),
  ('2050-02-23', '天皇誕生日'),
  ('2050-03-20', '春分の日'),
  ('2050-03-21', '休日'),
  ('2050-04-29', '昭和の日'),
  ('2050-05-03', '憲法記念日'),
  ('2050-05-04', 'みどりの日'),
  ('2050-05-05', 'こどもの日'),
  ('2050-07-18', '海の日'),
  ('2050-08-11', '山の日'),
  ('2050-09-19', '敬老の日'),
  ('2050-09-23', '秋分の日'),
  ('2050-10-10', 'スポーツの日'),
  ('2050-11-03', '文化の日'),
  ('2050-11-23', '勤労感謝の日'),
  ('2051-01-01', '元日'),
  ('2051-01-02', '休日'),
  ('2051-01-09', '成人の日'),
  ('2051-02-11', '建国記念の日'),
  ('2051-02-23', '天皇誕生日'),
  ('2051-03-21', '春分の日'),
  ('2051-04-29', '昭和の日'),
  ('2051-05-03', '憲法記念日'),
  ('2051-05-04', 'みどりの日'),
  ('2051-05-05', 'こどもの日'),
  ('2051-07-17', '海の日'),
  ('2051-08-11', '山の日'),
  ('2051-09-18', '敬老の日'),
  ('2051-09-23', '秋分の日'),
  ('2051-10-09', 'スポーツの日'),
  ('2051-11-03', '文化の日'),
  ('2051-11-23', '勤労感謝の日'),
  ('2052-01-01', '元日'),
  ('2052-01-08', '成人の日'),
  ('2052-02-11', '建国記念の日'),
  ('2052-02-12', '休日'),
  ('2052-02-23', '天皇誕生日'),
  ('2052-03-20', '春分の日'),
  ('2052-04-29', '昭和の日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('2052-05-03', '憲法記念日'),
  ('2052-05-04', 'みどりの日'),
  ('2052-05-05', 'こどもの日'),
  ('2052-05-06', '休日'),
  ('2052-07-15', '海の日'),
  ('2052-08-11', '山の日'),
  ('2052-08-12', '休日'),
  ('2052-09-16', '敬老の日'),
  ('2052-09-22', '秋分の日'),
  ('2052-09-23', '休日'),
  ('2052-10-14', 'スポーツの日'),
  ('2052-11-03', '文化の日'),
  ('2052-11-04', '休日'),
  ('2052-11-23', '勤労感謝の日'),
  ('2053-01-01', '元日'),
  ('2053-01-13', '成人の日'),
  ('2053-02-11', '建国記念の日'),
  ('2053-02-23', '天皇誕生日'),
  ('2053-02-24', '休日'),
  ('2053-03-20', '春分の日'),
  ('2053-04-29', '昭和の日'),
  ('2053-05-03', '憲法記念日'),
  ('2053-05-04', 'みどりの日'),
  ('2053-05-05', 'こどもの日'),
  ('2053-05-06', '休日'),
  ('2053-07-21', '海の日'),
  ('2053-08-11', '山の日'),
  ('2053-09-15', '敬老の日'),
  ('2053-09-22', '秋分の日'),
  ('2053-10-13', 'スポーツの日'),
  ('2053-11-03', '文化の日'),
  ('2053-11-23', '勤労感謝の日'),
  ('2053-11-24', '休日'),
  ('2054-01-01', '元日'),
  ('2054-01-12', '成人の日'),
  ('2054-02-11', '建国記念の日'),
  ('2054-02-23', '天皇誕生日'),
  ('2054-03-20', '春分の日'),
  ('2054-04-29', '昭和の日'),
  ('2054-05-03', '憲法記念日'),
  ('2054-05-04', 'みどりの日'),
  ('2054-05-05', 'こどもの日'),
  ('2054-05-06', '休日'),
  ('2054-07-20', '海の日'),
  ('2054-08-11', '山の日'),
  ('2054-09-21', '敬老の日'),
  ('2054-09-22', '休日'),
  ('2054-09-23', '秋分の日'),
  ('2054-10-12', 'スポーツの日'),
  ('2054-11-03', '文化の日'),
  ('2054-11-23', '勤労感謝の日'),
  ('2055-01-01', '元日'),
  ('2055-01-11', '成人の日'),
  ('2055-02-11', '建国記念の日'),
  ('2055-02-23', '天皇誕生日'),
  ('2055-03-21', '春分の日'),
  ('2055-03-22', '休日'),
  ('2055-04-29', '昭和の日'),
  ('2055-05-03', '憲法記念日'),
  ('2055-05-04', 'みどりの日'),
  ('2055-05-05', 'こどもの日'),
  ('2055-07-19', '海の日'),
  ('2055-08-11', '山の日'),
  ('2055-09-20', '敬老の日'),
  ('2055-09-23', '秋分の日'),
  ('2055-10-11', 'スポーツの日'),
  ('2055-11-03', '文化の日'),
  ('2055-11-23', '勤労感謝の日'),
  ('2056-01-01', '元日'),
  ('2056-01-10', '成人の日'),
  ('2056-02-11', '建国記念の日'),
  ('2056-02-23', '天皇誕生日'),
  ('2056-03-20', '春分の日'),
  ('2056-04-29', '昭和の日'),
  ('2056-05-03', '憲法記念日'),
  ('2056-05-04', 'みどりの日'),
  ('2056-05-05', 'こどもの日'),
  ('2056-07-17', '海の日'),
  ('2056-08-11', '山の日'),
  ('2056-09-18', '敬老の日'),
  ('2056-09-22', '秋分の日'),
  ('2056-10-09', 'スポーツの日'),
  ('2056-11-03', '文化の日'),
  ('2056-11-23', '勤労感謝の日'),
  ('2057-01-01', '元日'),
  ('2057-01-08', '成人の日'),
  ('2057-02-11', '建国記念の日'),
  ('2057-02-12', '休日'),
  ('2057-02-23', '天皇誕生日'),
  ('2057-03-20', '春分の日'),
  ('2057-04-29', '昭和の日'),
  ('2057-04-30', '休日'),
  ('2057-05-03', '憲法記念日'),
  ('2057-05-04', 'みどりの日'),
  ('2057-05-05', 'こどもの日'),
  ('2057-07-16', '海の日'),
  ('2057-08-11', '山の日'),
  ('2057-09-17', '敬老の日'),
  ('2057-09-22', '秋分の日'),
  ('2057-10-08', 'スポーツの日'),
  ('2057-11-03', '文化の日'),
  ('2057-11-23', '勤労感謝の日'),
  ('2058-01-01', '元日'),
  ('2058-01-14', '成人の日'),
  ('2058-02-11', '建国記念の日'),
  ('2058-02-23', '天皇誕生日'),
  ('2058-03-20', '春分の日'),
  ('2058-04-29', '昭和の日'),
  ('2058-05-03', '憲法記念日'),
  ('2058-05-04', 'みどりの日'),
  ('2058-05-05', 'こどもの日'),
  ('2058-05-06', '休日'),
  ('2058-07-15', '海の日'),
  ('2058-08-11', '山の日'),
  ('2058-08-12', '休日'),
  ('2058-09-16', '敬老の日'),
  ('2058-09-23', '秋分の日'),
  ('2058-10-14', 'スポーツの日'),
  ('2058-11-03', '文化の日'),
  ('2058-11-04', '休日'),
  ('2058-11-23', '勤労感謝の日'),
  ('2059-01-01', '元日'),
  ('2059-01-13', '成人の日'),
  ('2059-02-11', '建国記念の日'),
  ('2059-02-23', '天皇誕生日'),
  ('2059-02-24', '休日'),
  ('2059-03-20', '春分の日'),
  ('2059-04-29', '昭和の日'),
  ('2059-05-03', '憲法記念日'),
  ('2059-05-04', 'みどりの日'),
  ('2059-05-05', 'こどもの日'),
  ('2059-05-06', '休日'),
  ('2059-07-21', '海の日'),
  ('2059-08-11', '山の日'),
  ('2059-09-15', '敬老の日'),
  ('2059-09-23', '秋分の日'),
  ('2059-10-13', 'スポーツの日'),
  ('2059-11-03', '文化の日'),
  ('2059-11-23', '勤労感謝の日'),
  ('2059-11-24', '休日'),
  ('2060-01-01', '元日'),
  ('2060-01-12', '成人の日'),
  ('2060-02-11', '建国記念の日'),
  ('2060-02-23', '天皇誕生日'),
  ('2060-03-20', '春分の日'),
  ('2060-04-29', '昭和の日'),
  ('2060-05-03', '憲法記念日'),
  ('2060-05-04', 'みどりの日'),
  ('2060-05-05', 'こどもの日'),
  ('2060-07-19', '海の日'),
  ('2060-08-11', '山の日'),
  ('2060-09-20', '敬老の日'),
  ('2060-09-21', '休日'),
  ('2060-09-22', '秋分の日'),
  ('2060-10-11', 'スポーツの日'),
  ('2060-11-03', '文化の日'),
  ('2060-11-23', '勤労感謝の日'),
  ('2061-01-01', '元日'),
  ('2061-01-10', '成人の日'),
  ('2061-02-11', '建国記念の日'),
  ('2061-02-23', '天皇誕生日'),
  ('2061-03-20', '春分の日'),
  ('2061-03-21', '休日'),
  ('2061-04-29', '昭和の日'),
  ('2061-05-03', '憲法記念日'),
  ('2061-05-04', 'みどりの日'),
  ('2061-05-05', 'こどもの日'),
  ('2061-07-18', '海の日'),
  ('2061-08-11', '山の日'),
  ('2061-09-19', '敬老の日'),
  ('2061-09-22', '秋分の日'),
  ('2061-10-10', 'スポーツの日'),
  ('2061-11-03', '文化の日'),
  ('2061-11-23', '勤労感謝の日'),
  ('2062-01-01', '元日'),
  ('2062-01-02', '休日'),
  ('2062-01-09', '成人の日'),
  ('2062-02-11', '建国記念の日'),
  ('2062-02-23', '天皇誕生日'),
  ('2062-03-20', '春分の日'),
  ('2062-04-29', '昭和の日'),
  ('2062-05-03', '憲法記念日'),
  ('2062-05-04', 'みどりの日'),
  ('2062-05-05', 'こどもの日'),
  ('2062-07-17', '海の日'),
  ('2062-08-11', '山の日'),
  ('2062-09-18', '敬老の日'),
  ('2062-09-23', '秋分の日'),
  ('2062-10-09', 'スポーツの日'),
  ('2062-11-03', '文化の日'),
  ('2062-11-23', '勤労感謝の日'),
  ('2063-01-01', '元日'),
  ('2063-01-08', '成人の日'),
  ('2063-02-11', '建国記念の日'),
  ('2063-02-12', '休日'),
  ('2063-02-23', '天皇誕生日'),
  ('2063-03-20', '春分の日'),
  ('2063-04-29', '昭和の日'),
  ('2063-04-30', '休日'),
  ('2063-05-03', '憲法記念日'),
  ('2063-05-04', 'みどりの日'),
  ('2063-05-05', 'こどもの日'),
  ('2063-07-16', '海の日'),
  ('2063-08-11', '山の日'),
  ('2063-09-17', '敬老の日'),
  ('2063-09-23', '秋分の日'),
  ('2063-09-24', '休日'),
  ('2063-10-08', 'スポーツの日'),
  ('2063-11-03', '文化の日'),
  ('2063-11-23', '勤労感謝の日'),
  ('2064-01-01', '元日'),
  ('2064-01-14', '成人の日'),
  ('2064-02-11', '建国記念の日'),
  ('2064-02-23', '天皇誕生日'),
  ('2064-03-20', '春分の日'),
  ('2064-04-29', '昭和の日'),
  ('2064-05-03', '憲法記念日'),
  ('2064-05-04', 'みどりの日'),
  ('2064-05-05', 'こどもの日'),
  ('2064-05-06', '休日'),
  ('2064-07-21', '海の日'),
  ('2064-08-11', '山の日'),
  ('2064-09-15', '敬老の日'),
  ('2064-09-22', '秋分の日'),
  ('2064-10-13', 'スポーツの日'),
  ('2064-11-03', '文化の日'),
  ('2064-11-23', '勤労感謝の日'),
  ('2064-11-24', '休日'),
  ('2065-01-01', '元日'),
  ('2065-01-12', '成人の日'),
  ('2065-02-11', '建国記念の日'),
  ('2065-02-23', '天皇誕生日'),
  ('2065-03-20', '春分の日'),
  ('2065-04-29', '昭和の日'),
  ('2065-05-03', '憲法記念日'),
  ('2065-05-04', 'みどりの日'),
  ('2065-05-05', 'こどもの日'),
  ('2065-05-06', '休日'),
  ('2065-07-20', '海の日'),
  ('2065-08-11', '山の日'),
  ('2065-09-21', '敬老の日'),
  ('2065-09-22', '秋分の日'),
  ('2065-10-12', 'スポーツの日'),
  ('2065-11-03', '文化の日'),
  ('2065-11-23', '勤労感謝の日'),
  ('2066-01-01', '元日'),
  ('2066-01-11', '成人の日'),
  ('2066-02-11', '建国記念の日'),
  ('2066-02-23', '天皇誕生日'),
  ('2066-03-20', '春分の日'),
  ('2066-04-29', '昭和の日'),
  ('2066-05-03', '憲法記念日'),
  ('2066-05-04', 'みどりの日'),
  ('2066-05-05', 'こどもの日'),
  ('2066-07-19', '海の日'),
  ('2066-08-11', '山の日'),
  ('2066-09-20', '敬老の日'),
  ('2066-09-23', '秋分の日'),
  ('2066-10-11', 'スポーツの日'),
  ('2066-11-03', '文化の日'),
  ('2066-11-23', '勤労感謝の日'),
  ('2067-01-01', '元日'),
  ('2067-01-10', '成人の日'),
  ('2067-02-11', '建国記念の日'),
  ('2067-02-23', '天皇誕生日'),
  ('2067-03-20', '春分の日'),
  ('2067-03-21', '休日'),
  ('2067-04-29', '昭和の日'),
  ('2067-05-03', '憲法記念日'),
  ('2067-05-04', 'みどりの日'),
  ('2067-05-05', 'こどもの日'),
  ('2067-07-18', '海の日'),
  ('2067-08-11', '山の日'),
  ('2067-09-19', '敬老の日'),
  ('2067-09-23', '秋分の日'),
  ('2067-10-10', 'スポーツの日'),
  ('2067-11-03', '文化の日'),
  ('2067-11-23', '勤労感謝の日'),
  ('2068-01-01', '元日'),
  ('2068-01-02', '休日'),
  ('2068-01-09', '成人の日'),
  ('2068-02-11', '建国記念の日'),
  ('2068-02-23', '天皇誕生日'),
  ('2068-03-20', '春分の日'),
  ('2068-04-29', '昭和の日'),
  ('2068-04-30', '休日'),
  ('2068-05-03', '憲法記念日'),
  ('2068-05-04', 'みどりの日'),
  ('2068-05-05', 'こどもの日'),
  ('2068-07-16', '海の日'),
  ('2068-08-11', '山の日'),
  ('2068-09-17', '敬老の日'),
  ('2068-09-22', '秋分の日'),
  ('2068-10-08', 'スポーツの日'),
  ('2068-11-03', '文化の日'),
  ('2068-11-23', '勤労感謝の日'),
  ('2069-01-01', '元日'),
  ('2069-01-14', '成人の日'),
  ('2069-02-11', '建国記念の日'),
  ('2069-02-23', '天皇誕生日'),
  ('2069-03-20', '春分の日'),
  ('2069-04-29', '昭和の日'),
  ('2069-05-03', '憲法記念日'),
  ('2069-05-04', 'みどりの日'),
  ('2069-05-05', 'こどもの日'),
  ('2069-05-06', '休日'),
  ('2069-07-15', '海の日'),
  ('2069-08-11', '山の日'),
  ('2069-08-12', '休日'),
  ('2069-09-16', '敬老の日'),
  ('2069-09-22', '秋分の日'),
  ('2069-09-23', '休日'),
  ('2069-10-14', 'スポーツの日'),
  ('2069-11-03', '文化の日'),
  ('2069-11-04', '休日'),
  ('2069-11-23', '勤労感謝の日'),
  ('2070-01-01', '元日'),
  ('2070-01-13', '成人の日'),
  ('2070-02-11', '建国記念の日'),
  ('2070-02-23', '天皇誕生日'),
  ('2070-02-24', '休日'),
  ('2070-03-20', '春分の日'),
  ('2070-04-29', '昭和の日'),
  ('2070-05-03', '憲法記念日'),
  ('2070-05-04', 'みどりの日'),
  ('2070-05-05', 'こどもの日'),
  ('2070-05-06', '休日'),
  ('2070-07-21', '海の日'),
  ('2070-08-11', '山の日'),
  ('2070-09-15', '敬老の日'),
  ('2070-09-23', '秋分の日'),
  ('2070-10-13', 'スポーツの日'),
  ('2070-11-03', '文化の日'),
  ('2070-11-23', '勤労感謝の日'),
  ('2070-11-24', '休日'),
  ('2071-01-01', '元日'),
  ('2071-01-12', '成人の日'),
  ('2071-02-11', '建国記念の日'),
  ('2071-02-23', '天皇誕生日'),
  ('2071-03-20', '春分の日'),
  ('2071-04-29', '昭和の日'),
  ('2071-05-03', '憲法記念日'),
  ('2071-05-04', 'みどりの日'),
  ('2071-05-05', 'こどもの日'),
  ('2071-05-06', '休日'),
  ('2071-07-20', '海の日'),
  ('2071-08-11', '山の日'),
  ('2071-09-21', '敬老の日'),
  ('2071-09-22', '休日'),
  ('2071-09-23', '秋分の日'),
  ('2071-10-12', 'スポーツの日'),
  ('2071-11-03', '文化の日'),
  ('2071-11-23', '勤労感謝の日'),
  ('2072-01-01', '元日'),
  ('2072-01-11', '成人の日'),
  ('2072-02-11', '建国記念の日'),
  ('2072-02-23', '天皇誕生日'),
  ('2072-03-20', '春分の日'),
  ('2072-03-21', '休日'),
  ('2072-04-29', '昭和の日'),
  ('2072-05-03', '憲法記念日'),
  ('2072-05-04', 'みどりの日'),
  ('2072-05-05', 'こどもの日'),
  ('2072-07-18', '海の日'),
  ('2072-08-11', '山の日'),
  ('2072-09-19', '敬老の日'),
  ('2072-09-22', '秋分の日'),
  ('2072-10-10', 'スポーツの日'),
  ('2072-11-03', '文化の日'),
  ('2072-11-23', '勤労感謝の日'),
  ('2073-01-01', '元日'),
  ('2073-01-02', '休日'),
  ('2073-01-09', '成人の日'),
  ('2073-02-11', '建国記念の日'),
  ('2073-02-23', '天皇誕生日'),
  ('2073-03-20', '春分の日'),
  ('2073-04-29', '昭和の日'),
  ('2073-05-03', '憲法記念日'),
  ('2073-05-04', 'みどりの日'),
  ('2073-05-05', 'こどもの日'),
  ('2073-07-17', '海の日'),
  ('2073-08-11', '山の日'),
  ('2073-09-18', '敬老の日'),
  ('2073-09-22', '秋分の日'),
  ('2073-10-09', 'スポーツの日'),
  ('2073-11-03', '文化の日'),
  ('2073-11-23', '勤労感謝の日'),
  ('2074-01-01', '元日'),
  ('2074-01-08', '成人の日'),
  ('2074-02-11', '建国記念の日'),
  ('2074-02-12', '休日'),
  ('2074-02-23', '天皇誕生日'),
  ('2074-03-20', '春分の日'),
  ('2074-04-29', '昭和の日'),
  ('2074-04-30', '休日'),
  ('2074-05-03', '憲法記念日'),
  ('2074-05-04', 'みどりの日'),
  ('2074-05-05', 'こどもの日'),
  ('2074-07-16', '海の日'),
  ('2074-08-11', '山の日'),
  ('2074-09-17', '敬老の日'),
  ('2074-09-23', '秋分の日'),
  ('2074-09-24', '休日'),
  ('2074-10-08', 'スポーツの日'),
  ('2074-11-03', '文化の日'),
  ('2074-11-23', '勤労感謝の日'),
  ('2075-01-01', '元日'),
  ('2075-01-14', '成人の日'),
  ('2075-02-11', '建国記念の日'),
  ('2075-02-23', '天皇誕生日'),
  ('2075-03-20', '春分の日'),
  ('2075-04-29', '昭和の日'),
  ('2075-05-03', '憲法記念日'),
  ('2075-05-04', 'みどりの日'),
  ('2075-05-05', 'こどもの日'),
  ('2075-05-06', '休日'),
  ('2075-07-15', '海の日'),
  ('2075-08-11', '山の日'),
  ('2075-08-12', '休日'),
  ('2075-09-16', '敬老の日'),
  ('2075-09-23', '秋分の日'),
  ('2075-10-14', 'スポーツの日'),
  ('2075-11-03', '文化の日'),
  ('2075-11-04', '休日'),
  ('2075-11-23', '勤労感謝の日'),
  ('2076-01-01', '元日'),
  ('2076-01-13', '成人の日'),
  ('2076-02-11', '建国記念の日'),
  ('2076-02-23', '天皇誕生日'),
  ('2076-02-24', '休日'),
  ('2076-03-20', '春分の日'),
  ('2076-04-29', '昭和の日'),
  ('2076-05-03', '憲法記念日'),
  ('2076-05-04', 'みどりの日'),
  ('2076-05-05', 'こどもの日'),
  ('2076-05-06', '休日'),
  ('2076-07-20', '海の日'),
  ('2076-08-11', '山の日'),
  ('2076-09-21', '敬老の日'),
  ('2076-09-22', '秋分の日'),
  ('2076-10-12', 'スポーツの日'),
  ('2076-11-03', '文化の日'),
  ('2076-11-23', '勤労感謝の日'),
  ('2077-01-01', '元日'),
  ('2077-01-11', '成人の日'),
  ('2077-02-11', '建国記念の日'),
  ('2077-02-23', '天皇誕生日'),
  ('2077-03-20', '春分の日'),
  ('2077-04-29', '昭和の日'),
  ('2077-05-03', '憲法記念日'),
  ('2077-05-04', 'みどりの日'),
  ('2077-05-05', 'こどもの日'),
  ('2077-07-19', '海の日'),
  ('2077-08-11', '山の日'),
  ('2077-09-20', '敬老の日'),
  ('2077-09-21', '休日'),
  ('2077-09-22', '秋分の日'),
  ('2077-10-11', 'スポーツの日'),
  ('2077-11-03', '文化の日'),
  ('2077-11-23', '勤労感謝の日'),
  ('2078-01-01', '元日'),
  ('2078-01-10', '成人の日'),
  ('2078-02-11', '建国記念の日'),
  ('2078-02-23', '天皇誕生日'),
  ('2078-03-20', '春分の日'),
  ('2078-03-21', '休日'),
  ('2078-04-29', '昭和の日'),
  ('2078-05-03', '憲法記念日'),
  ('2078-05-04', 'みどりの日'),
  ('2078-05-05', 'こどもの日'),
  ('2078-07-18', '海の日'),
  ('2078-08-11', '山の日'),
  ('2078-09-19', '敬老の日'),
  ('2078-09-22', '秋分の日'),
  ('2078-10-10', 'スポーツの日'),
  ('2078-11-03', '文化の日'),
  ('2078-11-23', '勤労感謝の日'),
  ('2079-01-01', '元日'),
  ('2079-01-02', '休日'),
  ('2079-01-09', '成人の日'),
  ('2079-02-11', '建国記念の日'),
  ('2079-02-23', '天皇誕生日'),
  ('2079-03-20', '春分の日'),
  ('2079-04-29', '昭和の日'),
  ('2079-05-03', '憲法記念日'),
  ('2079-05-04', 'みどりの日'),
  ('2079-05-05', 'こどもの日'),
  ('2079-07-17', '海の日'),
  ('2079-08-11', '山の日'),
  ('2079-09-18', '敬老の日'),
  ('2079-09-23', '秋分の日'),
  ('2079-10-09', 'スポーツの日'),
  ('2079-11-03', '文化の日'),
  ('2079-11-23', '勤労感謝の日'),
  ('2080-01-01', '元日'),
  ('2080-01-08', '成人の日'),
  ('2080-02-11', '建国記念の日'),
  ('2080-02-12', '休日'),
  ('2080-02-23', '天皇誕生日'),
  ('2080-03-20', '春分の日');
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  ('2080-04-29', '昭和の日'),
  ('2080-05-03', '憲法記念日'),
  ('2080-05-04', 'みどりの日'),
  ('2080-05-05', 'こどもの日'),
  ('2080-05-06', '休日'),
  ('2080-07-15', '海の日'),
  ('2080-08-11', '山の日'),
  ('2080-08-12', '休日'),
  ('2080-09-16', '敬老の日'),
  ('2080-09-22', '秋分の日'),
  ('2080-09-23', '休日'),
  ('2080-10-14', 'スポーツの日'),
  ('2080-11-03', '文化の日'),
  ('2080-11-04', '休日'),
  ('2080-11-23', '勤労感謝の日'),
  ('2081-01-01', '元日'),
  ('2081-01-13', '成人の日'),
  ('2081-02-11', '建国記念の日'),
  ('2081-02-23', '天皇誕生日'),
  ('2081-02-24', '休日'),
  ('2081-03-20', '春分の日'),
  ('2081-04-29', '昭和の日'),
  ('2081-05-03', '憲法記念日'),
  ('2081-05-04', 'みどりの日'),
  ('2081-05-05', 'こどもの日'),
  ('2081-05-06', '休日'),
  ('2081-07-21', '海の日'),
  ('2081-08-11', '山の日'),
  ('2081-09-15', '敬老の日'),
  ('2081-09-22', '秋分の日'),
  ('2081-10-13', 'スポーツの日'),
  ('2081-11-03', '文化の日'),
  ('2081-11-23', '勤労感謝の日'),
  ('2081-11-24', '休日'),
  ('2082-01-01', '元日'),
  ('2082-01-12', '成人の日'),
  ('2082-02-11', '建国記念の日'),
  ('2082-02-23', '天皇誕生日'),
  ('2082-03-20', '春分の日'),
  ('2082-04-29', '昭和の日'),
  ('2082-05-03', '憲法記念日'),
  ('2082-05-04', 'みどりの日'),
  ('2082-05-05', 'こどもの日'),
  ('2082-05-06', '休日'),
  ('2082-07-20', '海の日'),
  ('2082-08-11', '山の日'),
  ('2082-09-21', '敬老の日'),
  ('2082-09-22', '秋分の日'),
  ('2082-10-12', 'スポーツの日'),
  ('2082-11-03', '文化の日'),
  ('2082-11-23', '勤労感謝の日'),
  ('2083-01-01', '元日'),
  ('2083-01-11', '成人の日'),
  ('2083-02-11', '建国記念の日'),
  ('2083-02-23', '天皇誕生日'),
  ('2083-03-20', '春分の日'),
  ('2083-04-29', '昭和の日'),
  ('2083-05-03', '憲法記念日'),
  ('2083-05-04', 'みどりの日'),
  ('2083-05-05', 'こどもの日'),
  ('2083-07-19', '海の日'),
  ('2083-08-11', '山の日'),
  ('2083-09-20', '敬老の日'),
  ('2083-09-23', '秋分の日'),
  ('2083-10-11', 'スポーツの日'),
  ('2083-11-03', '文化の日'),
  ('2083-11-23', '勤労感謝の日'),
  ('2084-01-01', '元日'),
  ('2084-01-10', '成人の日'),
  ('2084-02-11', '建国記念の日'),
  ('2084-02-23', '天皇誕生日'),
  ('2084-03-20', '春分の日'),
  ('2084-04-29', '昭和の日'),
  ('2084-05-03', '憲法記念日'),
  ('2084-05-04', 'みどりの日'),
  ('2084-05-05', 'こどもの日'),
  ('2084-07-17', '海の日'),
  ('2084-08-11', '山の日'),
  ('2084-09-18', '敬老の日'),
  ('2084-09-22', '秋分の日'),
  ('2084-10-09', 'スポーツの日'),
  ('2084-11-03', '文化の日'),
  ('2084-11-23', '勤労感謝の日'),
  ('2085-01-01', '元日'),
  ('2085-01-08', '成人の日'),
  ('2085-02-11', '建国記念の日'),
  ('2085-02-12', '休日'),
  ('2085-02-23', '天皇誕生日'),
  ('2085-03-20', '春分の日'),
  ('2085-04-29', '昭和の日'),
  ('2085-04-30', '休日'),
  ('2085-05-03', '憲法記念日'),
  ('2085-05-04', 'みどりの日'),
  ('2085-05-05', 'こどもの日'),
  ('2085-07-16', '海の日'),
  ('2085-08-11', '山の日'),
  ('2085-09-17', '敬老の日'),
  ('2085-09-22', '秋分の日'),
  ('2085-10-08', 'スポーツの日'),
  ('2085-11-03', '文化の日'),
  ('2085-11-23', '勤労感謝の日'),
  ('2086-01-01', '元日'),
  ('2086-01-14', '成人の日'),
  ('2086-02-11', '建国記念の日'),
  ('2086-02-23', '天皇誕生日'),
  ('2086-03-20', '春分の日'),
  ('2086-04-29', '昭和の日'),
  ('2086-05-03', '憲法記念日'),
  ('2086-05-04', 'みどりの日'),
  ('2086-05-05', 'こどもの日'),
  ('2086-05-06', '休日'),
  ('2086-07-15', '海の日'),
  ('2086-08-11', '山の日'),
  ('2086-08-12', '休日'),
  ('2086-09-16', '敬老の日'),
  ('2086-09-22', '秋分の日'),
  ('2086-09-23', '休日'),
  ('2086-10-14', 'スポーツの日'),
  ('2086-11-03', '文化の日'),
  ('2086-11-04', '休日'),
  ('2086-11-23', '勤労感謝の日'),
  ('2087-01-01', '元日'),
  ('2087-01-13', '成人の日'),
  ('2087-02-11', '建国記念の日'),
  ('2087-02-23', '天皇誕生日'),
  ('2087-02-24', '休日'),
  ('2087-03-20', '春分の日'),
  ('2087-04-29', '昭和の日'),
  ('2087-05-03', '憲法記念日'),
  ('2087-05-04', 'みどりの日'),
  ('2087-05-05', 'こどもの日'),
  ('2087-05-06', '休日'),
  ('2087-07-21', '海の日'),
  ('2087-08-11', '山の日'),
  ('2087-09-15', '敬老の日'),
  ('2087-09-23', '秋分の日'),
  ('2087-10-13', 'スポーツの日'),
  ('2087-11-03', '文化の日'),
  ('2087-11-23', '勤労感謝の日'),
  ('2087-11-24', '休日'),
  ('2088-01-01', '元日'),
  ('2088-01-12', '成人の日'),
  ('2088-02-11', '建国記念の日'),
  ('2088-02-23', '天皇誕生日'),
  ('2088-03-20', '春分の日'),
  ('2088-04-29', '昭和の日'),
  ('2088-05-03', '憲法記念日'),
  ('2088-05-04', 'みどりの日'),
  ('2088-05-05', 'こどもの日'),
  ('2088-07-19', '海の日'),
  ('2088-08-11', '山の日'),
  ('2088-09-20', '敬老の日'),
  ('2088-09-21', '休日'),
  ('2088-09-22', '秋分の日'),
  ('2088-10-11', 'スポーツの日'),
  ('2088-11-03', '文化の日'),
  ('2088-11-23', '勤労感謝の日'),
  ('2089-01-01', '元日'),
  ('2089-01-10', '成人の日'),
  ('2089-02-11', '建国記念の日'),
  ('2089-02-23', '天皇誕生日'),
  ('2089-03-20', '春分の日'),
  ('2089-03-21', '休日'),
  ('2089-04-29', '昭和の日'),
  ('2089-05-03', '憲法記念日'),
  ('2089-05-04', 'みどりの日'),
  ('2089-05-05', 'こどもの日'),
  ('2089-07-18', '海の日'),
  ('2089-08-11', '山の日'),
  ('2089-09-19', '敬老の日'),
  ('2089-09-22', '秋分の日'),
  ('2089-10-10', 'スポーツの日'),
  ('2089-11-03', '文化の日'),
  ('2089-11-23', '勤労感謝の日'),
  ('2090-01-01', '元日'),
  ('2090-01-02', '休日'),
  ('2090-01-09', '成人の日'),
  ('2090-02-11', '建国記念の日'),
  ('2090-02-23', '天皇誕生日'),
  ('2090-03-20', '春分の日'),
  ('2090-04-29', '昭和の日'),
  ('2090-05-03', '憲法記念日'),
  ('2090-05-04', 'みどりの日'),
  ('2090-05-05', 'こどもの日'),
  ('2090-07-17', '海の日'),
  ('2090-08-11', '山の日'),
  ('2090-09-18', '敬老の日'),
  ('2090-09-22', '秋分の日'),
  ('2090-10-09', 'スポーツの日'),
  ('2090-11-03', '文化の日'),
  ('2090-11-23', '勤労感謝の日'),
  ('2091-01-01', '元日'),
  ('2091-01-08', '成人の日'),
  ('2091-02-11', '建国記念の日'),
  ('2091-02-12', '休日'),
  ('2091-02-23', '天皇誕生日'),
  ('2091-03-20', '春分の日'),
  ('2091-04-29', '昭和の日'),
  ('2091-04-30', '休日'),
  ('2091-05-03', '憲法記念日'),
  ('2091-05-04', 'みどりの日'),
  ('2091-05-05', 'こどもの日'),
  ('2091-07-16', '海の日'),
  ('2091-08-11', '山の日'),
  ('2091-09-17', '敬老の日'),
  ('2091-09-23', '秋分の日'),
  ('2091-09-24', '休日'),
  ('2091-10-08', 'スポーツの日'),
  ('2091-11-03', '文化の日'),
  ('2091-11-23', '勤労感謝の日'),
  ('2092-01-01', '元日'),
  ('2092-01-14', '成人の日'),
  ('2092-02-11', '建国記念の日'),
  ('2092-02-23', '天皇誕生日'),
  ('2092-03-19', '春分の日'),
  ('2092-04-29', '昭和の日'),
  ('2092-05-03', '憲法記念日'),
  ('2092-05-04', 'みどりの日'),
  ('2092-05-05', 'こどもの日'),
  ('2092-05-06', '休日'),
  ('2092-07-21', '海の日'),
  ('2092-08-11', '山の日'),
  ('2092-09-15', '敬老の日'),
  ('2092-09-22', '秋分の日'),
  ('2092-10-13', 'スポーツの日'),
  ('2092-11-03', '文化の日'),
  ('2092-11-23', '勤労感謝の日'),
  ('2092-11-24', '休日'),
  ('2093-01-01', '元日'),
  ('2093-01-12', '成人の日'),
  ('2093-02-11', '建国記念の日'),
  ('2093-02-23', '天皇誕生日'),
  ('2093-03-20', '春分の日'),
  ('2093-04-29', '昭和の日'),
  ('2093-05-03', '憲法記念日'),
  ('2093-05-04', 'みどりの日'),
  ('2093-05-05', 'こどもの日'),
  ('2093-05-06', '休日'),
  ('2093-07-20', '海の日'),
  ('2093-08-11', '山の日'),
  ('2093-09-21', '敬老の日'),
  ('2093-09-22', '秋分の日'),
  ('2093-10-12', 'スポーツの日'),
  ('2093-11-03', '文化の日'),
  ('2093-11-23', '勤労感謝の日'),
  ('2094-01-01', '元日'),
  ('2094-01-11', '成人の日'),
  ('2094-02-11', '建国記念の日'),
  ('2094-02-23', '天皇誕生日'),
  ('2094-03-20', '春分の日'),
  ('2094-04-29', '昭和の日'),
  ('2094-05-03', '憲法記念日'),
  ('2094-05-04', 'みどりの日'),
  ('2094-05-05', 'こどもの日'),
  ('2094-07-19', '海の日'),
  ('2094-08-11', '山の日'),
  ('2094-09-20', '敬老の日'),
  ('2094-09-21', '休日'),
  ('2094-09-22', '秋分の日'),
  ('2094-10-11', 'スポーツの日'),
  ('2094-11-03', '文化の日'),
  ('2094-11-23', '勤労感謝の日'),
  ('2095-01-01', '元日'),
  ('2095-01-10', '成人の日'),
  ('2095-02-11', '建国記念の日'),
  ('2095-02-23', '天皇誕生日'),
  ('2095-03-20', '春分の日'),
  ('2095-03-21', '休日'),
  ('2095-04-29', '昭和の日'),
  ('2095-05-03', '憲法記念日'),
  ('2095-05-04', 'みどりの日'),
  ('2095-05-05', 'こどもの日'),
  ('2095-07-18', '海の日'),
  ('2095-08-11', '山の日'),
  ('2095-09-19', '敬老の日'),
  ('2095-09-23', '秋分の日'),
  ('2095-10-10', 'スポーツの日'),
  ('2095-11-03', '文化の日'),
  ('2095-11-23', '勤労感謝の日'),
  ('2096-01-01', '元日'),
  ('2096-01-02', '休日'),
  ('2096-01-09', '成人の日'),
  ('2096-02-11', '建国記念の日'),
  ('2096-02-23', '天皇誕生日'),
  ('2096-03-19', '春分の日'),
  ('2096-04-29', '昭和の日'),
  ('2096-04-30', '休日'),
  ('2096-05-03', '憲法記念日'),
  ('2096-05-04', 'みどりの日'),
  ('2096-05-05', 'こどもの日'),
  ('2096-07-16', '海の日'),
  ('2096-08-11', '山の日'),
  ('2096-09-17', '敬老の日'),
  ('2096-09-22', '秋分の日'),
  ('2096-10-08', 'スポーツの日'),
  ('2096-11-03', '文化の日'),
  ('2096-11-23', '勤労感謝の日'),
  ('2097-01-01', '元日'),
  ('2097-01-14', '成人の日'),
  ('2097-02-11', '建国記念の日'),
  ('2097-02-23', '天皇誕生日'),
  ('2097-03-20', '春分の日'),
  ('2097-04-29', '昭和の日'),
  ('2097-05-03', '憲法記念日'),
  ('2097-05-04', 'みどりの日'),
  ('2097-05-05', 'こどもの日'),
  ('2097-05-06', '休日'),
  ('2097-07-15', '海の日'),
  ('2097-08-11', '山の日'),
  ('2097-08-12', '休日'),
  ('2097-09-16', '敬老の日'),
  ('2097-09-22', '秋分の日'),
  ('2097-09-23', '休日'),
  ('2097-10-14', 'スポーツの日'),
  ('2097-11-03', '文化の日'),
  ('2097-11-04', '休日'),
  ('2097-11-23', '勤労感謝の日'),
  ('2098-01-01', '元日'),
  ('2098-01-13', '成人の日'),
  ('2098-02-11', '建国記念の日'),
  ('2098-02-23', '天皇誕生日'),
  ('2098-02-24', '休日'),
  ('2098-03-20', '春分の日'),
  ('2098-04-29', '昭和の日'),
  ('2098-05-03', '憲法記念日'),
  ('2098-05-04', 'みどりの日'),
  ('2098-05-05', 'こどもの日'),
  ('2098-05-06', '休日'),
  ('2098-07-21', '海の日'),
  ('2098-08-11', '山の日'),
  ('2098-09-15', '敬老の日'),
  ('2098-09-22', '秋分の日'),
  ('2098-10-13', 'スポーツの日'),
  ('2098-11-03', '文化の日'),
  ('2098-11-23', '勤労感謝の日'),
  ('2098-11-24', '休日'),
  ('2099-01-01', '元日'),
  ('2099-01-12', '成人の日'),
  ('2099-02-11', '建国記念の日'),
  ('2099-02-23', '天皇誕生日'),
  ('2099-03-20', '春分の日'),
  ('2099-04-29', '昭和の日'),
  ('2099-05-03', '憲法記念日'),
  ('2099-05-04', 'みどりの日'),
  ('2099-05-05', 'こどもの日'),
  ('2099-05-06', '休日'),
  ('2099-07-20', '海の日'),
  ('2099-08-11', '山の日'),
  ('2099-09-21', '敬老の日'),
  ('2099-09-22', '休日'),
  ('2099-09-23', '秋分の日'),
  ('2099-10-12', 'スポーツの日'),
  ('2099-11-03', '文化の日'),
  ('2099-11-23', '勤労感謝の日');

