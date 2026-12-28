-- JP Hikari Kit SQL 版（SQL Server）: 日付の計算モジュール（dates_calc）
-- 曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。手本は Python 版 hikarikit/dates_calc（PostgreSQL 版の移植）。
-- 日付は date 型。範囲は 0001-01-01〜9999-12-31（外は RANGE）。列挙の番号の誤りは INVALID。浮動小数点は使わない。
-- 一覧（list）を返す関数は表値関数 (ord int, value …)。引数の省略は DEFAULT（曜日の style=0・include=0・end_mode=0・leap_mode=0・start=0・start_month=4・weekdays=127）。
-- 注意: このモジュールは既存の dates モジュール（20_dates.sql）の関数に頼らない（dates_wareki_era_year は同じ意味で作り直す）。
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部 ---------------------------------------------------------------

-- 切り下げの商と、割る数と同じ符号の余り
CREATE OR ALTER FUNCTION hikarikit._fdiv(@a bigint, @b bigint) RETURNS bigint
WITH INLINE = OFF
AS
BEGIN
    RETURN (@a - (((@a % @b) + @b) % @b)) / @b;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._fmod(@a bigint, @b bigint) RETURNS bigint
WITH INLINE = OFF
AS
BEGIN
    RETURN ((@a % @b) + @b) % @b;
END;
GO

-- ISO の曜日（月=1 … 日=7）。DATEFIRST に左右されない
CREATE OR ALTER FUNCTION hikarikit._wd(@d date) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    RETURN (DATEDIFF(day, CAST('0001-01-01' AS date), @d) % 7) + 1;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._is_leap(@y bigint) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN (@y % 4 = 0 AND @y % 100 <> 0) OR @y % 400 = 0 THEN 1 ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._dim(@y bigint, @m int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    RETURN CASE @m
        WHEN 2 THEN CASE WHEN (@y % 4 = 0 AND @y % 100 <> 0) OR @y % 400 = 0 THEN 29 ELSE 28 END
        WHEN 4 THEN 30 WHEN 6 THEN 30 WHEN 9 THEN 30 WHEN 11 THEN 30
        ELSE 31 END;
END;
GO

-- 0001-01-01 を 1 とする通日
CREATE OR ALTER FUNCTION hikarikit._ord(@d date) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    RETURN DATEDIFF(day, CAST('0001-01-01' AS date), @d) + 1;
END;
GO

-- 通日 → 日付（0001-01-01〜9999-12-31 の外は RANGE）
CREATE OR ALTER FUNCTION hikarikit._dt(@n bigint) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @n < 1 OR @n > 3652059
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0002] 日付が範囲外です');
        RETURN NULL;
    END;
    RETURN DATEADD(day, CAST(@n - 1 AS int), CAST('0001-01-01' AS date));
END;
GO

-- 年月日 → 通日（年は 1 以上なら 9999 を超えてもよい）
CREATE OR ALTER FUNCTION hikarikit._to_ord(@y bigint, @m int, @d int) RETURNS bigint
WITH INLINE = OFF
AS
BEGIN
    RETURN (@y - 1) * 365 + (@y - 1) / 4 - (@y - 1) / 100 + (@y - 1) / 400
           + CHOOSE(@m, 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)
           + CASE WHEN @m > 2 AND ((@y % 4 = 0 AND @y % 100 <> 0) OR @y % 400 = 0) THEN 1 ELSE 0 END + @d;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._need_year(@y bigint) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @y < 1 OR @y > 9999 SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0011] 年は 1〜9999 です');
    RETURN 0;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._need_month(@m int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @m < 1 OR @m > 12 SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0003] 月は 1〜12 です');
    RETURN 0;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._need_start(@sm int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @sm < 1 OR @sm > 12 SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0004] 年度の始まりの月は 1〜12 です');
    RETURN 0;
END;
GO

-- 年月（YYYY-MM）を読む。戻りは 年*100+月。形の誤り・月の誤りは INVALID、0000 年は RANGE
CREATE OR ALTER FUNCTION hikarikit._parse_ym(@s nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @y int, @m int;
    IF @s COLLATE Latin1_General_100_BIN2 NOT LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]'
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0002] YYYY-MM の形ではありません');
        RETURN NULL;
    END;
    SET @y = CAST(SUBSTRING(@s, 1, 4) AS int);
    SET @m = CAST(SUBSTRING(@s, 6, 2) AS int);
    IF @m < 1 OR @m > 12
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0003] 月は 1〜12 です');
        RETURN NULL;
    END;
    IF @y < 1
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0002] 年が範囲外です');
        RETURN NULL;
    END;
    RETURN @y * 100 + @m;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._fmt_ym(@y bigint, @m int) RETURNS nvarchar(20)
WITH INLINE = OFF
AS
BEGIN
    RETURN RIGHT(N'000' + CAST(@y AS nvarchar(20)), 4) + N'-' + RIGHT(N'0' + CAST(@m AS nvarchar(10)), 2);
END;
GO

-- 年月に k か月を足す。戻りは 年*100+月（年が 1〜9999 の外なら RANGE）
CREATE OR ALTER FUNCTION hikarikit._ym_add(@y int, @m int, @k bigint) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @t bigint = CAST(@y AS bigint) * 12 + (@m - 1) + @k, @y2 bigint;
    SET @y2 = hikarikit._fdiv(@t, 12);
    IF @y2 < 1 OR @y2 > 9999
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0002] 年が範囲外です');
        RETURN NULL;
    END;
    RETURN CAST(@y2 * 100 + hikarikit._fmod(@t, 12) + 1 AS int);
END;
GO

-- 月を足す（mode: 0 丸める・1 あふれる・2 月末を保つ）
CREATE OR ALTER FUNCTION hikarikit._add_months(@d date, @k bigint, @mode int) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @y int = YEAR(@d), @m int = MONTH(@d), @dd int = DAY(@d), @ym int, @y2 int, @m2 int, @dm int;
    IF @mode NOT IN (0, 1, 2)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 月末の扱いは 0・1・2 です');
        RETURN NULL;
    END;
    SET @ym = hikarikit._ym_add(@y, @m, @k);
    SET @y2 = @ym / 100;
    SET @m2 = @ym % 100;
    SET @dm = hikarikit._dim(@y2, @m2);
    IF @mode = 1 AND @dd > @dm
        RETURN hikarikit._dt(hikarikit._to_ord(@y2, @m2, @dm) + (@dd - @dm));
    IF @mode = 2 AND @dd = hikarikit._dim(@y, @m)
        RETURN DATEFROMPARTS(@y2, @m2, @dm);
    RETURN DATEFROMPARTS(@y2, @m2, CASE WHEN @dd < @dm THEN @dd ELSE @dm END);
END;
GO

-- 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）
CREATE OR ALTER FUNCTION hikarikit._diff_months(@a date, @b date) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @m0 int;
    IF @b < @a RETURN -hikarikit._diff_months(@b, @a);
    SET @m0 = (YEAR(@b) * 12 + MONTH(@b)) - (YEAR(@a) * 12 + MONTH(@a));
    IF hikarikit._add_months(@a, @m0, 0) <= @b RETURN @m0;
    RETURN @m0 - 1;
END;
GO

-- 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
CREATE OR ALTER FUNCTION hikarikit._week_offset(@d date, @start int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @start = 0 RETURN hikarikit._wd(@d) - 1;
    IF @start = 1 RETURN hikarikit._wd(@d) % 7;
    SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 週の始まりは 0（月曜）か 1（日曜）です');
    RETURN 0;
END;
GO

-- ---- 曜日 ---------------------------------------------------------------

-- 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土
CREATE OR ALTER FUNCTION hikarikit.dates_calc_weekday(@d date, @style int = 0) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @w int = hikarikit._wd(@d);
    IF @style = 0 RETURN @w;
    IF @style = 1 RETURN @w % 7;
    SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] style は 0 か 1 です');
    RETURN NULL;
END;
GO

-- 曜日の名前。style 0 月・1 月曜日・2 Mon・3 Monday
CREATE OR ALTER FUNCTION hikarikit.dates_calc_weekday_name(@d date, @style int = 0) RETURNS nvarchar(20)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @w int = hikarikit._wd(@d);
    IF @style = 0 RETURN SUBSTRING(N'月火水木金土日', @w, 1);
    IF @style = 1 RETURN SUBSTRING(N'月火水木金土日', @w, 1) + N'曜日';
    IF @style = 2 RETURN CHOOSE(@w, N'Mon', N'Tue', N'Wed', N'Thu', N'Fri', N'Sat', N'Sun');
    IF @style = 3 RETURN CHOOSE(@w, N'Monday', N'Tuesday', N'Wednesday', N'Thursday', N'Friday', N'Saturday', N'Sunday');
    SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] style は 0〜3 です');
    RETURN NULL;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_is_weekend(@d date) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN hikarikit._wd(@d) >= 6 THEN 1 ELSE 0 END;
END;
GO

-- その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める
CREATE OR ALTER FUNCTION hikarikit.dates_calc_next_weekday(@d date, @weekday int, @include bit = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @n bigint = hikarikit._ord(@d), @delta int;
    IF @weekday < 1 OR @weekday > 7
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 曜日は 1〜7 です');
        RETURN NULL;
    END;
    SET @delta = hikarikit._fmod(@weekday - hikarikit._wd(@d), 7);
    IF @delta = 0 AND @include = 0 SET @delta = 7;
    RETURN hikarikit._dt(@n + @delta);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_prev_weekday(@d date, @weekday int, @include bit = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @n bigint = hikarikit._ord(@d), @delta int;
    IF @weekday < 1 OR @weekday > 7
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] 曜日は 1〜7 です');
        RETURN NULL;
    END;
    SET @delta = hikarikit._fmod(hikarikit._wd(@d) - @weekday, 7);
    IF @delta = 0 AND @include = 0 SET @delta = 7;
    RETURN hikarikit._dt(@n - @delta);
END;
GO

-- 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_calc_nth_weekday(@year int, @month int, @n int, @weekday int) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @first date, @dm int, @day int;
    SET @e = hikarikit._need_month(@month);
    IF @weekday < 1 OR @weekday > 7 OR @n = 0 OR @n > 5 OR @n < -5
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0005] n か曜日が範囲外です');
        RETURN NULL;
    END;
    SET @e = hikarikit._need_year(@year);
    SET @first = DATEFROMPARTS(@year, @month, 1);
    SET @dm = hikarikit._dim(@year, @month);
    IF @n > 0
        SET @day = 1 + hikarikit._fmod(@weekday - hikarikit._wd(@first), 7) + 7 * (@n - 1);
    ELSE
        SET @day = @dm - hikarikit._fmod(hikarikit._wd(DATEADD(day, @dm - 1, @first)) - @weekday, 7) - 7 * (-@n - 1);
    IF @day < 1 OR @day > @dm
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0006] その月に該当の日がありません');
        RETURN NULL;
    END;
    RETURN DATEADD(day, @day - 1, @first);
END;
GO

-- ---- 足し引き -------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit.dates_calc_add_days(@d date, @n int) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._dt(CAST(hikarikit._ord(@d) AS bigint) + @n);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_add_weeks(@d date, @n int) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._dt(CAST(hikarikit._ord(@d) AS bigint) + 7 * CAST(@n AS bigint));
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_add_months(@d date, @n int, @end_mode int = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._add_months(@d, @n, @end_mode);
END;
GO

-- 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う
CREATE OR ALTER FUNCTION hikarikit.dates_calc_add_years(@d date, @n int, @leap_mode int = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @y2 bigint, @m int = MONTH(@d), @dd int = DAY(@d);
    IF @leap_mode NOT IN (0, 1)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] leap_mode は 0 か 1 です');
        RETURN NULL;
    END;
    SET @y2 = CAST(YEAR(@d) AS bigint) + @n;
    SET @e = hikarikit._need_year(@y2);
    IF @m = 2 AND @dd = 29 AND hikarikit._is_leap(@y2) = 0
    BEGIN
        IF @leap_mode = 0 RETURN DATEFROMPARTS(CAST(@y2 AS int), 2, 28);
        RETURN DATEFROMPARTS(CAST(@y2 AS int), 3, 1);
    END;
    RETURN DATEFROMPARTS(CAST(@y2 AS int), @m, @dd);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_add_ymd(@d date, @years int, @months int, @days int, @end_mode int = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @r date = hikarikit._add_months(@d, CAST(@years AS bigint) * 12 + @months, @end_mode);
    RETURN hikarikit._dt(CAST(hikarikit._ord(@r) AS bigint) + @days);
END;
GO

-- ---- 差 -----------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit.dates_calc_diff_days(@from_date date, @to_date date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN DATEDIFF(day, @from_date, @to_date);
END;
GO

-- 0 の方へ切り捨てる
CREATE OR ALTER FUNCTION hikarikit.dates_calc_diff_weeks(@from_date date, @to_date date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN DATEDIFF(day, @from_date, @to_date) / 7;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_diff_months(@from_date date, @to_date date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._diff_months(@from_date, @to_date);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_diff_years(@from_date date, @to_date date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._diff_months(@from_date, @to_date) / 12;
END;
GO

-- [年, 月, 日]。to が from より前なら INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_calc_diff_ymd(@from_date date, @to_date date)
RETURNS @out TABLE (ord int, value int)
AS
BEGIN
    DECLARE @e int, @m int, @base date;
    IF @from_date IS NULL OR @to_date IS NULL RETURN;
    IF @to_date < @from_date
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0007] 終了日が開始日より前です');
        RETURN;
    END;
    SET @m = hikarikit._diff_months(@from_date, @to_date);
    SET @base = hikarikit._add_months(@from_date, @m, 0);
    INSERT INTO @out (ord, value) VALUES (1, @m / 12), (2, @m % 12), (3, DATEDIFF(day, @base, @to_date));
    RETURN;
END;
GO

-- ---- 月・年 ---------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit.dates_calc_first_of_month(@d date) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN DATEFROMPARTS(YEAR(@d), MONTH(@d), 1);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_end_of_month(@d date) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN DATEFROMPARTS(YEAR(@d), MONTH(@d), hikarikit._dim(YEAR(@d), MONTH(@d)));
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_days_in_month(@year int, @month int) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_month(@month);
    SET @e = hikarikit._need_year(@year);
    RETURN hikarikit._dim(@year, @month);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_is_leap_year(@year int) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_year(@year);
    RETURN hikarikit._is_leap(@year);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_day_of_year(@d date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN DATEDIFF(day, DATEFROMPARTS(YEAR(@d), 1, 1), @d) + 1;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_add_year_month(@ym nvarchar(max), @n int) RETURNS nvarchar(20)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @p int = hikarikit._parse_ym(@ym), @r int;
    SET @r = hikarikit._ym_add(@p / 100, @p % 100, @n);
    RETURN hikarikit._fmt_ym(@r / 100, @r % 100);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_diff_year_month(@from_ym nvarchar(max), @to_ym nvarchar(max)) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @f int = hikarikit._parse_ym(@from_ym), @t int;
    SET @t = hikarikit._parse_ym(@to_ym);
    RETURN ((@t / 100) * 12 + @t % 100) - ((@f / 100) * 12 + @f % 100);
END;
GO

-- 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_calc_list_year_months(@from_ym nvarchar(max), @to_ym nvarchar(max))
RETURNS @out TABLE (ord int, value nvarchar(10))
AS
BEGIN
    DECLARE @e int, @f int, @t int, @cnt int, @r int, @i int = 0;
    IF @from_ym IS NULL OR @to_ym IS NULL RETURN;
    SET @f = hikarikit._parse_ym(@from_ym);
    SET @t = hikarikit._parse_ym(@to_ym);
    SET @cnt = ((@t / 100) * 12 + @t % 100) - ((@f / 100) * 12 + @f % 100) + 1;
    IF @cnt <= 0 RETURN;
    IF @cnt > 3700
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます');
        RETURN;
    END;
    WHILE @i < @cnt
    BEGIN
        SET @r = hikarikit._ym_add(@f / 100, @f % 100, @i);
        INSERT INTO @out (ord, value) VALUES (@i + 1, hikarikit._fmt_ym(@r / 100, @r % 100));
        SET @i += 1;
    END;
    RETURN;
END;
GO

-- ---- 週 -----------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit.dates_calc_week_start(@d date, @start int = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._dt(CAST(hikarikit._ord(@d) AS bigint) - hikarikit._week_offset(@d, @start));
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_week_end(@d date, @start int = 0) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._dt(CAST(hikarikit._ord(@d) AS bigint) - hikarikit._week_offset(@d, @start) + 6);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_iso_week(@d date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @th date = DATEADD(day, 4 - hikarikit._wd(@d), @d);
    RETURN DATEDIFF(day, DATEFROMPARTS(YEAR(@th), 1, 1), @th) / 7 + 1;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_iso_week_year(@d date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN YEAR(DATEADD(day, 4 - hikarikit._wd(@d), @d));
END;
GO

-- 1 日を含む週を第 1 週として、何週目か
CREATE OR ALTER FUNCTION hikarikit.dates_calc_week_of_month(@d date, @start int = 0) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @off int = hikarikit._week_offset(DATEFROMPARTS(YEAR(@d), MONTH(@d), 1), @start);
    RETURN (@off + DAY(@d) - 1) / 7 + 1;
END;
GO

-- ---- 年度・期 ---------------------------------------------------------------

-- 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）
CREATE OR ALTER FUNCTION hikarikit.dates_calc_fiscal_year(@d date, @start_month int = 4) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_start(@start_month);
    RETURN CASE WHEN MONTH(@d) >= @start_month THEN YEAR(@d) ELSE YEAR(@d) - 1 END;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_fiscal_year_start(@fiscal_year int, @start_month int = 4) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_start(@start_month);
    SET @e = hikarikit._need_year(@fiscal_year);
    RETURN DATEFROMPARTS(@fiscal_year, @start_month, 1);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_fiscal_year_end(@fiscal_year int, @start_month int = 4) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_start(@start_month);
    SET @e = hikarikit._need_year(@fiscal_year);
    IF @start_month = 1 RETURN DATEFROMPARTS(@fiscal_year, 12, 31);
    SET @e = hikarikit._need_year(CAST(@fiscal_year AS bigint) + 1);
    RETURN DATEADD(day, -1, DATEFROMPARTS(@fiscal_year + 1, @start_month, 1));
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_fiscal_quarter(@d date, @start_month int = 4) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_start(@start_month);
    RETURN CAST(hikarikit._fmod(MONTH(@d) - @start_month, 12) AS int) / 3 + 1;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_quarter_start(@d date, @start_month int = 4) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @k int, @r int;
    SET @e = hikarikit._need_start(@start_month);
    SET @k = hikarikit._fmod(MONTH(@d) - @start_month, 12);
    SET @r = hikarikit._ym_add(YEAR(@d), MONTH(@d), -(@k % 3));
    RETURN DATEFROMPARTS(@r / 100, @r % 100, 1);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_quarter_end(@d date, @start_month int = 4) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @k int, @r int;
    SET @e = hikarikit._need_start(@start_month);
    SET @k = hikarikit._fmod(MONTH(@d) - @start_month, 12);
    SET @r = hikarikit._ym_add(YEAR(@d), MONTH(@d), 3 - (@k % 3));
    RETURN DATEADD(day, -1, DATEFROMPARTS(@r / 100, @r % 100, 1));
END;
GO

-- 1 上期・2 下期
CREATE OR ALTER FUNCTION hikarikit.dates_calc_fiscal_half(@d date, @start_month int = 4) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._need_start(@start_month);
    RETURN CASE WHEN hikarikit._fmod(MONTH(@d) - @start_month, 12) < 6 THEN 1 ELSE 2 END;
END;
GO

-- ---- 期間 ---------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit.dates_calc_overlaps(@a_from date, @a_to date, @b_from date, @b_to date) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @lo date, @hi date;
    IF @a_from > @a_to OR @b_from > @b_to
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0008] 期間の始めが終わりより後です');
        RETURN NULL;
    END;
    SET @lo = CASE WHEN @a_from > @b_from THEN @a_from ELSE @b_from END;
    SET @hi = CASE WHEN @a_to < @b_to THEN @a_to ELSE @b_to END;
    RETURN CASE WHEN @lo <= @hi THEN 1 ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calc_overlap_days(@a_from date, @a_to date, @b_from date, @b_to date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @lo date, @hi date, @n int;
    IF @a_from > @a_to OR @b_from > @b_to
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0008] 期間の始めが終わりより後です');
        RETURN NULL;
    END;
    SET @lo = CASE WHEN @a_from > @b_from THEN @a_from ELSE @b_from END;
    SET @hi = CASE WHEN @a_to < @b_to THEN @a_to ELSE @b_to END;
    SET @n = DATEDIFF(day, @lo, @hi) + 1;
    RETURN CASE WHEN @n > 0 THEN @n ELSE 0 END;
END;
GO

-- 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_calc_list_days(@from_date date, @to_date date, @weekdays int = 127)
RETURNS @out TABLE (ord int, value date)
AS
BEGIN
    DECLARE @e int, @c date, @k int = 0;
    IF @from_date IS NULL OR @to_date IS NULL OR @weekdays IS NULL RETURN;
    IF @weekdays < 1 OR @weekdays > 127
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0010] weekdays は 1〜127 です');
        RETURN;
    END;
    IF @from_date > @to_date RETURN;
    SET @c = @from_date;
    WHILE 1 = 1
    BEGIN
        IF (@weekdays & POWER(2, hikarikit._wd(@c) - 1)) <> 0
        BEGIN
            SET @k += 1;
            IF @k > 3700
            BEGIN
                SET @e = hikarikit._raise(N'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます');
                RETURN;
            END;
            INSERT INTO @out (ord, value) VALUES (@k, @c);
        END;
        IF @c >= @to_date BREAK;
        SET @c = DATEADD(day, 1, @c);
    END;
    RETURN;
END;
GO

-- YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら 1
CREATE OR ALTER FUNCTION hikarikit.dates_calc_is_valid_date(@text nvarchar(max)) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @y int, @m int, @d int;
    IF @text COLLATE Latin1_General_100_BIN2 NOT LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' RETURN 0;
    SET @y = CAST(SUBSTRING(@text, 1, 4) AS int);
    SET @m = CAST(SUBSTRING(@text, 6, 2) AS int);
    SET @d = CAST(SUBSTRING(@text, 9, 2) AS int);
    IF @y < 1 OR @m < 1 OR @m > 12 OR @d < 1 OR @d > hikarikit._dim(@y, @m) RETURN 0;
    RETURN 1;
END;
GO

-- ---- 暦の周辺（元号・干支・学年）-------------------------------------------------

-- 元号の番号（1 明治 … 5 令和）。1873-01-01〜2099-12-31 の外は RANGE
CREATE OR ALTER FUNCTION hikarikit._era_idx(@d date) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @d < CAST('1873-01-01' AS date) OR @d > CAST('2099-12-31' AS date)
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 1873-01-01〜2099-12-31 だけです');
        RETURN NULL;
    END;
    RETURN CASE WHEN @d >= CAST('2019-05-01' AS date) THEN 5 WHEN @d >= CAST('1989-01-08' AS date) THEN 4
                WHEN @d >= CAST('1926-12-25' AS date) THEN 3 WHEN @d >= CAST('1912-07-30' AS date) THEN 2 ELSE 1 END;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_wareki_era_of(@d date) RETURNS nvarchar(10)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN CHOOSE(hikarikit._era_idx(@d), N'明治', N'大正', N'昭和', N'平成', N'令和');
END;
GO

-- 和暦の年（元年は 1）。1873-01-01〜2099-12-31 の外は RANGE（20_dates.sql の同名の関数を同じ意味で作り直す）
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_era_year(@d date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN YEAR(@d) - CHOOSE(hikarikit._era_idx(@d), 1868, 1912, 1926, 1989, 2019) + 1;
END;
GO

-- 元号の表（元号・略記・初日・末日。末日の無い令和は NULL）
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_eras()
RETURNS @out TABLE (ord int, era nvarchar(10), abbr nvarchar(10), first_day date, last_day date)
AS
BEGIN
    INSERT INTO @out (ord, era, abbr, first_day, last_day) VALUES
        (1, N'明治', N'M', CAST('1868-01-25' AS date), CAST('1912-07-29' AS date)),
        (2, N'大正', N'T', CAST('1912-07-30' AS date), CAST('1926-12-24' AS date)),
        (3, N'昭和', N'S', CAST('1926-12-25' AS date), CAST('1989-01-07' AS date)),
        (4, N'平成', N'H', CAST('1989-01-08' AS date), CAST('2019-04-30' AS date)),
        (5, N'令和', N'R', CAST('2019-05-01' AS date), NULL);
    RETURN;
END;
GO

-- 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_to_seireki(@era nvarchar(max), @year int) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @i int = 1, @k int = 0, @gy bigint, @nm nvarchar(2), @ee int;
    WHILE @i <= 5
    BEGIN
        SET @nm = CHOOSE(@i, N'明治', N'大正', N'昭和', N'平成', N'令和');
        IF @era COLLATE Latin1_General_100_BIN2 LIKE @nm
           OR @era COLLATE Latin1_General_100_BIN2 LIKE SUBSTRING(@nm, 1, 1)
           OR (@era COLLATE Latin1_General_100_BIN2 LIKE N'[A-Za-z]' AND UPPER(@era) = SUBSTRING(N'MTSHR', @i, 1))
        BEGIN
            SET @k = @i;
            BREAK;
        END;
        SET @i += 1;
    END;
    IF @k = 0 OR @year < 1
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0011] 元号か年が不正です');
        RETURN NULL;
    END;
    SET @gy = CHOOSE(@k, 1868, 1912, 1926, 1989, 2019) + CAST(@year AS bigint) - 1;
    SET @ee = CHOOSE(@k, 1912, 1926, 1989, 2019, 0);
    IF @k < 5 AND @gy > @ee
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0012] その元号にない年です');
        RETURN NULL;
    END;
    IF @gy < 1873 OR @gy > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 1873〜2099 年だけです');
        RETURN NULL;
    END;
    RETURN CAST(@gy AS int);
END;
GO

-- ---- 元号の番号つきの和暦（1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え）----

-- 半角数字 @w けたの文字を確かめ、元号の番号 * 100 + 年 を返す。けた・文字の誤りは PARSE、番号が 1〜5 の外・年が 00 は INVALID
CREATE OR ALTER FUNCTION hikarikit._code_split(@text nvarchar(max), @w int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @g int, @yy int;
    -- LEN は末尾の空白を数えないので、バイト数から数える
    IF DATALENGTH(@text) <> @w * 2 OR @text COLLATE Latin1_General_100_BIN2 LIKE N'%[^0-9]%'
    BEGIN
        SET @e = hikarikit._raise(N'PARSE: [HK-CALC-0013] 半角数字で決まったけた数で書いてください');
        RETURN NULL;
    END;
    SET @g = CAST(SUBSTRING(@text, 1, 1) AS int);
    SET @yy = CAST(SUBSTRING(@text, 2, 2) AS int);
    IF @g < 1 OR @g > 5 OR @yy < 1
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0014] 元号の番号（1〜5）か年が不正です');
        RETURN NULL;
    END;
    RETURN @g * 100 + @yy;
END;
GO

CREATE OR ALTER FUNCTION hikarikit._need_era_rule(@rule int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @rule NOT IN (0, 1)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] rule は 0（法律どおり）か 1（年度で切り替え）です');
        RETURN NULL;
    END;
    RETURN 0;
END;
GO

-- 改元の日 @d 以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）
CREATE OR ALTER FUNCTION hikarikit._fiscal_first_year(@d date) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN MONTH(@d) * 100 + DAY(@d) <= 401 THEN YEAR(@d) ELSE YEAR(@d) + 1 END;
END;
GO

-- 元号 @g（1〜5）の年 @yy がルールで何年か。その元号に無い年は INVALID、1873〜2099 年の外は RANGE
CREATE OR ALTER FUNCTION hikarikit._code_year(@g int, @yy int, @rule int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @first int, @last int, @gy int;
    IF @rule = 0
    BEGIN
        SET @first = YEAR(hikarikit._era_start(@g));
        SET @last = CASE WHEN @g < 5 THEN YEAR(DATEADD(day, -1, hikarikit._era_start(@g + 1))) ELSE NULL END;
    END
    ELSE
    BEGIN
        SET @first = hikarikit._fiscal_first_year(hikarikit._era_start(@g));
        SET @last = CASE WHEN @g < 5 THEN hikarikit._fiscal_first_year(hikarikit._era_start(@g + 1)) ELSE NULL END;
    END;
    SET @gy = YEAR(hikarikit._era_start(@g)) + @yy - 1;
    IF @gy < @first OR (@last IS NOT NULL AND @gy > @last)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0012] その元号にない年です');
        RETURN NULL;
    END;
    IF @gy < 1873 OR @gy > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 1873〜2099 年だけです');
        RETURN NULL;
    END;
    RETURN @gy;
END;
GO

-- 日付 @d の元号の番号（1〜5）。rule が 1 なら年度の初日の元号。1873-01-01〜2099-12-31 の外は RANGE
CREATE OR ALTER FUNCTION hikarikit._era_idx_rule(@d date, @rule int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @i int, @k date;
    SET @i = hikarikit._era_idx(@d);
    SET @k = @d;
    IF @rule = 1
        SET @k = DATEFROMPARTS(CASE WHEN MONTH(@d) >= 4 THEN YEAR(@d) ELSE YEAR(@d) - 1 END, 4, 1);
    SET @i = 5;
    WHILE @i > 1
    BEGIN
        IF @k >= hikarikit._era_start(@i) RETURN @i;
        SET @i -= 1;
    END;
    RETURN 1;
END;
GO

-- 元号の番号つきの年 GYY（"504" = 令和 4 年）から西暦の年
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_year_from_code(@text nvarchar(max), @rule int = 0) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @gy int;
    IF @text IS NULL OR @rule IS NULL RETURN NULL;
    SET @gy = hikarikit._code_split(@text, 3);
    SET @e = hikarikit._need_era_rule(@rule);
    RETURN hikarikit._code_year(@gy / 100, @gy % 100, @rule);
END;
GO

-- 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）を日付にする
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_from_code(@text nvarchar(max), @rule int = 0) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @gy int, @g int, @y int, @m int, @d int, @date date;
    IF @text IS NULL OR @rule IS NULL RETURN NULL;
    SET @gy = hikarikit._code_split(@text, 7);
    SET @e = hikarikit._need_era_rule(@rule);
    SET @g = @gy / 100;
    SET @y = hikarikit._code_year(@g, @gy % 100, @rule);
    SET @m = CAST(SUBSTRING(@text, 4, 2) AS int);
    SET @d = CAST(SUBSTRING(@text, 6, 2) AS int);
    IF @m < 1 OR @m > 12
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日です');
        RETURN NULL;
    END;
    IF @d < 1 OR @d > hikarikit._dim(@y, @m)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日です');
        RETURN NULL;
    END;
    SET @date = DATEFROMPARTS(@y, @m, @d);
    IF hikarikit._era_idx_rule(@date, @rule) <> @g
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0004] その元号の期間にない日です');
        RETURN NULL;
    END;
    RETURN @date;
END;
GO

-- 日付を元号の番号つきの 7 けた GYYMMDD にする。1873-01-01〜2099-12-31 の外は RANGE（rule より先）
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_to_code(@d date, @rule int = 0) RETURNS nvarchar(10)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @g int;
    IF @d IS NULL OR @rule IS NULL RETURN NULL;
    SET @g = hikarikit._era_idx(@d);
    SET @e = hikarikit._need_era_rule(@rule);
    SET @g = hikarikit._era_idx_rule(@d, @rule);
    RETURN CAST(@g AS nvarchar(1))
        + RIGHT(N'0' + CAST(YEAR(@d) - YEAR(hikarikit._era_start(@g)) + 1 AS nvarchar(4)), 2)
        + RIGHT(N'0' + CAST(MONTH(@d) AS nvarchar(2)), 2) + RIGHT(N'0' + CAST(DAY(@d) AS nvarchar(2)), 2);
END;
GO

-- 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは dates_wareki_from_code と同じ
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_code_to_ymd(@text nvarchar(max), @rule int = 0) RETURNS nvarchar(10)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @d date;
    SET @d = hikarikit.dates_wareki_from_code(@text, @rule);
    RETURN CONVERT(nvarchar(8), @d, 112);
END;
GO

-- 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
-- 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_ymd_to_code(@text nvarchar(max), @rule int = 0) RETURNS nvarchar(10)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @y int, @m int, @d int;
    IF @text IS NULL OR @rule IS NULL RETURN NULL;
    IF DATALENGTH(@text) <> 16 OR @text COLLATE Latin1_General_100_BIN2 LIKE N'%[^0-9]%'
    BEGIN
        SET @e = hikarikit._raise(N'PARSE: [HK-CALC-0013] 半角数字 8 けたで書いてください');
        RETURN NULL;
    END;
    SET @y = CAST(SUBSTRING(@text, 1, 4) AS int);
    SET @m = CAST(SUBSTRING(@text, 5, 2) AS int);
    SET @d = CAST(SUBSTRING(@text, 7, 2) AS int);
    IF @y < 1 OR @m < 1 OR @m > 12
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日です');
        RETURN NULL;
    END;
    IF @d < 1 OR @d > hikarikit._dim(@y, @m)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日です');
        RETURN NULL;
    END;
    RETURN hikarikit.dates_wareki_to_code(DATEFROMPARTS(@y, @m, @d), @rule);
END;
GO

-- 元号の切り替わりのルールを選んで和暦の文字列にする。@style は dates_wareki_format と同じ（0〜3）。範囲外は INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_wareki_format_with_rule(@d date, @style int, @rule int) RETURNS nvarchar(40)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @g int, @ey int, @m int, @dd int, @nm nvarchar(10), @lt nvarchar(1);
    IF @d IS NULL OR @style IS NULL OR @rule IS NULL RETURN NULL;
    SET @g = hikarikit._era_idx(@d);
    IF @style < 0 OR @style > 3
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] style は 0〜3 です');
        RETURN NULL;
    END;
    SET @e = hikarikit._need_era_rule(@rule);
    SET @g = hikarikit._era_idx_rule(@d, @rule);
    SET @ey = YEAR(@d) - YEAR(hikarikit._era_start(@g)) + 1;
    SET @m = MONTH(@d);
    SET @dd = DAY(@d);
    SET @nm = CHOOSE(@g, N'明治', N'大正', N'昭和', N'平成', N'令和');
    SET @lt = CHOOSE(@g, N'M', N'T', N'S', N'H', N'R');
    IF @style = 0
        RETURN @nm + CASE WHEN @ey = 1 THEN N'元' ELSE CAST(@ey AS nvarchar(10)) END + N'年' + CAST(@m AS nvarchar(2)) + N'月' + CAST(@dd AS nvarchar(2)) + N'日';
    IF @style = 1
        RETURN @nm + CAST(@ey AS nvarchar(10)) + N'年' + CAST(@m AS nvarchar(2)) + N'月' + CAST(@dd AS nvarchar(2)) + N'日';
    IF @style = 2
        RETURN @lt + CAST(@ey AS nvarchar(10)) + N'.' + CAST(@m AS nvarchar(2)) + N'.' + CAST(@dd AS nvarchar(2));
    RETURN @lt + RIGHT(N'0' + CAST(@ey AS nvarchar(10)), 2) + N'.' + RIGHT(N'0' + CAST(@m AS nvarchar(2)), 2) + N'.' + RIGHT(N'0' + CAST(@dd AS nvarchar(2)), 2);
END;
GO

-- 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）
CREATE OR ALTER FUNCTION hikarikit.dates_calc_eto_of_year(@year int) RETURNS nvarchar(10)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @i int;
    SET @e = hikarikit._need_year(@year);
    SET @i = hikarikit._fmod(@year - 4, 60);
    RETURN SUBSTRING(N'甲乙丙丁戊己庚辛壬癸', @i % 10 + 1, 1) + SUBSTRING(N'子丑寅卯辰巳午未申酉戌亥', @i % 12 + 1, 1);
END;
GO

-- 日の干支（60 日の周期。2000-01-01 は戊午）
CREATE OR ALTER FUNCTION hikarikit.dates_calc_eto_of_day(@d date) RETURNS nvarchar(10)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @i int = CAST((CAST(hikarikit._ord(@d) AS bigint) + 1721425 + 49) % 60 AS int);
    RETURN SUBSTRING(N'甲乙丙丁戊己庚辛壬癸', @i % 10 + 1, 1) + SUBSTRING(N'子丑寅卯辰巳午未申酉戌亥', @i % 12 + 1, 1);
END;
GO

-- 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）
CREATE OR ALTER FUNCTION hikarikit.dates_ages_school_grade(@birth date, @on_date date) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @byr int, @bm int, @bd int, @oy int, @om int, @sy int, @entry int, @g int;
    IF @on_date < @birth
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0007] 基準日が生年月日より前です');
        RETURN NULL;
    END;
    SET @byr = YEAR(@birth); SET @bm = MONTH(@birth); SET @bd = DAY(@birth);
    SET @oy = YEAR(@on_date); SET @om = MONTH(@on_date);
    SET @sy = CASE WHEN @om >= 4 THEN @oy ELSE @oy - 1 END;
    SET @entry = CASE WHEN @bm * 100 + @bd <= 401 THEN @byr + 6 ELSE @byr + 7 END;
    SET @g = @sy - @entry + 1;
    IF @g < 1 RETURN 0;
    RETURN CASE WHEN @g > 12 THEN 13 ELSE @g END;
END;
GO

-- ---- 文字列の補助（dates_text・dates_calendar が使う。STRING_SPLIT は順序が決まらないので使わない）----------------

-- 区切り文字 d で分けた n 番目（1 始まり）。足りなければ空文字（PostgreSQL の split_part と同じ）
CREATE OR ALTER FUNCTION hikarikit._split_part(@s nvarchar(max), @d nvarchar(10), @n int) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @pos int = 1, @k int = 1, @q int, @dl int = DATALENGTH(@d) / 2;
    WHILE @k < @n
    BEGIN
        SET @q = CHARINDEX(@d, @s COLLATE Latin1_General_100_BIN2, @pos);
        IF @q = 0 RETURN N'';
        SET @pos = @q + @dl;
        SET @k += 1;
    END;
    SET @q = CHARINDEX(@d, @s COLLATE Latin1_General_100_BIN2, @pos);
    IF @q = 0 RETURN SUBSTRING(@s, @pos, DATALENGTH(@s) / 2 + 1);
    RETURN SUBSTRING(@s, @pos, @q - @pos);
END;
GO

-- 区切り文字 d で分けたときの個数（空文字でも 1。string_to_array と同じ）
CREATE OR ALTER FUNCTION hikarikit._nitems(@s nvarchar(max), @d nvarchar(10)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    RETURN (DATALENGTH(@s) - DATALENGTH(REPLACE(@s COLLATE Latin1_General_100_BIN2, @d, N''))) / DATALENGTH(@d) + 1;
END;
GO
