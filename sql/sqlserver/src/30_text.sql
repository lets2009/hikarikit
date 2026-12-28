-- JP Hikari Kit SQL 版（SQL Server）: 文字モジュール（全角・半角・かな、全銀カナ、CP932）
-- 手本は Java 版 com.mileagetechno.hikarikit.text。文字の位置はコードポイント単位（0 始まり）。
-- 文字列は nvarchar（UTF-16）。BMP の外の文字（サロゲートペア）は 1 文字と数える。比較はバイナリ照合（Latin1_General_100_BIN2）を使い、
-- データベースの照合順序（大文字小文字・全角半角の区別、_SC の有無）に左右されない。
--
-- 変換の対象 flags: 1=英数字 2=記号 4=空白 8=カナ（15=全部）
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部（半角カナの表） -------------------------------------------------------

-- U+FF61〜U+FF9D の半角カナに対応する全角の文字（61 文字）
CREATE OR ALTER FUNCTION hikarikit._full_of_half() RETURNS nvarchar(100)
AS
BEGIN
    RETURN N'。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
END;
GO

-- 全角の文字（コードポイント）に対応する半角カナ（濁点つきは 2 文字）。無ければ NULL
CREATE OR ALTER FUNCTION hikarikit._half_kana(@c int) RETURNS nvarchar(4)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @i int, @k int, @base int, @dk nvarchar(1) = NCHAR(65438), @hd nvarchar(1) = NCHAR(65439);
    IF @c IS NULL OR @c < 0 OR @c > 65535 RETURN NULL;
    SET @i = CHARINDEX(NCHAR(@c), hikarikit._full_of_half() COLLATE Latin1_General_100_BIN2);
    IF @i > 0 RETURN NCHAR(65376 + @i);
    IF @c = 12532 RETURN NCHAR(65395) + @dk;   -- ヴ → ｳﾞ
    IF @c = 12535 RETURN NCHAR(65436) + @dk;   -- ヷ → ﾜﾞ
    IF @c = 12538 RETURN NCHAR(65382) + @dk;   -- ヺ → ｦﾞ
    IF @c = 12443 RETURN @dk;                  -- ゛
    IF @c = 12441 RETURN @dk;                  -- 結合用の濁点
    IF @c = 12444 RETURN @hd;                  -- ゜
    IF @c = 12442 RETURN @hd;                  -- 結合用の半濁点
    -- ガ〜ド
    IF @c >= 12460 AND @c <= 12489
    BEGIN
        IF (CASE WHEN @c <= 12482 THEN CASE WHEN (@c - 12459) % 2 = 1 THEN 1 ELSE 0 END
                 ELSE CASE WHEN @c IN (12485, 12487, 12489) THEN 1 ELSE 0 END END) = 1
            RETURN hikarikit._half_kana(@c - 1) + @dk;
    END;
    -- バ〜ボ・パ〜ポ
    IF @c >= 12495 AND @c <= 12509   -- 0x30CF〜0x30DD
    BEGIN
        SET @k = (@c - 12495) % 3;
        SET @base = @c - @k;
        IF @k = 1 RETURN hikarikit._half_kana(@base) + @dk;
        IF @k = 2 RETURN hikarikit._half_kana(@base) + @hd;
    END;
    RETURN NULL;
END;
GO

-- 半角カナ（コードポイント）＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0
CREATE OR ALTER FUNCTION hikarikit._combine_kana(@half int, @mark int) RETURNS int
AS
BEGIN
    DECLARE @i int = @half - 65377, @f int;   -- 0xFF61
    IF @i < 0 OR @i >= 61 RETURN 0;
    SET @f = UNICODE(SUBSTRING(hikarikit._full_of_half() COLLATE Latin1_General_100_BIN2, @i + 1, 1));
    IF @mark = 65438          -- ﾞ
    BEGIN
        IF @f = 12454 RETURN 12532;   -- ウ → ヴ
        IF @f = 12527 RETURN 12535;   -- ワ → ヷ
        IF @f = 12530 RETURN 12538;   -- ヲ → ヺ
        IF (@f >= 12459 AND @f <= 12481 AND (@f - 12459) % 2 = 0) OR @f IN (12484, 12486, 12488) RETURN @f + 1;
        IF @f >= 12495 AND @f <= 12507 AND (@f - 12495) % 3 = 0 RETURN @f + 1;
    END
    ELSE IF @mark = 65439     -- ﾟ
    BEGIN
        IF @f >= 12495 AND @f <= 12507 AND (@f - 12495) % 3 = 0 RETURN @f + 2;
    END;
    RETURN 0;
END;
GO

-- ---- かな・全角半角 ---------------------------------------------------------------

-- 全角 → 半角。flags は 1=英数字 2=記号 4=空白 8=カナ。漢字などはそのまま
CREATE OR ALTER FUNCTION hikarikit.text_kana_to_hankaku(@input nvarchar(max), @flags int = 15) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @c int, @a int, @h nvarchar(4), @alnum int, @i int = 1, @n int = DATALENGTH(@input) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF @c >= 65281 AND @c <= 65374              -- ！〜～
        BEGIN
            SET @a = @c - 65248;
            SET @alnum = CASE WHEN (@a BETWEEN 48 AND 57) OR (@a BETWEEN 65 AND 90) OR (@a BETWEEN 97 AND 122) THEN 1 ELSE 0 END;
            IF (@alnum = 1 AND (@flags & 1) <> 0) OR (@alnum = 0 AND (@flags & 2) <> 0)
            BEGIN
                SET @out += NCHAR(@a);
                CONTINUE;
            END;
        END
        ELSE IF @c = 12288                           -- 全角空白
        BEGIN
            IF (@flags & 4) <> 0
            BEGIN
                SET @out += N' ';
                CONTINUE;
            END;
        END
        ELSE IF (@flags & 8) <> 0
        BEGIN
            SET @h = hikarikit._half_kana(@c);
            IF @h IS NOT NULL
            BEGIN
                SET @out += @h;
                CONTINUE;
            END;
        END;
        SET @out += NCHAR(@c);
    END;
    RETURN @out;
END;
GO

-- 半角 → 全角。flags は text_kana_to_hankaku と同じ。ｶﾞ のような 2 文字は 1 文字にまとめる
CREATE OR ALTER FUNCTION hikarikit.text_kana_to_zenkaku(@input nvarchar(max), @flags int = 15) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @c int, @m int, @comb int, @alnum int, @i int = 1, @n int = DATALENGTH(@input) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF @c >= 33 AND @c <= 126
        BEGIN
            SET @alnum = CASE WHEN (@c BETWEEN 48 AND 57) OR (@c BETWEEN 65 AND 90) OR (@c BETWEEN 97 AND 122) THEN 1 ELSE 0 END;
            IF (@alnum = 1 AND (@flags & 1) <> 0) OR (@alnum = 0 AND (@flags & 2) <> 0)
            BEGIN
                SET @out += NCHAR(@c + 65248);
                CONTINUE;
            END;
        END
        ELSE IF @c = 32
        BEGIN
            IF (@flags & 4) <> 0
            BEGIN
                SET @out += NCHAR(12288);
                CONTINUE;
            END;
        END
        ELSE IF (@flags & 8) <> 0 AND @c >= 65377 AND @c <= 65437   -- ｡〜ﾝ
        BEGIN
            IF @i <= @n
            BEGIN
                SET @m = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
                IF @m = 65438 OR @m = 65439
                BEGIN
                    SET @comb = hikarikit._combine_kana(@c, @m);
                    IF @comb <> 0
                    BEGIN
                        SET @out += NCHAR(@comb);
                        SET @i += 1;
                        CONTINUE;
                    END;
                END;
            END;
            SET @out += SUBSTRING(hikarikit._full_of_half() COLLATE Latin1_General_100_BIN2, @c - 65376, 1);
            CONTINUE;
        END
        ELSE IF (@flags & 8) <> 0 AND @c = 65438
        BEGIN
            SET @out += NCHAR(12443);   -- ゛
            CONTINUE;
        END
        ELSE IF (@flags & 8) <> 0 AND @c = 65439
        BEGIN
            SET @out += NCHAR(12444);   -- ゜
            CONTINUE;
        END;
        SET @out += NCHAR(@c);
    END;
    RETURN @out;
END;
GO

-- ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない
CREATE OR ALTER FUNCTION hikarikit.text_kana_hiragana_to_katakana(@input nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @c int, @i int = 1, @n int = DATALENGTH(@input) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF (@c >= 12353 AND @c <= 12438) OR @c = 12445 OR @c = 12446
            SET @out += NCHAR(@c + 96);
        ELSE
            SET @out += NCHAR(@c);
    END;
    RETURN @out;
END;
GO

-- カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
CREATE OR ALTER FUNCTION hikarikit.text_kana_katakana_to_hiragana(@input nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @out nvarchar(max) = N'', @c int, @i int = 1, @n int = DATALENGTH(@input) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @i += 1;
        IF (@c >= 12449 AND @c <= 12534) OR @c = 12541 OR @c = 12542
            SET @out += NCHAR(@c - 96);
        ELSE
            SET @out += NCHAR(@c);
    END;
    RETURN @out;
END;
GO

-- ---- 全銀カナ -----------------------------------------------------------------------

-- 全銀フォーマットで使える半角の 1 文字か（コードポイント）
CREATE OR ALTER FUNCTION hikarikit._zengin_allowed(@x int, @ext bit) RETURNS bit
AS
BEGIN
    RETURN CASE WHEN (@x BETWEEN 48 AND 57) OR (@x BETWEEN 65 AND 90)
                  OR @x IN (32, 40, 41, 45, 46)
                  OR (@x BETWEEN 65382 AND 65439 AND @x <> 65392)
                  OR (@ext = 1 AND @x IN (92, 47, 65378, 65379)) THEN 1 ELSE 0 END;
END;
GO

-- 全銀カナに変換する本体。@offset は位置の数え始め（エラーの位置用）。入力は _cp_flatten 済み（UTF-16 の位置＝コードポイントの位置）
CREATE OR ALTER FUNCTION hikarikit._zengin_convert(@input nvarchar(max), @ext bit, @offset int) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int, @out nvarchar(max) = N'', @c int, @idx int = 0, @n int, @k int, @seq nvarchar(4), @x nvarchar(1), @xc int, @j int, @h nvarchar(4),
            @small_full nvarchar(20) = N'ァィゥェォッャュョヮヵヶヰヱ', @large_full nvarchar(20) = N'アイウエオツヤユヨワカケイエ',
            @small_half nvarchar(20) = N'ｧｨｩｪｫｯｬｭｮ', @large_half nvarchar(20) = N'ｱｲｳｴｵﾂﾔﾕﾖ';
    SET @n = DATALENGTH(@input) / 2;
    WHILE @idx < @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @idx + 1, 1));
        IF @c BETWEEN 65281 AND 65374
            SET @c -= 65248;
        ELSE IF @c = 12288
            SET @c = 32;
        IF @c BETWEEN 97 AND 122 SET @c -= 32;
        IF (@c >= 12353 AND @c <= 12438) OR @c = 12445 OR @c = 12446 SET @c += 96;    -- ひらがな → カタカナ
        -- ハイフン類・長音 → -（ー ｰ - ‐ ‑ – — ― −）
        IF @c IN (12540, 65392, 45, 8208, 8209, 8211, 8212, 8213, 8722)
        BEGIN
            SET @out += N'-';
            SET @idx += 1;
            CONTINUE;
        END;
        IF @c = 12539 OR @c = 65381     -- ・ ･ → .
        BEGIN
            SET @out += N'.';
            SET @idx += 1;
            CONTINUE;
        END;
        IF @c = 92 OR @c = 165 OR @c = 65509   -- \ ¥ ￥
        BEGIN
            IF @ext = 0
            BEGIN
                SET @e = hikarikit._raise(N'INVALID@' + CAST(@offset + @idx AS nvarchar(20)) + N': [HK-TEXT-0001] 全銀フォーマットで使えない文字です: 位置 '
                                         + CAST(@offset + @idx AS nvarchar(20)) + N' 「' + NCHAR(@c) + N'」');
                RETURN NULL;
            END;
            SET @out += N'\';
            SET @idx += 1;
            CONTINUE;
        END;
        IF @c = 12300
            SET @c = 65378;
        ELSE IF @c = 12301
            SET @c = 65379;
        IF @c = 12536
            SET @seq = NCHAR(65394) + NCHAR(65438);    -- ヸ → ｲﾞ
        ELSE IF @c = 12537
            SET @seq = NCHAR(65396) + NCHAR(65438);    -- ヹ → ｴﾞ
        ELSE
        BEGIN
            SET @k = CHARINDEX(NCHAR(@c), @small_full COLLATE Latin1_General_100_BIN2);
            IF @k > 0 SET @c = UNICODE(SUBSTRING(@large_full COLLATE Latin1_General_100_BIN2, @k, 1));
            SET @h = hikarikit._half_kana(@c);
            SET @seq = COALESCE(@h, NCHAR(@c));
        END;
        SET @j = 1;
        WHILE @j <= DATALENGTH(@seq) / 2
        BEGIN
            SET @x = SUBSTRING(@seq COLLATE Latin1_General_100_BIN2, @j, 1);
            SET @k = CHARINDEX(@x, @small_half COLLATE Latin1_General_100_BIN2);
            IF @k > 0 SET @x = SUBSTRING(@large_half COLLATE Latin1_General_100_BIN2, @k, 1);
            SET @xc = UNICODE(@x COLLATE Latin1_General_100_BIN2);
            IF hikarikit._zengin_allowed(@xc, @ext) = 0
            BEGIN
                SET @e = hikarikit._raise(N'INVALID@' + CAST(@offset + @idx AS nvarchar(20)) + N': [HK-TEXT-0001] 全銀フォーマットで使えない文字です: 位置 '
                                         + CAST(@offset + @idx AS nvarchar(20)) + N' 「' + NCHAR(@c) + N'」');
                RETURN NULL;
            END;
            SET @out += @x;
            SET @j += 1;
        END;
        SET @idx += 1;
    END;
    RETURN @out;
END;
GO

-- 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナにする。
-- 全角英数・ひらがな・全角カナ → 半角、英小文字 → 大文字、小さい字 → 大きい字、長音・ハイフン類 → -、中黒 → .。
-- 使えない文字（漢字など）は INVALID@位置。ext が 1 なら \ / ｢ ｣ も通す
CREATE OR ALTER FUNCTION hikarikit.text_zengin_to_zengin(@input nvarchar(max), @ext bit = 0) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._zengin_convert(hikarikit._cp_flatten(@input), COALESCE(@ext, 0), 0);
END;
GO

-- 全銀カナにして、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す
CREATE OR ALTER FUNCTION hikarikit.text_zengin_to_zengin_bytes(@input nvarchar(max), @ext bit = 0) RETURNS varbinary(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @z nvarchar(max) = hikarikit._zengin_convert(hikarikit._cp_flatten(@input), COALESCE(@ext, 0), 0),
            @b varbinary(max) = 0x, @c int, @i int = 1, @n int;
    SET @n = DATALENGTH(@z) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@z COLLATE Latin1_General_100_BIN2, @i, 1));
        SET @b = @b + CAST(CAST(CASE WHEN @c < 128 THEN @c ELSE @c - 65377 + 161 END AS tinyint) AS binary(1));
        SET @i += 1;
    END;
    RETURN @b;
END;
GO

-- 口座名義の略語（法人・営業所・事業）を、漢字の名称から探す。無ければ NULL
CREATE OR ALTER FUNCTION hikarikit.text_zengin_abbreviation(@name nvarchar(max)) RETURNS nvarchar(40)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @r nvarchar(40) = NULL;
    SELECT @r = a.kana FROM hikarikit.zengin_abbreviation a WHERE a.name = @name COLLATE Latin1_General_100_BIN2 AND DATALENGTH(@name) = DATALENGTH(a.name);
    RETURN @r;
END;
GO

-- cps[from, to) を全銀カナにして返す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす（内部。入力は _cp_flatten 済み）
CREATE OR ALTER FUNCTION hikarikit._zengin_append(@input nvarchar(max), @from int, @to int, @after_abbrev bit, @before_abbrev bit, @ext bit) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @f int = @from, @t int = @to, @c int;
    IF @after_abbrev = 1
    BEGIN
        WHILE @f < @t
        BEGIN
            SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @f + 1, 1));
            IF @c NOT IN (32, 12288) BREAK;
            SET @f += 1;
        END;
    END;
    IF @before_abbrev = 1
    BEGIN
        WHILE @t > @f
        BEGIN
            SET @c = UNICODE(SUBSTRING(@input COLLATE Latin1_General_100_BIN2, @t, 1));
            IF @c NOT IN (32, 12288) BREAK;
            SET @t -= 1;
        END;
    END;
    RETURN hikarikit._zengin_convert(SUBSTRING(@input, @f + 1, @t - @f), @ext, @f);
END;
GO

-- 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
--   株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
--   ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
-- 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
-- 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら INVALID@位置。漢字の名称が残っていても INVALID@位置。
CREATE OR ALTER FUNCTION hikarikit.text_zengin_account_name(@input nvarchar(max), @ext bit = 0) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @s nvarchar(max) = hikarikit._cp_flatten(@input), @x bit = COALESCE(@ext, 0), @start int = 0, @end int, @out nvarchar(max) = N'',
            @used nvarchar(10) = N'', @buf int, @after bit = 0, @i int, @cat nvarchar(1), @nm nvarchar(40), @kana nvarchar(40), @len int, @c int;
    SET @end = DATALENGTH(@s) / 2;
    WHILE @start < @end
    BEGIN
        SET @c = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @start + 1, 1));
        IF @c NOT IN (32, 12288) BREAK;
        SET @start += 1;
    END;
    WHILE @end > @start
    BEGIN
        SET @c = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @end, 1));
        IF @c NOT IN (32, 12288) BREAK;
        SET @end -= 1;
    END;
    SET @buf = @start;
    SET @i = @start;
    WHILE @i < @end
    BEGIN
        SET @cat = NULL;
        SELECT TOP 1 @cat = a.category, @nm = a.name, @kana = a.kana
          FROM hikarikit.zengin_abbreviation a
         WHERE @i + a.len <= @end
           AND SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i + 1, a.len) = a.name
         ORDER BY a.len DESC, a.ord;
        IF @cat IS NULL
        BEGIN
            SET @i += 1;
            CONTINUE;
        END;
        IF CHARINDEX(@cat, @used COLLATE Latin1_General_100_BIN2) > 0
        BEGIN
            SET @e = hikarikit._raise(N'INVALID@' + CAST(@i AS nvarchar(20)) + N': [HK-TEXT-0002] 同じ種類の略語が 2 回あります: 位置 ' + CAST(@i AS nvarchar(20)) + N' 「' + @nm + N'」');
            RETURN NULL;
        END;
        SET @used += @cat;
        SET @out += hikarikit._zengin_append(@s, @buf, @i, @after, 1, @x);
        SET @len = DATALENGTH(@nm) / 2;
        IF @cat = N'B'
            SET @out += @kana;
        ELSE IF @i = @start
            SET @out += @kana + N')';
        ELSE IF @i + @len = @end
            SET @out += N'(' + @kana;
        ELSE
            SET @out += N'(' + @kana + N')';
        SET @i += @len;
        SET @buf = @i;
        SET @after = 1;
    END;
    SET @out += hikarikit._zengin_append(@s, @buf, @end, @after, 0, @x);
    RETURN @out;
END;
GO

-- ---- CP932 --------------------------------------------------------------------------

-- CP932（Windows の Shift_JIS）で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1。
-- 〜（U+301C）や −（U+2212）のように、保存して読み戻すと別の文字に化けるものも「表せない」。
CREATE OR ALTER FUNCTION hikarikit.text_cp932_find_non_cp932(@input nvarchar(max)) RETURNS int
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @bm varbinary(max), @c int, @i int = 1, @n int, @s nvarchar(max) = hikarikit._cp_flatten(@input);
    SELECT @bm = bits FROM hikarikit.cp932_bitmap WHERE id = 1;
    IF @bm IS NULL
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: cp932_bitmap が空です（90_data.sql を流してください）');
        RETURN NULL;
    END;
    SET @n = DATALENGTH(@s) / 2;
    WHILE @i <= @n
    BEGIN
        SET @c = UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @i, 1));
        IF @c = 65535 OR (CAST(SUBSTRING(@bm, (@c / 8) + 1, 1) AS tinyint) & POWER(2, @c % 8)) = 0 RETURN @i - 1;
        SET @i += 1;
    END;
    RETURN -1;
END;
GO

-- 全部 CP932 で表せるなら 1
CREATE OR ALTER FUNCTION hikarikit.text_cp932_is_cp932(@input nvarchar(max)) RETURNS bit
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN CASE WHEN hikarikit.text_cp932_find_non_cp932(@input) < 0 THEN 1 ELSE 0 END;
END;
GO

-- 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
CREATE OR ALTER FUNCTION hikarikit.text_cp932_to_cp932_safe(@input nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT
AS
BEGIN
    RETURN TRANSLATE(@input COLLATE Latin1_General_100_BIN2, N'〜−‖¢£¬—', N'～－∥￠￡￢―');
END;
GO
