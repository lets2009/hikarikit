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
