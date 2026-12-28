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
