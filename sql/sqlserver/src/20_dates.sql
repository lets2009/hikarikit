-- JP Hikari Kit SQL 版（SQL Server）: 日付モジュール（和暦・祝日・営業日・年齢）
-- 手本は Java 版 com.mileagetechno.hikarikit.date。日付は date 型（時刻・タイムゾーンに左右されない）。
-- 引数の省略: T-SQL のスカラー関数は、省略する引数に DEFAULT と書く（例 hikarikit.dates_wareki_format(@d, DEFAULT)）。
-- 営業日の休みの指定 flags: 1=土 2=日 4=祝日 8=年末年始(12/29〜1/3) 16=銀行(12/31〜1/3)
--   標準（土日祝休み）=7、官公庁=15、銀行=23。会社独自の休みは closed_days に 'YYYY-MM-DD' をコンマなどでつないだ文字列で渡す。
--   例 N'2026-08-13,2026-08-14'
-- 寄せ方 mode: 0=寄せない 1=翌営業日 2=前営業日 3=翌（月をまたぐなら前） 4=前（月をまたぐなら翌）
-- 和暦の書式 style: 0=令和元年5月1日 1=令和1年5月1日 2=R1.5.1 3=R01.05.01
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部 ---------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit._days_in_month(@y int, @m int) RETURNS int
AS
BEGIN
    RETURN CASE @m
        WHEN 2 THEN CASE WHEN (@y % 4 = 0 AND @y % 100 <> 0) OR @y % 400 = 0 THEN 29 ELSE 28 END
        WHEN 4 THEN 30 WHEN 6 THEN 30 WHEN 9 THEN 30 WHEN 11 THEN 30
        ELSE 31 END;
END;
GO

-- ISO の曜日（月=1 … 日=7）。0001-01-01 は月曜。DATEFIRST の設定に左右されない
CREATE OR ALTER FUNCTION hikarikit._isodow(@d date) RETURNS int
AS
BEGIN
    RETURN (DATEDIFF(day, CAST('0001-01-01' AS date), @d) % 7) + 1;
END;
GO

-- 元号の開始日（1=明治 … 5=令和）
CREATE OR ALTER FUNCTION hikarikit._era_start(@era int) RETURNS date
AS
BEGIN
    RETURN CHOOSE(@era, CAST('1868-01-25' AS date), CAST('1912-07-30' AS date), CAST('1926-12-25' AS date),
                  CAST('1989-01-08' AS date), CAST('2019-05-01' AS date));
END;
GO

-- ---- 和暦 -------------------------------------------------------------------

-- 元号の番号（明治=1 大正=2 昭和=3 平成=4 令和=5）。1873-01-01 より前は RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_era_code(@d date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @d < CAST('1873-01-01' AS date)
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません: ' + CONVERT(nvarchar(10), @d, 23));
        RETURN NULL;
    END;
    RETURN CASE WHEN @d >= CAST('2019-05-01' AS date) THEN 5
                WHEN @d >= CAST('1989-01-08' AS date) THEN 4
                WHEN @d >= CAST('1926-12-25' AS date) THEN 3
                WHEN @d >= CAST('1912-07-30' AS date) THEN 2
                ELSE 1 END;
END;
GO

-- 元号の名前（明治 … 令和）。番号が不正なら INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_era_kanji(@era int) RETURNS nvarchar(10)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @era < 1 OR @era > 5
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 元号の番号が不正です: ' + CAST(@era AS nvarchar(20)));
        RETURN NULL;
    END;
    RETURN CHOOSE(@era, N'明治', N'大正', N'昭和', N'平成', N'令和');
END;
GO

-- （和暦の年 dates_wareki_era_year は 21_dates_calc.sql に移した）

-- 元号の番号・和暦年・月・日 → 日付。その元号の期間に無い日付（平成31年5月1日 など）は INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_to_date(@era int, @era_year int, @month int, @day int) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @sy int, @y int, @d date, @nm nvarchar(10), @txt nvarchar(100);
    IF @era < 1 OR @era > 5
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 元号の番号が不正です: ' + CAST(@era AS nvarchar(20)));
        RETURN NULL;
    END;
    SET @nm = CHOOSE(@era, N'明治', N'大正', N'昭和', N'平成', N'令和');
    SET @sy = YEAR(hikarikit._era_start(@era));
    SET @txt = @nm + CAST(@era_year AS nvarchar(20)) + N'年' + CAST(@month AS nvarchar(20)) + N'月' + CAST(@day AS nvarchar(20)) + N'日';
    IF @era_year < 1 OR @era_year > 9999 - @sy + 1
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0005] 和暦の年が不正です: ' + CAST(@era_year AS nvarchar(20)));
        RETURN NULL;
    END;
    SET @y = @sy + @era_year - 1;
    IF @month < 1 OR @month > 12 OR @day < 1 OR @day > hikarikit._days_in_month(@y, @month)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日付です: ' + @txt);
        RETURN NULL;
    END;
    SET @d = DATEFROMPARTS(@y, @month, @day);
    IF @d < CAST('1873-01-01' AS date)
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません: ' + CONVERT(nvarchar(10), @d, 23));
        RETURN NULL;
    END;
    IF hikarikit.dates_wareki_era_code(@d) <> @era
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0004] ' + @nm + N'の期間外です: ' + @txt);
        RETURN NULL;
    END;
    RETURN @d;
END;
GO

-- 和暦の文字列にする（style は上の表）
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_format(@d date, @style int = 0) RETURNS nvarchar(40)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @code int, @ey int, @m int, @dd int, @nm nvarchar(10), @lt nvarchar(1);
    IF @d IS NULL OR @style IS NULL RETURN NULL;
    SET @code = hikarikit.dates_wareki_era_code(@d);
    SET @ey = YEAR(@d) - YEAR(hikarikit._era_start(@code)) + 1;
    SET @m = MONTH(@d);
    SET @dd = DAY(@d);
    SET @nm = CHOOSE(@code, N'明治', N'大正', N'昭和', N'平成', N'令和');
    SET @lt = CHOOSE(@code, N'M', N'T', N'S', N'H', N'R');
    IF @style = 0
        RETURN @nm + CASE WHEN @ey = 1 THEN N'元' ELSE CAST(@ey AS nvarchar(10)) END + N'年' + CAST(@m AS nvarchar(2)) + N'月' + CAST(@dd AS nvarchar(2)) + N'日';
    IF @style = 1
        RETURN @nm + CAST(@ey AS nvarchar(10)) + N'年' + CAST(@m AS nvarchar(2)) + N'月' + CAST(@dd AS nvarchar(2)) + N'日';
    IF @style = 2
        RETURN @lt + CAST(@ey AS nvarchar(10)) + N'.' + CAST(@m AS nvarchar(2)) + N'.' + CAST(@dd AS nvarchar(2));
    IF @style = 3
        RETURN @lt + CASE WHEN @ey < 10 THEN N'0' + CAST(@ey AS nvarchar(10)) ELSE CAST(@ey AS nvarchar(10)) END
               + N'.' + RIGHT(N'0' + CAST(@m AS nvarchar(2)), 2) + N'.' + RIGHT(N'0' + CAST(@dd AS nvarchar(2)), 2);
    SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 書式の番号が不正です: ' + CAST(@style AS nvarchar(20)));
    RETURN NULL;
END;
GO

-- 和暦の文字列を読む。
--   令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日 / R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１
-- 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE。
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_parse(@input nvarchar(max)) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @s nvarchar(max) = N'', @c int, @i int = 1, @len int, @pos int = 1, @era int = 0,
            @ey int, @m int, @dd int, @sep1 int, @sep2 int, @n int, @x int, @h nvarchar(2), @fail nvarchar(max);
    IF @input IS NULL
    BEGIN
        SET @e = hikarikit._raise(N'PARSE: [HK-DATE-0006] 和暦として読めません: (null)');
        RETURN NULL;
    END;
    SET @fail = N'PARSE: [HK-DATE-0006] 和暦として読めません: ' + @input;
    -- 正規化: 空白を除き、全角英数記号を半角にする（U+FF01〜U+FF5E）
    SET @len = DATALENGTH(@input) / 2;
    WHILE @i <= @len
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF @c IN (32, 9, 13, 10, 12288) CONTINUE;
        IF @c BETWEEN 65281 AND 65374 SET @c -= 65248;
        SET @s += NCHAR(@c);
    END;
    SET @len = DATALENGTH(@s) / 2;
    -- 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
    IF @len = 7 AND @s COLLATE Latin1_General_100_BIN2 LIKE N'[1-5][0-9][0-9][0-9][0-9][0-9][0-9]'
    BEGIN
        SET @s = SUBSTRING(N'MTSHR', CAST(LEFT(@s, 1) AS int), 1) + SUBSTRING(@s, 2, 2) + N'.' + SUBSTRING(@s, 4, 2) + N'.' + SUBSTRING(@s, 6, 2);
        SET @len = DATALENGTH(@s) / 2;
    END;

    SET @h = LEFT(@s COLLATE Latin1_General_100_BIN2, 2);
    SET @era = CASE WHEN @h COLLATE Latin1_General_100_BIN2 = N'明治' THEN 1 WHEN @h COLLATE Latin1_General_100_BIN2 = N'大正' THEN 2
                    WHEN @h COLLATE Latin1_General_100_BIN2 = N'昭和' THEN 3 WHEN @h COLLATE Latin1_General_100_BIN2 = N'平成' THEN 4
                    WHEN @h COLLATE Latin1_General_100_BIN2 = N'令和' THEN 5 ELSE 0 END;
    IF @era > 0
        SET @pos = 3;
    ELSE IF @len > 0
    BEGIN
        SET @x = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, 1, 1));
        SET @era = COALESCE(CHARINDEX(NCHAR(@x), N'明大昭平令' COLLATE Latin1_General_100_BIN2), 0);
        IF @era = 0 AND @x < 128
            SET @era = COALESCE(CHARINDEX(UPPER(NCHAR(@x)), N'MTSHR' COLLATE Latin1_General_100_BIN2), 0);
        IF @era > 0 SET @pos = 2;
    END;
    IF @era = 0
    BEGIN
        SET @e = hikarikit._raise(@fail);
        RETURN NULL;
    END;

    -- 和暦の年（元 = U+5143）
    SET @x = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1));
    IF @x = 20803
    BEGIN
        SET @ey = 1;
        SET @pos += 1;
    END
    ELSE
    BEGIN
        SET @n = 0; SET @ey = 0;
        WHILE @pos <= @len AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)) BETWEEN 48 AND 57
        BEGIN
            IF @n >= 4 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
            SET @ey = @ey * 10 + (UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)) - 48);
            SET @pos += 1; SET @n += 1;
        END;
        IF @n = 0 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
    END;

    -- 区切り（1=漢字 2=記号 0=なし）。年 = U+5E74、月 = U+6708、日 = U+65E5。記号は . / -
    SET @x = COALESCE(UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)), 0);
    SET @sep1 = CASE WHEN @x = 24180 THEN 1 WHEN @x IN (46, 47, 45) THEN 2 ELSE 0 END;
    IF @sep1 = 0 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
    SET @pos += 1;

    SET @n = 0; SET @m = 0;
    WHILE @pos <= @len AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)) BETWEEN 48 AND 57
    BEGIN
        IF @n >= 4 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
        SET @m = @m * 10 + (UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)) - 48);
        SET @pos += 1; SET @n += 1;
    END;
    IF @n = 0 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;

    SET @x = COALESCE(UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)), 0);
    SET @sep2 = CASE WHEN @x = 26376 THEN 1 WHEN @x IN (46, 47, 45) THEN 2 ELSE 0 END;
    IF @sep2 = 0 OR @sep1 <> @sep2 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
    SET @pos += 1;

    SET @n = 0; SET @dd = 0;
    WHILE @pos <= @len AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)) BETWEEN 48 AND 57
    BEGIN
        IF @n >= 4 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
        SET @dd = @dd * 10 + (UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)) - 48);
        SET @pos += 1; SET @n += 1;
    END;
    IF @n = 0 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
    IF @sep1 = 1 AND COALESCE(UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @pos, 1)), 0) = 26085
        SET @pos += 1;
    IF @pos <> @len + 1 BEGIN SET @e = hikarikit._raise(@fail); RETURN NULL; END;
    RETURN hikarikit.dates_wareki_to_date(@era, @ey, @m, @dd);
END;
GO

-- ---- 祝日 -------------------------------------------------------------------

-- y 年 m 月の第 n 月曜日の日
CREATE OR ALTER FUNCTION hikarikit._nth_monday(@y int, @m int, @n int) RETURNS int
AS
BEGIN
    RETURN 1 + ((8 - hikarikit._isodow(DATEFROMPARTS(@y, @m, 1))) % 7) + 7 * (@n - 1);
END;
GO

-- 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）
CREATE OR ALTER FUNCTION hikarikit._vernal_equinox(@y int) RETURNS int
AS
BEGIN
    RETURN CASE WHEN @y <= 1979
        THEN CAST(ROUND(CAST(20.8357 AS decimal(12, 6)) + CAST(0.242194 AS decimal(12, 6)) * (@y - 1980) - ((@y - 1983) / 4), 0, 1) AS int)
        ELSE CAST(ROUND(CAST(20.8431 AS decimal(12, 6)) + CAST(0.242194 AS decimal(12, 6)) * (@y - 1980) - ((@y - 1980) / 4), 0, 1) AS int) END;
END;
GO

-- 秋分日
CREATE OR ALTER FUNCTION hikarikit._autumnal_equinox(@y int) RETURNS int
AS
BEGIN
    RETURN CASE WHEN @y <= 1979
        THEN CAST(ROUND(CAST(23.2588 AS decimal(12, 6)) + CAST(0.242194 AS decimal(12, 6)) * (@y - 1980) - ((@y - 1983) / 4), 0, 1) AS int)
        ELSE CAST(ROUND(CAST(23.2488 AS decimal(12, 6)) + CAST(0.242194 AS decimal(12, 6)) * (@y - 1980) - ((@y - 1980) / 4), 0, 1) AS int) END;
END;
GO

-- 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は NULL
CREATE OR ALTER FUNCTION hikarikit._holiday_national(@date date) RETURNS nvarchar(40)
AS
BEGIN
    DECLARE @y int = YEAR(@date), @m int = MONTH(@date), @d int = DAY(@date);
    IF @y < 1955 OR @y > 2099 RETURN NULL;
    IF @m = 1
    BEGIN
        IF @d = 1 RETURN N'元日';
        IF (CASE WHEN @y <= 1999 THEN CASE WHEN @d = 15 THEN 1 ELSE 0 END
                 ELSE CASE WHEN @d = hikarikit._nth_monday(@y, 1, 2) THEN 1 ELSE 0 END END) = 1
            RETURN N'成人の日';
    END
    ELSE IF @m = 2
    BEGIN
        IF @d = 11 AND @y >= 1967 RETURN N'建国記念の日';
        IF @d = 23 AND @y >= 2020 RETURN N'天皇誕生日';
        IF @y = 1989 AND @d = 24 RETURN N'大喪の礼';
    END
    ELSE IF @m = 3
    BEGIN
        IF @d = hikarikit._vernal_equinox(@y) RETURN N'春分の日';
    END
    ELSE IF @m = 4
    BEGIN
        IF @d = 29
            RETURN CASE WHEN @y <= 1988 THEN N'天皇誕生日' WHEN @y <= 2006 THEN N'みどりの日' ELSE N'昭和の日' END;
        IF @y = 1959 AND @d = 10 RETURN N'結婚の儀';
    END
    ELSE IF @m = 5
    BEGIN
        IF @d = 3 RETURN N'憲法記念日';
        IF @d = 4 AND @y >= 2007 RETURN N'みどりの日';
        IF @d = 5 RETURN N'こどもの日';
        IF @y = 2019 AND @d = 1 RETURN N'休日（祝日扱い）';
    END
    ELSE IF @m = 6
    BEGIN
        IF @y = 1993 AND @d = 9 RETURN N'結婚の儀';
    END
    ELSE IF @m = 7
    BEGIN
        IF @y = 2020 RETURN CASE WHEN @d = 23 THEN N'海の日' WHEN @d = 24 THEN N'スポーツの日' ELSE NULL END;
        IF @y = 2021 RETURN CASE WHEN @d = 22 THEN N'海の日' WHEN @d = 23 THEN N'スポーツの日' ELSE NULL END;
        IF @y >= 1996 AND @y <= 2002 AND @d = 20 RETURN N'海の日';
        IF @y >= 2003 AND @d = hikarikit._nth_monday(@y, 7, 3) RETURN N'海の日';
    END
    ELSE IF @m = 8
    BEGIN
        IF @y = 2020 RETURN CASE WHEN @d = 10 THEN N'山の日' ELSE NULL END;
        IF @y = 2021 RETURN CASE WHEN @d = 8 THEN N'山の日' ELSE NULL END;
        IF @y >= 2016 AND @d = 11 RETURN N'山の日';
    END
    ELSE IF @m = 9
    BEGIN
        IF @d = hikarikit._autumnal_equinox(@y) RETURN N'秋分の日';
        IF @y >= 1966 AND @y <= 2002 AND @d = 15 RETURN N'敬老の日';
        IF @y >= 2003 AND @d = hikarikit._nth_monday(@y, 9, 3) RETURN N'敬老の日';
    END
    ELSE IF @m = 10
    BEGIN
        IF @y = 2020 OR @y = 2021 RETURN NULL;   -- 五輪の年は 7 月へ移動
        IF @y >= 1966 AND @y <= 1999 AND @d = 10 RETURN N'体育の日';
        IF @y >= 2000 AND @d = hikarikit._nth_monday(@y, 10, 2)
            RETURN CASE WHEN @y <= 2018 THEN N'体育の日' WHEN @y = 2019 THEN N'体育の日（スポーツの日）' ELSE N'スポーツの日' END;
        IF @y = 2019 AND @d = 22 RETURN N'休日（祝日扱い）';
    END
    ELSE IF @m = 11
    BEGIN
        IF @d = 3 RETURN N'文化の日';
        IF @d = 23 RETURN N'勤労感謝の日';
        IF @y = 1990 AND @d = 12 RETURN N'即位礼正殿の儀';
    END
    ELSE IF @m = 12
    BEGIN
        IF @d = 23 AND @y >= 1989 AND @y <= 2018 RETURN N'天皇誕生日';
    END;
    RETURN NULL;
END;
GO

-- 祝日・休日の名称（振替休日・国民の休日は「休日」）。祝日でなければ NULL。1955〜2099 年だけ扱い、範囲外は RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_holidays_name_of(@d date) RETURNS nvarchar(40)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @name nvarchar(40), @k date, @prev date, @y int = YEAR(@d);
    IF @y < 1955 OR @y > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけ扱えます: ' + CONVERT(nvarchar(10), @d, 23));
        RETURN NULL;
    END;
    SET @prev = DATEADD(day, -1, @d);
    SET @name = hikarikit._holiday_national(@d);
    IF @name IS NOT NULL RETURN @name;
    -- 振替休日（2007 年〜: 日曜の祝日の次の、祝日でない最初の日）
    IF @d >= CAST('2007-01-02' AS date)
    BEGIN
        SET @k = @prev;
        WHILE hikarikit._holiday_national(@k) IS NOT NULL
        BEGIN
            IF hikarikit._isodow(@k) = 7 AND @k >= CAST('2007-01-01' AS date) RETURN N'休日';
            SET @k = DATEADD(day, -1, @k);
        END;
    END;
    -- 振替休日（1973-04-12〜2006 年: 日曜の祝日の翌日）
    IF @prev >= CAST('1973-04-12' AS date) AND @prev < CAST('2007-01-01' AS date)
       AND hikarikit._isodow(@prev) = 7 AND hikarikit._holiday_national(@prev) IS NOT NULL
        RETURN N'休日';
    -- 国民の休日（前後が祝日の日）
    IF @d >= CAST('1985-12-27' AS date) AND hikarikit._holiday_national(@prev) IS NOT NULL
       AND hikarikit._holiday_national(DATEADD(day, 1, @d)) IS NOT NULL
    BEGIN
        IF @d >= CAST('2007-01-01' AS date) OR hikarikit._isodow(@d) <> 7 RETURN N'休日';
    END;
    RETURN NULL;
END;
GO

-- 祝日・休日なら 1。範囲外は RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_holidays_is_holiday(@d date) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN hikarikit.dates_holidays_name_of(@d) IS NOT NULL THEN 1 ELSE 0 END;
END;
GO

-- ---- 営業日 -----------------------------------------------------------------

-- 営業日なら 1。祝日を見る設定（flags に 4）で範囲外の年は RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_is_business_day(@d date, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @w int, @m int, @dd int;
    IF @d IS NULL RETURN NULL;
    SET @flags = COALESCE(@flags, 7);
    SET @w = hikarikit._isodow(@d);
    SET @m = MONTH(@d);
    SET @dd = DAY(@d);
    IF (@flags & 1) <> 0 AND @w = 6 RETURN 0;
    IF (@flags & 2) <> 0 AND @w = 7 RETURN 0;
    IF (@flags & 8) <> 0 AND ((@m = 12 AND @dd >= 29) OR (@m = 1 AND @dd <= 3)) RETURN 0;
    IF (@flags & 16) <> 0 AND ((@m = 12 AND @dd = 31) OR (@m = 1 AND @dd <= 3)) RETURN 0;
    IF (@flags & 4) <> 0 AND hikarikit.dates_holidays_is_holiday(@d) = 1 RETURN 0;
    IF @closed_days IS NOT NULL AND CHARINDEX(CONVERT(nvarchar(10), @d, 23), @closed_days COLLATE Latin1_General_100_BIN2) > 0 RETURN 0;
    RETURN 1;
END;
GO

-- step 日ずつ動いて最初の営業日（内部）
CREATE OR ALTER FUNCTION hikarikit._bd_step(@d date, @step int, @flags int, @closed_days nvarchar(max)) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @x date = @d, @i int = 0;
    WHILE @i < 366
    BEGIN
        SET @i += 1;
        IF (@step > 0 AND @x = CAST('9999-12-31' AS date)) OR (@step < 0 AND @x = CAST('0001-01-01' AS date))
        BEGIN
            SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0002] 日付が範囲外になりました');
            RETURN NULL;
        END;
        SET @x = DATEADD(day, @step, @x);
        IF hikarikit.dates_business_calendar_is_business_day(@x, @flags, @closed_days) = 1 RETURN @x;
    END;
    SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0008] 営業日が見つかりません（休みが続きすぎます）');
    RETURN NULL;
END;
GO

-- n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_add_business_days(@d date, @n int, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @x date = @d, @s int, @i int = 0, @cnt int;
    IF @d IS NULL OR @n IS NULL RETURN NULL;
    SET @s = CASE WHEN @n >= 0 THEN 1 ELSE -1 END;
    SET @cnt = CASE WHEN @n >= 0 THEN @n ELSE -@n END;   -- n は int なので -n があふれない範囲（-2147483648 は想定外）
    WHILE @i < @cnt
    BEGIN
        SET @x = hikarikit._bd_step(@x, @s, COALESCE(@flags, 7), @closed_days);
        SET @i += 1;
    END;
    RETURN @x;
END;
GO

-- 休みの日を営業日に寄せる。営業日ならそのまま
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_adjust(@d date, @mode int, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @f date, @p date;
    IF @d IS NULL RETURN NULL;
    SET @flags = COALESCE(@flags, 7);
    IF @mode IS NULL OR @mode < 0 OR @mode > 4
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 寄せ方の番号が不正です: ' + COALESCE(CAST(@mode AS nvarchar(20)), N'(null)'));
        RETURN NULL;
    END;
    IF @mode = 0 OR hikarikit.dates_business_calendar_is_business_day(@d, @flags, @closed_days) = 1 RETURN @d;
    IF @mode = 1 RETURN hikarikit._bd_step(@d, 1, @flags, @closed_days);
    IF @mode = 2 RETURN hikarikit._bd_step(@d, -1, @flags, @closed_days);
    IF @mode = 3
    BEGIN
        SET @f = hikarikit._bd_step(@d, 1, @flags, @closed_days);
        IF MONTH(@f) = MONTH(@d) RETURN @f;
        RETURN hikarikit._bd_step(@d, -1, @flags, @closed_days);
    END;
    SET @p = hikarikit._bd_step(@d, -1, @flags, @closed_days);
    IF MONTH(@p) = MONTH(@d) RETURN @p;
    RETURN hikarikit._bd_step(@d, 1, @flags, @closed_days);
END;
GO

-- from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_count_business_days(@from_date date, @to_date date, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS bigint
WITH INLINE = OFF
AS
BEGIN
    DECLARE @a date, @b date, @sign int = 1, @c bigint = 0, @x date;
    IF @from_date IS NULL OR @to_date IS NULL RETURN NULL;
    SET @flags = COALESCE(@flags, 7);
    IF @from_date > @to_date
    BEGIN
        SET @a = @to_date; SET @b = @from_date; SET @sign = -1;
    END
    ELSE
    BEGIN
        SET @a = @from_date; SET @b = @to_date;
    END;
    SET @x = @a;
    WHILE 1 = 1
    BEGIN
        IF hikarikit.dates_business_calendar_is_business_day(@x, @flags, @closed_days) = 1 SET @c += 1;
        IF @x >= @b BREAK;
        SET @x = DATEADD(day, 1, @x);
    END;
    RETURN @c * @sign;
END;
GO

-- 締め日・支払日の計算（例: 20日締め翌月10日払い）。
--   closing_day: 締め日（0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末））
--   months_after: 締めの月から何か月後に払うか（0=当月 1=翌月 2=翌々月）
--   pay_day: 支払日（0 なら月末）。mode: 支払日が休みのときの寄せ方
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_payment_date(@d date, @closing_day int, @months_after int, @pay_day int, @mode int,
                                                                        @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @tm int, @yy int, @mm int, @dim int, @close int, @pd int;
    IF @d IS NULL RETURN NULL;
    IF @closing_day < 0 OR (@closing_day > 31 AND @closing_day <> 99) OR @pay_day < 0 OR (@pay_day > 31 AND @pay_day <> 99) OR @months_after < 0 OR @months_after > 120
    BEGIN
        -- 寄せ方の番号も不正なら、手本の実行役と同じく番号の誤りを先に言う（止まる入力・種類は変わらない）
        IF @mode IS NULL OR @mode < 0 OR @mode > 4
        BEGIN
            SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 寄せ方の番号が不正です: ' + COALESCE(CAST(@mode AS nvarchar(20)), N'(null)'));
            RETURN NULL;
        END;
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0009] 締め日・支払日の指定が不正です');
        RETURN NULL;
    END;
    SET @dim = hikarikit._days_in_month(YEAR(@d), MONTH(@d));
    SET @close = CASE WHEN @closing_day = 0 OR @closing_day > @dim THEN @dim ELSE @closing_day END;
    SET @tm = YEAR(@d) * 12 + (MONTH(@d) - 1) + @months_after + CASE WHEN DAY(@d) > @close THEN 1 ELSE 0 END;
    SET @yy = @tm / 12;
    SET @mm = @tm % 12 + 1;
    IF @yy > 9999
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0002] 日付が範囲外になりました');
        RETURN NULL;
    END;
    SET @dim = hikarikit._days_in_month(@yy, @mm);
    SET @pd = CASE WHEN @pay_day = 0 OR @pay_day > @dim THEN @dim ELSE @pay_day END;
    RETURN hikarikit.dates_business_calendar_adjust(DATEFROMPARTS(@yy, @mm, @pd), @mode, @flags, @closed_days);
END;
GO

-- その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
-- n=0 や、その月の営業日の数を超える n は INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_nth_business_day_of_month(@year int, @month int, @n int, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @dim int, @cnt int = 0, @target int, @x date, @i int = 1;
    IF @n IS NULL OR @n = 0 OR @month < 1 OR @month > 12
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0010] n または月が不正です');
        RETURN NULL;
    END;
    IF @year < 1 OR @year > 9999
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0011] 年が範囲外です');
        RETURN NULL;
    END;
    SET @flags = COALESCE(@flags, 7);
    SET @dim = hikarikit._days_in_month(@year, @month);
    SET @target = ABS(@n);
    WHILE @i <= @dim
    BEGIN
        SET @x = DATEFROMPARTS(@year, @month, CASE WHEN @n > 0 THEN @i ELSE @dim + 1 - @i END);
        IF hikarikit.dates_business_calendar_is_business_day(@x, @flags, @closed_days) = 1
        BEGIN
            SET @cnt += 1;
            IF @cnt = @target RETURN @x;
        END;
        SET @i += 1;
    END;
    SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0012] ' + CAST(@year AS nvarchar(10)) + N'年' + CAST(@month AS nvarchar(10)) + N'月の営業日は ' + CAST(@cnt AS nvarchar(10)) + N' 日しかありません');
    RETURN NULL;
END;
GO

-- その月の最初の営業日
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_first_business_day(@year int, @month int, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS date
WITH INLINE = OFF
AS
BEGIN
    RETURN hikarikit.dates_business_calendar_nth_business_day_of_month(@year, @month, 1, @flags, @closed_days);
END;
GO

-- その月の最後の営業日
CREATE OR ALTER FUNCTION hikarikit.dates_business_calendar_last_business_day(@year int, @month int, @flags int = 7, @closed_days nvarchar(max) = N'') RETURNS date
WITH INLINE = OFF
AS
BEGIN
    RETURN hikarikit.dates_business_calendar_nth_business_day_of_month(@year, @month, -1, @flags, @closed_days);
END;
GO

-- ---- 年齢・学年 -----------------------------------------------------------------

-- 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。基準日が生年月日より前なら INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_ages_age(@birth date, @on_date date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @a int;
    IF @on_date < @birth
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0007] 基準日が生年月日より前です');
        RETURN NULL;
    END;
    SET @a = YEAR(@on_date) - YEAR(@birth);
    IF MONTH(@on_date) * 100 + DAY(@on_date) < MONTH(@birth) * 100 + DAY(@birth) SET @a -= 1;
    RETURN @a;
END;
GO

-- 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる
CREATE OR ALTER FUNCTION hikarikit.dates_ages_school_entry_year(@birth date) RETURNS int
WITH RETURNS NULL ON NULL INPUT
AS
BEGIN
    RETURN CASE WHEN MONTH(@birth) * 100 + DAY(@birth) <= 401 THEN YEAR(@birth) + 6 ELSE YEAR(@birth) + 7 END;
END;
GO
