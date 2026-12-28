-- JP Hikari Kit SQL 版（SQL Server 2019 以上）: スキーマと共通の部品
-- このファイルは手で編集してよい（90_data.sql だけが tools/sql/gen_sqlserver.py の生成物）。
-- sqlcmd で流すときは  -f 65001  を付ける（このファイルは UTF-8）。
--
-- エラーの決まり:
--   T-SQL のスカラー関数は RAISERROR・THROW を使えない。そこで「意図的な型変換エラー」で止める。
--   エラーのとき関数は  CAST(N'RANGE: …' AS int)  を実行し、SQL Server のエラー 245（Conversion failed when converting the nvarchar value '…' to data type int）で終わる。
--   メッセージの引用部分の頭で種類が分かる:
--     'RANGE: '     対応範囲の外
--     'INVALID: '   存在しない日付・不正な引数・使えない文字
--     'INVALID@3: ' 同じ INVALID で、使えない文字の位置（0 始まり・コードポイント単位）つき（text の全銀変換）
--     'INVALID@yearly:2: ' カレンダーの定義の誤り。場所（名前:何番目）つき（error_kind は ': ' までを返す）
--     'PARSE: '     文字列を読み取れない
--   種類のあとに、理由ごとの番号が付く: 'INVALID: [HK-TAX-0001] 文面'（'INVALID@3: [HK-TEXT-0001] 文面'）。番号の一覧は docs/error-codes.md。
--   TRY…CATCH の CATCH の中で  hikarikit.error_kind(ERROR_MESSAGE())  を呼ぶと 'RANGE' 'INVALID' 'INVALID@3' 'PARSE' が返り、
--   hikarikit.error_code(ERROR_MESSAGE())  を呼ぶと 'HK-TAX-0001' のような番号が返る（どちらも JP Hikari Kit 以外のエラーなら NULL）。
--   関数は WITH INLINE = OFF（スカラー関数のインライン化なし）にしている。インライン化されると、エラーを起こすだけの代入が消えることがあるため。

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF SCHEMA_ID(N'hikarikit') IS NULL EXEC (N'CREATE SCHEMA hikarikit');
GO

-- 内部: 意図的に変換エラーを起こす（メッセージの頭が種類）。呼ばれたら必ずエラーになる
CREATE OR ALTER FUNCTION hikarikit._raise(@msg nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    RETURN CAST(@msg AS int);
END;
GO

-- CATCH の中でエラーの種類を取り出す: 'RANGE' / 'INVALID' / 'INVALID@位置' / 'PARSE'。JP Hikari Kit のエラーでなければ NULL
CREATE OR ALTER FUNCTION hikarikit.error_kind(@message nvarchar(max)) RETURNS nvarchar(40)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @p int, @t nvarchar(400), @q int;
    IF @message IS NULL RETURN NULL;
    SET @p = CHARINDEX(N'value ''', @message COLLATE Latin1_General_100_BIN2);
    IF @p = 0 RETURN NULL;
    SET @t = SUBSTRING(@message, @p + 7, 400);
    IF @t COLLATE Latin1_General_100_BIN2 LIKE N'RANGE: %' RETURN N'RANGE';
    IF @t COLLATE Latin1_General_100_BIN2 LIKE N'PARSE: %' RETURN N'PARSE';
    IF @t COLLATE Latin1_General_100_BIN2 LIKE N'INVALID: %' RETURN N'INVALID';
    IF @t COLLATE Latin1_General_100_BIN2 LIKE N'INVALID@%'
    BEGIN
        SET @q = CHARINDEX(N': ', @t COLLATE Latin1_General_100_BIN2);
        IF @q > 0 RETURN SUBSTRING(@t, 1, @q - 1);
    END;
    RETURN NULL;
END;
GO

-- CATCH の中でエラーの番号を取り出す: 'HK-TAX-0001' など。JP Hikari Kit のエラーでなければ NULL。
-- 値の頭が 'RANGE: [HK-TAX-0001] …' の形（種類のすぐあとの [ ] の中）。変換エラーの文面は長い値（約 2,000 文字）を途中で切るが、番号は頭にあるので残る
-- （場所つきの INVALID@場所: の場所が約 2,000 文字を超えるときだけ、番号まで切れて NULL になる）。
-- error_kind の戻り値は nvarchar(40) で場所の長い INVALID@場所 が切れるので、ここでは error_kind の長さを使わない
CREATE OR ALTER FUNCTION hikarikit.error_code(@message nvarchar(max)) RETURNS nvarchar(40)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @k nvarchar(40) = hikarikit.error_kind(@message), @p int, @t nvarchar(max), @q int, @r int, @c nvarchar(40);
    IF @k IS NULL RETURN NULL;
    SET @p = CHARINDEX(N'value ''', @message COLLATE Latin1_General_100_BIN2);
    SET @t = SUBSTRING(@message, @p + 7, LEN(@message + N'x') - 1);
    SET @q = CHARINDEX(N': [HK-', @t COLLATE Latin1_General_100_BIN2);
    IF @q = 0 RETURN NULL;
    IF @k COLLATE Latin1_General_100_BIN2 NOT LIKE N'INVALID@%' AND @q <> LEN(@k) + 1 RETURN NULL;
    SET @r = CHARINDEX(N']', @t COLLATE Latin1_General_100_BIN2, @q + 3);
    IF @r = 0 RETURN NULL;
    SET @c = SUBSTRING(@t, @q + 3, @r - (@q + 3));
    IF @c COLLATE Latin1_General_100_BIN2 LIKE N'HK-[A-Z]%-[0-9][0-9][0-9][0-9]' RETURN @c;
    RETURN NULL;
END;
GO

-- 内部: サロゲートペア（BMP の外の文字）を U+FFFF 1 文字に置き換える。
-- これで UTF-16 の位置がそのままコードポイントの位置になる（全銀・CP932 の位置の数え方用）。U+FFFF は全銀にも CP932 にも無い字
CREATE OR ALTER FUNCTION hikarikit._cp_flatten(@s nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @i int = 1, @n int = DATALENGTH(@s) / 2, @u int, @v int;
    IF NOT EXISTS (SELECT 1 WHERE @s COLLATE Latin1_General_100_BIN2 LIKE N'%[' + NCHAR(55296) + N'-' + NCHAR(56319) + N']%')
        RETURN @s;
    WHILE @i <= @n
    BEGIN
        SET @u = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF @u BETWEEN 55296 AND 56319 AND @i <= @n
        BEGIN
            SET @v = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1));
            IF @v BETWEEN 56320 AND 57343
            BEGIN
                SET @i += 1;
                SET @out += NCHAR(65535);
                CONTINUE;
            END;
        END;
        SET @out += NCHAR(@u);
    END;
    RETURN @out;
END;
GO

-- 内部: n ÷ d の切り捨て（n ≥ 0・d > 0）。decimal の割り算は小数 6 桁に丸められるので、余りを見て 1 つ補正する
CREATE OR ALTER FUNCTION hikarikit._floordiv(@n decimal(38, 0), @d decimal(38, 0)) RETURNS decimal(38, 0)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @q decimal(38, 0), @r decimal(38, 0);
    SET @q = CAST(FLOOR(@n / @d) AS decimal(38, 0));
    SET @r = @n - @q * @d;
    IF @r < 0 SET @q = @q - 1;
    ELSE IF @r >= @d SET @q = @q + 1;
    RETURN @q;
END;
GO
