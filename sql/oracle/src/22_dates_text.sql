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
