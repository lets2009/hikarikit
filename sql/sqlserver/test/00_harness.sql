-- tools/sql/gen_sqlserver.py で生成。手で編集しない。
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
IF SCHEMA_ID(N'uf_test') IS NOT NULL
BEGIN
    DROP PROCEDURE IF EXISTS uf_test.run_pending;
    DROP PROCEDURE IF EXISTS uf_test.chk_holidays;
    DROP TABLE IF EXISTS uf_test.holiday_expect;
    DROP TABLE IF EXISTS uf_test.res;
    DROP TABLE IF EXISTS uf_test.cases;
    DROP SCHEMA uf_test;
END;
GO
CREATE SCHEMA uf_test;
GO
CREATE TABLE uf_test.cases (
    id       int IDENTITY(1, 1) PRIMARY KEY,
    suite    nvarchar(60) NOT NULL,
    expected nvarchar(max) NOT NULL,
    expr     nvarchar(max) NOT NULL,
    mode     nvarchar(100) NULL,
    secrets  nvarchar(max) NULL,   -- エラーの文に出てはいけない値（渡した金額・日付・文字列）の JSON の配列
    done     bit NOT NULL DEFAULT 0
);
CREATE TABLE uf_test.res (
    id       int IDENTITY(1, 1) PRIMARY KEY,
    suite    nvarchar(60) NOT NULL,
    n        bigint NOT NULL DEFAULT 1,
    ok       bit NOT NULL,
    expr     nvarchar(max) NULL,
    expected nvarchar(max) NULL,
    got      nvarchar(max) NULL,
    mode     nvarchar(100) NULL
);
GO
-- 溜まっているケースを 1 件ずつ実行する。expr は nvarchar に直せる式。UF のエラー（変換エラー 245）は '!RANGE' '!INVALID' '!PARSE'（位置つきは '!INVALID@3'）にする。
-- mode が '番号まで' の件は、メッセージの頭の番号（hikarikit.error_code）を '!INVALID@3[HK-TEXT-0001]' のように足して比べる（種類＋番号）。
-- それ以外の mode（種類だけで比べる理由の名前）と NULL（エラーを期待しない件）は、番号を付けずに比べる。
-- secrets のどれかがエラーの文にそのまま入っていれば、不合格にする。
CREATE PROCEDURE uf_test.run_pending
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id int, @suite nvarchar(60), @exp nvarchar(max), @expr nvarchar(max), @got nvarchar(max), @sql nvarchar(max), @msg nvarchar(max), @kind nvarchar(40), @ok bit, @mode nvarchar(100), @code nvarchar(40), @sec nvarchar(max), @body nvarchar(max);
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT id, suite, expected, expr, mode, secrets FROM uf_test.cases WHERE done = 0 ORDER BY id;
    OPEN c;
    FETCH NEXT FROM c INTO @id, @suite, @exp, @expr, @mode, @sec;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @got = NULL;
        BEGIN TRY
            SET @sql = N'SELECT @r = ' + @expr;
            EXEC sp_executesql @sql, N'@r nvarchar(max) OUTPUT', @r = @got OUTPUT;
        END TRY
        BEGIN CATCH
            SET @msg = ERROR_MESSAGE();
            SET @kind = hikarikit.error_kind(@msg);
            SET @code = CASE WHEN @mode = N'番号まで' AND @kind IS NOT NULL THEN COALESCE(hikarikit.error_code(@msg), N'番号なし') END;
            SET @got = CASE WHEN @kind IS NOT NULL THEN N'!' + @kind + CASE WHEN @code IS NOT NULL THEN N'[' + @code + N']' ELSE N'' END
                            WHEN ERROR_NUMBER() IN (241, 242) THEN N'!INVALID'   -- 存在しない日付・0000 年の日付リテラルは、日付型の入口で INVALID と同じ扱い（番号は付かない。mode は種類だけ）
                            ELSE N'!ERROR[' + CAST(ERROR_NUMBER() AS nvarchar(20)) + N'] ' + @msg END;
            -- 種類（と場所）より後ろだけを見る。SQL Server の変換エラーの文（'…' の値を …）の中に UF の文が入っている
            SET @body = SUBSTRING(@msg, CHARINDEX(@kind + N': ', @msg) + LEN(@kind) + 2, 4000);
            IF @kind IS NOT NULL AND EXISTS (SELECT 1 FROM OPENJSON(@sec) WHERE CHARINDEX([value] COLLATE Latin1_General_100_BIN2, @body COLLATE Latin1_General_100_BIN2) > 0)
                SET @got = @got + N' 値が文に出ている: ' + @msg;
        END CATCH;
        -- 比べるのはバイナリ照合・長さも一致（= は末尾の空白を無視するため）
        SET @ok = CASE WHEN @got IS NULL AND @exp IS NULL THEN 1
                       WHEN @got IS NULL OR @exp IS NULL THEN 0
                       WHEN DATALENGTH(@got) = DATALENGTH(@exp) AND @got COLLATE Latin1_General_100_BIN2 = @exp COLLATE Latin1_General_100_BIN2 THEN 1
                       ELSE 0 END;
        INSERT INTO uf_test.res (suite, ok, expr, expected, got, mode) VALUES (@suite, @ok, @expr, @exp, @got, @mode);
        UPDATE uf_test.cases SET done = 1 WHERE id = @id;
        FETCH NEXT FROM c INTO @id, @suite, @exp, @expr, @mode, @sec;
    END;
    CLOSE c;
    DEALLOCATE c;
END;
GO
-- 祝日: 1955-01-01 から表の最後の年の末日まで、全日を表と照合する（1 日を 1 件と数える）。
-- あわせて、表より後の年（〜2099 年）は予測として妥当な数（16〜22）かを年ごとに確かめる
CREATE PROCEDURE uf_test.chk_holidays @last_year int
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @from date = '1955-01-01', @to date = DATEFROMPARTS(@last_year, 12, 31), @ok_n bigint;
    CREATE TABLE #r (day date PRIMARY KEY, expected nvarchar(40) NULL, got nvarchar(40) NULL, is_h bit NULL);
    WITH d AS (SELECT @from AS day UNION ALL SELECT DATEADD(day, 1, day) FROM d WHERE day < @to)
    INSERT INTO #r (day, expected, got, is_h)
    SELECT d.day, e.name, hikarikit.dates_holidays_name_of(d.day), hikarikit.dates_holidays_is_holiday(d.day)
      FROM d LEFT JOIN uf_test.holiday_expect e ON e.day = d.day
    OPTION (MAXRECURSION 0);
    SELECT @ok_n = COUNT_BIG(*) FROM #r
     WHERE ((got IS NULL AND expected IS NULL)
            OR (got IS NOT NULL AND expected IS NOT NULL AND DATALENGTH(got) = DATALENGTH(expected)
                AND got COLLATE Latin1_General_100_BIN2 = expected COLLATE Latin1_General_100_BIN2))
       AND is_h = CASE WHEN expected IS NOT NULL THEN 1 ELSE 0 END;
    INSERT INTO uf_test.res (suite, n, ok) VALUES (N'holidays', @ok_n, 1);
    INSERT INTO uf_test.res (suite, ok, expr, expected, got)
    SELECT TOP (30) N'holidays', 0, N'dates_holidays_name_of(' + CONVERT(nvarchar(10), day, 23) + N')', COALESCE(expected, N'(祝日でない)'), COALESCE(got, N'(祝日でない)')
      FROM #r
     WHERE NOT (((got IS NULL AND expected IS NULL)
            OR (got IS NOT NULL AND expected IS NOT NULL AND DATALENGTH(got) = DATALENGTH(expected)
                AND got COLLATE Latin1_General_100_BIN2 = expected COLLATE Latin1_General_100_BIN2))
       AND is_h = CASE WHEN expected IS NOT NULL THEN 1 ELSE 0 END)
     ORDER BY day;
    DROP TABLE #r;
    IF @last_year < 2099
    BEGIN
        DECLARE @f2 date = DATEFROMPARTS(CASE WHEN @last_year + 1 > 2028 THEN @last_year + 1 ELSE 2028 END, 1, 1);
        CREATE TABLE #f (day date PRIMARY KEY, h bit);
        WITH d AS (SELECT @f2 AS day UNION ALL SELECT DATEADD(day, 1, day) FROM d WHERE day < '2099-12-31')
        INSERT INTO #f (day, h) SELECT day, hikarikit.dates_holidays_is_holiday(day) FROM d OPTION (MAXRECURSION 0);
        INSERT INTO uf_test.res (suite, ok, expr, expected, got)
        SELECT N'holidays_forecast', CASE WHEN c BETWEEN 16 AND 22 THEN 1 ELSE 0 END, N'year ' + CAST(y AS nvarchar(10)), N'16〜22 日', CAST(c AS nvarchar(10))
          FROM (SELECT YEAR(day) AS y, SUM(CAST(h AS int)) AS c FROM #f GROUP BY YEAR(day)) t;
        DROP TABLE #f;
    END;
END;
GO
