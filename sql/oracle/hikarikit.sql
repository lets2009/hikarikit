-- JP Hikari Kit SQL 版（Oracle 19c 以上）
-- 含むモジュール: dates, text, number, money, nayose, dates_calc, dates_text, dates_calendar
-- sql/oracle/src/*.sql を順につないだもの（組み立てツールが作る）。
-- 使い方: スキーマ HIKARIKIT のユーザーで接続して  @hikarikit.sql  （NLS_LANG は .AL32UTF8 にする）
-- やり直すとき: drop user hikarikit cascade; でユーザーごと消してから作り直す。

-- ==== 00_schema.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 型・エラーの決まり・文字の補助
-- このファイルは手で編集してよい（90_data.sql だけが tools/sql/gen_oracle.py の生成物）。
--
-- エラーの決まり（RAISE_APPLICATION_ERROR）:
--   ORA-20001 = RANGE（対応範囲の外）  ORA-20002 = INVALID（存在しない日付・不正な引数・使えない文字）  ORA-20003 = PARSE（読み取れない）
--   メッセージの頭は 'RANGE: ' 'INVALID: ' 'PARSE: '。文字の位置が分かるもの（全銀カナの変換）は 'INVALID@3: '（0 始まり・コードポイント単位）。
--   種類のあとに、理由ごとの番号が付く: 'INVALID: [HK-TAX-0001] 文面'（'INVALID@3: [HK-TEXT-0001] 文面'）。番号の一覧は docs/error-codes.md。
-- 内部用の部品はパッケージ UF_ERR・UF_CHAR・UF_DATES・UF_TEXT・UF_NUMBER・UF_MONEY にまとめてあります（直接は呼ばないでください）。

set define off
set sqlblanklines on

-- 日付の配列（営業日の「会社独自の休み」に使う）
create or replace type date_list as table of date;
/

-- インボイスの明細 1 行（税率 %・金額）と、その配列
create or replace type money_line as object (rate number, amount number);
/
create or replace type money_line_list as table of money_line;
/

-- インボイスの計算結果 1 行と、その配列（パイプライン表関数の戻り値）
create or replace type money_invoice_row as object (rate number, net number, tax number, gross number);
/
create or replace type money_invoice_list as table of money_invoice_row;
/

create or replace package uf_err as
    -- 先頭の引数は理由ごとの番号（'HK-TAX-0001'）。メッセージは 'INVALID: [HK-TAX-0001] 文面'
    procedure err_range(p_code varchar2, p_msg varchar2);
    procedure err_invalid(p_code varchar2, p_msg varchar2);
    procedure err_invalid_at(p_code varchar2, p_pos number, p_msg varchar2);
    procedure err_parse(p_code varchar2, p_msg varchar2);
end uf_err;
/
create or replace package body uf_err as
    procedure err_range(p_code varchar2, p_msg varchar2) is
    begin
        raise_application_error(-20001, 'RANGE: [' || p_code || '] ' || p_msg);
    end;
    procedure err_invalid(p_code varchar2, p_msg varchar2) is
    begin
        raise_application_error(-20002, 'INVALID: [' || p_code || '] ' || p_msg);
    end;
    procedure err_invalid_at(p_code varchar2, p_pos number, p_msg varchar2) is
    begin
        raise_application_error(-20002, 'INVALID@' || p_pos || ': [' || p_code || '] ' || p_msg);
    end;
    procedure err_parse(p_code varchar2, p_msg varchar2) is
    begin
        raise_application_error(-20003, 'PARSE: [' || p_code || '] ' || p_msg);
    end;
end uf_err;
/

-- 文字: データベースの文字コードは AL32UTF8。ASCII()・CHR() は UTF-8 のバイト列を数にしたものなので、
-- コードポイントとの変換をここでする。
create or replace package uf_char as
    function cp(p_ch varchar2) return pls_integer;
    function chr_(p_cp pls_integer) return varchar2;
end uf_char;
/
create or replace package body uf_char as
    function cp(p_ch varchar2) return pls_integer is
        a number;
    begin
        a := ascii(p_ch);
        if a < 128 then
            return a;
        elsif a < 65536 then
            return (trunc(a / 256) - 192) * 64 + (mod(a, 256) - 128);
        elsif a < 16777216 then
            return (trunc(a / 65536) - 224) * 4096 + (mod(trunc(a / 256), 256) - 128) * 64 + (mod(a, 256) - 128);
        else
            return (trunc(a / 16777216) - 240) * 262144 + (mod(trunc(a / 65536), 256) - 128) * 4096
                 + (mod(trunc(a / 256), 256) - 128) * 64 + (mod(a, 256) - 128);
        end if;
    end;
    function chr_(p_cp pls_integer) return varchar2 is
        n number;
    begin
        if p_cp < 128 then
            return chr(p_cp);
        elsif p_cp < 2048 then
            n := (192 + trunc(p_cp / 64)) * 256 + 128 + mod(p_cp, 64);
        elsif p_cp < 65536 then
            n := (224 + trunc(p_cp / 4096)) * 65536 + (128 + mod(trunc(p_cp / 64), 64)) * 256 + 128 + mod(p_cp, 64);
        else
            n := (240 + trunc(p_cp / 262144)) * 16777216 + (128 + mod(trunc(p_cp / 4096), 64)) * 65536
               + (128 + mod(trunc(p_cp / 64), 64)) * 256 + 128 + mod(p_cp, 64);
        end if;
        return chr(n);
    end;
end uf_char;
/

-- ==== 10_tables_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（Oracle・日付の拡充 dates_calendar）: 祝日の表
-- 1955〜2099 年の祝日（振替休日・国民の休日は「休日」）。中身は 93_data_dates_calendar.sql（tools/sql/gen_dates_ext.py の生成物）。
create table calendar_holiday (
    hday  date primary key,
    hname varchar2(100 char) not null
);

-- ==== 10_tables_number.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 番号モジュールの埋め込みデータの表（中身は 90_data_number.sql が入れる）

-- 市外局番の長さの規則（先頭の 0 を含む桁数。長い先頭ほど優先）
create table phone_area_rule (
    prefix      varchar2(10) primary key,
    area_length number(2) not null
);

-- ==== 10_tables_text.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 文字モジュールの埋め込みデータの表（中身は 91_data_text.sql が入れる）

-- CP932（Windows の Shift_JIS）で表せる文字のビット表。U+0000〜U+FFFF の 65536 ビット（8192 バイト）を 1000 バイトずつ分けたもの。
-- ページ p のバイト i（0 始まり）のビット j（下位が 0）が コードポイント (p*1000+i)*8+j
create table cp932_bitmap (
    page number(2) primary key,
    bits raw(1000) not null
);

-- 口座名義の略語表（ゆうちょ銀行の公開表）。category: C=法人 O=営業所 B=事業
create table zengin_abbreviation (
    ord      number(3) primary key,
    category char(1) not null check (category in ('C', 'O', 'B')),
    name     varchar2(100 char) not null unique,
    kana     varchar2(100 char) not null
);

-- ==== 12_tables_nayose.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 名寄せモジュールの型と表（中身は 92_nayose_data.sql が入れる。元は tests/vectors/nayose_table_*.tsv）
set define off
set sqlblanklines on

-- company_parts の戻り値（1 行）。種類（0=なし）・位置（0=なし 1=前 2=後）・本体
create or replace type nayose_parts_row as object (corp_type number, corp_position number, body varchar2(4000));
/
create or replace type nayose_parts_list as table of nayose_parts_row;
/

-- 幅・互換の分解 2,100 件。cls: wide・narrow=WIDTH、compose=半角カナ＋濁点の合成（cp=合成後の 1 文字、to_text=基本の字＋U+3099/309A）、
-- ほかは COMPAT（to_text は空のこともある。空文字は NULL）
create table nayose_compat (
    cp      number(7) primary key,
    cls     varchar2(10) not null,
    to_text varchar2(40 char)
);

-- 旧字体・異体字 378 件（旧 → 標準）
create table nayose_kanji (
    old_cp number(7) primary key,
    new_cp number(7) not null
);

-- カナのゆれ 49 件（step: first → small → voice の順に当てる）
create table nayose_kana (
    step    varchar2(5) not null check (step in ('first', 'small', 'voice')),
    from_cp number(7) not null,
    to_cp   number(7) not null,
    primary key (step, from_cp)
);

-- 法人格 43 種（short: 括弧つき略記の中身を | でつないだもの、zengin: 全銀の略語。無ければ NULL）
create table nayose_corp (
    id     number(3) primary key,
    formal varchar2(50 char) not null,
    short  varchar2(100 char),
    zengin varchar2(20 char)
);

-- 法人格の検出用の形（COMPAT・WIDTH・KANJI をかけたもの）。pos: A=前にも後ろにも付く F=前だけ（カ)） B=後ろだけ（(カ）
create table nayose_corp_variant (
    ord  number(4) primary key,
    norm varchar2(100 char) not null,
    id   number(3) not null,
    pos  char(1) not null check (pos in ('A', 'F', 'B'))
);

-- ==== 20_dates.sql ====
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

-- ==== 21_dates_calc.sql ====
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

-- ==== 22_dates_text.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 日付の読み書きモジュール（dates_text）
-- いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。手本は PostgreSQL 版 22_dates_text.sql（Python 版 hikarikit/dates_text）。
-- 読み取りの誤り: 読めない形は PARSE、存在しない日・元号の期間外・曜日の食い違いは INVALID、範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）は RANGE。
-- 全角英数・記号（U+FF01〜U+FF5E）だけ半角にする（NFKC は使わない）。数字は半角 0〜9 と漢数字だけ。
-- 文字列の引数の NULL（Oracle では空文字）は空文字として読む。
-- 日付の足し算などは dates_calc の uf_dc（通日）を使う。

create or replace package uf_dtx as
    function parse(p_text varchar2, with_day number) return number;
    function era_year_text(ey number) return varchar2;
    function match_tok(p varchar2, i number) return varchar2;
end uf_dtx;
/
create or replace package body uf_dtx as

    ws constant varchar2(10 char) := ' ' || chr(9) || chr(13) || chr(10) || '　';

    -- 全角の記号・英数（U+FF01〜U+FF5E）を半角にする
    function norm(s varchar2) return varchar2 is
        o   number;
        c   varchar2(4 char);
        res varchar2(32767 char);
    begin
        for i in 1 .. nvl(length(s), 0) loop
            c := substr(s, i, 1);
            o := uf_char.cp(c);
            if o between 65281 and 65374 then
                res := res || uf_char.chr_(o - 65248);
            else
                res := res || c;
            end if;
        end loop;
        return res;
    end;

    function strip_(s varchar2) return varchar2 is
    begin
        return ltrim(rtrim(s, ws), ws);
    end;

    -- 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0
    function weekday_token(tok varchar2) return number is
        low varchar2(100 char) := lower(tok);
    begin
        if length(tok) = 1 and instr('月火水木金土日', tok) > 0 then
            return instr('月火水木金土日', tok);
        end if;
        if length(tok) = 3 and instr('月火水木金土日', substr(tok, 1, 1)) > 0 and substr(tok, 2) = '曜日' then
            return instr('月火水木金土日', substr(tok, 1, 1));
        end if;
        for i in 1 .. 7 loop
            if low = uf_dc.pick('mon|tue|wed|thu|fri|sat|sun', i) or low = uf_dc.pick('monday|tuesday|wednesday|thursday|friday|saturday|sunday', i) then
                return i;
            end if;
        end loop;
        return 0;
    end;

    function is_digit(c varchar2) return boolean is
    begin
        return c is not null and c between '0' and '9' and length(c) = 1;
    end;

    -- 語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE
    function squeeze(s varchar2) return varchar2 is
        kall constant varchar2(20 char) := '〇一二三四五六七八九十百千';
        res  varchar2(32767 char);
        n    number := nvl(length(s), 0);
        j    number;
        c    varchar2(4 char);
        a    varchar2(4 char);
        b    varchar2(4 char);
    begin
        for i in 1 .. n loop
            c := substr(s, i, 1);
            if instr(ws, c) > 0 then
                if i > 1 and i < n then
                    a := substr(s, i - 1, 1);
                    j := i + 1;
                    while j <= n and instr(ws, substr(s, j, 1)) > 0 loop
                        j := j + 1;
                    end loop;
                    b := case when j <= n then substr(s, j, 1) else null end;
                    if (is_digit(a) or instr(kall, a) > 0) and b is not null and (is_digit(b) or instr(kall, b) > 0) then
                        uf_dc.e_parse('HK-DTEXT-0001');
                    end if;
                end if;
            else
                res := res || c;
            end if;
        end loop;
        return res;
    end;

    -- 漢数字の並びの値。戻りは '値|形'（形は p<文字数> か l<千があるか 0/1>）。読めなければ null
    function kanji_value(tok varchar2) return varchar2 is
        kpos  constant varchar2(10 char) := '〇一二三四五六七八九';
        v     number := 0;
        pos   number := 1;
        total number := 0;
        has_sen number := 0;
        n     number := length(tok);
        mult  number;
        unit  varchar2(2 char);
    begin
        for i in 1 .. n loop
            if instr(kpos, substr(tok, i, 1)) = 0 then
                v := -1;
                exit;
            end if;
            v := least(v * 10 + instr(kpos, substr(tok, i, 1)) - 1, 1000000);
        end loop;
        if v >= 0 and n > 0 then
            return v || '|p' || n;
        end if;
        for i in 1 .. 3 loop
            unit := substr('千百十', i, 1);
            mult := case i when 1 then 1000 when 2 then 100 else 10 end;
            if pos + 1 <= n and instr('一二三四五六七八九', substr(tok, pos, 1)) > 0 and substr(tok, pos + 1, 1) = unit then
                total := total + (instr(kpos, substr(tok, pos, 1)) - 1) * mult;
                pos := pos + 2;
                if i = 1 then has_sen := 1; end if;
            elsif pos <= n and substr(tok, pos, 1) = unit then
                total := total + mult;
                pos := pos + 1;
                if i = 1 then has_sen := 1; end if;
            end if;
        end loop;
        if pos <= n and instr('一二三四五六七八九', substr(tok, pos, 1)) > 0 then
            total := total + instr(kpos, substr(tok, pos, 1)) - 1;
            pos := pos + 1;
        end if;
        if pos <> n + 1 then
            return null;
        end if;
        return total || '|l' || has_sen;
    end;

    -- 位置 i（1 始まり）から数を読む。戻りは '種類|値|形|次の位置'（種類 a=半角数字 k=漢数字）。数でなければ null。漢数字の文法違反は PARSE
    function read_num(s varchar2, i number) return varchar2 is
        kall constant varchar2(20 char) := '〇一二三四五六七八九十百千';
        n  number := nvl(length(s), 0);
        c  varchar2(4 char);
        j  number;
        r  varchar2(100);
        ds varchar2(100);
    begin
        if i > n then return null; end if;
        c := substr(s, i, 1);
        if is_digit(c) then
            j := i;
            while j <= n and is_digit(substr(s, j, 1)) loop
                j := j + 1;
            end loop;
            ds := substr(s, i, j - i);
            return 'a|' || case when length(ds) <= 4 then to_number(ds) else 0 end || '|' || length(ds) || '|' || j;
        end if;
        if instr(kall, c) > 0 then
            j := i;
            while j <= n and instr(kall, substr(s, j, 1)) > 0 loop
                j := j + 1;
            end loop;
            r := kanji_value(substr(s, i, j - i));
            if r is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
            return 'k|' || r || '|' || j;
        end if;
        return null;
    end;

    function fld(t varchar2, k number) return varchar2 is
    begin
        return regexp_substr(t, '[^|]+', 1, k);
    end;

    function era_ord_start(e number) return number is
    begin
        return case e when 1 then uf_dc.to_ord(1868, 1, 25) when 2 then uf_dc.to_ord(1912, 7, 30) when 3 then uf_dc.to_ord(1926, 12, 25)
                      when 4 then uf_dc.to_ord(1989, 1, 8) else uf_dc.to_ord(2019, 5, 1) end;
    end;

    function era_ord_end(e number) return number is
    begin
        return case e when 1 then uf_dc.to_ord(1912, 7, 29) when 2 then uf_dc.to_ord(1926, 12, 24) when 3 then uf_dc.to_ord(1989, 1, 7)
                      when 4 then uf_dc.to_ord(2019, 4, 30) else null end;
    end;

    -- 日付（with_day = 1）なら通日、年月（0）なら 年*100+月 を返す
    function parse(p_text varchar2, with_day number) return number is
        s       varchar2(32767 char);
        wd      number := 0;
        n       number;
        i       number;
        k       number;
        era     number := 0;
        yv      number;
        mv      number;
        dv      number := 0;
        ykind   varchar2(10);
        gan     boolean := false;
        marker  boolean;
        sep     varchar2(4 char);
        t       varchar2(200);
        tk      varchar2(10);
        tf      varchar2(20);
        ones    constant varchar2(10 char) := '明大昭平令';
        letters constant varchar2(10) := 'MTSHR';
        wmin    number := uf_dc.to_ord(1873, 1, 1);
        wmax    number := uf_dc.to_ord(2099, 12, 31);
        gy      number;
        ord_    number;
        first_  number;
        last_   number;
        p       number;
    begin
        s := strip_(norm(p_text));
        if with_day = 1 then
            -- 末尾の曜日を取り除く
            if substr(s, -1) = ')' and instr(s, '(') > 0 then
                p := instr(s, '(', -1);
                k := weekday_token(substr(s, p + 1, length(s) - p - 1));
                if k > 0 then
                    wd := k;
                    s := strip_(substr(s, 1, p - 1));
                end if;
            end if;
            if wd = 0 and length(s) >= 3 and substr(s, -2) = '曜日' and instr('月火水木金土日', substr(s, length(s) - 2, 1)) > 0 then
                wd := instr('月火水木金土日', substr(s, length(s) - 2, 1));
                s := strip_(substr(s, 1, length(s) - 3));
            end if;
        end if;
        if with_day = 1 and s is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
        s := squeeze(s);
        if with_day = 0 and length(s) > 1 and substr(s, -1) in ('分', '度') then
            s := substr(s, 1, length(s) - 1);
        end if;
        if s is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
        n := length(s);

        -- ---- 書き方を読む（_scan）
        if with_day = 1 and n = 8 and regexp_like(s, '^[0-9]+$') then
            yv := to_number(substr(s, 1, 4)); mv := to_number(substr(s, 5, 2)); dv := to_number(substr(s, 7, 2));
        elsif with_day = 0 and n = 6 and regexp_like(s, '^[0-9]+$') then
            yv := to_number(substr(s, 1, 4)); mv := to_number(substr(s, 5, 2));
        else
            k := 0;
            for x in 1 .. 5 loop
                if substr(s, 1, 2) = uf_dc.era_name(x) then era := x; k := 2; exit; end if;
            end loop;
            if era = 0 then
                for x in 1 .. 5 loop
                    if substr(s, 1, 1) = substr(ones, x, 1) then era := x; k := 1; exit; end if;
                end loop;
            end if;
            if era = 0 and regexp_like(s, '^[A-Za-z]') then
                for x in 1 .. 5 loop
                    if upper(substr(s, 1, 1)) = substr(letters, x, 1) then era := x; k := 1; exit; end if;
                end loop;
            end if;
            i := k + 1;
            if era > 0 then
                if substr(s, i, 1) = '元' then
                    gan := true; yv := 1; ykind := 'g'; i := i + 1;
                else
                    t := read_num(s, i);
                    if t is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                    tk := fld(t, 1);
                    if tk = 'a' and to_number(fld(t, 3)) > 3 then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                    ykind := tk; yv := to_number(fld(t, 2)); i := to_number(fld(t, 4));
                end if;
            else
                t := read_num(s, i);
                if t is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                tk := fld(t, 1);
                tf := fld(t, 3);
                -- 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り
                if tk = 'a' then
                    if to_number(tf) <> 4 then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                elsif not (tf = 'p4' or tf = 'l1') then
                    uf_dc.e_parse('HK-DTEXT-0001');
                end if;
                ykind := tk; yv := to_number(fld(t, 2)); i := to_number(fld(t, 4));
            end if;
            if i > n then uf_dc.e_parse('HK-DTEXT-0001'); end if;
            sep := substr(s, i, 1);
            if sep = '年' then
                marker := true;
            elsif sep in ('.', '/', '-') and not gan and ykind = 'a' then
                marker := false;
            else
                uf_dc.e_parse('HK-DTEXT-0001');
            end if;
            i := i + 1;
            t := read_num(s, i);
            if t is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
            tk := fld(t, 1);
            if (tk = 'a' and to_number(fld(t, 3)) > 2) or (not marker and tk <> 'a') then uf_dc.e_parse('HK-DTEXT-0001'); end if;
            mv := to_number(fld(t, 2)); i := to_number(fld(t, 4));
            if marker then
                if substr(s, i, 1) is null or substr(s, i, 1) <> '月' then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                i := i + 1;
                if with_day = 1 then
                    t := read_num(s, i);
                    if t is null then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                    if fld(t, 1) = 'a' and to_number(fld(t, 3)) > 2 then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                    dv := to_number(fld(t, 2)); i := to_number(fld(t, 4));
                    if substr(s, i, 1) is null or substr(s, i, 1) <> '日' then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                    i := i + 1;
                end if;
            elsif with_day = 1 then
                if substr(s, i, 1) is null or substr(s, i, 1) <> sep then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                t := read_num(s, i + 1);
                if t is null or fld(t, 1) <> 'a' or to_number(fld(t, 3)) > 2 then uf_dc.e_parse('HK-DTEXT-0001'); end if;
                dv := to_number(fld(t, 2)); i := to_number(fld(t, 4));
            end if;
            if i <> n + 1 then uf_dc.e_parse('HK-DTEXT-0001'); end if;
        end if;

        -- ---- 意味を確かめる
        if with_day = 1 then
            if era = 0 then
                if mv < 1 or mv > 12 or dv < 1 or dv > uf_dc.dim(yv, mv) then uf_dc.e_invalid('HK-COM-0002'); end if;
                if yv < 1 or yv > 9999 then uf_dc.e_range('HK-DATE-0011'); end if;
                ord_ := uf_dc.to_ord(yv, mv, dv);
            else
                if yv < 1 then uf_dc.e_invalid('HK-DATE-0005'); end if;
                gy := uf_dc.era_start_year(era) + yv - 1;
                if mv < 1 or mv > 12 or dv < 1 or dv > uf_dc.dim(gy, mv) then uf_dc.e_invalid('HK-COM-0002'); end if;
                ord_ := uf_dc.to_ord(gy, mv, dv);
                if ord_ < wmin then uf_dc.e_range('HK-DATE-0003'); end if;
                if ord_ < era_ord_start(era) or (era_ord_end(era) is not null and ord_ > era_ord_end(era)) then uf_dc.e_invalid('HK-DATE-0004'); end if;
                if ord_ > wmax then uf_dc.e_range('HK-DATE-0003'); end if;
            end if;
            if wd > 0 and mod(ord_ - 1, 7) + 1 <> wd then uf_dc.e_invalid('HK-DTEXT-0002'); end if;
            return ord_;
        end if;
        -- 年月
        if mv < 1 or mv > 12 then uf_dc.e_invalid('HK-CALC-0003'); end if;
        if era = 0 then
            if yv < 1 or yv > 9999 then uf_dc.e_range('HK-DATE-0011'); end if;
            return yv * 100 + mv;
        end if;
        if yv < 1 then uf_dc.e_invalid('HK-DATE-0005'); end if;
        gy := uf_dc.era_start_year(era) + yv - 1;
        first_ := uf_dc.to_ord(gy, mv, 1);
        last_ := uf_dc.to_ord(gy, mv, uf_dc.dim(gy, mv));
        if last_ < wmin then uf_dc.e_range('HK-DATE-0003'); end if;
        if last_ < era_ord_start(era) or (era_ord_end(era) is not null and first_ > era_ord_end(era)) then uf_dc.e_invalid('HK-DATE-0004'); end if;
        if first_ > wmax then uf_dc.e_range('HK-DATE-0003'); end if;
        return gy * 100 + mv;
    end;

    -- 元号の年（元年は「元」）
    function era_year_text(ey number) return varchar2 is
    begin
        return case when ey = 1 then '元' else to_char(ey) end;
    end;

    -- Excel の表示形式の記号を、長いものから順に調べる
    function match_tok(p varchar2, i number) return varchar2 is
        toks constant varchar2(100) := 'yyyy,dddd,aaaa,ddd,ggg,aaa,yy,mm,dd,gg,ee,m,d,g,e,E';
        t    varchar2(10);
    begin
        for k in 1 .. 16 loop
            t := regexp_substr(toks, '[^,]+', 1, k);
            if substr(p, i, length(t)) = t then
                return t;
            end if;
        end loop;
        return null;
    end;

end uf_dtx;
/

-- ---- 公開 ---------------------------------------------------------------

-- 西暦・和暦・漢数字・曜日つきの日付を読む
create or replace function dates_text_parse_date(p_text in varchar2) return date is
begin
    return uf_dc.dt(uf_dtx.parse(p_text, 1));
end;
/

-- Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く
create or replace function dates_text_format_date(d in date, pattern in varchar2) return varchar2 is
    y number; m number; dd number; n number;
    wd  number;
    res varchar2(32767 char);
    i   number := 1;
    len number := nvl(length(pattern), 0);
    j   number;
    tok varchar2(10);
    e   number;
    ey  number;
    c   varchar2(4 char);
begin
    if d is null then return null; end if;
    n := uf_dc.ymd(d, y, m, dd);
    wd := uf_dc.iso(n);
    while i <= len loop
        c := substr(pattern, i, 1);
        if c = '"' then
            j := nvl(instr(substr(pattern, i + 1), '"'), 0);
            if j = 0 then uf_dc.e_invalid('HK-DTEXT-0003'); end if;
            res := res || substr(pattern, i + 1, j - 1);
            i := i + j + 1;
            continue;
        end if;
        tok := uf_dtx.match_tok(pattern, i);
        if tok is null then
            res := res || c;
            i := i + 1;
            continue;
        end if;
        i := i + length(tok);
        if tok = 'yyyy' then res := res || lpad(to_char(y), 4, '0');
        elsif tok = 'yy' then res := res || lpad(to_char(mod(y, 100)), 2, '0');
        elsif tok = 'm' then res := res || to_char(m);
        elsif tok = 'mm' then res := res || lpad(to_char(m), 2, '0');
        elsif tok = 'd' then res := res || to_char(dd);
        elsif tok = 'dd' then res := res || lpad(to_char(dd), 2, '0');
        elsif tok = 'dddd' then res := res || uf_dc.pick('Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday', wd);
        elsif tok = 'ddd' then res := res || uf_dc.pick('Mon|Tue|Wed|Thu|Fri|Sat|Sun', wd);
        elsif tok = 'aaaa' then res := res || substr('月火水木金土日', wd, 1) || '曜日';
        elsif tok = 'aaa' then res := res || substr('月火水木金土日', wd, 1);
        else
            e := uf_dc.era_idx(n);
            ey := y - uf_dc.era_start_year(e) + 1;
            if tok = 'ggg' then res := res || uf_dc.era_name(e);
            elsif tok = 'gg' then res := res || substr('明大昭平令', e, 1);
            elsif tok = 'g' then res := res || substr('MTSHR', e, 1);
            elsif tok = 'e' then res := res || to_char(ey);
            elsif tok = 'ee' then res := res || lpad(to_char(ey), 2, '0');
            else res := res || uf_dtx.era_year_text(ey);
            end if;
        end if;
    end loop;
    return res;
end;
/

-- 期間を文字にする。from が後なら INVALID
create or replace function dates_text_format_range(p_from in date, p_to in date, style in number default 0) return varchar2 is
    ay number; am number; ad number;
    byr number; bm number; bd number;
    na number; nb number;
    ea number; eb number; eya number; eyb number;
    left_ varchar2(200 char);
    right_ varchar2(200 char);
begin
    if p_from is null or p_to is null or style is null then return null; end if;
    na := uf_dc.ymd(p_from, ay, am, ad);
    nb := uf_dc.ymd(p_to, byr, bm, bd);
    if style not in (0, 1, 2, 3) then uf_dc.e_invalid('HK-COM-0001'); end if;
    if na > nb then uf_dc.e_invalid('HK-CALC-0007'); end if;
    if style in (0, 1) then
        left_ := ay || '年' || am || '月' || ad || '日';
        if style = 1 and na = nb then return left_; end if;
        if style = 0 or ay <> byr then
            right_ := byr || '年' || bm || '月' || bd || '日';
        elsif am <> bm then
            right_ := bm || '月' || bd || '日';
        else
            right_ := bd || '日';
        end if;
        return left_ || '〜' || right_;
    end if;
    ea := uf_dc.era_idx(na); eb := uf_dc.era_idx(nb);
    eya := ay - uf_dc.era_start_year(ea) + 1; eyb := byr - uf_dc.era_start_year(eb) + 1;
    left_ := uf_dc.era_name(ea) || uf_dtx.era_year_text(eya) || '年' || am || '月' || ad || '日';
    if style = 3 and na = nb then return left_; end if;
    if style = 2 or ea <> eb or eya <> eyb then
        right_ := uf_dc.era_name(eb) || uf_dtx.era_year_text(eyb) || '年' || bm || '月' || bd || '日';
    elsif am <> bm then
        right_ := bm || '月' || bd || '日';
    else
        right_ := bd || '日';
    end if;
    return left_ || '〜' || right_;
end;
/

-- 年月を読んで YYYY-MM にする
create or replace function dates_text_parse_year_month(p_text in varchar2) return varchar2 is
    r number := uf_dtx.parse(p_text, 0);
begin
    return uf_dc.fmt_ym(trunc(r / 100), mod(r, 100));
end;
/

-- YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）
create or replace function dates_text_format_year_month(ym in varchar2, style in number default 0) return varchar2 is
    p number;
    y number;
    m number;
    e number;
    ey number;
begin
    if style is null then return null; end if;
    p := uf_dc.parse_ym(ym);
    y := trunc(p / 100);
    m := mod(p, 100);
    if style = 0 then return y || '年' || m || '月'; end if;
    if style not in (1, 2, 3) then uf_dc.e_invalid('HK-COM-0001'); end if;
    e := uf_dc.era_idx(uf_dc.to_ord(y, m, uf_dc.dim(y, m)));
    ey := y - uf_dc.era_start_year(e) + 1;
    if style = 1 then return uf_dc.era_name(e) || uf_dtx.era_year_text(ey) || '年' || m || '月'; end if;
    if style = 2 then return substr('MTSHR', e, 1) || ey || '.' || m; end if;
    return substr('MTSHR', e, 1) || lpad(to_char(ey), 2, '0') || '.' || lpad(to_char(m), 2, '0');
end;
/

-- ==== 23_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 会社のカレンダーモジュール（dates_calendar）
-- 文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
-- 手本は PostgreSQL 版 23_dates_calendar.sql（Python 版 hikarikit/dates_calendar）。定義の書き方・誤りの場所つきの INVALID は docs/dates-ext.md。
-- 誤りの場所は 'INVALID@yearly:2: …' のようにメッセージの頭に付く（場所の無い INVALID は 'INVALID: …'）。
-- 祝日を使う定義（holiday=jp・base が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。祝日は表 calendar_holiday。
-- 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
-- 営業日の一覧・休みの日の一覧・祝日の一覧は 3,700 個を超えると RANGE。
-- カレンダーの定義・営業時間の引数の NULL（Oracle では空文字）は、空の定義として扱う。
-- 日付の計算は dates_calc の uf_dc（通日）を使う。

create or replace type dc_closed_row as object (ord number, day date, reason varchar2(200 char));
/
create or replace type dc_closed_list as table of dc_closed_row;
/
create or replace type dc_hol_row as object (ord number, day date, name varchar2(100 char));
/
create or replace type dc_hol_list as table of dc_hol_row;
/

-- ---- 内部 ---------------------------------------------------------------

create or replace package uf_cal as
    type tstr is table of varchar2(4000 char) index by pls_integer;
    function split(s varchar2, sep varchar2) return tstr;
    function normalize(p_text varchar2) return varchar2;
    function reason(n number, nc varchar2) return varchar2;
    function step(n number, direction number, nc varchar2) return number;
    function nth_bd(y number, m number, k number, nc varchar2) return number;
    function hours(p_text varchar2) return varchar2;
    function cdt(s varchar2) return number;
    function fmt_date(n number) return varchar2;
    function ym_of(n number) return number;
end uf_cal;
/
create or replace package body uf_cal as

    function split(s varchar2, sep varchar2) return tstr is
        r   tstr;
        p   number := 1;
        q   number;
        k   number := 0;
    begin
        if s is null then return r; end if;
        loop
            q := instr(s, sep, p);
            k := k + 1;
            if q = 0 then
                r(k) := substr(s, p);
                exit;
            end if;
            r(k) := substr(s, p, q - p);
            p := q + length(sep);
        end loop;
        return r;
    end;

    function wd_idx(s varchar2) return number is
    begin
        return case s when 'mon' then 1 when 'tue' then 2 when 'wed' then 3 when 'thu' then 4
                      when 'fri' then 5 when 'sat' then 6 when 'sun' then 7 else 0 end;
    end;

    function wd_name(i number) return varchar2 is
    begin
        return case i when 1 then 'mon' when 2 then 'tue' when 3 then 'wed' when 4 then 'thu'
                      when 5 then 'fri' when 6 then 'sat' else 'sun' end;
    end;

    -- 昇順で重複のない固定幅のキーの並び（, 区切り）にキーを足す
    function keys_add(lst varchar2, k varchar2) return varchar2 is
        w number := length(k) + 1;
        n number;
        c varchar2(100);
    begin
        if lst is null then return k; end if;
        n := (length(lst) + 1) / w;
        c := substr(lst, (n - 1) * w + 1, w - 1);
        if c < k then return lst || ',' || k; end if;
        for i in 0 .. n - 1 loop
            c := substr(lst, i * w + 1, w - 1);
            if c = k then return lst; end if;
            if c > k then
                return substr(lst, 1, i * w) || k || ',' || substr(lst, i * w + 1);
            end if;
        end loop;
        return lst || ',' || k;
    end;

    -- 月日（MM-DD）を読んでキーの 4 文字（MMDD）にする。誤りは INVALID@loc
    function cal_md(t varchar2, nm varchar2, idx number) return varchar2 is
        m number;
        d number;
    begin
        if t is null or not regexp_like(t, '^[0-9]{2}-[0-9]{2}$') then uf_dc.e_invalid_at('HK-CAL-0005', nm || ':' || idx); end if;
        m := to_number(substr(t, 1, 2));
        d := to_number(substr(t, 4, 2));
        if m < 1 or m > 12 or d < 1 or d > uf_dc.dim(2000, m) then uf_dc.e_invalid_at('HK-CAL-0005', nm || ':' || idx); end if;
        return substr(t, 1, 2) || substr(t, 4, 2);
    end;

    -- YYYY-MM-DD を読んでキーの 8 文字にする。誤りは null
    function cal_iso(t varchar2) return varchar2 is
        y number;
        m number;
        d number;
    begin
        if t is null or not regexp_like(t, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') then return null; end if;
        y := to_number(substr(t, 1, 4));
        m := to_number(substr(t, 6, 2));
        d := to_number(substr(t, 9, 2));
        if y < 1 or m < 1 or m > 12 or d < 1 or d > uf_dc.dim(y, m) then return null; end if;
        return substr(t, 1, 4) || substr(t, 6, 2) || substr(t, 9, 2);
    end;

    -- 定義を読んで検査し、決まった形（base=…;weekly=…;nth=…;yearly=…;holiday=…;dates=…;work=…）の文字列にする
    function normalize(p_text varchar2) return varchar2 is
        s       varchar2(32767 char) := p_text;
        segs    tstr;
        seg     varchar2(4000 char);
        nm      varchar2(4000 char);
        val     varchar2(4000 char);
        eq      number;
        seen    varchar2(200) := ',';
        items   tstr;
        t       varchar2(4000 char);
        k       varchar2(4000 char);
        base_   varchar2(10) := 'none';
        hol     varchar2(10) := 'none';
        weekly  varchar2(4000 char);
        nth     varchar2(4000 char);
        yearly  varchar2(4000 char);
        dates_  varchar2(4000 char);
        work_   varchar2(4000 char);
        w       number;
        head    varchar2(10 char);
        a       varchar2(100);
        b       varchar2(100);
        parts   tstr;
        ka      varchar2(100);
        kb      varchar2(100);
        res     varchar2(4000 char);
        key     varchar2(100);
        sec     varchar2(4000 char);
        n       number;
    begin
        s := replace(replace(replace(replace(replace(s, ' '), chr(9)), chr(13)), chr(10)), '　');
        segs := split(s, ';');
        for si in 1 .. segs.count loop
            seg := segs(si);
            if seg is null then continue; end if;
            eq := instr(seg, '=');
            if eq = 0 then nm := seg; val := null; else nm := substr(seg, 1, eq - 1); val := substr(seg, eq + 1); end if;
            if nm is null then
                -- 名前が空（'=' や '=std'）: 場所は空文字（NULL の場所は付けない決まりと区別して 'INVALID@:' にする）
                raise_application_error(-20002, 'INVALID@: [HK-CAL-0001] カレンダーの定義が不正です');
            end if;
            if nm not in ('base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work') then
                uf_dc.e_invalid_at('HK-CAL-0001', nm);
            end if;
            if instr(seen, ',' || nm || ',') > 0 then uf_dc.e_invalid_at('HK-CAL-0001', nm); end if;
            seen := seen || nm || ',';
            if eq = 0 then uf_dc.e_invalid_at('HK-CAL-0002', nm); end if;
            if nm = 'base' then
                if val is null or val not in ('none', 'std', 'bank', 'gov') then uf_dc.e_invalid_at('HK-CAL-0003', nm); end if;
                base_ := val;
            elsif nm = 'holiday' then
                if val is null or val not in ('jp', 'none') then uf_dc.e_invalid_at('HK-CAL-0003', nm); end if;
                hol := val;
            else
                items := split(val, ',');
                if nm = 'weekly' then
                    for i in 1 .. items.count loop
                        w := wd_idx(items(i));
                        if w = 0 then uf_dc.e_invalid_at('HK-CAL-0004', 'weekly:' || i); end if;
                        weekly := keys_add(weekly, to_char(w));
                    end loop;
                elsif nm = 'nth' then
                    for i in 1 .. items.count loop
                        t := items(i);
                        w := wd_idx(substr(t, -3));
                        head := case when length(t) >= 3 then substr(t, 1, length(t) - 3) else null end;
                        if t is null or length(t) < 3 or w = 0 or head is null
                           or head not in ('1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5') then
                            uf_dc.e_invalid_at('HK-CAL-0004', 'nth:' || i);
                        end if;
                        nth := keys_add(nth, w || lpad(to_char(to_number(head) + 10), 2, '0'));
                    end loop;
                elsif nm = 'yearly' then
                    for i in 1 .. items.count loop
                        parts := split(items(i), '..');
                        if items(i) is null or parts.count > 2 then uf_dc.e_invalid_at('HK-CAL-0005', 'yearly:' || i); end if;
                        ka := cal_md(parts(1), 'yearly', i);
                        kb := case when parts.count = 1 then ka else cal_md(parts(2), 'yearly', i) end;
                        yearly := keys_add(yearly, ka || kb);
                    end loop;
                else
                    for i in 1 .. items.count loop
                        parts := split(items(i), '..');
                        if items(i) is null or parts.count > 2 then uf_dc.e_invalid_at('HK-CAL-0006', nm || ':' || i); end if;
                        ka := cal_iso(parts(1));
                        kb := case when parts.count = 1 then ka else cal_iso(parts(2)) end;
                        if ka is null or kb is null or ka > kb then uf_dc.e_invalid_at('HK-CAL-0006', nm || ':' || i); end if;
                        if nm = 'dates' then dates_ := keys_add(dates_, ka || kb);
                        else work_ := keys_add(work_, ka || kb); end if;
                    end loop;
                end if;
            end if;
        end loop;
        -- 決まった形
        if instr(seen, ',base,') > 0 then res := res || ';base=' || base_; end if;
        if weekly is not null then
            sec := null;
            n := (length(weekly) + 1) / 2;
            for i in 0 .. n - 1 loop
                sec := sec || case when i > 0 then ',' else '' end || wd_name(to_number(substr(weekly, i * 2 + 1, 1)));
            end loop;
            res := res || ';weekly=' || sec;
        end if;
        if nth is not null then
            sec := null;
            n := (length(nth) + 1) / 4;
            for i in 0 .. n - 1 loop
                key := substr(nth, i * 4 + 1, 3);
                sec := sec || case when i > 0 then ',' else '' end || to_char(to_number(substr(key, 2, 2)) - 10)
                       || wd_name(to_number(substr(key, 1, 1)));
            end loop;
            res := res || ';nth=' || sec;
        end if;
        if yearly is not null then
            sec := null;
            n := (length(yearly) + 1) / 9;
            for i in 0 .. n - 1 loop
                key := substr(yearly, i * 9 + 1, 8);
                a := substr(key, 1, 2) || '-' || substr(key, 3, 2);
                b := substr(key, 5, 2) || '-' || substr(key, 7, 2);
                sec := sec || case when i > 0 then ',' else '' end || a || case when a = b then '' else '..' || b end;
            end loop;
            res := res || ';yearly=' || sec;
        end if;
        if instr(seen, ',holiday,') > 0 then res := res || ';holiday=' || hol; end if;
        for i in 1 .. 2 loop
            k := case when i = 1 then dates_ else work_ end;
            if k is not null then
                sec := null;
                n := (length(k) + 1) / 17;
                for x in 0 .. n - 1 loop
                    key := substr(k, x * 17 + 1, 16);
                    a := substr(key, 1, 4) || '-' || substr(key, 5, 2) || '-' || substr(key, 7, 2);
                    b := substr(key, 9, 4) || '-' || substr(key, 13, 2) || '-' || substr(key, 15, 2);
                    sec := sec || case when x > 0 then ',' else '' end || a || case when a = b then '' else '..' || b end;
                end loop;
                res := res || ';' || case when i = 1 then 'dates' else 'work' end || '=' || sec;
            end if;
        end loop;
        return substr(res, 2);
    end;

    -- 決まった形の定義から、名前の節の値を取り出す（無ければ null）
    function sec(nc varchar2, nm varchar2) return varchar2 is
        p number := instr(';' || nc, ';' || nm || '=');
        r varchar2(4000 char);
    begin
        if p = 0 then return null; end if;
        r := substr(';' || nc, p + length(nm) + 2);
        p := instr(r, ';');
        return case when p = 0 then r else substr(r, 1, p - 1) end;
    end;

    -- 日付（YYYY-MM-DD）が範囲（, 区切りの `日付` か `日付..日付`）の中か
    function in_ranges(ds varchar2, rs varchar2) return boolean is
        r tstr;
        p number;
        x varchar2(100);
    begin
        if rs is null then return false; end if;
        r := split(rs, ',');
        for i in 1 .. r.count loop
            x := r(i);
            p := instr(x, '..');
            if p = 0 then
                if ds = x then return true; end if;
            elsif ds >= substr(x, 1, p - 1) and ds <= substr(x, p + 2) then
                return true;
            end if;
        end loop;
        return false;
    end;

    function ym_of(n number) return number is
        y number; m number; d number;
    begin
        uf_dc.from_ord(n, y, m, d);
        return y * 100 + m;
    end;

    function fmt_date(n number) return varchar2 is
        y number; m number; d number;
    begin
        uf_dc.from_ord(n, y, m, d);
        return to_char(y, 'FM0000') || '-' || to_char(m, 'FM00') || '-' || to_char(d, 'FM00');
    end;

    -- 休みの理由（営業日なら null）。nc は決まった形の定義
    function reason(n number, nc varchar2) return varchar2 is
        y number; m number; dd number;
        ds varchar2(10);
        md varchar2(5);
        w number;
        base_ varchar2(10);
        uses boolean;
        h varchar2(100 char);
        s varchar2(4000 char);
        k number;
        back number;
        it varchar2(100);
        nn number;
        wn varchar2(10);
        p number;
        a varchar2(10);
        b varchar2(10);
        l tstr;
    begin
        uf_dc.from_ord(n, y, m, dd);
        ds := to_char(y, 'FM0000') || '-' || to_char(m, 'FM00') || '-' || to_char(dd, 'FM00');
        base_ := nvl(sec(nc, 'base'), 'none');
        if in_ranges(ds, sec(nc, 'work')) then return null; end if;
        uses := base_ <> 'none' or nvl(sec(nc, 'holiday'), 'none') = 'jp';
        if uses and (y < 1955 or y > 2099) then uf_dc.e_range('HK-DATE-0001'); end if;
        w := uf_dc.iso(n);
        if base_ <> 'none' then
            if w = 6 then return '土曜'; end if;
            if w = 7 then return '日曜'; end if;
        end if;
        if uses then
            begin
                select hname into h from calendar_holiday where hday = to_date(ds, 'YYYY-MM-DD');
                return h;
            exception when no_data_found then null;
            end;
        end if;
        if base_ = 'bank' and ((m = 12 and dd = 31) or (m = 1 and dd <= 3)) then return '年末年始'; end if;
        if base_ = 'gov' and ((m = 12 and dd >= 29) or (m = 1 and dd <= 3)) then return '年末年始'; end if;
        s := sec(nc, 'weekly');
        if s is not null and instr(',' || s || ',', ',' || wd_name(w) || ',') > 0 then return '毎週'; end if;
        s := sec(nc, 'nth');
        if s is not null then
            k := trunc((dd - 1) / 7) + 1;
            back := trunc((uf_dc.dim(y, m) - dd) / 7) + 1;
            l := split(s, ',');
            for i in 1 .. l.count loop
                it := l(i);
                nn := to_number(substr(it, 1, length(it) - 3));
                wn := substr(it, -3);
                if wn = wd_name(w) and (k = nn or back = -nn) then
                    if nn > 0 then return '第' || nn || substr('月火水木金土日', w, 1) || '曜'; end if;
                    if nn = -1 then return '最終' || substr('月火水木金土日', w, 1) || '曜'; end if;
                    return '後ろから第' || (-nn) || substr('月火水木金土日', w, 1) || '曜';
                end if;
            end loop;
        end if;
        s := sec(nc, 'yearly');
        if s is not null then
            md := to_char(m, 'FM00') || '-' || to_char(dd, 'FM00');
            l := split(s, ',');
            for i in 1 .. l.count loop
                it := l(i);
                p := instr(it, '..');
                a := case when p = 0 then it else substr(it, 1, p - 1) end;
                b := case when p = 0 then it else substr(it, p + 2) end;
                if (a <= b and md >= a and md <= b) or (a > b and (md >= a or md <= b)) then
                    return '毎年';
                end if;
            end loop;
        end if;
        if in_ranges(ds, sec(nc, 'dates')) then return '指定日'; end if;
        return null;
    end;

    -- n 日の次（direction=1）か前（-1）の営業日。3,700 日探して無ければ RANGE
    function step(n number, direction number, nc varchar2) return number is
        c number := n;
    begin
        for i in 1 .. 3700 loop
            c := c + direction;
            if c < 1 or c > 3652059 then uf_dc.e_range('HK-DATE-0002'); end if;
            if reason(c, nc) is null then return c; end if;
        end loop;
        uf_dc.e_range('HK-CAL-0010');
        return null;
    end;

    -- 月の n 番目の営業日（k 負なら後ろから）。無ければ INVALID
    function nth_bd(y number, m number, k number, nc varchar2) return number is
        f  number;
        dm number;
        c  number := 0;
        d  number;
    begin
        if k = 0 then uf_dc.e_invalid_at('HK-DATE-0010'); end if;
        uf_dc.need_month(m);
        uf_dc.need_year(y);
        f := uf_dc.to_ord(y, m, 1);
        dm := uf_dc.dim(y, m);
        for i in 0 .. dm - 1 loop
            d := case when k > 0 then f + i else f + (dm - 1 - i) end;
            if reason(d, nc) is null then
                c := c + 1;
                if c = abs(k) then return d; end if;
            end if;
        end loop;
        uf_dc.e_invalid_at('HK-DATE-0012');
        return null;
    end;

    function hm(t varchar2, allow24 boolean, p_code varchar2) return number is
        h  number;
        mi number;
    begin
        if t is null or not regexp_like(t, '^[0-9]{2}:[0-9]{2}$') then uf_dc.e_invalid_at(p_code); end if;
        h := to_number(substr(t, 1, 2));
        mi := to_number(substr(t, 4, 2));
        if mi > 59 or h > 24 or (h = 24 and (mi <> 0 or not allow24)) then uf_dc.e_invalid_at(p_code); end if;
        return h * 60 + mi;
    end;

    -- 営業時間の定義 `09:00-12:00,13:00-18:00` → '開始分-終了分,…'。誤りは INVALID
    function hours(p_text varchar2) return varchar2 is
        l        tstr;
        part     varchar2(100);
        a        number;
        b        number;
        last_end number := -1;
        res      varchar2(4000 char);
    begin
        if p_text is null then uf_dc.e_invalid_at('HK-CAL-0007'); end if;
        l := split(p_text, ',');
        for i in 1 .. l.count loop
            part := l(i);
            if part is null or length(part) <> 11 or substr(part, 6, 1) <> '-' then uf_dc.e_invalid_at('HK-CAL-0007'); end if;
            a := hm(substr(part, 1, 5), false, 'HK-CAL-0007');
            b := hm(substr(part, 7, 5), true, 'HK-CAL-0007');
            if a >= b or (last_end >= 0 and a < last_end) then uf_dc.e_invalid_at('HK-CAL-0007'); end if;
            last_end := b;
            res := res || case when res is null then '' else ',' end || a || '-' || b;
        end loop;
        return res;
    end;

    -- 日時 `YYYY-MM-DD HH:MM` を読む。戻りは 通日 * 10000 + 0 時からの分（形の誤りは INVALID）
    function cdt(s varchar2) return number is
        iso varchar2(8);
    begin
        if s is null or length(s) <> 16 or substr(s, 11, 1) <> ' ' then uf_dc.e_invalid_at('HK-CAL-0008'); end if;
        iso := cal_iso(substr(s, 1, 10));
        if iso is null then   -- 手本は parse_iso の誤りをそのまま出す（形の誤りと、存在しない日で番号が分かれる）
            if not regexp_like(substr(s, 1, 10), '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') then
                uf_dc.e_invalid('HK-CALC-0001');
            end if;
            uf_dc.e_invalid('HK-COM-0002');
        end if;
        return uf_dc.to_ord(to_number(substr(iso, 1, 4)), to_number(substr(iso, 5, 2)), to_number(substr(iso, 7, 2))) * 10000
               + hm(substr(s, 12, 5), false, 'HK-CAL-0008');
    end;

end uf_cal;
/

-- ---- 公開 ---------------------------------------------------------------

-- 定義を検査して決まった形に並べ直す。誤りは INVALID@場所
create or replace function dates_calendar_normalize(calendar in varchar2) return varchar2 is
begin
    return uf_cal.normalize(calendar);
end;
/

create or replace function dates_calendar_is_business_day(d in date, calendar in varchar2) return number is
    nc varchar2(4000 char);
    n  number;
begin
    if d is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    n := uf_dc.ordn(d);
    return case when uf_cal.reason(n, nc) is null then 1 else 0 end;
end;
/

-- 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら null
create or replace function dates_calendar_closed_reason(d in date, calendar in varchar2) return varchar2 is
    nc varchar2(4000 char);
    n  number;
begin
    if d is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    n := uf_dc.ordn(d);
    return uf_cal.reason(n, nc);
end;
/

create or replace function dates_calendar_next_business_day(d in date, calendar in varchar2) return date is
    nc varchar2(4000 char);
begin
    if d is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    return uf_dc.dt(uf_cal.step(uf_dc.ordn(d), 1, nc));
end;
/

create or replace function dates_calendar_prev_business_day(d in date, calendar in varchar2) return date is
    nc varchar2(4000 char);
begin
    if d is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    return uf_dc.dt(uf_cal.step(uf_dc.ordn(d), -1, nc));
end;
/

-- n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）
create or replace function dates_calendar_add_business_days(d in date, n in number, calendar in varchar2) return date is
    nc varchar2(4000 char);
    c  number;
begin
    if d is null or n is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    c := uf_dc.ordn(d);
    for i in 1 .. abs(n) loop
        c := uf_cal.step(c, case when n >= 0 then 1 else -1 end, nc);
    end loop;
    return uf_dc.dt(c);
end;
/

-- 寄せ方 mode: 0 寄せない・1 翌営業日・2 前営業日・3 翌（月をまたぐなら前）・4 前（月をまたぐなら翌）
create or replace function dates_calendar_adjust(d in date, p_mode in number, calendar in varchar2) return date is
    nc varchar2(4000 char);
    n  number;
    f  number;
begin
    if d is null or p_mode is null then return null; end if;
    n := uf_dc.ordn(d);
    if p_mode not in (0, 1, 2, 3, 4) then uf_dc.e_invalid_at('HK-COM-0001'); end if;
    nc := uf_cal.normalize(calendar);
    if p_mode = 0 or uf_cal.reason(n, nc) is null then return uf_dc.dt(n); end if;
    if p_mode = 1 then return uf_dc.dt(uf_cal.step(n, 1, nc)); end if;
    if p_mode = 2 then return uf_dc.dt(uf_cal.step(n, -1, nc)); end if;
    if p_mode = 3 then
        f := uf_cal.step(n, 1, nc);
        if uf_cal.ym_of(f) = uf_cal.ym_of(n) then return uf_dc.dt(f); end if;
        return uf_dc.dt(uf_cal.step(n, -1, nc));
    end if;
    f := uf_cal.step(n, -1, nc);
    if uf_cal.ym_of(f) = uf_cal.ym_of(n) then return uf_dc.dt(f); end if;
    return uf_dc.dt(uf_cal.step(n, 1, nc));
end;
/

-- 両端を含む営業日数。from が後なら負
create or replace function dates_calendar_count_business_days(p_from in date, p_to in date, calendar in varchar2) return number is
    nc   varchar2(4000 char);
    a    number;
    b    number;
    sign number := 1;
    k    number := 0;
    x    number;
begin
    if p_from is null or p_to is null then return null; end if;
    a := uf_dc.ordn(p_from);
    b := uf_dc.ordn(p_to);
    nc := uf_cal.normalize(calendar);
    if a > b then x := a; a := b; b := x; sign := -1; end if;
    for c in a .. b loop
        if uf_cal.reason(c, nc) is null then k := k + 1; end if;
    end loop;
    return k * sign;
end;
/

create or replace function dates_calendar_list_business_days(p_from in date, p_to in date, calendar in varchar2)
return dc_date_list pipelined is
    nc varchar2(4000 char);
    a  number;
    b  number;
    k  number := 0;
begin
    if p_from is null or p_to is null then return; end if;
    a := uf_dc.ordn(p_from);
    b := uf_dc.ordn(p_to);
    nc := uf_cal.normalize(calendar);
    for c in a .. b loop
        if uf_cal.reason(c, nc) is null then
            k := k + 1;
            if k > 3700 then uf_dc.e_range('HK-CALC-0009'); end if;
            pipe row (dc_date_row(k, uf_dc.dt(c)));
        end if;
    end loop;
    return;
end;
/

-- 休みの日と理由の表
create or replace function dates_calendar_list_closed_days(p_from in date, p_to in date, calendar in varchar2)
return dc_closed_list pipelined is
    nc varchar2(4000 char);
    a  number;
    b  number;
    k  number := 0;
    r  varchar2(200 char);
begin
    if p_from is null or p_to is null then return; end if;
    a := uf_dc.ordn(p_from);
    b := uf_dc.ordn(p_to);
    nc := uf_cal.normalize(calendar);
    for c in a .. b loop
        r := uf_cal.reason(c, nc);
        if r is not null then
            k := k + 1;
            if k > 3700 then uf_dc.e_range('HK-CALC-0009'); end if;
            pipe row (dc_closed_row(k, uf_dc.dt(c), r));
        end if;
    end loop;
    return;
end;
/

create or replace function dates_calendar_business_days_in_month(p_year in number, p_month in number, calendar in varchar2) return number is
    nc varchar2(4000 char);
    f  number;
    k  number := 0;
begin
    if p_year is null or p_month is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    uf_dc.need_month(p_month);
    uf_dc.need_year(p_year);
    f := uf_dc.to_ord(p_year, p_month, 1);
    for i in 0 .. uf_dc.dim(p_year, p_month) - 1 loop
        if uf_cal.reason(f + i, nc) is null then k := k + 1; end if;
    end loop;
    return k;
end;
/

-- 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID
create or replace function dates_calendar_nth_business_day(p_year in number, p_month in number, n in number, calendar in varchar2) return date is
    nc varchar2(4000 char);
begin
    if p_year is null or p_month is null or n is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    return uf_dc.dt(uf_cal.nth_bd(p_year, p_month, n, nc));
end;
/

create or replace function dates_calendar_last_business_day(p_year in number, p_month in number, calendar in varchar2) return date is
    nc varchar2(4000 char);
begin
    if p_year is null or p_month is null then return null; end if;
    nc := uf_cal.normalize(calendar);
    return uf_dc.dt(uf_cal.nth_bd(p_year, p_month, -1, nc));
end;
/

-- 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形
create or replace function dates_calendar_add_business_minutes(datetime_text in varchar2, minutes in number, hours in varchar2,
                                                               calendar in varchar2) return varchar2 is
    dtv       number;
    nc        varchar2(4000 char);
    ph        varchar2(4000 char);
    periods   uf_cal.tstr;
    pr        varchar2(100);
    day_      number;
    t         number;
    remaining number;
    s         number;
    e         number;
    st        number;
    mm        number;
begin
    if minutes is null then return null; end if;
    dtv := uf_cal.cdt(datetime_text);
    if minutes < 0 then uf_dc.e_invalid_at('HK-CAL-0009'); end if;
    ph := uf_cal.hours(hours);
    nc := uf_cal.normalize(calendar);
    periods := uf_cal.split(ph, ',');
    day_ := trunc(dtv / 10000);
    t := mod(dtv, 10000);
    remaining := minutes;
    if uf_cal.reason(day_, nc) is not null then
        day_ := uf_cal.step(day_, 1, nc);
        t := 0;
    end if;
    loop
        for i in 1 .. periods.count loop
            pr := periods(i);
            s := to_number(substr(pr, 1, instr(pr, '-') - 1));
            e := to_number(substr(pr, instr(pr, '-') + 1));
            if e <= t then continue; end if;
            st := greatest(s, t);
            if remaining <= e - st then
                mm := st + remaining;
                if mm >= 1440 then
                    day_ := day_ + 1;
                    if day_ > 3652059 then uf_dc.e_range('HK-DATE-0002'); end if;
                    mm := mm - 1440;
                end if;
                return uf_cal.fmt_date(day_) || ' ' || lpad(to_char(trunc(mm / 60)), 2, '0') || ':' || lpad(to_char(mod(mm, 60)), 2, '0');
            end if;
            remaining := remaining - (e - st);
        end loop;
        day_ := uf_cal.step(day_, 1, nc);
        t := 0;
    end loop;
end;
/

-- 2 つの日時の間の営業時間（分）。from が後なら負
create or replace function dates_calendar_business_minutes_between(p_from in varchar2, p_to in varchar2, hours in varchar2,
                                                                   calendar in varchar2) return number is
    fa      number := uf_cal.cdt(p_from);
    fb      number := uf_cal.cdt(p_to);
    ph      varchar2(4000 char) := uf_cal.hours(hours);
    nc      varchar2(4000 char) := uf_cal.normalize(calendar);
    periods uf_cal.tstr := uf_cal.split(ph, ',');
    pr      varchar2(100);
    a       number;
    b       number;
    sign    number := 1;
    lo      number;
    hi      number;
    total   number := 0;
begin
    if fa > fb then a := fb; b := fa; sign := -1; else a := fa; b := fb; end if;
    for n in trunc(a / 10000) .. trunc(b / 10000) loop
        if uf_cal.reason(n, nc) is not null then continue; end if;
        lo := case when n = trunc(a / 10000) then mod(a, 10000) else 0 end;
        hi := case when n = trunc(b / 10000) then mod(b, 10000) else 1440 end;
        for i in 1 .. periods.count loop
            pr := periods(i);
            total := total + greatest(0, least(to_number(substr(pr, instr(pr, '-') + 1)), hi)
                                         - greatest(to_number(substr(pr, 1, instr(pr, '-') - 1)), lo));
        end loop;
    end loop;
    return total * sign;
end;
/

-- ---- 祝日の一覧 -----------------------------------------------------------------

create or replace function dates_holidays_list_year(p_year in number) return dc_hol_list pipelined is
begin
    if p_year is null then return; end if;
    if p_year < 1955 or p_year > 2099 then uf_dc.e_range('HK-DATE-0001'); end if;
    for r in (select row_number() over (order by h.hday) rn, h.hday, h.hname
                from calendar_holiday h
               where h.hday between uf_dc.mk(p_year, 1, 1) and uf_dc.mk(p_year, 12, 31) order by h.hday) loop
        pipe row (dc_hol_row(r.rn, r.hday, r.hname));
    end loop;
    return;
end;
/

create or replace function dates_holidays_list_range(p_from in date, p_to in date) return dc_hol_list pipelined is
    n number;
    cnt number;
begin
    if p_from is null or p_to is null then return; end if;
    n := uf_dc.ordn(p_from);
    n := uf_dc.ordn(p_to);
    if extract(year from p_from) < 1955 or extract(year from p_from) > 2099
       or extract(year from p_to) < 1955 or extract(year from p_to) > 2099 then
        uf_dc.e_range('HK-DATE-0001');
    end if;
    select count(*) into cnt from calendar_holiday h where h.hday between p_from and p_to;
    if cnt > 3700 then uf_dc.e_range('HK-CALC-0009'); end if;
    for r in (select row_number() over (order by h.hday) rn, h.hday, h.hname
                from calendar_holiday h where h.hday between p_from and p_to order by h.hday) loop
        pipe row (dc_hol_row(r.rn, r.hday, r.hname));
    end loop;
    return;
end;
/

-- その日より後の最初の祝日（1 行）。2099 年を超えるなら RANGE
create or replace function dates_holidays_next_holiday(d in date) return dc_hol_list pipelined is
    n  number;
    dd date;
    nn varchar2(100 char);
begin
    if d is null then return; end if;
    n := uf_dc.ordn(d);
    if extract(year from d) < 1955 or extract(year from d) > 2099 then uf_dc.e_range('HK-DATE-0001'); end if;
    begin
        select hday, hname into dd, nn
          from (select h.hday, h.hname from calendar_holiday h where h.hday > d order by h.hday)
         where rownum = 1;
    exception when no_data_found then
        uf_dc.e_range('HK-DATE-0001');
    end;
    pipe row (dc_hol_row(1, dd, nn));
    return;
end;
/

-- ==== 30_text.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 文字モジュール（全角・半角・かな、全銀カナ、CP932）
-- 手本は Java 版 com.mileagetechno.hikarikit.text。文字の位置はコードポイント単位（0 始まり）。
-- データベースの文字コードは AL32UTF8 であること。文字列は VARCHAR2 を使う（NVARCHAR2 は使わない）。
-- Oracle は空文字（''）を NULL として扱うので、結果が空文字になるときは NULL が返る。
--
-- 変換の対象 flags: 1=英数字 2=記号 4=空白 8=カナ（15=全部）

-- ---- 内部 -----------------------------------------------------------------------

create or replace package uf_text as
    function full_of_half return varchar2;
    function half_kana(p_c pls_integer) return varchar2;
    function combine_kana(p_half pls_integer, p_mark pls_integer) return pls_integer;
    function zengin_allowed(p_x pls_integer, p_ext boolean) return boolean;
    function zengin_convert(p_input varchar2, p_ext boolean, p_offset pls_integer) return varchar2;
    function zengin_append(p_input varchar2, p_from pls_integer, p_to pls_integer, p_after boolean,
                           p_before boolean, p_ext boolean) return varchar2;
    function find_non_cp932(p_input varchar2) return pls_integer;
end uf_text;
/
create or replace package body uf_text as

    -- U+FF61〜U+FF9D の半角カナに対応する全角の文字（61 文字）
    function full_of_half return varchar2 is
    begin
        return '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
    end;

    -- 全角の文字（コードポイント）に対応する半角カナ（濁点つきは 2 文字）。無ければ null
    function half_kana(p_c pls_integer) return varchar2 is
        i    pls_integer;
        k    pls_integer;
        base pls_integer;
        dk   varchar2(4) := uf_char.chr_(65438);   -- ﾞ U+FF9E
        hd   varchar2(4) := uf_char.chr_(65439);   -- ﾟ U+FF9F
        ok   boolean;
    begin
        if p_c >= 12288 and p_c <= 12540 or p_c = 12443 or p_c = 12444 then
            i := instr(full_of_half, uf_char.chr_(p_c));
            if i > 0 then
                return uf_char.chr_(65376 + i);
            end if;
        end if;
        if p_c = 12532 then return uf_char.chr_(65395) || dk; end if;   -- ヴ → ｳﾞ
        if p_c = 12535 then return uf_char.chr_(65436) || dk; end if;   -- ヷ → ﾜﾞ
        if p_c = 12538 then return uf_char.chr_(65382) || dk; end if;   -- ヺ → ｦﾞ
        if p_c = 12443 or p_c = 12441 then return dk; end if;           -- ゛ と結合用の濁点
        if p_c = 12444 or p_c = 12442 then return hd; end if;           -- ゜ と結合用の半濁点
        -- ガ〜ド
        if p_c >= 12460 and p_c <= 12489 then
            if p_c <= 12482 then
                ok := mod(p_c - 12459, 2) = 1;
            else
                ok := p_c in (12485, 12487, 12489);
            end if;
            if ok then
                return half_kana(p_c - 1) || dk;
            end if;
        end if;
        -- バ〜ボ・パ〜ポ
        if p_c >= 12495 and p_c <= 12509 then   -- 0x30CF〜0x30DD
            k := mod(p_c - 12495, 3);
            base := p_c - k;
            if k = 1 then
                return half_kana(base) || dk;
            elsif k = 2 then
                return half_kana(base) || hd;
            end if;
        end if;
        return null;
    end;

    -- 半角カナ（コードポイント）＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0
    function combine_kana(p_half pls_integer, p_mark pls_integer) return pls_integer is
        i pls_integer := p_half - 65377;   -- 0xFF61
        f pls_integer;
    begin
        if i < 0 or i >= length(full_of_half) then
            return 0;
        end if;
        f := uf_char.cp(substr(full_of_half, i + 1, 1));
        if p_mark = 65438 then          -- ﾞ
            if f = 12454 then return 12532; end if;   -- ウ → ヴ
            if f = 12527 then return 12535; end if;   -- ワ → ヷ
            if f = 12530 then return 12538; end if;   -- ヲ → ヺ
            if (f >= 12459 and f <= 12481 and mod(f - 12459, 2) = 0) or f in (12484, 12486, 12488) then
                return f + 1;
            end if;
            if f >= 12495 and f <= 12507 and mod(f - 12495, 3) = 0 then
                return f + 1;
            end if;
        elsif p_mark = 65439 then       -- ﾟ
            if f >= 12495 and f <= 12507 and mod(f - 12495, 3) = 0 then
                return f + 2;
            end if;
        end if;
        return 0;
    end;

    -- 全銀フォーマットで使える半角の 1 文字か（コードポイント）
    function zengin_allowed(p_x pls_integer, p_ext boolean) return boolean is
    begin
        return (p_x between 48 and 57) or (p_x between 65 and 90)
            or p_x in (32, 40, 41, 45, 46)
            or (p_x between 65382 and 65439 and p_x <> 65392)
            or (p_ext and p_x in (92, 47, 65378, 65379));
    end;

    -- 全銀カナに変換する本体。p_offset は位置の数え始め（エラーの位置用）
    function zengin_convert(p_input varchar2, p_ext boolean, p_offset pls_integer) return varchar2 is
        small_full  constant varchar2(100) := 'ァィゥェォッャュョヮヵヶヰヱ';
        large_full  constant varchar2(100) := 'アイウエオツヤユヨワカケイエ';
        small_half  constant varchar2(100) := 'ｧｨｩｪｫｯｬｭｮ';
        large_half  constant varchar2(100) := 'ｱｲｳｴｵﾂﾔﾕﾖ';
        out_ varchar2(32767);
        c    pls_integer;
        idx  pls_integer;
        k    pls_integer;
        seq  varchar2(100);
        x    varchar2(4);
        xc   pls_integer;
        h    varchar2(100);
        skip boolean;
    begin
        for idx in 0 .. nvl(length(p_input), 0) - 1 loop
            c := uf_char.cp(substr(p_input, idx + 1, 1));
            skip := false;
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
                skip := true;
            elsif c = 12539 or c = 65381 then     -- ・ ･ → .
                out_ := out_ || '.';
                skip := true;
            elsif c = 92 or c = 165 or c = 65509 then   -- \ ¥ ￥
                if not p_ext then
                    uf_err.err_invalid_at('HK-TEXT-0001', p_offset + idx, '全銀フォーマットで使えない文字です: 位置 ' || (p_offset + idx)
                                          || ' 「' || uf_char.chr_(c) || '」');
                end if;
                out_ := out_ || '\';
                skip := true;
            end if;
            if not skip then
                if c = 12300 then
                    c := 65378;
                elsif c = 12301 then
                    c := 65379;
                end if;
                if c = 12536 then
                    seq := uf_char.chr_(65394) || uf_char.chr_(65438);    -- ヸ → ｲﾞ
                elsif c = 12537 then
                    seq := uf_char.chr_(65396) || uf_char.chr_(65438);    -- ヹ → ｴﾞ
                else
                    k := instr(small_full, uf_char.chr_(c));
                    if k > 0 then
                        c := uf_char.cp(substr(large_full, k, 1));
                    end if;
                    h := half_kana(c);
                    seq := nvl(h, uf_char.chr_(c));
                end if;
                for j in 1 .. length(seq) loop
                    x := substr(seq, j, 1);
                    k := instr(small_half, x);
                    if k > 0 then
                        x := substr(large_half, k, 1);
                    end if;
                    xc := uf_char.cp(x);
                    if not zengin_allowed(xc, p_ext) then
                        uf_err.err_invalid_at('HK-TEXT-0001', p_offset + idx, '全銀フォーマットで使えない文字です: 位置 ' || (p_offset + idx)
                                              || ' 「' || uf_char.chr_(c) || '」');
                    end if;
                    out_ := out_ || x;
                end loop;
            end if;
        end loop;
        return out_;
    end;

    -- cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
    function zengin_append(p_input varchar2, p_from pls_integer, p_to pls_integer, p_after boolean,
                           p_before boolean, p_ext boolean) return varchar2 is
        f  pls_integer := p_from;
        t  pls_integer := p_to;
        ch varchar2(4);
    begin
        if p_after then
            while f < t loop
                ch := substr(p_input, f + 1, 1);
                exit when ch not in (' ', '　');
                f := f + 1;
            end loop;
        end if;
        if p_before then
            while t > f loop
                ch := substr(p_input, t, 1);
                exit when ch not in (' ', '　');
                t := t - 1;
            end loop;
        end if;
        if t - f <= 0 then
            return null;
        end if;
        return zengin_convert(substr(p_input, f + 1, t - f), p_ext, f);
    end;

    -- CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1
    function find_non_cp932(p_input varchar2) return pls_integer is
        bm raw(8192);
        c  pls_integer;
        b  pls_integer;
    begin
        for r in (select bits from cp932_bitmap order by page) loop
            bm := utl_raw.concat(bm, r.bits);
        end loop;
        if bm is null then
            raise_application_error(-20002, 'INVALID: cp932_bitmap が空です（90_data.sql を流してください）');   -- 番号なし（データを流し忘れたときの案内）
        end if;
        for i in 1 .. nvl(length(p_input), 0) loop
            c := uf_char.cp(substr(p_input, i, 1));
            if c > 65535 then
                return i - 1;
            end if;
            b := utl_raw.cast_to_binary_integer(utl_raw.substr(bm, trunc(c / 8) + 1, 1));
            if bitand(b, power(2, mod(c, 8))) = 0 then
                return i - 1;
            end if;
        end loop;
        return -1;
    end;

end uf_text;
/

-- ---- かな・全角半角 ---------------------------------------------------------------

-- 全角 → 半角。flags は 1=英数字 2=記号 4=空白 8=カナ。漢字などはそのまま
create or replace function text_kana_to_hankaku(input in varchar2, flags in number default 15) return varchar2 is
    out_ varchar2(32767);
    ch   varchar2(4);
    c    pls_integer;
    a    pls_integer;
    h    varchar2(100);
    alnum boolean;
    done boolean;
begin
    if input is null or flags is null then return null; end if;
    for i in 1 .. length(input) loop
        ch := substr(input, i, 1);
        c := uf_char.cp(ch);
        done := false;
        if c >= 65281 and c <= 65374 then              -- ！〜～
            a := c - 65248;
            alnum := (a between 48 and 57) or (a between 65 and 90) or (a between 97 and 122);
            if (alnum and bitand(flags, 1) <> 0) or (not alnum and bitand(flags, 2) <> 0) then
                out_ := out_ || chr(a);
                done := true;
            end if;
        elsif c = 12288 then                            -- 全角空白
            if bitand(flags, 4) <> 0 then
                out_ := out_ || ' ';
                done := true;
            end if;
        elsif bitand(flags, 8) <> 0 then
            h := uf_text.half_kana(c);
            if h is not null then
                out_ := out_ || h;
                done := true;
            end if;
        end if;
        if not done then
            out_ := out_ || ch;
        end if;
    end loop;
    return out_;
end;
/

-- 半角 → 全角。flags は text_kana_to_hankaku と同じ。ｶﾞ のような 2 文字は 1 文字にまとめる
create or replace function text_kana_to_zenkaku(input in varchar2, flags in number default 15) return varchar2 is
    out_ varchar2(32767);
    ch   varchar2(4);
    c    pls_integer;
    m    pls_integer;
    comb pls_integer;
    alnum boolean;
    i    pls_integer := 1;
    n    pls_integer;
    done boolean;
begin
    if input is null or flags is null then return null; end if;
    n := length(input);
    while i <= n loop
        ch := substr(input, i, 1);
        c := uf_char.cp(ch);
        i := i + 1;
        done := false;
        if c >= 33 and c <= 126 then
            alnum := (c between 48 and 57) or (c between 65 and 90) or (c between 97 and 122);
            if (alnum and bitand(flags, 1) <> 0) or (not alnum and bitand(flags, 2) <> 0) then
                out_ := out_ || uf_char.chr_(c + 65248);
                done := true;
            end if;
        elsif c = 32 then
            if bitand(flags, 4) <> 0 then
                out_ := out_ || uf_char.chr_(12288);
                done := true;
            end if;
        elsif bitand(flags, 8) <> 0 and c >= 65377 and c <= 65437 then   -- ｡〜ﾝ
            if i <= n then
                m := uf_char.cp(substr(input, i, 1));
                if m = 65438 or m = 65439 then
                    comb := uf_text.combine_kana(c, m);
                    if comb <> 0 then
                        out_ := out_ || uf_char.chr_(comb);
                        i := i + 1;
                        done := true;
                    end if;
                end if;
            end if;
            if not done then
                out_ := out_ || substr(uf_text.full_of_half, c - 65376, 1);
                done := true;
            end if;
        elsif bitand(flags, 8) <> 0 and c = 65438 then
            out_ := out_ || uf_char.chr_(12443);   -- ゛
            done := true;
        elsif bitand(flags, 8) <> 0 and c = 65439 then
            out_ := out_ || uf_char.chr_(12444);   -- ゜
            done := true;
        end if;
        if not done then
            out_ := out_ || ch;
        end if;
    end loop;
    return out_;
end;
/

-- ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
create or replace function text_kana_hiragana_to_katakana(input in varchar2) return varchar2 is
    out_ varchar2(32767);
    c    pls_integer;
begin
    if input is null then return null; end if;
    for i in 1 .. length(input) loop
        c := uf_char.cp(substr(input, i, 1));
        if (c >= 12353 and c <= 12438) or c = 12445 or c = 12446 then
            out_ := out_ || uf_char.chr_(c + 96);
        else
            out_ := out_ || substr(input, i, 1);
        end if;
    end loop;
    return out_;
end;
/

-- カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
create or replace function text_kana_katakana_to_hiragana(input in varchar2) return varchar2 is
    out_ varchar2(32767);
    c    pls_integer;
begin
    if input is null then return null; end if;
    for i in 1 .. length(input) loop
        c := uf_char.cp(substr(input, i, 1));
        if (c >= 12449 and c <= 12534) or c = 12541 or c = 12542 then
            out_ := out_ || uf_char.chr_(c - 96);
        else
            out_ := out_ || substr(input, i, 1);
        end if;
    end loop;
    return out_;
end;
/

-- ---- 全銀カナ -----------------------------------------------------------------------

-- 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナにする。ext は 1 で \ / ｢ ｣ も通す。
-- 全角英数・ひらがな・全角カナ → 半角、英小文字 → 大文字、小さい字 → 大きい字、長音・ハイフン類 → -、中黒 → .。
-- 使えない文字（漢字など）は INVALID@位置
create or replace function text_zengin_to_zengin(input in varchar2, ext in number default 0) return varchar2 is
begin
    if input is null then return null; end if;
    return uf_text.zengin_convert(input, nvl(ext, 0) <> 0, 0);
end;
/

-- 全銀カナにして、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列（RAW）で返す
create or replace function text_zengin_to_zengin_bytes(input in varchar2, ext in number default 0) return raw is
    z   varchar2(32767);
    hex varchar2(32767);
    c   pls_integer;
begin
    if input is null then return null; end if;
    z := uf_text.zengin_convert(input, nvl(ext, 0) <> 0, 0);
    for i in 1 .. nvl(length(z), 0) loop
        c := uf_char.cp(substr(z, i, 1));
        hex := hex || to_char(case when c < 128 then c else c - 65377 + 161 end, 'FM0X');
    end loop;
    return hextoraw(hex);
end;
/

-- 口座名義の略語（法人・営業所・事業）を、漢字の名称から探す。無ければ null
create or replace function text_zengin_abbreviation(name in varchar2) return varchar2 is
    k varchar2(200);
begin
    if name is null then return null; end if;
    select kana into k from zengin_abbreviation a where a.name = text_zengin_abbreviation.name;
    return k;
exception
    when no_data_found then
        return null;
end;
/

-- 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
--   株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
--   ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
-- 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
-- 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら INVALID@位置。漢字の名称が残っていても INVALID@位置。
create or replace function text_zengin_account_name(input in varchar2, ext in number default 0) return varchar2 is
    e      boolean := nvl(ext, 0) <> 0;
    start_ pls_integer := 0;
    end_   pls_integer;
    out_   varchar2(32767);
    used   varchar2(10);
    buf    pls_integer;
    after_ boolean := false;
    i      pls_integer;
    h_cat  char(1);
    h_name varchar2(200);
    h_kana varchar2(200);
    len    pls_integer;
    found_ boolean;
begin
    if input is null then return null; end if;
    end_ := length(input);
    while start_ < end_ and substr(input, start_ + 1, 1) in (' ', '　') loop
        start_ := start_ + 1;
    end loop;
    while end_ > start_ and substr(input, end_, 1) in (' ', '　') loop
        end_ := end_ - 1;
    end loop;
    buf := start_;
    i := start_;
    while i < end_ loop
        found_ := true;
        begin
            select category, name, kana into h_cat, h_name, h_kana
              from (select a.category, a.name, a.kana
                      from zengin_abbreviation a
                     where i + length(a.name) <= end_
                       and substr(input, i + 1, length(a.name)) = a.name
                     order by length(a.name) desc, a.ord)
             where rownum = 1;
        exception
            when no_data_found then
                found_ := false;
        end;
        if not found_ then
            i := i + 1;
        else
            if instr(used, h_cat) > 0 then
                uf_err.err_invalid_at('HK-TEXT-0002', i, '同じ種類の略語が 2 回あります: 位置 ' || i || ' 「' || h_name || '」');
            end if;
            used := used || h_cat;
            out_ := out_ || uf_text.zengin_append(input, buf, i, after_, true, e);
            len := length(h_name);
            if h_cat = 'B' then
                out_ := out_ || h_kana;
            elsif i = start_ then
                out_ := out_ || h_kana || ')';
            elsif i + len = end_ then
                out_ := out_ || '(' || h_kana;
            else
                out_ := out_ || '(' || h_kana || ')';
            end if;
            i := i + len;
            buf := i;
            after_ := true;
        end if;
    end loop;
    out_ := out_ || uf_text.zengin_append(input, buf, end_, after_, false, e);
    return out_;
end;
/

-- ---- CP932 --------------------------------------------------------------------------

-- CP932（Windows の Shift_JIS）で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。
-- 〜（U+301C）や −（U+2212）のように、保存して読み戻すと別の文字に化けるものも「表せない」。
-- 空文字（Oracle では NULL と同じ）は「空の文字列」とみなして -1 を返す。
create or replace function text_cp932_find_non_cp932(input in varchar2) return number is
begin
    if input is null then return -1; end if;
    return uf_text.find_non_cp932(input);
end;
/

-- 全部 CP932 で表せるなら 1、そうでなければ 0（空文字・NULL は 1）
create or replace function text_cp932_is_cp932(input in varchar2) return number is
begin
    if input is null then return 1; end if;
    return case when uf_text.find_non_cp932(input) < 0 then 1 else 0 end;
end;
/

-- 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
create or replace function text_cp932_to_cp932_safe(input in varchar2) return varchar2 is
begin
    if input is null then return null; end if;
    return translate(input, '〜−‖¢£¬—', '～－∥￠￡￢―');
end;
/

-- ==== 40_number.sql ====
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

-- ==== 50_money.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 金額モジュール（消費税・端数処理・漢数字）
-- 手本は Java 版 com.mileagetechno.hikarikit.money。すべて整数（NUMBER）で計算し、浮動小数点は使わない。
-- 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外・不正な引数は INVALID。
-- 端数処理 mode: 0=切り捨て（0 に近いほう） 1=四捨五入（0.5 は 0 から遠いほう） 2=切り上げ（0 から遠いほう） 3=銀行型（0.5 は偶数へ）

create or replace package uf_money as
    function round_(p_num number, p_den number, p_mode number) return number;
    procedure check_amount(p_a number);
    procedure check_rate(p_rate number);
    procedure check_mode(p_mode number);
    function tax_of_net(p_net number, p_rate number, p_mode number) return number;
    function tax_in_gross(p_gross number, p_rate number, p_mode number) return number;
    function kanji_build(p_n number, p_daiji boolean) return varchar2;
end uf_money;
/
create or replace package body uf_money as

    -- numerator / denominator を端数処理して整数にする（denominator は正）。64 ビット整数の範囲を超えたら INVALID
    function round_(p_num number, p_den number, p_mode number) return number is
        a  number;
        q  number;
        r  number;
        up boolean;
        v  number;
    begin
        if p_mode is null or p_mode < 0 or p_mode > 3 or p_mode <> trunc(p_mode) then
            uf_err.err_invalid('HK-COM-0001', '端数処理の番号が不正です: ' || nvl(to_char(p_mode), '(null)'));
        end if;
        if p_den <= 0 or p_den <> trunc(p_den) or p_den > 9223372036854775807 then
            uf_err.err_invalid('HK-MONEY-0003', '割る数は正にしてください: ' || p_den);
        end if;
        if p_num <> trunc(p_num) or p_num <= -9223372036854775808 or p_num > 9223372036854775807 then
            uf_err.err_invalid('HK-COM-0005', '範囲外です');
        end if;
        a := abs(p_num);
        q := trunc(a / p_den);
        r := mod(a, p_den);
        if p_mode = 0 then
            up := false;
        elsif p_mode = 2 then
            up := r > 0;
        elsif p_mode = 1 then
            up := r >= p_den - r;
        else
            up := r > p_den - r or (r = p_den - r and mod(q, 2) = 1);
        end if;
        v := case when up then q + 1 else q end;
        return case when p_num < 0 then -v else v end;
    end;

    procedure check_amount(p_a number) is
    begin
        if p_a <> trunc(p_a) or p_a <= -1000000000000000 or p_a >= 1000000000000000 then
            uf_err.err_invalid('HK-MONEY-0001', '金額が範囲外です（絶対値 1,000 兆円未満）: ' || p_a);
        end if;
    end;

    procedure check_rate(p_rate number) is
    begin
        if p_rate < 0 or p_rate > 100 or p_rate <> trunc(p_rate) then
            uf_err.err_invalid('HK-MONEY-0002', '税率が範囲外です（0〜100）: ' || p_rate);
        end if;
    end;

    -- 端数処理の番号の検査。手本と同じく、金額・税率の検査より先（番号が分かれる。止まる入力は変わらない: round_ が同じ検査をする）
    procedure check_mode(p_mode number) is
    begin
        if p_mode is null or p_mode < 0 or p_mode > 3 or p_mode <> trunc(p_mode) then
            uf_err.err_invalid('HK-COM-0001', '端数処理の番号が不正です: ' || nvl(to_char(p_mode), '(null)'));
        end if;
    end;

    function tax_of_net(p_net number, p_rate number, p_mode number) return number is
    begin
        check_mode(p_mode);
        check_amount(p_net);
        check_rate(p_rate);
        return round_(p_net * p_rate, 100, p_mode);
    end;

    function tax_in_gross(p_gross number, p_rate number, p_mode number) return number is
    begin
        check_mode(p_mode);
        check_amount(p_gross);
        check_rate(p_rate);
        return round_(p_gross * p_rate, 100 + p_rate, p_mode);
    end;

    -- 数を漢数字・大字で書く内部（0 以上 1 京未満）
    function kanji_build(p_n number, p_daiji boolean) return varchar2 is
        out_    varchar2(200);
        units   constant varchar2(40) := '千百十';
        gunits  constant varchar2(40) := '万億兆';
        digits_ constant varchar2(100) := '〇一二三四五六七八九';
        g       number;
        d       number;
        dg      varchar2(4);
        pw      number;
        vl      number;
    begin
        if p_n < 0 or p_n >= 10000000000000000 or p_n <> trunc(p_n) then
            uf_err.err_invalid('HK-MONEY-0004', '範囲外です（0 以上 1 京未満）: ' || p_n);
        end if;
        if p_n = 0 then
            return '零';
        end if;
        for gi in reverse 1 .. 4 loop
            pw := power(10000, gi - 1);
            g := mod(trunc(p_n / pw), 10000);
            if g <> 0 then
                for k in 1 .. 4 loop
                    vl := case k when 1 then 1000 when 2 then 100 when 3 then 10 else 1 end;
                    d := mod(trunc(g / vl), 10);
                    if d <> 0 then
                        if not (d = 1 and k < 4 and not p_daiji) then
                            dg := substr(digits_, d + 1, 1);
                            if p_daiji then
                                dg := case d when 1 then '壱' when 2 then '弐' when 3 then '参' else dg end;
                            end if;
                            out_ := out_ || dg;
                        end if;
                        if k < 4 then
                            out_ := out_ || case when p_daiji and k = 3 then '拾' else substr(units, k, 1) end;
                        end if;
                    end if;
                end loop;
                if gi > 1 then
                    out_ := out_ || substr(gunits, gi - 1, 1);
                end if;
            end if;
        end loop;
        return out_;
    end;

end uf_money;
/

-- numerator / denominator を端数処理して整数にする（denominator は正）
create or replace function money_tax_round(numerator in number, denominator in number, p_mode in number) return number is
begin
    if numerator is null or denominator is null then return null; end if;
    return uf_money.round_(numerator, denominator, p_mode);
end;
/

-- 税抜金額の消費税（外税）。税込は net ＋ 戻り値
create or replace function money_tax_tax_of_net(net in number, rate in number, p_mode in number default 0) return number is
begin
    if net is null or rate is null or p_mode is null then return null; end if;
    return uf_money.tax_of_net(net, rate, p_mode);
end;
/

-- 税抜 → 税込
create or replace function money_tax_gross_of_net(net in number, rate in number, p_mode in number default 0) return number is
begin
    if net is null or rate is null or p_mode is null then return null; end if;
    return net + uf_money.tax_of_net(net, rate, p_mode);
end;
/

-- 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
create or replace function money_tax_tax_in_gross(gross in number, rate in number, p_mode in number default 0) return number is
begin
    if gross is null or rate is null or p_mode is null then return null; end if;
    return uf_money.tax_in_gross(gross, rate, p_mode);
end;
/

-- 税込 → 税抜
create or replace function money_tax_net_of_gross(gross in number, rate in number, p_mode in number default 0) return number is
begin
    if gross is null or rate is null or p_mode is null then return null; end if;
    return gross - uf_money.tax_in_gross(gross, rate, p_mode);
end;
/

-- インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
-- lines: 明細（税率 %・金額）の配列。inclusive が 1 なら明細の金額は税込、0 なら税抜。
-- 戻り値は税率の大きい順の合計（10% → 8% → …）。パイプライン表関数なので table() で使う。
--   select * from table(money_tax_invoice(money_line_list(money_line(10, 1000), money_line(8, 500)), 0, 0));
create or replace function money_tax_invoice(lines in money_line_list, inclusive in number default 0, p_mode in number default 0)
return money_invoice_list pipelined is
    type sums_t is table of number index by pls_integer;
    sums sums_t;
    tx   number;
    tot  number;
    r    pls_integer;
begin
    if lines is not null then
        if lines.count > 0 then
            uf_money.check_mode(p_mode);   -- 手本と同じく、明細の検査より先（明細が空なら、今までどおり検査しない）
        end if;
        for i in 1 .. lines.count loop
            uf_money.check_amount(lines(i).amount);
            uf_money.check_rate(lines(i).rate);
            r := lines(i).rate;
            if sums.exists(r) then
                sums(r) := sums(r) + lines(i).amount;
            else
                sums(r) := lines(i).amount;
            end if;
        end loop;
        r := sums.last;
        while r is not null loop
            tot := sums(r);
            if nvl(inclusive, 0) <> 0 then
                tx := uf_money.tax_in_gross(tot, r, p_mode);
                pipe row (money_invoice_row(r, tot - tx, tx, tot));
            else
                tx := uf_money.tax_of_net(tot, r, p_mode);
                pipe row (money_invoice_row(r, tot, tx, tot + tx));
            end if;
            r := sums.prior(r);
        end loop;
    end if;
    return;
end;
/

-- 漢数字（12345 → 一万二千三百四十五）。0 は「零」。0 以上 1 京未満
create or replace function money_kanji_numbers_to_kanji(n in number) return varchar2 is
begin
    if n is null then return null; end if;
    return uf_money.kanji_build(n, false);
end;
/

-- 大字（12345 → 壱万弐千参百四拾五）。0 は「零」。0 以上 1 京未満
create or replace function money_kanji_numbers_to_daiji(n in number) return varchar2 is
begin
    if n is null then return null; end if;
    return uf_money.kanji_build(n, true);
end;
/

-- 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上 1 京未満）
create or replace function money_kanji_numbers_receipt_amount(n in number) return varchar2 is
begin
    if n is null then return null; end if;
    if n <= 0 or n >= 10000000000000000 then
        uf_err.err_invalid('HK-MONEY-0005', '金額が範囲外です（1 以上 1 京未満）: ' || n);
    end if;
    return '金' || uf_money.kanji_build(n, true) || '円也';
end;
/

-- 3 桁区切り（-1234567 → -1,234,567）
create or replace function money_kanji_numbers_with_commas(n in number) return varchar2 is
    s   varchar2(60);
    out_ varchar2(80);
    len pls_integer;
begin
    if n is null then return null; end if;
    if n <> trunc(n) or n <= -9223372036854775808 or n > 9223372036854775807 then
        uf_err.err_invalid('HK-COM-0005', '範囲外です');
    end if;
    s := to_char(abs(n), 'FM99999999999999999999');
    len := length(s);
    for i in 1 .. len loop
        out_ := out_ || substr(s, i, 1);
        if i < len and mod(len - i, 3) = 0 then
            out_ := out_ || ',';
        end if;
    end loop;
    return case when n < 0 then '-' else '' end || out_;
end;
/

-- ==== 70_nayose.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 名寄せモジュール（ゆれをそろえる正規化）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose.Nayose。手順は docs/nayose.md。
-- 表（幅・互換 2,100・旧字体 378・法人格 43・カナ 49）は nayose_* 表（12_nayose_tables.sql が作り、92_nayose_data.sql が入れる）。
-- Oracle の COMPOSE・NORMALIZE・UNISTR の正規化などは使わない（全言語で同じ結果にするため）。
-- 文字は Unicode の符号位置（AL32UTF8 の VARCHAR2 では SUBSTR・LENGTH が文字単位なので 𠮷 も 1 文字）の配列にして処理する。
-- 表はセッションの最初の呼び出しでパッケージの配列に読み込む（その後は表を引かない）。
--
-- flags: 1=WIDTH 2=COMPAT 4=KANJI 8=SPACE 16=CASE 32=HYPHEN 64=SYMBOL 128=KANA_LOOSE（STANDARD=63 LOOSE=255）
-- corp_mode: 0=そのまま 1=取り除く 2=統一表記。
-- Oracle は空文字を NULL として扱う: 入力が NULL（空）なら結果は NULL（company_parts は 種類 0・位置 0・本体 NULL の 1 行）。
--   ただし flags・corp_mode の範囲の検査は先に行う（空文字でも範囲外なら INVALID）。flags・corp_mode が NULL なら NULL。

set define off
set sqlblanklines on

create or replace package uf_nayose as
    type t_cps is table of pls_integer index by pls_integer;
    procedure check_flags(p_flags number);
    function normalize(p_s varchar2, p_flags number) return varchar2;
    function standard_kanji(p_s varchar2) return varchar2;
    function trim_sp(p_s varchar2) return varchar2;
    procedure company_parts(p_s varchar2, p_type out pls_integer, p_pos out pls_integer, p_body out varchar2);
    function company(p_s varchar2, p_flags number, p_mode number) return varchar2;
    function person(p_s varchar2, p_flags number) return varchar2;
    function kana(p_s varchar2, p_flags number) return varchar2;
    function address(p_s varchar2, p_flags number) return varchar2;
end uf_nayose;
/
create or replace package body uf_nayose as
    type t_map is table of t_cps index by pls_integer;
    type t_strs is table of varchar2(400 char) index by pls_integer;
    type t_chr is table of varchar2(4) index by pls_integer;

    -- 表から読んだもの（セッションに 1 回）
    g_compat  t_map;     -- COMPAT: 符号位置 → 置き換え後の符号位置の並び（空のこともある）
    g_width   t_map;     -- WIDTH: wide・narrow
    g_compose t_cps;     -- 半角の濁点・半濁点との合成: 基本の字*2（+1 は半濁点）→ 合成後の 1 文字
    g_kanji   t_cps;
    g_first   t_cps;
    g_small   t_cps;
    g_voice   t_cps;
    g_sp      t_cps;     -- 取り除く空白（キーの集合）
    g_sym     t_cps;     -- SYMBOL で取り除く区切り記号
    g_hy      t_cps;     -- ハイフン・長音・ダッシュの類
    g_knum    t_cps;     -- 漢数字 〇一二三四五六七八九十百千 → 0〜9・10・100・1000（十百千は -10 -100 -1000 でなく別に判定）
    g_formal  t_strs;    -- 法人格の正式名
    g_v_norm  t_strs;    -- 法人格の検出用の形
    g_v_len   t_cps;
    g_v_id    t_cps;
    g_v_pos   t_chr;
    g_chr     t_chr;     -- 符号位置 → 文字（キャッシュ）

    -- 住所で使う文字
    c_cho    pls_integer := uf_char.cp('丁');
    c_me     pls_integer := uf_char.cp('目');
    c_ban    pls_integer := uf_char.cp('番');
    c_chi    pls_integer := uf_char.cp('地');
    c_go     pls_integer := uf_char.cp('号');
    c_kai    pls_integer := uf_char.cp('階');
    c_shitsu pls_integer := uf_char.cp('室');
    c_no1    pls_integer := uf_char.cp('の');
    c_no2    pls_integer := uf_char.cp('ノ');
    c_no3    pls_integer := uf_char.cp('之');
    c_ke     pls_integer := uf_char.cp('ケ');
    c_ke_s   pls_integer := uf_char.cp('ヶ');
    c_ke_h   pls_integer := uf_char.cp('ゖ');
    c_ga     pls_integer := uf_char.cp('が');
    c_ju     pls_integer := uf_char.cp('十');
    c_hyaku  pls_integer := uf_char.cp('百');
    c_sen    pls_integer := uf_char.cp('千');

    function to_cps(p_s varchar2) return t_cps is
        a t_cps;
    begin
        if p_s is not null then
            for i in 1 .. length(p_s) loop
                a(i) := uf_char.cp(substr(p_s, i, 1));
            end loop;
        end if;
        return a;
    end;

    function to_str(a t_cps) return varchar2 is
        r varchar2(32767);
        c pls_integer;
    begin
        for i in 1 .. a.count loop
            c := a(i);
            if not g_chr.exists(c) then
                g_chr(c) := uf_char.chr_(c);
            end if;
            r := r || g_chr(c);
        end loop;
        return r;
    end;

    procedure add_set(p_set in out nocopy t_cps, p_chars varchar2) is
    begin
        for i in 1 .. nvl(length(p_chars), 0) loop
            p_set(uf_char.cp(substr(p_chars, i, 1))) := 1;
        end loop;
    end;

    procedure load_tables is
        tmp   t_cps;
        empty t_cps;
        n     pls_integer := 0;
        s     varchar2(100 char);
    begin
        for r in (select cp, cls, to_text from nayose_compat) loop
            tmp := empty;
            if r.to_text is not null then
                tmp := to_cps(r.to_text);
            end if;
            if r.cls in ('wide', 'narrow') then
                g_width(r.cp) := tmp;
            elsif r.cls = 'compose' then
                g_compose(tmp(1) * 2 + case when tmp(2) = 12442 then 1 else 0 end) := r.cp;
            else
                g_compat(r.cp) := tmp;
            end if;
        end loop;
        for r in (select old_cp, new_cp from nayose_kanji) loop
            g_kanji(r.old_cp) := r.new_cp;
        end loop;
        for r in (select step, from_cp, to_cp from nayose_kana) loop
            if r.step = 'first' then
                g_first(r.from_cp) := r.to_cp;
            elsif r.step = 'small' then
                g_small(r.from_cp) := r.to_cp;
            else
                g_voice(r.from_cp) := r.to_cp;
            end if;
        end loop;
        for r in (select id, formal from nayose_corp) loop
            g_formal(r.id) := r.formal;
        end loop;
        for r in (select norm, id, pos from nayose_corp_variant order by ord) loop
            n := n + 1;
            g_v_norm(n) := r.norm;
            g_v_len(n) := length(r.norm);
            g_v_id(n) := r.id;
            g_v_pos(n) := r.pos;
        end loop;
        -- 取り除く空白（U+0009〜000D・0020・00A0・1680・2000〜200A・2028・2029・202F・205F・3000）
        for c in 9 .. 13 loop g_sp(c) := 1; end loop;
        for c in 8192 .. 8202 loop g_sp(c) := 1; end loop;
        g_sp(32) := 1; g_sp(160) := 1; g_sp(5760) := 1; g_sp(8232) := 1; g_sp(8233) := 1;
        g_sp(8239) := 1; g_sp(8287) := 1; g_sp(12288) := 1;
        add_set(g_sym, '・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》');
        add_set(g_hy, '-‐‑‒–—―−－ーｰ─━﹘﹣');
        s := '〇一二三四五六七八九';
        for i in 1 .. 10 loop
            g_knum(uf_char.cp(substr(s, i, 1))) := i - 1;
        end loop;
        g_knum(c_ju) := -1;
        g_knum(c_hyaku) := -1;
        g_knum(c_sen) := -1;
    end;

    function is_kana(c pls_integer) return boolean is
    begin
        return (c between 12353 and 12438) or (c between 12445 and 12447) or (c between 12449 and 12538)
            or (c between 12540 and 12543) or (c between 12784 and 12799) or (c between 65382 and 65439);
    end;

    function is_kanji(c pls_integer) return boolean is
    begin
        return (c between 13312 and 19903) or (c between 19968 and 40959) or (c between 63744 and 64255)
            or (c between 131072 and 195103) or c = 12293;
    end;

    procedure check_flags(p_flags number) is
    begin
        if p_flags is not null and (p_flags < 0 or p_flags > 255) then
            uf_err.err_invalid('HK-NAYOSE-0001', 'flags は 0〜255');
        end if;
    end;

    -- ---- 段階ごとの変換 ----------------------------------------------------------------

    -- COMPAT: 1 文字を 0 文字以上に
    function st_compat(a t_cps) return t_cps is
        o t_cps;
        k pls_integer := 0;
        c pls_integer;
    begin
        for i in 1 .. a.count loop
            c := a(i);
            if g_compat.exists(c) then
                for j in 1 .. g_compat(c).count loop
                    k := k + 1;
                    o(k) := g_compat(c)(j);
                end loop;
            else
                k := k + 1;
                o(k) := c;
            end if;
        end loop;
        return o;
    end;

    -- WIDTH: 全角の英数字・記号 → 半角、半角カナ・記号 → 全角。ﾞ ﾟ は直前の字と合成できれば 1 文字
    function st_width(a t_cps) return t_cps is
        o   t_cps;
        k   pls_integer := 0;
        c   pls_integer;
        key pls_integer;
    begin
        for i in 1 .. a.count loop
            c := a(i);
            if g_width.exists(c) then
                if (c = 65438 or c = 65439) and k > 0 then
                    key := o(k) * 2 + case when c = 65439 then 1 else 0 end;
                    if g_compose.exists(key) then
                        o(k) := g_compose(key);
                        continue;
                    end if;
                end if;
                for j in 1 .. g_width(c).count loop
                    k := k + 1;
                    o(k) := g_width(c)(j);
                end loop;
            else
                k := k + 1;
                o(k) := c;
            end if;
        end loop;
        return o;
    end;

    -- KANJI: 旧字体・異体字 → 標準の字（1 回だけ）
    function st_kanji(a t_cps) return t_cps is
        o t_cps;
    begin
        for i in 1 .. a.count loop
            if g_kanji.exists(a(i)) then
                o(i) := g_kanji(a(i));
            else
                o(i) := a(i);
            end if;
        end loop;
        return o;
    end;

    -- HYPHEN: ハイフン類を 1 文字ごとに、直前（変換後）の字がかななら ー、そうでなければ -
    function st_hyphen(a t_cps) return t_cps is
        o    t_cps;
        c    pls_integer;
        last pls_integer := 0;
    begin
        for i in 1 .. a.count loop
            c := a(i);
            if g_hy.exists(c) then
                if last > 0 and is_kana(last) then
                    c := 12540;
                else
                    c := 45;
                end if;
            end if;
            last := c;
            o(i) := c;
        end loop;
        return o;
    end;

    -- KANA_LOOSE: first → small → voice の順に置き換え、長音と単独の濁点・半濁点を取り除く（ひらがなはひらがなのまま）
    function st_loose(a t_cps) return t_cps is
        o    t_cps;
        k    pls_integer := 0;
        c0   pls_integer;
        c    pls_integer;
        hira boolean;
    begin
        for i in 1 .. a.count loop
            c0 := a(i);
            if c0 = 12540 or c0 between 12441 and 12444 then
                continue;
            end if;
            hira := c0 between 12353 and 12438 or c0 in (12445, 12446);
            c := case when hira then c0 + 96 else c0 end;
            if g_first.exists(c) then c := g_first(c); end if;
            if g_small.exists(c) then c := g_small(c); end if;
            if g_voice.exists(c) then c := g_voice(c); end if;
            if hira then c := c - 96; end if;
            k := k + 1;
            o(k) := c;
        end loop;
        return o;
    end;

    -- 取り除く（空白・記号）／英字を大文字に
    function st_remove(a t_cps, p_set t_cps) return t_cps is
        o t_cps;
        k pls_integer := 0;
    begin
        for i in 1 .. a.count loop
            if not p_set.exists(a(i)) then
                k := k + 1;
                o(k) := a(i);
            end if;
        end loop;
        return o;
    end;

    function st_case(a t_cps) return t_cps is
        o t_cps;
        c pls_integer;
    begin
        for i in 1 .. a.count loop
            c := a(i);
            if (c between 97 and 122) or (c between 65345 and 65370) then
                c := c - 32;
            end if;
            o(i) := c;
        end loop;
        return o;
    end;

    -- 全部の段階。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE
    function norm_cps(p_a t_cps, p_flags pls_integer) return t_cps is
        a t_cps := p_a;
    begin
        if bitand(p_flags, 2) <> 0 then a := st_compat(a); end if;
        if bitand(p_flags, 1) <> 0 then a := st_width(a); end if;
        if bitand(p_flags, 4) <> 0 then a := st_kanji(a); end if;
        if bitand(p_flags, 32) <> 0 then a := st_hyphen(a); end if;
        if bitand(p_flags, 128) <> 0 then a := st_loose(a); end if;
        if bitand(p_flags, 64) <> 0 then a := st_remove(a, g_sym); end if;
        if bitand(p_flags, 8) <> 0 then a := st_remove(a, g_sp); end if;
        if bitand(p_flags, 16) <> 0 then a := st_case(a); end if;
        return a;
    end;

    -- ---- 公開（パッケージの外の関数から呼ぶ） ------------------------------------------------

    function normalize(p_s varchar2, p_flags number) return varchar2 is
    begin
        if p_s is null then
            return null;
        end if;
        return to_str(norm_cps(to_cps(p_s), p_flags));
    end;

    function standard_kanji(p_s varchar2) return varchar2 is
    begin
        if p_s is null then
            return null;
        end if;
        return to_str(st_kanji(to_cps(p_s)));
    end;

    -- g_sp の空白を前後から取り除く
    function trim_sp(p_s varchar2) return varchar2 is
        a t_cps;
        f pls_integer := 1;
        l pls_integer;
    begin
        if p_s is null then
            return null;
        end if;
        a := to_cps(p_s);
        l := a.count;
        while f <= l and g_sp.exists(a(f)) loop
            f := f + 1;
        end loop;
        while l >= f and g_sp.exists(a(l)) loop
            l := l - 1;
        end loop;
        return substr(p_s, f, l - f + 1);
    end;

    procedure company_parts(p_s varchar2, p_type out pls_integer, p_pos out pls_integer, p_body out varchar2) is
        d        varchar2(32767);
        dl       pls_integer;
        best_len pls_integer := 0;
        best_id  pls_integer := 0;
    begin
        d := trim_sp(normalize(p_s, 7));
        dl := nvl(length(d), 0);
        -- 前から先に調べ、前に付いている形のうち最も長いもの（同じ長さなら番号の小さい種類）
        for i in 1 .. g_v_norm.count loop
            if g_v_pos(i) in ('A', 'F') and g_v_len(i) <= dl and substr(d, 1, g_v_len(i)) = g_v_norm(i)
               and (g_v_len(i) > best_len or (g_v_len(i) = best_len and g_v_id(i) < best_id)) then
                best_len := g_v_len(i);
                best_id := g_v_id(i);
            end if;
        end loop;
        if best_id > 0 then
            p_type := best_id;
            p_pos := 1;
            p_body := trim_sp(substr(d, best_len + 1));
            return;
        end if;
        for i in 1 .. g_v_norm.count loop
            if g_v_pos(i) in ('A', 'B') and g_v_len(i) <= dl and substr(d, dl - g_v_len(i) + 1) = g_v_norm(i)
               and (g_v_len(i) > best_len or (g_v_len(i) = best_len and g_v_id(i) < best_id)) then
                best_len := g_v_len(i);
                best_id := g_v_id(i);
            end if;
        end loop;
        if best_id > 0 then
            p_type := best_id;
            p_pos := 2;
            p_body := trim_sp(substr(d, 1, dl - best_len));
            return;
        end if;
        p_type := 0;
        p_pos := 0;
        p_body := d;
    end;

    function company(p_s varchar2, p_flags number, p_mode number) return varchar2 is
        t    pls_integer;
        p    pls_integer;
        body varchar2(32767);
    begin
        check_flags(p_flags);
        if p_mode is not null and (p_mode < 0 or p_mode > 2) then
            uf_err.err_invalid('HK-COM-0001', 'corp_mode は 0〜2');
        end if;
        if p_s is null or p_flags is null or p_mode is null then
            return null;
        end if;
        if p_mode = 0 then
            return normalize(p_s, p_flags);
        end if;
        company_parts(p_s, t, p, body);
        if p_mode = 2 and t <> 0 then
            if p = 1 then
                body := g_formal(t) || body;
            else
                body := body || g_formal(t);
            end if;
        end if;
        return normalize(body, p_flags);
    end;

    function person(p_s varchar2, p_flags number) return varchar2 is
    begin
        check_flags(p_flags);
        if p_s is null or p_flags is null then
            return null;
        end if;
        return normalize(trim_sp(p_s), p_flags);
    end;

    -- 読みのカナ: ひらがな（U+3041〜3096・309D・309E）に 0x60 を足してカタカナにし、WIDTH を必ず付ける
    function kana(p_s varchar2, p_flags number) return varchar2 is
        a t_cps;
        c pls_integer;
    begin
        check_flags(p_flags);
        if p_s is null or p_flags is null then
            return null;
        end if;
        a := to_cps(p_s);
        for i in 1 .. a.count loop
            c := a(i);
            if (c between 12353 and 12438) or c in (12445, 12446) then
                a(i) := c + 96;
            end if;
        end loop;
        return to_str(norm_cps(a, p_flags + 1 - bitand(p_flags, 1)));
    end;

    -- ---- 住所 ----------------------------------------------------------------------------

    function eq(t t_cps, n pls_integer, i pls_integer, c pls_integer) return boolean is
    begin
        return i >= 1 and i <= n and t(i) = c;
    end;

    function is_digit(c pls_integer) return boolean is
    begin
        return c between 48 and 57;
    end;

    -- 漢数字の並び（t の from〜to-1）→ 数の文字列。位取り（十百千）が無ければ 1 字ずつ。決められなければ NULL
    function kanji_number(t t_cps, from_i pls_integer, to_i pls_integer) return varchar2 is
        pos   boolean := false;
        res   varchar2(100);
        total pls_integer := 0;
        cur   pls_integer := -1;
        last  pls_integer := 10000;
        c     pls_integer;
        u     pls_integer;
    begin
        for i in from_i .. to_i - 1 loop
            if t(i) in (c_ju, c_hyaku, c_sen) then pos := true; end if;
        end loop;
        if not pos then
            for i in from_i .. to_i - 1 loop
                res := res || g_knum(t(i));
            end loop;
            return res;
        end if;
        for i in from_i .. to_i - 1 loop
            c := t(i);
            u := case c when c_ju then 10 when c_hyaku then 100 when c_sen then 1000 else 0 end;
            if u = 0 then
                if cur <> -1 then return null; end if;
                cur := g_knum(c);
            else
                if u >= last then return null; end if;
                total := total + (case when cur = -1 then 1 else cur end) * u;
                cur := -1;
                last := u;
            end if;
        end loop;
        if cur <> -1 then total := total + cur; end if;
        return to_char(total);
    end;

    function address_rules(p_s varchar2) return varchar2 is
        t       t_cps := to_cps(p_s);
        n       pls_integer := t.count;
        o       t_cps;
        k       pls_integer := 0;
        i       pls_integer;
        j       pls_integer;
        k2      pls_integer;
        ul      pls_integer;
        c       pls_integer;
        conv    varchar2(100);
        afterno boolean;
        prevk   boolean;
        nextk   boolean;
        done    boolean;

        procedure put(p_c pls_integer) is
        begin
            k := k + 1;
            o(k) := p_c;
        end;
    begin
        -- 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
        i := 1;
        while i <= n loop
            if g_knum.exists(t(i)) then
                j := i;
                while j <= n and g_knum.exists(t(j)) loop
                    j := j + 1;
                end loop;
                conv := null;
                afterno := k >= 2 and o(k) in (c_no1, c_no2, c_no3)
                    and (o(k - 1) = c_ban
                         or (k >= 3 and o(k - 2) = c_cho and o(k - 1) = c_me)
                         or (k >= 3 and o(k - 2) = c_ban and o(k - 1) = c_chi));
                if afterno then
                    conv := kanji_number(t, i, j);
                elsif (eq(t, n, j, c_cho) and eq(t, n, j + 1, c_me)) or (eq(t, n, j, c_ban) and eq(t, n, j + 1, c_chi))
                   or eq(t, n, j, c_go) or eq(t, n, j, c_kai) then
                    conv := kanji_number(t, i, j);
                elsif eq(t, n, j, c_ban) and not (j - i = 1 and t(i) = c_ju) then
                    if j + 1 <= n and (is_digit(t(j + 1)) or g_knum.exists(t(j + 1))) then
                        conv := kanji_number(t, i, j);
                    end if;
                end if;
                if conv is not null then
                    for x in 1 .. length(conv) loop
                        put(ascii(substr(conv, x, 1)));
                    end loop;
                else
                    for x in i .. j - 1 loop
                        put(t(x));
                    end loop;
                end if;
                i := j;
            else
                put(t(i));
                i := i + 1;
            end if;
        end loop;
        t := o;
        n := k;
        -- 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
        o.delete;
        k := 0;
        i := 1;
        while i <= n loop
            c := t(i);
            done := false;
            if i > 1 and is_digit(t(i - 1)) then
                ul := 0;
                if eq(t, n, i, c_cho) and eq(t, n, i + 1, c_me) then ul := 2;
                elsif eq(t, n, i, c_ban) and eq(t, n, i + 1, c_chi) then ul := 2;
                elsif eq(t, n, i, c_ban) then ul := 1;
                end if;
                if ul > 0 then
                    k2 := i + ul;
                    if k2 <= n and is_digit(t(k2)) then
                        put(45);
                        i := k2;
                        done := true;
                    elsif k2 + 1 <= n and t(k2) in (c_no1, c_no2, c_no3) and is_digit(t(k2 + 1)) then
                        put(45);
                        i := k2 + 1;
                        done := true;
                    end if;
                end if;
                if not done and c in (c_no1, c_no2, c_no3) and i + 1 <= n and is_digit(t(i + 1)) then
                    put(45);
                    i := i + 1;
                    done := true;
                end if;
                if not done and c = c_go then
                    if i = n then
                        i := i + 1;
                        done := true;
                    elsif t(i + 1) <> c_shitsu then
                        -- 直前が「-数字」か
                        k2 := k;
                        while k2 > 0 and is_digit(o(k2)) loop
                            k2 := k2 - 1;
                        end loop;
                        if k2 > 0 and o(k2) = 45 then
                            i := i + 1;
                            done := true;
                        end if;
                    end if;
                end if;
            end if;
            if not done then
                put(c);
                i := i + 1;
            end if;
        end loop;
        t := o;
        n := k;
        -- 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
        o.delete;
        k := 0;
        for x in 1 .. n loop
            c := t(x);
            prevk := x > 1 and is_kanji(t(x - 1));
            nextk := x < n and is_kanji(t(x + 1));
            if c in (c_ke_s, c_ke_h) then
                put(c_ke);
            elsif c = c_ga and prevk and nextk then
                put(c_ke);
            elsif c in (c_no1, c_no2, c_no3) and prevk and nextk then
                put(c_no2);
            else
                put(c);
            end if;
        end loop;
        return to_str(o);
    end;

    -- 住所。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、漢数字・丁目番地号・ヶ・ノ をそろえる
    function address(p_s varchar2, p_flags number) return varchar2 is
    begin
        check_flags(p_flags);
        if p_s is null or p_flags is null then
            return null;
        end if;
        return address_rules(normalize(p_s, p_flags + 35 - bitand(p_flags, 35)));
    end;
begin
    load_tables;
end uf_nayose;
/

-- ---- 公開の関数 --------------------------------------------------------------------------

-- 汎用のそろえ
create or replace function nayose_nayose_normalize_text(input in varchar2, flags in number) return varchar2 is
begin
    uf_nayose.check_flags(flags);
    if flags is null then return null; end if;
    return uf_nayose.normalize(input, flags);
end;
/

-- 旧字体・異体字を標準の字に置き換えるだけ
create or replace function nayose_nayose_standard_kanji(input in varchar2) return varchar2 is
begin
    return uf_nayose.standard_kanji(input);
end;
/

-- 法人格の種類（0=なし）・位置（0=なし 1=前 2=後）・本体（1 行）。本体は COMPAT・WIDTH・KANJI をかけ前後の空白を取り除いた形
create or replace function nayose_nayose_company_parts(input in varchar2) return nayose_parts_list pipelined is
    t pls_integer;
    p pls_integer;
    b varchar2(32767);
begin
    uf_nayose.company_parts(input, t, p, b);
    pipe row (nayose_parts_row(t, p, b));
    return;
end;
/

-- 同じものを「種類|位置|本体」の文字列で（正解表・実行役の取り決めの形）
create or replace function nayose_nayose_company_parts_text(input in varchar2) return varchar2 is
    t pls_integer;
    p pls_integer;
    b varchar2(32767);
begin
    uf_nayose.company_parts(input, t, p, b);
    return t || '|' || p || '|' || b;
end;
/

-- 会社・法人名。corp_mode 1・2 は法人格を見つけるため先に COMPAT・WIDTH・KANJI をかける
create or replace function nayose_nayose_normalize_company(input in varchar2, flags in number, corp_mode in number) return varchar2 is
begin
    return uf_nayose.company(input, flags, corp_mode);
end;
/

-- 個人の氏名。前後の空白を取り除いてから normalize_text
create or replace function nayose_nayose_normalize_person(input in varchar2, flags in number) return varchar2 is
begin
    return uf_nayose.person(input, flags);
end;
/

-- 読みのカナ。ひらがな → カタカナを行い、WIDTH を必ず付ける
create or replace function nayose_nayose_normalize_kana(input in varchar2, flags in number) return varchar2 is
begin
    return uf_nayose.kana(input, flags);
end;
/

-- 住所（漢数字・丁目番地号・ヶ・ノ・ハイフン）
create or replace function nayose_nayose_normalize_address(input in varchar2, flags in number) return varchar2 is
begin
    return uf_nayose.address(input, flags);
end;
/

-- ==== 90_data_number.sql ====
-- JP Hikari Kit SQL 版（Oracle・番号モジュール）: 埋め込みデータ（市外局番の規則）
-- tools/sql/gen_oracle.py で生成。手で編集しない。
-- 元データ: data/phone_area_rules.tsv（総務省「電気通信番号指定状況」）

delete from phone_area_rule;
begin
    insert into phone_area_rule (prefix, area_length) values ('011', 3);
    insert into phone_area_rule (prefix, area_length) values ('0123', 4);
    insert into phone_area_rule (prefix, area_length) values ('0124', 4);
    insert into phone_area_rule (prefix, area_length) values ('0125', 4);
    insert into phone_area_rule (prefix, area_length) values ('01262', 4);
    insert into phone_area_rule (prefix, area_length) values ('01263', 4);
    insert into phone_area_rule (prefix, area_length) values ('01264', 4);
    insert into phone_area_rule (prefix, area_length) values ('01265', 4);
    insert into phone_area_rule (prefix, area_length) values ('01266', 4);
    insert into phone_area_rule (prefix, area_length) values ('01267', 5);
    insert into phone_area_rule (prefix, area_length) values ('0133', 4);
    insert into phone_area_rule (prefix, area_length) values ('0134', 4);
    insert into phone_area_rule (prefix, area_length) values ('0135', 4);
    insert into phone_area_rule (prefix, area_length) values ('0136', 4);
    insert into phone_area_rule (prefix, area_length) values ('01372', 5);
    insert into phone_area_rule (prefix, area_length) values ('01374', 5);
    insert into phone_area_rule (prefix, area_length) values ('01375', 4);
    insert into phone_area_rule (prefix, area_length) values ('01376', 4);
    insert into phone_area_rule (prefix, area_length) values ('01377', 5);
    insert into phone_area_rule (prefix, area_length) values ('01378', 4);
    insert into phone_area_rule (prefix, area_length) values ('0138', 4);
    insert into phone_area_rule (prefix, area_length) values ('01392', 5);
    insert into phone_area_rule (prefix, area_length) values ('01393', 4);
    insert into phone_area_rule (prefix, area_length) values ('01394', 4);
    insert into phone_area_rule (prefix, area_length) values ('01395', 4);
    insert into phone_area_rule (prefix, area_length) values ('01396', 4);
    insert into phone_area_rule (prefix, area_length) values ('01397', 5);
    insert into phone_area_rule (prefix, area_length) values ('01398', 5);
    insert into phone_area_rule (prefix, area_length) values ('0142', 4);
    insert into phone_area_rule (prefix, area_length) values ('0143', 4);
    insert into phone_area_rule (prefix, area_length) values ('0144', 4);
    insert into phone_area_rule (prefix, area_length) values ('01452', 4);
    insert into phone_area_rule (prefix, area_length) values ('01453', 4);
    insert into phone_area_rule (prefix, area_length) values ('01454', 4);
    insert into phone_area_rule (prefix, area_length) values ('01455', 4);
    insert into phone_area_rule (prefix, area_length) values ('01456', 5);
    insert into phone_area_rule (prefix, area_length) values ('01457', 5);
    insert into phone_area_rule (prefix, area_length) values ('01462', 4);
    insert into phone_area_rule (prefix, area_length) values ('01463', 4);
    insert into phone_area_rule (prefix, area_length) values ('01464', 4);
    insert into phone_area_rule (prefix, area_length) values ('01465', 4);
    insert into phone_area_rule (prefix, area_length) values ('01466', 5);
    insert into phone_area_rule (prefix, area_length) values ('0152', 4);
    insert into phone_area_rule (prefix, area_length) values ('0153', 4);
    insert into phone_area_rule (prefix, area_length) values ('01541', 3);
    insert into phone_area_rule (prefix, area_length) values ('01542', 4);
    insert into phone_area_rule (prefix, area_length) values ('01543', 4);
    insert into phone_area_rule (prefix, area_length) values ('01544', 4);
    insert into phone_area_rule (prefix, area_length) values ('01545', 4);
    insert into phone_area_rule (prefix, area_length) values ('01546', 4);
    insert into phone_area_rule (prefix, area_length) values ('01547', 5);
    insert into phone_area_rule (prefix, area_length) values ('01548', 3);
    insert into phone_area_rule (prefix, area_length) values ('01549', 4);
    insert into phone_area_rule (prefix, area_length) values ('01551', 3);
    insert into phone_area_rule (prefix, area_length) values ('01552', 4);
    insert into phone_area_rule (prefix, area_length) values ('01553', 4);
    insert into phone_area_rule (prefix, area_length) values ('01554', 4);
    insert into phone_area_rule (prefix, area_length) values ('01555', 4);
    insert into phone_area_rule (prefix, area_length) values ('01556', 4);
    insert into phone_area_rule (prefix, area_length) values ('01557', 3);
    insert into phone_area_rule (prefix, area_length) values ('01558', 5);
    insert into phone_area_rule (prefix, area_length) values ('01559', 4);
    insert into phone_area_rule (prefix, area_length) values ('01562', 4);
    insert into phone_area_rule (prefix, area_length) values ('01563', 4);
    insert into phone_area_rule (prefix, area_length) values ('01564', 5);
    insert into phone_area_rule (prefix, area_length) values ('01566', 4);
    insert into phone_area_rule (prefix, area_length) values ('01567', 4);
    insert into phone_area_rule (prefix, area_length) values ('0157', 4);
    insert into phone_area_rule (prefix, area_length) values ('01582', 4);
    insert into phone_area_rule (prefix, area_length) values ('01583', 4);
    insert into phone_area_rule (prefix, area_length) values ('01584', 4);
    insert into phone_area_rule (prefix, area_length) values ('01585', 4);
    insert into phone_area_rule (prefix, area_length) values ('01586', 5);
    insert into phone_area_rule (prefix, area_length) values ('01587', 5);
    insert into phone_area_rule (prefix, area_length) values ('01588', 4);
    insert into phone_area_rule (prefix, area_length) values ('01589', 4);
    insert into phone_area_rule (prefix, area_length) values ('0162', 4);
    insert into phone_area_rule (prefix, area_length) values ('01632', 5);
    insert into phone_area_rule (prefix, area_length) values ('01634', 5);
    insert into phone_area_rule (prefix, area_length) values ('01635', 5);
    insert into phone_area_rule (prefix, area_length) values ('01636', 4);
    insert into phone_area_rule (prefix, area_length) values ('01637', 4);
    insert into phone_area_rule (prefix, area_length) values ('01638', 4);
    insert into phone_area_rule (prefix, area_length) values ('01639', 4);
    insert into phone_area_rule (prefix, area_length) values ('01642', 4);
    insert into phone_area_rule (prefix, area_length) values ('01643', 4);
    insert into phone_area_rule (prefix, area_length) values ('01644', 4);
    insert into phone_area_rule (prefix, area_length) values ('01645', 4);
    insert into phone_area_rule (prefix, area_length) values ('01646', 4);
    insert into phone_area_rule (prefix, area_length) values ('01647', 4);
    insert into phone_area_rule (prefix, area_length) values ('01648', 5);
    insert into phone_area_rule (prefix, area_length) values ('01652', 4);
    insert into phone_area_rule (prefix, area_length) values ('01653', 4);
    insert into phone_area_rule (prefix, area_length) values ('01654', 5);
    insert into phone_area_rule (prefix, area_length) values ('01655', 5);
    insert into phone_area_rule (prefix, area_length) values ('01656', 5);
    insert into phone_area_rule (prefix, area_length) values ('01658', 5);
    insert into phone_area_rule (prefix, area_length) values ('0166', 4);
    insert into phone_area_rule (prefix, area_length) values ('0167', 4);
    insert into phone_area_rule (prefix, area_length) values ('0172', 4);
    insert into phone_area_rule (prefix, area_length) values ('0173', 4);
    insert into phone_area_rule (prefix, area_length) values ('0174', 4);
    insert into phone_area_rule (prefix, area_length) values ('0175', 4);
    insert into phone_area_rule (prefix, area_length) values ('0176', 4);
    insert into phone_area_rule (prefix, area_length) values ('0177', 3);
    insert into phone_area_rule (prefix, area_length) values ('0178', 4);
    insert into phone_area_rule (prefix, area_length) values ('0179', 4);
    insert into phone_area_rule (prefix, area_length) values ('0182', 4);
    insert into phone_area_rule (prefix, area_length) values ('0183', 4);
    insert into phone_area_rule (prefix, area_length) values ('0184', 4);
    insert into phone_area_rule (prefix, area_length) values ('0185', 4);
    insert into phone_area_rule (prefix, area_length) values ('0186', 4);
    insert into phone_area_rule (prefix, area_length) values ('0187', 4);
    insert into phone_area_rule (prefix, area_length) values ('0188', 3);
    insert into phone_area_rule (prefix, area_length) values ('0191', 4);
    insert into phone_area_rule (prefix, area_length) values ('0192', 4);
    insert into phone_area_rule (prefix, area_length) values ('0193', 4);
    insert into phone_area_rule (prefix, area_length) values ('0194', 4);
    insert into phone_area_rule (prefix, area_length) values ('0195', 4);
    insert into phone_area_rule (prefix, area_length) values ('0196', 3);
    insert into phone_area_rule (prefix, area_length) values ('0197', 4);
    insert into phone_area_rule (prefix, area_length) values ('0198', 4);
    insert into phone_area_rule (prefix, area_length) values ('0199', 3);
    insert into phone_area_rule (prefix, area_length) values ('0220', 4);
    insert into phone_area_rule (prefix, area_length) values ('0222', 3);
    insert into phone_area_rule (prefix, area_length) values ('02230', 3);
    insert into phone_area_rule (prefix, area_length) values ('02232', 4);
    insert into phone_area_rule (prefix, area_length) values ('02233', 4);
    insert into phone_area_rule (prefix, area_length) values ('02234', 3);
    insert into phone_area_rule (prefix, area_length) values ('02235', 3);
    insert into phone_area_rule (prefix, area_length) values ('02236', 3);
    insert into phone_area_rule (prefix, area_length) values ('02237', 3);
    insert into phone_area_rule (prefix, area_length) values ('02238', 3);
    insert into phone_area_rule (prefix, area_length) values ('02239', 3);
    insert into phone_area_rule (prefix, area_length) values ('0224', 4);
    insert into phone_area_rule (prefix, area_length) values ('0225', 4);
    insert into phone_area_rule (prefix, area_length) values ('0226', 4);
    insert into phone_area_rule (prefix, area_length) values ('0227', 3);
    insert into phone_area_rule (prefix, area_length) values ('0228', 4);
    insert into phone_area_rule (prefix, area_length) values ('0229', 4);
    insert into phone_area_rule (prefix, area_length) values ('0233', 4);
    insert into phone_area_rule (prefix, area_length) values ('0234', 4);
    insert into phone_area_rule (prefix, area_length) values ('0235', 4);
    insert into phone_area_rule (prefix, area_length) values ('0236', 3);
    insert into phone_area_rule (prefix, area_length) values ('0237', 4);
    insert into phone_area_rule (prefix, area_length) values ('0238', 4);
    insert into phone_area_rule (prefix, area_length) values ('0240', 4);
    insert into phone_area_rule (prefix, area_length) values ('0241', 4);
    insert into phone_area_rule (prefix, area_length) values ('0242', 4);
    insert into phone_area_rule (prefix, area_length) values ('0243', 4);
    insert into phone_area_rule (prefix, area_length) values ('0244', 4);
    insert into phone_area_rule (prefix, area_length) values ('0245', 3);
    insert into phone_area_rule (prefix, area_length) values ('0246', 4);
    insert into phone_area_rule (prefix, area_length) values ('0247', 4);
    insert into phone_area_rule (prefix, area_length) values ('0248', 4);
    insert into phone_area_rule (prefix, area_length) values ('0249', 3);
    insert into phone_area_rule (prefix, area_length) values ('0250', 4);
    insert into phone_area_rule (prefix, area_length) values ('0252', 3);
    insert into phone_area_rule (prefix, area_length) values ('0253', 3);
    insert into phone_area_rule (prefix, area_length) values ('0254', 4);
    insert into phone_area_rule (prefix, area_length) values ('02550', 3);
    insert into phone_area_rule (prefix, area_length) values ('02551', 3);
    insert into phone_area_rule (prefix, area_length) values ('02552', 3);
    insert into phone_area_rule (prefix, area_length) values ('02553', 3);
    insert into phone_area_rule (prefix, area_length) values ('02554', 3);
    insert into phone_area_rule (prefix, area_length) values ('02555', 3);
    insert into phone_area_rule (prefix, area_length) values ('02556', 3);
    insert into phone_area_rule (prefix, area_length) values ('02557', 4);
    insert into phone_area_rule (prefix, area_length) values ('02558', 4);
    insert into phone_area_rule (prefix, area_length) values ('02559', 3);
    insert into phone_area_rule (prefix, area_length) values ('02560', 3);
    insert into phone_area_rule (prefix, area_length) values ('02562', 4);
    insert into phone_area_rule (prefix, area_length) values ('02563', 4);
    insert into phone_area_rule (prefix, area_length) values ('02564', 4);
    insert into phone_area_rule (prefix, area_length) values ('02565', 4);
    insert into phone_area_rule (prefix, area_length) values ('02566', 4);
    insert into phone_area_rule (prefix, area_length) values ('02567', 4);
    insert into phone_area_rule (prefix, area_length) values ('02568', 4);
    insert into phone_area_rule (prefix, area_length) values ('02569', 4);
    insert into phone_area_rule (prefix, area_length) values ('02570', 3);
    insert into phone_area_rule (prefix, area_length) values ('02571', 3);
    insert into phone_area_rule (prefix, area_length) values ('02572', 4);
    insert into phone_area_rule (prefix, area_length) values ('02573', 4);
    insert into phone_area_rule (prefix, area_length) values ('02574', 4);
    insert into phone_area_rule (prefix, area_length) values ('02575', 3);
    insert into phone_area_rule (prefix, area_length) values ('02576', 3);
    insert into phone_area_rule (prefix, area_length) values ('02577', 3);
    insert into phone_area_rule (prefix, area_length) values ('02578', 3);
    insert into phone_area_rule (prefix, area_length) values ('02579', 3);
    insert into phone_area_rule (prefix, area_length) values ('02580', 3);
    insert into phone_area_rule (prefix, area_length) values ('02582', 4);
    insert into phone_area_rule (prefix, area_length) values ('02583', 4);
    insert into phone_area_rule (prefix, area_length) values ('02584', 4);
    insert into phone_area_rule (prefix, area_length) values ('02585', 4);
    insert into phone_area_rule (prefix, area_length) values ('02586', 4);
    insert into phone_area_rule (prefix, area_length) values ('02587', 4);
    insert into phone_area_rule (prefix, area_length) values ('02588', 4);
    insert into phone_area_rule (prefix, area_length) values ('02589', 4);
    insert into phone_area_rule (prefix, area_length) values ('0259', 4);
    insert into phone_area_rule (prefix, area_length) values ('0260', 4);
    insert into phone_area_rule (prefix, area_length) values ('0261', 4);
    insert into phone_area_rule (prefix, area_length) values ('0262', 3);
    insert into phone_area_rule (prefix, area_length) values ('0263', 4);
    insert into phone_area_rule (prefix, area_length) values ('02640', 3);
    insert into phone_area_rule (prefix, area_length) values ('02642', 4);
    insert into phone_area_rule (prefix, area_length) values ('02643', 4);
    insert into phone_area_rule (prefix, area_length) values ('02644', 4);
    insert into phone_area_rule (prefix, area_length) values ('02645', 4);
    insert into phone_area_rule (prefix, area_length) values ('02646', 3);
    insert into phone_area_rule (prefix, area_length) values ('02647', 3);
    insert into phone_area_rule (prefix, area_length) values ('02648', 3);
    insert into phone_area_rule (prefix, area_length) values ('02649', 3);
    insert into phone_area_rule (prefix, area_length) values ('0265', 4);
    insert into phone_area_rule (prefix, area_length) values ('0266', 4);
    insert into phone_area_rule (prefix, area_length) values ('0267', 4);
    insert into phone_area_rule (prefix, area_length) values ('0268', 4);
    insert into phone_area_rule (prefix, area_length) values ('0269', 4);
    insert into phone_area_rule (prefix, area_length) values ('0270', 4);
    insert into phone_area_rule (prefix, area_length) values ('0272', 3);
    insert into phone_area_rule (prefix, area_length) values ('0273', 3);
    insert into phone_area_rule (prefix, area_length) values ('0274', 4);
    insert into phone_area_rule (prefix, area_length) values ('0276', 4);
    insert into phone_area_rule (prefix, area_length) values ('0277', 4);
    insert into phone_area_rule (prefix, area_length) values ('02780', 3);
    insert into phone_area_rule (prefix, area_length) values ('02782', 4);
    insert into phone_area_rule (prefix, area_length) values ('02783', 4);
    insert into phone_area_rule (prefix, area_length) values ('02784', 4);
    insert into phone_area_rule (prefix, area_length) values ('02785', 4);
    insert into phone_area_rule (prefix, area_length) values ('02786', 4);
    insert into phone_area_rule (prefix, area_length) values ('02787', 4);
    insert into phone_area_rule (prefix, area_length) values ('02788', 3);
    insert into phone_area_rule (prefix, area_length) values ('02789', 3);
    insert into phone_area_rule (prefix, area_length) values ('0279', 4);
    insert into phone_area_rule (prefix, area_length) values ('0280', 4);
    insert into phone_area_rule (prefix, area_length) values ('0282', 4);
    insert into phone_area_rule (prefix, area_length) values ('02830', 3);
    insert into phone_area_rule (prefix, area_length) values ('02832', 4);
    insert into phone_area_rule (prefix, area_length) values ('02833', 3);
    insert into phone_area_rule (prefix, area_length) values ('02834', 3);
    insert into phone_area_rule (prefix, area_length) values ('02835', 4);
    insert into phone_area_rule (prefix, area_length) values ('02836', 4);
    insert into phone_area_rule (prefix, area_length) values ('02837', 4);
    insert into phone_area_rule (prefix, area_length) values ('02838', 4);
    insert into phone_area_rule (prefix, area_length) values ('02839', 4);
    insert into phone_area_rule (prefix, area_length) values ('0284', 4);
    insert into phone_area_rule (prefix, area_length) values ('0285', 4);
    insert into phone_area_rule (prefix, area_length) values ('0286', 3);
    insert into phone_area_rule (prefix, area_length) values ('0287', 4);
    insert into phone_area_rule (prefix, area_length) values ('0288', 4);
    insert into phone_area_rule (prefix, area_length) values ('02890', 3);
    insert into phone_area_rule (prefix, area_length) values ('02892', 3);
    insert into phone_area_rule (prefix, area_length) values ('02893', 3);
    insert into phone_area_rule (prefix, area_length) values ('02894', 3);
    insert into phone_area_rule (prefix, area_length) values ('02895', 3);
    insert into phone_area_rule (prefix, area_length) values ('02896', 4);
    insert into phone_area_rule (prefix, area_length) values ('02897', 4);
    insert into phone_area_rule (prefix, area_length) values ('02898', 4);
    insert into phone_area_rule (prefix, area_length) values ('02899', 4);
    insert into phone_area_rule (prefix, area_length) values ('0291', 4);
    insert into phone_area_rule (prefix, area_length) values ('0292', 3);
    insert into phone_area_rule (prefix, area_length) values ('02930', 3);
    insert into phone_area_rule (prefix, area_length) values ('02932', 4);
    insert into phone_area_rule (prefix, area_length) values ('02933', 4);
    insert into phone_area_rule (prefix, area_length) values ('02934', 4);
    insert into phone_area_rule (prefix, area_length) values ('02935', 3);
    insert into phone_area_rule (prefix, area_length) values ('02936', 3);
    insert into phone_area_rule (prefix, area_length) values ('02937', 3);
    insert into phone_area_rule (prefix, area_length) values ('02938', 3);
    insert into phone_area_rule (prefix, area_length) values ('02939', 3);
    insert into phone_area_rule (prefix, area_length) values ('0294', 4);
    insert into phone_area_rule (prefix, area_length) values ('0295', 4);
    insert into phone_area_rule (prefix, area_length) values ('0296', 4);
    insert into phone_area_rule (prefix, area_length) values ('0297', 4);
    insert into phone_area_rule (prefix, area_length) values ('0298', 3);
    insert into phone_area_rule (prefix, area_length) values ('0299', 4);
    insert into phone_area_rule (prefix, area_length) values ('03', 2);
    insert into phone_area_rule (prefix, area_length) values ('0420', 2);
    insert into phone_area_rule (prefix, area_length) values ('04220', 3);
    insert into phone_area_rule (prefix, area_length) values ('04222', 4);
    insert into phone_area_rule (prefix, area_length) values ('04223', 4);
    insert into phone_area_rule (prefix, area_length) values ('04224', 4);
    insert into phone_area_rule (prefix, area_length) values ('04225', 4);
    insert into phone_area_rule (prefix, area_length) values ('04226', 4);
    insert into phone_area_rule (prefix, area_length) values ('04227', 4);
    insert into phone_area_rule (prefix, area_length) values ('04228', 4);
    insert into phone_area_rule (prefix, area_length) values ('04229', 4);
    insert into phone_area_rule (prefix, area_length) values ('0423', 3);
    insert into phone_area_rule (prefix, area_length) values ('0424', 3);
    insert into phone_area_rule (prefix, area_length) values ('0425', 3);
    insert into phone_area_rule (prefix, area_length) values ('0426', 3);
    insert into phone_area_rule (prefix, area_length) values ('0427', 3);
    insert into phone_area_rule (prefix, area_length) values ('04280', 3);
    insert into phone_area_rule (prefix, area_length) values ('04281', 3);
    insert into phone_area_rule (prefix, area_length) values ('04282', 4);
    insert into phone_area_rule (prefix, area_length) values ('04283', 4);
    insert into phone_area_rule (prefix, area_length) values ('04284', 3);
    insert into phone_area_rule (prefix, area_length) values ('04285', 3);
    insert into phone_area_rule (prefix, area_length) values ('04286', 3);
    insert into phone_area_rule (prefix, area_length) values ('04287', 4);
    insert into phone_area_rule (prefix, area_length) values ('04288', 4);
    insert into phone_area_rule (prefix, area_length) values ('04289', 4);
    insert into phone_area_rule (prefix, area_length) values ('04290', 2);
    insert into phone_area_rule (prefix, area_length) values ('04291', 3);
    insert into phone_area_rule (prefix, area_length) values ('04292', 2);
    insert into phone_area_rule (prefix, area_length) values ('04293', 2);
    insert into phone_area_rule (prefix, area_length) values ('04294', 2);
    insert into phone_area_rule (prefix, area_length) values ('04295', 2);
    insert into phone_area_rule (prefix, area_length) values ('04296', 2);
    insert into phone_area_rule (prefix, area_length) values ('04297', 3);
    insert into phone_area_rule (prefix, area_length) values ('04298', 3);
    insert into phone_area_rule (prefix, area_length) values ('04299', 2);
    insert into phone_area_rule (prefix, area_length) values ('0432', 3);
    insert into phone_area_rule (prefix, area_length) values ('0433', 3);
    insert into phone_area_rule (prefix, area_length) values ('0434', 3);
    insert into phone_area_rule (prefix, area_length) values ('0436', 4);
    insert into phone_area_rule (prefix, area_length) values ('0438', 4);
    insert into phone_area_rule (prefix, area_length) values ('0439', 4);
    insert into phone_area_rule (prefix, area_length) values ('044', 3);
    insert into phone_area_rule (prefix, area_length) values ('045', 3);
    insert into phone_area_rule (prefix, area_length) values ('0460', 4);
    insert into phone_area_rule (prefix, area_length) values ('0462', 3);
    insert into phone_area_rule (prefix, area_length) values ('0463', 4);
    insert into phone_area_rule (prefix, area_length) values ('0464', 3);
    insert into phone_area_rule (prefix, area_length) values ('0465', 4);
    insert into phone_area_rule (prefix, area_length) values ('0466', 4);
    insert into phone_area_rule (prefix, area_length) values ('0467', 4);
    insert into phone_area_rule (prefix, area_length) values ('0468', 3);
    insert into phone_area_rule (prefix, area_length) values ('04700', 2);
    insert into phone_area_rule (prefix, area_length) values ('04702', 4);
    insert into phone_area_rule (prefix, area_length) values ('04703', 4);
    insert into phone_area_rule (prefix, area_length) values ('04704', 4);
    insert into phone_area_rule (prefix, area_length) values ('04705', 4);
    insert into phone_area_rule (prefix, area_length) values ('04706', 4);
    insert into phone_area_rule (prefix, area_length) values ('04707', 4);
    insert into phone_area_rule (prefix, area_length) values ('04708', 4);
    insert into phone_area_rule (prefix, area_length) values ('04709', 2);
    insert into phone_area_rule (prefix, area_length) values ('0471', 2);
    insert into phone_area_rule (prefix, area_length) values ('0473', 3);
    insert into phone_area_rule (prefix, area_length) values ('0474', 3);
    insert into phone_area_rule (prefix, area_length) values ('0475', 4);
    insert into phone_area_rule (prefix, area_length) values ('0476', 4);
    insert into phone_area_rule (prefix, area_length) values ('0477', 3);
    insert into phone_area_rule (prefix, area_length) values ('0478', 4);
    insert into phone_area_rule (prefix, area_length) values ('0479', 4);
    insert into phone_area_rule (prefix, area_length) values ('0480', 4);
    insert into phone_area_rule (prefix, area_length) values ('0482', 3);
    insert into phone_area_rule (prefix, area_length) values ('0484', 3);
    insert into phone_area_rule (prefix, area_length) values ('0485', 3);
    insert into phone_area_rule (prefix, area_length) values ('0486', 3);
    insert into phone_area_rule (prefix, area_length) values ('0487', 3);
    insert into phone_area_rule (prefix, area_length) values ('0488', 3);
    insert into phone_area_rule (prefix, area_length) values ('0489', 3);
    insert into phone_area_rule (prefix, area_length) values ('0492', 3);
    insert into phone_area_rule (prefix, area_length) values ('0493', 4);
    insert into phone_area_rule (prefix, area_length) values ('0494', 4);
    insert into phone_area_rule (prefix, area_length) values ('0495', 4);
    insert into phone_area_rule (prefix, area_length) values ('0499', 5);
    insert into phone_area_rule (prefix, area_length) values ('052', 3);
    insert into phone_area_rule (prefix, area_length) values ('0531', 4);
    insert into phone_area_rule (prefix, area_length) values ('0532', 4);
    insert into phone_area_rule (prefix, area_length) values ('0533', 4);
    insert into phone_area_rule (prefix, area_length) values ('0534', 3);
    insert into phone_area_rule (prefix, area_length) values ('0535', 3);
    insert into phone_area_rule (prefix, area_length) values ('0536', 4);
    insert into phone_area_rule (prefix, area_length) values ('0537', 4);
    insert into phone_area_rule (prefix, area_length) values ('0538', 4);
    insert into phone_area_rule (prefix, area_length) values ('05392', 3);
    insert into phone_area_rule (prefix, area_length) values ('05393', 3);
    insert into phone_area_rule (prefix, area_length) values ('05394', 3);
    insert into phone_area_rule (prefix, area_length) values ('05395', 3);
    insert into phone_area_rule (prefix, area_length) values ('053960', 4);
    insert into phone_area_rule (prefix, area_length) values ('053961', 4);
    insert into phone_area_rule (prefix, area_length) values ('053962', 4);
    insert into phone_area_rule (prefix, area_length) values ('053963', 4);
    insert into phone_area_rule (prefix, area_length) values ('053964', 3);
    insert into phone_area_rule (prefix, area_length) values ('053965', 3);
    insert into phone_area_rule (prefix, area_length) values ('053966', 3);
    insert into phone_area_rule (prefix, area_length) values ('053967', 3);
    insert into phone_area_rule (prefix, area_length) values ('053968', 3);
    insert into phone_area_rule (prefix, area_length) values ('053969', 3);
    insert into phone_area_rule (prefix, area_length) values ('053970', 3);
    insert into phone_area_rule (prefix, area_length) values ('053971', 3);
    insert into phone_area_rule (prefix, area_length) values ('053972', 3);
    insert into phone_area_rule (prefix, area_length) values ('053973', 3);
    insert into phone_area_rule (prefix, area_length) values ('053974', 4);
    insert into phone_area_rule (prefix, area_length) values ('053975', 3);
    insert into phone_area_rule (prefix, area_length) values ('053976', 3);
    insert into phone_area_rule (prefix, area_length) values ('053977', 4);
    insert into phone_area_rule (prefix, area_length) values ('053978', 3);
    insert into phone_area_rule (prefix, area_length) values ('053979', 3);
    insert into phone_area_rule (prefix, area_length) values ('05398', 3);
    insert into phone_area_rule (prefix, area_length) values ('05399', 4);
    insert into phone_area_rule (prefix, area_length) values ('0542', 3);
    insert into phone_area_rule (prefix, area_length) values ('0543', 3);
    insert into phone_area_rule (prefix, area_length) values ('0544', 4);
    insert into phone_area_rule (prefix, area_length) values ('0545', 4);
    insert into phone_area_rule (prefix, area_length) values ('0546', 3);
    insert into phone_area_rule (prefix, area_length) values ('0547', 4);
    insert into phone_area_rule (prefix, area_length) values ('0548', 4);
    insert into phone_area_rule (prefix, area_length) values ('0549', 3);
    insert into phone_area_rule (prefix, area_length) values ('0550', 4);
    insert into phone_area_rule (prefix, area_length) values ('0551', 4);
    insert into phone_area_rule (prefix, area_length) values ('0552', 3);
    insert into phone_area_rule (prefix, area_length) values ('0553', 4);
    insert into phone_area_rule (prefix, area_length) values ('0554', 4);
    insert into phone_area_rule (prefix, area_length) values ('0555', 4);
    insert into phone_area_rule (prefix, area_length) values ('0556', 4);
    insert into phone_area_rule (prefix, area_length) values ('0557', 4);
    insert into phone_area_rule (prefix, area_length) values ('0558', 4);
    insert into phone_area_rule (prefix, area_length) values ('0559', 3);
    insert into phone_area_rule (prefix, area_length) values ('056', 4);
    insert into phone_area_rule (prefix, area_length) values ('0572', 4);
    insert into phone_area_rule (prefix, area_length) values ('0573', 4);
    insert into phone_area_rule (prefix, area_length) values ('0574', 4);
    insert into phone_area_rule (prefix, area_length) values ('0575', 4);
    insert into phone_area_rule (prefix, area_length) values ('05762', 4);
    insert into phone_area_rule (prefix, area_length) values ('05763', 4);
    insert into phone_area_rule (prefix, area_length) values ('05764', 4);
    insert into phone_area_rule (prefix, area_length) values ('05765', 4);
    insert into phone_area_rule (prefix, area_length) values ('05766', 4);
    insert into phone_area_rule (prefix, area_length) values ('05767', 4);
    insert into phone_area_rule (prefix, area_length) values ('05768', 4);
    insert into phone_area_rule (prefix, area_length) values ('05769', 5);
    insert into phone_area_rule (prefix, area_length) values ('0577', 4);
    insert into phone_area_rule (prefix, area_length) values ('0578', 4);
    insert into phone_area_rule (prefix, area_length) values ('0581', 4);
    insert into phone_area_rule (prefix, area_length) values ('0582', 3);
    insert into phone_area_rule (prefix, area_length) values ('0583', 3);
    insert into phone_area_rule (prefix, area_length) values ('0584', 4);
    insert into phone_area_rule (prefix, area_length) values ('0585', 4);
    insert into phone_area_rule (prefix, area_length) values ('0586', 4);
    insert into phone_area_rule (prefix, area_length) values ('0587', 4);
    insert into phone_area_rule (prefix, area_length) values ('0592', 3);
    insert into phone_area_rule (prefix, area_length) values ('0593', 3);
    insert into phone_area_rule (prefix, area_length) values ('0594', 4);
    insert into phone_area_rule (prefix, area_length) values ('0595', 4);
    insert into phone_area_rule (prefix, area_length) values ('0596', 4);
    insert into phone_area_rule (prefix, area_length) values ('05972', 4);
    insert into phone_area_rule (prefix, area_length) values ('05973', 4);
    insert into phone_area_rule (prefix, area_length) values ('05974', 4);
    insert into phone_area_rule (prefix, area_length) values ('05977', 4);
    insert into phone_area_rule (prefix, area_length) values ('05978', 4);
    insert into phone_area_rule (prefix, area_length) values ('059790', 4);
    insert into phone_area_rule (prefix, area_length) values ('059792', 5);
    insert into phone_area_rule (prefix, area_length) values ('059793', 5);
    insert into phone_area_rule (prefix, area_length) values ('059794', 5);
    insert into phone_area_rule (prefix, area_length) values ('059795', 5);
    insert into phone_area_rule (prefix, area_length) values ('059796', 5);
    insert into phone_area_rule (prefix, area_length) values ('059797', 4);
    insert into phone_area_rule (prefix, area_length) values ('059798', 4);
    insert into phone_area_rule (prefix, area_length) values ('059799', 5);
    insert into phone_area_rule (prefix, area_length) values ('0598', 4);
    insert into phone_area_rule (prefix, area_length) values ('05992', 4);
    insert into phone_area_rule (prefix, area_length) values ('05993', 4);
    insert into phone_area_rule (prefix, area_length) values ('05994', 4);
    insert into phone_area_rule (prefix, area_length) values ('05995', 4);
    insert into phone_area_rule (prefix, area_length) values ('05996', 4);
    insert into phone_area_rule (prefix, area_length) values ('05997', 4);
    insert into phone_area_rule (prefix, area_length) values ('05998', 4);
    insert into phone_area_rule (prefix, area_length) values ('05999', 3);
    insert into phone_area_rule (prefix, area_length) values ('06', 2);
    insert into phone_area_rule (prefix, area_length) values ('0721', 4);
    insert into phone_area_rule (prefix, area_length) values ('0722', 3);
    insert into phone_area_rule (prefix, area_length) values ('0723', 3);
    insert into phone_area_rule (prefix, area_length) values ('0724', 3);
    insert into phone_area_rule (prefix, area_length) values ('0725', 4);
    insert into phone_area_rule (prefix, area_length) values ('0726', 3);
    insert into phone_area_rule (prefix, area_length) values ('0727', 3);
    insert into phone_area_rule (prefix, area_length) values ('0728', 3);
    insert into phone_area_rule (prefix, area_length) values ('0729', 3);
    insert into phone_area_rule (prefix, area_length) values ('0734', 3);
    insert into phone_area_rule (prefix, area_length) values ('0735', 4);
    insert into phone_area_rule (prefix, area_length) values ('0736', 4);
    insert into phone_area_rule (prefix, area_length) values ('0737', 4);
    insert into phone_area_rule (prefix, area_length) values ('0738', 4);
    insert into phone_area_rule (prefix, area_length) values ('0739', 4);
    insert into phone_area_rule (prefix, area_length) values ('0740', 4);
    insert into phone_area_rule (prefix, area_length) values ('0742', 4);
    insert into phone_area_rule (prefix, area_length) values ('0743', 4);
    insert into phone_area_rule (prefix, area_length) values ('0744', 4);
    insert into phone_area_rule (prefix, area_length) values ('0745', 4);
    insert into phone_area_rule (prefix, area_length) values ('07463', 4);
    insert into phone_area_rule (prefix, area_length) values ('07464', 4);
    insert into phone_area_rule (prefix, area_length) values ('07465', 4);
    insert into phone_area_rule (prefix, area_length) values ('07466', 4);
    insert into phone_area_rule (prefix, area_length) values ('07468', 5);
    insert into phone_area_rule (prefix, area_length) values ('0747', 4);
    insert into phone_area_rule (prefix, area_length) values ('0748', 4);
    insert into phone_area_rule (prefix, area_length) values ('0749', 4);
    insert into phone_area_rule (prefix, area_length) values ('075', 3);
    insert into phone_area_rule (prefix, area_length) values ('0761', 4);
    insert into phone_area_rule (prefix, area_length) values ('0762', 3);
    insert into phone_area_rule (prefix, area_length) values ('0763', 4);
    insert into phone_area_rule (prefix, area_length) values ('0764', 3);
    insert into phone_area_rule (prefix, area_length) values ('0765', 4);
    insert into phone_area_rule (prefix, area_length) values ('0766', 4);
    insert into phone_area_rule (prefix, area_length) values ('0767', 4);
    insert into phone_area_rule (prefix, area_length) values ('0768', 4);
    insert into phone_area_rule (prefix, area_length) values ('0770', 4);
    insert into phone_area_rule (prefix, area_length) values ('0771', 4);
    insert into phone_area_rule (prefix, area_length) values ('0772', 4);
    insert into phone_area_rule (prefix, area_length) values ('0773', 4);
    insert into phone_area_rule (prefix, area_length) values ('0774', 4);
    insert into phone_area_rule (prefix, area_length) values ('0775', 3);
    insert into phone_area_rule (prefix, area_length) values ('0776', 4);
    insert into phone_area_rule (prefix, area_length) values ('0778', 4);
    insert into phone_area_rule (prefix, area_length) values ('0779', 4);
    insert into phone_area_rule (prefix, area_length) values ('078', 3);
    insert into phone_area_rule (prefix, area_length) values ('0790', 4);
    insert into phone_area_rule (prefix, area_length) values ('0791', 4);
    insert into phone_area_rule (prefix, area_length) values ('0792', 3);
    insert into phone_area_rule (prefix, area_length) values ('0793', 3);
    insert into phone_area_rule (prefix, area_length) values ('07940', 3);
    insert into phone_area_rule (prefix, area_length) values ('07942', 3);
    insert into phone_area_rule (prefix, area_length) values ('07943', 3);
    insert into phone_area_rule (prefix, area_length) values ('07944', 3);
    insert into phone_area_rule (prefix, area_length) values ('07945', 3);
    insert into phone_area_rule (prefix, area_length) values ('07946', 4);
    insert into phone_area_rule (prefix, area_length) values ('07947', 4);
    insert into phone_area_rule (prefix, area_length) values ('07948', 4);
    insert into phone_area_rule (prefix, area_length) values ('07949', 3);
    insert into phone_area_rule (prefix, area_length) values ('07950', 3);
    insert into phone_area_rule (prefix, area_length) values ('07952', 4);
    insert into phone_area_rule (prefix, area_length) values ('07953', 4);
    insert into phone_area_rule (prefix, area_length) values ('07954', 4);
    insert into phone_area_rule (prefix, area_length) values ('07955', 3);
    insert into phone_area_rule (prefix, area_length) values ('07956', 3);
    insert into phone_area_rule (prefix, area_length) values ('07957', 4);
    insert into phone_area_rule (prefix, area_length) values ('07958', 4);
    insert into phone_area_rule (prefix, area_length) values ('07959', 3);
    insert into phone_area_rule (prefix, area_length) values ('07960', 3);
    insert into phone_area_rule (prefix, area_length) values ('07962', 4);
    insert into phone_area_rule (prefix, area_length) values ('07963', 4);
    insert into phone_area_rule (prefix, area_length) values ('07964', 4);
    insert into phone_area_rule (prefix, area_length) values ('07965', 4);
    insert into phone_area_rule (prefix, area_length) values ('07966', 3);
    insert into phone_area_rule (prefix, area_length) values ('07967', 3);
    insert into phone_area_rule (prefix, area_length) values ('07968', 4);
    insert into phone_area_rule (prefix, area_length) values ('07969', 4);
    insert into phone_area_rule (prefix, area_length) values ('0797', 4);
    insert into phone_area_rule (prefix, area_length) values ('0798', 4);
    insert into phone_area_rule (prefix, area_length) values ('0799', 4);
    insert into phone_area_rule (prefix, area_length) values ('0820', 4);
    insert into phone_area_rule (prefix, area_length) values ('0822', 3);
    insert into phone_area_rule (prefix, area_length) values ('0823', 4);
    insert into phone_area_rule (prefix, area_length) values ('08240', 3);
    insert into phone_area_rule (prefix, area_length) values ('08242', 3);
    insert into phone_area_rule (prefix, area_length) values ('08243', 3);
    insert into phone_area_rule (prefix, area_length) values ('08244', 4);
    insert into phone_area_rule (prefix, area_length) values ('08245', 4);
    insert into phone_area_rule (prefix, area_length) values ('08246', 4);
    insert into phone_area_rule (prefix, area_length) values ('08247', 4);
    insert into phone_area_rule (prefix, area_length) values ('08248', 4);
    insert into phone_area_rule (prefix, area_length) values ('08249', 3);
    insert into phone_area_rule (prefix, area_length) values ('0825', 3);
    insert into phone_area_rule (prefix, area_length) values ('0826', 4);
    insert into phone_area_rule (prefix, area_length) values ('0827', 4);
    insert into phone_area_rule (prefix, area_length) values ('0828', 3);
    insert into phone_area_rule (prefix, area_length) values ('08290', 3);
    insert into phone_area_rule (prefix, area_length) values ('082920', 4);
    insert into phone_area_rule (prefix, area_length) values ('082921', 3);
    insert into phone_area_rule (prefix, area_length) values ('082922', 3);
    insert into phone_area_rule (prefix, area_length) values ('082923', 3);
    insert into phone_area_rule (prefix, area_length) values ('082924', 3);
    insert into phone_area_rule (prefix, area_length) values ('082925', 3);
    insert into phone_area_rule (prefix, area_length) values ('082926', 3);
    insert into phone_area_rule (prefix, area_length) values ('082927', 3);
    insert into phone_area_rule (prefix, area_length) values ('082928', 3);
    insert into phone_area_rule (prefix, area_length) values ('082929', 3);
    insert into phone_area_rule (prefix, area_length) values ('08293', 4);
    insert into phone_area_rule (prefix, area_length) values ('082940', 4);
    insert into phone_area_rule (prefix, area_length) values ('082941', 3);
    insert into phone_area_rule (prefix, area_length) values ('082942', 3);
    insert into phone_area_rule (prefix, area_length) values ('082943', 3);
    insert into phone_area_rule (prefix, area_length) values ('082944', 4);
    insert into phone_area_rule (prefix, area_length) values ('082945', 4);
    insert into phone_area_rule (prefix, area_length) values ('082946', 4);
    insert into phone_area_rule (prefix, area_length) values ('082947', 4);
    insert into phone_area_rule (prefix, area_length) values ('082948', 4);
    insert into phone_area_rule (prefix, area_length) values ('082949', 4);
    insert into phone_area_rule (prefix, area_length) values ('08295', 4);
    insert into phone_area_rule (prefix, area_length) values ('08296', 3);
    insert into phone_area_rule (prefix, area_length) values ('08297', 4);
    insert into phone_area_rule (prefix, area_length) values ('08298', 4);
    insert into phone_area_rule (prefix, area_length) values ('08299', 3);
    insert into phone_area_rule (prefix, area_length) values ('0832', 3);
    insert into phone_area_rule (prefix, area_length) values ('0833', 4);
    insert into phone_area_rule (prefix, area_length) values ('0834', 4);
    insert into phone_area_rule (prefix, area_length) values ('0835', 4);
    insert into phone_area_rule (prefix, area_length) values ('08360', 3);
    insert into phone_area_rule (prefix, area_length) values ('08362', 4);
    insert into phone_area_rule (prefix, area_length) values ('08363', 4);
    insert into phone_area_rule (prefix, area_length) values ('08364', 4);
    insert into phone_area_rule (prefix, area_length) values ('08365', 4);
    insert into phone_area_rule (prefix, area_length) values ('08366', 4);
    insert into phone_area_rule (prefix, area_length) values ('08367', 4);
    insert into phone_area_rule (prefix, area_length) values ('08368', 4);
    insert into phone_area_rule (prefix, area_length) values ('08369', 4);
    insert into phone_area_rule (prefix, area_length) values ('08372', 4);
    insert into phone_area_rule (prefix, area_length) values ('08373', 4);
    insert into phone_area_rule (prefix, area_length) values ('08374', 4);
    insert into phone_area_rule (prefix, area_length) values ('08375', 4);
    insert into phone_area_rule (prefix, area_length) values ('083760', 4);
    insert into phone_area_rule (prefix, area_length) values ('083761', 4);
    insert into phone_area_rule (prefix, area_length) values ('083762', 4);
    insert into phone_area_rule (prefix, area_length) values ('083763', 4);
    insert into phone_area_rule (prefix, area_length) values ('083764', 4);
    insert into phone_area_rule (prefix, area_length) values ('083765', 4);
    insert into phone_area_rule (prefix, area_length) values ('083766', 3);
    insert into phone_area_rule (prefix, area_length) values ('083767', 3);
    insert into phone_area_rule (prefix, area_length) values ('083768', 3);
    insert into phone_area_rule (prefix, area_length) values ('083769', 4);
    insert into phone_area_rule (prefix, area_length) values ('08377', 3);
    insert into phone_area_rule (prefix, area_length) values ('08378', 3);
    insert into phone_area_rule (prefix, area_length) values ('08382', 4);
    insert into phone_area_rule (prefix, area_length) values ('08383', 4);
    insert into phone_area_rule (prefix, area_length) values ('08384', 4);
    insert into phone_area_rule (prefix, area_length) values ('08385', 4);
    insert into phone_area_rule (prefix, area_length) values ('08387', 5);
    insert into phone_area_rule (prefix, area_length) values ('08388', 5);
    insert into phone_area_rule (prefix, area_length) values ('08390', 3);
    insert into phone_area_rule (prefix, area_length) values ('08391', 3);
    insert into phone_area_rule (prefix, area_length) values ('08392', 3);
    insert into phone_area_rule (prefix, area_length) values ('08393', 3);
    insert into phone_area_rule (prefix, area_length) values ('08394', 3);
    insert into phone_area_rule (prefix, area_length) values ('08395', 3);
    insert into phone_area_rule (prefix, area_length) values ('083960', 3);
    insert into phone_area_rule (prefix, area_length) values ('083962', 5);
    insert into phone_area_rule (prefix, area_length) values ('083963', 3);
    insert into phone_area_rule (prefix, area_length) values ('083964', 5);
    insert into phone_area_rule (prefix, area_length) values ('083965', 5);
    insert into phone_area_rule (prefix, area_length) values ('083966', 3);
    insert into phone_area_rule (prefix, area_length) values ('083967', 5);
    insert into phone_area_rule (prefix, area_length) values ('083968', 5);
    insert into phone_area_rule (prefix, area_length) values ('083969', 5);
    insert into phone_area_rule (prefix, area_length) values ('08397', 3);
    insert into phone_area_rule (prefix, area_length) values ('08398', 3);
    insert into phone_area_rule (prefix, area_length) values ('08399', 3);
    insert into phone_area_rule (prefix, area_length) values ('0845', 4);
    insert into phone_area_rule (prefix, area_length) values ('0846', 4);
    insert into phone_area_rule (prefix, area_length) values ('08472', 4);
    insert into phone_area_rule (prefix, area_length) values ('08473', 4);
    insert into phone_area_rule (prefix, area_length) values ('08474', 4);
    insert into phone_area_rule (prefix, area_length) values ('08475', 4);
    insert into phone_area_rule (prefix, area_length) values ('08476', 4);
    insert into phone_area_rule (prefix, area_length) values ('08477', 5);
    insert into phone_area_rule (prefix, area_length) values ('08478', 4);
    insert into phone_area_rule (prefix, area_length) values ('08479', 4);
    insert into phone_area_rule (prefix, area_length) values ('0848', 4);
    insert into phone_area_rule (prefix, area_length) values ('0849', 3);
    insert into phone_area_rule (prefix, area_length) values ('0851', 5);
    insert into phone_area_rule (prefix, area_length) values ('0852', 4);
    insert into phone_area_rule (prefix, area_length) values ('0853', 4);
    insert into phone_area_rule (prefix, area_length) values ('0854', 4);
    insert into phone_area_rule (prefix, area_length) values ('0855', 4);
    insert into phone_area_rule (prefix, area_length) values ('0856', 4);
    insert into phone_area_rule (prefix, area_length) values ('0857', 4);
    insert into phone_area_rule (prefix, area_length) values ('0858', 4);
    insert into phone_area_rule (prefix, area_length) values ('0859', 4);
    insert into phone_area_rule (prefix, area_length) values ('0862', 3);
    insert into phone_area_rule (prefix, area_length) values ('08632', 4);
    insert into phone_area_rule (prefix, area_length) values ('08633', 4);
    insert into phone_area_rule (prefix, area_length) values ('08634', 4);
    insert into phone_area_rule (prefix, area_length) values ('08635', 4);
    insert into phone_area_rule (prefix, area_length) values ('086362', 3);
    insert into phone_area_rule (prefix, area_length) values ('086363', 3);
    insert into phone_area_rule (prefix, area_length) values ('086364', 3);
    insert into phone_area_rule (prefix, area_length) values ('086365', 3);
    insert into phone_area_rule (prefix, area_length) values ('086366', 4);
    insert into phone_area_rule (prefix, area_length) values ('086367', 3);
    insert into phone_area_rule (prefix, area_length) values ('086368', 3);
    insert into phone_area_rule (prefix, area_length) values ('086369', 3);
    insert into phone_area_rule (prefix, area_length) values ('08637', 4);
    insert into phone_area_rule (prefix, area_length) values ('08638', 4);
    insert into phone_area_rule (prefix, area_length) values ('0864', 3);
    insert into phone_area_rule (prefix, area_length) values ('08652', 3);
    insert into phone_area_rule (prefix, area_length) values ('08654', 4);
    insert into phone_area_rule (prefix, area_length) values ('086550', 4);
    insert into phone_area_rule (prefix, area_length) values ('086551', 4);
    insert into phone_area_rule (prefix, area_length) values ('086552', 3);
    insert into phone_area_rule (prefix, area_length) values ('086553', 3);
    insert into phone_area_rule (prefix, area_length) values ('086554', 4);
    insert into phone_area_rule (prefix, area_length) values ('086555', 4);
    insert into phone_area_rule (prefix, area_length) values ('086556', 4);
    insert into phone_area_rule (prefix, area_length) values ('086557', 4);
    insert into phone_area_rule (prefix, area_length) values ('086558', 4);
    insert into phone_area_rule (prefix, area_length) values ('086559', 4);
    insert into phone_area_rule (prefix, area_length) values ('08656', 4);
    insert into phone_area_rule (prefix, area_length) values ('08657', 4);
    insert into phone_area_rule (prefix, area_length) values ('08660', 3);
    insert into phone_area_rule (prefix, area_length) values ('08662', 4);
    insert into phone_area_rule (prefix, area_length) values ('08663', 4);
    insert into phone_area_rule (prefix, area_length) values ('08664', 4);
    insert into phone_area_rule (prefix, area_length) values ('08665', 4);
    insert into phone_area_rule (prefix, area_length) values ('08666', 4);
    insert into phone_area_rule (prefix, area_length) values ('08667', 4);
    insert into phone_area_rule (prefix, area_length) values ('08668', 4);
    insert into phone_area_rule (prefix, area_length) values ('086690', 4);
    insert into phone_area_rule (prefix, area_length) values ('086691', 3);
    insert into phone_area_rule (prefix, area_length) values ('086692', 4);
    insert into phone_area_rule (prefix, area_length) values ('086693', 4);
    insert into phone_area_rule (prefix, area_length) values ('086694', 4);
    insert into phone_area_rule (prefix, area_length) values ('086695', 4);
    insert into phone_area_rule (prefix, area_length) values ('086696', 4);
    insert into phone_area_rule (prefix, area_length) values ('086697', 3);
    insert into phone_area_rule (prefix, area_length) values ('086698', 3);
    insert into phone_area_rule (prefix, area_length) values ('086699', 4);
    insert into phone_area_rule (prefix, area_length) values ('086720', 4);
    insert into phone_area_rule (prefix, area_length) values ('086721', 4);
    insert into phone_area_rule (prefix, area_length) values ('086722', 3);
    insert into phone_area_rule (prefix, area_length) values ('086723', 3);
    insert into phone_area_rule (prefix, area_length) values ('086724', 3);
    insert into phone_area_rule (prefix, area_length) values ('086725', 4);
    insert into phone_area_rule (prefix, area_length) values ('086726', 3);
    insert into phone_area_rule (prefix, area_length) values ('086727', 4);
    insert into phone_area_rule (prefix, area_length) values ('086728', 3);
    insert into phone_area_rule (prefix, area_length) values ('086729', 4);
    insert into phone_area_rule (prefix, area_length) values ('086730', 4);
    insert into phone_area_rule (prefix, area_length) values ('086731', 4);
    insert into phone_area_rule (prefix, area_length) values ('086732', 4);
    insert into phone_area_rule (prefix, area_length) values ('086733', 4);
    insert into phone_area_rule (prefix, area_length) values ('086734', 4);
    insert into phone_area_rule (prefix, area_length) values ('086735', 4);
    insert into phone_area_rule (prefix, area_length) values ('086736', 4);
    insert into phone_area_rule (prefix, area_length) values ('086737', 3);
    insert into phone_area_rule (prefix, area_length) values ('086738', 3);
    insert into phone_area_rule (prefix, area_length) values ('086739', 4);
    insert into phone_area_rule (prefix, area_length) values ('08674', 4);
    insert into phone_area_rule (prefix, area_length) values ('08675', 4);
    insert into phone_area_rule (prefix, area_length) values ('08676', 4);
    insert into phone_area_rule (prefix, area_length) values ('08677', 4);
    insert into phone_area_rule (prefix, area_length) values ('08678', 4);
    insert into phone_area_rule (prefix, area_length) values ('08679', 4);
    insert into phone_area_rule (prefix, area_length) values ('08680', 3);
    insert into phone_area_rule (prefix, area_length) values ('08682', 4);
    insert into phone_area_rule (prefix, area_length) values ('08683', 4);
    insert into phone_area_rule (prefix, area_length) values ('08684', 4);
    insert into phone_area_rule (prefix, area_length) values ('08685', 4);
    insert into phone_area_rule (prefix, area_length) values ('08686', 4);
    insert into phone_area_rule (prefix, area_length) values ('08687', 4);
    insert into phone_area_rule (prefix, area_length) values ('08688', 4);
    insert into phone_area_rule (prefix, area_length) values ('08689', 3);
    insert into phone_area_rule (prefix, area_length) values ('08690', 3);
    insert into phone_area_rule (prefix, area_length) values ('08692', 4);
    insert into phone_area_rule (prefix, area_length) values ('08693', 4);
    insert into phone_area_rule (prefix, area_length) values ('08694', 3);
    insert into phone_area_rule (prefix, area_length) values ('08695', 3);
    insert into phone_area_rule (prefix, area_length) values ('08696', 4);
    insert into phone_area_rule (prefix, area_length) values ('08697', 4);
    insert into phone_area_rule (prefix, area_length) values ('08698', 4);
    insert into phone_area_rule (prefix, area_length) values ('086992', 4);
    insert into phone_area_rule (prefix, area_length) values ('086993', 4);
    insert into phone_area_rule (prefix, area_length) values ('086994', 3);
    insert into phone_area_rule (prefix, area_length) values ('086995', 3);
    insert into phone_area_rule (prefix, area_length) values ('086996', 3);
    insert into phone_area_rule (prefix, area_length) values ('086997', 3);
    insert into phone_area_rule (prefix, area_length) values ('086998', 3);
    insert into phone_area_rule (prefix, area_length) values ('086999', 3);
    insert into phone_area_rule (prefix, area_length) values ('0875', 4);
    insert into phone_area_rule (prefix, area_length) values ('0877', 4);
    insert into phone_area_rule (prefix, area_length) values ('0878', 3);
    insert into phone_area_rule (prefix, area_length) values ('0879', 4);
    insert into phone_area_rule (prefix, area_length) values ('0880', 4);
    insert into phone_area_rule (prefix, area_length) values ('0883', 4);
    insert into phone_area_rule (prefix, area_length) values ('0884', 4);
    insert into phone_area_rule (prefix, area_length) values ('0885', 4);
    insert into phone_area_rule (prefix, area_length) values ('0886', 3);
    insert into phone_area_rule (prefix, area_length) values ('0887', 4);
    insert into phone_area_rule (prefix, area_length) values ('0888', 3);
    insert into phone_area_rule (prefix, area_length) values ('0889', 4);
    insert into phone_area_rule (prefix, area_length) values ('0892', 4);
    insert into phone_area_rule (prefix, area_length) values ('0893', 4);
    insert into phone_area_rule (prefix, area_length) values ('0894', 4);
    insert into phone_area_rule (prefix, area_length) values ('0895', 4);
    insert into phone_area_rule (prefix, area_length) values ('0896', 4);
    insert into phone_area_rule (prefix, area_length) values ('0897', 4);
    insert into phone_area_rule (prefix, area_length) values ('0898', 4);
    insert into phone_area_rule (prefix, area_length) values ('0899', 3);
    insert into phone_area_rule (prefix, area_length) values ('0920', 4);
    insert into phone_area_rule (prefix, area_length) values ('0922', 3);
    insert into phone_area_rule (prefix, area_length) values ('0923', 3);
    insert into phone_area_rule (prefix, area_length) values ('0924', 3);
    insert into phone_area_rule (prefix, area_length) values ('0925', 3);
    insert into phone_area_rule (prefix, area_length) values ('0926', 3);
    insert into phone_area_rule (prefix, area_length) values ('0927', 3);
    insert into phone_area_rule (prefix, area_length) values ('0928', 3);
    insert into phone_area_rule (prefix, area_length) values ('0929', 3);
    insert into phone_area_rule (prefix, area_length) values ('0930', 4);
    insert into phone_area_rule (prefix, area_length) values ('0932', 3);
    insert into phone_area_rule (prefix, area_length) values ('0933', 3);
    insert into phone_area_rule (prefix, area_length) values ('0934', 3);
    insert into phone_area_rule (prefix, area_length) values ('0935', 3);
    insert into phone_area_rule (prefix, area_length) values ('0936', 3);
    insert into phone_area_rule (prefix, area_length) values ('0937', 3);
    insert into phone_area_rule (prefix, area_length) values ('0938', 3);
    insert into phone_area_rule (prefix, area_length) values ('0939', 3);
    insert into phone_area_rule (prefix, area_length) values ('094', 4);
    insert into phone_area_rule (prefix, area_length) values ('0950', 4);
    insert into phone_area_rule (prefix, area_length) values ('0952', 4);
    insert into phone_area_rule (prefix, area_length) values ('0954', 4);
    insert into phone_area_rule (prefix, area_length) values ('0955', 4);
    insert into phone_area_rule (prefix, area_length) values ('0956', 4);
    insert into phone_area_rule (prefix, area_length) values ('0957', 4);
    insert into phone_area_rule (prefix, area_length) values ('0958', 3);
    insert into phone_area_rule (prefix, area_length) values ('0959', 4);
    insert into phone_area_rule (prefix, area_length) values ('0962', 3);
    insert into phone_area_rule (prefix, area_length) values ('0963', 3);
    insert into phone_area_rule (prefix, area_length) values ('0964', 4);
    insert into phone_area_rule (prefix, area_length) values ('0965', 4);
    insert into phone_area_rule (prefix, area_length) values ('0966', 4);
    insert into phone_area_rule (prefix, area_length) values ('0967', 4);
    insert into phone_area_rule (prefix, area_length) values ('0968', 4);
    insert into phone_area_rule (prefix, area_length) values ('0969', 4);
    insert into phone_area_rule (prefix, area_length) values ('0972', 4);
    insert into phone_area_rule (prefix, area_length) values ('0973', 4);
    insert into phone_area_rule (prefix, area_length) values ('0974', 4);
    insert into phone_area_rule (prefix, area_length) values ('0975', 3);
    insert into phone_area_rule (prefix, area_length) values ('0977', 4);
    insert into phone_area_rule (prefix, area_length) values ('0978', 4);
    insert into phone_area_rule (prefix, area_length) values ('0979', 4);
    insert into phone_area_rule (prefix, area_length) values ('09802', 5);
    insert into phone_area_rule (prefix, area_length) values ('09803', 4);
    insert into phone_area_rule (prefix, area_length) values ('09804', 4);
    insert into phone_area_rule (prefix, area_length) values ('09805', 4);
    insert into phone_area_rule (prefix, area_length) values ('09806', 4);
    insert into phone_area_rule (prefix, area_length) values ('09807', 4);
    insert into phone_area_rule (prefix, area_length) values ('09808', 4);
    insert into phone_area_rule (prefix, area_length) values ('09809', 4);
    insert into phone_area_rule (prefix, area_length) values ('0982', 4);
    insert into phone_area_rule (prefix, area_length) values ('0983', 4);
    insert into phone_area_rule (prefix, area_length) values ('0984', 4);
    insert into phone_area_rule (prefix, area_length) values ('0985', 4);
    insert into phone_area_rule (prefix, area_length) values ('0986', 4);
    insert into phone_area_rule (prefix, area_length) values ('0987', 4);
    insert into phone_area_rule (prefix, area_length) values ('0988', 3);
    insert into phone_area_rule (prefix, area_length) values ('0989', 3);
    insert into phone_area_rule (prefix, area_length) values ('0991', 5);
    insert into phone_area_rule (prefix, area_length) values ('0992', 3);
    insert into phone_area_rule (prefix, area_length) values ('09932', 4);
    insert into phone_area_rule (prefix, area_length) values ('099330', 4);
    insert into phone_area_rule (prefix, area_length) values ('099331', 3);
    insert into phone_area_rule (prefix, area_length) values ('099332', 4);
    insert into phone_area_rule (prefix, area_length) values ('099333', 4);
    insert into phone_area_rule (prefix, area_length) values ('099334', 4);
    insert into phone_area_rule (prefix, area_length) values ('099335', 4);
    insert into phone_area_rule (prefix, area_length) values ('099336', 4);
    insert into phone_area_rule (prefix, area_length) values ('099337', 4);
    insert into phone_area_rule (prefix, area_length) values ('099338', 4);
    insert into phone_area_rule (prefix, area_length) values ('099339', 4);
    insert into phone_area_rule (prefix, area_length) values ('099340', 4);
    insert into phone_area_rule (prefix, area_length) values ('099341', 4);
    insert into phone_area_rule (prefix, area_length) values ('099342', 4);
    insert into phone_area_rule (prefix, area_length) values ('099343', 3);
    insert into phone_area_rule (prefix, area_length) values ('099344', 4);
    insert into phone_area_rule (prefix, area_length) values ('099345', 3);
    insert into phone_area_rule (prefix, area_length) values ('099346', 4);
    insert into phone_area_rule (prefix, area_length) values ('099347', 3);
    insert into phone_area_rule (prefix, area_length) values ('099348', 4);
    insert into phone_area_rule (prefix, area_length) values ('099349', 4);
    insert into phone_area_rule (prefix, area_length) values ('09935', 4);
    insert into phone_area_rule (prefix, area_length) values ('09936', 4);
    insert into phone_area_rule (prefix, area_length) values ('09937', 4);
    insert into phone_area_rule (prefix, area_length) values ('09938', 4);
    insert into phone_area_rule (prefix, area_length) values ('09940', 3);
    insert into phone_area_rule (prefix, area_length) values ('09942', 4);
    insert into phone_area_rule (prefix, area_length) values ('09943', 4);
    insert into phone_area_rule (prefix, area_length) values ('09944', 4);
    insert into phone_area_rule (prefix, area_length) values ('09945', 4);
    insert into phone_area_rule (prefix, area_length) values ('09946', 4);
    insert into phone_area_rule (prefix, area_length) values ('09947', 3);
    insert into phone_area_rule (prefix, area_length) values ('09948', 3);
    insert into phone_area_rule (prefix, area_length) values ('09949', 4);
    insert into phone_area_rule (prefix, area_length) values ('0995', 4);
    insert into phone_area_rule (prefix, area_length) values ('09962', 4);
    insert into phone_area_rule (prefix, area_length) values ('09963', 4);
    insert into phone_area_rule (prefix, area_length) values ('09964', 4);
    insert into phone_area_rule (prefix, area_length) values ('09965', 4);
    insert into phone_area_rule (prefix, area_length) values ('09966', 4);
    insert into phone_area_rule (prefix, area_length) values ('09967', 4);
    insert into phone_area_rule (prefix, area_length) values ('09968', 4);
    insert into phone_area_rule (prefix, area_length) values ('09969', 5);
    insert into phone_area_rule (prefix, area_length) values ('0997', 4);
    insert into phone_area_rule (prefix, area_length) values ('0998', 3);
    commit;
end;
/

-- ==== 91_data_text.sql ====
-- JP Hikari Kit SQL 版（Oracle・文字モジュール）: 埋め込みデータ（CP932 の表・口座名義の略語）
-- tools/sql/gen_oracle.py で生成。手で編集しない。
-- 元データ: data/cp932_bmp.b64・Zengin の略語表

delete from cp932_bitmap;
begin
    insert into cp932_bitmap (page, bits) values (0, hextoraw('FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0000000080015300000080000000800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000FEFFFB03FEFFFB030000000000000200FFFFFFFFFFFFFFFF02000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'));
    insert into cp932_bitmap (page, bits) values (1, hextoraw('0000000000000000000000000000000000000000000000000000213363000D08000000000000000000000000000000000000000000000000080040000208000000000000FF03FF0300000F000000000000001400000000008D0902E4A15F302000000400C30C0000CC0000002000008000000000000000000000040000000000000000000000000000000000000000000000000000000000000000000000000000000000FFFF0F00000000000000000000000000000000000F9099393999999904080000000000000000000003000C30C0C800000080000060000000000000000500000000A4000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000EFFF3FA000000000FEFFFFFFFFFFFFFFFFFF0F78FEFFFFFFFFFFFFFFFFFF7F7800000000000000000000000000000000000000000000000000000000000000000000000000000602000000000000000000000000F0010000000000000000000008201001CC084008002682000000007800C00070020000001020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'));
    insert into cp932_bitmap (page, bits) values (2, hextoraw('000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000008B6FF3434225469B2CE8E0E304000A40655F36DB77794904D7ECF0E33A60C5180BE6033400805137C8E0EB7E0082699848AD562D03E860801C6693AD3AC068C560AA56C67E3F4002CD83611420107521212012070030BC4024A66245A860300A170274850204849CFB7F1514347FE21165B6EF22751FFF60703A4038C3366367D94DB220B046C90F98BC504838863FA08823169849BE3252AB22A4EBDD002CC7E7A1E1261B840A8FEB279E5541C2BF891400488561634D080C7FD0AA3EFFCF051AFF03A8417A407B454702800005EB3851DC0510349B0C7197030001666304A4D080510000C00A437190C83008000058D90E00F7805F4100B0001094180080624002D0090082560104500108101D1005C1841000254050100F418A4D09400DA619AB4C91C021810985C4030272060080040B08001D140900C9495C9009009016650C202212843324030C9647040A2542280088D000490C4FA214AAD330D8873E048E611FA47E864190C3BB2DAD5718211E24482A3811044E400A1B16600D40880A0202952182601043020004441400800000040C00000070061AC1004A02000C001A4000041445402900F3BD780A2B05A9BBA0BF7C407983FD121DE9F65B69C5F6EF4A44152102FF63ED2B4033D0420200101300421BCA5DA000000203A7612C8048F28F8402000004580D1000B248009418012004508037'));
    insert into cp932_bitmap (page, bits) values (3, hextoraw('00324D68EA49BE684C18422E20A8C921B950B0801E007CFF9A84E014C128E0010E8749AC0F13DBDD1ABEFB89E2A2B2512255CA32C63E8B92BF1D8F43036798322830C073110823A900C0653AE38F02044E2C25A63DBFA1003A3ED48CC9067C31E0002AD58B01DF0E4BE3228C831191F0947D28A7ACC9FB4084445307905A4444C83F01004800D4F501775FEC42C41D89836B2849094142D21D06FE594018223AE4B79F3B03F0EAC086130282808900E400B2A110804BC40C09D34489AF1F34485982450C0A42700440A0C81040315044044000018182400508012C64306A051AA6601405CF90566421000031189CF0CB20E1E2634C10B5018C53839AB2B881327A98840AE733020CCDD638D0B1E172981E8A84E2F4C359049A43C223454814D3920240364102BDFF09EBF0E8C07DD2A542C24BD27FA4AFD0A01AA1344782D80B53C41B6594D23AC81E00C840060E14335F611FB28800D0C02AA098A8C5A16B1650AFB4858BC0040633F9041E6E0551A20004387607EDB87306443219814016C88A7C0963842904AA241C9CCA0E4E6127D009008346080CC1116081100D5408090E000ACC1405000C300444A08B0084678852198A5E86188B592E6041108CBE9C61685C890098080000819A08180090C10740A1F405850D644E314D0E06480AFF3216A82E2E850B00101884CA200E6C693200001658D69003A051681A00902411E1982643525DAE1FA00F28AEFBFA00570864409980C844C0059041B12484C4A4341A3A60009094C146823A000D1806C12200109950E01115574182001A042A024F00308913D86A44A28A22EDC011054000100201088801312046040200F8080F008900A2000002221082101642004010C0526012F452002010853082001102420A43B580E17020DA40200108003565FCC11904AB8602146287004400859046425C40850A073280330004C0B830CED0C030C080000805A50D900A400000020C280567444029642241E802000064467C84020020DE1D864940080A00C08400012000841010CD42C7013A702AD568998F1D50BE123EF5AED981C4CE122428082E73AC24344B0C021DD4022A008097001108C41144118617457DDD49495E404091874C25C4D8BA441449921B00C871028015C100000C6A0900C200480240213049BA8020801CACE2081004103400E30014842040002010981414C270AA0488862054620C13048091102082400602401C01548303E9E42521808433E41028C04409E6030A2681DA12010801699097014086F84DE281000E0A51A61A01EC8100C64184B8AD2EB6EFAC4187548D024B6111680260BB5720A0503304C0A8B4F702241201D39A00207122C80081209E808A0C80E109B05181311028400E2AA589B6690E62254444D18580544D'));
    insert into cp932_bitmap (page, bits) values (4, hextoraw('752CB11F07D82D867CD941584E416E220082089E0DF8B7ED808C667513931408320E04C84E48A66E4A2C7466C02601BA0CD75D180000000000000000000000000000000000004005A0703381814FA503EC5510641AC3442362143400430A091A7B18A513020148A8400444C50681DDE2F01A482D26B616045850406E32801231E407000C08820A4240483B80604813870D852834190329E545230A87A925185CA677C5D9005EE803810000A754CDC641002804A260B80A2B20009EDAEA081A0E7E42C01108897603218605010400A898A04648C4050D2220A2544891018AD7289878080005162231404380084EFAA206140811920220149B522E4316005010904100BA85423020200B4FA807082F80409105931A50DF010602A221303006804EC40CC80404A00180006031D48008020A001C2800188E4100D06A10CA10F2004B4D27061520029088005AA88249455081042000800488082CD10805000180C44AA0E062008E00420A55308C6A0E09A5E00629C4421448B3803E8030B302013C7394140D70200C40091A3040C051A494C0CA8DC805C2960CA401000434C80010010D55CDA92824DA1C420137484D7A0F12B4322A45FB3105D294B844DCD768CA459750D12E4319084202D2489D409897A009544D06000000000000000000000000000000000000808442552104061C00172476106187FFDDB99F650A5C5D24113CB0AD5D000000000000000000D028DB002204000208010844049840AC0A8D2890008701E0000431009417218219005410B22C1A02029C034060BD04880C08007928163CBA408608CB747280901E000000000000D888E1879C3440120464AE91276BE8FBE68F406653A6EE7F53ABE3E4B59F86020048852201024400481621A0200400240280200500007E54012C16AC01842A8510148C3005C3FBC3FDFA6060904064334000129096314B834ED400824129016A1D802080020080AD0291260C9F448001676FD9240C1029D018015021500010D004907001024801C36132010001880019070208620532010E4C0504A1F002000000000000000000000000000000000000000000000000000000000080008D8E5E03BD21045A88347011260000000000001002C5048815B801F87C14ED2560EDB03B8985D71BF37A621A0C0DC50AD1E54A5290040D6B5CA36652572B121672A80111492918004809081000606C886E918F051230903940F8B049A0881B0000000000008542005800009804EA147028161D6193510060241AA700000000000000C04320711810720127A90460068922C00C02000981402D60A08C340E0000000000000021011111801AD34CEC920840000085ACC706183EE012050080340008C0CE80016D120A418656081E01270051373D0832E0054E'));
    insert into cp932_bitmap (page, bits) values (5, hextoraw('C001840481004001000000000000000000000000A01A5900C8432488481D00C8520103721398050480820004108A140D5680080240A004270000004E0000000000000000000020A30219AEA0602600DF10F0177B2181D03A804128000310004800CC1480CF14C4000020203001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'));
    insert into cp932_bitmap (page, bits) values (6, hextoraw('00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000'));
    insert into cp932_bitmap (page, bits) values (7, hextoraw('000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000020000000000000000000000000000000000000000001000000000'));
    insert into cp932_bitmap (page, bits) values (8, hextoraw('00C0FFFFFF3F00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000FEFFFFFFFFFFFFFFFFFFFF7FFEFFFFFFFFFFFFFF00000000000000003F000000'));
    commit;
end;
/

delete from zengin_abbreviation;
declare
    procedure a(p_ord number, p_cat varchar2, p_name varchar2, p_kana varchar2) is
        v varchar2(100);
    begin
        v := uf_text.zengin_convert(p_kana, false, 0);
        insert into zengin_abbreviation (ord, category, name, kana) values (p_ord, p_cat, p_name, v);
    end;
begin
    a(1, 'C', '株式会社', 'カ');
    a(2, 'C', '有限会社', 'ユ');
    a(3, 'C', '合名会社', 'メ');
    a(4, 'C', '合資会社', 'シ');
    a(5, 'C', '合同会社', 'ド');
    a(6, 'C', '医療法人', 'イ');
    a(7, 'C', '医療法人社団', 'イ');
    a(8, 'C', '医療法人財団', 'イ');
    a(9, 'C', '社会医療法人', 'イ');
    a(10, 'C', '財団法人', 'ザイ');
    a(11, 'C', '一般財団法人', 'ザイ');
    a(12, 'C', '公益財団法人', 'ザイ');
    a(13, 'C', '社団法人', 'シヤ');
    a(14, 'C', '一般社団法人', 'シヤ');
    a(15, 'C', '公益社団法人', 'シヤ');
    a(16, 'C', '宗教法人', 'シユウ');
    a(17, 'C', '学校法人', 'ガク');
    a(18, 'C', '社会福祉法人', 'フク');
    a(19, 'C', '更生保護法人', 'ホゴ');
    a(20, 'C', '相互会社', 'ソ');
    a(21, 'C', '特定非営利活動法人', 'トクヒ');
    a(22, 'C', '独立行政法人', 'ドク');
    a(23, 'C', '地方独立行政法人', 'チドク');
    a(24, 'C', '中期目標管理法人', 'モク');
    a(25, 'C', '国立研究開発法人', 'ケン');
    a(26, 'C', '行政執行法人', 'シツ');
    a(27, 'C', '弁護士法人', 'ベン');
    a(28, 'C', '有限責任中間法人', 'チユウ');
    a(29, 'C', '無限責任中間法人', 'チユウ');
    a(30, 'C', '行政書士法人', 'ギヨ');
    a(31, 'C', '司法書士法人', 'シホウ');
    a(32, 'C', '税理士法人', 'ゼイ');
    a(33, 'C', '国立大学法人', 'ダイ');
    a(34, 'C', '公立大学法人', 'ダイ');
    a(35, 'C', '農事組合法人', 'ノウ');
    a(36, 'C', '管理組合法人', 'カンリ');
    a(37, 'C', '社会保険労務士法人', 'ロウム');
    a(38, 'O', '営業所', 'エイ');
    a(39, 'O', '出張所', 'シユツ');
    a(40, 'B', '連合会', 'レン');
    a(41, 'B', '共済組合', 'キヨウサイ');
    a(42, 'B', '協同組合', 'キヨウクミ');
    a(43, 'B', '生命保険', 'セイメイ');
    a(44, 'B', '海上火災保険', 'カイジヨウ');
    a(45, 'B', '火災海上保険', 'カサイ');
    a(46, 'B', '健康保険組合', 'ケンポ');
    a(47, 'B', '国民健康保険組合', 'コクホ');
    a(48, 'B', '国民健康保険団体連合会', 'コクホレン');
    a(49, 'B', '社会保険診療報酬支払基金', 'シヤホ');
    a(50, 'B', '厚生年金基金', 'コウネン');
    a(51, 'B', '従業員組合', 'ジユウクミ');
    a(52, 'B', '労働組合', 'ロウクミ');
    a(53, 'B', '生活協同組合', 'セイキヨウ');
    a(54, 'B', '食糧販売協同組合', 'シヨクハンキヨウ');
    a(55, 'B', '国家公務員共済組合連合会', 'コクキヨウレン');
    a(56, 'B', '農業協同組合連合会', 'ノウキヨウレン');
    a(57, 'B', '経済農業協同組合連合会', 'ケイザイレン');
    a(58, 'B', '共済農業協同組合連合会', 'キヨウサイレン');
    a(59, 'B', '漁業協同組合', 'ギヨキヨウ');
    a(60, 'B', '漁業協同組合連合会', 'ギヨレン');
    a(61, 'B', '公共職業安定所', 'シヨクアン');
    a(62, 'B', '社会福祉協議会', 'シヤキヨウ');
    a(63, 'B', '特別養護老人ホーム', 'トクヨウ');
    a(64, 'B', '有限責任事業組合', 'ユウクミ');
    commit;
end;
/

-- ==== 92_nayose_data.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 名寄せモジュールの表の中身（幅・互換 / 旧字体 / カナ / 法人格）
-- tools/sql/oracle_nayose.py で生成。手で編集しない。
-- 元データ: tests/vectors/nayose_table_*.tsv（docs/nayose.md の第 3 節）
set define off
set sqlblanklines on

delete from nayose_corp_variant;
delete from nayose_corp;
delete from nayose_kana;
delete from nayose_kanji;
delete from nayose_compat;
commit;

declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(65281, 'wide', '0021');
    c(65282, 'wide', '0022');
    c(65283, 'wide', '0023');
    c(65284, 'wide', '0024');
    c(65285, 'wide', '0025');
    c(65286, 'wide', '0026');
    c(65287, 'wide', '0027');
    c(65288, 'wide', '0028');
    c(65289, 'wide', '0029');
    c(65290, 'wide', '002A');
    c(65291, 'wide', '002B');
    c(65292, 'wide', '002C');
    c(65293, 'wide', '002D');
    c(65294, 'wide', '002E');
    c(65295, 'wide', '002F');
    c(65296, 'wide', '0030');
    c(65297, 'wide', '0031');
    c(65298, 'wide', '0032');
    c(65299, 'wide', '0033');
    c(65300, 'wide', '0034');
    c(65301, 'wide', '0035');
    c(65302, 'wide', '0036');
    c(65303, 'wide', '0037');
    c(65304, 'wide', '0038');
    c(65305, 'wide', '0039');
    c(65306, 'wide', '003A');
    c(65307, 'wide', '003B');
    c(65308, 'wide', '003C');
    c(65309, 'wide', '003D');
    c(65310, 'wide', '003E');
    c(65311, 'wide', '003F');
    c(65312, 'wide', '0040');
    c(65313, 'wide', '0041');
    c(65314, 'wide', '0042');
    c(65315, 'wide', '0043');
    c(65316, 'wide', '0044');
    c(65317, 'wide', '0045');
    c(65318, 'wide', '0046');
    c(65319, 'wide', '0047');
    c(65320, 'wide', '0048');
    c(65321, 'wide', '0049');
    c(65322, 'wide', '004A');
    c(65323, 'wide', '004B');
    c(65324, 'wide', '004C');
    c(65325, 'wide', '004D');
    c(65326, 'wide', '004E');
    c(65327, 'wide', '004F');
    c(65328, 'wide', '0050');
    c(65329, 'wide', '0051');
    c(65330, 'wide', '0052');
    c(65331, 'wide', '0053');
    c(65332, 'wide', '0054');
    c(65333, 'wide', '0055');
    c(65334, 'wide', '0056');
    c(65335, 'wide', '0057');
    c(65336, 'wide', '0058');
    c(65337, 'wide', '0059');
    c(65338, 'wide', '005A');
    c(65339, 'wide', '005B');
    c(65340, 'wide', '005C');
    c(65341, 'wide', '005D');
    c(65342, 'wide', '005E');
    c(65343, 'wide', '005F');
    c(65344, 'wide', '0060');
    c(65345, 'wide', '0061');
    c(65346, 'wide', '0062');
    c(65347, 'wide', '0063');
    c(65348, 'wide', '0064');
    c(65349, 'wide', '0065');
    c(65350, 'wide', '0066');
    c(65351, 'wide', '0067');
    c(65352, 'wide', '0068');
    c(65353, 'wide', '0069');
    c(65354, 'wide', '006A');
    c(65355, 'wide', '006B');
    c(65356, 'wide', '006C');
    c(65357, 'wide', '006D');
    c(65358, 'wide', '006E');
    c(65359, 'wide', '006F');
    c(65360, 'wide', '0070');
    c(65361, 'wide', '0071');
    c(65362, 'wide', '0072');
    c(65363, 'wide', '0073');
    c(65364, 'wide', '0074');
    c(65365, 'wide', '0075');
    c(65366, 'wide', '0076');
    c(65367, 'wide', '0077');
    c(65368, 'wide', '0078');
    c(65369, 'wide', '0079');
    c(65370, 'wide', '007A');
    c(65371, 'wide', '007B');
    c(65372, 'wide', '007C');
    c(65373, 'wide', '007D');
    c(65374, 'wide', '007E');
    c(65504, 'wide', '00A2');
    c(65505, 'wide', '00A3');
    c(65506, 'wide', '00AC');
    c(65507, 'wide', '00AF');
    c(65508, 'wide', '00A6');
    c(65509, 'wide', '00A5');
    c(65510, 'wide', '20A9');
    c(12288, 'wide', '0020');
    c(65377, 'narrow', '3002');
    c(65378, 'narrow', '300C');
    c(65379, 'narrow', '300D');
    c(65380, 'narrow', '3001');
    c(65381, 'narrow', '30FB');
    c(65382, 'narrow', '30F2');
    c(65383, 'narrow', '30A1');
    c(65384, 'narrow', '30A3');
    c(65385, 'narrow', '30A5');
    c(65386, 'narrow', '30A7');
    c(65387, 'narrow', '30A9');
    c(65388, 'narrow', '30E3');
    c(65389, 'narrow', '30E5');
    c(65390, 'narrow', '30E7');
    c(65391, 'narrow', '30C3');
    c(65392, 'narrow', '30FC');
    c(65393, 'narrow', '30A2');
    c(65394, 'narrow', '30A4');
    c(65395, 'narrow', '30A6');
    c(65396, 'narrow', '30A8');
    c(65397, 'narrow', '30AA');
    c(65398, 'narrow', '30AB');
    c(65399, 'narrow', '30AD');
    c(65400, 'narrow', '30AF');
    c(65401, 'narrow', '30B1');
    c(65402, 'narrow', '30B3');
    c(65403, 'narrow', '30B5');
    c(65404, 'narrow', '30B7');
    c(65405, 'narrow', '30B9');
    c(65406, 'narrow', '30BB');
    c(65407, 'narrow', '30BD');
    c(65408, 'narrow', '30BF');
    c(65409, 'narrow', '30C1');
    c(65410, 'narrow', '30C4');
    c(65411, 'narrow', '30C6');
    c(65412, 'narrow', '30C8');
    c(65413, 'narrow', '30CA');
    c(65414, 'narrow', '30CB');
    c(65415, 'narrow', '30CC');
    c(65416, 'narrow', '30CD');
    c(65417, 'narrow', '30CE');
    c(65418, 'narrow', '30CF');
    c(65419, 'narrow', '30D2');
    c(65420, 'narrow', '30D5');
    c(65421, 'narrow', '30D8');
    c(65422, 'narrow', '30DB');
    c(65423, 'narrow', '30DE');
    c(65424, 'narrow', '30DF');
    c(65425, 'narrow', '30E0');
    c(65426, 'narrow', '30E1');
    c(65427, 'narrow', '30E2');
    c(65428, 'narrow', '30E4');
    c(65429, 'narrow', '30E6');
    c(65430, 'narrow', '30E8');
    c(65431, 'narrow', '30E9');
    c(65432, 'narrow', '30EA');
    c(65433, 'narrow', '30EB');
    c(65434, 'narrow', '30EC');
    c(65435, 'narrow', '30ED');
    c(65436, 'narrow', '30EF');
    c(65437, 'narrow', '30F3');
    c(65438, 'narrow', '309B');
    c(65439, 'narrow', '309C');
    c(65512, 'narrow', '2502');
    c(65513, 'narrow', '2190');
    c(65514, 'narrow', '2191');
    c(65515, 'narrow', '2192');
    c(65516, 'narrow', '2193');
    c(65517, 'narrow', '25A0');
    c(65518, 'narrow', '25CB');
    c(12460, 'compose', '30AB 3099');
    c(12462, 'compose', '30AD 3099');
    c(12464, 'compose', '30AF 3099');
    c(12466, 'compose', '30B1 3099');
    c(12468, 'compose', '30B3 3099');
    c(12470, 'compose', '30B5 3099');
    c(12472, 'compose', '30B7 3099');
    c(12474, 'compose', '30B9 3099');
    c(12476, 'compose', '30BB 3099');
    c(12478, 'compose', '30BD 3099');
    c(12480, 'compose', '30BF 3099');
    c(12482, 'compose', '30C1 3099');
    c(12485, 'compose', '30C4 3099');
    c(12487, 'compose', '30C6 3099');
    c(12489, 'compose', '30C8 3099');
    c(12496, 'compose', '30CF 3099');
    c(12497, 'compose', '30CF 309A');
    c(12499, 'compose', '30D2 3099');
    c(12500, 'compose', '30D2 309A');
    c(12502, 'compose', '30D5 3099');
    c(12503, 'compose', '30D5 309A');
    c(12505, 'compose', '30D8 3099');
    c(12506, 'compose', '30D8 309A');
    c(12508, 'compose', '30DB 3099');
    c(12509, 'compose', '30DB 309A');
    c(12532, 'compose', '30A6 3099');
    c(12535, 'compose', '30EF 3099');
    c(12536, 'compose', '30F0 3099');
    c(12537, 'compose', '30F1 3099');
    c(12538, 'compose', '30F2 3099');
    c(12542, 'compose', '30FD 3099');
    c(160, 'space', '0020');
    c(178, 'super', '0032');
    c(179, 'super', '0033');
    c(185, 'super', '0031');
    c(8192, 'space', '0020');
    c(8193, 'space', '0020');
    c(8194, 'space', '0020');
    c(8195, 'space', '0020');
    c(8196, 'space', '0020');
    c(8197, 'space', '0020');
    c(8198, 'space', '0020');
    c(8200, 'space', '0020');
    c(8201, 'space', '0020');
    c(8202, 'space', '0020');
    c(8228, 'compat', '002E');
    c(8229, 'compat', '002E 002E');
    c(8230, 'compat', '002E 002E 002E');
    c(8239, 'space', '0020');
    c(8252, 'compat', '0021 0021');
    c(8263, 'compat', '003F 003F');
    c(8264, 'compat', '003F 0021');
    c(8265, 'compat', '0021 003F');
    c(8287, 'space', '0020');
    c(8304, 'super', '0030');
    c(8308, 'super', '0034');
    c(8309, 'super', '0035');
    c(8310, 'super', '0036');
    c(8311, 'super', '0037');
    c(8312, 'super', '0038');
    c(8313, 'super', '0039');
    c(8320, 'sub', '0030');
    c(8321, 'sub', '0031');
    c(8322, 'sub', '0032');
    c(8323, 'sub', '0033');
    c(8324, 'sub', '0034');
    c(8325, 'sub', '0035');
    c(8326, 'sub', '0036');
    c(8327, 'sub', '0037');
    c(8328, 'sub', '0038');
    c(8329, 'sub', '0039');
    c(8448, 'compat', '0061 002F 0063');
    c(8449, 'compat', '0061 002F 0073');
    c(8451, 'compat', '00B0 0043');
    c(8453, 'compat', '0063 002F 006F');
    c(8454, 'compat', '0063 002F 0075');
    c(8455, 'compat', '0190');
    c(8457, 'compat', '00B0 0046');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(8470, 'compat', '004E 006F');
    c(8481, 'compat', '0054 0045 004C');
    c(8486, 'canon', '03A9');
    c(8490, 'canon', '004B');
    c(8491, 'canon', '00C5');
    c(8501, 'compat', '05D0');
    c(8502, 'compat', '05D1');
    c(8503, 'compat', '05D2');
    c(8504, 'compat', '05D3');
    c(8507, 'compat', '0046 0041 0058');
    c(8544, 'compat', '0049');
    c(8545, 'compat', '0049 0049');
    c(8546, 'compat', '0049 0049 0049');
    c(8547, 'compat', '0049 0056');
    c(8548, 'compat', '0056');
    c(8549, 'compat', '0056 0049');
    c(8550, 'compat', '0056 0049 0049');
    c(8551, 'compat', '0056 0049 0049 0049');
    c(8552, 'compat', '0049 0058');
    c(8553, 'compat', '0058');
    c(8554, 'compat', '0058 0049');
    c(8555, 'compat', '0058 0049 0049');
    c(8556, 'compat', '004C');
    c(8557, 'compat', '0043');
    c(8558, 'compat', '0044');
    c(8559, 'compat', '004D');
    c(8560, 'compat', '0069');
    c(8561, 'compat', '0069 0069');
    c(8562, 'compat', '0069 0069 0069');
    c(8563, 'compat', '0069 0076');
    c(8564, 'compat', '0076');
    c(8565, 'compat', '0076 0069');
    c(8566, 'compat', '0076 0069 0069');
    c(8567, 'compat', '0076 0069 0069 0069');
    c(8568, 'compat', '0069 0078');
    c(8569, 'compat', '0078');
    c(8570, 'compat', '0078 0069');
    c(8571, 'compat', '0078 0069 0069');
    c(8572, 'compat', '006C');
    c(8573, 'compat', '0063');
    c(8574, 'compat', '0064');
    c(8575, 'compat', '006D');
    c(9312, 'circle', '0031');
    c(9313, 'circle', '0032');
    c(9314, 'circle', '0033');
    c(9315, 'circle', '0034');
    c(9316, 'circle', '0035');
    c(9317, 'circle', '0036');
    c(9318, 'circle', '0037');
    c(9319, 'circle', '0038');
    c(9320, 'circle', '0039');
    c(9321, 'circle', '0031 0030');
    c(9322, 'circle', '0031 0031');
    c(9323, 'circle', '0031 0032');
    c(9324, 'circle', '0031 0033');
    c(9325, 'circle', '0031 0034');
    c(9326, 'circle', '0031 0035');
    c(9327, 'circle', '0031 0036');
    c(9328, 'circle', '0031 0037');
    c(9329, 'circle', '0031 0038');
    c(9330, 'circle', '0031 0039');
    c(9331, 'circle', '0032 0030');
    c(9332, 'compat', '0028 0031 0029');
    c(9333, 'compat', '0028 0032 0029');
    c(9334, 'compat', '0028 0033 0029');
    c(9335, 'compat', '0028 0034 0029');
    c(9336, 'compat', '0028 0035 0029');
    c(9337, 'compat', '0028 0036 0029');
    c(9338, 'compat', '0028 0037 0029');
    c(9339, 'compat', '0028 0038 0029');
    c(9340, 'compat', '0028 0039 0029');
    c(9341, 'compat', '0028 0031 0030 0029');
    c(9342, 'compat', '0028 0031 0031 0029');
    c(9343, 'compat', '0028 0031 0032 0029');
    c(9344, 'compat', '0028 0031 0033 0029');
    c(9345, 'compat', '0028 0031 0034 0029');
    c(9346, 'compat', '0028 0031 0035 0029');
    c(9347, 'compat', '0028 0031 0036 0029');
    c(9348, 'compat', '0028 0031 0037 0029');
    c(9349, 'compat', '0028 0031 0038 0029');
    c(9350, 'compat', '0028 0031 0039 0029');
    c(9351, 'compat', '0028 0032 0030 0029');
    c(9352, 'compat', '0031 002E');
    c(9353, 'compat', '0032 002E');
    c(9354, 'compat', '0033 002E');
    c(9355, 'compat', '0034 002E');
    c(9356, 'compat', '0035 002E');
    c(9357, 'compat', '0036 002E');
    c(9358, 'compat', '0037 002E');
    c(9359, 'compat', '0038 002E');
    c(9360, 'compat', '0039 002E');
    c(9361, 'compat', '0031 0030 002E');
    c(9362, 'compat', '0031 0031 002E');
    c(9363, 'compat', '0031 0032 002E');
    c(9364, 'compat', '0031 0033 002E');
    c(9365, 'compat', '0031 0034 002E');
    c(9366, 'compat', '0031 0035 002E');
    c(9367, 'compat', '0031 0036 002E');
    c(9368, 'compat', '0031 0037 002E');
    c(9369, 'compat', '0031 0038 002E');
    c(9370, 'compat', '0031 0039 002E');
    c(9371, 'compat', '0032 0030 002E');
    c(9372, 'compat', '0028 0061 0029');
    c(9373, 'compat', '0028 0062 0029');
    c(9374, 'compat', '0028 0063 0029');
    c(9375, 'compat', '0028 0064 0029');
    c(9376, 'compat', '0028 0065 0029');
    c(9377, 'compat', '0028 0066 0029');
    c(9378, 'compat', '0028 0067 0029');
    c(9379, 'compat', '0028 0068 0029');
    c(9380, 'compat', '0028 0069 0029');
    c(9381, 'compat', '0028 006A 0029');
    c(9382, 'compat', '0028 006B 0029');
    c(9383, 'compat', '0028 006C 0029');
    c(9384, 'compat', '0028 006D 0029');
    c(9385, 'compat', '0028 006E 0029');
    c(9386, 'compat', '0028 006F 0029');
    c(9387, 'compat', '0028 0070 0029');
    c(9388, 'compat', '0028 0071 0029');
    c(9389, 'compat', '0028 0072 0029');
    c(9390, 'compat', '0028 0073 0029');
    c(9391, 'compat', '0028 0074 0029');
    c(9392, 'compat', '0028 0075 0029');
    c(9393, 'compat', '0028 0076 0029');
    c(9394, 'compat', '0028 0077 0029');
    c(9395, 'compat', '0028 0078 0029');
    c(9396, 'compat', '0028 0079 0029');
    c(9397, 'compat', '0028 007A 0029');
    c(9398, 'circle', '0041');
    c(9399, 'circle', '0042');
    c(9400, 'circle', '0043');
    c(9401, 'circle', '0044');
    c(9402, 'circle', '0045');
    c(9403, 'circle', '0046');
    c(9404, 'circle', '0047');
    c(9405, 'circle', '0048');
    c(9406, 'circle', '0049');
    c(9407, 'circle', '004A');
    c(9408, 'circle', '004B');
    c(9409, 'circle', '004C');
    c(9410, 'circle', '004D');
    c(9411, 'circle', '004E');
    c(9412, 'circle', '004F');
    c(9413, 'circle', '0050');
    c(9414, 'circle', '0051');
    c(9415, 'circle', '0052');
    c(9416, 'circle', '0053');
    c(9417, 'circle', '0054');
    c(9418, 'circle', '0055');
    c(9419, 'circle', '0056');
    c(9420, 'circle', '0057');
    c(9421, 'circle', '0058');
    c(9422, 'circle', '0059');
    c(9423, 'circle', '005A');
    c(9424, 'circle', '0061');
    c(9425, 'circle', '0062');
    c(9426, 'circle', '0063');
    c(9427, 'circle', '0064');
    c(9428, 'circle', '0065');
    c(9429, 'circle', '0066');
    c(9430, 'circle', '0067');
    c(9431, 'circle', '0068');
    c(9432, 'circle', '0069');
    c(9433, 'circle', '006A');
    c(9434, 'circle', '006B');
    c(9435, 'circle', '006C');
    c(9436, 'circle', '006D');
    c(9437, 'circle', '006E');
    c(9438, 'circle', '006F');
    c(9439, 'circle', '0070');
    c(9440, 'circle', '0071');
    c(9441, 'circle', '0072');
    c(9442, 'circle', '0073');
    c(9443, 'circle', '0074');
    c(9444, 'circle', '0075');
    c(9445, 'circle', '0076');
    c(9446, 'circle', '0077');
    c(9447, 'circle', '0078');
    c(9448, 'circle', '0079');
    c(9449, 'circle', '007A');
    c(9450, 'circle', '0030');
    c(11935, 'radical', '6BCD');
    c(12019, 'radical', '9F9F');
    c(12032, 'radical', '4E00');
    c(12033, 'radical', '4E28');
    c(12034, 'radical', '4E36');
    c(12035, 'radical', '4E3F');
    c(12036, 'radical', '4E59');
    c(12037, 'radical', '4E85');
    c(12038, 'radical', '4E8C');
    c(12039, 'radical', '4EA0');
    c(12040, 'radical', '4EBA');
    c(12041, 'radical', '513F');
    c(12042, 'radical', '5165');
    c(12043, 'radical', '516B');
    c(12044, 'radical', '5182');
    c(12045, 'radical', '5196');
    c(12046, 'radical', '51AB');
    c(12047, 'radical', '51E0');
    c(12048, 'radical', '51F5');
    c(12049, 'radical', '5200');
    c(12050, 'radical', '529B');
    c(12051, 'radical', '52F9');
    c(12052, 'radical', '5315');
    c(12053, 'radical', '531A');
    c(12054, 'radical', '5338');
    c(12055, 'radical', '5341');
    c(12056, 'radical', '535C');
    c(12057, 'radical', '5369');
    c(12058, 'radical', '5382');
    c(12059, 'radical', '53B6');
    c(12060, 'radical', '53C8');
    c(12061, 'radical', '53E3');
    c(12062, 'radical', '56D7');
    c(12063, 'radical', '571F');
    c(12064, 'radical', '58EB');
    c(12065, 'radical', '5902');
    c(12066, 'radical', '590A');
    c(12067, 'radical', '5915');
    c(12068, 'radical', '5927');
    c(12069, 'radical', '5973');
    c(12070, 'radical', '5B50');
    c(12071, 'radical', '5B80');
    c(12072, 'radical', '5BF8');
    c(12073, 'radical', '5C0F');
    c(12074, 'radical', '5C22');
    c(12075, 'radical', '5C38');
    c(12076, 'radical', '5C6E');
    c(12077, 'radical', '5C71');
    c(12078, 'radical', '5DDB');
    c(12079, 'radical', '5DE5');
    c(12080, 'radical', '5DF1');
    c(12081, 'radical', '5DFE');
    c(12082, 'radical', '5E72');
    c(12083, 'radical', '5E7A');
    c(12084, 'radical', '5E7F');
    c(12085, 'radical', '5EF4');
    c(12086, 'radical', '5EFE');
    c(12087, 'radical', '5F0B');
    c(12088, 'radical', '5F13');
    c(12089, 'radical', '5F50');
    c(12090, 'radical', '5F61');
    c(12091, 'radical', '5F73');
    c(12092, 'radical', '5FC3');
    c(12093, 'radical', '6208');
    c(12094, 'radical', '6236');
    c(12095, 'radical', '624B');
    c(12096, 'radical', '652F');
    c(12097, 'radical', '6534');
    c(12098, 'radical', '6587');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(12099, 'radical', '6597');
    c(12100, 'radical', '65A4');
    c(12101, 'radical', '65B9');
    c(12102, 'radical', '65E0');
    c(12103, 'radical', '65E5');
    c(12104, 'radical', '66F0');
    c(12105, 'radical', '6708');
    c(12106, 'radical', '6728');
    c(12107, 'radical', '6B20');
    c(12108, 'radical', '6B62');
    c(12109, 'radical', '6B79');
    c(12110, 'radical', '6BB3');
    c(12111, 'radical', '6BCB');
    c(12112, 'radical', '6BD4');
    c(12113, 'radical', '6BDB');
    c(12114, 'radical', '6C0F');
    c(12115, 'radical', '6C14');
    c(12116, 'radical', '6C34');
    c(12117, 'radical', '706B');
    c(12118, 'radical', '722A');
    c(12119, 'radical', '7236');
    c(12120, 'radical', '723B');
    c(12121, 'radical', '723F');
    c(12122, 'radical', '7247');
    c(12123, 'radical', '7259');
    c(12124, 'radical', '725B');
    c(12125, 'radical', '72AC');
    c(12126, 'radical', '7384');
    c(12127, 'radical', '7389');
    c(12128, 'radical', '74DC');
    c(12129, 'radical', '74E6');
    c(12130, 'radical', '7518');
    c(12131, 'radical', '751F');
    c(12132, 'radical', '7528');
    c(12133, 'radical', '7530');
    c(12134, 'radical', '758B');
    c(12135, 'radical', '7592');
    c(12136, 'radical', '7676');
    c(12137, 'radical', '767D');
    c(12138, 'radical', '76AE');
    c(12139, 'radical', '76BF');
    c(12140, 'radical', '76EE');
    c(12141, 'radical', '77DB');
    c(12142, 'radical', '77E2');
    c(12143, 'radical', '77F3');
    c(12144, 'radical', '793A');
    c(12145, 'radical', '79B8');
    c(12146, 'radical', '79BE');
    c(12147, 'radical', '7A74');
    c(12148, 'radical', '7ACB');
    c(12149, 'radical', '7AF9');
    c(12150, 'radical', '7C73');
    c(12151, 'radical', '7CF8');
    c(12152, 'radical', '7F36');
    c(12153, 'radical', '7F51');
    c(12154, 'radical', '7F8A');
    c(12155, 'radical', '7FBD');
    c(12156, 'radical', '8001');
    c(12157, 'radical', '800C');
    c(12158, 'radical', '8012');
    c(12159, 'radical', '8033');
    c(12160, 'radical', '807F');
    c(12161, 'radical', '8089');
    c(12162, 'radical', '81E3');
    c(12163, 'radical', '81EA');
    c(12164, 'radical', '81F3');
    c(12165, 'radical', '81FC');
    c(12166, 'radical', '820C');
    c(12167, 'radical', '821B');
    c(12168, 'radical', '821F');
    c(12169, 'radical', '826E');
    c(12170, 'radical', '8272');
    c(12171, 'radical', '8278');
    c(12172, 'radical', '864D');
    c(12173, 'radical', '866B');
    c(12174, 'radical', '8840');
    c(12175, 'radical', '884C');
    c(12176, 'radical', '8863');
    c(12177, 'radical', '897E');
    c(12178, 'radical', '898B');
    c(12179, 'radical', '89D2');
    c(12180, 'radical', '8A00');
    c(12181, 'radical', '8C37');
    c(12182, 'radical', '8C46');
    c(12183, 'radical', '8C55');
    c(12184, 'radical', '8C78');
    c(12185, 'radical', '8C9D');
    c(12186, 'radical', '8D64');
    c(12187, 'radical', '8D70');
    c(12188, 'radical', '8DB3');
    c(12189, 'radical', '8EAB');
    c(12190, 'radical', '8ECA');
    c(12191, 'radical', '8F9B');
    c(12192, 'radical', '8FB0');
    c(12193, 'radical', '8FB5');
    c(12194, 'radical', '9091');
    c(12195, 'radical', '9149');
    c(12196, 'radical', '91C6');
    c(12197, 'radical', '91CC');
    c(12198, 'radical', '91D1');
    c(12199, 'radical', '9577');
    c(12200, 'radical', '9580');
    c(12201, 'radical', '961C');
    c(12202, 'radical', '96B6');
    c(12203, 'radical', '96B9');
    c(12204, 'radical', '96E8');
    c(12205, 'radical', '9751');
    c(12206, 'radical', '975E');
    c(12207, 'radical', '9762');
    c(12208, 'radical', '9769');
    c(12209, 'radical', '97CB');
    c(12210, 'radical', '97ED');
    c(12211, 'radical', '97F3');
    c(12212, 'radical', '9801');
    c(12213, 'radical', '98A8');
    c(12214, 'radical', '98DB');
    c(12215, 'radical', '98DF');
    c(12216, 'radical', '9996');
    c(12217, 'radical', '9999');
    c(12218, 'radical', '99AC');
    c(12219, 'radical', '9AA8');
    c(12220, 'radical', '9AD8');
    c(12221, 'radical', '9ADF');
    c(12222, 'radical', '9B25');
    c(12223, 'radical', '9B2F');
    c(12224, 'radical', '9B32');
    c(12225, 'radical', '9B3C');
    c(12226, 'radical', '9B5A');
    c(12227, 'radical', '9CE5');
    c(12228, 'radical', '9E75');
    c(12229, 'radical', '9E7F');
    c(12230, 'radical', '9EA5');
    c(12231, 'radical', '9EBB');
    c(12232, 'radical', '9EC3');
    c(12233, 'radical', '9ECD');
    c(12234, 'radical', '9ED1');
    c(12235, 'radical', '9EF9');
    c(12236, 'radical', '9EFD');
    c(12237, 'radical', '9F0E');
    c(12238, 'radical', '9F13');
    c(12239, 'radical', '9F20');
    c(12240, 'radical', '9F3B');
    c(12241, 'radical', '9F4A');
    c(12242, 'radical', '9F52');
    c(12243, 'radical', '9F8D');
    c(12244, 'radical', '9F9C');
    c(12245, 'radical', '9FA0');
    c(12342, 'compat', '3012');
    c(12344, 'compat', '5341');
    c(12345, 'compat', '5344');
    c(12346, 'compat', '5345');
    c(12832, 'compat', '0028 4E00 0029');
    c(12833, 'compat', '0028 4E8C 0029');
    c(12834, 'compat', '0028 4E09 0029');
    c(12835, 'compat', '0028 56DB 0029');
    c(12836, 'compat', '0028 4E94 0029');
    c(12837, 'compat', '0028 516D 0029');
    c(12838, 'compat', '0028 4E03 0029');
    c(12839, 'compat', '0028 516B 0029');
    c(12840, 'compat', '0028 4E5D 0029');
    c(12841, 'compat', '0028 5341 0029');
    c(12842, 'compat', '0028 6708 0029');
    c(12843, 'compat', '0028 706B 0029');
    c(12844, 'compat', '0028 6C34 0029');
    c(12845, 'compat', '0028 6728 0029');
    c(12846, 'compat', '0028 91D1 0029');
    c(12847, 'compat', '0028 571F 0029');
    c(12848, 'compat', '0028 65E5 0029');
    c(12849, 'compat', '0028 682A 0029');
    c(12850, 'compat', '0028 6709 0029');
    c(12851, 'compat', '0028 793E 0029');
    c(12852, 'compat', '0028 540D 0029');
    c(12853, 'compat', '0028 7279 0029');
    c(12854, 'compat', '0028 8CA1 0029');
    c(12855, 'compat', '0028 795D 0029');
    c(12856, 'compat', '0028 52B4 0029');
    c(12857, 'compat', '0028 4EE3 0029');
    c(12858, 'compat', '0028 547C 0029');
    c(12859, 'compat', '0028 5B66 0029');
    c(12860, 'compat', '0028 76E3 0029');
    c(12861, 'compat', '0028 4F01 0029');
    c(12862, 'compat', '0028 8CC7 0029');
    c(12863, 'compat', '0028 5354 0029');
    c(12864, 'compat', '0028 796D 0029');
    c(12865, 'compat', '0028 4F11 0029');
    c(12866, 'compat', '0028 81EA 0029');
    c(12867, 'compat', '0028 81F3 0029');
    c(12868, 'circle', '554F');
    c(12869, 'circle', '5E7C');
    c(12870, 'circle', '6587');
    c(12871, 'circle', '7B8F');
    c(12880, 'square', '0050 0054 0045');
    c(12881, 'circle', '0032 0031');
    c(12882, 'circle', '0032 0032');
    c(12883, 'circle', '0032 0033');
    c(12884, 'circle', '0032 0034');
    c(12885, 'circle', '0032 0035');
    c(12886, 'circle', '0032 0036');
    c(12887, 'circle', '0032 0037');
    c(12888, 'circle', '0032 0038');
    c(12889, 'circle', '0032 0039');
    c(12890, 'circle', '0033 0030');
    c(12891, 'circle', '0033 0031');
    c(12892, 'circle', '0033 0032');
    c(12893, 'circle', '0033 0033');
    c(12894, 'circle', '0033 0034');
    c(12895, 'circle', '0033 0035');
    c(12928, 'circle', '4E00');
    c(12929, 'circle', '4E8C');
    c(12930, 'circle', '4E09');
    c(12931, 'circle', '56DB');
    c(12932, 'circle', '4E94');
    c(12933, 'circle', '516D');
    c(12934, 'circle', '4E03');
    c(12935, 'circle', '516B');
    c(12936, 'circle', '4E5D');
    c(12937, 'circle', '5341');
    c(12938, 'circle', '6708');
    c(12939, 'circle', '706B');
    c(12940, 'circle', '6C34');
    c(12941, 'circle', '6728');
    c(12942, 'circle', '91D1');
    c(12943, 'circle', '571F');
    c(12944, 'circle', '65E5');
    c(12945, 'circle', '682A');
    c(12946, 'circle', '6709');
    c(12947, 'circle', '793E');
    c(12948, 'circle', '540D');
    c(12949, 'circle', '7279');
    c(12950, 'circle', '8CA1');
    c(12951, 'circle', '795D');
    c(12952, 'circle', '52B4');
    c(12953, 'circle', '79D8');
    c(12954, 'circle', '7537');
    c(12955, 'circle', '5973');
    c(12956, 'circle', '9069');
    c(12957, 'circle', '512A');
    c(12958, 'circle', '5370');
    c(12959, 'circle', '6CE8');
    c(12960, 'circle', '9805');
    c(12961, 'circle', '4F11');
    c(12962, 'circle', '5199');
    c(12963, 'circle', '6B63');
    c(12964, 'circle', '4E0A');
    c(12965, 'circle', '4E2D');
    c(12966, 'circle', '4E0B');
    c(12967, 'circle', '5DE6');
    c(12968, 'circle', '53F3');
    c(12969, 'circle', '533B');
    c(12970, 'circle', '5B97');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(12971, 'circle', '5B66');
    c(12972, 'circle', '76E3');
    c(12973, 'circle', '4F01');
    c(12974, 'circle', '8CC7');
    c(12975, 'circle', '5354');
    c(12976, 'circle', '591C');
    c(12977, 'circle', '0033 0036');
    c(12978, 'circle', '0033 0037');
    c(12979, 'circle', '0033 0038');
    c(12980, 'circle', '0033 0039');
    c(12981, 'circle', '0034 0030');
    c(12982, 'circle', '0034 0031');
    c(12983, 'circle', '0034 0032');
    c(12984, 'circle', '0034 0033');
    c(12985, 'circle', '0034 0034');
    c(12986, 'circle', '0034 0035');
    c(12987, 'circle', '0034 0036');
    c(12988, 'circle', '0034 0037');
    c(12989, 'circle', '0034 0038');
    c(12990, 'circle', '0034 0039');
    c(12991, 'circle', '0035 0030');
    c(12992, 'compat', '0031 6708');
    c(12993, 'compat', '0032 6708');
    c(12994, 'compat', '0033 6708');
    c(12995, 'compat', '0034 6708');
    c(12996, 'compat', '0035 6708');
    c(12997, 'compat', '0036 6708');
    c(12998, 'compat', '0037 6708');
    c(12999, 'compat', '0038 6708');
    c(13000, 'compat', '0039 6708');
    c(13001, 'compat', '0031 0030 6708');
    c(13002, 'compat', '0031 0031 6708');
    c(13003, 'compat', '0031 0032 6708');
    c(13004, 'square', '0048 0067');
    c(13005, 'square', '0065 0072 0067');
    c(13006, 'square', '0065 0056');
    c(13007, 'square', '004C 0054 0044');
    c(13008, 'circle', '30A2');
    c(13009, 'circle', '30A4');
    c(13010, 'circle', '30A6');
    c(13011, 'circle', '30A8');
    c(13012, 'circle', '30AA');
    c(13013, 'circle', '30AB');
    c(13014, 'circle', '30AD');
    c(13015, 'circle', '30AF');
    c(13016, 'circle', '30B1');
    c(13017, 'circle', '30B3');
    c(13018, 'circle', '30B5');
    c(13019, 'circle', '30B7');
    c(13020, 'circle', '30B9');
    c(13021, 'circle', '30BB');
    c(13022, 'circle', '30BD');
    c(13023, 'circle', '30BF');
    c(13024, 'circle', '30C1');
    c(13025, 'circle', '30C4');
    c(13026, 'circle', '30C6');
    c(13027, 'circle', '30C8');
    c(13028, 'circle', '30CA');
    c(13029, 'circle', '30CB');
    c(13030, 'circle', '30CC');
    c(13031, 'circle', '30CD');
    c(13032, 'circle', '30CE');
    c(13033, 'circle', '30CF');
    c(13034, 'circle', '30D2');
    c(13035, 'circle', '30D5');
    c(13036, 'circle', '30D8');
    c(13037, 'circle', '30DB');
    c(13038, 'circle', '30DE');
    c(13039, 'circle', '30DF');
    c(13040, 'circle', '30E0');
    c(13041, 'circle', '30E1');
    c(13042, 'circle', '30E2');
    c(13043, 'circle', '30E4');
    c(13044, 'circle', '30E6');
    c(13045, 'circle', '30E8');
    c(13046, 'circle', '30E9');
    c(13047, 'circle', '30EA');
    c(13048, 'circle', '30EB');
    c(13049, 'circle', '30EC');
    c(13050, 'circle', '30ED');
    c(13051, 'circle', '30EF');
    c(13052, 'circle', '30F0');
    c(13053, 'circle', '30F1');
    c(13054, 'circle', '30F2');
    c(13055, 'square', '4EE4 548C');
    c(13056, 'square', '30A2 30D1 30FC 30C8');
    c(13057, 'square', '30A2 30EB 30D5 30A1');
    c(13058, 'square', '30A2 30F3 30DA 30A2');
    c(13059, 'square', '30A2 30FC 30EB');
    c(13060, 'square', '30A4 30CB 30F3 30B0');
    c(13061, 'square', '30A4 30F3 30C1');
    c(13062, 'square', '30A6 30A9 30F3');
    c(13063, 'square', '30A8 30B9 30AF 30FC 30C9');
    c(13064, 'square', '30A8 30FC 30AB 30FC');
    c(13065, 'square', '30AA 30F3 30B9');
    c(13066, 'square', '30AA 30FC 30E0');
    c(13067, 'square', '30AB 30A4 30EA');
    c(13068, 'square', '30AB 30E9 30C3 30C8');
    c(13069, 'square', '30AB 30ED 30EA 30FC');
    c(13070, 'square', '30AC 30ED 30F3');
    c(13071, 'square', '30AC 30F3 30DE');
    c(13072, 'square', '30AE 30AC');
    c(13073, 'square', '30AE 30CB 30FC');
    c(13074, 'square', '30AD 30E5 30EA 30FC');
    c(13075, 'square', '30AE 30EB 30C0 30FC');
    c(13076, 'square', '30AD 30ED');
    c(13077, 'square', '30AD 30ED 30B0 30E9 30E0');
    c(13078, 'square', '30AD 30ED 30E1 30FC 30C8 30EB');
    c(13079, 'square', '30AD 30ED 30EF 30C3 30C8');
    c(13080, 'square', '30B0 30E9 30E0');
    c(13081, 'square', '30B0 30E9 30E0 30C8 30F3');
    c(13082, 'square', '30AF 30EB 30BC 30A4 30ED');
    c(13083, 'square', '30AF 30ED 30FC 30CD');
    c(13084, 'square', '30B1 30FC 30B9');
    c(13085, 'square', '30B3 30EB 30CA');
    c(13086, 'square', '30B3 30FC 30DD');
    c(13087, 'square', '30B5 30A4 30AF 30EB');
    c(13088, 'square', '30B5 30F3 30C1 30FC 30E0');
    c(13089, 'square', '30B7 30EA 30F3 30B0');
    c(13090, 'square', '30BB 30F3 30C1');
    c(13091, 'square', '30BB 30F3 30C8');
    c(13092, 'square', '30C0 30FC 30B9');
    c(13093, 'square', '30C7 30B7');
    c(13094, 'square', '30C9 30EB');
    c(13095, 'square', '30C8 30F3');
    c(13096, 'square', '30CA 30CE');
    c(13097, 'square', '30CE 30C3 30C8');
    c(13098, 'square', '30CF 30A4 30C4');
    c(13099, 'square', '30D1 30FC 30BB 30F3 30C8');
    c(13100, 'square', '30D1 30FC 30C4');
    c(13101, 'square', '30D0 30FC 30EC 30EB');
    c(13102, 'square', '30D4 30A2 30B9 30C8 30EB');
    c(13103, 'square', '30D4 30AF 30EB');
    c(13104, 'square', '30D4 30B3');
    c(13105, 'square', '30D3 30EB');
    c(13106, 'square', '30D5 30A1 30E9 30C3 30C9');
    c(13107, 'square', '30D5 30A3 30FC 30C8');
    c(13108, 'square', '30D6 30C3 30B7 30A7 30EB');
    c(13109, 'square', '30D5 30E9 30F3');
    c(13110, 'square', '30D8 30AF 30BF 30FC 30EB');
    c(13111, 'square', '30DA 30BD');
    c(13112, 'square', '30DA 30CB 30D2');
    c(13113, 'square', '30D8 30EB 30C4');
    c(13114, 'square', '30DA 30F3 30B9');
    c(13115, 'square', '30DA 30FC 30B8');
    c(13116, 'square', '30D9 30FC 30BF');
    c(13117, 'square', '30DD 30A4 30F3 30C8');
    c(13118, 'square', '30DC 30EB 30C8');
    c(13119, 'square', '30DB 30F3');
    c(13120, 'square', '30DD 30F3 30C9');
    c(13121, 'square', '30DB 30FC 30EB');
    c(13122, 'square', '30DB 30FC 30F3');
    c(13123, 'square', '30DE 30A4 30AF 30ED');
    c(13124, 'square', '30DE 30A4 30EB');
    c(13125, 'square', '30DE 30C3 30CF');
    c(13126, 'square', '30DE 30EB 30AF');
    c(13127, 'square', '30DE 30F3 30B7 30E7 30F3');
    c(13128, 'square', '30DF 30AF 30ED 30F3');
    c(13129, 'square', '30DF 30EA');
    c(13130, 'square', '30DF 30EA 30D0 30FC 30EB');
    c(13131, 'square', '30E1 30AC');
    c(13132, 'square', '30E1 30AC 30C8 30F3');
    c(13133, 'square', '30E1 30FC 30C8 30EB');
    c(13134, 'square', '30E4 30FC 30C9');
    c(13135, 'square', '30E4 30FC 30EB');
    c(13136, 'square', '30E6 30A2 30F3');
    c(13137, 'square', '30EA 30C3 30C8 30EB');
    c(13138, 'square', '30EA 30E9');
    c(13139, 'square', '30EB 30D4 30FC');
    c(13140, 'square', '30EB 30FC 30D6 30EB');
    c(13141, 'square', '30EC 30E0');
    c(13142, 'square', '30EC 30F3 30C8 30B2 30F3');
    c(13143, 'square', '30EF 30C3 30C8');
    c(13144, 'compat', '0030 70B9');
    c(13145, 'compat', '0031 70B9');
    c(13146, 'compat', '0032 70B9');
    c(13147, 'compat', '0033 70B9');
    c(13148, 'compat', '0034 70B9');
    c(13149, 'compat', '0035 70B9');
    c(13150, 'compat', '0036 70B9');
    c(13151, 'compat', '0037 70B9');
    c(13152, 'compat', '0038 70B9');
    c(13153, 'compat', '0039 70B9');
    c(13154, 'compat', '0031 0030 70B9');
    c(13155, 'compat', '0031 0031 70B9');
    c(13156, 'compat', '0031 0032 70B9');
    c(13157, 'compat', '0031 0033 70B9');
    c(13158, 'compat', '0031 0034 70B9');
    c(13159, 'compat', '0031 0035 70B9');
    c(13160, 'compat', '0031 0036 70B9');
    c(13161, 'compat', '0031 0037 70B9');
    c(13162, 'compat', '0031 0038 70B9');
    c(13163, 'compat', '0031 0039 70B9');
    c(13164, 'compat', '0032 0030 70B9');
    c(13165, 'compat', '0032 0031 70B9');
    c(13166, 'compat', '0032 0032 70B9');
    c(13167, 'compat', '0032 0033 70B9');
    c(13168, 'compat', '0032 0034 70B9');
    c(13169, 'square', '0068 0050 0061');
    c(13170, 'square', '0064 0061');
    c(13171, 'square', '0041 0055');
    c(13172, 'square', '0062 0061 0072');
    c(13173, 'square', '006F 0056');
    c(13174, 'square', '0070 0063');
    c(13175, 'square', '0064 006D');
    c(13176, 'square', '0064 006D 0032');
    c(13177, 'square', '0064 006D 0033');
    c(13178, 'square', '0049 0055');
    c(13179, 'square', '5E73 6210');
    c(13180, 'square', '662D 548C');
    c(13181, 'square', '5927 6B63');
    c(13182, 'square', '660E 6CBB');
    c(13183, 'square', '682A 5F0F 4F1A 793E');
    c(13184, 'square', '0070 0041');
    c(13185, 'square', '006E 0041');
    c(13186, 'square', '03BC 0041');
    c(13187, 'square', '006D 0041');
    c(13188, 'square', '006B 0041');
    c(13189, 'square', '004B 0042');
    c(13190, 'square', '004D 0042');
    c(13191, 'square', '0047 0042');
    c(13192, 'square', '0063 0061 006C');
    c(13193, 'square', '006B 0063 0061 006C');
    c(13194, 'square', '0070 0046');
    c(13195, 'square', '006E 0046');
    c(13196, 'square', '03BC 0046');
    c(13197, 'square', '03BC 0067');
    c(13198, 'square', '006D 0067');
    c(13199, 'square', '006B 0067');
    c(13200, 'square', '0048 007A');
    c(13201, 'square', '006B 0048 007A');
    c(13202, 'square', '004D 0048 007A');
    c(13203, 'square', '0047 0048 007A');
    c(13204, 'square', '0054 0048 007A');
    c(13205, 'square', '03BC 2113');
    c(13206, 'square', '006D 2113');
    c(13207, 'square', '0064 2113');
    c(13208, 'square', '006B 2113');
    c(13209, 'square', '0066 006D');
    c(13210, 'square', '006E 006D');
    c(13211, 'square', '03BC 006D');
    c(13212, 'square', '006D 006D');
    c(13213, 'square', '0063 006D');
    c(13214, 'square', '006B 006D');
    c(13215, 'square', '006D 006D 0032');
    c(13216, 'square', '0063 006D 0032');
    c(13217, 'square', '006D 0032');
    c(13218, 'square', '006B 006D 0032');
    c(13219, 'square', '006D 006D 0033');
    c(13220, 'square', '0063 006D 0033');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(13221, 'square', '006D 0033');
    c(13222, 'square', '006B 006D 0033');
    c(13223, 'square', '006D 2215 0073');
    c(13224, 'square', '006D 2215 0073 0032');
    c(13225, 'square', '0050 0061');
    c(13226, 'square', '006B 0050 0061');
    c(13227, 'square', '004D 0050 0061');
    c(13228, 'square', '0047 0050 0061');
    c(13229, 'square', '0072 0061 0064');
    c(13230, 'square', '0072 0061 0064 2215 0073');
    c(13231, 'square', '0072 0061 0064 2215 0073 0032');
    c(13232, 'square', '0070 0073');
    c(13233, 'square', '006E 0073');
    c(13234, 'square', '03BC 0073');
    c(13235, 'square', '006D 0073');
    c(13236, 'square', '0070 0056');
    c(13237, 'square', '006E 0056');
    c(13238, 'square', '03BC 0056');
    c(13239, 'square', '006D 0056');
    c(13240, 'square', '006B 0056');
    c(13241, 'square', '004D 0056');
    c(13242, 'square', '0070 0057');
    c(13243, 'square', '006E 0057');
    c(13244, 'square', '03BC 0057');
    c(13245, 'square', '006D 0057');
    c(13246, 'square', '006B 0057');
    c(13247, 'square', '004D 0057');
    c(13248, 'square', '006B 03A9');
    c(13249, 'square', '004D 03A9');
    c(13250, 'square', '0061 002E 006D 002E');
    c(13251, 'square', '0042 0071');
    c(13252, 'square', '0063 0063');
    c(13253, 'square', '0063 0064');
    c(13254, 'square', '0043 2215 006B 0067');
    c(13255, 'square', '0043 006F 002E');
    c(13256, 'square', '0064 0042');
    c(13257, 'square', '0047 0079');
    c(13258, 'square', '0068 0061');
    c(13259, 'square', '0048 0050');
    c(13260, 'square', '0069 006E');
    c(13261, 'square', '004B 004B');
    c(13262, 'square', '004B 004D');
    c(13263, 'square', '006B 0074');
    c(13264, 'square', '006C 006D');
    c(13265, 'square', '006C 006E');
    c(13266, 'square', '006C 006F 0067');
    c(13267, 'square', '006C 0078');
    c(13268, 'square', '006D 0062');
    c(13269, 'square', '006D 0069 006C');
    c(13270, 'square', '006D 006F 006C');
    c(13271, 'square', '0050 0048');
    c(13272, 'square', '0070 002E 006D 002E');
    c(13273, 'square', '0050 0050 004D');
    c(13274, 'square', '0050 0052');
    c(13275, 'square', '0073 0072');
    c(13276, 'square', '0053 0076');
    c(13277, 'square', '0057 0062');
    c(13278, 'square', '0056 2215 006D');
    c(13279, 'square', '0041 2215 006D');
    c(13280, 'compat', '0031 65E5');
    c(13281, 'compat', '0032 65E5');
    c(13282, 'compat', '0033 65E5');
    c(13283, 'compat', '0034 65E5');
    c(13284, 'compat', '0035 65E5');
    c(13285, 'compat', '0036 65E5');
    c(13286, 'compat', '0037 65E5');
    c(13287, 'compat', '0038 65E5');
    c(13288, 'compat', '0039 65E5');
    c(13289, 'compat', '0031 0030 65E5');
    c(13290, 'compat', '0031 0031 65E5');
    c(13291, 'compat', '0031 0032 65E5');
    c(13292, 'compat', '0031 0033 65E5');
    c(13293, 'compat', '0031 0034 65E5');
    c(13294, 'compat', '0031 0035 65E5');
    c(13295, 'compat', '0031 0036 65E5');
    c(13296, 'compat', '0031 0037 65E5');
    c(13297, 'compat', '0031 0038 65E5');
    c(13298, 'compat', '0031 0039 65E5');
    c(13299, 'compat', '0032 0030 65E5');
    c(13300, 'compat', '0032 0031 65E5');
    c(13301, 'compat', '0032 0032 65E5');
    c(13302, 'compat', '0032 0033 65E5');
    c(13303, 'compat', '0032 0034 65E5');
    c(13304, 'compat', '0032 0035 65E5');
    c(13305, 'compat', '0032 0036 65E5');
    c(13306, 'compat', '0032 0037 65E5');
    c(13307, 'compat', '0032 0038 65E5');
    c(13308, 'compat', '0032 0039 65E5');
    c(13309, 'compat', '0033 0030 65E5');
    c(13310, 'compat', '0033 0031 65E5');
    c(13311, 'square', '0067 0061 006C');
    c(63744, 'cjk', '8C48');
    c(63745, 'cjk', '66F4');
    c(63746, 'cjk', '8ECA');
    c(63747, 'cjk', '8CC8');
    c(63748, 'cjk', '6ED1');
    c(63749, 'cjk', '4E32');
    c(63750, 'cjk', '53E5');
    c(63751, 'cjk', '9F9C');
    c(63752, 'cjk', '9F9C');
    c(63753, 'cjk', '5951');
    c(63754, 'cjk', '91D1');
    c(63755, 'cjk', '5587');
    c(63756, 'cjk', '5948');
    c(63757, 'cjk', '61F6');
    c(63758, 'cjk', '7669');
    c(63759, 'cjk', '7F85');
    c(63760, 'cjk', '863F');
    c(63761, 'cjk', '87BA');
    c(63762, 'cjk', '88F8');
    c(63763, 'cjk', '908F');
    c(63764, 'cjk', '6A02');
    c(63765, 'cjk', '6D1B');
    c(63766, 'cjk', '70D9');
    c(63767, 'cjk', '73DE');
    c(63768, 'cjk', '843D');
    c(63769, 'cjk', '916A');
    c(63770, 'cjk', '99F1');
    c(63771, 'cjk', '4E82');
    c(63772, 'cjk', '5375');
    c(63773, 'cjk', '6B04');
    c(63774, 'cjk', '721B');
    c(63775, 'cjk', '862D');
    c(63776, 'cjk', '9E1E');
    c(63777, 'cjk', '5D50');
    c(63778, 'cjk', '6FEB');
    c(63779, 'cjk', '85CD');
    c(63780, 'cjk', '8964');
    c(63781, 'cjk', '62C9');
    c(63782, 'cjk', '81D8');
    c(63783, 'cjk', '881F');
    c(63784, 'cjk', '5ECA');
    c(63785, 'cjk', '6717');
    c(63786, 'cjk', '6D6A');
    c(63787, 'cjk', '72FC');
    c(63788, 'cjk', '90CE');
    c(63789, 'cjk', '4F86');
    c(63790, 'cjk', '51B7');
    c(63791, 'cjk', '52DE');
    c(63792, 'cjk', '64C4');
    c(63793, 'cjk', '6AD3');
    c(63794, 'cjk', '7210');
    c(63795, 'cjk', '76E7');
    c(63796, 'cjk', '8001');
    c(63797, 'cjk', '8606');
    c(63798, 'cjk', '865C');
    c(63799, 'cjk', '8DEF');
    c(63800, 'cjk', '9732');
    c(63801, 'cjk', '9B6F');
    c(63802, 'cjk', '9DFA');
    c(63803, 'cjk', '788C');
    c(63804, 'cjk', '797F');
    c(63805, 'cjk', '7DA0');
    c(63806, 'cjk', '83C9');
    c(63807, 'cjk', '9304');
    c(63808, 'cjk', '9E7F');
    c(63809, 'cjk', '8AD6');
    c(63810, 'cjk', '58DF');
    c(63811, 'cjk', '5F04');
    c(63812, 'cjk', '7C60');
    c(63813, 'cjk', '807E');
    c(63814, 'cjk', '7262');
    c(63815, 'cjk', '78CA');
    c(63816, 'cjk', '8CC2');
    c(63817, 'cjk', '96F7');
    c(63818, 'cjk', '58D8');
    c(63819, 'cjk', '5C62');
    c(63820, 'cjk', '6A13');
    c(63821, 'cjk', '6DDA');
    c(63822, 'cjk', '6F0F');
    c(63823, 'cjk', '7D2F');
    c(63824, 'cjk', '7E37');
    c(63825, 'cjk', '964B');
    c(63826, 'cjk', '52D2');
    c(63827, 'cjk', '808B');
    c(63828, 'cjk', '51DC');
    c(63829, 'cjk', '51CC');
    c(63830, 'cjk', '7A1C');
    c(63831, 'cjk', '7DBE');
    c(63832, 'cjk', '83F1');
    c(63833, 'cjk', '9675');
    c(63834, 'cjk', '8B80');
    c(63835, 'cjk', '62CF');
    c(63836, 'cjk', '6A02');
    c(63837, 'cjk', '8AFE');
    c(63838, 'cjk', '4E39');
    c(63839, 'cjk', '5BE7');
    c(63840, 'cjk', '6012');
    c(63841, 'cjk', '7387');
    c(63842, 'cjk', '7570');
    c(63843, 'cjk', '5317');
    c(63844, 'cjk', '78FB');
    c(63845, 'cjk', '4FBF');
    c(63846, 'cjk', '5FA9');
    c(63847, 'cjk', '4E0D');
    c(63848, 'cjk', '6CCC');
    c(63849, 'cjk', '6578');
    c(63850, 'cjk', '7D22');
    c(63851, 'cjk', '53C3');
    c(63852, 'cjk', '585E');
    c(63853, 'cjk', '7701');
    c(63854, 'cjk', '8449');
    c(63855, 'cjk', '8AAA');
    c(63856, 'cjk', '6BBA');
    c(63857, 'cjk', '8FB0');
    c(63858, 'cjk', '6C88');
    c(63859, 'cjk', '62FE');
    c(63860, 'cjk', '82E5');
    c(63861, 'cjk', '63A0');
    c(63862, 'cjk', '7565');
    c(63863, 'cjk', '4EAE');
    c(63864, 'cjk', '5169');
    c(63865, 'cjk', '51C9');
    c(63866, 'cjk', '6881');
    c(63867, 'cjk', '7CE7');
    c(63868, 'cjk', '826F');
    c(63869, 'cjk', '8AD2');
    c(63870, 'cjk', '91CF');
    c(63871, 'cjk', '52F5');
    c(63872, 'cjk', '5442');
    c(63873, 'cjk', '5973');
    c(63874, 'cjk', '5EEC');
    c(63875, 'cjk', '65C5');
    c(63876, 'cjk', '6FFE');
    c(63877, 'cjk', '792A');
    c(63878, 'cjk', '95AD');
    c(63879, 'cjk', '9A6A');
    c(63880, 'cjk', '9E97');
    c(63881, 'cjk', '9ECE');
    c(63882, 'cjk', '529B');
    c(63883, 'cjk', '66C6');
    c(63884, 'cjk', '6B77');
    c(63885, 'cjk', '8F62');
    c(63886, 'cjk', '5E74');
    c(63887, 'cjk', '6190');
    c(63888, 'cjk', '6200');
    c(63889, 'cjk', '649A');
    c(63890, 'cjk', '6F23');
    c(63891, 'cjk', '7149');
    c(63892, 'cjk', '7489');
    c(63893, 'cjk', '79CA');
    c(63894, 'cjk', '7DF4');
    c(63895, 'cjk', '806F');
    c(63896, 'cjk', '8F26');
    c(63897, 'cjk', '84EE');
    c(63898, 'cjk', '9023');
    c(63899, 'cjk', '934A');
    c(63900, 'cjk', '5217');
    c(63901, 'cjk', '52A3');
    c(63902, 'cjk', '54BD');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(63903, 'cjk', '70C8');
    c(63904, 'cjk', '88C2');
    c(63905, 'cjk', '8AAA');
    c(63906, 'cjk', '5EC9');
    c(63907, 'cjk', '5FF5');
    c(63908, 'cjk', '637B');
    c(63909, 'cjk', '6BAE');
    c(63910, 'cjk', '7C3E');
    c(63911, 'cjk', '7375');
    c(63912, 'cjk', '4EE4');
    c(63913, 'cjk', '56F9');
    c(63914, 'cjk', '5BE7');
    c(63915, 'cjk', '5DBA');
    c(63916, 'cjk', '601C');
    c(63917, 'cjk', '73B2');
    c(63918, 'cjk', '7469');
    c(63919, 'cjk', '7F9A');
    c(63920, 'cjk', '8046');
    c(63921, 'cjk', '9234');
    c(63922, 'cjk', '96F6');
    c(63923, 'cjk', '9748');
    c(63924, 'cjk', '9818');
    c(63925, 'cjk', '4F8B');
    c(63926, 'cjk', '79AE');
    c(63927, 'cjk', '91B4');
    c(63928, 'cjk', '96B8');
    c(63929, 'cjk', '60E1');
    c(63930, 'cjk', '4E86');
    c(63931, 'cjk', '50DA');
    c(63932, 'cjk', '5BEE');
    c(63933, 'cjk', '5C3F');
    c(63934, 'cjk', '6599');
    c(63935, 'cjk', '6A02');
    c(63936, 'cjk', '71CE');
    c(63937, 'cjk', '7642');
    c(63938, 'cjk', '84FC');
    c(63939, 'cjk', '907C');
    c(63940, 'cjk', '9F8D');
    c(63941, 'cjk', '6688');
    c(63942, 'cjk', '962E');
    c(63943, 'cjk', '5289');
    c(63944, 'cjk', '677B');
    c(63945, 'cjk', '67F3');
    c(63946, 'cjk', '6D41');
    c(63947, 'cjk', '6E9C');
    c(63948, 'cjk', '7409');
    c(63949, 'cjk', '7559');
    c(63950, 'cjk', '786B');
    c(63951, 'cjk', '7D10');
    c(63952, 'cjk', '985E');
    c(63953, 'cjk', '516D');
    c(63954, 'cjk', '622E');
    c(63955, 'cjk', '9678');
    c(63956, 'cjk', '502B');
    c(63957, 'cjk', '5D19');
    c(63958, 'cjk', '6DEA');
    c(63959, 'cjk', '8F2A');
    c(63960, 'cjk', '5F8B');
    c(63961, 'cjk', '6144');
    c(63962, 'cjk', '6817');
    c(63963, 'cjk', '7387');
    c(63964, 'cjk', '9686');
    c(63965, 'cjk', '5229');
    c(63966, 'cjk', '540F');
    c(63967, 'cjk', '5C65');
    c(63968, 'cjk', '6613');
    c(63969, 'cjk', '674E');
    c(63970, 'cjk', '68A8');
    c(63971, 'cjk', '6CE5');
    c(63972, 'cjk', '7406');
    c(63973, 'cjk', '75E2');
    c(63974, 'cjk', '7F79');
    c(63975, 'cjk', '88CF');
    c(63976, 'cjk', '88E1');
    c(63977, 'cjk', '91CC');
    c(63978, 'cjk', '96E2');
    c(63979, 'cjk', '533F');
    c(63980, 'cjk', '6EBA');
    c(63981, 'cjk', '541D');
    c(63982, 'cjk', '71D0');
    c(63983, 'cjk', '7498');
    c(63984, 'cjk', '85FA');
    c(63985, 'cjk', '96A3');
    c(63986, 'cjk', '9C57');
    c(63987, 'cjk', '9E9F');
    c(63988, 'cjk', '6797');
    c(63989, 'cjk', '6DCB');
    c(63990, 'cjk', '81E8');
    c(63991, 'cjk', '7ACB');
    c(63992, 'cjk', '7B20');
    c(63993, 'cjk', '7C92');
    c(63994, 'cjk', '72C0');
    c(63995, 'cjk', '7099');
    c(63996, 'cjk', '8B58');
    c(63997, 'cjk', '4EC0');
    c(63998, 'cjk', '8336');
    c(63999, 'cjk', '523A');
    c(64000, 'cjk', '5207');
    c(64001, 'cjk', '5EA6');
    c(64002, 'cjk', '62D3');
    c(64003, 'cjk', '7CD6');
    c(64004, 'cjk', '5B85');
    c(64005, 'cjk', '6D1E');
    c(64006, 'cjk', '66B4');
    c(64007, 'cjk', '8F3B');
    c(64008, 'cjk', '884C');
    c(64009, 'cjk', '964D');
    c(64010, 'cjk', '898B');
    c(64011, 'cjk', '5ED3');
    c(64012, 'cjk', '5140');
    c(64013, 'cjk', '55C0');
    c(64016, 'cjk', '585A');
    c(64018, 'cjk', '6674');
    c(64021, 'cjk', '51DE');
    c(64022, 'cjk', '732A');
    c(64023, 'cjk', '76CA');
    c(64024, 'cjk', '793C');
    c(64025, 'cjk', '795E');
    c(64026, 'cjk', '7965');
    c(64027, 'cjk', '798F');
    c(64028, 'cjk', '9756');
    c(64029, 'cjk', '7CBE');
    c(64030, 'cjk', '7FBD');
    c(64032, 'cjk', '8612');
    c(64034, 'cjk', '8AF8');
    c(64037, 'cjk', '9038');
    c(64038, 'cjk', '90FD');
    c(64042, 'cjk', '98EF');
    c(64043, 'cjk', '98FC');
    c(64044, 'cjk', '9928');
    c(64045, 'cjk', '9DB4');
    c(64046, 'cjk', '90DE');
    c(64047, 'cjk', '96B7');
    c(64048, 'cjk', '4FAE');
    c(64049, 'cjk', '50E7');
    c(64050, 'cjk', '514D');
    c(64051, 'cjk', '52C9');
    c(64052, 'cjk', '52E4');
    c(64053, 'cjk', '5351');
    c(64054, 'cjk', '559D');
    c(64055, 'cjk', '5606');
    c(64056, 'cjk', '5668');
    c(64057, 'cjk', '5840');
    c(64058, 'cjk', '58A8');
    c(64059, 'cjk', '5C64');
    c(64060, 'cjk', '5C6E');
    c(64061, 'cjk', '6094');
    c(64062, 'cjk', '6168');
    c(64063, 'cjk', '618E');
    c(64064, 'cjk', '61F2');
    c(64065, 'cjk', '654F');
    c(64066, 'cjk', '65E2');
    c(64067, 'cjk', '6691');
    c(64068, 'cjk', '6885');
    c(64069, 'cjk', '6D77');
    c(64070, 'cjk', '6E1A');
    c(64071, 'cjk', '6F22');
    c(64072, 'cjk', '716E');
    c(64073, 'cjk', '722B');
    c(64074, 'cjk', '7422');
    c(64075, 'cjk', '7891');
    c(64076, 'cjk', '793E');
    c(64077, 'cjk', '7949');
    c(64078, 'cjk', '7948');
    c(64079, 'cjk', '7950');
    c(64080, 'cjk', '7956');
    c(64081, 'cjk', '795D');
    c(64082, 'cjk', '798D');
    c(64083, 'cjk', '798E');
    c(64084, 'cjk', '7A40');
    c(64085, 'cjk', '7A81');
    c(64086, 'cjk', '7BC0');
    c(64087, 'cjk', '7DF4');
    c(64088, 'cjk', '7E09');
    c(64089, 'cjk', '7E41');
    c(64090, 'cjk', '7F72');
    c(64091, 'cjk', '8005');
    c(64092, 'cjk', '81ED');
    c(64093, 'cjk', '8279');
    c(64094, 'cjk', '8279');
    c(64095, 'cjk', '8457');
    c(64096, 'cjk', '8910');
    c(64097, 'cjk', '8996');
    c(64098, 'cjk', '8B01');
    c(64099, 'cjk', '8B39');
    c(64100, 'cjk', '8CD3');
    c(64101, 'cjk', '8D08');
    c(64102, 'cjk', '8FB6');
    c(64103, 'cjk', '9038');
    c(64104, 'cjk', '96E3');
    c(64105, 'cjk', '97FF');
    c(64106, 'cjk', '983B');
    c(64107, 'cjk', '6075');
    c(64108, 'cjk', '242EE');
    c(64109, 'cjk', '8218');
    c(64112, 'cjk', '4E26');
    c(64113, 'cjk', '51B5');
    c(64114, 'cjk', '5168');
    c(64115, 'cjk', '4F80');
    c(64116, 'cjk', '5145');
    c(64117, 'cjk', '5180');
    c(64118, 'cjk', '52C7');
    c(64119, 'cjk', '52FA');
    c(64120, 'cjk', '559D');
    c(64121, 'cjk', '5555');
    c(64122, 'cjk', '5599');
    c(64123, 'cjk', '55E2');
    c(64124, 'cjk', '585A');
    c(64125, 'cjk', '58B3');
    c(64126, 'cjk', '5944');
    c(64127, 'cjk', '5954');
    c(64128, 'cjk', '5A62');
    c(64129, 'cjk', '5B28');
    c(64130, 'cjk', '5ED2');
    c(64131, 'cjk', '5ED9');
    c(64132, 'cjk', '5F69');
    c(64133, 'cjk', '5FAD');
    c(64134, 'cjk', '60D8');
    c(64135, 'cjk', '614E');
    c(64136, 'cjk', '6108');
    c(64137, 'cjk', '618E');
    c(64138, 'cjk', '6160');
    c(64139, 'cjk', '61F2');
    c(64140, 'cjk', '6234');
    c(64141, 'cjk', '63C4');
    c(64142, 'cjk', '641C');
    c(64143, 'cjk', '6452');
    c(64144, 'cjk', '6556');
    c(64145, 'cjk', '6674');
    c(64146, 'cjk', '6717');
    c(64147, 'cjk', '671B');
    c(64148, 'cjk', '6756');
    c(64149, 'cjk', '6B79');
    c(64150, 'cjk', '6BBA');
    c(64151, 'cjk', '6D41');
    c(64152, 'cjk', '6EDB');
    c(64153, 'cjk', '6ECB');
    c(64154, 'cjk', '6F22');
    c(64155, 'cjk', '701E');
    c(64156, 'cjk', '716E');
    c(64157, 'cjk', '77A7');
    c(64158, 'cjk', '7235');
    c(64159, 'cjk', '72AF');
    c(64160, 'cjk', '732A');
    c(64161, 'cjk', '7471');
    c(64162, 'cjk', '7506');
    c(64163, 'cjk', '753B');
    c(64164, 'cjk', '761D');
    c(64165, 'cjk', '761F');
    c(64166, 'cjk', '76CA');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(64167, 'cjk', '76DB');
    c(64168, 'cjk', '76F4');
    c(64169, 'cjk', '774A');
    c(64170, 'cjk', '7740');
    c(64171, 'cjk', '78CC');
    c(64172, 'cjk', '7AB1');
    c(64173, 'cjk', '7BC0');
    c(64174, 'cjk', '7C7B');
    c(64175, 'cjk', '7D5B');
    c(64176, 'cjk', '7DF4');
    c(64177, 'cjk', '7F3E');
    c(64178, 'cjk', '8005');
    c(64179, 'cjk', '8352');
    c(64180, 'cjk', '83EF');
    c(64181, 'cjk', '8779');
    c(64182, 'cjk', '8941');
    c(64183, 'cjk', '8986');
    c(64184, 'cjk', '8996');
    c(64185, 'cjk', '8ABF');
    c(64186, 'cjk', '8AF8');
    c(64187, 'cjk', '8ACB');
    c(64188, 'cjk', '8B01');
    c(64189, 'cjk', '8AFE');
    c(64190, 'cjk', '8AED');
    c(64191, 'cjk', '8B39');
    c(64192, 'cjk', '8B8A');
    c(64193, 'cjk', '8D08');
    c(64194, 'cjk', '8F38');
    c(64195, 'cjk', '9072');
    c(64196, 'cjk', '9199');
    c(64197, 'cjk', '9276');
    c(64198, 'cjk', '967C');
    c(64199, 'cjk', '96E3');
    c(64200, 'cjk', '9756');
    c(64201, 'cjk', '97DB');
    c(64202, 'cjk', '97FF');
    c(64203, 'cjk', '980B');
    c(64204, 'cjk', '983B');
    c(64205, 'cjk', '9B12');
    c(64206, 'cjk', '9F9C');
    c(64207, 'cjk', '2284A');
    c(64208, 'cjk', '22844');
    c(64209, 'cjk', '233D5');
    c(64210, 'cjk', '3B9D');
    c(64211, 'cjk', '4018');
    c(64212, 'cjk', '4039');
    c(64213, 'cjk', '25249');
    c(64214, 'cjk', '25CD0');
    c(64215, 'cjk', '27ED3');
    c(64216, 'cjk', '9F43');
    c(64217, 'cjk', '9F8E');
    c(64256, 'compat', '0066 0066');
    c(64257, 'compat', '0066 0069');
    c(64258, 'compat', '0066 006C');
    c(64259, 'compat', '0066 0066 0069');
    c(64260, 'compat', '0066 0066 006C');
    c(64261, 'compat', '017F 0074');
    c(64262, 'compat', '0073 0074');
    c(194560, 'cjk', '4E3D');
    c(194561, 'cjk', '4E38');
    c(194562, 'cjk', '4E41');
    c(194563, 'cjk', '20122');
    c(194564, 'cjk', '4F60');
    c(194565, 'cjk', '4FAE');
    c(194566, 'cjk', '4FBB');
    c(194567, 'cjk', '5002');
    c(194568, 'cjk', '507A');
    c(194569, 'cjk', '5099');
    c(194570, 'cjk', '50E7');
    c(194571, 'cjk', '50CF');
    c(194572, 'cjk', '349E');
    c(194573, 'cjk', '2063A');
    c(194574, 'cjk', '514D');
    c(194575, 'cjk', '5154');
    c(194576, 'cjk', '5164');
    c(194577, 'cjk', '5177');
    c(194578, 'cjk', '2051C');
    c(194579, 'cjk', '34B9');
    c(194580, 'cjk', '5167');
    c(194581, 'cjk', '518D');
    c(194582, 'cjk', '2054B');
    c(194583, 'cjk', '5197');
    c(194584, 'cjk', '51A4');
    c(194585, 'cjk', '4ECC');
    c(194586, 'cjk', '51AC');
    c(194587, 'cjk', '51B5');
    c(194588, 'cjk', '291DF');
    c(194589, 'cjk', '51F5');
    c(194590, 'cjk', '5203');
    c(194591, 'cjk', '34DF');
    c(194592, 'cjk', '523B');
    c(194593, 'cjk', '5246');
    c(194594, 'cjk', '5272');
    c(194595, 'cjk', '5277');
    c(194596, 'cjk', '3515');
    c(194597, 'cjk', '52C7');
    c(194598, 'cjk', '52C9');
    c(194599, 'cjk', '52E4');
    c(194600, 'cjk', '52FA');
    c(194601, 'cjk', '5305');
    c(194602, 'cjk', '5306');
    c(194603, 'cjk', '5317');
    c(194604, 'cjk', '5349');
    c(194605, 'cjk', '5351');
    c(194606, 'cjk', '535A');
    c(194607, 'cjk', '5373');
    c(194608, 'cjk', '537D');
    c(194609, 'cjk', '537F');
    c(194610, 'cjk', '537F');
    c(194611, 'cjk', '537F');
    c(194612, 'cjk', '20A2C');
    c(194613, 'cjk', '7070');
    c(194614, 'cjk', '53CA');
    c(194615, 'cjk', '53DF');
    c(194616, 'cjk', '20B63');
    c(194617, 'cjk', '53EB');
    c(194618, 'cjk', '53F1');
    c(194619, 'cjk', '5406');
    c(194620, 'cjk', '549E');
    c(194621, 'cjk', '5438');
    c(194622, 'cjk', '5448');
    c(194623, 'cjk', '5468');
    c(194624, 'cjk', '54A2');
    c(194625, 'cjk', '54F6');
    c(194626, 'cjk', '5510');
    c(194627, 'cjk', '5553');
    c(194628, 'cjk', '5563');
    c(194629, 'cjk', '5584');
    c(194630, 'cjk', '5584');
    c(194631, 'cjk', '5599');
    c(194632, 'cjk', '55AB');
    c(194633, 'cjk', '55B3');
    c(194634, 'cjk', '55C2');
    c(194635, 'cjk', '5716');
    c(194636, 'cjk', '5606');
    c(194637, 'cjk', '5717');
    c(194638, 'cjk', '5651');
    c(194639, 'cjk', '5674');
    c(194640, 'cjk', '5207');
    c(194641, 'cjk', '58EE');
    c(194642, 'cjk', '57CE');
    c(194643, 'cjk', '57F4');
    c(194644, 'cjk', '580D');
    c(194645, 'cjk', '578B');
    c(194646, 'cjk', '5832');
    c(194647, 'cjk', '5831');
    c(194648, 'cjk', '58AC');
    c(194649, 'cjk', '214E4');
    c(194650, 'cjk', '58F2');
    c(194651, 'cjk', '58F7');
    c(194652, 'cjk', '5906');
    c(194653, 'cjk', '591A');
    c(194654, 'cjk', '5922');
    c(194655, 'cjk', '5962');
    c(194656, 'cjk', '216A8');
    c(194657, 'cjk', '216EA');
    c(194658, 'cjk', '59EC');
    c(194659, 'cjk', '5A1B');
    c(194660, 'cjk', '5A27');
    c(194661, 'cjk', '59D8');
    c(194662, 'cjk', '5A66');
    c(194663, 'cjk', '36EE');
    c(194664, 'cjk', '36FC');
    c(194665, 'cjk', '5B08');
    c(194666, 'cjk', '5B3E');
    c(194667, 'cjk', '5B3E');
    c(194668, 'cjk', '219C8');
    c(194669, 'cjk', '5BC3');
    c(194670, 'cjk', '5BD8');
    c(194671, 'cjk', '5BE7');
    c(194672, 'cjk', '5BF3');
    c(194673, 'cjk', '21B18');
    c(194674, 'cjk', '5BFF');
    c(194675, 'cjk', '5C06');
    c(194676, 'cjk', '5F53');
    c(194677, 'cjk', '5C22');
    c(194678, 'cjk', '3781');
    c(194679, 'cjk', '5C60');
    c(194680, 'cjk', '5C6E');
    c(194681, 'cjk', '5CC0');
    c(194682, 'cjk', '5C8D');
    c(194683, 'cjk', '21DE4');
    c(194684, 'cjk', '5D43');
    c(194685, 'cjk', '21DE6');
    c(194686, 'cjk', '5D6E');
    c(194687, 'cjk', '5D6B');
    c(194688, 'cjk', '5D7C');
    c(194689, 'cjk', '5DE1');
    c(194690, 'cjk', '5DE2');
    c(194691, 'cjk', '382F');
    c(194692, 'cjk', '5DFD');
    c(194693, 'cjk', '5E28');
    c(194694, 'cjk', '5E3D');
    c(194695, 'cjk', '5E69');
    c(194696, 'cjk', '3862');
    c(194697, 'cjk', '22183');
    c(194698, 'cjk', '387C');
    c(194699, 'cjk', '5EB0');
    c(194700, 'cjk', '5EB3');
    c(194701, 'cjk', '5EB6');
    c(194702, 'cjk', '5ECA');
    c(194703, 'cjk', '2A392');
    c(194704, 'cjk', '5EFE');
    c(194705, 'cjk', '22331');
    c(194706, 'cjk', '22331');
    c(194707, 'cjk', '8201');
    c(194708, 'cjk', '5F22');
    c(194709, 'cjk', '5F22');
    c(194710, 'cjk', '38C7');
    c(194711, 'cjk', '232B8');
    c(194712, 'cjk', '261DA');
    c(194713, 'cjk', '5F62');
    c(194714, 'cjk', '5F6B');
    c(194715, 'cjk', '38E3');
    c(194716, 'cjk', '5F9A');
    c(194717, 'cjk', '5FCD');
    c(194718, 'cjk', '5FD7');
    c(194719, 'cjk', '5FF9');
    c(194720, 'cjk', '6081');
    c(194721, 'cjk', '393A');
    c(194722, 'cjk', '391C');
    c(194723, 'cjk', '6094');
    c(194724, 'cjk', '226D4');
    c(194725, 'cjk', '60C7');
    c(194726, 'cjk', '6148');
    c(194727, 'cjk', '614C');
    c(194728, 'cjk', '614E');
    c(194729, 'cjk', '614C');
    c(194730, 'cjk', '617A');
    c(194731, 'cjk', '618E');
    c(194732, 'cjk', '61B2');
    c(194733, 'cjk', '61A4');
    c(194734, 'cjk', '61AF');
    c(194735, 'cjk', '61DE');
    c(194736, 'cjk', '61F2');
    c(194737, 'cjk', '61F6');
    c(194738, 'cjk', '6210');
    c(194739, 'cjk', '621B');
    c(194740, 'cjk', '625D');
    c(194741, 'cjk', '62B1');
    c(194742, 'cjk', '62D4');
    c(194743, 'cjk', '6350');
    c(194744, 'cjk', '22B0C');
    c(194745, 'cjk', '633D');
    c(194746, 'cjk', '62FC');
    c(194747, 'cjk', '6368');
    c(194748, 'cjk', '6383');
    c(194749, 'cjk', '63E4');
    c(194750, 'cjk', '22BF1');
    c(194751, 'cjk', '6422');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(194752, 'cjk', '63C5');
    c(194753, 'cjk', '63A9');
    c(194754, 'cjk', '3A2E');
    c(194755, 'cjk', '6469');
    c(194756, 'cjk', '647E');
    c(194757, 'cjk', '649D');
    c(194758, 'cjk', '6477');
    c(194759, 'cjk', '3A6C');
    c(194760, 'cjk', '654F');
    c(194761, 'cjk', '656C');
    c(194762, 'cjk', '2300A');
    c(194763, 'cjk', '65E3');
    c(194764, 'cjk', '66F8');
    c(194765, 'cjk', '6649');
    c(194766, 'cjk', '3B19');
    c(194767, 'cjk', '6691');
    c(194768, 'cjk', '3B08');
    c(194769, 'cjk', '3AE4');
    c(194770, 'cjk', '5192');
    c(194771, 'cjk', '5195');
    c(194772, 'cjk', '6700');
    c(194773, 'cjk', '669C');
    c(194774, 'cjk', '80AD');
    c(194775, 'cjk', '43D9');
    c(194776, 'cjk', '6717');
    c(194777, 'cjk', '671B');
    c(194778, 'cjk', '6721');
    c(194779, 'cjk', '675E');
    c(194780, 'cjk', '6753');
    c(194781, 'cjk', '233C3');
    c(194782, 'cjk', '3B49');
    c(194783, 'cjk', '67FA');
    c(194784, 'cjk', '6785');
    c(194785, 'cjk', '6852');
    c(194786, 'cjk', '6885');
    c(194787, 'cjk', '2346D');
    c(194788, 'cjk', '688E');
    c(194789, 'cjk', '681F');
    c(194790, 'cjk', '6914');
    c(194791, 'cjk', '3B9D');
    c(194792, 'cjk', '6942');
    c(194793, 'cjk', '69A3');
    c(194794, 'cjk', '69EA');
    c(194795, 'cjk', '6AA8');
    c(194796, 'cjk', '236A3');
    c(194797, 'cjk', '6ADB');
    c(194798, 'cjk', '3C18');
    c(194799, 'cjk', '6B21');
    c(194800, 'cjk', '238A7');
    c(194801, 'cjk', '6B54');
    c(194802, 'cjk', '3C4E');
    c(194803, 'cjk', '6B72');
    c(194804, 'cjk', '6B9F');
    c(194805, 'cjk', '6BBA');
    c(194806, 'cjk', '6BBB');
    c(194807, 'cjk', '23A8D');
    c(194808, 'cjk', '21D0B');
    c(194809, 'cjk', '23AFA');
    c(194810, 'cjk', '6C4E');
    c(194811, 'cjk', '23CBC');
    c(194812, 'cjk', '6CBF');
    c(194813, 'cjk', '6CCD');
    c(194814, 'cjk', '6C67');
    c(194815, 'cjk', '6D16');
    c(194816, 'cjk', '6D3E');
    c(194817, 'cjk', '6D77');
    c(194818, 'cjk', '6D41');
    c(194819, 'cjk', '6D69');
    c(194820, 'cjk', '6D78');
    c(194821, 'cjk', '6D85');
    c(194822, 'cjk', '23D1E');
    c(194823, 'cjk', '6D34');
    c(194824, 'cjk', '6E2F');
    c(194825, 'cjk', '6E6E');
    c(194826, 'cjk', '3D33');
    c(194827, 'cjk', '6ECB');
    c(194828, 'cjk', '6EC7');
    c(194829, 'cjk', '23ED1');
    c(194830, 'cjk', '6DF9');
    c(194831, 'cjk', '6F6E');
    c(194832, 'cjk', '23F5E');
    c(194833, 'cjk', '23F8E');
    c(194834, 'cjk', '6FC6');
    c(194835, 'cjk', '7039');
    c(194836, 'cjk', '701E');
    c(194837, 'cjk', '701B');
    c(194838, 'cjk', '3D96');
    c(194839, 'cjk', '704A');
    c(194840, 'cjk', '707D');
    c(194841, 'cjk', '7077');
    c(194842, 'cjk', '70AD');
    c(194843, 'cjk', '20525');
    c(194844, 'cjk', '7145');
    c(194845, 'cjk', '24263');
    c(194846, 'cjk', '719C');
    c(194847, 'cjk', '243AB');
    c(194848, 'cjk', '7228');
    c(194849, 'cjk', '7235');
    c(194850, 'cjk', '7250');
    c(194851, 'cjk', '24608');
    c(194852, 'cjk', '7280');
    c(194853, 'cjk', '7295');
    c(194854, 'cjk', '24735');
    c(194855, 'cjk', '24814');
    c(194856, 'cjk', '737A');
    c(194857, 'cjk', '738B');
    c(194858, 'cjk', '3EAC');
    c(194859, 'cjk', '73A5');
    c(194860, 'cjk', '3EB8');
    c(194861, 'cjk', '3EB8');
    c(194862, 'cjk', '7447');
    c(194863, 'cjk', '745C');
    c(194864, 'cjk', '7471');
    c(194865, 'cjk', '7485');
    c(194866, 'cjk', '74CA');
    c(194867, 'cjk', '3F1B');
    c(194868, 'cjk', '7524');
    c(194869, 'cjk', '24C36');
    c(194870, 'cjk', '753E');
    c(194871, 'cjk', '24C92');
    c(194872, 'cjk', '7570');
    c(194873, 'cjk', '2219F');
    c(194874, 'cjk', '7610');
    c(194875, 'cjk', '24FA1');
    c(194876, 'cjk', '24FB8');
    c(194877, 'cjk', '25044');
    c(194878, 'cjk', '3FFC');
    c(194879, 'cjk', '4008');
    c(194880, 'cjk', '76F4');
    c(194881, 'cjk', '250F3');
    c(194882, 'cjk', '250F2');
    c(194883, 'cjk', '25119');
    c(194884, 'cjk', '25133');
    c(194885, 'cjk', '771E');
    c(194886, 'cjk', '771F');
    c(194887, 'cjk', '771F');
    c(194888, 'cjk', '774A');
    c(194889, 'cjk', '4039');
    c(194890, 'cjk', '778B');
    c(194891, 'cjk', '4046');
    c(194892, 'cjk', '4096');
    c(194893, 'cjk', '2541D');
    c(194894, 'cjk', '784E');
    c(194895, 'cjk', '788C');
    c(194896, 'cjk', '78CC');
    c(194897, 'cjk', '40E3');
    c(194898, 'cjk', '25626');
    c(194899, 'cjk', '7956');
    c(194900, 'cjk', '2569A');
    c(194901, 'cjk', '256C5');
    c(194902, 'cjk', '798F');
    c(194903, 'cjk', '79EB');
    c(194904, 'cjk', '412F');
    c(194905, 'cjk', '7A40');
    c(194906, 'cjk', '7A4A');
    c(194907, 'cjk', '7A4F');
    c(194908, 'cjk', '2597C');
    c(194909, 'cjk', '25AA7');
    c(194910, 'cjk', '25AA7');
    c(194911, 'cjk', '7AEE');
    c(194912, 'cjk', '4202');
    c(194913, 'cjk', '25BAB');
    c(194914, 'cjk', '7BC6');
    c(194915, 'cjk', '7BC9');
    c(194916, 'cjk', '4227');
    c(194917, 'cjk', '25C80');
    c(194918, 'cjk', '7CD2');
    c(194919, 'cjk', '42A0');
    c(194920, 'cjk', '7CE8');
    c(194921, 'cjk', '7CE3');
    c(194922, 'cjk', '7D00');
    c(194923, 'cjk', '25F86');
    c(194924, 'cjk', '7D63');
    c(194925, 'cjk', '4301');
    c(194926, 'cjk', '7DC7');
    c(194927, 'cjk', '7E02');
    c(194928, 'cjk', '7E45');
    c(194929, 'cjk', '4334');
    c(194930, 'cjk', '26228');
    c(194931, 'cjk', '26247');
    c(194932, 'cjk', '4359');
    c(194933, 'cjk', '262D9');
    c(194934, 'cjk', '7F7A');
    c(194935, 'cjk', '2633E');
    c(194936, 'cjk', '7F95');
    c(194937, 'cjk', '7FFA');
    c(194938, 'cjk', '8005');
    c(194939, 'cjk', '264DA');
    c(194940, 'cjk', '26523');
    c(194941, 'cjk', '8060');
    c(194942, 'cjk', '265A8');
    c(194943, 'cjk', '8070');
    c(194944, 'cjk', '2335F');
    c(194945, 'cjk', '43D5');
    c(194946, 'cjk', '80B2');
    c(194947, 'cjk', '8103');
    c(194948, 'cjk', '440B');
    c(194949, 'cjk', '813E');
    c(194950, 'cjk', '5AB5');
    c(194951, 'cjk', '267A7');
    c(194952, 'cjk', '267B5');
    c(194953, 'cjk', '23393');
    c(194954, 'cjk', '2339C');
    c(194955, 'cjk', '8201');
    c(194956, 'cjk', '8204');
    c(194957, 'cjk', '8F9E');
    c(194958, 'cjk', '446B');
    c(194959, 'cjk', '8291');
    c(194960, 'cjk', '828B');
    c(194961, 'cjk', '829D');
    c(194962, 'cjk', '52B3');
    c(194963, 'cjk', '82B1');
    c(194964, 'cjk', '82B3');
    c(194965, 'cjk', '82BD');
    c(194966, 'cjk', '82E6');
    c(194967, 'cjk', '26B3C');
    c(194968, 'cjk', '82E5');
    c(194969, 'cjk', '831D');
    c(194970, 'cjk', '8363');
    c(194971, 'cjk', '83AD');
    c(194972, 'cjk', '8323');
    c(194973, 'cjk', '83BD');
    c(194974, 'cjk', '83E7');
    c(194975, 'cjk', '8457');
    c(194976, 'cjk', '8353');
    c(194977, 'cjk', '83CA');
    c(194978, 'cjk', '83CC');
    c(194979, 'cjk', '83DC');
    c(194980, 'cjk', '26C36');
    c(194981, 'cjk', '26D6B');
    c(194982, 'cjk', '26CD5');
    c(194983, 'cjk', '452B');
    c(194984, 'cjk', '84F1');
    c(194985, 'cjk', '84F3');
    c(194986, 'cjk', '8516');
    c(194987, 'cjk', '273CA');
    c(194988, 'cjk', '8564');
    c(194989, 'cjk', '26F2C');
    c(194990, 'cjk', '455D');
    c(194991, 'cjk', '4561');
    c(194992, 'cjk', '26FB1');
    c(194993, 'cjk', '270D2');
    c(194994, 'cjk', '456B');
    c(194995, 'cjk', '8650');
    c(194996, 'cjk', '865C');
    c(194997, 'cjk', '8667');
    c(194998, 'cjk', '8669');
    c(194999, 'cjk', '86A9');
    c(195000, 'cjk', '8688');
    c(195001, 'cjk', '870E');
    commit;
end;
/
declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_cp number, p_cls varchar2, p_to varchar2) is
        x varchar2(100) := h(p_to);
    begin
        insert into nayose_compat (cp, cls, to_text) values (p_cp, p_cls, x);
    end;
begin
    c(195002, 'cjk', '86E2');
    c(195003, 'cjk', '8779');
    c(195004, 'cjk', '8728');
    c(195005, 'cjk', '876B');
    c(195006, 'cjk', '8786');
    c(195007, 'cjk', '45D7');
    c(195008, 'cjk', '87E1');
    c(195009, 'cjk', '8801');
    c(195010, 'cjk', '45F9');
    c(195011, 'cjk', '8860');
    c(195012, 'cjk', '8863');
    c(195013, 'cjk', '27667');
    c(195014, 'cjk', '88D7');
    c(195015, 'cjk', '88DE');
    c(195016, 'cjk', '4635');
    c(195017, 'cjk', '88FA');
    c(195018, 'cjk', '34BB');
    c(195019, 'cjk', '278AE');
    c(195020, 'cjk', '27966');
    c(195021, 'cjk', '46BE');
    c(195022, 'cjk', '46C7');
    c(195023, 'cjk', '8AA0');
    c(195024, 'cjk', '8AED');
    c(195025, 'cjk', '8B8A');
    c(195026, 'cjk', '8C55');
    c(195027, 'cjk', '27CA8');
    c(195028, 'cjk', '8CAB');
    c(195029, 'cjk', '8CC1');
    c(195030, 'cjk', '8D1B');
    c(195031, 'cjk', '8D77');
    c(195032, 'cjk', '27F2F');
    c(195033, 'cjk', '20804');
    c(195034, 'cjk', '8DCB');
    c(195035, 'cjk', '8DBC');
    c(195036, 'cjk', '8DF0');
    c(195037, 'cjk', '208DE');
    c(195038, 'cjk', '8ED4');
    c(195039, 'cjk', '8F38');
    c(195040, 'cjk', '285D2');
    c(195041, 'cjk', '285ED');
    c(195042, 'cjk', '9094');
    c(195043, 'cjk', '90F1');
    c(195044, 'cjk', '9111');
    c(195045, 'cjk', '2872E');
    c(195046, 'cjk', '911B');
    c(195047, 'cjk', '9238');
    c(195048, 'cjk', '92D7');
    c(195049, 'cjk', '92D8');
    c(195050, 'cjk', '927C');
    c(195051, 'cjk', '93F9');
    c(195052, 'cjk', '9415');
    c(195053, 'cjk', '28BFA');
    c(195054, 'cjk', '958B');
    c(195055, 'cjk', '4995');
    c(195056, 'cjk', '95B7');
    c(195057, 'cjk', '28D77');
    c(195058, 'cjk', '49E6');
    c(195059, 'cjk', '96C3');
    c(195060, 'cjk', '5DB2');
    c(195061, 'cjk', '9723');
    c(195062, 'cjk', '29145');
    c(195063, 'cjk', '2921A');
    c(195064, 'cjk', '4A6E');
    c(195065, 'cjk', '4A76');
    c(195066, 'cjk', '97E0');
    c(195067, 'cjk', '2940A');
    c(195068, 'cjk', '4AB2');
    c(195069, 'cjk', '29496');
    c(195070, 'cjk', '980B');
    c(195071, 'cjk', '980B');
    c(195072, 'cjk', '9829');
    c(195073, 'cjk', '295B6');
    c(195074, 'cjk', '98E2');
    c(195075, 'cjk', '4B33');
    c(195076, 'cjk', '9929');
    c(195077, 'cjk', '99A7');
    c(195078, 'cjk', '99C2');
    c(195079, 'cjk', '99FE');
    c(195080, 'cjk', '4BCE');
    c(195081, 'cjk', '29B30');
    c(195082, 'cjk', '9B12');
    c(195083, 'cjk', '9C40');
    c(195084, 'cjk', '9CFD');
    c(195085, 'cjk', '4CCE');
    c(195086, 'cjk', '4CED');
    c(195087, 'cjk', '9D67');
    c(195088, 'cjk', '2A0CE');
    c(195089, 'cjk', '4CF8');
    c(195090, 'cjk', '2A105');
    c(195091, 'cjk', '2A20E');
    c(195092, 'cjk', '2A291');
    c(195093, 'cjk', '9EBB');
    c(195094, 'cjk', '4D56');
    c(195095, 'cjk', '9EF9');
    c(195096, 'cjk', '9EFE');
    c(195097, 'cjk', '9F05');
    c(195098, 'cjk', '9F0F');
    c(195099, 'cjk', '9F16');
    c(195100, 'cjk', '9F3B');
    c(195101, 'cjk', '2A600');
    commit;
end;
/

begin
    insert into nayose_kanji (old_cp, new_cp) values (20126, 20124);
    insert into nayose_kanji (old_cp, new_cp) values (24801, 24746);
    insert into nayose_kanji (old_cp, new_cp) values (22739, 22311);
    insert into nayose_kanji (old_cp, new_cp) values (22285, 22258);
    insert into nayose_kanji (old_cp, new_cp) values (37291, 21307);
    insert into nayose_kanji (old_cp, new_cp) values (29234, 28858);
    insert into nayose_kanji (old_cp, new_cp) values (22777, 22769);
    insert into nayose_kanji (old_cp, new_cp) values (64103, 36920);
    insert into nayose_kanji (old_cp, new_cp) values (38577, 38560);
    insert into nayose_kanji (old_cp, new_cp) values (27054, 26628);
    insert into nayose_kanji (old_cp, new_cp) values (29151, 21942);
    insert into nayose_kanji (old_cp, new_cp) values (34910, 34907);
    insert into nayose_kanji (old_cp, new_cp) values (39515, 39365);
    insert into nayose_kanji (old_cp, new_cp) values (64098, 35585);
    insert into nayose_kanji (old_cp, new_cp) values (22291, 20870);
    insert into nayose_kanji (old_cp, new_cp) values (40573, 22633);
    insert into nayose_kanji (old_cp, new_cp) values (32227, 32257);
    insert into nayose_kanji (old_cp, new_cp) values (33399, 33398);
    insert into nayose_kanji (old_cp, new_cp) values (25033, 24540);
    insert into nayose_kanji (old_cp, new_cp) values (27472, 27431);
    insert into nayose_kanji (old_cp, new_cp) values (27590, 27572);
    insert into nayose_kanji (old_cp, new_cp) values (27387, 26716);
    insert into nayose_kanji (old_cp, new_cp) values (22887, 22885);
    insert into nayose_kanji (old_cp, new_cp) values (27243, 27178);
    insert into nayose_kanji (old_cp, new_cp) values (28331, 28201);
    insert into nayose_kanji (old_cp, new_cp) values (31337, 31311);
    insert into nayose_kanji (old_cp, new_cp) values (20551, 20206);
    insert into nayose_kanji (old_cp, new_cp) values (20729, 20385);
    insert into nayose_kanji (old_cp, new_cp) values (64082, 31117);
    insert into nayose_kanji (old_cp, new_cp) values (30059, 30011);
    insert into nayose_kanji (old_cp, new_cp) values (26371, 20250);
    insert into nayose_kanji (old_cp, new_cp) values (64061, 24724);
    insert into nayose_kanji (old_cp, new_cp) values (64069, 28023);
    insert into nayose_kanji (old_cp, new_cp) values (32362, 32117);
    insert into nayose_kanji (old_cp, new_cp) values (22750, 22730);
    insert into nayose_kanji (old_cp, new_cp) values (25079, 25040);
    insert into nayose_kanji (old_cp, new_cp) values (64062, 24936);
    insert into nayose_kanji (old_cp, new_cp) values (27114, 27010);
    insert into nayose_kanji (old_cp, new_cp) values (25844, 25313);
    insert into nayose_kanji (old_cp, new_cp) values (27580, 27579);
    insert into nayose_kanji (old_cp, new_cp) values (35258, 35226);
    insert into nayose_kanji (old_cp, new_cp) values (23416, 23398);
    insert into nayose_kanji (old_cp, new_cp) values (23997, 23731);
    insert into nayose_kanji (old_cp, new_cp) values (27138, 27005);
    insert into nayose_kanji (old_cp, new_cp) values (64054, 21917);
    insert into nayose_kanji (old_cp, new_cp) values (28212, 28167);
    insert into nayose_kanji (old_cp, new_cp) values (64096, 35088);
    insert into nayose_kanji (old_cp, new_cp) values (32592, 32566);
    insert into nayose_kanji (old_cp, new_cp) values (21367, 24059);
    insert into nayose_kanji (old_cp, new_cp) values (38519, 38501);
    insert into nayose_kanji (old_cp, new_cp) values (21240, 21223);
    insert into nayose_kanji (old_cp, new_cp) values (23532, 23515);
    insert into nayose_kanji (old_cp, new_cp) values (64071, 28450);
    insert into nayose_kanji (old_cp, new_cp) values (38364, 38306);
    insert into nayose_kanji (old_cp, new_cp) values (27489, 27475);
    insert into nayose_kanji (old_cp, new_cp) values (35264, 35251);
    insert into nayose_kanji (old_cp, new_cp) values (27683, 27671);
    insert into nayose_kanji (old_cp, new_cp) values (64078, 31048);
    insert into nayose_kanji (old_cp, new_cp) values (64066, 26082);
    insert into nayose_kanji (old_cp, new_cp) values (27512, 24112);
    insert into nayose_kanji (old_cp, new_cp) values (64056, 22120);
    insert into nayose_kanji (old_cp, new_cp) values (20702, 20605);
    insert into nayose_kanji (old_cp, new_cp) values (25138, 25135);
    insert into nayose_kanji (old_cp, new_cp) values (29351, 29344);
    insert into nayose_kanji (old_cp, new_cp) values (33290, 26087);
    insert into nayose_kanji (old_cp, new_cp) values (25818, 25312);
    insert into nayose_kanji (old_cp, new_cp) values (25831, 25369);
    insert into nayose_kanji (old_cp, new_cp) values (34395, 34394);
    insert into nayose_kanji (old_cp, new_cp) values (23805, 23777);
    insert into nayose_kanji (old_cp, new_cp) values (25406, 25375);
    insert into nayose_kanji (old_cp, new_cp) values (29433, 29421);
    insert into nayose_kanji (old_cp, new_cp) values (37141, 37111);
    insert into nayose_kanji (old_cp, new_cp) values (64105, 38911);
    insert into nayose_kanji (old_cp, new_cp) values (26313, 26241);
    insert into nayose_kanji (old_cp, new_cp) values (64052, 21220);
    insert into nayose_kanji (old_cp, new_cp) values (64099, 35641);
    insert into nayose_kanji (old_cp, new_cp) values (21312, 21306);
    insert into nayose_kanji (old_cp, new_cp) values (39493, 39366);
    insert into nayose_kanji (old_cp, new_cp) values (21235, 21234);
    insert into nayose_kanji (old_cp, new_cp) values (34224, 34219);
    insert into nayose_kanji (old_cp, new_cp) values (24465, 24452);
    insert into nayose_kanji (old_cp, new_cp) values (33686, 33550);
    insert into nayose_kanji (old_cp, new_cp) values (24800, 24693);
    insert into nayose_kanji (old_cp, new_cp) values (25581, 25522);
    insert into nayose_kanji (old_cp, new_cp) values (28330, 28179);
    insert into nayose_kanji (old_cp, new_cp) values (32147, 32076);
    insert into nayose_kanji (old_cp, new_cp) values (34722, 34509);
    insert into nayose_kanji (old_cp, new_cp) values (36629, 36605);
    insert into nayose_kanji (old_cp, new_cp) values (32380, 32153);
    insert into nayose_kanji (old_cp, new_cp) values (40388, 40335);
    insert into nayose_kanji (old_cp, new_cp) values (34269, 33464);
    insert into nayose_kanji (old_cp, new_cp) values (25802, 25731);
    insert into nayose_kanji (old_cp, new_cp) values (32570, 27424);
    insert into nayose_kanji (old_cp, new_cp) values (30799, 30740);
    insert into nayose_kanji (old_cp, new_cp) values (32291, 30476);
    insert into nayose_kanji (old_cp, new_cp) values (20745, 20537);
    insert into nayose_kanji (old_cp, new_cp) values (21133, 21091);
    insert into nayose_kanji (old_cp, new_cp) values (38570, 38522);
    insert into nayose_kanji (old_cp, new_cp) values (22280, 22287);
    insert into nayose_kanji (old_cp, new_cp) values (27298, 26908);
    insert into nayose_kanji (old_cp, new_cp) values (29563, 29486);
    insert into nayose_kanji (old_cp, new_cp) values (27402, 27177);
    insert into nayose_kanji (old_cp, new_cp) values (39023, 38997);
    insert into nayose_kanji (old_cp, new_cp) values (39511, 39443);
    insert into nayose_kanji (old_cp, new_cp) values (22196, 21427);
    insert into nayose_kanji (old_cp, new_cp) values (24291, 24195);
    insert into nayose_kanji (old_cp, new_cp) values (25928, 21177);
    insert into nayose_kanji (old_cp, new_cp) values (24646, 24658);
    insert into nayose_kanji (old_cp, new_cp) values (40643, 40644);
    insert into nayose_kanji (old_cp, new_cp) values (37979, 37489);
    insert into nayose_kanji (old_cp, new_cp) values (34399, 21495);
    insert into nayose_kanji (old_cp, new_cp) values (22283, 22269);
    insert into nayose_kanji (old_cp, new_cp) values (40657, 40658);
    insert into nayose_kanji (old_cp, new_cp) values (64084, 31296);
    insert into nayose_kanji (old_cp, new_cp) values (30862, 30741);
    insert into nayose_kanji (old_cp, new_cp) values (28639, 28168);
    insert into nayose_kanji (old_cp, new_cp) values (40779, 25998);
    insert into nayose_kanji (old_cp, new_cp) values (21137, 21092);
    insert into nayose_kanji (old_cp, new_cp) values (63856, 27578);
    insert into nayose_kanji (old_cp, new_cp) values (38620, 38609);
    insert into nayose_kanji (old_cp, new_cp) values (21443, 21442);
    insert into nayose_kanji (old_cp, new_cp) values (26855, 26719);
    insert into nayose_kanji (old_cp, new_cp) values (34870, 34453);
    insert into nayose_kanji (old_cp, new_cp) values (24920, 24808);
    insert into nayose_kanji (old_cp, new_cp) values (36106, 36059);
    insert into nayose_kanji (old_cp, new_cp) values (27544, 27531);
    insert into nayose_kanji (old_cp, new_cp) values (32114, 31992);
    insert into nayose_kanji (old_cp, new_cp) values (64077, 31049);
    insert into nayose_kanji (old_cp, new_cp) values (64097, 35222);
    insert into nayose_kanji (old_cp, new_cp) values (40786, 27503);
    insert into nayose_kanji (old_cp, new_cp) values (20818, 20816);
    insert into nayose_kanji (old_cp, new_cp) values (36781, 36766);
    insert into nayose_kanji (old_cp, new_cp) values (28629, 28287);
    insert into nayose_kanji (old_cp, new_cp) values (23526, 23455);
    insert into nayose_kanji (old_cp, new_cp) values (23531, 20889);
    insert into nayose_kanji (old_cp, new_cp) values (64076, 31038);
    insert into nayose_kanji (old_cp, new_cp) values (64091, 32773);
    insert into nayose_kanji (old_cp, new_cp) values (64072, 29038);
    insert into nayose_kanji (old_cp, new_cp) values (37323, 37320);
    insert into nayose_kanji (old_cp, new_cp) values (22781, 23551);
    insert into nayose_kanji (old_cp, new_cp) values (25910, 21454);
    insert into nayose_kanji (old_cp, new_cp) values (64092, 33261);
    insert into nayose_kanji (old_cp, new_cp) values (24478, 24467);
    insert into nayose_kanji (old_cp, new_cp) values (28545, 28171);
    insert into nayose_kanji (old_cp, new_cp) values (29560, 29539);
    insert into nayose_kanji (old_cp, new_cp) values (32305, 32294);
    insert into nayose_kanji (old_cp, new_cp) values (64081, 31069);
    insert into nayose_kanji (old_cp, new_cp) values (32901, 31899);
    insert into nayose_kanji (old_cp, new_cp) values (34389, 20966);
    insert into nayose_kanji (old_cp, new_cp) values (64067, 26257);
    insert into nayose_kanji (old_cp, new_cp) values (64090, 32626);
    insert into nayose_kanji (old_cp, new_cp) values (32214, 32210);
    insert into nayose_kanji (old_cp, new_cp) values (64034, 35576);
    insert into nayose_kanji (old_cp, new_cp) values (25933, 21465);
    insert into nayose_kanji (old_cp, new_cp) values (23559, 23558);
    insert into nayose_kanji (old_cp, new_cp) values (64026, 31077);
    insert into nayose_kanji (old_cp, new_cp) values (31281, 31216);
    insert into nayose_kanji (old_cp, new_cp) values (28041, 28169);
    insert into nayose_kanji (old_cp, new_cp) values (29138, 28988);
    insert into nayose_kanji (old_cp, new_cp) values (35657, 35388);
    insert into nayose_kanji (old_cp, new_cp) values (22892, 22888);
    insert into nayose_kanji (old_cp, new_cp) values (26781, 26465);
    insert into nayose_kanji (old_cp, new_cp) values (29376, 29366);
    insert into nayose_kanji (old_cp, new_cp) values (20056, 20055);
    insert into nayose_kanji (old_cp, new_cp) values (28136, 27972);
    insert into nayose_kanji (old_cp, new_cp) values (21097, 21104);
    insert into nayose_kanji (old_cp, new_cp) values (30090, 30067);
    insert into nayose_kanji (old_cp, new_cp) values (32361, 32260);
    insert into nayose_kanji (old_cp, new_cp) values (22756, 22732);
    insert into nayose_kanji (old_cp, new_cp) values (23363, 23330);
    insert into nayose_kanji (old_cp, new_cp) values (35731, 35698);
    insert into nayose_kanji (old_cp, new_cp) values (37312, 37304);
    insert into nayose_kanji (old_cp, new_cp) values (35320, 35302);
    insert into nayose_kanji (old_cp, new_cp) values (22225, 22065);
    insert into nayose_kanji (old_cp, new_cp) values (64025, 31070);
    insert into nayose_kanji (old_cp, new_cp) values (30494, 30495);
    insert into nayose_kanji (old_cp, new_cp) values (23522, 23517);
    insert into nayose_kanji (old_cp, new_cp) values (24892, 24910);
    insert into nayose_kanji (old_cp, new_cp) values (30433, 23613);
    insert into nayose_kanji (old_cp, new_cp) values (22294, 22259);
    insert into nayose_kanji (old_cp, new_cp) values (31929, 31883);
    insert into nayose_kanji (old_cp, new_cp) values (37257, 37204);
    insert into nayose_kanji (old_cp, new_cp) values (31319, 31298);
    insert into nayose_kanji (old_cp, new_cp) values (38568, 38543);
    insert into nayose_kanji (old_cp, new_cp) values (39635, 39620);
    insert into nayose_kanji (old_cp, new_cp) values (27166, 26530);
    insert into nayose_kanji (old_cp, new_cp) values (25976, 25968);
    insert into nayose_kanji (old_cp, new_cp) values (28712, 28716);
    insert into nayose_kanji (old_cp, new_cp) values (32882, 22768);
    insert into nayose_kanji (old_cp, new_cp) values (40778, 25993);
    insert into nayose_kanji (old_cp, new_cp) values (38748, 38745);
    insert into nayose_kanji (old_cp, new_cp) values (31434, 31363);
    insert into nayose_kanji (old_cp, new_cp) values (25885, 25666);
    insert into nayose_kanji (old_cp, new_cp) values (64086, 31680);
    insert into nayose_kanji (old_cp, new_cp) values (23560, 23554);
    insert into nayose_kanji (old_cp, new_cp) values (28154, 27973);
    insert into nayose_kanji (old_cp, new_cp) values (25136, 25126);
    insert into nayose_kanji (old_cp, new_cp) values (36368, 36341);
    insert into nayose_kanji (old_cp, new_cp) values (37666, 37549);
    insert into nayose_kanji (old_cp, new_cp) values (28507, 28508);
    insert into nayose_kanji (old_cp, new_cp) values (32406, 32330);
    insert into nayose_kanji (old_cp, new_cp) values (31146, 31109);
    insert into nayose_kanji (old_cp, new_cp) values (64080, 31062);
    insert into nayose_kanji (old_cp, new_cp) values (38617, 21452);
    insert into nayose_kanji (old_cp, new_cp) values (22767, 22766);
    insert into nayose_kanji (old_cp, new_cp) values (29229, 20105);
    insert into nayose_kanji (old_cp, new_cp) values (33674, 33624);
    insert into nayose_kanji (old_cp, new_cp) values (25628, 25436);
    insert into nayose_kanji (old_cp, new_cp) values (25554, 25407);
    insert into nayose_kanji (old_cp, new_cp) values (24034, 24035);
    insert into nayose_kanji (old_cp, new_cp) values (26366, 26365);
    insert into nayose_kanji (old_cp, new_cp) values (30246, 30185);
    insert into nayose_kanji (old_cp, new_cp) values (35037, 35013);
    insert into nayose_kanji (old_cp, new_cp) values (64049, 20711);
    insert into nayose_kanji (old_cp, new_cp) values (64059, 23652);
    insert into nayose_kanji (old_cp, new_cp) values (32317, 32207);
    insert into nayose_kanji (old_cp, new_cp) values (39479, 39442);
    insert into nayose_kanji (old_cp, new_cp) values (22686, 22679);
    insert into nayose_kanji (old_cp, new_cp) values (64063, 24974);
    insert into nayose_kanji (old_cp, new_cp) values (34255, 34101);
    insert into nayose_kanji (old_cp, new_cp) values (64101, 36104);
    insert into nayose_kanji (old_cp, new_cp) values (33247, 33235);
    insert into nayose_kanji (old_cp, new_cp) values (21373, 21363);
    insert into nayose_kanji (old_cp, new_cp) values (23660, 23646);
    insert into nayose_kanji (old_cp, new_cp) values (32396, 32154);
    insert into nayose_kanji (old_cp, new_cp) values (22702, 22549);
    insert into nayose_kanji (old_cp, new_cp) values (23565, 23550);
    insert into nayose_kanji (old_cp, new_cp) values (39636, 20307);
    insert into nayose_kanji (old_cp, new_cp) values (24118, 24111);
    insert into nayose_kanji (old_cp, new_cp) values (28399, 28382);
    insert into nayose_kanji (old_cp, new_cp) values (33274, 21488);
    insert into nayose_kanji (old_cp, new_cp) values (28711, 28381);
    insert into nayose_kanji (old_cp, new_cp) values (25799, 25246);
    insert into nayose_kanji (old_cp, new_cp) values (28580, 27810);
    insert into nayose_kanji (old_cp, new_cp) values (25812, 25285);
    insert into nayose_kanji (old_cp, new_cp) values (21934, 21336);
    insert into nayose_kanji (old_cp, new_cp) values (33213, 32966);
    insert into nayose_kanji (old_cp, new_cp) values (64055, 22022);
    insert into nayose_kanji (old_cp, new_cp) values (22296, 22243);
    insert into nayose_kanji (old_cp, new_cp) values (26039, 26029);
    insert into nayose_kanji (old_cp, new_cp) values (24392, 24382);
    insert into nayose_kanji (old_cp, new_cp) values (36978, 36933);
    insert into nayose_kanji (old_cp, new_cp) values (30305, 30196);
    insert into nayose_kanji (old_cp, new_cp) values (34802, 34411);
    insert into nayose_kanji (old_cp, new_cp) values (26205, 26172);
    insert into nayose_kanji (old_cp, new_cp) values (37956, 37619);
    insert into nayose_kanji (old_cp, new_cp) values (64095, 33879);
    insert into nayose_kanji (old_cp, new_cp) values (24307, 24193);
    insert into nayose_kanji (old_cp, new_cp) values (24501, 24500);
    insert into nayose_kanji (old_cp, new_cp) values (32893, 32884);
    insert into nayose_kanji (old_cp, new_cp) values (64064, 25074);
    insert into nayose_kanji (old_cp, new_cp) values (25941, 21189);
    insert into nayose_kanji (old_cp, new_cp) values (37805, 37806);
    insert into nayose_kanji (old_cp, new_cp) values (64016, 22618);
    insert into nayose_kanji (old_cp, new_cp) values (36958, 36883);
    insert into nayose_kanji (old_cp, new_cp) values (37941, 37444);
    insert into nayose_kanji (old_cp, new_cp) values (40670, 28857);
    insert into nayose_kanji (old_cp, new_cp) values (36681, 36578);
    insert into nayose_kanji (old_cp, new_cp) values (20659, 20253);
    insert into nayose_kanji (old_cp, new_cp) values (64038, 37117);
    insert into nayose_kanji (old_cp, new_cp) values (29128, 28783);
    insert into nayose_kanji (old_cp, new_cp) values (30070, 24403);
    insert into nayose_kanji (old_cp, new_cp) values (40680, 20826);
    insert into nayose_kanji (old_cp, new_cp) values (30428, 30423);
    insert into nayose_kanji (old_cp, new_cp) values (31291, 31282);
    insert into nayose_kanji (old_cp, new_cp) values (39725, 38360);
    insert into nayose_kanji (old_cp, new_cp) values (24503, 24499);
    insert into nayose_kanji (old_cp, new_cp) values (29544, 29420);
    insert into nayose_kanji (old_cp, new_cp) values (35712, 35501);
    insert into nayose_kanji (old_cp, new_cp) values (64085, 31361);
    insert into nayose_kanji (old_cp, new_cp) values (23622, 23626);
    insert into nayose_kanji (old_cp, new_cp) values (64104, 38627);
    insert into nayose_kanji (old_cp, new_cp) values (36019, 24336);
    insert into nayose_kanji (old_cp, new_cp) values (24817, 24745);
    insert into nayose_kanji (old_cp, new_cp) values (33126, 33075);
    insert into nayose_kanji (old_cp, new_cp) values (38712, 35207);
    insert into nayose_kanji (old_cp, new_cp) values (25308, 25309);
    insert into nayose_kanji (old_cp, new_cp) values (24290, 24259);
    insert into nayose_kanji (old_cp, new_cp) values (36067, 22770);
    insert into nayose_kanji (old_cp, new_cp) values (64068, 26757);
    insert into nayose_kanji (old_cp, new_cp) values (40613, 40614);
    insert into nayose_kanji (old_cp, new_cp) values (30332, 30330);
    insert into nayose_kanji (old_cp, new_cp) values (39662, 39658);
    insert into nayose_kanji (old_cp, new_cp) values (25300, 25244);
    insert into nayose_kanji (old_cp, new_cp) values (64089, 32321);
    insert into nayose_kanji (old_cp, new_cp) values (26202, 26217);
    insert into nayose_kanji (old_cp, new_cp) values (34875, 34542);
    insert into nayose_kanji (old_cp, new_cp) values (64053, 21329);
    insert into nayose_kanji (old_cp, new_cp) values (31061, 31192);
    insert into nayose_kanji (old_cp, new_cp) values (64075, 30865);
    insert into nayose_kanji (old_cp, new_cp) values (28657, 27996);
    insert into nayose_kanji (old_cp, new_cp) values (64100, 36051);
    insert into nayose_kanji (old_cp, new_cp) values (64106, 38971);
    insert into nayose_kanji (old_cp, new_cp) values (64065, 25935);
    insert into nayose_kanji (old_cp, new_cp) values (29953, 29942);
    insert into nayose_kanji (old_cp, new_cp) values (64048, 20398);
    insert into nayose_kanji (old_cp, new_cp) values (64027, 31119);
    insert into nayose_kanji (old_cp, new_cp) values (25282, 25173);
    insert into nayose_kanji (old_cp, new_cp) values (20315, 20175);
    insert into nayose_kanji (old_cp, new_cp) values (20482, 20341);
    insert into nayose_kanji (old_cp, new_cp) values (31453, 20006);
    insert into nayose_kanji (old_cp, new_cp) values (64057, 22592);
    insert into nayose_kanji (old_cp, new_cp) values (37002, 36794);
    insert into nayose_kanji (old_cp, new_cp) values (35722, 22793);
    insert into nayose_kanji (old_cp, new_cp) values (64051, 21193);
    insert into nayose_kanji (old_cp, new_cp) values (27493, 27497);
    insert into nayose_kanji (old_cp, new_cp) values (23542, 23453);
    insert into nayose_kanji (old_cp, new_cp) values (35920, 35914);
    insert into nayose_kanji (old_cp, new_cp) values (35139, 35090);
    insert into nayose_kanji (old_cp, new_cp) values (64058, 22696);
    insert into nayose_kanji (old_cp, new_cp) values (39132, 32763);
    insert into nayose_kanji (old_cp, new_cp) values (27599, 27598);
    insert into nayose_kanji (old_cp, new_cp) values (33836, 19975);
    insert into nayose_kanji (old_cp, new_cp) values (28415, 28288);
    insert into nayose_kanji (old_cp, new_cp) values (64050, 20813);
    insert into nayose_kanji (old_cp, new_cp) values (40629, 40634);
    insert into nayose_kanji (old_cp, new_cp) values (40664, 40665);
    insert into nayose_kanji (old_cp, new_cp) values (24396, 24357);
    insert into nayose_kanji (old_cp, new_cp) values (35695, 35379);
    insert into nayose_kanji (old_cp, new_cp) values (34277, 34220);
    insert into nayose_kanji (old_cp, new_cp) values (33287, 19982);
    insert into nayose_kanji (old_cp, new_cp) values (35947, 20104);
    insert into nayose_kanji (old_cp, new_cp) values (39192, 20313);
    insert into nayose_kanji (old_cp, new_cp) values (35709, 35465);
    insert into nayose_kanji (old_cp, new_cp) values (25622, 25594);
    insert into nayose_kanji (old_cp, new_cp) values (27171, 27096);
    insert into nayose_kanji (old_cp, new_cp) values (35616, 35617);
    insert into nayose_kanji (old_cp, new_cp) values (20358, 26469);
    insert into nayose_kanji (old_cp, new_cp) values (36084, 38972);
    insert into nayose_kanji (old_cp, new_cp) values (20098, 20081);
    insert into nayose_kanji (old_cp, new_cp) values (35261, 35239);
    insert into nayose_kanji (old_cp, new_cp) values (63773, 27396);
    insert into nayose_kanji (old_cp, new_cp) values (40845, 31452);
    insert into nayose_kanji (old_cp, new_cp) values (63964, 38534);
    insert into nayose_kanji (old_cp, new_cp) values (63798, 34396);
    insert into nayose_kanji (old_cp, new_cp) values (20841, 20001);
    insert into nayose_kanji (old_cp, new_cp) values (29557, 29471);
    insert into nayose_kanji (old_cp, new_cp) values (32160, 32209);
    insert into nayose_kanji (old_cp, new_cp) values (28122, 28057);
    insert into nayose_kanji (old_cp, new_cp) values (22744, 22593);
    insert into nayose_kanji (old_cp, new_cp) values (63952, 39006);
    insert into nayose_kanji (old_cp, new_cp) values (31150, 31036);
    insert into nayose_kanji (old_cp, new_cp) values (21237, 21169);
    insert into nayose_kanji (old_cp, new_cp) values (25150, 25147);
    insert into nayose_kanji (old_cp, new_cp) values (38728, 38666);
    insert into nayose_kanji (old_cp, new_cp) values (40801, 40802);
    insert into nayose_kanji (old_cp, new_cp) values (26310, 26278);
    insert into nayose_kanji (old_cp, new_cp) values (27511, 27508);
    insert into nayose_kanji (old_cp, new_cp) values (25088, 24651);
    insert into nayose_kanji (old_cp, new_cp) values (64087, 32244);
    insert into nayose_kanji (old_cp, new_cp) values (37706, 37676);
    insert into nayose_kanji (old_cp, new_cp) values (29200, 28809);
    insert into nayose_kanji (old_cp, new_cp) values (21214, 21172);
    insert into nayose_kanji (old_cp, new_cp) values (37086, 37070);
    insert into nayose_kanji (old_cp, new_cp) values (63785, 26391);
    insert into nayose_kanji (old_cp, new_cp) values (63784, 24266);
    insert into nayose_kanji (old_cp, new_cp) values (27155, 27004);
    insert into nayose_kanji (old_cp, new_cp) values (37636, 37682);
    insert into nayose_kanji (old_cp, new_cp) values (28771, 28286);
    insert into nayose_kanji (old_cp, new_cp) values (40860, 20096);
    insert into nayose_kanji (old_cp, new_cp) values (29518, 22888);
    insert into nayose_kanji (old_cp, new_cp) values (34199, 22290);
    insert into nayose_kanji (old_cp, new_cp) values (22492, 37326);
    insert into nayose_kanji (old_cp, new_cp) values (30403, 26479);
    insert into nayose_kanji (old_cp, new_cp) values (20904, 23500);
    insert into nayose_kanji (old_cp, new_cp) values (23947, 23798);
    insert into nayose_kanji (old_cp, new_cp) values (23791, 23792);
    insert into nayose_kanji (old_cp, new_cp) values (39641, 39640);
    insert into nayose_kanji (old_cp, new_cp) values (64017, 23822);
    insert into nayose_kanji (old_cp, new_cp) values (23900, 23822);
    insert into nayose_kanji (old_cp, new_cp) values (37001, 36794);
    insert into nayose_kanji (old_cp, new_cp) values (28661, 27996);
    insert into nayose_kanji (old_cp, new_cp) values (23948, 23798);
    insert into nayose_kanji (old_cp, new_cp) values (26625, 26611);
    insert into nayose_kanji (old_cp, new_cp) values (33304, 39208);
    insert into nayose_kanji (old_cp, new_cp) values (40407, 40206);
    insert into nayose_kanji (old_cp, new_cp) values (134071, 21513);
    insert into nayose_kanji (old_cp, new_cp) values (24421, 24422);
    commit;
end;
/

begin
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12532, 12502);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12482, 12472);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12485, 12474);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12528, 12452);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12529, 12456);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12530, 12458);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12535, 12496);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12536, 12499);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12537, 12505);
    insert into nayose_kana (step, from_cp, to_cp) values ('first', 12538, 12508);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12449, 12450);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12451, 12452);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12453, 12454);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12455, 12456);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12457, 12458);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12483, 12484);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12515, 12516);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12517, 12518);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12519, 12520);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12526, 12527);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12533, 12459);
    insert into nayose_kana (step, from_cp, to_cp) values ('small', 12534, 12465);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12460, 12459);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12462, 12461);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12464, 12463);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12466, 12465);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12468, 12467);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12470, 12469);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12472, 12471);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12474, 12473);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12476, 12475);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12478, 12477);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12480, 12479);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12482, 12481);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12485, 12484);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12487, 12486);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12489, 12488);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12496, 12495);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12499, 12498);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12502, 12501);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12505, 12504);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12508, 12507);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12497, 12495);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12500, 12498);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12503, 12501);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12506, 12504);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12509, 12507);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12542, 12541);
    insert into nayose_kana (step, from_cp, to_cp) values ('voice', 12446, 12445);
    commit;
end;
/

declare
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure c(p_id number, p_formal varchar2, p_short varchar2, p_zengin varchar2) is
        f varchar2(100) := h(p_formal);
        s varchar2(100) := h(p_short);
        z varchar2(100) := h(p_zengin);
    begin
        insert into nayose_corp (id, formal, short, zengin) values (p_id, f, s, z);
    end;
begin
    c(1, '682A 5F0F 4F1A 793E', '682A', '30AB');
    c(2, '6709 9650 4F1A 793E', '6709', '30E6');
    c(3, '5408 540D 4F1A 793E', '540D', '30E1');
    c(4, '5408 8CC7 4F1A 793E', '8CC7', '30B7');
    c(5, '5408 540C 4F1A 793E', '540C', '30C9');
    c(6, '76F8 4E92 4F1A 793E', '76F8', '30BD');
    c(7, '793E 56E3 6CD5 4EBA', '793E', '30B7 30E4');
    c(8, '8CA1 56E3 6CD5 4EBA', '8CA1', '30B6 30A4');
    c(9, '4E00 822C 793E 56E3 6CD5 4EBA', '4E00 793E', '30B7 30E4');
    c(10, '4E00 822C 8CA1 56E3 6CD5 4EBA', '4E00 8CA1', '30B6 30A4');
    c(11, '516C 76CA 793E 56E3 6CD5 4EBA', '516C 793E', '30B7 30E4');
    c(12, '516C 76CA 8CA1 56E3 6CD5 4EBA', '516C 8CA1', '30B6 30A4');
    c(13, '7279 5B9A 975E 55B6 5229 6D3B 52D5 6CD5 4EBA', '7279 975E', '30C8 30AF 30D2');
    c(14, '533B 7642 6CD5 4EBA', '533B', '30A4');
    c(15, '533B 7642 6CD5 4EBA 793E 56E3', null, '30A4');
    c(16, '533B 7642 6CD5 4EBA 8CA1 56E3', null, '30A4');
    c(17, '793E 4F1A 533B 7642 6CD5 4EBA', null, '30A4');
    c(18, '793E 4F1A 798F 7949 6CD5 4EBA', '798F', '30D5 30AF');
    c(19, '5B66 6821 6CD5 4EBA', '5B66', '30AC 30AF');
    c(20, '5B97 6559 6CD5 4EBA', '5B97', '30B7 30E6 30A6');
    c(21, '66F4 751F 4FDD 8B77 6CD5 4EBA', null, '30DB 30B4');
    c(22, '72EC 7ACB 884C 653F 6CD5 4EBA', null, '30C9 30AF');
    c(23, '5730 65B9 72EC 7ACB 884C 653F 6CD5 4EBA', null, '30C1 30C9 30AF');
    c(24, '4E2D 671F 76EE 6A19 7BA1 7406 6CD5 4EBA', null, '30E2 30AF');
    c(25, '56FD 7ACB 7814 7A76 958B 767A 6CD5 4EBA', null, '30B1 30F3');
    c(26, '884C 653F 57F7 884C 6CD5 4EBA', null, '30B7 30C4');
    c(27, '56FD 7ACB 5927 5B66 6CD5 4EBA', null, '30C0 30A4');
    c(28, '516C 7ACB 5927 5B66 6CD5 4EBA', null, '30C0 30A4');
    c(29, '5F01 8B77 58EB 6CD5 4EBA', null, '30D9 30F3');
    c(30, '884C 653F 66F8 58EB 6CD5 4EBA', null, '30AE 30E8');
    c(31, '53F8 6CD5 66F8 58EB 6CD5 4EBA', null, '30B7 30DB 30A6');
    c(32, '7A0E 7406 58EB 6CD5 4EBA', null, '30BC 30A4');
    c(33, '793E 4F1A 4FDD 967A 52B4 52D9 58EB 6CD5 4EBA', null, '30ED 30A6 30E0');
    c(34, '8FB2 4E8B 7D44 5408 6CD5 4EBA', null, '30CE 30A6');
    c(35, '7BA1 7406 7D44 5408 6CD5 4EBA', null, '30AB 30F3 30EA');
    c(36, '6709 9650 8CAC 4EFB 4E2D 9593 6CD5 4EBA', null, '30C1 30E6 30A6');
    c(37, '7121 9650 8CAC 4EFB 4E2D 9593 6CD5 4EBA', null, '30C1 30E6 30A6');
    c(38, '6709 9650 8CAC 4EFB 4E8B 696D 7D44 5408', null, null);
    c(39, '5354 540C 7D44 5408', '5354', null);
    c(40, '8FB2 696D 5354 540C 7D44 5408', null, null);
    c(41, '6F01 696D 5354 540C 7D44 5408', null, null);
    c(42, '751F 6D3B 5354 540C 7D44 5408', null, null);
    c(43, '4FE1 7528 91D1 5EAB', null, null);
    commit;
end;
/

declare
    n pls_integer := 0;
    function h(p_hex varchar2) return varchar2 is
        r varchar2(400);
        p pls_integer := 1;
        q pls_integer;
    begin
        while p <= length(p_hex) loop
            q := instr(p_hex || ' ', ' ', p);
            r := r || uf_char.chr_(to_number(substr(p_hex, p, q - p), 'XXXXXX'));
            p := q + 1;
        end loop;
        return r;
    end;
    procedure v(p_id number, p_hex varchar2, p_pos varchar2) is
        x varchar2(400) := uf_nayose.normalize(h(p_hex), 7);
    begin
        n := n + 1;
        insert into nayose_corp_variant (ord, norm, id, pos) values (n, x, p_id, p_pos);
    end;
begin
    v(1, '682A 5F0F 4F1A 793E', 'A');
    v(1, '28 682A 29', 'A');
    v(1, '30AB 29', 'F');
    v(1, '28 30AB', 'B');
    v(2, '6709 9650 4F1A 793E', 'A');
    v(2, '28 6709 29', 'A');
    v(2, '30E6 29', 'F');
    v(2, '28 30E6', 'B');
    v(3, '5408 540D 4F1A 793E', 'A');
    v(3, '28 540D 29', 'A');
    v(3, '30E1 29', 'F');
    v(3, '28 30E1', 'B');
    v(4, '5408 8CC7 4F1A 793E', 'A');
    v(4, '28 8CC7 29', 'A');
    v(4, '30B7 29', 'F');
    v(4, '28 30B7', 'B');
    v(5, '5408 540C 4F1A 793E', 'A');
    v(5, '28 540C 29', 'A');
    v(5, '30C9 29', 'F');
    v(5, '28 30C9', 'B');
    v(6, '76F8 4E92 4F1A 793E', 'A');
    v(6, '28 76F8 29', 'A');
    v(6, '30BD 29', 'F');
    v(6, '28 30BD', 'B');
    v(7, '793E 56E3 6CD5 4EBA', 'A');
    v(7, '28 793E 29', 'A');
    v(7, '30B7 30E4 29', 'F');
    v(7, '28 30B7 30E4', 'B');
    v(8, '8CA1 56E3 6CD5 4EBA', 'A');
    v(8, '28 8CA1 29', 'A');
    v(8, '30B6 30A4 29', 'F');
    v(8, '28 30B6 30A4', 'B');
    v(9, '4E00 822C 793E 56E3 6CD5 4EBA', 'A');
    v(9, '28 4E00 793E 29', 'A');
    v(9, '30B7 30E4 29', 'F');
    v(9, '28 30B7 30E4', 'B');
    v(10, '4E00 822C 8CA1 56E3 6CD5 4EBA', 'A');
    v(10, '28 4E00 8CA1 29', 'A');
    v(10, '30B6 30A4 29', 'F');
    v(10, '28 30B6 30A4', 'B');
    v(11, '516C 76CA 793E 56E3 6CD5 4EBA', 'A');
    v(11, '28 516C 793E 29', 'A');
    v(11, '30B7 30E4 29', 'F');
    v(11, '28 30B7 30E4', 'B');
    v(12, '516C 76CA 8CA1 56E3 6CD5 4EBA', 'A');
    v(12, '28 516C 8CA1 29', 'A');
    v(12, '30B6 30A4 29', 'F');
    v(12, '28 30B6 30A4', 'B');
    v(13, '7279 5B9A 975E 55B6 5229 6D3B 52D5 6CD5 4EBA', 'A');
    v(13, '28 7279 975E 29', 'A');
    v(13, '30C8 30AF 30D2 29', 'F');
    v(13, '28 30C8 30AF 30D2', 'B');
    v(14, '533B 7642 6CD5 4EBA', 'A');
    v(14, '28 533B 29', 'A');
    v(14, '30A4 29', 'F');
    v(14, '28 30A4', 'B');
    v(15, '533B 7642 6CD5 4EBA 793E 56E3', 'A');
    v(15, '30A4 29', 'F');
    v(15, '28 30A4', 'B');
    v(16, '533B 7642 6CD5 4EBA 8CA1 56E3', 'A');
    v(16, '30A4 29', 'F');
    v(16, '28 30A4', 'B');
    v(17, '793E 4F1A 533B 7642 6CD5 4EBA', 'A');
    v(17, '30A4 29', 'F');
    v(17, '28 30A4', 'B');
    v(18, '793E 4F1A 798F 7949 6CD5 4EBA', 'A');
    v(18, '28 798F 29', 'A');
    v(18, '30D5 30AF 29', 'F');
    v(18, '28 30D5 30AF', 'B');
    v(19, '5B66 6821 6CD5 4EBA', 'A');
    v(19, '28 5B66 29', 'A');
    v(19, '30AC 30AF 29', 'F');
    v(19, '28 30AC 30AF', 'B');
    v(20, '5B97 6559 6CD5 4EBA', 'A');
    v(20, '28 5B97 29', 'A');
    v(20, '30B7 30E6 30A6 29', 'F');
    v(20, '28 30B7 30E6 30A6', 'B');
    v(21, '66F4 751F 4FDD 8B77 6CD5 4EBA', 'A');
    v(21, '30DB 30B4 29', 'F');
    v(21, '28 30DB 30B4', 'B');
    v(22, '72EC 7ACB 884C 653F 6CD5 4EBA', 'A');
    v(22, '30C9 30AF 29', 'F');
    v(22, '28 30C9 30AF', 'B');
    v(23, '5730 65B9 72EC 7ACB 884C 653F 6CD5 4EBA', 'A');
    v(23, '30C1 30C9 30AF 29', 'F');
    v(23, '28 30C1 30C9 30AF', 'B');
    v(24, '4E2D 671F 76EE 6A19 7BA1 7406 6CD5 4EBA', 'A');
    v(24, '30E2 30AF 29', 'F');
    v(24, '28 30E2 30AF', 'B');
    v(25, '56FD 7ACB 7814 7A76 958B 767A 6CD5 4EBA', 'A');
    v(25, '30B1 30F3 29', 'F');
    v(25, '28 30B1 30F3', 'B');
    v(26, '884C 653F 57F7 884C 6CD5 4EBA', 'A');
    v(26, '30B7 30C4 29', 'F');
    v(26, '28 30B7 30C4', 'B');
    v(27, '56FD 7ACB 5927 5B66 6CD5 4EBA', 'A');
    v(27, '30C0 30A4 29', 'F');
    v(27, '28 30C0 30A4', 'B');
    v(28, '516C 7ACB 5927 5B66 6CD5 4EBA', 'A');
    v(28, '30C0 30A4 29', 'F');
    v(28, '28 30C0 30A4', 'B');
    v(29, '5F01 8B77 58EB 6CD5 4EBA', 'A');
    v(29, '30D9 30F3 29', 'F');
    v(29, '28 30D9 30F3', 'B');
    v(30, '884C 653F 66F8 58EB 6CD5 4EBA', 'A');
    v(30, '30AE 30E8 29', 'F');
    v(30, '28 30AE 30E8', 'B');
    v(31, '53F8 6CD5 66F8 58EB 6CD5 4EBA', 'A');
    v(31, '30B7 30DB 30A6 29', 'F');
    v(31, '28 30B7 30DB 30A6', 'B');
    v(32, '7A0E 7406 58EB 6CD5 4EBA', 'A');
    v(32, '30BC 30A4 29', 'F');
    v(32, '28 30BC 30A4', 'B');
    v(33, '793E 4F1A 4FDD 967A 52B4 52D9 58EB 6CD5 4EBA', 'A');
    v(33, '30ED 30A6 30E0 29', 'F');
    v(33, '28 30ED 30A6 30E0', 'B');
    v(34, '8FB2 4E8B 7D44 5408 6CD5 4EBA', 'A');
    v(34, '30CE 30A6 29', 'F');
    v(34, '28 30CE 30A6', 'B');
    v(35, '7BA1 7406 7D44 5408 6CD5 4EBA', 'A');
    v(35, '30AB 30F3 30EA 29', 'F');
    v(35, '28 30AB 30F3 30EA', 'B');
    v(36, '6709 9650 8CAC 4EFB 4E2D 9593 6CD5 4EBA', 'A');
    v(36, '30C1 30E6 30A6 29', 'F');
    v(36, '28 30C1 30E6 30A6', 'B');
    v(37, '7121 9650 8CAC 4EFB 4E2D 9593 6CD5 4EBA', 'A');
    v(37, '30C1 30E6 30A6 29', 'F');
    v(37, '28 30C1 30E6 30A6', 'B');
    v(38, '6709 9650 8CAC 4EFB 4E8B 696D 7D44 5408', 'A');
    v(39, '5354 540C 7D44 5408', 'A');
    v(39, '28 5354 29', 'A');
    v(40, '8FB2 696D 5354 540C 7D44 5408', 'A');
    v(41, '6F01 696D 5354 540C 7D44 5408', 'A');
    v(42, '751F 6D3B 5354 540C 7D44 5408', 'A');
    v(43, '4FE1 7528 91D1 5EAB', 'A');
    commit;
end;
/

-- ==== 93_data_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 祝日の表（1955〜2099 年。dates_calendar 用）
-- tools/sql/gen_dates_ext.py で生成。手で編集しない。
set define off

delete from calendar_holiday;
insert all
  into calendar_holiday (hday, hname) values (DATE '1955-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1955-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1955-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1955-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1955-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1955-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1955-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1955-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1955-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1956-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1956-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1956-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1956-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1956-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1956-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1956-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1956-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1956-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1957-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1957-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1957-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1957-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1957-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1957-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1957-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1957-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1957-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1958-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1958-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1958-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1958-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1958-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1958-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1958-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1958-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1958-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1959-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1959-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1959-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1959-04-10', '結婚の儀')
  into calendar_holiday (hday, hname) values (DATE '1959-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1959-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1959-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1959-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1959-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1959-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1960-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1960-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1960-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1960-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1960-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1960-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1960-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1960-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1960-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1961-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1961-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1961-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1961-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1961-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1961-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1961-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1961-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1961-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1962-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1962-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1962-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1962-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1962-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1962-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1962-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1962-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1962-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1963-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1963-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1963-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1963-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1963-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1963-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1963-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1963-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1963-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1964-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1964-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1964-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1964-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1964-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1964-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1964-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1964-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1964-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1965-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1965-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1965-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1965-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1965-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1965-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1965-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1965-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1965-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1966-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1966-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1966-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1966-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1966-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1966-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1966-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1966-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1966-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1966-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1966-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1967-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1967-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1967-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1967-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1967-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1967-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1967-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1967-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1967-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1967-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1967-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1967-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1968-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1968-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1968-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1968-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1968-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1968-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1968-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1968-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1968-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1968-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1968-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1968-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1969-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1969-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1969-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1969-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1969-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1969-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1969-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1969-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1969-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1969-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1969-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1969-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1970-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1970-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1970-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1970-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1970-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1970-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1970-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1970-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1970-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1970-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1970-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1970-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1971-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1971-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1971-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1971-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1971-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1971-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1971-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1971-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1971-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1971-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1971-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1971-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1972-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1972-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1972-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1972-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1972-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1972-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1972-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1972-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1972-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1972-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1972-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1972-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1973-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1973-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1973-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1973-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1973-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1973-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '1973-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1973-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1973-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1973-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1973-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1973-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1973-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1973-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1974-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1974-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1974-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1974-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1974-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1974-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1974-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1974-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '1974-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1974-09-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1974-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1974-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1974-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1974-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1974-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1975-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1975-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1975-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1975-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1975-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1975-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1975-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1975-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1975-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1975-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1975-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1975-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1975-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1976-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1976-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1976-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1976-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1976-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1976-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1976-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1976-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1976-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1976-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1976-10-11', '休日')
  into calendar_holiday (hday, hname) values (DATE '1976-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1976-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1977-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1977-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1977-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1977-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1977-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1977-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1977-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1977-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1977-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1977-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1977-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1977-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1978-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1978-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '1978-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1978-01-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1978-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1978-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1978-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1978-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1978-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1978-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1978-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1978-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1978-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1978-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1979-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1979-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1979-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1979-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '1979-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1979-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1979-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '1979-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1979-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1979-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1979-09-24', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1979-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1979-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1979-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1980-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1980-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1980-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1980-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1980-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1980-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1980-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1980-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1980-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1980-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1980-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1980-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1980-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1981-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1981-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1981-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1981-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1981-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1981-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1981-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1981-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1981-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1981-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1981-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1981-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1981-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1982-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1982-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1982-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1982-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1982-03-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '1982-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1982-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1982-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1982-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1982-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1982-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1982-10-11', '休日')
  into calendar_holiday (hday, hname) values (DATE '1982-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1982-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1983-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1983-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1983-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1983-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1983-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1983-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1983-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1983-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1983-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1983-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1983-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1983-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1984-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1984-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '1984-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1984-01-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1984-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1984-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1984-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1984-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '1984-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1984-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1984-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1984-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1984-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1984-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1984-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1984-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1985-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1985-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1985-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1985-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1985-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1985-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1985-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1985-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '1985-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1985-09-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1985-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1985-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1985-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1985-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1985-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1986-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1986-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1986-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1986-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1986-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1986-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1986-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1986-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1986-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1986-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1986-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1986-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1986-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1987-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1987-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1987-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1987-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1987-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1987-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1987-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1987-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1987-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1987-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1987-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1987-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1987-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1988-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1988-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1988-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1988-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1988-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '1988-04-29', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1988-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1988-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1988-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1988-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1988-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1988-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1988-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1988-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1989-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1989-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '1989-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1989-01-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1989-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1989-02-24', '大喪の礼')
  into calendar_holiday (hday, hname) values (DATE '1989-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1989-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1989-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1989-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1989-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1989-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1989-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1989-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1989-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1989-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1989-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1990-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1990-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1990-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1990-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '1990-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1990-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1990-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '1990-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1990-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1990-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1990-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1990-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1990-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1990-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1990-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1990-11-12', '即位礼正殿の儀')
  into calendar_holiday (hday, hname) values (DATE '1990-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1990-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1990-12-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1991-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1991-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1991-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1991-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1991-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1991-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1991-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1991-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1991-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '1991-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1991-09-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1991-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1991-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1991-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1991-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1991-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1991-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1992-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1992-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1992-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1992-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1992-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1992-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1992-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1992-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1992-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1992-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1992-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1992-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1992-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1992-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1993-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1993-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1993-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1993-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1993-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1993-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1993-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1993-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1993-06-09', '結婚の儀')
  into calendar_holiday (hday, hname) values (DATE '1993-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1993-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1993-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1993-10-11', '休日')
  into calendar_holiday (hday, hname) values (DATE '1993-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1993-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1993-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1994-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1994-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1994-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1994-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1994-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1994-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1994-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1994-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1994-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1994-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1994-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1994-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1994-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1994-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1995-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1995-01-02', '休日')
select 1 from dual;
insert all
  into calendar_holiday (hday, hname) values (DATE '1995-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1995-01-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1995-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1995-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1995-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1995-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1995-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1995-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1995-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1995-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1995-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1995-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1995-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1995-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1996-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1996-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1996-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1996-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '1996-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1996-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1996-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1996-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1996-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1996-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '1996-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '1996-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1996-09-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '1996-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1996-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1996-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1996-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1996-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1996-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1997-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1997-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1997-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1997-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1997-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1997-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1997-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1997-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '1997-07-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '1997-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1997-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1997-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1997-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1997-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1997-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '1997-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1998-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1998-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1998-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1998-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1998-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1998-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1998-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1998-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1998-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '1998-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1998-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1998-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1998-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1998-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1998-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '1999-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '1999-01-15', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '1999-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '1999-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '1999-03-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '1999-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '1999-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '1999-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '1999-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '1999-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '1999-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '1999-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '1999-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '1999-10-11', '休日')
  into calendar_holiday (hday, hname) values (DATE '1999-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '1999-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '1999-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2000-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2000-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2000-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2000-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2000-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2000-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2000-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2000-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2000-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2000-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2000-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2000-10-09', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2000-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2000-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2000-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2001-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2001-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2001-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2001-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2001-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2001-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2001-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2001-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2001-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2001-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2001-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2001-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2001-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2001-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2001-10-08', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2001-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2001-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2001-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2001-12-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2002-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2002-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2002-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2002-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2002-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2002-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2002-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2002-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2002-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2002-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2002-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2002-09-16', '休日')
  into calendar_holiday (hday, hname) values (DATE '2002-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2002-10-14', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2002-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2002-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2002-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2002-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2003-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2003-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2003-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2003-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2003-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2003-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2003-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2003-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2003-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2003-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2003-10-13', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2003-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2003-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2003-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2003-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2004-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2004-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2004-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2004-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2004-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2004-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2004-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2004-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2004-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2004-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2004-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2004-10-11', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2004-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2004-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2004-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2005-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2005-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2005-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2005-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2005-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2005-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2005-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2005-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2005-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2005-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2005-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2005-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2005-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2005-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2005-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2005-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2006-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2006-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2006-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2006-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2006-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2006-04-29', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2006-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2006-05-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2006-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2006-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2006-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2006-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2006-10-09', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2006-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2006-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2006-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2007-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2007-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2007-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2007-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2007-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2007-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2007-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2007-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2007-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2007-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2007-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2007-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2007-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2007-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2007-10-08', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2007-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2007-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2007-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2007-12-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2008-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2008-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2008-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2008-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2008-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2008-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2008-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2008-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2008-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2008-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2008-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2008-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2008-10-13', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2008-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2008-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2008-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2008-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2009-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2009-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2009-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2009-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2009-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2009-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2009-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2009-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2009-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2009-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2009-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2009-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2009-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2009-10-12', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2009-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2009-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2009-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2010-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2010-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2010-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2010-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2010-03-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2010-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2010-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2010-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2010-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2010-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2010-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2010-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2010-10-11', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2010-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2010-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2010-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2011-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2011-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2011-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2011-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2011-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2011-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2011-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2011-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2011-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2011-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2011-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2011-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2011-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2011-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2011-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2012-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2012-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2012-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2012-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2012-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2012-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2012-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2012-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2012-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2012-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2012-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2012-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2012-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2012-10-08', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2012-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2012-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2012-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2012-12-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2013-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2013-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2013-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2013-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2013-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2013-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2013-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2013-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2013-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2013-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2013-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2013-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2013-10-14', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2013-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2013-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2013-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2013-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2014-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2014-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2014-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2014-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2014-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2014-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2014-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2014-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2014-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2014-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2014-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2014-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2014-10-13', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2014-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2014-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2014-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2014-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2015-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2015-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2015-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2015-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2015-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2015-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2015-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2015-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2015-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2015-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2015-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2015-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2015-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2015-10-12', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2015-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2015-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2015-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2016-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2016-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2016-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2016-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2016-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2016-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2016-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2016-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2016-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2016-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2016-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2016-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2016-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2016-10-10', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2016-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2016-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2016-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2017-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2017-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2017-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2017-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2017-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2017-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2017-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2017-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2017-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2017-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2017-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2017-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2017-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2017-10-09', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2017-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2017-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2017-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2018-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2018-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2018-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2018-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2018-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2018-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2018-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2018-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2018-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2018-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2018-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2018-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2018-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2018-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2018-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2018-10-08', '体育の日')
  into calendar_holiday (hday, hname) values (DATE '2018-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2018-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2018-12-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2018-12-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2019-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2019-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2019-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2019-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2019-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2019-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2019-05-01', '休日（祝日扱い）')
  into calendar_holiday (hday, hname) values (DATE '2019-05-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2019-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2019-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2019-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2019-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2019-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2019-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2019-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2019-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2019-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2019-10-14', '体育の日（スポーツの日）')
  into calendar_holiday (hday, hname) values (DATE '2019-10-22', '休日（祝日扱い）')
  into calendar_holiday (hday, hname) values (DATE '2019-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2019-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2019-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2020-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2020-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2020-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2020-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2020-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2020-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2020-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2020-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2020-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2020-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2020-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2020-07-23', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2020-07-24', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2020-08-10', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2020-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2020-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2020-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2020-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2021-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2021-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2021-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2021-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2021-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2021-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2021-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2021-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2021-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2021-07-22', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2021-07-23', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2021-08-08', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2021-08-09', '休日')
  into calendar_holiday (hday, hname) values (DATE '2021-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2021-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2021-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2021-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2022-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2022-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2022-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2022-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2022-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2022-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2022-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2022-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2022-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2022-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2022-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2022-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2022-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2022-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2022-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2022-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2023-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2023-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2023-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2023-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2023-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2023-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2023-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2023-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2023-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2023-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2023-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2023-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2023-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2023-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2023-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2023-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2023-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2024-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2024-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2024-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2024-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2024-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2024-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2024-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2024-05-03', '憲法記念日')
select 1 from dual;
insert all
  into calendar_holiday (hday, hname) values (DATE '2024-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2024-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2024-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2024-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2024-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2024-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2024-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2024-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2024-09-23', '休日')
  into calendar_holiday (hday, hname) values (DATE '2024-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2024-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2024-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2024-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2025-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2025-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2025-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2025-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2025-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2025-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2025-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2025-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2025-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2025-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2025-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2025-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2025-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2025-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2025-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2025-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2025-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2025-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2025-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2026-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2026-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2026-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2026-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2026-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2026-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2026-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2026-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2026-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2026-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2026-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2026-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2026-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2026-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2026-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2026-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2026-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2026-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2027-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2027-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2027-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2027-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2027-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2027-03-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2027-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2027-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2027-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2027-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2027-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2027-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2027-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2027-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2027-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2027-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2027-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2028-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2028-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2028-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2028-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2028-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2028-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2028-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2028-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2028-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2028-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2028-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2028-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2028-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2028-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2028-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2028-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2029-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2029-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2029-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2029-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2029-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2029-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2029-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2029-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2029-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2029-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2029-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2029-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2029-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2029-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2029-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2029-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2029-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2029-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2029-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2030-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2030-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2030-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2030-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2030-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2030-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2030-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2030-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2030-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2030-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2030-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2030-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2030-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2030-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2030-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2030-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2030-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2030-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2030-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2031-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2031-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2031-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2031-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2031-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2031-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2031-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2031-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2031-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2031-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2031-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2031-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2031-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2031-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2031-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2031-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2031-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2031-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2031-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2032-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2032-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2032-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2032-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2032-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2032-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2032-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2032-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2032-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2032-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2032-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2032-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2032-09-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2032-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2032-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2032-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2032-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2033-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2033-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2033-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2033-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2033-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2033-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2033-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2033-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2033-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2033-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2033-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2033-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2033-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2033-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2033-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2033-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2033-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2034-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2034-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2034-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2034-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2034-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2034-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2034-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2034-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2034-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2034-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2034-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2034-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2034-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2034-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2034-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2034-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2034-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2035-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2035-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2035-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2035-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2035-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2035-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2035-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2035-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2035-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2035-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2035-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2035-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2035-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2035-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2035-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2035-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2035-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2035-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2035-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2036-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2036-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2036-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2036-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2036-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2036-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2036-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2036-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2036-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2036-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2036-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2036-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2036-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2036-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2036-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2036-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2036-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2036-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2037-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2037-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2037-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2037-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2037-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2037-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2037-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2037-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2037-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2037-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2037-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2037-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2037-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2037-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2037-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2037-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2037-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2037-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2038-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2038-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2038-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2038-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2038-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2038-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2038-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2038-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2038-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2038-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2038-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2038-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2038-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2038-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2038-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2038-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2039-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2039-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2039-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2039-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2039-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2039-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2039-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2039-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2039-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2039-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2039-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2039-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2039-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2039-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2039-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2039-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2040-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2040-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2040-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2040-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2040-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2040-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2040-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2040-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2040-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2040-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2040-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2040-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2040-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2040-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2040-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2040-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2040-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2040-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2041-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2041-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2041-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2041-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2041-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2041-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2041-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2041-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2041-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2041-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2041-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2041-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2041-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2041-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2041-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2041-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2041-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2041-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2041-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2042-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2042-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2042-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2042-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2042-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2042-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2042-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2042-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2042-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2042-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2042-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2042-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2042-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2042-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2042-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2042-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2042-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2042-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2042-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2043-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2043-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2043-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2043-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2043-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2043-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2043-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2043-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2043-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2043-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2043-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2043-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2043-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2043-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2043-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2043-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2043-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2043-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2044-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2044-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2044-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2044-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2044-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2044-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2044-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2044-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2044-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2044-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2044-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2044-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2044-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2044-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2044-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2044-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2044-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2045-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2045-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2045-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2045-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2045-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2045-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2045-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2045-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2045-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2045-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2045-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2045-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2045-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2045-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2045-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2045-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2045-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2046-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2046-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2046-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2046-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2046-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2046-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2046-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2046-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2046-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2046-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2046-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2046-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2046-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2046-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2046-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2046-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2046-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2046-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2046-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2047-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2047-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2047-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2047-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2047-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2047-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2047-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2047-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2047-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2047-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2047-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2047-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2047-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2047-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2047-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2047-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2047-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2047-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2047-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2048-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2048-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2048-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2048-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2048-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2048-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2048-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2048-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2048-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2048-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2048-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2048-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2048-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2048-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2048-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2048-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2048-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2048-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2049-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2049-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2049-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2049-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2049-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2049-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2049-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2049-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2049-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2049-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2049-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2049-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2049-09-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2049-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2049-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2049-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2049-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2050-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2050-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2050-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2050-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2050-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2050-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2050-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2050-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2050-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2050-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2050-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2050-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2050-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2050-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2050-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2050-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2050-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2051-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2051-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2051-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2051-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2051-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2051-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2051-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2051-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2051-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2051-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2051-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2051-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2051-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2051-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2051-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2051-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2051-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2052-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2052-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2052-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2052-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2052-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2052-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2052-04-29', '昭和の日')
select 1 from dual;
insert all
  into calendar_holiday (hday, hname) values (DATE '2052-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2052-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2052-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2052-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2052-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2052-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2052-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2052-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2052-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2052-09-23', '休日')
  into calendar_holiday (hday, hname) values (DATE '2052-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2052-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2052-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2052-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2053-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2053-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2053-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2053-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2053-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2053-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2053-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2053-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2053-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2053-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2053-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2053-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2053-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2053-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2053-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2053-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2053-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2053-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2053-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2054-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2054-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2054-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2054-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2054-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2054-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2054-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2054-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2054-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2054-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2054-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2054-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2054-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2054-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2054-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2054-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2054-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2054-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2055-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2055-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2055-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2055-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2055-03-21', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2055-03-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2055-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2055-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2055-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2055-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2055-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2055-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2055-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2055-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2055-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2055-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2055-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2056-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2056-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2056-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2056-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2056-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2056-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2056-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2056-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2056-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2056-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2056-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2056-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2056-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2056-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2056-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2056-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2057-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2057-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2057-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2057-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2057-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2057-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2057-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2057-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2057-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2057-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2057-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2057-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2057-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2057-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2057-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2057-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2057-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2057-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2058-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2058-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2058-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2058-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2058-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2058-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2058-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2058-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2058-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2058-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2058-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2058-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2058-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2058-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2058-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2058-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2058-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2058-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2058-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2059-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2059-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2059-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2059-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2059-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2059-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2059-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2059-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2059-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2059-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2059-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2059-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2059-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2059-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2059-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2059-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2059-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2059-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2059-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2060-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2060-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2060-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2060-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2060-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2060-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2060-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2060-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2060-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2060-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2060-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2060-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2060-09-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2060-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2060-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2060-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2060-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2061-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2061-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2061-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2061-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2061-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2061-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2061-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2061-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2061-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2061-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2061-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2061-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2061-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2061-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2061-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2061-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2061-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2062-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2062-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2062-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2062-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2062-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2062-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2062-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2062-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2062-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2062-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2062-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2062-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2062-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2062-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2062-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2062-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2062-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2063-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2063-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2063-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2063-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2063-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2063-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2063-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2063-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2063-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2063-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2063-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2063-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2063-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2063-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2063-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2063-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2063-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2063-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2063-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2064-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2064-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2064-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2064-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2064-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2064-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2064-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2064-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2064-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2064-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2064-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2064-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2064-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2064-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2064-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2064-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2064-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2064-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2065-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2065-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2065-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2065-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2065-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2065-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2065-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2065-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2065-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2065-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2065-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2065-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2065-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2065-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2065-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2065-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2065-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2066-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2066-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2066-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2066-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2066-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2066-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2066-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2066-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2066-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2066-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2066-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2066-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2066-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2066-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2066-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2066-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2067-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2067-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2067-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2067-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2067-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2067-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2067-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2067-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2067-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2067-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2067-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2067-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2067-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2067-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2067-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2067-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2067-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2068-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2068-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2068-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2068-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2068-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2068-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2068-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2068-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2068-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2068-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2068-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2068-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2068-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2068-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2068-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2068-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2068-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2068-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2069-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2069-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2069-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2069-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2069-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2069-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2069-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2069-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2069-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2069-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2069-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2069-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2069-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2069-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2069-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2069-09-23', '休日')
  into calendar_holiday (hday, hname) values (DATE '2069-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2069-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2069-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2069-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2070-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2070-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2070-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2070-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2070-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2070-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2070-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2070-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2070-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2070-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2070-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2070-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2070-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2070-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2070-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2070-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2070-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2070-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2070-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2071-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2071-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2071-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2071-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2071-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2071-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2071-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2071-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2071-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2071-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2071-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2071-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2071-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2071-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2071-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2071-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2071-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2071-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2072-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2072-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2072-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2072-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2072-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2072-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2072-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2072-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2072-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2072-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2072-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2072-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2072-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2072-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2072-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2072-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2072-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2073-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2073-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2073-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2073-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2073-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2073-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2073-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2073-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2073-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2073-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2073-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2073-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2073-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2073-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2073-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2073-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2073-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2074-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2074-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2074-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2074-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2074-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2074-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2074-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2074-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2074-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2074-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2074-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2074-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2074-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2074-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2074-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2074-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2074-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2074-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2074-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2075-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2075-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2075-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2075-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2075-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2075-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2075-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2075-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2075-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2075-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2075-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2075-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2075-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2075-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2075-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2075-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2075-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2075-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2075-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2076-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2076-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2076-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2076-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2076-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2076-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2076-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2076-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2076-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2076-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2076-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2076-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2076-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2076-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2076-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2076-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2076-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2076-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2077-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2077-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2077-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2077-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2077-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2077-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2077-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2077-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2077-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2077-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2077-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2077-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2077-09-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2077-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2077-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2077-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2077-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2078-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2078-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2078-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2078-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2078-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2078-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2078-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2078-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2078-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2078-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2078-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2078-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2078-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2078-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2078-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2078-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2078-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2079-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2079-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2079-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2079-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2079-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2079-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2079-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2079-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2079-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2079-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2079-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2079-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2079-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2079-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2079-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2079-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2079-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2080-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2080-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2080-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2080-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2080-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2080-03-20', '春分の日')
select 1 from dual;
insert all
  into calendar_holiday (hday, hname) values (DATE '2080-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2080-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2080-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2080-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2080-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2080-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2080-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2080-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2080-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2080-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2080-09-23', '休日')
  into calendar_holiday (hday, hname) values (DATE '2080-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2080-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2080-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2080-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2081-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2081-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2081-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2081-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2081-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2081-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2081-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2081-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2081-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2081-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2081-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2081-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2081-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2081-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2081-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2081-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2081-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2081-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2081-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2082-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2082-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2082-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2082-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2082-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2082-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2082-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2082-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2082-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2082-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2082-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2082-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2082-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2082-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2082-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2082-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2082-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2083-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2083-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2083-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2083-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2083-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2083-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2083-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2083-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2083-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2083-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2083-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2083-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2083-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2083-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2083-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2083-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2084-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2084-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2084-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2084-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2084-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2084-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2084-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2084-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2084-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2084-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2084-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2084-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2084-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2084-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2084-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2084-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2085-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2085-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2085-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2085-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2085-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2085-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2085-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2085-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2085-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2085-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2085-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2085-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2085-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2085-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2085-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2085-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2085-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2085-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2086-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2086-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2086-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2086-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2086-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2086-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2086-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2086-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2086-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2086-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2086-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2086-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2086-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2086-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2086-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2086-09-23', '休日')
  into calendar_holiday (hday, hname) values (DATE '2086-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2086-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2086-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2086-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2087-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2087-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2087-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2087-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2087-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2087-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2087-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2087-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2087-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2087-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2087-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2087-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2087-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2087-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2087-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2087-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2087-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2087-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2087-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2088-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2088-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2088-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2088-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2088-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2088-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2088-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2088-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2088-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2088-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2088-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2088-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2088-09-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2088-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2088-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2088-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2088-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2089-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2089-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2089-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2089-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2089-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2089-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2089-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2089-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2089-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2089-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2089-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2089-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2089-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2089-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2089-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2089-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2089-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2090-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2090-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2090-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2090-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2090-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2090-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2090-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2090-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2090-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2090-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2090-07-17', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2090-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2090-09-18', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2090-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2090-10-09', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2090-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2090-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2091-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2091-01-08', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2091-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2091-02-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2091-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2091-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2091-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2091-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2091-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2091-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2091-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2091-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2091-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2091-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2091-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2091-09-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2091-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2091-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2091-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2092-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2092-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2092-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2092-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2092-03-19', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2092-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2092-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2092-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2092-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2092-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2092-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2092-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2092-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2092-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2092-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2092-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2092-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2092-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2093-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2093-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2093-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2093-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2093-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2093-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2093-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2093-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2093-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2093-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2093-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2093-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2093-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2093-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2093-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2093-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2093-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2094-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2094-01-11', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2094-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2094-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2094-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2094-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2094-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2094-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2094-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2094-07-19', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2094-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2094-09-20', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2094-09-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2094-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2094-10-11', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2094-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2094-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2095-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2095-01-10', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2095-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2095-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2095-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2095-03-21', '休日')
  into calendar_holiday (hday, hname) values (DATE '2095-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2095-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2095-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2095-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2095-07-18', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2095-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2095-09-19', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2095-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2095-10-10', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2095-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2095-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2096-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2096-01-02', '休日')
  into calendar_holiday (hday, hname) values (DATE '2096-01-09', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2096-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2096-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2096-03-19', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2096-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2096-04-30', '休日')
  into calendar_holiday (hday, hname) values (DATE '2096-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2096-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2096-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2096-07-16', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2096-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2096-09-17', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2096-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2096-10-08', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2096-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2096-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2097-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2097-01-14', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2097-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2097-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2097-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2097-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2097-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2097-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2097-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2097-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2097-07-15', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2097-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2097-08-12', '休日')
  into calendar_holiday (hday, hname) values (DATE '2097-09-16', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2097-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2097-09-23', '休日')
  into calendar_holiday (hday, hname) values (DATE '2097-10-14', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2097-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2097-11-04', '休日')
  into calendar_holiday (hday, hname) values (DATE '2097-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2098-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2098-01-13', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2098-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2098-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2098-02-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2098-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2098-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2098-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2098-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2098-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2098-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2098-07-21', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2098-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2098-09-15', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2098-09-22', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2098-10-13', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2098-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2098-11-23', '勤労感謝の日')
  into calendar_holiday (hday, hname) values (DATE '2098-11-24', '休日')
  into calendar_holiday (hday, hname) values (DATE '2099-01-01', '元日')
  into calendar_holiday (hday, hname) values (DATE '2099-01-12', '成人の日')
  into calendar_holiday (hday, hname) values (DATE '2099-02-11', '建国記念の日')
  into calendar_holiday (hday, hname) values (DATE '2099-02-23', '天皇誕生日')
  into calendar_holiday (hday, hname) values (DATE '2099-03-20', '春分の日')
  into calendar_holiday (hday, hname) values (DATE '2099-04-29', '昭和の日')
  into calendar_holiday (hday, hname) values (DATE '2099-05-03', '憲法記念日')
  into calendar_holiday (hday, hname) values (DATE '2099-05-04', 'みどりの日')
  into calendar_holiday (hday, hname) values (DATE '2099-05-05', 'こどもの日')
  into calendar_holiday (hday, hname) values (DATE '2099-05-06', '休日')
  into calendar_holiday (hday, hname) values (DATE '2099-07-20', '海の日')
  into calendar_holiday (hday, hname) values (DATE '2099-08-11', '山の日')
  into calendar_holiday (hday, hname) values (DATE '2099-09-21', '敬老の日')
  into calendar_holiday (hday, hname) values (DATE '2099-09-22', '休日')
  into calendar_holiday (hday, hname) values (DATE '2099-09-23', '秋分の日')
  into calendar_holiday (hday, hname) values (DATE '2099-10-12', 'スポーツの日')
  into calendar_holiday (hday, hname) values (DATE '2099-11-03', '文化の日')
  into calendar_holiday (hday, hname) values (DATE '2099-11-23', '勤労感謝の日')
select 1 from dual;
COMMIT;

-- ==== 99_finish.sql ====
-- JP Hikari Kit SQL 版（Oracle）: 仕上げ（コンパイルの確認と権限）

-- コンパイルエラーがあれば止める
declare
    n number;
begin
    select count(*) into n from user_errors where attribute = 'ERROR';
    if n > 0 then
        raise_application_error(-20999, 'コンパイルエラーが ' || n || ' 件あります（select * from user_errors で確認）');
    end if;
end;
/

-- 関数・型・表を、ほかのユーザーも使えるようにする（使わせたくなければここを消して、必要な人にだけ grant する）
declare
begin
    for r in (select object_name from user_objects
               where object_type in ('FUNCTION', 'TYPE') and object_name not like 'SYS\_%' escape '\') loop
        execute immediate 'grant execute on "' || r.object_name || '" to public';
    end loop;
    for r in (select table_name from user_tables where table_name in ('PHONE_AREA_RULE', 'CP932_BITMAP', 'ZENGIN_ABBREVIATION',
                                    'NAYOSE_COMPAT', 'NAYOSE_KANJI', 'NAYOSE_KANA', 'NAYOSE_CORP', 'NAYOSE_CORP_VARIANT',
                                    'CALENDAR_HOLIDAY', 'KOYOMI_MONTH', 'KOYOMI_TERM', 'KOYOMI_ZASSETSU', 'KOYOMI_ZASSETSU_NAME')) loop
        execute immediate 'grant select on "' || r.table_name || '" to public';
    end loop;
end;
/

