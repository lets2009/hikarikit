-- JP Hikari Kit SQL 版: 名寄せモジュール（ゆれをそろえる正規化）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose.Nayose。手順は 説明書_名寄せモジュール.md。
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
