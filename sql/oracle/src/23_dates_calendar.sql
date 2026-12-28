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
