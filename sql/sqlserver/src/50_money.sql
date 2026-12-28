-- JP Hikari Kit SQL 版（SQL Server）: 金額モジュール（消費税・端数処理・漢数字）
-- 手本は Java 版 com.mileagetechno.hikarikit.money。すべて整数（bigint）で計算し、浮動小数点は使わない。
-- 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外・不正な引数は INVALID。
-- 端数処理 mode: 0=切り捨て（0 に近いほう） 1=四捨五入（0.5 は 0 から遠いほう） 2=切り上げ（0 から遠いほう） 3=銀行型（0.5 は偶数へ）
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- numerator / denominator を端数処理して整数にする（denominator は正）
CREATE OR ALTER FUNCTION hikarikit.money_tax_round(@numerator bigint, @denominator bigint, @mode int) RETURNS bigint
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @a bigint, @q bigint, @r bigint, @up bit, @v bigint;
    IF @mode < 0 OR @mode > 3
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 端数処理の番号が不正です: ' + CAST(@mode AS nvarchar(20)));
        RETURN NULL;
    END;
    IF @denominator <= 0
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-MONEY-0003] 割る数は正にしてください: ' + CAST(@denominator AS nvarchar(30)));
        RETURN NULL;
    END;
    IF @numerator = -9223372036854775807 - 1
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0005] 範囲外です');
        RETURN NULL;
    END;
    SET @a = ABS(@numerator);
    SET @q = @a / @denominator;
    SET @r = @a % @denominator;
    SET @up = CASE @mode
        WHEN 0 THEN 0
        WHEN 2 THEN CASE WHEN @r > 0 THEN 1 ELSE 0 END
        WHEN 1 THEN CASE WHEN @r >= @denominator - @r THEN 1 ELSE 0 END
        ELSE CASE WHEN @r > @denominator - @r OR (@r = @denominator - @r AND @q % 2 = 1) THEN 1 ELSE 0 END
    END;
    SET @v = CASE WHEN @up = 1 THEN @q + 1 ELSE @q END;
    RETURN CASE WHEN @numerator < 0 THEN -@v ELSE @v END;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._money_check_amount(@a bigint) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @a <= -1000000000000000 OR @a >= 1000000000000000
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-MONEY-0001] 金額が範囲外です（絶対値 1,000 兆円未満）: ' + CAST(@a AS nvarchar(30)));
        RETURN NULL;
    END;
    RETURN 0;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._money_check_rate(@rate int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @rate < 0 OR @rate > 100
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-MONEY-0002] 税率が範囲外です（0〜100）: ' + CAST(@rate AS nvarchar(20)));
        RETURN NULL;
    END;
    RETURN 0;
END;
GO

-- 端数処理の番号の検査。手本の実行役と同じく、金額・税率の検査より先に呼ぶ（番号が分かれる。止まる入力は変わらない: 最後の money_tax_round が同じ検査をする）
CREATE OR ALTER FUNCTION hikarikit._money_check_mode(@mode int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @mode < 0 OR @mode > 3
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 端数処理の番号が不正です: ' + CAST(@mode AS nvarchar(20)));
        RETURN NULL;
    END;
    RETURN 0;
END;
GO

-- 税抜金額の消費税（外税）。税込は net ＋ 戻り値
CREATE OR ALTER FUNCTION hikarikit.money_tax_tax_of_net(@net bigint, @rate int, @mode int = 0) RETURNS bigint
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._money_check_mode(@mode);
    SET @e = hikarikit._money_check_amount(@net);
    SET @e = hikarikit._money_check_rate(@rate);
    RETURN hikarikit.money_tax_round(@net * @rate, 100, @mode);
END;
GO

-- 税抜 → 税込
CREATE OR ALTER FUNCTION hikarikit.money_tax_gross_of_net(@net bigint, @rate int, @mode int = 0) RETURNS bigint
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN @net + hikarikit.money_tax_tax_of_net(@net, @rate, @mode);
END;
GO

-- 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
CREATE OR ALTER FUNCTION hikarikit.money_tax_tax_in_gross(@gross bigint, @rate int, @mode int = 0) RETURNS bigint
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._money_check_mode(@mode);
    SET @e = hikarikit._money_check_amount(@gross);
    SET @e = hikarikit._money_check_rate(@rate);
    RETURN hikarikit.money_tax_round(@gross * @rate, 100 + @rate, @mode);
END;
GO

-- 税込 → 税抜
CREATE OR ALTER FUNCTION hikarikit.money_tax_net_of_gross(@gross bigint, @rate int, @mode int = 0) RETURNS bigint
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN @gross - hikarikit.money_tax_tax_in_gross(@gross, @rate, @mode);
END;
GO

-- インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
-- lines: 明細の文字列。「税率:金額」をコンマ（または ;）でつなぐ。例 N'10:1000,8:500'（STRING_AGG(CONCAT(rate, ':', amount), ',') で作れる）。
-- inclusive が 1 なら明細の金額は税込、0 なら税抜。戻り値は税率の大きい順の合計（10% → 8% → …）。ord は並び順（1 から）
--   SELECT * FROM hikarikit.money_tax_invoice(N'10:1000,8:500', 0, 0) ORDER BY ord;
CREATE OR ALTER FUNCTION hikarikit.money_tax_invoice(@lines nvarchar(max), @inclusive bit = 0, @mode int = 0)
RETURNS @out TABLE (rate int, net bigint, tax bigint, gross bigint, ord int)
AS
BEGIN
    DECLARE @e int, @code nvarchar(20);
    DECLARE @t TABLE (rate int, amount bigint);
    DECLARE @p TABLE (seq int, rate_ok bit, amt_ok bit, rate_v bigint, amt_v bigint);
    IF @lines IS NOT NULL
    BEGIN
        -- 欄ごとに「整数として読めるか（64 ビットに入る。読めなければ NULL）」と値を取る（STRING_SPLIT の並び順で seq を付ける）
        INSERT INTO @p (seq, rate_ok, amt_ok, rate_v, amt_v)
        SELECT ROW_NUMBER() OVER (ORDER BY (SELECT NULL)),
               CASE WHEN c.r = N'' OR TRY_CAST(c.r AS bigint) IS NULL THEN 0 ELSE 1 END,
               CASE WHEN c.a = N'' OR TRY_CAST(c.a AS bigint) IS NULL THEN 0 ELSE 1 END,
               CASE WHEN c.r = N'' THEN NULL ELSE TRY_CAST(c.r AS bigint) END, CASE WHEN c.a = N'' THEN NULL ELSE TRY_CAST(c.a AS bigint) END
          FROM (SELECT s.value AS v FROM STRING_SPLIT(REPLACE(@lines, N';', N','), N',') s WHERE LTRIM(RTRIM(s.value)) <> N'') x
         CROSS APPLY (SELECT LTRIM(RTRIM(LEFT(x.v, CHARINDEX(N':', x.v + N':') - 1))) AS r,
                             LTRIM(RTRIM(SUBSTRING(x.v, CHARINDEX(N':', x.v + N':') + 1, 100))) AS a) c;
        -- 手本の実行役と同じ順: 端数処理の番号 → 欄が整数か（読めない欄は HK-MONEY-0006）→ 行の順に 金額・税率
        IF EXISTS (SELECT 1 FROM @p) SET @e = hikarikit._money_check_mode(@mode);
        IF EXISTS (SELECT 1 FROM @p WHERE rate_ok = 0 OR amt_ok = 0)
            SET @e = hikarikit._raise(N'INVALID: [HK-MONEY-0006] 明細の税率・金額が整数ではありません: ' + LEFT(@lines, 40));
        SELECT TOP (1) @code = CASE WHEN amt_v <= -1000000000000000 OR amt_v >= 1000000000000000 THEN N'HK-MONEY-0001' ELSE N'HK-MONEY-0002' END
          FROM @p WHERE rate_v < 0 OR rate_v > 100 OR amt_v <= -1000000000000000 OR amt_v >= 1000000000000000 ORDER BY seq;
        IF @code IS NOT NULL
            SET @e = hikarikit._raise(N'INVALID: [' + @code + N'] 明細の税率（0〜100）または金額（絶対値 1,000 兆円未満）が不正です: ' + @lines);
        INSERT INTO @t (rate, amount) SELECT CAST(rate_v AS int), amt_v FROM @p;
        INSERT INTO @out (rate, net, tax, gross, ord)
        SELECT g.rate,
               CASE WHEN @inclusive = 1 THEN g.total - c.tx ELSE g.total END,
               c.tx,
               CASE WHEN @inclusive = 1 THEN g.total ELSE g.total + c.tx END,
               ROW_NUMBER() OVER (ORDER BY g.rate DESC)
          FROM (SELECT rate, SUM(amount) AS total FROM @t GROUP BY rate) g
         CROSS APPLY (SELECT CASE WHEN @inclusive = 1 THEN hikarikit.money_tax_tax_in_gross(g.total, g.rate, @mode)
                                  ELSE hikarikit.money_tax_tax_of_net(g.total, g.rate, @mode) END AS tx) c;
    END;
    RETURN;
END;
GO

-- 数を漢数字・大字で書く内部（0 以上 1 京未満）
CREATE OR ALTER FUNCTION hikarikit._kanji_build(@n bigint, @daiji bit) RETURNS nvarchar(100)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @out nvarchar(100) = N'', @pw bigint, @g int, @d int, @dg nvarchar(1), @gi int = 4, @k int;
    IF @n < 0 OR @n >= 10000000000000000
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-MONEY-0004] 範囲外です（0 以上 1 京未満）: ' + CAST(@n AS nvarchar(30)));
        RETURN NULL;
    END;
    IF @n = 0 RETURN N'零';
    WHILE @gi >= 1
    BEGIN
        SET @pw = CHOOSE(@gi, CAST(1 AS bigint), CAST(10000 AS bigint), CAST(100000000 AS bigint), CAST(1000000000000 AS bigint));
        SET @g = CAST((@n / @pw) % 10000 AS int);
        IF @g <> 0
        BEGIN
            SET @k = 1;
            WHILE @k <= 4
            BEGIN
                SET @d = (@g / CHOOSE(@k, 1000, 100, 10, 1)) % 10;
                IF @d <> 0
                BEGIN
                    IF NOT (@d = 1 AND @k < 4 AND @daiji = 0)
                    BEGIN
                        SET @dg = SUBSTRING(N'〇一二三四五六七八九', @d + 1, 1);
                        IF @daiji = 1
                            SET @dg = CASE @d WHEN 1 THEN N'壱' WHEN 2 THEN N'弐' WHEN 3 THEN N'参' ELSE @dg END;
                        SET @out += @dg;
                    END;
                    SET @out += CASE WHEN @daiji = 1 AND @k = 3 THEN N'拾' ELSE CHOOSE(@k, N'千', N'百', N'十', N'') END;
                END;
                SET @k += 1;
            END;
            SET @out += CHOOSE(@gi, N'', N'万', N'億', N'兆');
        END;
        SET @gi -= 1;
    END;
    RETURN @out;
END;
GO

-- 漢数字（12345 → 一万二千三百四十五）。0 は「零」。0 以上 1 京未満
CREATE OR ALTER FUNCTION hikarikit.money_kanji_numbers_to_kanji(@n bigint) RETURNS nvarchar(100)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._kanji_build(@n, 0);
END;
GO

-- 大字（12345 → 壱万弐千参百四拾五）。0 は「零」。0 以上 1 京未満
CREATE OR ALTER FUNCTION hikarikit.money_kanji_numbers_to_daiji(@n bigint) RETURNS nvarchar(100)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._kanji_build(@n, 1);
END;
GO

-- 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上 1 京未満）
CREATE OR ALTER FUNCTION hikarikit.money_kanji_numbers_receipt_amount(@n bigint) RETURNS nvarchar(100)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @n <= 0 OR @n >= 10000000000000000
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-MONEY-0005] 金額が範囲外です（1 以上 1 京未満）: ' + CAST(@n AS nvarchar(30)));
        RETURN NULL;
    END;
    RETURN N'金' + hikarikit._kanji_build(@n, 1) + N'円也';
END;
GO

-- 3 桁区切り（-1234567 → -1,234,567）
CREATE OR ALTER FUNCTION hikarikit.money_kanji_numbers_with_commas(@n bigint) RETURNS nvarchar(40)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @s nvarchar(30), @out nvarchar(40) = N'', @i int, @len int;
    IF @n = -9223372036854775807 - 1
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0005] 範囲外です');
        RETURN NULL;
    END;
    SET @s = CAST(ABS(@n) AS nvarchar(30));
    SET @len = LEN(@s);
    SET @i = 1;
    WHILE @i <= @len
    BEGIN
        SET @out += SUBSTRING(@s, @i, 1);
        IF (@len - @i) % 3 = 0 AND @i < @len SET @out += N',';
        SET @i += 1;
    END;
    RETURN CASE WHEN @n < 0 THEN N'-' ELSE N'' END + @out;
END;
GO
