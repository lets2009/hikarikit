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
