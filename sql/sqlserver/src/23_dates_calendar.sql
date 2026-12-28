-- JP Hikari Kit SQL 版（SQL Server）: 会社のカレンダーモジュール（dates_calendar）
-- 文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
-- 手本は Python 版 hikarikit/dates_calendar（PostgreSQL 版の移植）。定義の書き方・誤りの場所つきの INVALID は docs/dates-ext.md。
-- 誤りの場所は 'INVALID@yearly:2: [HK-CAL-0005] …' のようにメッセージの頭に付く（場所の無い INVALID は 'INVALID: [番号] …'）。error_kind は ': ' の前までを返す。
-- 祝日を使う定義（holiday=jp・base が std・bank・gov）は 1955〜2099 年だけ（外は RANGE）。祝日は表 hikarikit.calendar_holiday。
-- 全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
-- 営業日の一覧・休みの日の一覧・祝日の一覧は 3,700 個を超えると RANGE。
-- 注意: 既存の dates モジュール（20_dates.sql）の関数は使わない（dates_calc のものだけ）。文字の比べ方は BIN2 照合順序。
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部 ---------------------------------------------------------------

-- 定義の誤り。loc が NULL なら場所なしの INVALID、あれば 'INVALID@loc: …'（常にエラーで終わる）。code は理由ごとの番号（HK-CAL-0001 など）
CREATE OR ALTER FUNCTION hikarikit._e_at(@loc nvarchar(max), @code nvarchar(20)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @loc IS NULL SET @e = hikarikit._raise(N'INVALID: [' + @code + N'] カレンダーの定義が不正です');
    ELSE SET @e = hikarikit._raise(N'INVALID@' + @loc + N': [' + @code + N'] カレンダーの定義が不正です');
    RETURN @e;
END;
GO

-- 祝日の名前（祝日の表を引く。祝日でなければ NULL。1955〜2099 年の外は RANGE）
CREATE OR ALTER FUNCTION hikarikit._holiday_name(@d date) RETURNS nvarchar(100)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @h nvarchar(100);
    IF YEAR(@d) < 1955 OR YEAR(@d) > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです');
        RETURN NULL;
    END;
    SELECT @h = hname FROM hikarikit.calendar_holiday WHERE hday = @d;
    RETURN @h;
END;
GO

-- 昇順で重複のない固定幅のキーの並び（, 区切り）にキーを足す
CREATE OR ALTER FUNCTION hikarikit._keys_add(@lst nvarchar(max), @k nvarchar(40)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @w int = DATALENGTH(@k) / 2 + 1, @n int, @i int = 0, @c nvarchar(40), @len int = DATALENGTH(@lst) / 2;
    IF @len = 0 RETURN @k;
    SET @n = (@len + 1) / @w;
    SET @c = SUBSTRING(@lst, (@n - 1) * @w + 1, @w - 1);
    IF @c COLLATE Latin1_General_100_BIN2 < @k COLLATE Latin1_General_100_BIN2 RETURN @lst + N',' + @k;
    WHILE @i < @n
    BEGIN
        SET @c = SUBSTRING(@lst, @i * @w + 1, @w - 1);
        IF @c COLLATE Latin1_General_100_BIN2 = @k COLLATE Latin1_General_100_BIN2 RETURN @lst;
        IF @c COLLATE Latin1_General_100_BIN2 > @k COLLATE Latin1_General_100_BIN2
            RETURN SUBSTRING(@lst, 1, @i * @w) + @k + N',' + SUBSTRING(@lst, @i * @w + 1, @len);
        SET @i += 1;
    END;
    RETURN @lst + N',' + @k;
END;
GO

-- 月日（MM-DD）を読んでキーの 4 文字（MMDD）にする。誤りは INVALID@loc
CREATE OR ALTER FUNCTION hikarikit._cal_md(@t nvarchar(max), @nm nvarchar(40), @idx int) RETURNS nvarchar(4)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @m int, @d int;
    IF @t COLLATE Latin1_General_100_BIN2 NOT LIKE N'[0-9][0-9]-[0-9][0-9]'
    BEGIN
        SET @e = hikarikit._e_at(@nm + N':' + CAST(@idx AS nvarchar(10)), N'HK-CAL-0005');
        RETURN NULL;
    END;
    SET @m = CAST(SUBSTRING(@t, 1, 2) AS int);
    SET @d = CAST(SUBSTRING(@t, 4, 2) AS int);
    IF @m < 1 OR @m > 12 OR @d < 1 OR @d > hikarikit._dim(2000, @m)
    BEGIN
        SET @e = hikarikit._e_at(@nm + N':' + CAST(@idx AS nvarchar(10)), N'HK-CAL-0005');
        RETURN NULL;
    END;
    RETURN SUBSTRING(@t, 1, 2) + SUBSTRING(@t, 4, 2);
END;
GO

-- YYYY-MM-DD を読んでキーの 8 文字にする。誤りは NULL
CREATE OR ALTER FUNCTION hikarikit._cal_iso(@t nvarchar(max)) RETURNS nvarchar(8)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @y int, @m int, @d int;
    IF @t COLLATE Latin1_General_100_BIN2 NOT LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' RETURN NULL;
    SET @y = CAST(SUBSTRING(@t, 1, 4) AS int);
    SET @m = CAST(SUBSTRING(@t, 6, 2) AS int);
    SET @d = CAST(SUBSTRING(@t, 9, 2) AS int);
    IF @y < 1 OR @m < 1 OR @m > 12 OR @d < 1 OR @d > hikarikit._dim(@y, @m) RETURN NULL;
    RETURN SUBSTRING(@t, 1, 4) + SUBSTRING(@t, 6, 2) + SUBSTRING(@t, 9, 2);
END;
GO

-- 定義を読んで検査し、決まった形（base=…;weekly=…;nth=…;yearly=…;holiday=…;dates=…;work=…）の文字列にする
CREATE OR ALTER FUNCTION hikarikit._cal_normalize(@p_text nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @s nvarchar(max), @nseg int, @sg int = 1, @seg nvarchar(max), @nm nvarchar(max), @val nvarchar(max), @eq int,
            @seen nvarchar(max) = N',', @nit int, @it int, @item nvarchar(max), @i int, @k nvarchar(max),
            @base nvarchar(10) = N'none', @hol nvarchar(10) = N'none',
            @weekly nvarchar(max) = N'', @nth nvarchar(max) = N'', @yearly nvarchar(max) = N'', @dates nvarchar(max) = N'', @work nvarchar(max) = N'',
            @w int, @head nvarchar(max), @np int, @ka nvarchar(20), @kb nvarchar(20), @a nvarchar(10), @b nvarchar(10),
            @out nvarchar(max) = N'', @key nvarchar(40), @sec nvarchar(max), @n int, @j int, @tl int;
    SET @s = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@p_text COLLATE Latin1_General_100_BIN2, N' ', N''), NCHAR(9), N''), NCHAR(13), N''), NCHAR(10), N''), NCHAR(12288), N'');
    SET @nseg = hikarikit._nitems(@s, N';');
    WHILE @sg <= @nseg
    BEGIN
        SET @seg = hikarikit._split_part(@s, N';', @sg);
        SET @sg += 1;
        IF DATALENGTH(@seg) = 0 CONTINUE;
        SET @eq = CHARINDEX(N'=', @seg COLLATE Latin1_General_100_BIN2);
        IF @eq = 0
        BEGIN
            SET @nm = @seg; SET @val = N'';
        END
        ELSE
        BEGIN
            SET @nm = SUBSTRING(@seg, 1, @eq - 1); SET @val = SUBSTRING(@seg, @eq + 1, DATALENGTH(@seg) / 2);
        END;
        IF @nm COLLATE Latin1_General_100_BIN2 NOT IN (N'base', N'weekly', N'nth', N'yearly', N'holiday', N'dates', N'work')
        BEGIN
            SET @e = hikarikit._e_at(@nm, N'HK-CAL-0001');
            RETURN NULL;
        END;
        IF CHARINDEX(N',' + @nm + N',', @seen COLLATE Latin1_General_100_BIN2) > 0
        BEGIN
            SET @e = hikarikit._e_at(@nm, N'HK-CAL-0001');
            RETURN NULL;
        END;
        SET @seen += @nm + N',';
        IF @eq = 0
        BEGIN
            SET @e = hikarikit._e_at(@nm, N'HK-CAL-0002');
            RETURN NULL;
        END;
        IF @nm COLLATE Latin1_General_100_BIN2 = N'base'
        BEGIN
            IF @val COLLATE Latin1_General_100_BIN2 NOT IN (N'none', N'std', N'bank', N'gov')
            BEGIN
                SET @e = hikarikit._e_at(@nm, N'HK-CAL-0003');
                RETURN NULL;
            END;
            SET @base = @val;
        END
        ELSE IF @nm COLLATE Latin1_General_100_BIN2 = N'holiday'
        BEGIN
            IF @val COLLATE Latin1_General_100_BIN2 NOT IN (N'jp', N'none')
            BEGIN
                SET @e = hikarikit._e_at(@nm, N'HK-CAL-0003');
                RETURN NULL;
            END;
            SET @hol = @val;
        END
        ELSE
        BEGIN
            SET @nit = CASE WHEN DATALENGTH(@val) = 0 THEN 0 ELSE hikarikit._nitems(@val, N',') END;
            SET @it = 1;
            WHILE @it <= @nit
            BEGIN
                SET @item = hikarikit._split_part(@val, N',', @it);
                IF @nm COLLATE Latin1_General_100_BIN2 = N'weekly'
                BEGIN
                    SET @w = 0; SET @j = 1;
                    WHILE @j <= 7
                    BEGIN
                        IF @item COLLATE Latin1_General_100_BIN2 = CHOOSE(@j, N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun') BEGIN SET @w = @j; BREAK; END;
                        SET @j += 1;
                    END;
                    IF @w = 0
                    BEGIN
                        SET @e = hikarikit._e_at(N'weekly:' + CAST(@it AS nvarchar(10)), N'HK-CAL-0004');
                        RETURN NULL;
                    END;
                    SET @weekly = hikarikit._keys_add(@weekly, CAST(@w AS nvarchar(1)));
                END
                ELSE IF @nm COLLATE Latin1_General_100_BIN2 = N'nth'
                BEGIN
                    SET @tl = DATALENGTH(@item) / 2;
                    SET @w = 0;
                    IF @tl >= 3
                    BEGIN
                        SET @j = 1;
                        WHILE @j <= 7
                        BEGIN
                            IF RIGHT(@item, 3) COLLATE Latin1_General_100_BIN2 = CHOOSE(@j, N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun') BEGIN SET @w = @j; BREAK; END;
                            SET @j += 1;
                        END;
                    END;
                    SET @head = CASE WHEN @tl >= 3 THEN SUBSTRING(@item, 1, @tl - 3) ELSE N'' END;
                    IF @tl < 3 OR @w = 0 OR @head COLLATE Latin1_General_100_BIN2 NOT IN (N'1', N'2', N'3', N'4', N'5', N'-1', N'-2', N'-3', N'-4', N'-5')
                    BEGIN
                        SET @e = hikarikit._e_at(N'nth:' + CAST(@it AS nvarchar(10)), N'HK-CAL-0004');
                        RETURN NULL;
                    END;
                    SET @nth = hikarikit._keys_add(@nth, CAST(@w AS nvarchar(1)) + RIGHT(N'0' + CAST(CAST(@head AS int) + 10 AS nvarchar(10)), 2));
                END
                ELSE IF @nm COLLATE Latin1_General_100_BIN2 = N'yearly'
                BEGIN
                    SET @np = hikarikit._nitems(@item, N'..');
                    IF DATALENGTH(@item) = 0 OR @np > 2
                    BEGIN
                        SET @e = hikarikit._e_at(N'yearly:' + CAST(@it AS nvarchar(10)), N'HK-CAL-0005');
                        RETURN NULL;
                    END;
                    SET @ka = hikarikit._cal_md(hikarikit._split_part(@item, N'..', 1), N'yearly', @it);
                    SET @kb = CASE WHEN @np = 1 THEN @ka ELSE hikarikit._cal_md(hikarikit._split_part(@item, N'..', 2), N'yearly', @it) END;
                    SET @yearly = hikarikit._keys_add(@yearly, @ka + @kb);
                END
                ELSE
                BEGIN
                    SET @np = hikarikit._nitems(@item, N'..');
                    IF DATALENGTH(@item) = 0 OR @np > 2
                    BEGIN
                        SET @e = hikarikit._e_at(@nm + N':' + CAST(@it AS nvarchar(10)), N'HK-CAL-0006');
                        RETURN NULL;
                    END;
                    SET @ka = hikarikit._cal_iso(hikarikit._split_part(@item, N'..', 1));
                    SET @kb = CASE WHEN @np = 1 THEN @ka ELSE hikarikit._cal_iso(hikarikit._split_part(@item, N'..', 2)) END;
                    IF @ka IS NULL OR @kb IS NULL OR @ka COLLATE Latin1_General_100_BIN2 > @kb COLLATE Latin1_General_100_BIN2
                    BEGIN
                        SET @e = hikarikit._e_at(@nm + N':' + CAST(@it AS nvarchar(10)), N'HK-CAL-0006');
                        RETURN NULL;
                    END;
                    IF @nm COLLATE Latin1_General_100_BIN2 = N'dates' SET @dates = hikarikit._keys_add(@dates, @ka + @kb);
                    ELSE SET @work = hikarikit._keys_add(@work, @ka + @kb);
                END;
                SET @it += 1;
            END;
        END;
    END;
    -- 決まった形
    IF CHARINDEX(N',base,', @seen COLLATE Latin1_General_100_BIN2) > 0 SET @out += N';base=' + @base;
    IF DATALENGTH(@weekly) > 0
    BEGIN
        SET @sec = N''; SET @n = (DATALENGTH(@weekly) / 2 + 1) / 2; SET @i = 0;
        WHILE @i < @n
        BEGIN
            SET @sec += CASE WHEN @i > 0 THEN N',' ELSE N'' END + CHOOSE(CAST(SUBSTRING(@weekly, @i * 2 + 1, 1) AS int), N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun');
            SET @i += 1;
        END;
        SET @out += N';weekly=' + @sec;
    END;
    IF DATALENGTH(@nth) > 0
    BEGIN
        SET @sec = N''; SET @n = (DATALENGTH(@nth) / 2 + 1) / 4; SET @i = 0;
        WHILE @i < @n
        BEGIN
            SET @key = SUBSTRING(@nth, @i * 4 + 1, 3);
            SET @sec += CASE WHEN @i > 0 THEN N',' ELSE N'' END + CAST(CAST(SUBSTRING(@key, 2, 2) AS int) - 10 AS nvarchar(10))
                        + CHOOSE(CAST(SUBSTRING(@key, 1, 1) AS int), N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun');
            SET @i += 1;
        END;
        SET @out += N';nth=' + @sec;
    END;
    IF DATALENGTH(@yearly) > 0
    BEGIN
        SET @sec = N''; SET @n = (DATALENGTH(@yearly) / 2 + 1) / 9; SET @i = 0;
        WHILE @i < @n
        BEGIN
            SET @key = SUBSTRING(@yearly, @i * 9 + 1, 8);
            SET @a = SUBSTRING(@key, 1, 2) + N'-' + SUBSTRING(@key, 3, 2);
            SET @b = SUBSTRING(@key, 5, 2) + N'-' + SUBSTRING(@key, 7, 2);
            SET @sec += CASE WHEN @i > 0 THEN N',' ELSE N'' END + @a + CASE WHEN @a = @b THEN N'' ELSE N'..' + @b END;
            SET @i += 1;
        END;
        SET @out += N';yearly=' + @sec;
    END;
    IF CHARINDEX(N',holiday,', @seen COLLATE Latin1_General_100_BIN2) > 0 SET @out += N';holiday=' + @hol;
    SET @j = 1;
    WHILE @j <= 2
    BEGIN
        SET @k = CASE WHEN @j = 1 THEN @dates ELSE @work END;
        IF DATALENGTH(@k) > 0
        BEGIN
            SET @sec = N''; SET @n = (DATALENGTH(@k) / 2 + 1) / 17; SET @i = 0;
            WHILE @i < @n
            BEGIN
                SET @key = SUBSTRING(@k, @i * 17 + 1, 16);
                SET @a = SUBSTRING(@key, 1, 4) + N'-' + SUBSTRING(@key, 5, 2) + N'-' + SUBSTRING(@key, 7, 2);
                SET @b = SUBSTRING(@key, 9, 4) + N'-' + SUBSTRING(@key, 13, 2) + N'-' + SUBSTRING(@key, 15, 2);
                SET @sec += CASE WHEN @i > 0 THEN N',' ELSE N'' END + @a + CASE WHEN @a = @b THEN N'' ELSE N'..' + @b END;
                SET @i += 1;
            END;
            SET @out += N';' + CASE WHEN @j = 1 THEN N'dates' ELSE N'work' END + N'=' + @sec;
        END;
        SET @j += 1;
    END;
    RETURN SUBSTRING(@out, 2, DATALENGTH(@out) / 2);
END;
GO

-- 決まった形の定義から、名前の節の値を取り出す（無ければ NULL）
CREATE OR ALTER FUNCTION hikarikit._cal_sec(@nc nvarchar(max), @nm nvarchar(20)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @all nvarchar(max) = N';' + @nc, @p int, @r nvarchar(max);
    SET @p = CHARINDEX(N';' + @nm + N'=', @all COLLATE Latin1_General_100_BIN2);
    IF @p = 0 RETURN NULL;
    SET @r = SUBSTRING(@all, @p + DATALENGTH(@nm) / 2 + 2, DATALENGTH(@all) / 2);
    SET @p = CHARINDEX(N';', @r COLLATE Latin1_General_100_BIN2);
    RETURN CASE WHEN @p = 0 THEN @r ELSE SUBSTRING(@r, 1, @p - 1) END;
END;
GO

-- 日付（YYYY-MM-DD）が範囲（, 区切りの `日付` か `日付..日付`）の中か
CREATE OR ALTER FUNCTION hikarikit._cal_in_ranges(@ds nvarchar(10), @rs nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int, @i int = 1, @r nvarchar(100), @p int;
    IF @rs IS NULL OR DATALENGTH(@rs) = 0 RETURN 0;
    SET @n = hikarikit._nitems(@rs, N',');
    WHILE @i <= @n
    BEGIN
        SET @r = hikarikit._split_part(@rs, N',', @i);
        SET @p = CHARINDEX(N'..', @r COLLATE Latin1_General_100_BIN2);
        IF @p = 0
        BEGIN
            IF @ds COLLATE Latin1_General_100_BIN2 = @r COLLATE Latin1_General_100_BIN2 RETURN 1;
        END
        ELSE IF @ds COLLATE Latin1_General_100_BIN2 >= SUBSTRING(@r, 1, @p - 1) COLLATE Latin1_General_100_BIN2
             AND @ds COLLATE Latin1_General_100_BIN2 <= SUBSTRING(@r, @p + 2, 20) COLLATE Latin1_General_100_BIN2
            RETURN 1;
        SET @i += 1;
    END;
    RETURN 0;
END;
GO

-- 休みの理由（営業日なら NULL）。nc は決まった形の定義
CREATE OR ALTER FUNCTION hikarikit._cal_reason(@d date, @nc nvarchar(max)) RETURNS nvarchar(100)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @ds nvarchar(10) = CONVERT(nvarchar(10), @d, 23), @y int = YEAR(@d), @m int = MONTH(@d), @dd int = DAY(@d), @w int,
            @base nvarchar(10), @uses bit, @h nvarchar(100), @s nvarchar(max), @k int, @back int, @it nvarchar(40), @nn int, @wn nvarchar(3),
            @md nvarchar(5) = SUBSTRING(CONVERT(nvarchar(10), @d, 23), 6, 5), @p int, @a nvarchar(5), @b nvarchar(5), @cnt int, @i int, @wc nvarchar(1);
    IF hikarikit._cal_in_ranges(@ds, hikarikit._cal_sec(@nc, N'work')) = 1 RETURN NULL;
    SET @base = COALESCE(hikarikit._cal_sec(@nc, N'base'), N'none');
    SET @uses = CASE WHEN @base <> N'none' OR COALESCE(hikarikit._cal_sec(@nc, N'holiday'), N'none') = N'jp' THEN 1 ELSE 0 END;
    IF @uses = 1 AND (@y < 1955 OR @y > 2099)
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです');
        RETURN NULL;
    END;
    SET @w = hikarikit._wd(@d);
    SET @wc = SUBSTRING(N'月火水木金土日', @w, 1);
    IF @base <> N'none'
    BEGIN
        IF @w = 6 RETURN N'土曜';
        IF @w = 7 RETURN N'日曜';
    END;
    IF @uses = 1
    BEGIN
        SET @h = hikarikit._holiday_name(@d);
        IF @h IS NOT NULL RETURN @h;
    END;
    IF @base = N'bank' AND ((@m = 12 AND @dd = 31) OR (@m = 1 AND @dd <= 3)) RETURN N'年末年始';
    IF @base = N'gov' AND ((@m = 12 AND @dd >= 29) OR (@m = 1 AND @dd <= 3)) RETURN N'年末年始';
    SET @s = hikarikit._cal_sec(@nc, N'weekly');
    IF @s IS NOT NULL AND CHARINDEX(N',' + CHOOSE(@w, N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun') + N',', N',' + @s + N',') > 0
        RETURN N'毎週';
    SET @s = hikarikit._cal_sec(@nc, N'nth');
    IF @s IS NOT NULL
    BEGIN
        SET @k = (@dd - 1) / 7 + 1;
        SET @back = (hikarikit._dim(@y, @m) - @dd) / 7 + 1;
        SET @cnt = hikarikit._nitems(@s, N',');
        SET @i = 1;
        WHILE @i <= @cnt
        BEGIN
            SET @it = hikarikit._split_part(@s, N',', @i);
            SET @nn = CAST(SUBSTRING(@it, 1, DATALENGTH(@it) / 2 - 3) AS int);
            SET @wn = RIGHT(@it, 3);
            IF @wn COLLATE Latin1_General_100_BIN2 = CHOOSE(@w, N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun') AND (@k = @nn OR @back = -@nn)
            BEGIN
                IF @nn > 0 RETURN N'第' + CAST(@nn AS nvarchar(10)) + @wc + N'曜';
                IF @nn = -1 RETURN N'最終' + @wc + N'曜';
                RETURN N'後ろから第' + CAST(-@nn AS nvarchar(10)) + @wc + N'曜';
            END;
            SET @i += 1;
        END;
    END;
    SET @s = hikarikit._cal_sec(@nc, N'yearly');
    IF @s IS NOT NULL
    BEGIN
        SET @cnt = hikarikit._nitems(@s, N',');
        SET @i = 1;
        WHILE @i <= @cnt
        BEGIN
            SET @it = hikarikit._split_part(@s, N',', @i);
            SET @p = CHARINDEX(N'..', @it COLLATE Latin1_General_100_BIN2);
            SET @a = CASE WHEN @p = 0 THEN @it ELSE SUBSTRING(@it, 1, @p - 1) END;
            SET @b = CASE WHEN @p = 0 THEN @it ELSE SUBSTRING(@it, @p + 2, 10) END;
            IF (@a COLLATE Latin1_General_100_BIN2 <= @b COLLATE Latin1_General_100_BIN2
                AND @md COLLATE Latin1_General_100_BIN2 >= @a COLLATE Latin1_General_100_BIN2
                AND @md COLLATE Latin1_General_100_BIN2 <= @b COLLATE Latin1_General_100_BIN2)
               OR (@a COLLATE Latin1_General_100_BIN2 > @b COLLATE Latin1_General_100_BIN2
                   AND (@md COLLATE Latin1_General_100_BIN2 >= @a COLLATE Latin1_General_100_BIN2
                        OR @md COLLATE Latin1_General_100_BIN2 <= @b COLLATE Latin1_General_100_BIN2))
                RETURN N'毎年';
            SET @i += 1;
        END;
    END;
    IF hikarikit._cal_in_ranges(@ds, hikarikit._cal_sec(@nc, N'dates')) = 1 RETURN N'指定日';
    RETURN NULL;
END;
GO

-- n 日の次（direction=1）か前（-1）の営業日。3,700 日探して無ければ RANGE
CREATE OR ALTER FUNCTION hikarikit._cal_step(@d date, @direction int, @nc nvarchar(max)) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @c int = hikarikit._ord(@d), @i int = 1, @x date;
    WHILE @i <= 3700
    BEGIN
        SET @c += @direction;
        IF @c < 1 OR @c > 3652059
        BEGIN
            SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0002] 日付が範囲外です');
            RETURN NULL;
        END;
        SET @x = hikarikit._dt(@c);
        IF hikarikit._cal_reason(@x, @nc) IS NULL RETURN @x;
        SET @i += 1;
    END;
    SET @e = hikarikit._raise(N'RANGE: [HK-CAL-0010] 営業日が見つかりません');
    RETURN NULL;
END;
GO

-- 月の n 番目の営業日（k 負なら後ろから）。無ければ INVALID
CREATE OR ALTER FUNCTION hikarikit._cal_nth_bd(@y int, @m int, @k int, @nc nvarchar(max)) RETURNS date
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @first date, @dm int, @i int = 0, @c int = 0, @d date;
    IF @k = 0
    BEGIN
        SET @e = hikarikit._e_at(NULL, N'HK-DATE-0010');
        RETURN NULL;
    END;
    SET @e = hikarikit._need_month(@m);
    SET @e = hikarikit._need_year(@y);
    SET @first = DATEFROMPARTS(@y, @m, 1);
    SET @dm = hikarikit._dim(@y, @m);
    WHILE @i < @dm
    BEGIN
        SET @d = CASE WHEN @k > 0 THEN DATEADD(day, @i, @first) ELSE DATEADD(day, @dm - 1 - @i, @first) END;
        IF hikarikit._cal_reason(@d, @nc) IS NULL
        BEGIN
            SET @c += 1;
            IF @c = ABS(@k) RETURN @d;
        END;
        SET @i += 1;
    END;
    SET @e = hikarikit._e_at(NULL, N'HK-DATE-0012');
    RETURN NULL;
END;
GO

-- 時刻 HH:MM を分にする。誤りは INVALID（code は番号。営業時間の定義は HK-CAL-0007、日時は HK-CAL-0008）
CREATE OR ALTER FUNCTION hikarikit._cal_hm(@t nvarchar(max), @allow24 bit, @code nvarchar(20)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @h int, @mi int;
    IF @t COLLATE Latin1_General_100_BIN2 NOT LIKE N'[0-9][0-9]:[0-9][0-9]'
    BEGIN
        SET @e = hikarikit._e_at(NULL, @code);
        RETURN NULL;
    END;
    SET @h = CAST(SUBSTRING(@t, 1, 2) AS int);
    SET @mi = CAST(SUBSTRING(@t, 4, 2) AS int);
    IF @mi > 59 OR @h > 24 OR (@h = 24 AND (@mi <> 0 OR @allow24 = 0))
    BEGIN
        SET @e = hikarikit._e_at(NULL, @code);
        RETURN NULL;
    END;
    RETURN @h * 60 + @mi;
END;
GO

-- 営業時間の定義 `09:00-12:00,13:00-18:00` → '開始分-終了分,…'。誤りは INVALID
CREATE OR ALTER FUNCTION hikarikit._cal_hours(@p_text nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @n int, @i int = 1, @part nvarchar(100), @a int, @b int, @last_end int = -1, @out nvarchar(max) = N'';
    IF DATALENGTH(@p_text) = 0
    BEGIN
        SET @e = hikarikit._e_at(NULL, N'HK-CAL-0007');
        RETURN NULL;
    END;
    SET @n = hikarikit._nitems(@p_text, N',');
    WHILE @i <= @n
    BEGIN
        SET @part = hikarikit._split_part(@p_text, N',', @i);
        SET @i += 1;
        IF DATALENGTH(@part) / 2 <> 11 OR SUBSTRING(@part COLLATE Latin1_General_100_BIN2, 6, 1) COLLATE Latin1_General_100_BIN2 <> N'-'
        BEGIN
            SET @e = hikarikit._e_at(NULL, N'HK-CAL-0007');
            RETURN NULL;
        END;
        SET @a = hikarikit._cal_hm(SUBSTRING(@part, 1, 5), 0, N'HK-CAL-0007');
        SET @b = hikarikit._cal_hm(SUBSTRING(@part, 7, 5), 1, N'HK-CAL-0007');
        IF @a >= @b OR (@last_end >= 0 AND @a < @last_end)
        BEGIN
            SET @e = hikarikit._e_at(NULL, N'HK-CAL-0007');
            RETURN NULL;
        END;
        SET @last_end = @b;
        SET @out += CASE WHEN DATALENGTH(@out) = 0 THEN N'' ELSE N',' END + CAST(@a AS nvarchar(10)) + N'-' + CAST(@b AS nvarchar(10));
    END;
    RETURN @out;
END;
GO

-- 日時 `YYYY-MM-DD HH:MM` を読む。戻りは 通日 * 10000 + 0 時からの分（形の誤りは INVALID）
CREATE OR ALTER FUNCTION hikarikit._cal_dt(@s nvarchar(max)) RETURNS bigint
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @iso nvarchar(8), @d date;
    IF DATALENGTH(@s) / 2 <> 16 OR SUBSTRING(@s COLLATE Latin1_General_100_BIN2, 11, 1) COLLATE Latin1_General_100_BIN2 <> N' '
    BEGIN
        SET @e = hikarikit._e_at(NULL, N'HK-CAL-0008');
        RETURN NULL;
    END;
    SET @iso = hikarikit._cal_iso(SUBSTRING(@s, 1, 10));
    IF @iso IS NULL
    BEGIN
        -- 形の誤りと、存在しない日付で番号が分かれる（手本の parse_iso と同じ）
        IF SUBSTRING(@s, 1, 10) COLLATE Latin1_General_100_BIN2 NOT LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
            SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0001] 日付が不正です');
        ELSE
            SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 日付が不正です');
        RETURN NULL;
    END;
    SET @d = DATEFROMPARTS(CAST(SUBSTRING(@iso, 1, 4) AS int), CAST(SUBSTRING(@iso, 5, 2) AS int), CAST(SUBSTRING(@iso, 7, 2) AS int));
    RETURN CAST(hikarikit._ord(@d) AS bigint) * 10000 + hikarikit._cal_hm(SUBSTRING(@s, 12, 5), 0, N'HK-CAL-0008');
END;
GO

-- ---- 公開 ---------------------------------------------------------------

-- 定義を検査して決まった形に並べ直す。誤りは INVALID@場所
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_normalize(@calendar nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._cal_normalize(@calendar);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calendar_is_business_day(@d date, @calendar nvarchar(max)) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar);
    RETURN CASE WHEN hikarikit._cal_reason(@d, @nc) IS NULL THEN 1 ELSE 0 END;
END;
GO

-- 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら NULL
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_closed_reason(@d date, @calendar nvarchar(max)) RETURNS nvarchar(100)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar);
    RETURN hikarikit._cal_reason(@d, @nc);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calendar_next_business_day(@d date, @calendar nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar);
    RETURN hikarikit._cal_step(@d, 1, @nc);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calendar_prev_business_day(@d date, @calendar nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar);
    RETURN hikarikit._cal_step(@d, -1, @nc);
END;
GO

-- n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_add_business_days(@d date, @n int, @calendar nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar), @c date = @d, @i bigint = 1, @cnt bigint = ABS(CAST(@n AS bigint));
    WHILE @i <= @cnt
    BEGIN
        SET @c = hikarikit._cal_step(@c, CASE WHEN @n >= 0 THEN 1 ELSE -1 END, @nc);
        SET @i += 1;
    END;
    RETURN @c;
END;
GO

-- 寄せ方 mode: 0 寄せない・1 翌営業日・2 前営業日・3 翌（月をまたぐなら前）・4 前（月をまたぐなら翌）
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_adjust(@d date, @mode int, @calendar nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @nc nvarchar(max), @f date;
    IF @mode NOT IN (0, 1, 2, 3, 4)
    BEGIN
        SET @e = hikarikit._e_at(NULL, N'HK-COM-0001');
        RETURN NULL;
    END;
    SET @nc = hikarikit._cal_normalize(@calendar);
    IF @mode = 0 OR hikarikit._cal_reason(@d, @nc) IS NULL RETURN @d;
    IF @mode = 1 RETURN hikarikit._cal_step(@d, 1, @nc);
    IF @mode = 2 RETURN hikarikit._cal_step(@d, -1, @nc);
    IF @mode = 3
    BEGIN
        SET @f = hikarikit._cal_step(@d, 1, @nc);
        IF YEAR(@f) = YEAR(@d) AND MONTH(@f) = MONTH(@d) RETURN @f;
        RETURN hikarikit._cal_step(@d, -1, @nc);
    END;
    SET @f = hikarikit._cal_step(@d, -1, @nc);
    IF YEAR(@f) = YEAR(@d) AND MONTH(@f) = MONTH(@d) RETURN @f;
    RETURN hikarikit._cal_step(@d, 1, @nc);
END;
GO

-- 両端を含む営業日数。from が後なら負
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_count_business_days(@from_date date, @to_date date, @calendar nvarchar(max)) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar), @a date = @from_date, @b date = @to_date, @sign int = 1, @c date, @k int = 0;
    IF @a > @b
    BEGIN
        SET @a = @to_date; SET @b = @from_date; SET @sign = -1;
    END;
    SET @c = @a;
    WHILE 1 = 1
    BEGIN
        IF hikarikit._cal_reason(@c, @nc) IS NULL SET @k += 1;
        IF @c >= @b BREAK;
        SET @c = DATEADD(day, 1, @c);
    END;
    RETURN @k * @sign;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calendar_list_business_days(@from_date date, @to_date date, @calendar nvarchar(max))
RETURNS @out TABLE (ord int, value date)
AS
BEGIN
    DECLARE @e int, @nc nvarchar(max), @c date, @k int = 0;
    IF @from_date IS NULL OR @to_date IS NULL OR @calendar IS NULL RETURN;
    SET @nc = hikarikit._cal_normalize(@calendar);
    IF @from_date > @to_date RETURN;
    SET @c = @from_date;
    WHILE 1 = 1
    BEGIN
        IF hikarikit._cal_reason(@c, @nc) IS NULL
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

-- 休みの日と理由の表
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_list_closed_days(@from_date date, @to_date date, @calendar nvarchar(max))
RETURNS @out TABLE (ord int, day date, reason nvarchar(100))
AS
BEGIN
    DECLARE @e int, @nc nvarchar(max), @c date, @k int = 0, @r nvarchar(100);
    IF @from_date IS NULL OR @to_date IS NULL OR @calendar IS NULL RETURN;
    SET @nc = hikarikit._cal_normalize(@calendar);
    IF @from_date > @to_date RETURN;
    SET @c = @from_date;
    WHILE 1 = 1
    BEGIN
        SET @r = hikarikit._cal_reason(@c, @nc);
        IF @r IS NOT NULL
        BEGIN
            SET @k += 1;
            IF @k > 3700
            BEGIN
                SET @e = hikarikit._raise(N'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます');
                RETURN;
            END;
            INSERT INTO @out (ord, day, reason) VALUES (@k, @c, @r);
        END;
        IF @c >= @to_date BREAK;
        SET @c = DATEADD(day, 1, @c);
    END;
    RETURN;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calendar_business_days_in_month(@year int, @month int, @calendar nvarchar(max)) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @nc nvarchar(max) = hikarikit._cal_normalize(@calendar), @first date, @i int = 0, @k int = 0, @dm int;
    SET @e = hikarikit._need_month(@month);
    SET @e = hikarikit._need_year(@year);
    SET @first = DATEFROMPARTS(@year, @month, 1);
    SET @dm = hikarikit._dim(@year, @month);
    WHILE @i < @dm
    BEGIN
        IF hikarikit._cal_reason(DATEADD(day, @i, @first), @nc) IS NULL SET @k += 1;
        SET @i += 1;
    END;
    RETURN @k;
END;
GO

-- 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_nth_business_day(@year int, @month int, @n int, @calendar nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar);
    RETURN hikarikit._cal_nth_bd(@year, @month, @n, @nc);
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_calendar_last_business_day(@year int, @month int, @calendar nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @nc nvarchar(max) = hikarikit._cal_normalize(@calendar);
    RETURN hikarikit._cal_nth_bd(@year, @month, -1, @nc);
END;
GO

-- 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_add_business_minutes(@datetime_text nvarchar(max), @minutes int, @hours nvarchar(max), @calendar nvarchar(max)) RETURNS nvarchar(20)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @dt bigint = hikarikit._cal_dt(@datetime_text), @nc nvarchar(max), @ph nvarchar(max), @np int, @pi int, @pr nvarchar(40),
            @day date, @t int, @remaining int = @minutes, @s int, @en int, @st int, @mm int;
    IF @minutes < 0
    BEGIN
        SET @e = hikarikit._e_at(NULL, N'HK-CAL-0009');
        RETURN NULL;
    END;
    SET @ph = hikarikit._cal_hours(@hours);
    SET @nc = hikarikit._cal_normalize(@calendar);
    SET @np = hikarikit._nitems(@ph, N',');
    SET @day = hikarikit._dt(@dt / 10000);
    SET @t = CAST(@dt % 10000 AS int);
    IF hikarikit._cal_reason(@day, @nc) IS NOT NULL
    BEGIN
        SET @day = hikarikit._cal_step(@day, 1, @nc);
        SET @t = 0;
    END;
    WHILE 1 = 1
    BEGIN
        SET @pi = 1;
        WHILE @pi <= @np
        BEGIN
            SET @pr = hikarikit._split_part(@ph, N',', @pi);
            SET @pi += 1;
            SET @s = CAST(hikarikit._split_part(@pr, N'-', 1) AS int);
            SET @en = CAST(hikarikit._split_part(@pr, N'-', 2) AS int);
            IF @en <= @t CONTINUE;
            SET @st = CASE WHEN @s > @t THEN @s ELSE @t END;
            IF @remaining <= @en - @st
            BEGIN
                SET @mm = @st + @remaining;
                IF @mm >= 1440
                BEGIN
                    SET @day = hikarikit._dt(CAST(hikarikit._ord(@day) AS bigint) + 1);
                    SET @mm -= 1440;
                END;
                RETURN CONVERT(nvarchar(10), @day, 23) + N' ' + RIGHT(N'0' + CAST(@mm / 60 AS nvarchar(10)), 2) + N':' + RIGHT(N'0' + CAST(@mm % 60 AS nvarchar(10)), 2);
            END;
            SET @remaining -= (@en - @st);
        END;
        SET @day = hikarikit._cal_step(@day, 1, @nc);
        SET @t = 0;
    END;
    RETURN NULL;
END;
GO

-- 2 つの日時の間の営業時間（分）。from が後なら負
CREATE OR ALTER FUNCTION hikarikit.dates_calendar_business_minutes_between(@from_datetime nvarchar(max), @to_datetime nvarchar(max), @hours nvarchar(max), @calendar nvarchar(max)) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @fa bigint = hikarikit._cal_dt(@from_datetime), @fb bigint = hikarikit._cal_dt(@to_datetime), @ph nvarchar(max), @nc nvarchar(max),
            @np int, @pi int, @pr nvarchar(40), @a bigint, @b bigint, @sign int = 1, @n bigint, @lo int, @hi int, @total int = 0, @x int, @y int;
    SET @ph = hikarikit._cal_hours(@hours);
    SET @nc = hikarikit._cal_normalize(@calendar);
    SET @np = hikarikit._nitems(@ph, N',');
    IF @fa > @fb
    BEGIN
        SET @a = @fb; SET @b = @fa; SET @sign = -1;
    END
    ELSE
    BEGIN
        SET @a = @fa; SET @b = @fb;
    END;
    SET @n = @a / 10000;
    WHILE @n <= @b / 10000
    BEGIN
        IF hikarikit._cal_reason(hikarikit._dt(@n), @nc) IS NULL
        BEGIN
            SET @lo = CASE WHEN @n = @a / 10000 THEN CAST(@a % 10000 AS int) ELSE 0 END;
            SET @hi = CASE WHEN @n = @b / 10000 THEN CAST(@b % 10000 AS int) ELSE 1440 END;
            SET @pi = 1;
            WHILE @pi <= @np
            BEGIN
                SET @pr = hikarikit._split_part(@ph, N',', @pi);
                SET @pi += 1;
                SET @x = CAST(hikarikit._split_part(@pr, N'-', 2) AS int);
                IF @hi < @x SET @x = @hi;
                SET @y = CAST(hikarikit._split_part(@pr, N'-', 1) AS int);
                IF @lo > @y SET @y = @lo;
                IF @x - @y > 0 SET @total += @x - @y;
            END;
        END;
        SET @n += 1;
    END;
    RETURN @total * @sign;
END;
GO

-- ---- 祝日の一覧 -----------------------------------------------------------------

CREATE OR ALTER FUNCTION hikarikit.dates_holidays_list_year(@year int)
RETURNS @out TABLE (ord int, day date, name nvarchar(100))
AS
BEGIN
    DECLARE @e int;
    IF @year IS NULL RETURN;
    IF @year < 1955 OR @year > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです');
        RETURN;
    END;
    INSERT INTO @out (ord, day, name)
    SELECT CAST(ROW_NUMBER() OVER (ORDER BY h.hday) AS int), h.hday, h.hname
      FROM hikarikit.calendar_holiday h
     WHERE h.hday BETWEEN DATEFROMPARTS(@year, 1, 1) AND DATEFROMPARTS(@year, 12, 31);
    RETURN;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.dates_holidays_list_range(@from_date date, @to_date date)
RETURNS @out TABLE (ord int, day date, name nvarchar(100))
AS
BEGIN
    DECLARE @e int;
    IF @from_date IS NULL OR @to_date IS NULL RETURN;
    IF YEAR(@from_date) < 1955 OR YEAR(@from_date) > 2099 OR YEAR(@to_date) < 1955 OR YEAR(@to_date) > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです');
        RETURN;
    END;
    IF (SELECT COUNT(*) FROM hikarikit.calendar_holiday h WHERE h.hday BETWEEN @from_date AND @to_date) > 3700
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます');
        RETURN;
    END;
    INSERT INTO @out (ord, day, name)
    SELECT CAST(ROW_NUMBER() OVER (ORDER BY h.hday) AS int), h.hday, h.hname
      FROM hikarikit.calendar_holiday h WHERE h.hday BETWEEN @from_date AND @to_date;
    RETURN;
END;
GO

-- その日より後の最初の祝日（1 行）。2099 年を超えるなら RANGE
CREATE OR ALTER FUNCTION hikarikit.dates_holidays_next_holiday(@d date)
RETURNS @out TABLE (ord int, day date, name nvarchar(100))
AS
BEGIN
    DECLARE @e int, @dd date, @nn nvarchar(100);
    IF @d IS NULL RETURN;
    IF YEAR(@d) < 1955 OR YEAR(@d) > 2099
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです');
        RETURN;
    END;
    SELECT TOP (1) @dd = h.hday, @nn = h.hname FROM hikarikit.calendar_holiday h WHERE h.hday > @d ORDER BY h.hday;
    IF @dd IS NULL
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0001] 次の祝日がありません');
        RETURN;
    END;
    INSERT INTO @out (ord, day, name) VALUES (1, @dd, @nn);
    RETURN;
END;
GO
