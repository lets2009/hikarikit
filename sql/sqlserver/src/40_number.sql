-- JP Hikari Kit SQL 版（SQL Server）: 番号モジュール（検査用数字・電話番号・郵便番号・公的コード）
-- 手本は Java 版 com.mileagetechno.hikarikit.number。
-- is_valid_* は形式の検査だけ（実在するかは分からない）。桁数違い・数字以外・NULL は 0（false）。
-- *_check_digit は検査用数字を除いた部分から検査用数字（0〜9）を計算し、不正な入力は INVALID。
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部 -----------------------------------------------------------------------

-- 半角数字だけで、len 桁（len<0 なら 1 桁以上）なら 1
CREATE OR ALTER FUNCTION hikarikit._is_digits(@s nvarchar(max), @len int) RETURNS bit
AS
BEGIN
    IF @s IS NULL OR DATALENGTH(@s) = 0 RETURN 0;
    IF @len >= 0 AND DATALENGTH(@s) / 2 <> @len RETURN 0;
    IF @s COLLATE Latin1_General_100_BIN2 LIKE N'%[^0-9]%' RETURN 0;
    RETURN 1;
END;
GO

-- 半角数字でなければ INVALID（0 を返す）
CREATE OR ALTER FUNCTION hikarikit._require_digits(@s nvarchar(max), @len int, @what nvarchar(100)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF hikarikit._is_digits(@s, @len) = 0
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0001] ' + @what + N'は半角数字' + CASE WHEN @len >= 0 THEN CAST(@len AS nvarchar(10)) + N' 桁' ELSE N'' END
                                 + N'で指定してください: ' + COALESCE(@s, N'(null)'));
        RETURN NULL;
    END;
    RETURN 0;
END;
GO

-- 文字列の n 番目（1 始まり）の数字（0〜9）
CREATE OR ALTER FUNCTION hikarikit._digit(@s nvarchar(max), @n int) RETURNS int
AS
BEGIN
    RETURN UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @n, 1)) - 48;
END;
GO

-- ---- 検査用数字 -----------------------------------------------------------------------

-- 個人番号の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_my_number_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @sum int = 0, @q int, @r int, @n int = 1;
    SET @e = hikarikit._require_digits(@body, 11, N'個人番号の先頭 11 桁');
    WHILE @n <= 11
    BEGIN
        SET @q = CASE WHEN @n <= 6 THEN @n + 1 ELSE @n - 5 END;
        SET @sum += hikarikit._digit(@body, 12 - @n) * @q;
        SET @n += 1;
    END;
    SET @r = @sum % 11;
    RETURN CASE WHEN @r <= 1 THEN 0 ELSE 11 - @r END;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.number_check_digits_is_valid_my_number(@input nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    IF hikarikit._is_digits(@input, 12) = 0 RETURN 0;
    RETURN CASE WHEN hikarikit.number_check_digits_my_number_check_digit(LEFT(@input, 11)) = hikarikit._digit(@input, 12) THEN 1 ELSE 0 END;
END;
GO

-- 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。body は基礎番号 12 桁。法人番号では先頭の 1 桁になる
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_corporate_number_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @sum int = 0, @n int = 1;
    SET @e = hikarikit._require_digits(@body, 12, N'法人番号の基礎番号 12 桁');
    WHILE @n <= 12
    BEGIN
        SET @sum += hikarikit._digit(@body, 13 - @n) * CASE WHEN @n % 2 = 1 THEN 1 ELSE 2 END;
        SET @n += 1;
    END;
    RETURN 9 - @sum % 9;
END;
GO

CREATE OR ALTER FUNCTION hikarikit.number_check_digits_is_valid_corporate_number(@input nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    IF hikarikit._is_digits(@input, 13) = 0 RETURN 0;
    RETURN CASE WHEN hikarikit.number_check_digits_corporate_number_check_digit(SUBSTRING(@input, 2, 12)) = hikarikit._digit(@input, 1) THEN 1 ELSE 0 END;
END;
GO

-- 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_is_valid_invoice_number(@input nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    IF @input IS NULL OR DATALENGTH(@input) / 2 <> 14 RETURN 0;
    IF UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, 1, 1)) <> 84 RETURN 0;
    RETURN hikarikit.number_check_digits_is_valid_corporate_number(SUBSTRING(@input, 2, 13));
END;
GO

-- GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。body は検査用数字を除いた 7・11・12・13 桁
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_gtin_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @len int, @sum int = 0, @n int = 1;
    SET @e = hikarikit._require_digits(@body, -1, N'GTIN');
    SET @len = DATALENGTH(@body) / 2;
    IF @len NOT IN (7, 11, 12, 13)
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0002] GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）: ' + CAST(@len AS nvarchar(10)));
        RETURN NULL;
    END;
    WHILE @n <= @len
    BEGIN
        SET @sum += hikarikit._digit(@body, @len - @n + 1) * CASE WHEN @n % 2 = 1 THEN 3 ELSE 1 END;
        SET @n += 1;
    END;
    RETURN (10 - @sum % 10) % 10;
END;
GO

-- GTIN（8・12・13・14 桁）として正しいか
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_is_valid_gtin(@input nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @len int;
    IF hikarikit._is_digits(@input, -1) = 0 RETURN 0;
    SET @len = DATALENGTH(@input) / 2;
    IF @len NOT IN (8, 12, 13, 14) RETURN 0;
    RETURN CASE WHEN hikarikit.number_check_digits_gtin_check_digit(LEFT(@input, @len - 1)) = hikarikit._digit(@input, @len) THEN 1 ELSE 0 END;
END;
GO

-- Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_luhn_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @len int, @sum int = 0, @x int, @n int = 1;
    SET @e = hikarikit._require_digits(@body, -1, N'Luhn');
    SET @len = DATALENGTH(@body) / 2;
    WHILE @n <= @len
    BEGIN
        SET @x = hikarikit._digit(@body, @len - @n + 1);
        IF @n % 2 = 1
        BEGIN
            SET @x = @x * 2;
            IF @x > 9 SET @x -= 9;
        END;
        SET @sum += @x;
        SET @n += 1;
    END;
    RETURN (10 - @sum % 10) % 10;
END;
GO

-- Luhn で正しいか（2 桁以上）
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_is_valid_luhn(@input nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @len int;
    IF hikarikit._is_digits(@input, -1) = 0 RETURN 0;
    SET @len = DATALENGTH(@input) / 2;
    IF @len < 2 RETURN 0;
    RETURN CASE WHEN hikarikit.number_check_digits_luhn_check_digit(LEFT(@input, @len - 1)) = hikarikit._digit(@input, @len) THEN 1 ELSE 0 END;
END;
GO

-- 入力の正規化: 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。NULL は NULL
CREATE OR ALTER FUNCTION hikarikit.number_check_digits_normalize(@input nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @c int, @i int = 1, @n int = DATALENGTH(@input) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        -- 半角空白・全角空白・- ‐ − ー － ―
        IF @c IN (32, 12288, 45, 8208, 8722, 12540, 65293, 8213) CONTINUE;
        IF (@c BETWEEN 65296 AND 65305) OR (@c BETWEEN 65313 AND 65338) OR (@c BETWEEN 65345 AND 65370) SET @c -= 65248;
        SET @out += NCHAR(@c);
    END;
    RETURN @out;
END;
GO

-- ---- 電話番号・郵便番号 ----------------------------------------------------------------------

-- 数字だけにする（+81 は 0 に）。使えない文字があれば NULL（内部）
CREATE OR ALTER FUNCTION hikarikit._phone_digits(@input nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @d nvarchar(max) = N'', @c int, @i int = 1, @n int;
    IF @input IS NULL RETURN NULL;
    SET @n = DATALENGTH(@input) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF @c BETWEEN 65296 AND 65305
            SET @c -= 65248;
        ELSE IF @c = 65291        -- ＋
            SET @c = 43;
        IF (@c BETWEEN 48 AND 57) OR @c = 43
            SET @d += NCHAR(@c);
        ELSE IF @c NOT IN (32, 12288, 45, 8208, 8722, 12540, 65293, 8213, 40, 41, 65288, 65289, 46)
            RETURN NULL;
    END;
    IF LEFT(@d COLLATE Latin1_General_100_BIN2, 3) = N'+81' SET @d = N'0' + SUBSTRING(@d, 4, DATALENGTH(@d) / 2);
    IF CHARINDEX(N'+', @d COLLATE Latin1_General_100_BIN2) > 0 RETURN NULL;
    RETURN @d;
END;
GO

-- 電話番号をハイフン区切りにして返す。整形できなければ NULL（内部）
CREATE OR ALTER FUNCTION hikarikit._phone_format_or_null(@input nvarchar(max)) RETURNS nvarchar(40)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @d nvarchar(max) = hikarikit._phone_digits(@input), @n int, @p nvarchar(4), @len int, @k int;
    IF @d IS NULL OR DATALENGTH(@d) = 0 OR LEFT(@d COLLATE Latin1_General_100_BIN2, 1) <> N'0' RETURN NULL;
    SET @n = DATALENGTH(@d) / 2;
    IF @n = 11 AND LEFT(@d, 4) = N'0800'
        RETURN SUBSTRING(@d, 1, 4) + N'-' + SUBSTRING(@d, 5, 3) + N'-' + SUBSTRING(@d, 8, 10);
    IF @n = 11
    BEGIN
        SET @p = LEFT(@d, 3);
        IF @p IN (N'070', N'080', N'090', N'060', N'050', N'020')
            RETURN @p + N'-' + SUBSTRING(@d, 4, 4) + N'-' + SUBSTRING(@d, 8, 10);
    END;
    IF @n = 10
    BEGIN
        SET @p = LEFT(@d, 4);
        IF @p IN (N'0120', N'0570', N'0990', N'0180')
            RETURN @p + N'-' + SUBSTRING(@d, 5, 3) + N'-' + SUBSTRING(@d, 8, 10);
        IF SUBSTRING(@d, 2, 1) <> N'0'
        BEGIN
            SET @k = 6;
            WHILE @k >= 2
            BEGIN
                SET @len = NULL;
                SELECT @len = area_length FROM hikarikit.phone_area_rule WHERE prefix = LEFT(@d, @k);
                IF @len IS NOT NULL
                    RETURN LEFT(@d, @len) + N'-' + SUBSTRING(@d, @len + 1, 6 - @len) + N'-' + SUBSTRING(@d, 7, 10);
                SET @k -= 1;
            END;
        END;
    END;
    RETURN NULL;
END;
GO

-- 電話番号をハイフン区切りにする。
--   受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
--   固定電話（10 桁）は 市外局番-市内局番-加入者番号（総務省「電気通信番号指定状況」による）、
--   携帯・IP（060/070/080/090/050/020 の 11 桁）は 090-1234-5678、0120・0570・0990・0180 は 0120-123-456、0800 は 0800-123-4567。
--   整形できないものは INVALID
CREATE OR ALTER FUNCTION hikarikit.number_phone_numbers_format_phone(@input nvarchar(max)) RETURNS nvarchar(40)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @r nvarchar(40) = hikarikit._phone_format_or_null(@input);
    IF @r IS NULL
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0004] 整形できない番号です: ' + COALESCE(@input, N'(null)'));
        RETURN NULL;
    END;
    RETURN @r;
END;
GO

-- 電話番号として整形できれば 1
CREATE OR ALTER FUNCTION hikarikit.number_phone_numbers_is_valid_phone(@input nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN hikarikit._phone_format_or_null(@input) IS NOT NULL THEN 1 ELSE 0 END;
END;
GO

-- 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。7 桁でなければ INVALID
CREATE OR ALTER FUNCTION hikarikit.number_phone_numbers_format_postal_code(@input nvarchar(max)) RETURNS nvarchar(20)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @t nvarchar(max);
    IF @input IS NULL
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0005] 整形できない番号です: (null)');
        RETURN NULL;
    END;
    SET @t = TRIM(N' 　' FROM @input);
    IF UNICODE(SUBSTRING(@t COLLATE Latin1_General_100_BIN2, 1, 1)) = 12306 SET @t = SUBSTRING(@t, 2, DATALENGTH(@t) / 2);   -- 〒
    SET @t = hikarikit.number_check_digits_normalize(@t);
    IF hikarikit._is_digits(@t, 7) = 0
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0005] 整形できない番号です: ' + @input);
        RETURN NULL;
    END;
    RETURN LEFT(@t, 3) + N'-' + SUBSTRING(@t, 4, 4);
END;
GO

-- ---- 公的コード ----------------------------------------------------------------------------

-- 都道府県コード（JIS X 0401。'01'〜'47'）から都道府県名。不正なら NULL
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_prefecture_name(@code nvarchar(max)) RETURNS nvarchar(10)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int;
    IF hikarikit._is_digits(@code, 2) = 0 RETURN NULL;
    SET @n = CAST(@code AS int);
    IF @n < 1 OR @n > 47 RETURN NULL;
    RETURN CHOOSE(@n, N'北海道', N'青森県', N'岩手県', N'宮城県', N'秋田県', N'山形県', N'福島県', N'茨城県', N'栃木県', N'群馬県',
                  N'埼玉県', N'千葉県', N'東京都', N'神奈川県', N'新潟県', N'富山県', N'石川県', N'福井県', N'山梨県', N'長野県',
                  N'岐阜県', N'静岡県', N'愛知県', N'三重県', N'滋賀県', N'京都府', N'大阪府', N'兵庫県', N'奈良県', N'和歌山県',
                  N'鳥取県', N'島根県', N'岡山県', N'広島県', N'山口県', N'徳島県', N'香川県', N'愛媛県', N'高知県', N'福岡県',
                  N'佐賀県', N'長崎県', N'熊本県', N'大分県', N'宮崎県', N'鹿児島県', N'沖縄県');
END;
GO

-- 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。body は第 1〜5 桁
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_local_government_code_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @sum int = 0, @i int = 1;
    IF hikarikit._is_digits(@body, 5) = 0
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0003] 地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください: ' + COALESCE(@body, N'(null)'));
        RETURN NULL;
    END;
    WHILE @i <= 5
    BEGIN
        SET @sum += hikarikit._digit(@body, @i) * (7 - @i);   -- 重み 6 5 4 3 2
        SET @i += 1;
    END;
    RETURN (11 - @sum % 11) % 10;
END;
GO

-- 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_is_valid_local_government_code(@code nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    IF hikarikit._is_digits(@code, 6) = 0 RETURN 0;
    IF hikarikit.number_public_codes_prefecture_name(LEFT(@code, 2)) IS NULL RETURN 0;
    RETURN CASE WHEN hikarikit.number_public_codes_local_government_code_check_digit(LEFT(@code, 5)) = hikarikit._digit(@code, 6) THEN 1 ELSE 0 END;
END;
GO

-- 学校コードの検査数字の計算本体。split=1 なら積の桁を足す（文部科学省の資料どおり）
CREATE OR ALTER FUNCTION hikarikit._school_cd(@code nvarchar(max), @split bit) RETURNS int
AS
BEGIN
    DECLARE @digits nvarchar(20) = RIGHT(N'0' + CAST(UNICODE(SUBSTRING(@code COLLATE Latin1_General_100_BIN2, 1, 1)) - 65 + 1 AS nvarchar(10)), 2) + SUBSTRING(@code, 2, 11),
            @sum int = 0, @p int, @i int = 0;
    WHILE @i < DATALENGTH(@digits) / 2
    BEGIN
        SET @p = hikarikit._digit(@digits, @i + 1) * CASE WHEN @i % 2 = 0 THEN 1 ELSE 2 END;
        SET @sum += CASE WHEN @split = 1 THEN @p / 10 + @p % 10 ELSE @p END;
        SET @i += 1;
    END;
    RETURN (10 - @sum % 10) % 10;
END;
GO

-- 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。body は先頭 12 桁（例 'B14821234567'）。
-- 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_school_code_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @body IS NULL OR DATALENGTH(@body) / 2 <> 12 OR UNICODE(SUBSTRING(@body COLLATE Latin1_General_100_BIN2, 1, 1)) NOT BETWEEN 65 AND 72
       OR hikarikit._is_digits(SUBSTRING(@body, 2, 11), 11) = 0
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0003] 学校コードの先頭 12 桁が不正です: ' + COALESCE(@body, N'(null)'));
        RETURN NULL;
    END;
    RETURN hikarikit._school_cd(@body, 1);
END;
GO

-- 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）（内部）
CREATE OR ALTER FUNCTION hikarikit._school_body_ok(@b nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @k int;
    IF @b IS NULL OR DATALENGTH(@b) / 2 <> 12 RETURN 0;
    SET @k = CHARINDEX(LEFT(@b, 2), N'A1A2B1C1C2D1D2E1F1F2G1H1H2' COLLATE Latin1_General_100_BIN2);
    IF @k = 0 OR (@k - 1) % 2 <> 0 RETURN 0;
    IF hikarikit.number_public_codes_prefecture_name(SUBSTRING(@b, 3, 2)) IS NULL RETURN 0;
    IF UNICODE(SUBSTRING(@b COLLATE Latin1_General_100_BIN2, 5, 1)) NOT IN (49, 50, 51) RETURN 0;
    RETURN CASE WHEN hikarikit._is_digits(SUBSTRING(@b, 6, 7), 7) = 1 AND UNICODE(SUBSTRING(@b COLLATE Latin1_General_100_BIN2, 6, 1)) <> 48 THEN 1 ELSE 0 END;
END;
GO

-- 学校コード（13 桁）として正しいか。
-- lenient が 1 なら「積の桁を足さない計算」の検査数字も正しいとする
-- （文部科学省の一覧には、この計算で付けられたとみられる番号が約 200 件ある）
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_is_valid_school_code(@code nvarchar(max), @lenient bit = 0) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @cd int, @c int;
    IF @code IS NULL OR DATALENGTH(@code) / 2 <> 13 RETURN 0;
    IF hikarikit._school_body_ok(LEFT(@code, 12)) = 0 RETURN 0;
    SET @c = UNICODE(SUBSTRING(@code COLLATE Latin1_General_100_BIN2, 13, 1));
    IF @c NOT BETWEEN 48 AND 57 RETURN 0;
    SET @cd = @c - 48;
    IF @cd = hikarikit._school_cd(@code, 1) RETURN 1;
    RETURN CASE WHEN COALESCE(@lenient, 0) = 1 AND @cd = hikarikit._school_cd(@code, 0) THEN 1 ELSE 0 END;
END;
GO

-- 保険者番号の検証番号（末尾から 2・1 を交互に掛け、積の桁を足す）。body は検証番号を除いた 7 桁（国民健康保険は 5 桁）
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_insurer_number_check_digit(@body nvarchar(max)) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @sum int = 0, @p int, @len int, @n int = 1;
    IF hikarikit._is_digits(@body, 7) = 0 AND hikarikit._is_digits(@body, 5) = 0
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NUM-0003] 保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください: ' + COALESCE(@body, N'(null)'));
        RETURN NULL;
    END;
    SET @len = DATALENGTH(@body) / 2;
    WHILE @n <= @len
    BEGIN
        SET @p = hikarikit._digit(@body, @len - @n + 1) * CASE WHEN @n % 2 = 1 THEN 2 ELSE 1 END;
        SET @sum += @p / 10 + @p % 10;
        SET @n += 1;
    END;
    RETURN (10 - @sum % 10) % 10;
END;
GO

-- 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
CREATE OR ALTER FUNCTION hikarikit.number_public_codes_is_valid_insurer_number(@code nvarchar(max)) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @len int;
    IF hikarikit._is_digits(@code, 8) = 0 AND hikarikit._is_digits(@code, 6) = 0 RETURN 0;
    SET @len = DATALENGTH(@code) / 2;
    RETURN CASE WHEN hikarikit.number_public_codes_insurer_number_check_digit(LEFT(@code, @len - 1)) = hikarikit._digit(@code, @len) THEN 1 ELSE 0 END;
END;
GO
