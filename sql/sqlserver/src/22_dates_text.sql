-- JP Hikari Kit SQL 版（SQL Server）: 日付の読み書きモジュール（dates_text）
-- いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。手本は Python 版 hikarikit/dates_text（PostgreSQL 版の移植）。
-- 読み取りの誤り: 読めない形は PARSE、存在しない日・元号の期間外・曜日の食い違いは INVALID、範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）は RANGE。
-- 全角英数・記号（U+FF01〜U+FF5E）だけ半角にする（NFKC は使わない）。数字は半角 0〜9 と漢数字だけ。
-- 文字の比べ方は BIN2 照合順序（全角と半角・大文字小文字を区別する。データベースの既定の照合順序に左右されない）。
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部 ---------------------------------------------------------------

-- 全角の記号・英数（U+FF01〜U+FF5E）を半角にする
CREATE OR ALTER FUNCTION hikarikit._tx_norm(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @i int = 1, @n int = DATALENGTH(@s) / 2, @o int;
    IF NOT EXISTS (SELECT 1 WHERE @s COLLATE Latin1_General_100_BIN2 LIKE N'%[' + NCHAR(65281) + N'-' + NCHAR(65374) + N']%')
        RETURN @s;
    WHILE @i <= @n
    BEGIN
        SET @o = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1));
        IF @o BETWEEN 65281 AND 65374
            SET @out += NCHAR(@o - 65248);
        ELSE
            SET @out += SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1);
        SET @i += 1;
    END;
    RETURN @out;
END;
GO

-- 前後の空白（半角・タブ・改行・全角空白）を取り除く
CREATE OR ALTER FUNCTION hikarikit._tx_strip(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @ws nvarchar(10) = N' ' + NCHAR(9) + NCHAR(13) + NCHAR(10) + NCHAR(12288), @i int = 1, @n int = DATALENGTH(@s) / 2;
    WHILE @i <= @n AND CHARINDEX(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1), @ws COLLATE Latin1_General_100_BIN2) > 0
        SET @i += 1;
    WHILE @n >= @i AND CHARINDEX(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n, 1), @ws COLLATE Latin1_General_100_BIN2) > 0
        SET @n -= 1;
    RETURN SUBSTRING(@s, @i, @n - @i + 1);
END;
GO

-- 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0
CREATE OR ALTER FUNCTION hikarikit._tx_weekday_token(@tok nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @low nvarchar(max) = LOWER(@tok), @i int = 1, @n int = DATALENGTH(@tok) / 2, @p int;
    IF @n = 1
    BEGIN
        SET @p = CHARINDEX(@tok COLLATE Latin1_General_100_BIN2, N'月火水木金土日' COLLATE Latin1_General_100_BIN2);
        IF @p > 0 RETURN @p;
    END;
    IF @n = 3 AND SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, 2, 2) COLLATE Latin1_General_100_BIN2 = N'曜日'
    BEGIN
        SET @p = CHARINDEX(SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, 1, 1), N'月火水木金土日' COLLATE Latin1_General_100_BIN2);
        IF @p > 0 RETURN @p;
    END;
    WHILE @i <= 7
    BEGIN
        IF @low COLLATE Latin1_General_100_BIN2 LIKE CHOOSE(@i, N'mon', N'tue', N'wed', N'thu', N'fri', N'sat', N'sun')
           OR @low COLLATE Latin1_General_100_BIN2 LIKE CHOOSE(@i, N'monday', N'tuesday', N'wednesday', N'thursday', N'friday', N'saturday', N'sunday')
            RETURN @i;
        SET @i += 1;
    END;
    RETURN 0;
END;
GO

-- 語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE
CREATE OR ALTER FUNCTION hikarikit._tx_squeeze(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @ws nvarchar(10) = N' ' + NCHAR(9) + NCHAR(13) + NCHAR(10) + NCHAR(12288),
            @kall nvarchar(20) = N'〇一二三四五六七八九十百千',
            @out nvarchar(max) = N'', @i int = 1, @j int, @n int = DATALENGTH(@s) / 2, @c nvarchar(1), @a nvarchar(1), @b nvarchar(1), @hasb bit;
    WHILE @i <= @n
    BEGIN
        SET @c = SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1);
        IF CHARINDEX(@c COLLATE Latin1_General_100_BIN2, @ws COLLATE Latin1_General_100_BIN2) > 0
        BEGIN
            IF @i > 1 AND @i < @n
            BEGIN
                SET @a = SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i - 1, 1);
                SET @j = @i + 1;
                WHILE @j <= @n AND CHARINDEX(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @j, 1), @ws COLLATE Latin1_General_100_BIN2) > 0
                    SET @j += 1;
                SET @hasb = CASE WHEN @j <= @n THEN 1 ELSE 0 END;
                SET @b = CASE WHEN @j <= @n THEN SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @j, 1) ELSE N'x' END;
                IF @hasb = 1
                   AND (UNICODE(@a) BETWEEN 48 AND 57 OR CHARINDEX(@a COLLATE Latin1_General_100_BIN2, @kall COLLATE Latin1_General_100_BIN2) > 0)
                   AND (UNICODE(@b) BETWEEN 48 AND 57 OR CHARINDEX(@b COLLATE Latin1_General_100_BIN2, @kall COLLATE Latin1_General_100_BIN2) > 0)
                BEGIN
                    SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                    RETURN NULL;
                END;
            END;
        END
        ELSE
            SET @out += @c;
        SET @i += 1;
    END;
    RETURN @out;
END;
GO

-- 漢数字の並びの値。戻りは '値|形'（形は p<文字数> か l<千があるか 0/1>）。読めなければ ''
CREATE OR ALTER FUNCTION hikarikit._tx_kanji_value(@tok nvarchar(max)) RETURNS nvarchar(60)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @kpos nvarchar(10) = N'〇一二三四五六七八九', @nine nvarchar(10) = N'一二三四五六七八九',
            @i int = 1, @v bigint = 0, @pos int = 1, @total bigint = 0, @has_sen int = 0, @n int = DATALENGTH(@tok) / 2, @p int, @u nvarchar(1), @m int;
    WHILE @i <= @n
    BEGIN
        SET @p = CHARINDEX(SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @i, 1), @kpos COLLATE Latin1_General_100_BIN2);
        IF @p = 0
        BEGIN
            SET @v = -1;
            BREAK;
        END;
        SET @v = @v * 10 + @p - 1;
        IF @v > 1000000 SET @v = 1000000;
        SET @i += 1;
    END;
    IF @v >= 0 AND @n > 0 RETURN CAST(@v AS nvarchar(20)) + N'|p' + CAST(@n AS nvarchar(20));
    SET @i = 1;
    WHILE @i <= 3
    BEGIN
        SET @u = CHOOSE(@i, N'千', N'百', N'十');
        SET @m = CHOOSE(@i, 1000, 100, 10);
        IF @pos + 1 <= @n
           AND CHARINDEX(SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @pos, 1), @nine COLLATE Latin1_General_100_BIN2) > 0
           AND SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @pos + 1, 1) COLLATE Latin1_General_100_BIN2 = @u
        BEGIN
            SET @total += (CHARINDEX(SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @pos, 1), @kpos COLLATE Latin1_General_100_BIN2) - 1) * CAST(@m AS bigint);
            SET @pos += 2;
            IF @i = 1 SET @has_sen = 1;
        END
        ELSE IF @pos <= @n AND SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @pos, 1) COLLATE Latin1_General_100_BIN2 = @u
        BEGIN
            SET @total += @m;
            SET @pos += 1;
            IF @i = 1 SET @has_sen = 1;
        END;
        SET @i += 1;
    END;
    IF @pos <= @n AND CHARINDEX(SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @pos, 1), @nine COLLATE Latin1_General_100_BIN2) > 0
    BEGIN
        SET @total += CHARINDEX(SUBSTRING(@tok COLLATE Latin1_General_100_BIN2, @pos, 1), @kpos COLLATE Latin1_General_100_BIN2) - 1;
        SET @pos += 1;
    END;
    IF @pos <> @n + 1 RETURN N'';
    RETURN CAST(@total AS nvarchar(20)) + N'|l' + CAST(@has_sen AS nvarchar(5));
END;
GO

-- 位置 i（1 始まり）から数を読む。戻りは '種類|値|形|次の位置'（種類 a=半角数字 k=漢数字）。数でなければ ''。漢数字の文法違反は PARSE
CREATE OR ALTER FUNCTION hikarikit._tx_read_num(@s nvarchar(max), @i int) RETURNS nvarchar(100)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @kall nvarchar(20) = N'〇一二三四五六七八九十百千', @n int = DATALENGTH(@s) / 2, @c nvarchar(1), @j int, @r nvarchar(60), @ds nvarchar(100);
    IF @i > @n RETURN N'';
    SET @c = SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1);
    IF UNICODE(@c) BETWEEN 48 AND 57
    BEGIN
        SET @j = @i;
        WHILE @j <= @n AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @j, 1)) BETWEEN 48 AND 57
            SET @j += 1;
        SET @ds = SUBSTRING(@s, @i, @j - @i);
        RETURN N'a|' + CASE WHEN @j - @i <= 4 THEN CAST(CAST(@ds AS int) AS nvarchar(10)) ELSE N'0' END
               + N'|' + CAST(@j - @i AS nvarchar(10)) + N'|' + CAST(@j AS nvarchar(10));
    END;
    IF CHARINDEX(@c COLLATE Latin1_General_100_BIN2, @kall COLLATE Latin1_General_100_BIN2) > 0
    BEGIN
        SET @j = @i;
        WHILE @j <= @n AND CHARINDEX(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @j, 1), @kall COLLATE Latin1_General_100_BIN2) > 0
            SET @j += 1;
        SET @r = hikarikit._tx_kanji_value(SUBSTRING(@s, @i, @j - @i));
        IF DATALENGTH(@r) = 0
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
        RETURN N'k|' + @r + N'|' + CAST(@j AS nvarchar(10));
    END;
    RETURN N'';
END;
GO

-- 日付（with_day = 1）か年月（0）を読んで、'YYYY-MM-DD' か 'YYYY-MM' にする
CREATE OR ALTER FUNCTION hikarikit._tx_parse(@p_text nvarchar(max), @with_day int) RETURNS nvarchar(20)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @s nvarchar(max), @wd int = 0, @n int, @i int, @j int, @k int, @era int = 0,
            @yv bigint = 0, @mv bigint = 0, @dv bigint = 0, @ykind nvarchar(5) = N'', @gan bit = 0, @marker bit = 0,
            @sep nvarchar(1) = N'', @t nvarchar(100), @tk nvarchar(5), @tf nvarchar(20),
            @st bigint, @en bigint, @sy int, @wmin bigint = hikarikit._to_ord(1873, 1, 1), @wmax bigint = hikarikit._to_ord(2099, 12, 31),
            @gy bigint, @ord bigint, @first bigint, @last bigint, @p int;
    DECLARE @BIN nvarchar(1) = N'';  -- （照合順序の指定は式ごとに付ける）
    SET @s = hikarikit._tx_strip(hikarikit._tx_norm(@p_text));
    SET @n = DATALENGTH(@s) / 2;
    IF @with_day = 1
    BEGIN
        -- 末尾の曜日を取り除く
        IF @n > 0 AND SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n, 1) COLLATE Latin1_General_100_BIN2 = N')'
           AND CHARINDEX(N'(', @s COLLATE Latin1_General_100_BIN2) > 0
        BEGIN
            SET @p = @n - CHARINDEX(N'(', REVERSE(@s) COLLATE Latin1_General_100_BIN2) + 1;
            SET @k = hikarikit._tx_weekday_token(SUBSTRING(@s, @p + 1, @n - @p - 1));
            IF @k > 0
            BEGIN
                SET @wd = @k;
                SET @s = hikarikit._tx_strip(SUBSTRING(@s, 1, @p - 1));
                SET @n = DATALENGTH(@s) / 2;
            END;
        END;
        IF @wd = 0 AND @n >= 3 AND SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n - 1, 2) COLLATE Latin1_General_100_BIN2 = N'曜日'
           AND CHARINDEX(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n - 2, 1), N'月火水木金土日' COLLATE Latin1_General_100_BIN2) > 0
        BEGIN
            SET @wd = CHARINDEX(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n - 2, 1), N'月火水木金土日' COLLATE Latin1_General_100_BIN2);
            SET @s = hikarikit._tx_strip(SUBSTRING(@s, 1, @n - 3));
            SET @n = DATALENGTH(@s) / 2;
        END;
        IF @n = 0
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
    END;
    SET @s = hikarikit._tx_squeeze(@s);
    SET @n = DATALENGTH(@s) / 2;
    IF @with_day = 0 AND @n > 1 AND SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n, 1) COLLATE Latin1_General_100_BIN2 IN (N'分', N'度')
    BEGIN
        SET @s = SUBSTRING(@s, 1, @n - 1);
        SET @n -= 1;
    END;
    IF @n = 0
    BEGIN
        SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
        RETURN NULL;
    END;

    -- ---- 書き方を読む（_scan）
    IF @with_day = 1 AND @n = 8 AND @s COLLATE Latin1_General_100_BIN2 NOT LIKE N'%[^0-9]%'
    BEGIN
        SET @yv = CAST(SUBSTRING(@s, 1, 4) AS int); SET @mv = CAST(SUBSTRING(@s, 5, 2) AS int); SET @dv = CAST(SUBSTRING(@s, 7, 2) AS int);
    END
    ELSE IF @with_day = 0 AND @n = 6 AND @s COLLATE Latin1_General_100_BIN2 NOT LIKE N'%[^0-9]%'
    BEGIN
        SET @yv = CAST(SUBSTRING(@s, 1, 4) AS int); SET @mv = CAST(SUBSTRING(@s, 5, 2) AS int);
    END
    ELSE
    BEGIN
        SET @k = 0;
        SET @j = 1;
        WHILE @j <= 5
        BEGIN
            IF SUBSTRING(@s COLLATE Latin1_General_100_BIN2, 1, 2) COLLATE Latin1_General_100_BIN2 = CHOOSE(@j, N'明治', N'大正', N'昭和', N'平成', N'令和')
            BEGIN
                SET @era = @j; SET @k = 2; BREAK;
            END;
            SET @j += 1;
        END;
        IF @era = 0
        BEGIN
            SET @j = 1;
            WHILE @j <= 5
            BEGIN
                IF SUBSTRING(@s COLLATE Latin1_General_100_BIN2, 1, 1) COLLATE Latin1_General_100_BIN2 = SUBSTRING(N'明大昭平令', @j, 1)
                BEGIN
                    SET @era = @j; SET @k = 1; BREAK;
                END;
                SET @j += 1;
            END;
        END;
        IF @era = 0 AND @s COLLATE Latin1_General_100_BIN2 LIKE N'[A-Za-z]%'
        BEGIN
            SET @j = 1;
            WHILE @j <= 5
            BEGIN
                IF UPPER(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, 1, 1)) = SUBSTRING(N'MTSHR', @j, 1)
                BEGIN
                    SET @era = @j; SET @k = 1; BREAK;
                END;
                SET @j += 1;
            END;
        END;
        SET @i = @k + 1;
        IF @era > 0
        BEGIN
            IF SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1) COLLATE Latin1_General_100_BIN2 = N'元'
            BEGIN
                SET @gan = 1; SET @yv = 1; SET @ykind = N'g'; SET @i += 1;
            END
            ELSE
            BEGIN
                SET @t = hikarikit._tx_read_num(@s, @i);
                IF DATALENGTH(@t) = 0
                BEGIN
                    SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                    RETURN NULL;
                END;
                SET @tk = hikarikit._split_part(@t, N'|', 1);
                IF @tk = N'a' AND CAST(hikarikit._split_part(@t, N'|', 3) AS int) > 3
                BEGIN
                    SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                    RETURN NULL;
                END;
                SET @ykind = @tk; SET @yv = CAST(hikarikit._split_part(@t, N'|', 2) AS bigint); SET @i = CAST(hikarikit._split_part(@t, N'|', 4) AS int);
            END;
        END
        ELSE
        BEGIN
            SET @t = hikarikit._tx_read_num(@s, @i);
            IF DATALENGTH(@t) = 0
            BEGIN
                SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                RETURN NULL;
            END;
            SET @tk = hikarikit._split_part(@t, N'|', 1);
            SET @tf = hikarikit._split_part(@t, N'|', 3);
            -- 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り
            IF (@tk = N'a' AND CAST(@tf AS int) <> 4) OR (@tk <> N'a' AND NOT (@tf = N'p4' OR @tf = N'l1'))
            BEGIN
                SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                RETURN NULL;
            END;
            SET @ykind = @tk; SET @yv = CAST(hikarikit._split_part(@t, N'|', 2) AS bigint); SET @i = CAST(hikarikit._split_part(@t, N'|', 4) AS int);
        END;
        IF @i > @n
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
        SET @sep = SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1);
        IF @sep COLLATE Latin1_General_100_BIN2 = N'年'
            SET @marker = 1;
        ELSE IF @sep COLLATE Latin1_General_100_BIN2 IN (N'.', N'/', N'-') AND @gan = 0 AND @ykind = N'a'
            SET @marker = 0;
        ELSE
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
        SET @i += 1;
        SET @t = hikarikit._tx_read_num(@s, @i);
        IF DATALENGTH(@t) = 0
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
        SET @tk = hikarikit._split_part(@t, N'|', 1);
        IF (@tk = N'a' AND CAST(hikarikit._split_part(@t, N'|', 3) AS int) > 2) OR (@marker = 0 AND @tk <> N'a')
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
        SET @mv = CAST(hikarikit._split_part(@t, N'|', 2) AS bigint); SET @i = CAST(hikarikit._split_part(@t, N'|', 4) AS int);
        IF @marker = 1
        BEGIN
            IF SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1) COLLATE Latin1_General_100_BIN2 <> N'月'
            BEGIN
                SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                RETURN NULL;
            END;
            SET @i += 1;
            IF @with_day = 1
            BEGIN
                SET @t = hikarikit._tx_read_num(@s, @i);
                IF DATALENGTH(@t) = 0
                BEGIN
                    SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                    RETURN NULL;
                END;
                IF hikarikit._split_part(@t, N'|', 1) = N'a' AND CAST(hikarikit._split_part(@t, N'|', 3) AS int) > 2
                BEGIN
                    SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                    RETURN NULL;
                END;
                SET @dv = CAST(hikarikit._split_part(@t, N'|', 2) AS bigint); SET @i = CAST(hikarikit._split_part(@t, N'|', 4) AS int);
                IF SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1) COLLATE Latin1_General_100_BIN2 <> N'日'
                BEGIN
                    SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                    RETURN NULL;
                END;
                SET @i += 1;
            END;
        END
        ELSE IF @with_day = 1
        BEGIN
            IF SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1) COLLATE Latin1_General_100_BIN2 <> @sep COLLATE Latin1_General_100_BIN2
            BEGIN
                SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                RETURN NULL;
            END;
            SET @t = hikarikit._tx_read_num(@s, @i + 1);
            IF DATALENGTH(@t) = 0 OR hikarikit._split_part(@t, N'|', 1) <> N'a' OR CAST(hikarikit._split_part(@t, N'|', 3) AS int) > 2
            BEGIN
                SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
                RETURN NULL;
            END;
            SET @dv = CAST(hikarikit._split_part(@t, N'|', 2) AS bigint); SET @i = CAST(hikarikit._split_part(@t, N'|', 4) AS int);
        END;
        IF @i <> @n + 1
        BEGIN
            SET @e = hikarikit._raise(N'PARSE: [HK-DTEXT-0001] 読み取れません');
            RETURN NULL;
        END;
    END;

    -- ---- 意味を確かめる
    IF @era > 0
    BEGIN
        SET @sy = CHOOSE(@era, 1868, 1912, 1926, 1989, 2019);
        SET @st = CASE @era WHEN 1 THEN hikarikit._to_ord(1868, 1, 25) WHEN 2 THEN hikarikit._to_ord(1912, 7, 30)
                            WHEN 3 THEN hikarikit._to_ord(1926, 12, 25) WHEN 4 THEN hikarikit._to_ord(1989, 1, 8) ELSE hikarikit._to_ord(2019, 5, 1) END;
        SET @en = CASE @era WHEN 1 THEN hikarikit._to_ord(1912, 7, 29) WHEN 2 THEN hikarikit._to_ord(1926, 12, 24)
                            WHEN 3 THEN hikarikit._to_ord(1989, 1, 7) WHEN 4 THEN hikarikit._to_ord(2019, 4, 30) ELSE NULL END;
    END;
    IF @with_day = 1
    BEGIN
        IF @era = 0
        BEGIN
            IF @mv < 1 OR @mv > 12 OR @dv < 1 OR @dv > hikarikit._dim(@yv, CAST(@mv AS int))
            BEGIN
                SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日付です');
                RETURN NULL;
            END;
            IF @yv < 1 OR @yv > 9999
            BEGIN
                SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0011] 年が範囲外です');
                RETURN NULL;
            END;
            SET @ord = hikarikit._to_ord(@yv, CAST(@mv AS int), CAST(@dv AS int));
        END
        ELSE
        BEGIN
            IF @yv < 1
            BEGIN
                SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0005] 和暦の年が不正です');
                RETURN NULL;
            END;
            SET @gy = @sy + @yv - 1;
            IF @mv < 1 OR @mv > 12 OR @dv < 1 OR @dv > hikarikit._dim(@gy, CAST(@mv AS int))
            BEGIN
                SET @e = hikarikit._raise(N'INVALID: [HK-COM-0002] 存在しない日付です');
                RETURN NULL;
            END;
            SET @ord = hikarikit._to_ord(@gy, CAST(@mv AS int), CAST(@dv AS int));
            IF @ord < @wmin
            BEGIN
                SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 1873 年からです');
                RETURN NULL;
            END;
            IF @ord < @st OR (@en IS NOT NULL AND @ord > @en)
            BEGIN
                SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0004] その元号の期間にない日付です');
                RETURN NULL;
            END;
            IF @ord > @wmax
            BEGIN
                SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 2099 年までです');
                RETURN NULL;
            END;
        END;
        IF @wd > 0 AND (@ord - 1) % 7 + 1 <> @wd
        BEGIN
            SET @e = hikarikit._raise(N'INVALID: [HK-DTEXT-0002] 曜日が合いません');
            RETURN NULL;
        END;
        RETURN CONVERT(nvarchar(10), hikarikit._dt(@ord), 23);
    END;
    -- 年月
    IF @mv < 1 OR @mv > 12
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0003] 月は 1〜12 です');
        RETURN NULL;
    END;
    IF @era = 0
    BEGIN
        IF @yv < 1 OR @yv > 9999
        BEGIN
            SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0011] 年が範囲外です');
            RETURN NULL;
        END;
        RETURN hikarikit._fmt_ym(@yv, CAST(@mv AS int));
    END;
    IF @yv < 1
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0005] 和暦の年が不正です');
        RETURN NULL;
    END;
    SET @gy = @sy + @yv - 1;
    SET @first = hikarikit._to_ord(@gy, CAST(@mv AS int), 1);
    SET @last = hikarikit._to_ord(@gy, CAST(@mv AS int), hikarikit._dim(@gy, CAST(@mv AS int)));
    IF @last < @wmin
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 1873 年からです');
        RETURN NULL;
    END;
    IF @last < @st OR (@en IS NOT NULL AND @first > @en)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-DATE-0004] その元号の期間にない年月です');
        RETURN NULL;
    END;
    IF @first > @wmax
    BEGIN
        SET @e = hikarikit._raise(N'RANGE: [HK-DATE-0003] 和暦は 2099 年までです');
        RETURN NULL;
    END;
    RETURN hikarikit._fmt_ym(@gy, CAST(@mv AS int));
END;
GO

-- 元号の年（元年は「元」）
CREATE OR ALTER FUNCTION hikarikit._tx_era_year(@ey int) RETURNS nvarchar(20)
WITH INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN @ey = 1 THEN N'元' ELSE CAST(@ey AS nvarchar(20)) END;
END;
GO

-- ---- 公開 ---------------------------------------------------------------

-- 西暦・和暦・漢数字・曜日つきの日付を読む
CREATE OR ALTER FUNCTION hikarikit.dates_text_parse_date(@text nvarchar(max)) RETURNS date
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN CAST(hikarikit._tx_parse(@text, 1) AS date);
END;
GO

-- Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く
CREATE OR ALTER FUNCTION hikarikit.dates_text_format_date(@d date, @pattern nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @y int = YEAR(@d), @m int = MONTH(@d), @dd int = DAY(@d), @wd int = hikarikit._wd(@d),
            @out nvarchar(max) = N'', @i int = 1, @len int = DATALENGTH(@pattern) / 2, @j int, @k int, @t nvarchar(10), @tok nvarchar(10),
            @era int, @ey int, @c nvarchar(1);
    WHILE @i <= @len
    BEGIN
        SET @c = SUBSTRING(@pattern COLLATE Latin1_General_100_BIN2, @i, 1);
        IF @c COLLATE Latin1_General_100_BIN2 = N'"'
        BEGIN
            SET @j = CHARINDEX(N'"', @pattern COLLATE Latin1_General_100_BIN2, @i + 1);
            IF @j = 0
            BEGIN
                SET @e = hikarikit._raise(N'INVALID: [HK-DTEXT-0003] 引用符が閉じていません');
                RETURN NULL;
            END;
            SET @out += SUBSTRING(@pattern, @i + 1, @j - @i - 1);
            SET @i = @j + 1;
            CONTINUE;
        END;
        SET @tok = NULL;
        SET @k = 1;
        WHILE @k <= 16
        BEGIN
            SET @t = CHOOSE(@k, N'yyyy', N'dddd', N'aaaa', N'ddd', N'ggg', N'aaa', N'yy', N'mm', N'dd', N'gg', N'ee', N'm', N'd', N'g', N'e', N'E');
            IF SUBSTRING(@pattern COLLATE Latin1_General_100_BIN2, @i, DATALENGTH(@t) / 2) COLLATE Latin1_General_100_BIN2 = @t COLLATE Latin1_General_100_BIN2
            BEGIN
                SET @tok = @t;
                BREAK;
            END;
            SET @k += 1;
        END;
        IF @tok IS NULL
        BEGIN
            SET @out += @c;
            SET @i += 1;
            CONTINUE;
        END;
        SET @i += DATALENGTH(@tok) / 2;
        IF @k = 1 SET @out += RIGHT(N'000' + CAST(@y AS nvarchar(10)), 4);
        ELSE IF @k = 7 SET @out += RIGHT(N'0' + CAST(@y % 100 AS nvarchar(10)), 2);
        ELSE IF @k = 12 SET @out += CAST(@m AS nvarchar(10));
        ELSE IF @k = 8 SET @out += RIGHT(N'0' + CAST(@m AS nvarchar(10)), 2);
        ELSE IF @k = 13 SET @out += CAST(@dd AS nvarchar(10));
        ELSE IF @k = 9 SET @out += RIGHT(N'0' + CAST(@dd AS nvarchar(10)), 2);
        ELSE IF @k = 2 SET @out += CHOOSE(@wd, N'Monday', N'Tuesday', N'Wednesday', N'Thursday', N'Friday', N'Saturday', N'Sunday');
        ELSE IF @k = 4 SET @out += CHOOSE(@wd, N'Mon', N'Tue', N'Wed', N'Thu', N'Fri', N'Sat', N'Sun');
        ELSE IF @k = 3 SET @out += SUBSTRING(N'月火水木金土日', @wd, 1) + N'曜日';
        ELSE IF @k = 6 SET @out += SUBSTRING(N'月火水木金土日', @wd, 1);
        ELSE
        BEGIN
            SET @era = hikarikit._era_idx(@d);
            SET @ey = @y - CHOOSE(@era, 1868, 1912, 1926, 1989, 2019) + 1;
            IF @k = 5 SET @out += CHOOSE(@era, N'明治', N'大正', N'昭和', N'平成', N'令和');
            ELSE IF @k = 10 SET @out += SUBSTRING(N'明大昭平令', @era, 1);
            ELSE IF @k = 14 SET @out += SUBSTRING(N'MTSHR', @era, 1);
            ELSE IF @k = 15 SET @out += CAST(@ey AS nvarchar(10));
            ELSE IF @k = 11 SET @out += RIGHT(N'0' + CAST(@ey AS nvarchar(10)), 2);
            ELSE SET @out += hikarikit._tx_era_year(@ey);
        END;
    END;
    RETURN @out;
END;
GO

-- 期間を文字にする。from が後なら INVALID
CREATE OR ALTER FUNCTION hikarikit.dates_text_format_range(@from_date date, @to_date date, @style int = 0) RETURNS nvarchar(200)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @ay int = YEAR(@from_date), @am int = MONTH(@from_date), @ad int = DAY(@from_date),
            @by int = YEAR(@to_date), @bm int = MONTH(@to_date), @bd int = DAY(@to_date),
            @ea int, @eb int, @eya int, @eyb int, @l nvarchar(100), @r nvarchar(100);
    IF @style NOT IN (0, 1, 2, 3)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] style は 0〜3 です');
        RETURN NULL;
    END;
    IF @from_date > @to_date
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-CALC-0007] 開始日が終了日より後です');
        RETURN NULL;
    END;
    IF @style IN (0, 1)
    BEGIN
        SET @l = CAST(@ay AS nvarchar(10)) + N'年' + CAST(@am AS nvarchar(10)) + N'月' + CAST(@ad AS nvarchar(10)) + N'日';
        IF @style = 1 AND @from_date = @to_date RETURN @l;
        IF @style = 0 OR @ay <> @by
            SET @r = CAST(@by AS nvarchar(10)) + N'年' + CAST(@bm AS nvarchar(10)) + N'月' + CAST(@bd AS nvarchar(10)) + N'日';
        ELSE IF @am <> @bm
            SET @r = CAST(@bm AS nvarchar(10)) + N'月' + CAST(@bd AS nvarchar(10)) + N'日';
        ELSE
            SET @r = CAST(@bd AS nvarchar(10)) + N'日';
        RETURN @l + N'〜' + @r;
    END;
    SET @ea = hikarikit._era_idx(@from_date);
    SET @eb = hikarikit._era_idx(@to_date);
    SET @eya = @ay - CHOOSE(@ea, 1868, 1912, 1926, 1989, 2019) + 1;
    SET @eyb = @by - CHOOSE(@eb, 1868, 1912, 1926, 1989, 2019) + 1;
    SET @l = CHOOSE(@ea, N'明治', N'大正', N'昭和', N'平成', N'令和') + hikarikit._tx_era_year(@eya) + N'年'
             + CAST(@am AS nvarchar(10)) + N'月' + CAST(@ad AS nvarchar(10)) + N'日';
    IF @style = 3 AND @from_date = @to_date RETURN @l;
    IF @style = 2 OR @ea <> @eb OR @eya <> @eyb
        SET @r = CHOOSE(@eb, N'明治', N'大正', N'昭和', N'平成', N'令和') + hikarikit._tx_era_year(@eyb) + N'年'
                 + CAST(@bm AS nvarchar(10)) + N'月' + CAST(@bd AS nvarchar(10)) + N'日';
    ELSE IF @am <> @bm
        SET @r = CAST(@bm AS nvarchar(10)) + N'月' + CAST(@bd AS nvarchar(10)) + N'日';
    ELSE
        SET @r = CAST(@bd AS nvarchar(10)) + N'日';
    RETURN @l + N'〜' + @r;
END;
GO

-- 年月を読んで YYYY-MM にする
CREATE OR ALTER FUNCTION hikarikit.dates_text_parse_year_month(@text nvarchar(max)) RETURNS nvarchar(20)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._tx_parse(@text, 0);
END;
GO

-- YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）
CREATE OR ALTER FUNCTION hikarikit.dates_text_format_year_month(@ym nvarchar(max), @style int = 0) RETURNS nvarchar(40)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @p int = hikarikit._parse_ym(@ym), @y int, @m int, @last date, @era int, @ey int;
    SET @y = @p / 100;
    SET @m = @p % 100;
    IF @style = 0 RETURN CAST(@y AS nvarchar(10)) + N'年' + CAST(@m AS nvarchar(10)) + N'月';
    IF @style NOT IN (1, 2, 3)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] style は 0〜3 です');
        RETURN NULL;
    END;
    SET @last = DATEFROMPARTS(@y, @m, hikarikit._dim(@y, @m));
    SET @era = hikarikit._era_idx(@last);
    SET @ey = @y - CHOOSE(@era, 1868, 1912, 1926, 1989, 2019) + 1;
    IF @style = 1 RETURN CHOOSE(@era, N'明治', N'大正', N'昭和', N'平成', N'令和') + hikarikit._tx_era_year(@ey) + N'年' + CAST(@m AS nvarchar(10)) + N'月';
    IF @style = 2 RETURN SUBSTRING(N'MTSHR', @era, 1) + CAST(@ey AS nvarchar(10)) + N'.' + CAST(@m AS nvarchar(10));
    RETURN SUBSTRING(N'MTSHR', @era, 1) + RIGHT(N'0' + CAST(@ey AS nvarchar(10)), 2) + N'.' + RIGHT(N'0' + CAST(@m AS nvarchar(10)), 2);
END;
GO
