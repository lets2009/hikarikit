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
