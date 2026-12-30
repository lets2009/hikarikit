-- JP Hikari Kit SQL 版（Oracle）: 名寄せモジュール（ゆれをそろえる正規化）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose.Nayose。手順は 説明書_名寄せモジュール.md。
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
