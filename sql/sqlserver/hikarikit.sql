-- JP Hikari Kit SQL 版（SQL Server 2019 以上）
-- 含むモジュール: dates, text, number, money, nayose, dates_calc, dates_text, dates_calendar
-- sql/sqlserver/src/*.sql を順につないだもの（組み立てツールが作る）。
-- 使い方: sqlcmd -S サーバー -d データベース名 -f 65001 -b -i hikarikit.sql   （UTF-8 のファイルなので -f 65001）
-- やり直すとき: そのまま流し直せる（CREATE OR ALTER・データは入れ直し）。消すときは drop.sql。

-- ==== 00_schema.sql ====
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

-- ==== 10_tables_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（SQL Server・日付の拡充 dates_calendar）: 祝日の表
-- 1955〜2099 年の祝日（振替休日・国民の休日は「休日」）。中身は 93_data_dates_calendar.sql（tools/sql/gen_dates_ext.py の生成物）。
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'hikarikit.calendar_holiday', N'U') IS NULL
    CREATE TABLE hikarikit.calendar_holiday (
        hday  date NOT NULL PRIMARY KEY,
        hname nvarchar(100) NOT NULL
    );
GO

-- ==== 10_tables_number.sql ====
-- JP Hikari Kit SQL 版（SQL Server）: 番号モジュールの埋め込みデータの表（中身は 90_data_number.sql が入れる）
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 市外局番の長さの規則（先頭の 0 を含む桁数。長い先頭ほど優先）
IF OBJECT_ID(N'hikarikit.phone_area_rule', N'U') IS NULL
    CREATE TABLE hikarikit.phone_area_rule (
        prefix      nvarchar(8) COLLATE Latin1_General_100_BIN2 NOT NULL PRIMARY KEY,
        area_length int NOT NULL
    );
GO

-- ==== 10_tables_text.sql ====
-- JP Hikari Kit SQL 版（SQL Server）: 文字モジュールの埋め込みデータの表（中身は 91_data_text.sql が入れる）
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- CP932（Windows の Shift_JIS）で表せる文字のビット表。U+0000〜U+FFFF の 65536 ビット（8192 バイト）
-- バイト i のビット j（下位が 0）が コードポイント i*8+j
IF OBJECT_ID(N'hikarikit.cp932_bitmap', N'U') IS NULL
    CREATE TABLE hikarikit.cp932_bitmap (
        id   int NOT NULL PRIMARY KEY CHECK (id = 1),
        bits varbinary(max) NOT NULL
    );
GO

-- 口座名義の略語表（ゆうちょ銀行の公開表）。category: C=法人 O=営業所 B=事業
IF OBJECT_ID(N'hikarikit.zengin_abbreviation', N'U') IS NULL
    CREATE TABLE hikarikit.zengin_abbreviation (
        ord      int NOT NULL PRIMARY KEY,
        category nchar(1) NOT NULL CHECK (category IN (N'C', N'O', N'B')),
        name     nvarchar(40) COLLATE Latin1_General_100_BIN2 NOT NULL UNIQUE,
        kana     nvarchar(40) COLLATE Latin1_General_100_BIN2 NOT NULL,
        len      AS (DATALENGTH(name) / 2)
    );
GO

-- ==== 12_tables_nayose.sql ====
-- JP Hikari Kit SQL 版（SQL Server）: 名寄せモジュールの表（中身は 92_nayose_data.sql が入れる。元は tests/vectors/nayose_table_*.tsv）
-- 文字をキーにする列はバイナリ照合（Latin1_General_100_BIN2）。キーは UTF-16 の 1 文字（BMP の外の字は 2 単位）
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- 連番の元（0〜4095）。文字列を 1 文字ずつの行に分けるときの位置に使う
IF OBJECT_ID(N'hikarikit.nayose_seq', N'U') IS NULL
    CREATE TABLE hikarikit.nayose_seq (
        n int NOT NULL PRIMARY KEY
    );
GO

-- 幅・互換・旧字体の置き換え。mask は WIDTH=1・COMPAT=2・KANJI=4 の組み合わせ（1〜7）。
-- COMPAT → WIDTH → KANJI の順にかけた結果を 1 回の表引きにまとめてある（変わらない字は行なし。to_text は空のこともある）
IF OBJECT_ID(N'hikarikit.nayose_map', N'U') IS NULL
    CREATE TABLE hikarikit.nayose_map (
        mask    tinyint NOT NULL,
        ch      nvarchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
        to_text nvarchar(16) COLLATE Latin1_General_100_BIN2 NOT NULL,
        PRIMARY KEY (mask, ch)
    );
GO

-- 半角の濁点・半濁点（mark = ﾞ か ﾟ）と直前の全角の基本字（base）→ 合成後の 1 文字（ガ ヴ ヷ ヾ など）
IF OBJECT_ID(N'hikarikit.nayose_compose', N'U') IS NULL
    CREATE TABLE hikarikit.nayose_compose (
        base   nvarchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
        mark   nvarchar(1) COLLATE Latin1_General_100_BIN2 NOT NULL,
        result nvarchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL,
        PRIMARY KEY (base, mark)
    );
GO

-- KANA_LOOSE（first → small → voice と、長音・濁点の除去）を 1 回の表引きにまとめたもの。to_text が空なら取り除く
IF OBJECT_ID(N'hikarikit.nayose_loose', N'U') IS NULL
    CREATE TABLE hikarikit.nayose_loose (
        ch      nvarchar(1) COLLATE Latin1_General_100_BIN2 NOT NULL PRIMARY KEY,
        to_text nvarchar(2) COLLATE Latin1_General_100_BIN2 NOT NULL
    );
GO

-- 法人格 43 種（正式名）
IF OBJECT_ID(N'hikarikit.nayose_corp', N'U') IS NULL
    CREATE TABLE hikarikit.nayose_corp (
        id     int NOT NULL PRIMARY KEY,
        formal nvarchar(40) COLLATE Latin1_General_100_BIN2 NOT NULL
    );
GO

-- 法人格の検出用の形（COMPAT・WIDTH・KANJI をかけたもの）。pos: A=前にも後ろにも付く F=前だけ（カ)） B=後ろだけ（(カ）。len は UTF-16 の単位数
IF OBJECT_ID(N'hikarikit.nayose_corp_variant', N'U') IS NULL
    CREATE TABLE hikarikit.nayose_corp_variant (
        ord  int NOT NULL PRIMARY KEY,
        norm nvarchar(40) COLLATE Latin1_General_100_BIN2 NOT NULL,
        id   int NOT NULL,
        pos  nchar(1) NOT NULL CHECK (pos IN (N'A', N'F', N'B')),
        len  AS (DATALENGTH(norm) / 2),
        c1   AS CAST(LEFT(norm, 1) AS nvarchar(1)),    -- 先頭の字・最後の字（候補を絞る索引用）
        cl   AS CAST(RIGHT(norm, 1) AS nvarchar(1)),
        INDEX nayose_corp_variant_c1 (c1),
        INDEX nayose_corp_variant_cl (cl)
    );
GO

-- ==== 20_dates.sql ====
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

-- ==== 21_dates_calc.sql ====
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

-- ==== 22_dates_text.sql ====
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

-- ==== 23_dates_calendar.sql ====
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

-- ==== 30_text.sql ====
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

-- ==== 40_number.sql ====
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

-- ==== 50_money.sql ====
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

-- ==== 70_nayose.sql ====
-- JP Hikari Kit SQL 版（SQL Server）: 名寄せモジュール（ゆれをそろえる正規化）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose.Nayose。手順は docs/nayose.md。
-- 表（幅・互換・旧字体・カナ・法人格）は hikarikit.nayose_*（12_tables_nayose.sql が作り、92_nayose_data.sql が入れる）。
-- SQL Server の正規化機能・照合順序による同一視は使わない（全言語で同じ結果にするため）。比較はバイナリ照合（Latin1_General_100_BIN2）。
-- 文字は UTF-16 の「1 文字」（BMP の外の 𠮷 などは 2 単位のサロゲートペア）を単位にするので、𠮷 も 1 文字として扱う。
--
-- 速さの工夫: スカラー関数の中で 1 文字ずつ回さず、文字列を 1 文字ずつの行に分けて（_nayose_chars）表を 1 回引き、STRING_AGG で戻す。
--   COMPAT → WIDTH → KANJI は表（nayose_map）の中で順にかけた結果を持っているので、1 回の表引きで済む。
--   非 ASCII の字が無ければ（またはその段階で変わる字が無ければ）表を引かずにそのまま返す。
--
-- flags: 1=WIDTH 2=COMPAT 4=KANJI 8=SPACE 16=CASE 32=HYPHEN 64=SYMBOL 128=KANA_LOOSE（STANDARD=63 LOOSE=255）
-- corp_mode: 0=そのまま 1=取り除く 2=統一表記。NULL を渡すと NULL。範囲外は INVALID（変換エラー）。
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ---- 内部（部品） -------------------------------------------------------------------

-- 文字列を UTF-16 の 1 文字ずつの行（位置 i・文字 ch）に分ける。サロゲートペアは 1 行（ch が 2 単位）。単独のサロゲートはそのまま 1 行。
-- nvarchar(max) の SUBSTRING は遅いので、4000 単位までの文字列は nvarchar(4000) の変数で渡す _nayose_chars4 を使う（約 10 倍速い）。
-- それより長い文字列だけ nvarchar(max) 用の _nayose_chars を使う（呼ぶ側で IF DATALENGTH(@s) <= 8000 で分ける）
CREATE OR ALTER FUNCTION hikarikit._nayose_chars4(@s nvarchar(4000)) RETURNS TABLE
AS
RETURN
    SELECT s.n + 1 AS i,
           CAST(CASE WHEN UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, s.n + 1, 1)) BETWEEN 55296 AND 56319
                          AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, s.n + 2, 1)) BETWEEN 56320 AND 57343
                     THEN SUBSTRING(@s COLLATE Latin1_General_100_BIN2, s.n + 1, 2)
                     ELSE SUBSTRING(@s COLLATE Latin1_General_100_BIN2, s.n + 1, 1) END AS nvarchar(2)) AS ch
      FROM hikarikit.nayose_seq s
     WHERE s.n < DATALENGTH(@s) / 2
       AND NOT (UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, s.n + 1, 1)) BETWEEN 56320 AND 57343 AND s.n > 0
                AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, s.n, 1)) BETWEEN 55296 AND 56319);
GO

-- 文字列を UTF-16 の 1 文字ずつの行（位置 i・文字 ch）に分ける。サロゲートペアは 1 行（ch が 2 単位）。単独のサロゲートはそのまま 1 行
CREATE OR ALTER FUNCTION hikarikit._nayose_chars(@s nvarchar(max)) RETURNS TABLE
AS
RETURN
    WITH p AS (
        SELECT n.i, UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, n.i, 1)) AS u
          FROM (SELECT s.n + 1 AS i FROM hikarikit.nayose_seq s WHERE s.n < DATALENGTH(@s) / 2
                UNION ALL
                SELECT a.n + 4096 * b.n + 1
                  FROM hikarikit.nayose_seq b CROSS JOIN hikarikit.nayose_seq a
                 WHERE DATALENGTH(@s) / 2 > 4096 AND b.n BETWEEN 1 AND (DATALENGTH(@s) / 2 - 1) / 4096
                   AND a.n + 4096 * b.n < DATALENGTH(@s) / 2) n
    )
    SELECT p.i,
           CAST(CASE WHEN p.u BETWEEN 55296 AND 56319
                          AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, p.i + 1, 1)) BETWEEN 56320 AND 57343
                     THEN SUBSTRING(@s COLLATE Latin1_General_100_BIN2, p.i, 2)
                     ELSE SUBSTRING(@s COLLATE Latin1_General_100_BIN2, p.i, 1) END AS nvarchar(2)) AS ch
      FROM p
     WHERE NOT (p.u BETWEEN 56320 AND 57343 AND p.i > 1
                AND UNICODE(SUBSTRING(@s COLLATE Latin1_General_100_BIN2, p.i - 1, 1)) BETWEEN 55296 AND 56319);
GO

-- 取り除く空白（U+0009〜000D・0020・00A0・1680・2000〜200A・2028・2029・202F・205F・3000）
CREATE OR ALTER FUNCTION hikarikit._nayose_spaces() RETURNS nvarchar(40)
AS
BEGIN
    RETURN NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(32) + NCHAR(160) + NCHAR(5760)
         + NCHAR(8192) + NCHAR(8193) + NCHAR(8194) + NCHAR(8195) + NCHAR(8196) + NCHAR(8197) + NCHAR(8198) + NCHAR(8199)
         + NCHAR(8200) + NCHAR(8201) + NCHAR(8202) + NCHAR(8232) + NCHAR(8233) + NCHAR(8239) + NCHAR(8287) + NCHAR(12288);
END;
GO

CREATE OR ALTER FUNCTION hikarikit._nayose_check_flags(@flags int) RETURNS int
WITH INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    IF @flags < 0 OR @flags > 255
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-NAYOSE-0001] flags は 0〜255: ' + CAST(@flags AS nvarchar(20)));
        RETURN NULL;
    END;
    RETURN 0;
END;
GO

-- 前後の空白を取り除く
CREATE OR ALTER FUNCTION hikarikit._nayose_trim(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @sp nvarchar(40) = hikarikit._nayose_spaces(), @pat nvarchar(100), @a int, @b int;
    SET @pat = N'%[^' + @sp + N']%';
    SET @a = PATINDEX(@pat, @s COLLATE Latin1_General_100_BIN2);
    IF @a = 0 RETURN N'';
    IF @a = 1 AND PATINDEX(@pat, REVERSE(@s COLLATE Latin1_General_100_BIN2)) = 1 RETURN @s;
    SET @b = PATINDEX(@pat, REVERSE(@s COLLATE Latin1_General_100_BIN2));
    RETURN SUBSTRING(@s, @a, DATALENGTH(@s) / 2 - @a - @b + 2);
END;
GO

-- 集まり @set の字をすべて取り除く（BMP の字だけの集まり）。入力に U+FFFF が混ざるときは 1 文字ずつの行で
CREATE OR ALTER FUNCTION hikarikit._nayose_remove(@s nvarchar(max), @set nvarchar(100)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int = DATALENGTH(@set) / 2, @sent nvarchar(1) = NCHAR(65535);
    IF CHARINDEX(@sent, @s COLLATE Latin1_General_100_BIN2) > 0
    BEGIN
        IF DATALENGTH(@s) <= 8000
        BEGIN
            DECLARE @w nvarchar(4000) = @s;
            RETURN COALESCE((SELECT CAST(STRING_AGG(CAST(c.ch AS nvarchar(max)), N'') WITHIN GROUP (ORDER BY c.i) AS nvarchar(max))
                               FROM hikarikit._nayose_chars4(@w) c
                              WHERE CHARINDEX(c.ch, @set COLLATE Latin1_General_100_BIN2) = 0), N'');
        END;
        RETURN COALESCE((SELECT CAST(STRING_AGG(CAST(c.ch AS nvarchar(max)), N'') WITHIN GROUP (ORDER BY c.i) AS nvarchar(max))
                           FROM hikarikit._nayose_chars(@s) c
                          WHERE CHARINDEX(c.ch, @set COLLATE Latin1_General_100_BIN2) = 0), N'');
    END;
    RETURN REPLACE(TRANSLATE(@s COLLATE Latin1_General_100_BIN2, @set COLLATE Latin1_General_100_BIN2, REPLICATE(@sent, @n)) COLLATE Latin1_General_100_BIN2, @sent, N'');
END;
GO

-- SYMBOL で取り除く区切り記号
CREATE OR ALTER FUNCTION hikarikit._nayose_symbols() RETURNS nvarchar(100)
AS
BEGIN
    RETURN N'・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》';
END;
GO

-- ---- 段階ごとの変換（表を引く） ---------------------------------------------------------

-- COMPAT・WIDTH・KANJI（mask = そのフラグの組み合わせ 1〜7）の置き換え。表（nayose_map）は COMPAT → WIDTH → KANJI の結果をまとめて持つ
CREATE OR ALTER FUNCTION hikarikit._nayose_map(@s nvarchar(max), @mask int) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    IF @s COLLATE Latin1_General_100_BIN2 NOT LIKE N'%[^ -~]%' RETURN @s;
    IF DATALENGTH(@s) <= 8000
    BEGIN
        DECLARE @w nvarchar(4000) = @s;
        RETURN (SELECT CAST(STRING_AGG(CAST(COALESCE(m.to_text, c.ch) AS nvarchar(max)), N'') WITHIN GROUP (ORDER BY c.i) AS nvarchar(max))
                  FROM hikarikit._nayose_chars4(@w) c
                  LEFT LOOP JOIN hikarikit.nayose_map m ON m.mask = @mask AND m.ch = c.ch);
    END;
    RETURN (SELECT CAST(STRING_AGG(CAST(COALESCE(m.to_text, c.ch) AS nvarchar(max)), N'') WITHIN GROUP (ORDER BY c.i) AS nvarchar(max))
              FROM hikarikit._nayose_chars(@s) c
              LEFT LOOP JOIN hikarikit.nayose_map m ON m.mask = @mask AND m.ch = c.ch);
END;
GO

-- WIDTH（半角の濁点・半濁点を含む文字列用）: ﾞ ﾟ は直前の字（変換後）と合成できれば 1 文字にし、合成できなければ ゛ ゜ にする。
-- ﾞ ﾟ の場所ごとに直前の字を調べ、合成した字に置き換えてから、残りを表（nayose_map の mask 1）で WIDTH にそろえる
CREATE OR ALTER FUNCTION hikarikit._nayose_width_compose(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int = DATALENGTH(@s) / 2, @from int = 1, @out nvarchar(max) = N'', @p int, @mk nvarchar(1), @pc nvarchar(2),
            @w nvarchar(16), @r nvarchar(2);
    WHILE 1 = 1
    BEGIN
        SET @p = PATINDEX(N'%[ﾞﾟ]%', SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @from, @n - @from + 1));
        IF @p = 0 BREAK;
        SET @p = @from + @p - 1;
        SET @out += SUBSTRING(@s, @from, @p - @from);
        SET @mk = SUBSTRING(@s, @p, 1);
        SET @from = @p + 1;
        SET @pc = RIGHT(@out, 1);
        IF DATALENGTH(@pc) > 0
        BEGIN
            -- 直前の字（変換後）。合成した字はもう基本字ではないので、続く ﾞ ﾟ とは合成しない
            SET @w = COALESCE((SELECT m.to_text FROM hikarikit.nayose_map m WHERE m.mask = 1 AND m.ch = @pc), @pc);
            SET @r = (SELECT k.result FROM hikarikit.nayose_compose k WHERE k.base = @w AND k.mark = @mk);
            IF @r IS NOT NULL
            BEGIN
                SET @out = LEFT(@out, DATALENGTH(@out) / 2 - 1) + @r;
                CONTINUE;
            END;
        END;
        SET @out += @mk;
    END;
    SET @out += SUBSTRING(@s, @from, @n - @from + 1);
    RETURN hikarikit._nayose_map(@out, 1);
END;
GO

-- COMPAT → WIDTH → KANJI（@m は flags & 7、0 でないとき）。順番はこのとおり
CREATE OR ALTER FUNCTION hikarikit._nayose_ckw(@s nvarchar(max), @m int) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    IF @s COLLATE Latin1_General_100_BIN2 NOT LIKE N'%[^ -~]%' RETURN @s;
    IF (@m & 1) = 1 AND (CHARINDEX(NCHAR(65438), @s COLLATE Latin1_General_100_BIN2) > 0
                         OR CHARINDEX(NCHAR(65439), @s COLLATE Latin1_General_100_BIN2) > 0)
    BEGIN
        IF (@m & 2) = 2 SET @s = hikarikit._nayose_map(@s, 2);
        SET @s = hikarikit._nayose_width_compose(@s);
        IF (@m & 4) = 4 SET @s = hikarikit._nayose_map(@s, 4);
        RETURN @s;
    END;
    RETURN hikarikit._nayose_map(@s, @m);
END;
GO

-- HYPHEN: ハイフン類を 1 文字ごとに、直前（変換後）の字がかななら ー、そうでなければ -。
-- ハイフン類が続くときは、その前の（ハイフンでない）字で決まる。ハイフン類の並びごとに 1 回で置き換える
CREATE OR ALTER FUNCTION hikarikit._nayose_hyphen(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    -- ハイフン類: - ‐ ‑ ‒ – — ― − － ー ｰ ─ ━ ﹘ ﹣（U+002D・2010〜2015・2212・FF0D・30FC・FF70・2500・2501・FE58・FE63）
    DECLARE @cls nvarchar(100) = NCHAR(45) + N'-' + NCHAR(45) + NCHAR(8208) + N'-' + NCHAR(8213) + N'−－ーｰ' + NCHAR(9472) + N'-' + NCHAR(9473) + N'﹘﹣',
            @n int = DATALENGTH(@s) / 2, @from int = 1, @out nvarchar(max) = N'', @p int, @q int, @u int;
    IF PATINDEX(N'%[' + @cls + N']%', @s COLLATE Latin1_General_100_BIN2) = 0 RETURN @s;
    WHILE 1 = 1
    BEGIN
        SET @p = PATINDEX(N'%[' + @cls + N']%', SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @from, @n - @from + 1));
        IF @p = 0 BREAK;
        SET @p = @from + @p - 1;
        SET @q = PATINDEX(N'%[^' + @cls + N']%', SUBSTRING(@s COLLATE Latin1_General_100_BIN2, @p, @n - @p + 1));
        SET @q = CASE WHEN @q = 0 THEN @n + 1 ELSE @p + @q - 1 END;
        SET @out += SUBSTRING(@s, @from, @p - @from);
        -- 直前（変換後）の字がかなか。出力の最後の単位（かなは BMP だけ）
        SET @u = UNICODE(RIGHT(@out COLLATE Latin1_General_100_BIN2, 1));
        SET @out += REPLICATE(CAST(CASE WHEN @u BETWEEN 12353 AND 12438 OR @u BETWEEN 12445 AND 12447 OR @u BETWEEN 12449 AND 12538
                                          OR @u BETWEEN 12540 AND 12543 OR @u BETWEEN 12784 AND 12799 OR @u BETWEEN 65382 AND 65439
                                        THEN N'ー' ELSE N'-' END AS nvarchar(max)), @q - @p);
        SET @from = @q;
    END;
    RETURN @out + SUBSTRING(@s, @from, @n - @from + 1);
END;
GO

-- KANA_LOOSE: first → small → voice の順の置き換えと、長音・単独の濁点・半濁点の除去（ひらがなはひらがなのまま）を表（nayose_loose）で 1 回
CREATE OR ALTER FUNCTION hikarikit._nayose_loose(@s nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    IF PATINDEX(N'%[ぁ-ヿ]%', @s COLLATE Latin1_General_100_BIN2) = 0 RETURN @s;
    IF DATALENGTH(@s) <= 8000
    BEGIN
        DECLARE @w nvarchar(4000) = @s;
        RETURN (SELECT CAST(STRING_AGG(CAST(COALESCE(m.to_text, c.ch) AS nvarchar(max)), N'') WITHIN GROUP (ORDER BY c.i) AS nvarchar(max))
                  FROM hikarikit._nayose_chars4(@w) c
                  LEFT LOOP JOIN hikarikit.nayose_loose m ON m.ch = c.ch);
    END;
    RETURN (SELECT CAST(STRING_AGG(CAST(COALESCE(m.to_text, c.ch) AS nvarchar(max)), N'') WITHIN GROUP (ORDER BY c.i) AS nvarchar(max))
              FROM hikarikit._nayose_chars(@s) c
              LEFT LOOP JOIN hikarikit.nayose_loose m ON m.ch = c.ch);
END;
GO

-- 全部の段階（flags は 0〜255 であること）。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE
CREATE OR ALTER FUNCTION hikarikit._nayose_normalize(@s nvarchar(max), @flags int) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    IF (@flags & 7) <> 0 SET @s = hikarikit._nayose_ckw(@s, @flags & 7);
    IF (@flags & 32) <> 0 SET @s = hikarikit._nayose_hyphen(@s);
    IF (@flags & 128) <> 0 SET @s = hikarikit._nayose_loose(@s);
    IF (@flags & 64) <> 0 SET @s = hikarikit._nayose_remove(@s, hikarikit._nayose_symbols());
    IF (@flags & 8) <> 0 SET @s = hikarikit._nayose_remove(@s, hikarikit._nayose_spaces());
    IF (@flags & 16) <> 0
        SET @s = TRANSLATE(@s COLLATE Latin1_General_100_BIN2,
                           N'abcdefghijklmnopqrstuvwxyzａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ',
                           N'ABCDEFGHIJKLMNOPQRSTUVWXYZＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺ');
    RETURN @s;
END;
GO

-- ---- 公開の関数 --------------------------------------------------------------------

-- 汎用のそろえ
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_normalize_text(@input nvarchar(max), @flags int) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._nayose_check_flags(@flags);
    RETURN hikarikit._nayose_normalize(@input, @flags);
END;
GO

-- 旧字体・異体字を標準の字に置き換えるだけ
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_standard_kanji(@input nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN hikarikit._nayose_map(@input, 4);
END;
GO

-- 法人格の種類（0=なし）・位置（0=なし 1=前 2=後）・本体。本体は COMPAT・WIDTH・KANJI をかけ前後の空白を取り除いた形。NULL なら 0 行
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_company_parts(@input nvarchar(max))
RETURNS @out TABLE (corp_type int, corp_position int, body nvarchar(max))
AS
BEGIN
    DECLARE @s nvarchar(max), @h nvarchar(40), @t nvarchar(40), @id int, @len int;
    IF @input IS NULL RETURN;
    SET @s = hikarikit._nayose_trim(hikarikit._nayose_normalize(@input, 7));
    SET @h = LEFT(@s, 40);
    SET @t = RIGHT(@s, 40);
    -- 前から先に。いちばん長いもの（同じ長さなら番号の小さい種類）
    SELECT TOP (1) @id = v.id, @len = v.len
      FROM hikarikit.nayose_corp_variant v
     WHERE v.pos IN (N'A', N'F') AND v.c1 = LEFT(@h, 1) AND LEFT(@h, v.len) COLLATE Latin1_General_100_BIN2 = v.norm
     ORDER BY v.len DESC, v.id;
    IF @id IS NOT NULL
    BEGIN
        INSERT INTO @out VALUES (@id, 1, hikarikit._nayose_trim(SUBSTRING(@s, @len + 1, DATALENGTH(@s) / 2)));
        RETURN;
    END;
    SELECT TOP (1) @id = v.id, @len = v.len
      FROM hikarikit.nayose_corp_variant v
     WHERE v.pos IN (N'A', N'B') AND v.cl = RIGHT(@t, 1) AND RIGHT(@t, v.len) COLLATE Latin1_General_100_BIN2 = v.norm
     ORDER BY v.len DESC, v.id;
    IF @id IS NOT NULL
    BEGIN
        INSERT INTO @out VALUES (@id, 2, hikarikit._nayose_trim(LEFT(@s, DATALENGTH(@s) / 2 - @len)));
        RETURN;
    END;
    INSERT INTO @out VALUES (0, 0, @s);
    RETURN;
END;
GO

-- 同じものを「種類|位置|本体」の文字列で（正解表・実行役の取り決めの形）
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_company_parts_text(@input nvarchar(max)) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    RETURN (SELECT CAST(p.corp_type AS nvarchar(10)) + N'|' + CAST(p.corp_position AS nvarchar(10)) + N'|' + p.body
              FROM hikarikit.nayose_nayose_company_parts(@input) p);
END;
GO

-- 会社・法人名。corp_mode 1・2 は法人格を見つけるため先に COMPAT・WIDTH・KANJI をかける
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_normalize_company(@input nvarchar(max), @flags int, @corp_mode int) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int, @type int, @pos int, @body nvarchar(max), @formal nvarchar(40);
    SET @e = hikarikit._nayose_check_flags(@flags);
    IF @corp_mode < 0 OR @corp_mode > 2
    BEGIN
        SET @e = hikarikit._raise(N'INVALID: [HK-COM-0001] corp_mode は 0〜2: ' + CAST(@corp_mode AS nvarchar(20)));
        RETURN NULL;
    END;
    IF @corp_mode = 0 RETURN hikarikit._nayose_normalize(@input, @flags);
    SELECT @type = p.corp_type, @pos = p.corp_position, @body = p.body FROM hikarikit.nayose_nayose_company_parts(@input) p;
    IF @corp_mode = 2 AND @type <> 0
    BEGIN
        SELECT @formal = c.formal FROM hikarikit.nayose_corp c WHERE c.id = @type;
        IF @pos = 1 SET @body = @formal + @body; ELSE SET @body = @body + @formal;
    END;
    RETURN hikarikit._nayose_normalize(@body, @flags);
END;
GO

-- 個人の氏名。前後の空白を取り除いてから normalize_text
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_normalize_person(@input nvarchar(max), @flags int) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._nayose_check_flags(@flags);
    RETURN hikarikit._nayose_normalize(hikarikit._nayose_trim(@input), @flags);
END;
GO

-- 読みのカナ。ひらがな → カタカナを行い、WIDTH を必ず付ける
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_normalize_kana(@input nvarchar(max), @flags int) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._nayose_check_flags(@flags);
    RETURN hikarikit._nayose_normalize(
        TRANSLATE(@input COLLATE Latin1_General_100_BIN2,
                  N'ぁあぃいぅうぇえぉおかがきぎくぐけげこごさざしじすずせぜそぞただちぢっつづてでとどなにぬねのはばぱひびぴふぶぷへべぺほぼぽまみむめもゃやゅゆょよらりるれろゎわゐゑをんゔゕゖゝゞ',
                  N'ァアィイゥウェエォオカガキギクグケゲコゴサザシジスズセゼソゾタダチヂッツヅテデトドナニヌネノハバパヒビピフブプヘベペホボポマミムメモャヤュユョヨラリルレロヮワヰヱヲンヴヵヶヽヾ'),
        @flags | 1);
END;
GO

-- ---- 住所 ----------------------------------------------------------------------------

-- 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ。決められなければ NULL
CREATE OR ALTER FUNCTION hikarikit._nayose_kanji_number(@r nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @i int = 1, @n int = DATALENGTH(@r) / 2, @c nvarchar(1), @u int, @pos bit = 0, @res nvarchar(max) = N'',
            @total int = 0, @cur int = -1, @last int = 10000, @digits nvarchar(10) = N'〇一二三四五六七八九';
    WHILE @i <= @n
    BEGIN
        SET @c = SUBSTRING(@r, @i, 1);
        IF @c COLLATE Latin1_General_100_BIN2 IN (N'十', N'百', N'千') SET @pos = 1;
        SET @i += 1;
    END;
    SET @i = 1;
    IF @pos = 0
    BEGIN
        WHILE @i <= @n
        BEGIN
            SET @res += CAST(CHARINDEX(SUBSTRING(@r, @i, 1) COLLATE Latin1_General_100_BIN2, @digits COLLATE Latin1_General_100_BIN2) - 1 AS nvarchar(2));
            SET @i += 1;
        END;
        RETURN @res;
    END;
    WHILE @i <= @n
    BEGIN
        SET @c = SUBSTRING(@r, @i, 1) COLLATE Latin1_General_100_BIN2;
        SET @u = CASE WHEN @c COLLATE Latin1_General_100_BIN2 = N'十' THEN 10 WHEN @c COLLATE Latin1_General_100_BIN2 = N'百' THEN 100
                      WHEN @c COLLATE Latin1_General_100_BIN2 = N'千' THEN 1000 ELSE 0 END;
        IF @u = 0
        BEGIN
            IF @cur <> -1 RETURN NULL;
            SET @cur = CHARINDEX(@c COLLATE Latin1_General_100_BIN2, @digits COLLATE Latin1_General_100_BIN2) - 1;
        END
        ELSE
        BEGIN
            IF @u >= @last RETURN NULL;
            SET @total += (CASE WHEN @cur = -1 THEN 1 ELSE @cur END) * @u;
            SET @cur = -1;
            SET @last = @u;
        END;
        SET @i += 1;
    END;
    IF @cur <> -1 SET @total += @cur;
    RETURN CAST(@total AS nvarchar(20));
END;
GO

-- 住所 1: 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）。漢数字の並びごとに決まる
CREATE OR ALTER FUNCTION hikarikit._nayose_addr1(@t nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int = DATALENGTH(@t) / 2, @from int = 1, @out nvarchar(max) = N'', @p int, @i int, @j int, @len int,
            @run nvarchar(max), @conv nvarchar(max), @tail nvarchar(3), @an bit, @nx nvarchar(1);
    IF PATINDEX(N'%[〇一二三四五六七八九十百千]%', @t COLLATE Latin1_General_100_BIN2) = 0 RETURN @t;
    WHILE 1 = 1
    BEGIN
        SET @p = PATINDEX(N'%[〇一二三四五六七八九十百千]%', SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @from, @n - @from + 1));
        IF @p = 0 BREAK;
        SET @i = @from + @p - 1;
        SET @p = PATINDEX(N'%[^〇一二三四五六七八九十百千]%', SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @i, @n - @i + 1));
        SET @j = CASE WHEN @p = 0 THEN @n + 1 ELSE @i + @p - 1 END;
        SET @out += SUBSTRING(@t, @from, @i - @from);
        SET @run = SUBSTRING(@t, @i, @j - @i);
        SET @conv = NULL;
        -- 直前が 番の・番地の・丁目の か
        SET @tail = RIGHT(@out, 3);
        SET @len = DATALENGTH(@tail) / 2;
        SET @an = CASE WHEN @len >= 2
                        AND RIGHT(@tail, 1) COLLATE Latin1_General_100_BIN2 IN (N'の', N'ノ', N'之')
                        AND (SUBSTRING(@tail, @len - 1, 1) COLLATE Latin1_General_100_BIN2 = N'番'
                             OR (@len = 3 AND SUBSTRING(@tail, 1, 2) COLLATE Latin1_General_100_BIN2 IN (N'丁目', N'番地')))
                       THEN 1 ELSE 0 END;
        IF @an = 1
            SET @conv = hikarikit._nayose_kanji_number(@run);
        ELSE IF SUBSTRING(@t, @j, 2) COLLATE Latin1_General_100_BIN2 IN (N'丁目', N'番地')
             OR SUBSTRING(@t, @j, 1) COLLATE Latin1_General_100_BIN2 IN (N'号', N'階')
            SET @conv = hikarikit._nayose_kanji_number(@run);
        ELSE IF SUBSTRING(@t, @j, 1) COLLATE Latin1_General_100_BIN2 = N'番'
             AND NOT (@j - @i = 1 AND @run COLLATE Latin1_General_100_BIN2 = N'十')
        BEGIN
            SET @nx = SUBSTRING(@t, @j + 1, 1);
            IF @nx COLLATE Latin1_General_100_BIN2 LIKE N'[0-9〇一二三四五六七八九十百千]'
                SET @conv = hikarikit._nayose_kanji_number(@run);
        END;
        SET @out += COALESCE(@conv, @run);
        SET @from = @j;
    END;
    RETURN @out + SUBSTRING(@t, @from, @n - @from + 1);
END;
GO

-- 住所 2: 数字の直後の 丁目・番地・番 を、次が数字（または の・ノ・之 + 数字）のとき - に。数字 + の・ノ・之 + 数字 も -。
-- 数字の直後の 号 を、文字列の終わり、または直前が「-数字」で次が 室 でないとき取り除く
CREATE OR ALTER FUNCTION hikarikit._nayose_addr2(@t nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int = DATALENGTH(@t) / 2, @from int = 1, @out nvarchar(max) = N'', @p int, @q int, @k int, @ul int,
            @c nvarchar(1), @r nvarchar(max), @np int;
    IF PATINDEX(N'%[0-9][丁番のノ之号]%', @t COLLATE Latin1_General_100_BIN2) = 0 RETURN @t;
    WHILE 1 = 1
    BEGIN
        -- 数字の直後に、丁・番・の・ノ・之・号 のどれかがある場所（数字は @from + @p - 1、その字は @q）
        SET @p = PATINDEX(N'%[0-9][丁番のノ之号]%', SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @from, @n - @from + 1));
        IF @p = 0 BREAK;
        SET @q = @from + @p;
        SET @out += SUBSTRING(@t, @from, @q - @from);
        SET @c = SUBSTRING(@t, @q, 1);
        SET @ul = CASE WHEN SUBSTRING(@t, @q, 2) COLLATE Latin1_General_100_BIN2 IN (N'丁目', N'番地') THEN 2
                       WHEN @c COLLATE Latin1_General_100_BIN2 = N'番' THEN 1 ELSE 0 END;
        IF @ul > 0
        BEGIN
            SET @k = @q + @ul;
            IF @k <= @n AND SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @k, 1) LIKE N'[0-9]'
            BEGIN
                SET @out += N'-';
                SET @from = @k;
                CONTINUE;
            END;
            IF @k + 1 <= @n AND SUBSTRING(@t, @k, 1) COLLATE Latin1_General_100_BIN2 IN (N'の', N'ノ', N'之')
               AND SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @k + 1, 1) LIKE N'[0-9]'
            BEGIN
                SET @out += N'-';
                SET @from = @k + 1;
                CONTINUE;
            END;
        END;
        IF @c COLLATE Latin1_General_100_BIN2 IN (N'の', N'ノ', N'之') AND @q + 1 <= @n
           AND SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @q + 1, 1) LIKE N'[0-9]'
        BEGIN
            SET @out += N'-';
            SET @from = @q + 1;
            CONTINUE;
        END;
        IF @c COLLATE Latin1_General_100_BIN2 = N'号'
        BEGIN
            IF @q = @n
            BEGIN
                SET @from = @q + 1;
                CONTINUE;
            END;
            IF SUBSTRING(@t, @q + 1, 1) COLLATE Latin1_General_100_BIN2 <> N'室'
            BEGIN
                -- 直前が「-数字」か（出力の末尾の数字の並びの前が -）
                SET @r = REVERSE(@out COLLATE Latin1_General_100_BIN2);
                SET @np = PATINDEX(N'%[^0-9]%', @r COLLATE Latin1_General_100_BIN2);
                IF @np > 0 AND SUBSTRING(@r, @np, 1) COLLATE Latin1_General_100_BIN2 = N'-'
                BEGIN
                    SET @from = @q + 1;
                    CONTINUE;
                END;
            END;
        END;
        SET @out += @c;
        SET @from = @q + 1;
    END;
    RETURN @out + SUBSTRING(@t, @from, @n - @from + 1);
END;
GO

-- コードポイントが漢字か（3400〜4DBF・4E00〜9FFF・F900〜FAFF・20000〜2FA1F・々 3005）
CREATE OR ALTER FUNCTION hikarikit._nayose_is_kanji_cp(@v int) RETURNS bit
AS
BEGIN
    RETURN CASE WHEN @v BETWEEN 13312 AND 19903 OR @v BETWEEN 19968 AND 40959 OR @v BETWEEN 63744 AND 64255
                  OR @v BETWEEN 131072 AND 195103 OR @v = 12293 THEN 1 ELSE 0 END;
END;
GO

-- 位置 @e（1 始まり・UTF-16 の単位）で終わる 1 文字が漢字か
CREATE OR ALTER FUNCTION hikarikit._nayose_is_kanji_end(@t nvarchar(max), @e int) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @u int = UNICODE(SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @e, 1)), @h int;
    IF @u BETWEEN 56320 AND 57343 AND @e > 1
    BEGIN
        SET @h = UNICODE(SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @e - 1, 1));
        IF @h BETWEEN 55296 AND 56319 RETURN hikarikit._nayose_is_kanji_cp(65536 + (@h - 55296) * 1024 + (@u - 56320));
    END;
    RETURN hikarikit._nayose_is_kanji_cp(@u);
END;
GO

-- 位置 @b（1 始まり・UTF-16 の単位）から始まる 1 文字が漢字か（@n は文字列の単位数）
CREATE OR ALTER FUNCTION hikarikit._nayose_is_kanji_start(@t nvarchar(max), @b int, @n int) RETURNS bit
WITH INLINE = OFF
AS
BEGIN
    DECLARE @u int = UNICODE(SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @b, 1)), @l int;
    IF @u BETWEEN 55296 AND 56319 AND @b < @n
    BEGIN
        SET @l = UNICODE(SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @b + 1, 1));
        IF @l BETWEEN 56320 AND 57343 RETURN hikarikit._nayose_is_kanji_cp(65536 + (@u - 55296) * 1024 + (@l - 56320));
    END;
    RETURN hikarikit._nayose_is_kanji_cp(@u);
END;
GO

-- 住所 3: ヶ・ゖ → ケ、が（前後が漢字）→ ケ、の・ノ・之（前後が漢字）→ ノ。1 字を 1 字に置き換えるだけ（位置は動かない）。
-- 前後の字は置き換える前の文字列で見る
CREATE OR ALTER FUNCTION hikarikit._nayose_addr3(@t nvarchar(max)) RETURNS nvarchar(max)
WITH INLINE = OFF
AS
BEGIN
    DECLARE @n int = DATALENGTH(@t) / 2, @from int = 1, @o nvarchar(max) = @t, @p int, @c nvarchar(1), @r nvarchar(1);
    IF PATINDEX(N'%[ヶゖがのノ之]%', @t COLLATE Latin1_General_100_BIN2) = 0 RETURN @t;
    WHILE 1 = 1
    BEGIN
        SET @p = PATINDEX(N'%[ヶゖがのノ之]%', SUBSTRING(@t COLLATE Latin1_General_100_BIN2, @from, @n - @from + 1));
        IF @p = 0 BREAK;
        SET @p = @from + @p - 1;
        SET @from = @p + 1;
        SET @c = SUBSTRING(@t, @p, 1);
        SET @r = NULL;
        IF @c COLLATE Latin1_General_100_BIN2 IN (N'ヶ', N'ゖ')
            SET @r = N'ケ';
        ELSE IF @p > 1 AND @p < @n AND hikarikit._nayose_is_kanji_end(@t, @p - 1) = 1 AND hikarikit._nayose_is_kanji_start(@t, @p + 1, @n) = 1
            SET @r = CASE WHEN @c COLLATE Latin1_General_100_BIN2 = N'が' THEN N'ケ' ELSE N'ノ' END;
        IF @r IS NOT NULL SET @o = STUFF(@o, @p, 1, @r);
    END;
    RETURN @o;
END;
GO

-- 住所。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、漢数字・丁目番地号・ヶ・ノ をそろえる
CREATE OR ALTER FUNCTION hikarikit.nayose_nayose_normalize_address(@input nvarchar(max), @flags int) RETURNS nvarchar(max)
WITH RETURNS NULL ON NULL INPUT, INLINE = OFF
AS
BEGIN
    DECLARE @e int;
    SET @e = hikarikit._nayose_check_flags(@flags);
    RETURN hikarikit._nayose_addr3(hikarikit._nayose_addr2(hikarikit._nayose_addr1(hikarikit._nayose_normalize(@input, @flags | 35))));
END;
GO

-- ==== 90_data_number.sql ====
-- JP Hikari Kit SQL 版（SQL Server・番号モジュール）: 埋め込みデータ（市外局番の規則）
-- tools/sql/gen_sqlserver.py で生成。手で編集しない。
-- 元データ: data/phone_area_rules.tsv（総務省「電気通信番号指定状況」）
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE FROM hikarikit.phone_area_rule;
INSERT INTO hikarikit.phone_area_rule (prefix, area_length) VALUES
  (N'011', 3),
  (N'0123', 4),
  (N'0124', 4),
  (N'0125', 4),
  (N'01262', 4),
  (N'01263', 4),
  (N'01264', 4),
  (N'01265', 4),
  (N'01266', 4),
  (N'01267', 5),
  (N'0133', 4),
  (N'0134', 4),
  (N'0135', 4),
  (N'0136', 4),
  (N'01372', 5),
  (N'01374', 5),
  (N'01375', 4),
  (N'01376', 4),
  (N'01377', 5),
  (N'01378', 4),
  (N'0138', 4),
  (N'01392', 5),
  (N'01393', 4),
  (N'01394', 4),
  (N'01395', 4),
  (N'01396', 4),
  (N'01397', 5),
  (N'01398', 5),
  (N'0142', 4),
  (N'0143', 4),
  (N'0144', 4),
  (N'01452', 4),
  (N'01453', 4),
  (N'01454', 4),
  (N'01455', 4),
  (N'01456', 5),
  (N'01457', 5),
  (N'01462', 4),
  (N'01463', 4),
  (N'01464', 4),
  (N'01465', 4),
  (N'01466', 5),
  (N'0152', 4),
  (N'0153', 4),
  (N'01541', 3),
  (N'01542', 4),
  (N'01543', 4),
  (N'01544', 4),
  (N'01545', 4),
  (N'01546', 4),
  (N'01547', 5),
  (N'01548', 3),
  (N'01549', 4),
  (N'01551', 3),
  (N'01552', 4),
  (N'01553', 4),
  (N'01554', 4),
  (N'01555', 4),
  (N'01556', 4),
  (N'01557', 3),
  (N'01558', 5),
  (N'01559', 4),
  (N'01562', 4),
  (N'01563', 4),
  (N'01564', 5),
  (N'01566', 4),
  (N'01567', 4),
  (N'0157', 4),
  (N'01582', 4),
  (N'01583', 4),
  (N'01584', 4),
  (N'01585', 4),
  (N'01586', 5),
  (N'01587', 5),
  (N'01588', 4),
  (N'01589', 4),
  (N'0162', 4),
  (N'01632', 5),
  (N'01634', 5),
  (N'01635', 5),
  (N'01636', 4),
  (N'01637', 4),
  (N'01638', 4),
  (N'01639', 4),
  (N'01642', 4),
  (N'01643', 4),
  (N'01644', 4),
  (N'01645', 4),
  (N'01646', 4),
  (N'01647', 4),
  (N'01648', 5),
  (N'01652', 4),
  (N'01653', 4),
  (N'01654', 5),
  (N'01655', 5),
  (N'01656', 5),
  (N'01658', 5),
  (N'0166', 4),
  (N'0167', 4),
  (N'0172', 4),
  (N'0173', 4),
  (N'0174', 4),
  (N'0175', 4),
  (N'0176', 4),
  (N'0177', 3),
  (N'0178', 4),
  (N'0179', 4),
  (N'0182', 4),
  (N'0183', 4),
  (N'0184', 4),
  (N'0185', 4),
  (N'0186', 4),
  (N'0187', 4),
  (N'0188', 3),
  (N'0191', 4),
  (N'0192', 4),
  (N'0193', 4),
  (N'0194', 4),
  (N'0195', 4),
  (N'0196', 3),
  (N'0197', 4),
  (N'0198', 4),
  (N'0199', 3),
  (N'0220', 4),
  (N'0222', 3),
  (N'02230', 3),
  (N'02232', 4),
  (N'02233', 4),
  (N'02234', 3),
  (N'02235', 3),
  (N'02236', 3),
  (N'02237', 3),
  (N'02238', 3),
  (N'02239', 3),
  (N'0224', 4),
  (N'0225', 4),
  (N'0226', 4),
  (N'0227', 3),
  (N'0228', 4),
  (N'0229', 4),
  (N'0233', 4),
  (N'0234', 4),
  (N'0235', 4),
  (N'0236', 3),
  (N'0237', 4),
  (N'0238', 4),
  (N'0240', 4),
  (N'0241', 4),
  (N'0242', 4),
  (N'0243', 4),
  (N'0244', 4),
  (N'0245', 3),
  (N'0246', 4),
  (N'0247', 4),
  (N'0248', 4),
  (N'0249', 3),
  (N'0250', 4),
  (N'0252', 3),
  (N'0253', 3),
  (N'0254', 4),
  (N'02550', 3),
  (N'02551', 3),
  (N'02552', 3),
  (N'02553', 3),
  (N'02554', 3),
  (N'02555', 3),
  (N'02556', 3),
  (N'02557', 4),
  (N'02558', 4),
  (N'02559', 3),
  (N'02560', 3),
  (N'02562', 4),
  (N'02563', 4),
  (N'02564', 4),
  (N'02565', 4),
  (N'02566', 4),
  (N'02567', 4),
  (N'02568', 4),
  (N'02569', 4),
  (N'02570', 3),
  (N'02571', 3),
  (N'02572', 4),
  (N'02573', 4),
  (N'02574', 4),
  (N'02575', 3),
  (N'02576', 3),
  (N'02577', 3),
  (N'02578', 3),
  (N'02579', 3),
  (N'02580', 3),
  (N'02582', 4),
  (N'02583', 4),
  (N'02584', 4),
  (N'02585', 4),
  (N'02586', 4),
  (N'02587', 4),
  (N'02588', 4),
  (N'02589', 4),
  (N'0259', 4),
  (N'0260', 4);
INSERT INTO hikarikit.phone_area_rule (prefix, area_length) VALUES
  (N'0261', 4),
  (N'0262', 3),
  (N'0263', 4),
  (N'02640', 3),
  (N'02642', 4),
  (N'02643', 4),
  (N'02644', 4),
  (N'02645', 4),
  (N'02646', 3),
  (N'02647', 3),
  (N'02648', 3),
  (N'02649', 3),
  (N'0265', 4),
  (N'0266', 4),
  (N'0267', 4),
  (N'0268', 4),
  (N'0269', 4),
  (N'0270', 4),
  (N'0272', 3),
  (N'0273', 3),
  (N'0274', 4),
  (N'0276', 4),
  (N'0277', 4),
  (N'02780', 3),
  (N'02782', 4),
  (N'02783', 4),
  (N'02784', 4),
  (N'02785', 4),
  (N'02786', 4),
  (N'02787', 4),
  (N'02788', 3),
  (N'02789', 3),
  (N'0279', 4),
  (N'0280', 4),
  (N'0282', 4),
  (N'02830', 3),
  (N'02832', 4),
  (N'02833', 3),
  (N'02834', 3),
  (N'02835', 4),
  (N'02836', 4),
  (N'02837', 4),
  (N'02838', 4),
  (N'02839', 4),
  (N'0284', 4),
  (N'0285', 4),
  (N'0286', 3),
  (N'0287', 4),
  (N'0288', 4),
  (N'02890', 3),
  (N'02892', 3),
  (N'02893', 3),
  (N'02894', 3),
  (N'02895', 3),
  (N'02896', 4),
  (N'02897', 4),
  (N'02898', 4),
  (N'02899', 4),
  (N'0291', 4),
  (N'0292', 3),
  (N'02930', 3),
  (N'02932', 4),
  (N'02933', 4),
  (N'02934', 4),
  (N'02935', 3),
  (N'02936', 3),
  (N'02937', 3),
  (N'02938', 3),
  (N'02939', 3),
  (N'0294', 4),
  (N'0295', 4),
  (N'0296', 4),
  (N'0297', 4),
  (N'0298', 3),
  (N'0299', 4),
  (N'03', 2),
  (N'0420', 2),
  (N'04220', 3),
  (N'04222', 4),
  (N'04223', 4),
  (N'04224', 4),
  (N'04225', 4),
  (N'04226', 4),
  (N'04227', 4),
  (N'04228', 4),
  (N'04229', 4),
  (N'0423', 3),
  (N'0424', 3),
  (N'0425', 3),
  (N'0426', 3),
  (N'0427', 3),
  (N'04280', 3),
  (N'04281', 3),
  (N'04282', 4),
  (N'04283', 4),
  (N'04284', 3),
  (N'04285', 3),
  (N'04286', 3),
  (N'04287', 4),
  (N'04288', 4),
  (N'04289', 4),
  (N'04290', 2),
  (N'04291', 3),
  (N'04292', 2),
  (N'04293', 2),
  (N'04294', 2),
  (N'04295', 2),
  (N'04296', 2),
  (N'04297', 3),
  (N'04298', 3),
  (N'04299', 2),
  (N'0432', 3),
  (N'0433', 3),
  (N'0434', 3),
  (N'0436', 4),
  (N'0438', 4),
  (N'0439', 4),
  (N'044', 3),
  (N'045', 3),
  (N'0460', 4),
  (N'0462', 3),
  (N'0463', 4),
  (N'0464', 3),
  (N'0465', 4),
  (N'0466', 4),
  (N'0467', 4),
  (N'0468', 3),
  (N'04700', 2),
  (N'04702', 4),
  (N'04703', 4),
  (N'04704', 4),
  (N'04705', 4),
  (N'04706', 4),
  (N'04707', 4),
  (N'04708', 4),
  (N'04709', 2),
  (N'0471', 2),
  (N'0473', 3),
  (N'0474', 3),
  (N'0475', 4),
  (N'0476', 4),
  (N'0477', 3),
  (N'0478', 4),
  (N'0479', 4),
  (N'0480', 4),
  (N'0482', 3),
  (N'0484', 3),
  (N'0485', 3),
  (N'0486', 3),
  (N'0487', 3),
  (N'0488', 3),
  (N'0489', 3),
  (N'0492', 3),
  (N'0493', 4),
  (N'0494', 4),
  (N'0495', 4),
  (N'0499', 5),
  (N'052', 3),
  (N'0531', 4),
  (N'0532', 4),
  (N'0533', 4),
  (N'0534', 3),
  (N'0535', 3),
  (N'0536', 4),
  (N'0537', 4),
  (N'0538', 4),
  (N'05392', 3),
  (N'05393', 3),
  (N'05394', 3),
  (N'05395', 3),
  (N'053960', 4),
  (N'053961', 4),
  (N'053962', 4),
  (N'053963', 4),
  (N'053964', 3),
  (N'053965', 3),
  (N'053966', 3),
  (N'053967', 3),
  (N'053968', 3),
  (N'053969', 3),
  (N'053970', 3),
  (N'053971', 3),
  (N'053972', 3),
  (N'053973', 3),
  (N'053974', 4),
  (N'053975', 3),
  (N'053976', 3),
  (N'053977', 4),
  (N'053978', 3),
  (N'053979', 3),
  (N'05398', 3),
  (N'05399', 4),
  (N'0542', 3),
  (N'0543', 3),
  (N'0544', 4),
  (N'0545', 4),
  (N'0546', 3),
  (N'0547', 4),
  (N'0548', 4),
  (N'0549', 3);
INSERT INTO hikarikit.phone_area_rule (prefix, area_length) VALUES
  (N'0550', 4),
  (N'0551', 4),
  (N'0552', 3),
  (N'0553', 4),
  (N'0554', 4),
  (N'0555', 4),
  (N'0556', 4),
  (N'0557', 4),
  (N'0558', 4),
  (N'0559', 3),
  (N'056', 4),
  (N'0572', 4),
  (N'0573', 4),
  (N'0574', 4),
  (N'0575', 4),
  (N'05762', 4),
  (N'05763', 4),
  (N'05764', 4),
  (N'05765', 4),
  (N'05766', 4),
  (N'05767', 4),
  (N'05768', 4),
  (N'05769', 5),
  (N'0577', 4),
  (N'0578', 4),
  (N'0581', 4),
  (N'0582', 3),
  (N'0583', 3),
  (N'0584', 4),
  (N'0585', 4),
  (N'0586', 4),
  (N'0587', 4),
  (N'0592', 3),
  (N'0593', 3),
  (N'0594', 4),
  (N'0595', 4),
  (N'0596', 4),
  (N'05972', 4),
  (N'05973', 4),
  (N'05974', 4),
  (N'05977', 4),
  (N'05978', 4),
  (N'059790', 4),
  (N'059792', 5),
  (N'059793', 5),
  (N'059794', 5),
  (N'059795', 5),
  (N'059796', 5),
  (N'059797', 4),
  (N'059798', 4),
  (N'059799', 5),
  (N'0598', 4),
  (N'05992', 4),
  (N'05993', 4),
  (N'05994', 4),
  (N'05995', 4),
  (N'05996', 4),
  (N'05997', 4),
  (N'05998', 4),
  (N'05999', 3),
  (N'06', 2),
  (N'0721', 4),
  (N'0722', 3),
  (N'0723', 3),
  (N'0724', 3),
  (N'0725', 4),
  (N'0726', 3),
  (N'0727', 3),
  (N'0728', 3),
  (N'0729', 3),
  (N'0734', 3),
  (N'0735', 4),
  (N'0736', 4),
  (N'0737', 4),
  (N'0738', 4),
  (N'0739', 4),
  (N'0740', 4),
  (N'0742', 4),
  (N'0743', 4),
  (N'0744', 4),
  (N'0745', 4),
  (N'07463', 4),
  (N'07464', 4),
  (N'07465', 4),
  (N'07466', 4),
  (N'07468', 5),
  (N'0747', 4),
  (N'0748', 4),
  (N'0749', 4),
  (N'075', 3),
  (N'0761', 4),
  (N'0762', 3),
  (N'0763', 4),
  (N'0764', 3),
  (N'0765', 4),
  (N'0766', 4),
  (N'0767', 4),
  (N'0768', 4),
  (N'0770', 4),
  (N'0771', 4),
  (N'0772', 4),
  (N'0773', 4),
  (N'0774', 4),
  (N'0775', 3),
  (N'0776', 4),
  (N'0778', 4),
  (N'0779', 4),
  (N'078', 3),
  (N'0790', 4),
  (N'0791', 4),
  (N'0792', 3),
  (N'0793', 3),
  (N'07940', 3),
  (N'07942', 3),
  (N'07943', 3),
  (N'07944', 3),
  (N'07945', 3),
  (N'07946', 4),
  (N'07947', 4),
  (N'07948', 4),
  (N'07949', 3),
  (N'07950', 3),
  (N'07952', 4),
  (N'07953', 4),
  (N'07954', 4),
  (N'07955', 3),
  (N'07956', 3),
  (N'07957', 4),
  (N'07958', 4),
  (N'07959', 3),
  (N'07960', 3),
  (N'07962', 4),
  (N'07963', 4),
  (N'07964', 4),
  (N'07965', 4),
  (N'07966', 3),
  (N'07967', 3),
  (N'07968', 4),
  (N'07969', 4),
  (N'0797', 4),
  (N'0798', 4),
  (N'0799', 4),
  (N'0820', 4),
  (N'0822', 3),
  (N'0823', 4),
  (N'08240', 3),
  (N'08242', 3),
  (N'08243', 3),
  (N'08244', 4),
  (N'08245', 4),
  (N'08246', 4),
  (N'08247', 4),
  (N'08248', 4),
  (N'08249', 3),
  (N'0825', 3),
  (N'0826', 4),
  (N'0827', 4),
  (N'0828', 3),
  (N'08290', 3),
  (N'082920', 4),
  (N'082921', 3),
  (N'082922', 3),
  (N'082923', 3),
  (N'082924', 3),
  (N'082925', 3),
  (N'082926', 3),
  (N'082927', 3),
  (N'082928', 3),
  (N'082929', 3),
  (N'08293', 4),
  (N'082940', 4),
  (N'082941', 3),
  (N'082942', 3),
  (N'082943', 3),
  (N'082944', 4),
  (N'082945', 4),
  (N'082946', 4),
  (N'082947', 4),
  (N'082948', 4),
  (N'082949', 4),
  (N'08295', 4),
  (N'08296', 3),
  (N'08297', 4),
  (N'08298', 4),
  (N'08299', 3),
  (N'0832', 3),
  (N'0833', 4),
  (N'0834', 4),
  (N'0835', 4),
  (N'08360', 3),
  (N'08362', 4),
  (N'08363', 4),
  (N'08364', 4),
  (N'08365', 4),
  (N'08366', 4),
  (N'08367', 4),
  (N'08368', 4),
  (N'08369', 4),
  (N'08372', 4),
  (N'08373', 4);
INSERT INTO hikarikit.phone_area_rule (prefix, area_length) VALUES
  (N'08374', 4),
  (N'08375', 4),
  (N'083760', 4),
  (N'083761', 4),
  (N'083762', 4),
  (N'083763', 4),
  (N'083764', 4),
  (N'083765', 4),
  (N'083766', 3),
  (N'083767', 3),
  (N'083768', 3),
  (N'083769', 4),
  (N'08377', 3),
  (N'08378', 3),
  (N'08382', 4),
  (N'08383', 4),
  (N'08384', 4),
  (N'08385', 4),
  (N'08387', 5),
  (N'08388', 5),
  (N'08390', 3),
  (N'08391', 3),
  (N'08392', 3),
  (N'08393', 3),
  (N'08394', 3),
  (N'08395', 3),
  (N'083960', 3),
  (N'083962', 5),
  (N'083963', 3),
  (N'083964', 5),
  (N'083965', 5),
  (N'083966', 3),
  (N'083967', 5),
  (N'083968', 5),
  (N'083969', 5),
  (N'08397', 3),
  (N'08398', 3),
  (N'08399', 3),
  (N'0845', 4),
  (N'0846', 4),
  (N'08472', 4),
  (N'08473', 4),
  (N'08474', 4),
  (N'08475', 4),
  (N'08476', 4),
  (N'08477', 5),
  (N'08478', 4),
  (N'08479', 4),
  (N'0848', 4),
  (N'0849', 3),
  (N'0851', 5),
  (N'0852', 4),
  (N'0853', 4),
  (N'0854', 4),
  (N'0855', 4),
  (N'0856', 4),
  (N'0857', 4),
  (N'0858', 4),
  (N'0859', 4),
  (N'0862', 3),
  (N'08632', 4),
  (N'08633', 4),
  (N'08634', 4),
  (N'08635', 4),
  (N'086362', 3),
  (N'086363', 3),
  (N'086364', 3),
  (N'086365', 3),
  (N'086366', 4),
  (N'086367', 3),
  (N'086368', 3),
  (N'086369', 3),
  (N'08637', 4),
  (N'08638', 4),
  (N'0864', 3),
  (N'08652', 3),
  (N'08654', 4),
  (N'086550', 4),
  (N'086551', 4),
  (N'086552', 3),
  (N'086553', 3),
  (N'086554', 4),
  (N'086555', 4),
  (N'086556', 4),
  (N'086557', 4),
  (N'086558', 4),
  (N'086559', 4),
  (N'08656', 4),
  (N'08657', 4),
  (N'08660', 3),
  (N'08662', 4),
  (N'08663', 4),
  (N'08664', 4),
  (N'08665', 4),
  (N'08666', 4),
  (N'08667', 4),
  (N'08668', 4),
  (N'086690', 4),
  (N'086691', 3),
  (N'086692', 4),
  (N'086693', 4),
  (N'086694', 4),
  (N'086695', 4),
  (N'086696', 4),
  (N'086697', 3),
  (N'086698', 3),
  (N'086699', 4),
  (N'086720', 4),
  (N'086721', 4),
  (N'086722', 3),
  (N'086723', 3),
  (N'086724', 3),
  (N'086725', 4),
  (N'086726', 3),
  (N'086727', 4),
  (N'086728', 3),
  (N'086729', 4),
  (N'086730', 4),
  (N'086731', 4),
  (N'086732', 4),
  (N'086733', 4),
  (N'086734', 4),
  (N'086735', 4),
  (N'086736', 4),
  (N'086737', 3),
  (N'086738', 3),
  (N'086739', 4),
  (N'08674', 4),
  (N'08675', 4),
  (N'08676', 4),
  (N'08677', 4),
  (N'08678', 4),
  (N'08679', 4),
  (N'08680', 3),
  (N'08682', 4),
  (N'08683', 4),
  (N'08684', 4),
  (N'08685', 4),
  (N'08686', 4),
  (N'08687', 4),
  (N'08688', 4),
  (N'08689', 3),
  (N'08690', 3),
  (N'08692', 4),
  (N'08693', 4),
  (N'08694', 3),
  (N'08695', 3),
  (N'08696', 4),
  (N'08697', 4),
  (N'08698', 4),
  (N'086992', 4),
  (N'086993', 4),
  (N'086994', 3),
  (N'086995', 3),
  (N'086996', 3),
  (N'086997', 3),
  (N'086998', 3),
  (N'086999', 3),
  (N'0875', 4),
  (N'0877', 4),
  (N'0878', 3),
  (N'0879', 4),
  (N'0880', 4),
  (N'0883', 4),
  (N'0884', 4),
  (N'0885', 4),
  (N'0886', 3),
  (N'0887', 4),
  (N'0888', 3),
  (N'0889', 4),
  (N'0892', 4),
  (N'0893', 4),
  (N'0894', 4),
  (N'0895', 4),
  (N'0896', 4),
  (N'0897', 4),
  (N'0898', 4),
  (N'0899', 3),
  (N'0920', 4),
  (N'0922', 3),
  (N'0923', 3),
  (N'0924', 3),
  (N'0925', 3),
  (N'0926', 3),
  (N'0927', 3),
  (N'0928', 3),
  (N'0929', 3),
  (N'0930', 4),
  (N'0932', 3),
  (N'0933', 3),
  (N'0934', 3),
  (N'0935', 3),
  (N'0936', 3),
  (N'0937', 3),
  (N'0938', 3),
  (N'0939', 3),
  (N'094', 4),
  (N'0950', 4),
  (N'0952', 4),
  (N'0954', 4);
INSERT INTO hikarikit.phone_area_rule (prefix, area_length) VALUES
  (N'0955', 4),
  (N'0956', 4),
  (N'0957', 4),
  (N'0958', 3),
  (N'0959', 4),
  (N'0962', 3),
  (N'0963', 3),
  (N'0964', 4),
  (N'0965', 4),
  (N'0966', 4),
  (N'0967', 4),
  (N'0968', 4),
  (N'0969', 4),
  (N'0972', 4),
  (N'0973', 4),
  (N'0974', 4),
  (N'0975', 3),
  (N'0977', 4),
  (N'0978', 4),
  (N'0979', 4),
  (N'09802', 5),
  (N'09803', 4),
  (N'09804', 4),
  (N'09805', 4),
  (N'09806', 4),
  (N'09807', 4),
  (N'09808', 4),
  (N'09809', 4),
  (N'0982', 4),
  (N'0983', 4),
  (N'0984', 4),
  (N'0985', 4),
  (N'0986', 4),
  (N'0987', 4),
  (N'0988', 3),
  (N'0989', 3),
  (N'0991', 5),
  (N'0992', 3),
  (N'09932', 4),
  (N'099330', 4),
  (N'099331', 3),
  (N'099332', 4),
  (N'099333', 4),
  (N'099334', 4),
  (N'099335', 4),
  (N'099336', 4),
  (N'099337', 4),
  (N'099338', 4),
  (N'099339', 4),
  (N'099340', 4),
  (N'099341', 4),
  (N'099342', 4),
  (N'099343', 3),
  (N'099344', 4),
  (N'099345', 3),
  (N'099346', 4),
  (N'099347', 3),
  (N'099348', 4),
  (N'099349', 4),
  (N'09935', 4),
  (N'09936', 4),
  (N'09937', 4),
  (N'09938', 4),
  (N'09940', 3),
  (N'09942', 4),
  (N'09943', 4),
  (N'09944', 4),
  (N'09945', 4),
  (N'09946', 4),
  (N'09947', 3),
  (N'09948', 3),
  (N'09949', 4),
  (N'0995', 4),
  (N'09962', 4),
  (N'09963', 4),
  (N'09964', 4),
  (N'09965', 4),
  (N'09966', 4),
  (N'09967', 4),
  (N'09968', 4),
  (N'09969', 5),
  (N'0997', 4),
  (N'0998', 3);
GO

-- ==== 91_data_text.sql ====
-- JP Hikari Kit SQL 版（SQL Server・文字モジュール）: 埋め込みデータ（CP932 の表・口座名義の略語）
-- tools/sql/gen_sqlserver.py で生成。手で編集しない。
-- 元データ: data/cp932_bmp.b64・Zengin の略語表
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE FROM hikarikit.cp932_bitmap;
INSERT INTO hikarikit.cp932_bitmap (id, bits) VALUES (1, 0x);
UPDATE hikarikit.cp932_bitmap SET bits = bits + CAST(0xffffffffffffffffffffffffffffffff0000000080015300000080000000800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000fefffb03fefffb030000000000000200ffffffffffffffff020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000213363000d08000000000000000000000000000000000000000000000000080040000208000000000000ff03ff0300000f000000000000001400000000008d0902e4a15f302000000400c30c0000cc0000002000008000000000000000000000040000000000000000000000000000000000000000000000000000000000000000000000000000000000ffff0f00000000000000000000000000000000000f9099393999999904080000000000000000000003000c30c0c800000080000060000000000000000500000000a4000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000efff3fa000000000feffffffffffffffffff0f78feffffffffffffffffff7f7800000000000000000000000000000000000000000000000000000000000000000000000000000602000000000000000000000000f0010000000000000000000008201001cc084008002682000000007800c00070020000001020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000 AS varbinary(max)) WHERE id = 1;
UPDATE hikarikit.cp932_bitmap SET bits = bits + CAST(0x000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000008b6ff3434225469b2ce8e0e304000a40655f36db77794904d7ecf0e33a60c5180be6033400805137c8e0eb7e0082699848ad562d03e860801c6693ad3ac068c560aa56c67e3f4002cd83611420107521212012070030bc4024a66245a860300a170274850204849cfb7f1514347fe21165b6ef22751fff60703a4038c3366367d94db220b046c90f98bc504838863fa08823169849be3252ab22a4ebdd002cc7e7a1e1261b840a8feb279e5541c2bf891400488561634d080c7fd0aa3effcf051aff03a8417a407b454702800005eb3851dc0510349b0c7197030001666304a4d080510000c00a437190c83008000058d90e00f7805f4100b0001094180080624002d0090082560104500108101d1005c1841000254050100f418a4d09400da619ab4c91c021810985c4030272060080040b08001d140900c9495c9009009016650c202212843324030c9647040a2542280088d000490c4fa214aad330d8873e048e611fa47e864190c3bb2dad5718211e24482a3811044e400a1b16600d40880a0202952182601043020004441400800000040c00000070061ac1004a02000c001a4000041445402900f3bd780a2b05a9bba0bf7c407983fd121de9f65b69c5f6ef4a44152102ff63ed2b4033d0420200101300421bca5da000000203a7612c8048f28f8402000004580d1000b24800941801200450803700324d68ea49be684c18422e20a8c921b950b0801e007cff9a84e014c128e0010e8749ac0f13dbdd1abefb89e2a2b2512255ca32c63e8b92bf1d8f43036798322830c073110823a900c0653ae38f02044e2c25a63dbfa1003a3ed48cc9067c31e0002ad58b01df0e4be3228c831191f0947d28a7acc9fb4084445307905a4444c83f01004800d4f501775fec42c41d89836b2849094142d21d06fe594018223ae4b79f3b03f0eac086130282808900e400b2a110804bc40c09d34489af1f34485982450c0a42700440a0c81040315044044000018182400508012c64306a051aa6601405cf90566421000031189cf0cb20e1e2634c10b5018c53839ab2b881327a98840ae733020ccdd638d0b1e172981e8a84e2f4c359049a43c223454814d3920240364102bdff09ebf0e8c07dd2a542c24bd27fa4afd0a01aa1344782d80b53c41b6594d23ac81e00c840060e14335f611fb28800d0c02aa098a8c5a16b1650afb4858bc0040633f9041e6e0551a20004387607edb87306443219814016c88a7c0963842904aa241c9cca0e4e6127d009008346080cc1116081100d5408090e000acc1405000c300444a08b0084678852198a5e86188b592e6041108cbe9c61685c890098080000819a08180090c10740a1f405850d644e314d0e06480aff3216a82e2e850b00101884ca200e6c693200001658d69003a051681a00902411e1982643525dae1fa00f28aefbfa00570864409980c844c0059041b12484c4a4341a3a60009094c146823a000d1806c12200109950e01115574182001a042a024f00308913d86a44a28a22edc011054000100201088801312046040200f8080f008900a2000002221082101642004010c0526012f452002010853082001102420a43b580e17020da40200108003565fcc11904ab8602146287004400859046425c40850a073280330004c0b830ced0c030c080000805a50d900a400000020c280567444029642241e802000064467c84020020de1d864940080a00c08400012000841010cd42c7013a702ad568998f1d50be123ef5aed981c4ce122428082e73ac24344b0c021dd4022a008097001108c41144118617457ddd49495e404091874c25c4d8ba441449921b00c871028015c100000c6a0900c200480240213049ba8020801cace2081004103400e30014842040002010981414c270aa0488862054620c13048091102082400602401c01548303e9e42521808433e41028c04409e6030a2681da12010801699097014086f84de281000e0a51a61a01ec8100c64184b8ad2eb6efac4187548d024b6111680260bb5720a0503304c0a8b4f702241201d39a00207122c80081209e808a0c80e109b05181311028400e2aa589b6690e62254444d18580544d752cb11f07d82d867cd941584e416e220082089e0df8b7ed808c667513931408320e04c84e48a66e4a2c7466c02601ba0cd75d180000000000000000000000000000000000004005a0703381814fa503ec5510641ac3442362143400430a091a AS varbinary(max)) WHERE id = 1;
UPDATE hikarikit.cp932_bitmap SET bits = bits + CAST(0x7b18a513020148a8400444c50681dde2f01a482d26b616045850406e32801231e407000c08820a4240483b80604813870d852834190329e545230a87a925185ca677c5d9005ee803810000a754cdc641002804a260b80a2b20009edaea081a0e7e42c01108897603218605010400a898a04648c4050d2220a2544891018ad7289878080005162231404380084efaa206140811920220149b522e4316005010904100ba85423020200b4fa807082f80409105931a50df010602a221303006804ec40cc80404a00180006031d48008020a001c2800188e4100d06a10ca10f2004b4d27061520029088005aa88249455081042000800488082cd10805000180c44aa0e062008e00420a55308c6a0e09a5e00629c4421448b3803e8030b302013c7394140d70200c40091a3040c051a494c0ca8dc805c2960ca401000434c80010010d55cda92824da1c420137484d7a0f12b4322a45fb3105d294b844dcd768ca459750d12e4319084202d2489d409897a009544d06000000000000000000000000000000000000808442552104061c00172476106187ffddb99f650a5c5d24113cb0ad5d000000000000000000d028db002204000208010844049840ac0a8d2890008701e0000431009417218219005410b22c1a02029c034060bd04880c08007928163cba408608cb747280901e000000000000d888e1879c3440120464ae91276be8fbe68f406653a6ee7f53abe3e4b59f86020048852201024400481621a0200400240280200500007e54012c16ac01842a8510148c3005c3fbc3fdfa6060904064334000129096314b834ed400824129016a1d802080020080ad0291260c9f448001676fd9240c1029d018015021500010d004907001024801c36132010001880019070208620532010e4c0504a1f002000000000000000000000000000000000000000000000000000000000080008d8e5e03bd21045a88347011260000000000001002c5048815b801f87c14ed2560edb03b8985d71bf37a621a0c0dc50ad1e54a5290040d6b5ca36652572b121672a80111492918004809081000606c886e918f051230903940f8b049a0881b0000000000008542005800009804ea147028161d6193510060241aa700000000000000c04320711810720127a90460068922c00c02000981402d60a08c340e0000000000000021011111801ad34cec920840000085acc706183ee012050080340008c0ce80016d120a418656081e01270051373d0832e0054ec001840481004001000000000000000000000000a01a5900c8432488481d00c8520103721398050480820004108a140d5680080240a004270000004e0000000000000000000020a30219aea0602600df10f0177b2181d03a804128000310004800cc1480cf14c4000020203001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000 AS varbinary(max)) WHERE id = 1;
UPDATE hikarikit.cp932_bitmap SET bits = bits + CAST(0x00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000002000000000000000000000000000000000000000000100000000000c0ffffff3f00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000feffffffffffffffffffff7ffeffffffffffffff00000000000000003f000000 AS varbinary(max)) WHERE id = 1;
GO

DELETE FROM hikarikit.zengin_abbreviation;
INSERT INTO hikarikit.zengin_abbreviation (ord, category, name, kana)
SELECT v.ord, v.category, v.name, hikarikit._zengin_convert(v.kana, 0, 0)
  FROM (VALUES
    (1, N'C', N'株式会社', N'カ'),
    (2, N'C', N'有限会社', N'ユ'),
    (3, N'C', N'合名会社', N'メ'),
    (4, N'C', N'合資会社', N'シ'),
    (5, N'C', N'合同会社', N'ド'),
    (6, N'C', N'医療法人', N'イ'),
    (7, N'C', N'医療法人社団', N'イ'),
    (8, N'C', N'医療法人財団', N'イ'),
    (9, N'C', N'社会医療法人', N'イ'),
    (10, N'C', N'財団法人', N'ザイ'),
    (11, N'C', N'一般財団法人', N'ザイ'),
    (12, N'C', N'公益財団法人', N'ザイ'),
    (13, N'C', N'社団法人', N'シヤ'),
    (14, N'C', N'一般社団法人', N'シヤ'),
    (15, N'C', N'公益社団法人', N'シヤ'),
    (16, N'C', N'宗教法人', N'シユウ'),
    (17, N'C', N'学校法人', N'ガク'),
    (18, N'C', N'社会福祉法人', N'フク'),
    (19, N'C', N'更生保護法人', N'ホゴ'),
    (20, N'C', N'相互会社', N'ソ'),
    (21, N'C', N'特定非営利活動法人', N'トクヒ'),
    (22, N'C', N'独立行政法人', N'ドク'),
    (23, N'C', N'地方独立行政法人', N'チドク'),
    (24, N'C', N'中期目標管理法人', N'モク'),
    (25, N'C', N'国立研究開発法人', N'ケン'),
    (26, N'C', N'行政執行法人', N'シツ'),
    (27, N'C', N'弁護士法人', N'ベン'),
    (28, N'C', N'有限責任中間法人', N'チユウ'),
    (29, N'C', N'無限責任中間法人', N'チユウ'),
    (30, N'C', N'行政書士法人', N'ギヨ'),
    (31, N'C', N'司法書士法人', N'シホウ'),
    (32, N'C', N'税理士法人', N'ゼイ'),
    (33, N'C', N'国立大学法人', N'ダイ'),
    (34, N'C', N'公立大学法人', N'ダイ'),
    (35, N'C', N'農事組合法人', N'ノウ'),
    (36, N'C', N'管理組合法人', N'カンリ'),
    (37, N'C', N'社会保険労務士法人', N'ロウム'),
    (38, N'O', N'営業所', N'エイ'),
    (39, N'O', N'出張所', N'シユツ'),
    (40, N'B', N'連合会', N'レン'),
    (41, N'B', N'共済組合', N'キヨウサイ'),
    (42, N'B', N'協同組合', N'キヨウクミ'),
    (43, N'B', N'生命保険', N'セイメイ'),
    (44, N'B', N'海上火災保険', N'カイジヨウ'),
    (45, N'B', N'火災海上保険', N'カサイ'),
    (46, N'B', N'健康保険組合', N'ケンポ'),
    (47, N'B', N'国民健康保険組合', N'コクホ'),
    (48, N'B', N'国民健康保険団体連合会', N'コクホレン'),
    (49, N'B', N'社会保険診療報酬支払基金', N'シヤホ'),
    (50, N'B', N'厚生年金基金', N'コウネン'),
    (51, N'B', N'従業員組合', N'ジユウクミ'),
    (52, N'B', N'労働組合', N'ロウクミ'),
    (53, N'B', N'生活協同組合', N'セイキヨウ'),
    (54, N'B', N'食糧販売協同組合', N'シヨクハンキヨウ'),
    (55, N'B', N'国家公務員共済組合連合会', N'コクキヨウレン'),
    (56, N'B', N'農業協同組合連合会', N'ノウキヨウレン'),
    (57, N'B', N'経済農業協同組合連合会', N'ケイザイレン'),
    (58, N'B', N'共済農業協同組合連合会', N'キヨウサイレン'),
    (59, N'B', N'漁業協同組合', N'ギヨキヨウ'),
    (60, N'B', N'漁業協同組合連合会', N'ギヨレン'),
    (61, N'B', N'公共職業安定所', N'シヨクアン'),
    (62, N'B', N'社会福祉協議会', N'シヤキヨウ'),
    (63, N'B', N'特別養護老人ホーム', N'トクヨウ'),
    (64, N'B', N'有限責任事業組合', N'ユウクミ')
  ) AS v(ord, category, name, kana);
GO

-- ==== 92_nayose_data.sql ====
-- JP Hikari Kit SQL 版（SQL Server）: 名寄せモジュールの表の中身
-- tools/sql/sqlserver_nayose.py で生成。手で編集しない。
-- 元データ: tests/vectors/nayose_table_*.tsv（docs/nayose.md の第 3 節）。nayose_corp_variant だけは流すときに SQL の中で作る
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE FROM hikarikit.nayose_corp_variant;
DELETE FROM hikarikit.nayose_corp;
DELETE FROM hikarikit.nayose_loose;
DELETE FROM hikarikit.nayose_compose;
DELETE FROM hikarikit.nayose_map;
DELETE FROM hikarikit.nayose_seq;
GO
WITH s AS (SELECT 0 AS n UNION ALL SELECT n + 1 FROM s WHERE n < 4095)
INSERT INTO hikarikit.nayose_seq (n) SELECT n FROM s OPTION (MAXRECURSION 0);
GO
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (1, NCHAR(12288), N' '),
  (1, N'！', N'!'),
  (1, N'＂', N'"'),
  (1, N'＃', N'#'),
  (1, N'＄', N'$'),
  (1, N'％', N'%'),
  (1, N'＆', N'&'),
  (1, N'＇', N''''),
  (1, N'（', N'('),
  (1, N'）', N')'),
  (1, N'＊', N'*'),
  (1, N'＋', N'+'),
  (1, N'，', N','),
  (1, N'－', N'-'),
  (1, N'．', N'.'),
  (1, N'／', N'/'),
  (1, N'０', N'0'),
  (1, N'１', N'1'),
  (1, N'２', N'2'),
  (1, N'３', N'3'),
  (1, N'４', N'4'),
  (1, N'５', N'5'),
  (1, N'６', N'6'),
  (1, N'７', N'7'),
  (1, N'８', N'8'),
  (1, N'９', N'9'),
  (1, N'：', N':'),
  (1, N'；', N';'),
  (1, N'＜', N'<'),
  (1, N'＝', N'='),
  (1, N'＞', N'>'),
  (1, N'？', N'?'),
  (1, N'＠', N'@'),
  (1, N'Ａ', N'A'),
  (1, N'Ｂ', N'B'),
  (1, N'Ｃ', N'C'),
  (1, N'Ｄ', N'D'),
  (1, N'Ｅ', N'E'),
  (1, N'Ｆ', N'F'),
  (1, N'Ｇ', N'G'),
  (1, N'Ｈ', N'H'),
  (1, N'Ｉ', N'I'),
  (1, N'Ｊ', N'J'),
  (1, N'Ｋ', N'K'),
  (1, N'Ｌ', N'L'),
  (1, N'Ｍ', N'M'),
  (1, N'Ｎ', N'N'),
  (1, N'Ｏ', N'O'),
  (1, N'Ｐ', N'P'),
  (1, N'Ｑ', N'Q'),
  (1, N'Ｒ', N'R'),
  (1, N'Ｓ', N'S'),
  (1, N'Ｔ', N'T'),
  (1, N'Ｕ', N'U'),
  (1, N'Ｖ', N'V'),
  (1, N'Ｗ', N'W'),
  (1, N'Ｘ', N'X'),
  (1, N'Ｙ', N'Y'),
  (1, N'Ｚ', N'Z'),
  (1, N'［', N'['),
  (1, N'＼', N'\'),
  (1, N'］', N']'),
  (1, N'＾', N'^'),
  (1, N'＿', N'_'),
  (1, N'｀', N'`'),
  (1, N'ａ', N'a'),
  (1, N'ｂ', N'b'),
  (1, N'ｃ', N'c'),
  (1, N'ｄ', N'd'),
  (1, N'ｅ', N'e'),
  (1, N'ｆ', N'f'),
  (1, N'ｇ', N'g'),
  (1, N'ｈ', N'h'),
  (1, N'ｉ', N'i'),
  (1, N'ｊ', N'j'),
  (1, N'ｋ', N'k'),
  (1, N'ｌ', N'l'),
  (1, N'ｍ', N'm'),
  (1, N'ｎ', N'n'),
  (1, N'ｏ', N'o'),
  (1, N'ｐ', N'p'),
  (1, N'ｑ', N'q'),
  (1, N'ｒ', N'r'),
  (1, N'ｓ', N's'),
  (1, N'ｔ', N't'),
  (1, N'ｕ', N'u'),
  (1, N'ｖ', N'v'),
  (1, N'ｗ', N'w'),
  (1, N'ｘ', N'x'),
  (1, N'ｙ', N'y'),
  (1, N'ｚ', N'z'),
  (1, N'｛', N'{'),
  (1, N'｜', N'|'),
  (1, N'｝', N'}'),
  (1, N'～', N'~'),
  (1, N'｡', N'。'),
  (1, N'｢', N'「'),
  (1, N'｣', N'」'),
  (1, N'､', N'、'),
  (1, N'･', N'・'),
  (1, N'ｦ', N'ヲ'),
  (1, N'ｧ', N'ァ'),
  (1, N'ｨ', N'ィ'),
  (1, N'ｩ', N'ゥ'),
  (1, N'ｪ', N'ェ'),
  (1, N'ｫ', N'ォ'),
  (1, N'ｬ', N'ャ'),
  (1, N'ｭ', N'ュ'),
  (1, N'ｮ', N'ョ'),
  (1, N'ｯ', N'ッ'),
  (1, N'ｰ', N'ー'),
  (1, N'ｱ', N'ア'),
  (1, N'ｲ', N'イ'),
  (1, N'ｳ', N'ウ'),
  (1, N'ｴ', N'エ'),
  (1, N'ｵ', N'オ'),
  (1, N'ｶ', N'カ'),
  (1, N'ｷ', N'キ'),
  (1, N'ｸ', N'ク'),
  (1, N'ｹ', N'ケ'),
  (1, N'ｺ', N'コ'),
  (1, N'ｻ', N'サ'),
  (1, N'ｼ', N'シ'),
  (1, N'ｽ', N'ス'),
  (1, N'ｾ', N'セ'),
  (1, N'ｿ', N'ソ'),
  (1, N'ﾀ', N'タ'),
  (1, N'ﾁ', N'チ'),
  (1, N'ﾂ', N'ツ'),
  (1, N'ﾃ', N'テ'),
  (1, N'ﾄ', N'ト'),
  (1, N'ﾅ', N'ナ'),
  (1, N'ﾆ', N'ニ'),
  (1, N'ﾇ', N'ヌ'),
  (1, N'ﾈ', N'ネ'),
  (1, N'ﾉ', N'ノ'),
  (1, N'ﾊ', N'ハ'),
  (1, N'ﾋ', N'ヒ'),
  (1, N'ﾌ', N'フ'),
  (1, N'ﾍ', N'ヘ'),
  (1, N'ﾎ', N'ホ'),
  (1, N'ﾏ', N'マ'),
  (1, N'ﾐ', N'ミ'),
  (1, N'ﾑ', N'ム'),
  (1, N'ﾒ', N'メ'),
  (1, N'ﾓ', N'モ'),
  (1, N'ﾔ', N'ヤ'),
  (1, N'ﾕ', N'ユ'),
  (1, N'ﾖ', N'ヨ'),
  (1, N'ﾗ', N'ラ'),
  (1, N'ﾘ', N'リ'),
  (1, N'ﾙ', N'ル'),
  (1, N'ﾚ', N'レ'),
  (1, N'ﾛ', N'ロ'),
  (1, N'ﾜ', N'ワ'),
  (1, N'ﾝ', N'ン'),
  (1, N'ﾞ', N'゛'),
  (1, N'ﾟ', N'゜'),
  (1, N'￠', N'¢'),
  (1, N'￡', N'£'),
  (1, N'￢', N'¬'),
  (1, N'￣', N'¯'),
  (1, N'￤', N'¦'),
  (1, N'￥', N'¥'),
  (1, N'￦', N'₩'),
  (1, N'￨', N'│'),
  (1, N'￩', N'←'),
  (1, N'￪', N'↑'),
  (1, N'￫', N'→'),
  (1, N'￬', N'↓'),
  (1, N'￭', N'■'),
  (1, N'￮', N'○'),
  (2, NCHAR(160), N' '),
  (2, N'²', N'2'),
  (2, N'³', N'3'),
  (2, N'¹', N'1'),
  (2, NCHAR(8192), N' '),
  (2, NCHAR(8193), N' '),
  (2, NCHAR(8194), N' '),
  (2, NCHAR(8195), N' '),
  (2, NCHAR(8196), N' '),
  (2, NCHAR(8197), N' '),
  (2, NCHAR(8198), N' '),
  (2, NCHAR(8200), N' '),
  (2, NCHAR(8201), N' '),
  (2, NCHAR(8202), N' '),
  (2, N'․', N'.'),
  (2, N'‥', N'..'),
  (2, N'…', N'...'),
  (2, NCHAR(8239), N' '),
  (2, N'‼', N'!!'),
  (2, N'⁇', N'??'),
  (2, N'⁈', N'?!'),
  (2, N'⁉', N'!?'),
  (2, NCHAR(8287), N' '),
  (2, N'⁰', N'0'),
  (2, N'⁴', N'4'),
  (2, N'⁵', N'5'),
  (2, N'⁶', N'6'),
  (2, N'⁷', N'7');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'⁸', N'8'),
  (2, N'⁹', N'9'),
  (2, N'₀', N'0'),
  (2, N'₁', N'1'),
  (2, N'₂', N'2'),
  (2, N'₃', N'3'),
  (2, N'₄', N'4'),
  (2, N'₅', N'5'),
  (2, N'₆', N'6'),
  (2, N'₇', N'7'),
  (2, N'₈', N'8'),
  (2, N'₉', N'9'),
  (2, N'℀', N'a/c'),
  (2, N'℁', N'a/s'),
  (2, N'℃', N'°C'),
  (2, N'℅', N'c/o'),
  (2, N'℆', N'c/u'),
  (2, N'ℇ', N'Ɛ'),
  (2, N'℉', N'°F'),
  (2, N'№', N'No'),
  (2, N'℡', N'TEL'),
  (2, N'Ω', N'Ω'),
  (2, N'K', N'K'),
  (2, N'Å', N'Å'),
  (2, N'ℵ', N'א'),
  (2, N'ℶ', N'ב'),
  (2, N'ℷ', N'ג'),
  (2, N'ℸ', N'ד'),
  (2, N'℻', N'FAX'),
  (2, N'Ⅰ', N'I'),
  (2, N'Ⅱ', N'II'),
  (2, N'Ⅲ', N'III'),
  (2, N'Ⅳ', N'IV'),
  (2, N'Ⅴ', N'V'),
  (2, N'Ⅵ', N'VI'),
  (2, N'Ⅶ', N'VII'),
  (2, N'Ⅷ', N'VIII'),
  (2, N'Ⅸ', N'IX'),
  (2, N'Ⅹ', N'X'),
  (2, N'Ⅺ', N'XI'),
  (2, N'Ⅻ', N'XII'),
  (2, N'Ⅼ', N'L'),
  (2, N'Ⅽ', N'C'),
  (2, N'Ⅾ', N'D'),
  (2, N'Ⅿ', N'M'),
  (2, N'ⅰ', N'i'),
  (2, N'ⅱ', N'ii'),
  (2, N'ⅲ', N'iii'),
  (2, N'ⅳ', N'iv'),
  (2, N'ⅴ', N'v'),
  (2, N'ⅵ', N'vi'),
  (2, N'ⅶ', N'vii'),
  (2, N'ⅷ', N'viii'),
  (2, N'ⅸ', N'ix'),
  (2, N'ⅹ', N'x'),
  (2, N'ⅺ', N'xi'),
  (2, N'ⅻ', N'xii'),
  (2, N'ⅼ', N'l'),
  (2, N'ⅽ', N'c'),
  (2, N'ⅾ', N'd'),
  (2, N'ⅿ', N'm'),
  (2, N'①', N'1'),
  (2, N'②', N'2'),
  (2, N'③', N'3'),
  (2, N'④', N'4'),
  (2, N'⑤', N'5'),
  (2, N'⑥', N'6'),
  (2, N'⑦', N'7'),
  (2, N'⑧', N'8'),
  (2, N'⑨', N'9'),
  (2, N'⑩', N'10'),
  (2, N'⑪', N'11'),
  (2, N'⑫', N'12'),
  (2, N'⑬', N'13'),
  (2, N'⑭', N'14'),
  (2, N'⑮', N'15'),
  (2, N'⑯', N'16'),
  (2, N'⑰', N'17'),
  (2, N'⑱', N'18'),
  (2, N'⑲', N'19'),
  (2, N'⑳', N'20'),
  (2, N'⑴', N'(1)'),
  (2, N'⑵', N'(2)'),
  (2, N'⑶', N'(3)'),
  (2, N'⑷', N'(4)'),
  (2, N'⑸', N'(5)'),
  (2, N'⑹', N'(6)'),
  (2, N'⑺', N'(7)'),
  (2, N'⑻', N'(8)'),
  (2, N'⑼', N'(9)'),
  (2, N'⑽', N'(10)'),
  (2, N'⑾', N'(11)'),
  (2, N'⑿', N'(12)'),
  (2, N'⒀', N'(13)'),
  (2, N'⒁', N'(14)'),
  (2, N'⒂', N'(15)'),
  (2, N'⒃', N'(16)'),
  (2, N'⒄', N'(17)'),
  (2, N'⒅', N'(18)'),
  (2, N'⒆', N'(19)'),
  (2, N'⒇', N'(20)'),
  (2, N'⒈', N'1.'),
  (2, N'⒉', N'2.'),
  (2, N'⒊', N'3.'),
  (2, N'⒋', N'4.'),
  (2, N'⒌', N'5.'),
  (2, N'⒍', N'6.'),
  (2, N'⒎', N'7.'),
  (2, N'⒏', N'8.'),
  (2, N'⒐', N'9.'),
  (2, N'⒑', N'10.'),
  (2, N'⒒', N'11.'),
  (2, N'⒓', N'12.'),
  (2, N'⒔', N'13.'),
  (2, N'⒕', N'14.'),
  (2, N'⒖', N'15.'),
  (2, N'⒗', N'16.'),
  (2, N'⒘', N'17.'),
  (2, N'⒙', N'18.'),
  (2, N'⒚', N'19.'),
  (2, N'⒛', N'20.'),
  (2, N'⒜', N'(a)'),
  (2, N'⒝', N'(b)'),
  (2, N'⒞', N'(c)'),
  (2, N'⒟', N'(d)'),
  (2, N'⒠', N'(e)'),
  (2, N'⒡', N'(f)'),
  (2, N'⒢', N'(g)'),
  (2, N'⒣', N'(h)'),
  (2, N'⒤', N'(i)'),
  (2, N'⒥', N'(j)'),
  (2, N'⒦', N'(k)'),
  (2, N'⒧', N'(l)'),
  (2, N'⒨', N'(m)'),
  (2, N'⒩', N'(n)'),
  (2, N'⒪', N'(o)'),
  (2, N'⒫', N'(p)'),
  (2, N'⒬', N'(q)'),
  (2, N'⒭', N'(r)'),
  (2, N'⒮', N'(s)'),
  (2, N'⒯', N'(t)'),
  (2, N'⒰', N'(u)'),
  (2, N'⒱', N'(v)'),
  (2, N'⒲', N'(w)'),
  (2, N'⒳', N'(x)'),
  (2, N'⒴', N'(y)'),
  (2, N'⒵', N'(z)'),
  (2, N'Ⓐ', N'A'),
  (2, N'Ⓑ', N'B'),
  (2, N'Ⓒ', N'C'),
  (2, N'Ⓓ', N'D'),
  (2, N'Ⓔ', N'E'),
  (2, N'Ⓕ', N'F'),
  (2, N'Ⓖ', N'G'),
  (2, N'Ⓗ', N'H'),
  (2, N'Ⓘ', N'I'),
  (2, N'Ⓙ', N'J'),
  (2, N'Ⓚ', N'K'),
  (2, N'Ⓛ', N'L'),
  (2, N'Ⓜ', N'M'),
  (2, N'Ⓝ', N'N'),
  (2, N'Ⓞ', N'O'),
  (2, N'Ⓟ', N'P'),
  (2, N'Ⓠ', N'Q'),
  (2, N'Ⓡ', N'R'),
  (2, N'Ⓢ', N'S'),
  (2, N'Ⓣ', N'T'),
  (2, N'Ⓤ', N'U'),
  (2, N'Ⓥ', N'V'),
  (2, N'Ⓦ', N'W'),
  (2, N'Ⓧ', N'X'),
  (2, N'Ⓨ', N'Y'),
  (2, N'Ⓩ', N'Z'),
  (2, N'ⓐ', N'a'),
  (2, N'ⓑ', N'b'),
  (2, N'ⓒ', N'c'),
  (2, N'ⓓ', N'd'),
  (2, N'ⓔ', N'e'),
  (2, N'ⓕ', N'f'),
  (2, N'ⓖ', N'g'),
  (2, N'ⓗ', N'h'),
  (2, N'ⓘ', N'i'),
  (2, N'ⓙ', N'j'),
  (2, N'ⓚ', N'k'),
  (2, N'ⓛ', N'l'),
  (2, N'ⓜ', N'm'),
  (2, N'ⓝ', N'n'),
  (2, N'ⓞ', N'o'),
  (2, N'ⓟ', N'p'),
  (2, N'ⓠ', N'q'),
  (2, N'ⓡ', N'r'),
  (2, N'ⓢ', N's'),
  (2, N'ⓣ', N't'),
  (2, N'ⓤ', N'u'),
  (2, N'ⓥ', N'v'),
  (2, N'ⓦ', N'w'),
  (2, N'ⓧ', N'x'),
  (2, N'ⓨ', N'y'),
  (2, N'ⓩ', N'z'),
  (2, N'⓪', N'0');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'⺟', N'母'),
  (2, N'⻳', N'龟'),
  (2, N'⼀', N'一'),
  (2, N'⼁', N'丨'),
  (2, N'⼂', N'丶'),
  (2, N'⼃', N'丿'),
  (2, N'⼄', N'乙'),
  (2, N'⼅', N'亅'),
  (2, N'⼆', N'二'),
  (2, N'⼇', N'亠'),
  (2, N'⼈', N'人'),
  (2, N'⼉', N'儿'),
  (2, N'⼊', N'入'),
  (2, N'⼋', N'八'),
  (2, N'⼌', N'冂'),
  (2, N'⼍', N'冖'),
  (2, N'⼎', N'冫'),
  (2, N'⼏', N'几'),
  (2, N'⼐', N'凵'),
  (2, N'⼑', N'刀'),
  (2, N'⼒', N'力'),
  (2, N'⼓', N'勹'),
  (2, N'⼔', N'匕'),
  (2, N'⼕', N'匚'),
  (2, N'⼖', N'匸'),
  (2, N'⼗', N'十'),
  (2, N'⼘', N'卜'),
  (2, N'⼙', N'卩'),
  (2, N'⼚', N'厂'),
  (2, N'⼛', N'厶'),
  (2, N'⼜', N'又'),
  (2, N'⼝', N'口'),
  (2, N'⼞', N'囗'),
  (2, N'⼟', N'土'),
  (2, N'⼠', N'士'),
  (2, N'⼡', N'夂'),
  (2, N'⼢', N'夊'),
  (2, N'⼣', N'夕'),
  (2, N'⼤', N'大'),
  (2, N'⼥', N'女'),
  (2, N'⼦', N'子'),
  (2, N'⼧', N'宀'),
  (2, N'⼨', N'寸'),
  (2, N'⼩', N'小'),
  (2, N'⼪', N'尢'),
  (2, N'⼫', N'尸'),
  (2, N'⼬', N'屮'),
  (2, N'⼭', N'山'),
  (2, N'⼮', N'巛'),
  (2, N'⼯', N'工'),
  (2, N'⼰', N'己'),
  (2, N'⼱', N'巾'),
  (2, N'⼲', N'干'),
  (2, N'⼳', N'幺'),
  (2, N'⼴', N'广'),
  (2, N'⼵', N'廴'),
  (2, N'⼶', N'廾'),
  (2, N'⼷', N'弋'),
  (2, N'⼸', N'弓'),
  (2, N'⼹', N'彐'),
  (2, N'⼺', N'彡'),
  (2, N'⼻', N'彳'),
  (2, N'⼼', N'心'),
  (2, N'⼽', N'戈'),
  (2, N'⼾', N'戶'),
  (2, N'⼿', N'手'),
  (2, N'⽀', N'支'),
  (2, N'⽁', N'攴'),
  (2, N'⽂', N'文'),
  (2, N'⽃', N'斗'),
  (2, N'⽄', N'斤'),
  (2, N'⽅', N'方'),
  (2, N'⽆', N'无'),
  (2, N'⽇', N'日'),
  (2, N'⽈', N'曰'),
  (2, N'⽉', N'月'),
  (2, N'⽊', N'木'),
  (2, N'⽋', N'欠'),
  (2, N'⽌', N'止'),
  (2, N'⽍', N'歹'),
  (2, N'⽎', N'殳'),
  (2, N'⽏', N'毋'),
  (2, N'⽐', N'比'),
  (2, N'⽑', N'毛'),
  (2, N'⽒', N'氏'),
  (2, N'⽓', N'气'),
  (2, N'⽔', N'水'),
  (2, N'⽕', N'火'),
  (2, N'⽖', N'爪'),
  (2, N'⽗', N'父'),
  (2, N'⽘', N'爻'),
  (2, N'⽙', N'爿'),
  (2, N'⽚', N'片'),
  (2, N'⽛', N'牙'),
  (2, N'⽜', N'牛'),
  (2, N'⽝', N'犬'),
  (2, N'⽞', N'玄'),
  (2, N'⽟', N'玉'),
  (2, N'⽠', N'瓜'),
  (2, N'⽡', N'瓦'),
  (2, N'⽢', N'甘'),
  (2, N'⽣', N'生'),
  (2, N'⽤', N'用'),
  (2, N'⽥', N'田'),
  (2, N'⽦', N'疋'),
  (2, N'⽧', N'疒'),
  (2, N'⽨', N'癶'),
  (2, N'⽩', N'白'),
  (2, N'⽪', N'皮'),
  (2, N'⽫', N'皿'),
  (2, N'⽬', N'目'),
  (2, N'⽭', N'矛'),
  (2, N'⽮', N'矢'),
  (2, N'⽯', N'石'),
  (2, N'⽰', N'示'),
  (2, N'⽱', N'禸'),
  (2, N'⽲', N'禾'),
  (2, N'⽳', N'穴'),
  (2, N'⽴', N'立'),
  (2, N'⽵', N'竹'),
  (2, N'⽶', N'米'),
  (2, N'⽷', N'糸'),
  (2, N'⽸', N'缶'),
  (2, N'⽹', N'网'),
  (2, N'⽺', N'羊'),
  (2, N'⽻', N'羽'),
  (2, N'⽼', N'老'),
  (2, N'⽽', N'而'),
  (2, N'⽾', N'耒'),
  (2, N'⽿', N'耳'),
  (2, N'⾀', N'聿'),
  (2, N'⾁', N'肉'),
  (2, N'⾂', N'臣'),
  (2, N'⾃', N'自'),
  (2, N'⾄', N'至'),
  (2, N'⾅', N'臼'),
  (2, N'⾆', N'舌'),
  (2, N'⾇', N'舛'),
  (2, N'⾈', N'舟'),
  (2, N'⾉', N'艮'),
  (2, N'⾊', N'色'),
  (2, N'⾋', N'艸'),
  (2, N'⾌', N'虍'),
  (2, N'⾍', N'虫'),
  (2, N'⾎', N'血'),
  (2, N'⾏', N'行'),
  (2, N'⾐', N'衣'),
  (2, N'⾑', N'襾'),
  (2, N'⾒', N'見'),
  (2, N'⾓', N'角'),
  (2, N'⾔', N'言'),
  (2, N'⾕', N'谷'),
  (2, N'⾖', N'豆'),
  (2, N'⾗', N'豕'),
  (2, N'⾘', N'豸'),
  (2, N'⾙', N'貝'),
  (2, N'⾚', N'赤'),
  (2, N'⾛', N'走'),
  (2, N'⾜', N'足'),
  (2, N'⾝', N'身'),
  (2, N'⾞', N'車'),
  (2, N'⾟', N'辛'),
  (2, N'⾠', N'辰'),
  (2, N'⾡', N'辵'),
  (2, N'⾢', N'邑'),
  (2, N'⾣', N'酉'),
  (2, N'⾤', N'釆'),
  (2, N'⾥', N'里'),
  (2, N'⾦', N'金'),
  (2, N'⾧', N'長'),
  (2, N'⾨', N'門'),
  (2, N'⾩', N'阜'),
  (2, N'⾪', N'隶'),
  (2, N'⾫', N'隹'),
  (2, N'⾬', N'雨'),
  (2, N'⾭', N'靑'),
  (2, N'⾮', N'非'),
  (2, N'⾯', N'面'),
  (2, N'⾰', N'革'),
  (2, N'⾱', N'韋'),
  (2, N'⾲', N'韭'),
  (2, N'⾳', N'音'),
  (2, N'⾴', N'頁'),
  (2, N'⾵', N'風'),
  (2, N'⾶', N'飛'),
  (2, N'⾷', N'食'),
  (2, N'⾸', N'首'),
  (2, N'⾹', N'香'),
  (2, N'⾺', N'馬'),
  (2, N'⾻', N'骨'),
  (2, N'⾼', N'高'),
  (2, N'⾽', N'髟'),
  (2, N'⾾', N'鬥'),
  (2, N'⾿', N'鬯'),
  (2, N'⿀', N'鬲'),
  (2, N'⿁', N'鬼'),
  (2, N'⿂', N'魚'),
  (2, N'⿃', N'鳥'),
  (2, N'⿄', N'鹵'),
  (2, N'⿅', N'鹿');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'⿆', N'麥'),
  (2, N'⿇', N'麻'),
  (2, N'⿈', N'黃'),
  (2, N'⿉', N'黍'),
  (2, N'⿊', N'黑'),
  (2, N'⿋', N'黹'),
  (2, N'⿌', N'黽'),
  (2, N'⿍', N'鼎'),
  (2, N'⿎', N'鼓'),
  (2, N'⿏', N'鼠'),
  (2, N'⿐', N'鼻'),
  (2, N'⿑', N'齊'),
  (2, N'⿒', N'齒'),
  (2, N'⿓', N'龍'),
  (2, N'⿔', N'龜'),
  (2, N'⿕', N'龠'),
  (2, N'〶', N'〒'),
  (2, N'〸', N'十'),
  (2, N'〹', N'卄'),
  (2, N'〺', N'卅'),
  (2, N'㈠', N'(一)'),
  (2, N'㈡', N'(二)'),
  (2, N'㈢', N'(三)'),
  (2, N'㈣', N'(四)'),
  (2, N'㈤', N'(五)'),
  (2, N'㈥', N'(六)'),
  (2, N'㈦', N'(七)'),
  (2, N'㈧', N'(八)'),
  (2, N'㈨', N'(九)'),
  (2, N'㈩', N'(十)'),
  (2, N'㈪', N'(月)'),
  (2, N'㈫', N'(火)'),
  (2, N'㈬', N'(水)'),
  (2, N'㈭', N'(木)'),
  (2, N'㈮', N'(金)'),
  (2, N'㈯', N'(土)'),
  (2, N'㈰', N'(日)'),
  (2, N'㈱', N'(株)'),
  (2, N'㈲', N'(有)'),
  (2, N'㈳', N'(社)'),
  (2, N'㈴', N'(名)'),
  (2, N'㈵', N'(特)'),
  (2, N'㈶', N'(財)'),
  (2, N'㈷', N'(祝)'),
  (2, N'㈸', N'(労)'),
  (2, N'㈹', N'(代)'),
  (2, N'㈺', N'(呼)'),
  (2, N'㈻', N'(学)'),
  (2, N'㈼', N'(監)'),
  (2, N'㈽', N'(企)'),
  (2, N'㈾', N'(資)'),
  (2, N'㈿', N'(協)'),
  (2, N'㉀', N'(祭)'),
  (2, N'㉁', N'(休)'),
  (2, N'㉂', N'(自)'),
  (2, N'㉃', N'(至)'),
  (2, N'㉄', N'問'),
  (2, N'㉅', N'幼'),
  (2, N'㉆', N'文'),
  (2, N'㉇', N'箏'),
  (2, N'㉐', N'PTE'),
  (2, N'㉑', N'21'),
  (2, N'㉒', N'22'),
  (2, N'㉓', N'23'),
  (2, N'㉔', N'24'),
  (2, N'㉕', N'25'),
  (2, N'㉖', N'26'),
  (2, N'㉗', N'27'),
  (2, N'㉘', N'28'),
  (2, N'㉙', N'29'),
  (2, N'㉚', N'30'),
  (2, N'㉛', N'31'),
  (2, N'㉜', N'32'),
  (2, N'㉝', N'33'),
  (2, N'㉞', N'34'),
  (2, N'㉟', N'35'),
  (2, N'㊀', N'一'),
  (2, N'㊁', N'二'),
  (2, N'㊂', N'三'),
  (2, N'㊃', N'四'),
  (2, N'㊄', N'五'),
  (2, N'㊅', N'六'),
  (2, N'㊆', N'七'),
  (2, N'㊇', N'八'),
  (2, N'㊈', N'九'),
  (2, N'㊉', N'十'),
  (2, N'㊊', N'月'),
  (2, N'㊋', N'火'),
  (2, N'㊌', N'水'),
  (2, N'㊍', N'木'),
  (2, N'㊎', N'金'),
  (2, N'㊏', N'土'),
  (2, N'㊐', N'日'),
  (2, N'㊑', N'株'),
  (2, N'㊒', N'有'),
  (2, N'㊓', N'社'),
  (2, N'㊔', N'名'),
  (2, N'㊕', N'特'),
  (2, N'㊖', N'財'),
  (2, N'㊗', N'祝'),
  (2, N'㊘', N'労'),
  (2, N'㊙', N'秘'),
  (2, N'㊚', N'男'),
  (2, N'㊛', N'女'),
  (2, N'㊜', N'適'),
  (2, N'㊝', N'優'),
  (2, N'㊞', N'印'),
  (2, N'㊟', N'注'),
  (2, N'㊠', N'項'),
  (2, N'㊡', N'休'),
  (2, N'㊢', N'写'),
  (2, N'㊣', N'正'),
  (2, N'㊤', N'上'),
  (2, N'㊥', N'中'),
  (2, N'㊦', N'下'),
  (2, N'㊧', N'左'),
  (2, N'㊨', N'右'),
  (2, N'㊩', N'医'),
  (2, N'㊪', N'宗'),
  (2, N'㊫', N'学'),
  (2, N'㊬', N'監'),
  (2, N'㊭', N'企'),
  (2, N'㊮', N'資'),
  (2, N'㊯', N'協'),
  (2, N'㊰', N'夜'),
  (2, N'㊱', N'36'),
  (2, N'㊲', N'37'),
  (2, N'㊳', N'38'),
  (2, N'㊴', N'39'),
  (2, N'㊵', N'40'),
  (2, N'㊶', N'41'),
  (2, N'㊷', N'42'),
  (2, N'㊸', N'43'),
  (2, N'㊹', N'44'),
  (2, N'㊺', N'45'),
  (2, N'㊻', N'46'),
  (2, N'㊼', N'47'),
  (2, N'㊽', N'48'),
  (2, N'㊾', N'49'),
  (2, N'㊿', N'50'),
  (2, N'㋀', N'1月'),
  (2, N'㋁', N'2月'),
  (2, N'㋂', N'3月'),
  (2, N'㋃', N'4月'),
  (2, N'㋄', N'5月'),
  (2, N'㋅', N'6月'),
  (2, N'㋆', N'7月'),
  (2, N'㋇', N'8月'),
  (2, N'㋈', N'9月'),
  (2, N'㋉', N'10月'),
  (2, N'㋊', N'11月'),
  (2, N'㋋', N'12月'),
  (2, N'㋌', N'Hg'),
  (2, N'㋍', N'erg'),
  (2, N'㋎', N'eV'),
  (2, N'㋏', N'LTD'),
  (2, N'㋐', N'ア'),
  (2, N'㋑', N'イ'),
  (2, N'㋒', N'ウ'),
  (2, N'㋓', N'エ'),
  (2, N'㋔', N'オ'),
  (2, N'㋕', N'カ'),
  (2, N'㋖', N'キ'),
  (2, N'㋗', N'ク'),
  (2, N'㋘', N'ケ'),
  (2, N'㋙', N'コ'),
  (2, N'㋚', N'サ'),
  (2, N'㋛', N'シ'),
  (2, N'㋜', N'ス'),
  (2, N'㋝', N'セ'),
  (2, N'㋞', N'ソ'),
  (2, N'㋟', N'タ'),
  (2, N'㋠', N'チ'),
  (2, N'㋡', N'ツ'),
  (2, N'㋢', N'テ'),
  (2, N'㋣', N'ト'),
  (2, N'㋤', N'ナ'),
  (2, N'㋥', N'ニ'),
  (2, N'㋦', N'ヌ'),
  (2, N'㋧', N'ネ'),
  (2, N'㋨', N'ノ'),
  (2, N'㋩', N'ハ'),
  (2, N'㋪', N'ヒ'),
  (2, N'㋫', N'フ'),
  (2, N'㋬', N'ヘ'),
  (2, N'㋭', N'ホ'),
  (2, N'㋮', N'マ'),
  (2, N'㋯', N'ミ'),
  (2, N'㋰', N'ム'),
  (2, N'㋱', N'メ'),
  (2, N'㋲', N'モ'),
  (2, N'㋳', N'ヤ'),
  (2, N'㋴', N'ユ'),
  (2, N'㋵', N'ヨ'),
  (2, N'㋶', N'ラ'),
  (2, N'㋷', N'リ'),
  (2, N'㋸', N'ル'),
  (2, N'㋹', N'レ'),
  (2, N'㋺', N'ロ'),
  (2, N'㋻', N'ワ');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'㋼', N'ヰ'),
  (2, N'㋽', N'ヱ'),
  (2, N'㋾', N'ヲ'),
  (2, N'㋿', N'令和'),
  (2, N'㌀', N'アパート'),
  (2, N'㌁', N'アルファ'),
  (2, N'㌂', N'アンペア'),
  (2, N'㌃', N'アール'),
  (2, N'㌄', N'イニング'),
  (2, N'㌅', N'インチ'),
  (2, N'㌆', N'ウォン'),
  (2, N'㌇', N'エスクード'),
  (2, N'㌈', N'エーカー'),
  (2, N'㌉', N'オンス'),
  (2, N'㌊', N'オーム'),
  (2, N'㌋', N'カイリ'),
  (2, N'㌌', N'カラット'),
  (2, N'㌍', N'カロリー'),
  (2, N'㌎', N'ガロン'),
  (2, N'㌏', N'ガンマ'),
  (2, N'㌐', N'ギガ'),
  (2, N'㌑', N'ギニー'),
  (2, N'㌒', N'キュリー'),
  (2, N'㌓', N'ギルダー'),
  (2, N'㌔', N'キロ'),
  (2, N'㌕', N'キログラム'),
  (2, N'㌖', N'キロメートル'),
  (2, N'㌗', N'キロワット'),
  (2, N'㌘', N'グラム'),
  (2, N'㌙', N'グラムトン'),
  (2, N'㌚', N'クルゼイロ'),
  (2, N'㌛', N'クローネ'),
  (2, N'㌜', N'ケース'),
  (2, N'㌝', N'コルナ'),
  (2, N'㌞', N'コーポ'),
  (2, N'㌟', N'サイクル'),
  (2, N'㌠', N'サンチーム'),
  (2, N'㌡', N'シリング'),
  (2, N'㌢', N'センチ'),
  (2, N'㌣', N'セント'),
  (2, N'㌤', N'ダース'),
  (2, N'㌥', N'デシ'),
  (2, N'㌦', N'ドル'),
  (2, N'㌧', N'トン'),
  (2, N'㌨', N'ナノ'),
  (2, N'㌩', N'ノット'),
  (2, N'㌪', N'ハイツ'),
  (2, N'㌫', N'パーセント'),
  (2, N'㌬', N'パーツ'),
  (2, N'㌭', N'バーレル'),
  (2, N'㌮', N'ピアストル'),
  (2, N'㌯', N'ピクル'),
  (2, N'㌰', N'ピコ'),
  (2, N'㌱', N'ビル'),
  (2, N'㌲', N'ファラッド'),
  (2, N'㌳', N'フィート'),
  (2, N'㌴', N'ブッシェル'),
  (2, N'㌵', N'フラン'),
  (2, N'㌶', N'ヘクタール'),
  (2, N'㌷', N'ペソ'),
  (2, N'㌸', N'ペニヒ'),
  (2, N'㌹', N'ヘルツ'),
  (2, N'㌺', N'ペンス'),
  (2, N'㌻', N'ページ'),
  (2, N'㌼', N'ベータ'),
  (2, N'㌽', N'ポイント'),
  (2, N'㌾', N'ボルト'),
  (2, N'㌿', N'ホン'),
  (2, N'㍀', N'ポンド'),
  (2, N'㍁', N'ホール'),
  (2, N'㍂', N'ホーン'),
  (2, N'㍃', N'マイクロ'),
  (2, N'㍄', N'マイル'),
  (2, N'㍅', N'マッハ'),
  (2, N'㍆', N'マルク'),
  (2, N'㍇', N'マンション'),
  (2, N'㍈', N'ミクロン'),
  (2, N'㍉', N'ミリ'),
  (2, N'㍊', N'ミリバール'),
  (2, N'㍋', N'メガ'),
  (2, N'㍌', N'メガトン'),
  (2, N'㍍', N'メートル'),
  (2, N'㍎', N'ヤード'),
  (2, N'㍏', N'ヤール'),
  (2, N'㍐', N'ユアン'),
  (2, N'㍑', N'リットル'),
  (2, N'㍒', N'リラ'),
  (2, N'㍓', N'ルピー'),
  (2, N'㍔', N'ルーブル'),
  (2, N'㍕', N'レム'),
  (2, N'㍖', N'レントゲン'),
  (2, N'㍗', N'ワット'),
  (2, N'㍘', N'0点'),
  (2, N'㍙', N'1点'),
  (2, N'㍚', N'2点'),
  (2, N'㍛', N'3点'),
  (2, N'㍜', N'4点'),
  (2, N'㍝', N'5点'),
  (2, N'㍞', N'6点'),
  (2, N'㍟', N'7点'),
  (2, N'㍠', N'8点'),
  (2, N'㍡', N'9点'),
  (2, N'㍢', N'10点'),
  (2, N'㍣', N'11点'),
  (2, N'㍤', N'12点'),
  (2, N'㍥', N'13点'),
  (2, N'㍦', N'14点'),
  (2, N'㍧', N'15点'),
  (2, N'㍨', N'16点'),
  (2, N'㍩', N'17点'),
  (2, N'㍪', N'18点'),
  (2, N'㍫', N'19点'),
  (2, N'㍬', N'20点'),
  (2, N'㍭', N'21点'),
  (2, N'㍮', N'22点'),
  (2, N'㍯', N'23点'),
  (2, N'㍰', N'24点'),
  (2, N'㍱', N'hPa'),
  (2, N'㍲', N'da'),
  (2, N'㍳', N'AU'),
  (2, N'㍴', N'bar'),
  (2, N'㍵', N'oV'),
  (2, N'㍶', N'pc'),
  (2, N'㍷', N'dm'),
  (2, N'㍸', N'dm2'),
  (2, N'㍹', N'dm3'),
  (2, N'㍺', N'IU'),
  (2, N'㍻', N'平成'),
  (2, N'㍼', N'昭和'),
  (2, N'㍽', N'大正'),
  (2, N'㍾', N'明治'),
  (2, N'㍿', N'株式会社'),
  (2, N'㎀', N'pA'),
  (2, N'㎁', N'nA'),
  (2, N'㎂', N'μA'),
  (2, N'㎃', N'mA'),
  (2, N'㎄', N'kA'),
  (2, N'㎅', N'KB'),
  (2, N'㎆', N'MB'),
  (2, N'㎇', N'GB'),
  (2, N'㎈', N'cal'),
  (2, N'㎉', N'kcal'),
  (2, N'㎊', N'pF'),
  (2, N'㎋', N'nF'),
  (2, N'㎌', N'μF'),
  (2, N'㎍', N'μg'),
  (2, N'㎎', N'mg'),
  (2, N'㎏', N'kg'),
  (2, N'㎐', N'Hz'),
  (2, N'㎑', N'kHz'),
  (2, N'㎒', N'MHz'),
  (2, N'㎓', N'GHz'),
  (2, N'㎔', N'THz'),
  (2, N'㎕', N'μℓ'),
  (2, N'㎖', N'mℓ'),
  (2, N'㎗', N'dℓ'),
  (2, N'㎘', N'kℓ'),
  (2, N'㎙', N'fm'),
  (2, N'㎚', N'nm'),
  (2, N'㎛', N'μm'),
  (2, N'㎜', N'mm'),
  (2, N'㎝', N'cm'),
  (2, N'㎞', N'km'),
  (2, N'㎟', N'mm2'),
  (2, N'㎠', N'cm2'),
  (2, N'㎡', N'm2'),
  (2, N'㎢', N'km2'),
  (2, N'㎣', N'mm3'),
  (2, N'㎤', N'cm3'),
  (2, N'㎥', N'm3'),
  (2, N'㎦', N'km3'),
  (2, N'㎧', N'm∕s'),
  (2, N'㎨', N'm∕s2'),
  (2, N'㎩', N'Pa'),
  (2, N'㎪', N'kPa'),
  (2, N'㎫', N'MPa'),
  (2, N'㎬', N'GPa'),
  (2, N'㎭', N'rad'),
  (2, N'㎮', N'rad∕s'),
  (2, N'㎯', N'rad∕s2'),
  (2, N'㎰', N'ps'),
  (2, N'㎱', N'ns'),
  (2, N'㎲', N'μs'),
  (2, N'㎳', N'ms'),
  (2, N'㎴', N'pV'),
  (2, N'㎵', N'nV'),
  (2, N'㎶', N'μV'),
  (2, N'㎷', N'mV'),
  (2, N'㎸', N'kV'),
  (2, N'㎹', N'MV'),
  (2, N'㎺', N'pW'),
  (2, N'㎻', N'nW'),
  (2, N'㎼', N'μW'),
  (2, N'㎽', N'mW'),
  (2, N'㎾', N'kW'),
  (2, N'㎿', N'MW'),
  (2, N'㏀', N'kΩ'),
  (2, N'㏁', N'MΩ'),
  (2, N'㏂', N'a.m.'),
  (2, N'㏃', N'Bq');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'㏄', N'cc'),
  (2, N'㏅', N'cd'),
  (2, N'㏆', N'C∕kg'),
  (2, N'㏇', N'Co.'),
  (2, N'㏈', N'dB'),
  (2, N'㏉', N'Gy'),
  (2, N'㏊', N'ha'),
  (2, N'㏋', N'HP'),
  (2, N'㏌', N'in'),
  (2, N'㏍', N'KK'),
  (2, N'㏎', N'KM'),
  (2, N'㏏', N'kt'),
  (2, N'㏐', N'lm'),
  (2, N'㏑', N'ln'),
  (2, N'㏒', N'log'),
  (2, N'㏓', N'lx'),
  (2, N'㏔', N'mb'),
  (2, N'㏕', N'mil'),
  (2, N'㏖', N'mol'),
  (2, N'㏗', N'PH'),
  (2, N'㏘', N'p.m.'),
  (2, N'㏙', N'PPM'),
  (2, N'㏚', N'PR'),
  (2, N'㏛', N'sr'),
  (2, N'㏜', N'Sv'),
  (2, N'㏝', N'Wb'),
  (2, N'㏞', N'V∕m'),
  (2, N'㏟', N'A∕m'),
  (2, N'㏠', N'1日'),
  (2, N'㏡', N'2日'),
  (2, N'㏢', N'3日'),
  (2, N'㏣', N'4日'),
  (2, N'㏤', N'5日'),
  (2, N'㏥', N'6日'),
  (2, N'㏦', N'7日'),
  (2, N'㏧', N'8日'),
  (2, N'㏨', N'9日'),
  (2, N'㏩', N'10日'),
  (2, N'㏪', N'11日'),
  (2, N'㏫', N'12日'),
  (2, N'㏬', N'13日'),
  (2, N'㏭', N'14日'),
  (2, N'㏮', N'15日'),
  (2, N'㏯', N'16日'),
  (2, N'㏰', N'17日'),
  (2, N'㏱', N'18日'),
  (2, N'㏲', N'19日'),
  (2, N'㏳', N'20日'),
  (2, N'㏴', N'21日'),
  (2, N'㏵', N'22日'),
  (2, N'㏶', N'23日'),
  (2, N'㏷', N'24日'),
  (2, N'㏸', N'25日'),
  (2, N'㏹', N'26日'),
  (2, N'㏺', N'27日'),
  (2, N'㏻', N'28日'),
  (2, N'㏼', N'29日'),
  (2, N'㏽', N'30日'),
  (2, N'㏾', N'31日'),
  (2, N'㏿', N'gal'),
  (2, N'豈', N'豈'),
  (2, N'更', N'更'),
  (2, N'車', N'車'),
  (2, N'賈', N'賈'),
  (2, N'滑', N'滑'),
  (2, N'串', N'串'),
  (2, N'句', N'句'),
  (2, N'龜', N'龜'),
  (2, N'龜', N'龜'),
  (2, N'契', N'契'),
  (2, N'金', N'金'),
  (2, N'喇', N'喇'),
  (2, N'奈', N'奈'),
  (2, N'懶', N'懶'),
  (2, N'癩', N'癩'),
  (2, N'羅', N'羅'),
  (2, N'蘿', N'蘿'),
  (2, N'螺', N'螺'),
  (2, N'裸', N'裸'),
  (2, N'邏', N'邏'),
  (2, N'樂', N'樂'),
  (2, N'洛', N'洛'),
  (2, N'烙', N'烙'),
  (2, N'珞', N'珞'),
  (2, N'落', N'落'),
  (2, N'酪', N'酪'),
  (2, N'駱', N'駱'),
  (2, N'亂', N'亂'),
  (2, N'卵', N'卵'),
  (2, N'欄', N'欄'),
  (2, N'爛', N'爛'),
  (2, N'蘭', N'蘭'),
  (2, N'鸞', N'鸞'),
  (2, N'嵐', N'嵐'),
  (2, N'濫', N'濫'),
  (2, N'藍', N'藍'),
  (2, N'襤', N'襤'),
  (2, N'拉', N'拉'),
  (2, N'臘', N'臘'),
  (2, N'蠟', N'蠟'),
  (2, N'廊', N'廊'),
  (2, N'朗', N'朗'),
  (2, N'浪', N'浪'),
  (2, N'狼', N'狼'),
  (2, N'郎', N'郎'),
  (2, N'來', N'來'),
  (2, N'冷', N'冷'),
  (2, N'勞', N'勞'),
  (2, N'擄', N'擄'),
  (2, N'櫓', N'櫓'),
  (2, N'爐', N'爐'),
  (2, N'盧', N'盧'),
  (2, N'老', N'老'),
  (2, N'蘆', N'蘆'),
  (2, N'虜', N'虜'),
  (2, N'路', N'路'),
  (2, N'露', N'露'),
  (2, N'魯', N'魯'),
  (2, N'鷺', N'鷺'),
  (2, N'碌', N'碌'),
  (2, N'祿', N'祿'),
  (2, N'綠', N'綠'),
  (2, N'菉', N'菉'),
  (2, N'錄', N'錄'),
  (2, N'鹿', N'鹿'),
  (2, N'論', N'論'),
  (2, N'壟', N'壟'),
  (2, N'弄', N'弄'),
  (2, N'籠', N'籠'),
  (2, N'聾', N'聾'),
  (2, N'牢', N'牢'),
  (2, N'磊', N'磊'),
  (2, N'賂', N'賂'),
  (2, N'雷', N'雷'),
  (2, N'壘', N'壘'),
  (2, N'屢', N'屢'),
  (2, N'樓', N'樓'),
  (2, N'淚', N'淚'),
  (2, N'漏', N'漏'),
  (2, N'累', N'累'),
  (2, N'縷', N'縷'),
  (2, N'陋', N'陋'),
  (2, N'勒', N'勒'),
  (2, N'肋', N'肋'),
  (2, N'凜', N'凜'),
  (2, N'凌', N'凌'),
  (2, N'稜', N'稜'),
  (2, N'綾', N'綾'),
  (2, N'菱', N'菱'),
  (2, N'陵', N'陵'),
  (2, N'讀', N'讀'),
  (2, N'拏', N'拏'),
  (2, N'樂', N'樂'),
  (2, N'諾', N'諾'),
  (2, N'丹', N'丹'),
  (2, N'寧', N'寧'),
  (2, N'怒', N'怒'),
  (2, N'率', N'率'),
  (2, N'異', N'異'),
  (2, N'北', N'北'),
  (2, N'磻', N'磻'),
  (2, N'便', N'便'),
  (2, N'復', N'復'),
  (2, N'不', N'不'),
  (2, N'泌', N'泌'),
  (2, N'數', N'數'),
  (2, N'索', N'索'),
  (2, N'參', N'參'),
  (2, N'塞', N'塞'),
  (2, N'省', N'省'),
  (2, N'葉', N'葉'),
  (2, N'說', N'說'),
  (2, N'殺', N'殺'),
  (2, N'辰', N'辰'),
  (2, N'沈', N'沈'),
  (2, N'拾', N'拾'),
  (2, N'若', N'若'),
  (2, N'掠', N'掠'),
  (2, N'略', N'略'),
  (2, N'亮', N'亮'),
  (2, N'兩', N'兩'),
  (2, N'凉', N'凉'),
  (2, N'梁', N'梁'),
  (2, N'糧', N'糧'),
  (2, N'良', N'良'),
  (2, N'諒', N'諒'),
  (2, N'量', N'量'),
  (2, N'勵', N'勵'),
  (2, N'呂', N'呂'),
  (2, N'女', N'女'),
  (2, N'廬', N'廬'),
  (2, N'旅', N'旅'),
  (2, N'濾', N'濾'),
  (2, N'礪', N'礪'),
  (2, N'閭', N'閭'),
  (2, N'驪', N'驪'),
  (2, N'麗', N'麗'),
  (2, N'黎', N'黎'),
  (2, N'力', N'力'),
  (2, N'曆', N'曆');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'歷', N'歷'),
  (2, N'轢', N'轢'),
  (2, N'年', N'年'),
  (2, N'憐', N'憐'),
  (2, N'戀', N'戀'),
  (2, N'撚', N'撚'),
  (2, N'漣', N'漣'),
  (2, N'煉', N'煉'),
  (2, N'璉', N'璉'),
  (2, N'秊', N'秊'),
  (2, N'練', N'練'),
  (2, N'聯', N'聯'),
  (2, N'輦', N'輦'),
  (2, N'蓮', N'蓮'),
  (2, N'連', N'連'),
  (2, N'鍊', N'鍊'),
  (2, N'列', N'列'),
  (2, N'劣', N'劣'),
  (2, N'咽', N'咽'),
  (2, N'烈', N'烈'),
  (2, N'裂', N'裂'),
  (2, N'說', N'說'),
  (2, N'廉', N'廉'),
  (2, N'念', N'念'),
  (2, N'捻', N'捻'),
  (2, N'殮', N'殮'),
  (2, N'簾', N'簾'),
  (2, N'獵', N'獵'),
  (2, N'令', N'令'),
  (2, N'囹', N'囹'),
  (2, N'寧', N'寧'),
  (2, N'嶺', N'嶺'),
  (2, N'怜', N'怜'),
  (2, N'玲', N'玲'),
  (2, N'瑩', N'瑩'),
  (2, N'羚', N'羚'),
  (2, N'聆', N'聆'),
  (2, N'鈴', N'鈴'),
  (2, N'零', N'零'),
  (2, N'靈', N'靈'),
  (2, N'領', N'領'),
  (2, N'例', N'例'),
  (2, N'禮', N'禮'),
  (2, N'醴', N'醴'),
  (2, N'隸', N'隸'),
  (2, N'惡', N'惡'),
  (2, N'了', N'了'),
  (2, N'僚', N'僚'),
  (2, N'寮', N'寮'),
  (2, N'尿', N'尿'),
  (2, N'料', N'料'),
  (2, N'樂', N'樂'),
  (2, N'燎', N'燎'),
  (2, N'療', N'療'),
  (2, N'蓼', N'蓼'),
  (2, N'遼', N'遼'),
  (2, N'龍', N'龍'),
  (2, N'暈', N'暈'),
  (2, N'阮', N'阮'),
  (2, N'劉', N'劉'),
  (2, N'杻', N'杻'),
  (2, N'柳', N'柳'),
  (2, N'流', N'流'),
  (2, N'溜', N'溜'),
  (2, N'琉', N'琉'),
  (2, N'留', N'留'),
  (2, N'硫', N'硫'),
  (2, N'紐', N'紐'),
  (2, N'類', N'類'),
  (2, N'六', N'六'),
  (2, N'戮', N'戮'),
  (2, N'陸', N'陸'),
  (2, N'倫', N'倫'),
  (2, N'崙', N'崙'),
  (2, N'淪', N'淪'),
  (2, N'輪', N'輪'),
  (2, N'律', N'律'),
  (2, N'慄', N'慄'),
  (2, N'栗', N'栗'),
  (2, N'率', N'率'),
  (2, N'隆', N'隆'),
  (2, N'利', N'利'),
  (2, N'吏', N'吏'),
  (2, N'履', N'履'),
  (2, N'易', N'易'),
  (2, N'李', N'李'),
  (2, N'梨', N'梨'),
  (2, N'泥', N'泥'),
  (2, N'理', N'理'),
  (2, N'痢', N'痢'),
  (2, N'罹', N'罹'),
  (2, N'裏', N'裏'),
  (2, N'裡', N'裡'),
  (2, N'里', N'里'),
  (2, N'離', N'離'),
  (2, N'匿', N'匿'),
  (2, N'溺', N'溺'),
  (2, N'吝', N'吝'),
  (2, N'燐', N'燐'),
  (2, N'璘', N'璘'),
  (2, N'藺', N'藺'),
  (2, N'隣', N'隣'),
  (2, N'鱗', N'鱗'),
  (2, N'麟', N'麟'),
  (2, N'林', N'林'),
  (2, N'淋', N'淋'),
  (2, N'臨', N'臨'),
  (2, N'立', N'立'),
  (2, N'笠', N'笠'),
  (2, N'粒', N'粒'),
  (2, N'狀', N'狀'),
  (2, N'炙', N'炙'),
  (2, N'識', N'識'),
  (2, N'什', N'什'),
  (2, N'茶', N'茶'),
  (2, N'刺', N'刺'),
  (2, N'切', N'切'),
  (2, N'度', N'度'),
  (2, N'拓', N'拓'),
  (2, N'糖', N'糖'),
  (2, N'宅', N'宅'),
  (2, N'洞', N'洞'),
  (2, N'暴', N'暴'),
  (2, N'輻', N'輻'),
  (2, N'行', N'行'),
  (2, N'降', N'降'),
  (2, N'見', N'見'),
  (2, N'廓', N'廓'),
  (2, N'兀', N'兀'),
  (2, N'嗀', N'嗀'),
  (2, N'塚', N'塚'),
  (2, N'晴', N'晴'),
  (2, N'凞', N'凞'),
  (2, N'猪', N'猪'),
  (2, N'益', N'益'),
  (2, N'礼', N'礼'),
  (2, N'神', N'神'),
  (2, N'祥', N'祥'),
  (2, N'福', N'福'),
  (2, N'靖', N'靖'),
  (2, N'精', N'精'),
  (2, N'羽', N'羽'),
  (2, N'蘒', N'蘒'),
  (2, N'諸', N'諸'),
  (2, N'逸', N'逸'),
  (2, N'都', N'都'),
  (2, N'飯', N'飯'),
  (2, N'飼', N'飼'),
  (2, N'館', N'館'),
  (2, N'鶴', N'鶴'),
  (2, N'郞', N'郞'),
  (2, N'隷', N'隷'),
  (2, N'侮', N'侮'),
  (2, N'僧', N'僧'),
  (2, N'免', N'免'),
  (2, N'勉', N'勉'),
  (2, N'勤', N'勤'),
  (2, N'卑', N'卑'),
  (2, N'喝', N'喝'),
  (2, N'嘆', N'嘆'),
  (2, N'器', N'器'),
  (2, N'塀', N'塀'),
  (2, N'墨', N'墨'),
  (2, N'層', N'層'),
  (2, N'屮', N'屮'),
  (2, N'悔', N'悔'),
  (2, N'慨', N'慨'),
  (2, N'憎', N'憎'),
  (2, N'懲', N'懲'),
  (2, N'敏', N'敏'),
  (2, N'既', N'既'),
  (2, N'暑', N'暑'),
  (2, N'梅', N'梅'),
  (2, N'海', N'海'),
  (2, N'渚', N'渚'),
  (2, N'漢', N'漢'),
  (2, N'煮', N'煮'),
  (2, N'爫', N'爫'),
  (2, N'琢', N'琢'),
  (2, N'碑', N'碑'),
  (2, N'社', N'社'),
  (2, N'祉', N'祉'),
  (2, N'祈', N'祈'),
  (2, N'祐', N'祐'),
  (2, N'祖', N'祖'),
  (2, N'祝', N'祝'),
  (2, N'禍', N'禍'),
  (2, N'禎', N'禎'),
  (2, N'穀', N'穀'),
  (2, N'突', N'突'),
  (2, N'節', N'節'),
  (2, N'練', N'練'),
  (2, N'縉', N'縉'),
  (2, N'繁', N'繁'),
  (2, N'署', N'署'),
  (2, N'者', N'者'),
  (2, N'臭', N'臭'),
  (2, N'艹', N'艹'),
  (2, N'艹', N'艹'),
  (2, N'著', N'著');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, N'褐', N'褐'),
  (2, N'視', N'視'),
  (2, N'謁', N'謁'),
  (2, N'謹', N'謹'),
  (2, N'賓', N'賓'),
  (2, N'贈', N'贈'),
  (2, N'辶', N'辶'),
  (2, N'逸', N'逸'),
  (2, N'難', N'難'),
  (2, N'響', N'響'),
  (2, N'頻', N'頻'),
  (2, N'恵', N'恵'),
  (2, N'𤋮', NCHAR(55376) + NCHAR(57070)),
  (2, N'舘', N'舘'),
  (2, N'並', N'並'),
  (2, N'况', N'况'),
  (2, N'全', N'全'),
  (2, N'侀', N'侀'),
  (2, N'充', N'充'),
  (2, N'冀', N'冀'),
  (2, N'勇', N'勇'),
  (2, N'勺', N'勺'),
  (2, N'喝', N'喝'),
  (2, N'啕', N'啕'),
  (2, N'喙', N'喙'),
  (2, N'嗢', N'嗢'),
  (2, N'塚', N'塚'),
  (2, N'墳', N'墳'),
  (2, N'奄', N'奄'),
  (2, N'奔', N'奔'),
  (2, N'婢', N'婢'),
  (2, N'嬨', N'嬨'),
  (2, N'廒', N'廒'),
  (2, N'廙', N'廙'),
  (2, N'彩', N'彩'),
  (2, N'徭', N'徭'),
  (2, N'惘', N'惘'),
  (2, N'慎', N'慎'),
  (2, N'愈', N'愈'),
  (2, N'憎', N'憎'),
  (2, N'慠', N'慠'),
  (2, N'懲', N'懲'),
  (2, N'戴', N'戴'),
  (2, N'揄', N'揄'),
  (2, N'搜', N'搜'),
  (2, N'摒', N'摒'),
  (2, N'敖', N'敖'),
  (2, N'晴', N'晴'),
  (2, N'朗', N'朗'),
  (2, N'望', N'望'),
  (2, N'杖', N'杖'),
  (2, N'歹', N'歹'),
  (2, N'殺', N'殺'),
  (2, N'流', N'流'),
  (2, N'滛', N'滛'),
  (2, N'滋', N'滋'),
  (2, N'漢', N'漢'),
  (2, N'瀞', N'瀞'),
  (2, N'煮', N'煮'),
  (2, N'瞧', N'瞧'),
  (2, N'爵', N'爵'),
  (2, N'犯', N'犯'),
  (2, N'猪', N'猪'),
  (2, N'瑱', N'瑱'),
  (2, N'甆', N'甆'),
  (2, N'画', N'画'),
  (2, N'瘝', N'瘝'),
  (2, N'瘟', N'瘟'),
  (2, N'益', N'益'),
  (2, N'盛', N'盛'),
  (2, N'直', N'直'),
  (2, N'睊', N'睊'),
  (2, N'着', N'着'),
  (2, N'磌', N'磌'),
  (2, N'窱', N'窱'),
  (2, N'節', N'節'),
  (2, N'类', N'类'),
  (2, N'絛', N'絛'),
  (2, N'練', N'練'),
  (2, N'缾', N'缾'),
  (2, N'者', N'者'),
  (2, N'荒', N'荒'),
  (2, N'華', N'華'),
  (2, N'蝹', N'蝹'),
  (2, N'襁', N'襁'),
  (2, N'覆', N'覆'),
  (2, N'視', N'視'),
  (2, N'調', N'調'),
  (2, N'諸', N'諸'),
  (2, N'請', N'請'),
  (2, N'謁', N'謁'),
  (2, N'諾', N'諾'),
  (2, N'諭', N'諭'),
  (2, N'謹', N'謹'),
  (2, N'變', N'變'),
  (2, N'贈', N'贈'),
  (2, N'輸', N'輸'),
  (2, N'遲', N'遲'),
  (2, N'醙', N'醙'),
  (2, N'鉶', N'鉶'),
  (2, N'陼', N'陼'),
  (2, N'難', N'難'),
  (2, N'靖', N'靖'),
  (2, N'韛', N'韛'),
  (2, N'響', N'響'),
  (2, N'頋', N'頋'),
  (2, N'頻', N'頻'),
  (2, N'鬒', N'鬒'),
  (2, N'龜', N'龜'),
  (2, N'𢡊', NCHAR(55370) + NCHAR(56394)),
  (2, N'𢡄', NCHAR(55370) + NCHAR(56388)),
  (2, N'𣏕', NCHAR(55372) + NCHAR(57301)),
  (2, N'㮝', N'㮝'),
  (2, N'䀘', N'䀘'),
  (2, N'䀹', N'䀹'),
  (2, N'𥉉', NCHAR(55380) + NCHAR(56905)),
  (2, N'𥳐', NCHAR(55383) + NCHAR(56528)),
  (2, N'𧻓', NCHAR(55391) + NCHAR(57043)),
  (2, N'齃', N'齃'),
  (2, N'龎', N'龎'),
  (2, N'ﬀ', N'ff'),
  (2, N'ﬁ', N'fi'),
  (2, N'ﬂ', N'fl'),
  (2, N'ﬃ', N'ffi'),
  (2, N'ﬄ', N'ffl'),
  (2, N'ﬅ', N'ſt'),
  (2, N'ﬆ', N'st'),
  (2, NCHAR(55422) + NCHAR(56320), N'丽'),
  (2, NCHAR(55422) + NCHAR(56321), N'丸'),
  (2, NCHAR(55422) + NCHAR(56322), N'乁'),
  (2, NCHAR(55422) + NCHAR(56323), NCHAR(55360) + NCHAR(56610)),
  (2, NCHAR(55422) + NCHAR(56324), N'你'),
  (2, NCHAR(55422) + NCHAR(56325), N'侮'),
  (2, NCHAR(55422) + NCHAR(56326), N'侻'),
  (2, NCHAR(55422) + NCHAR(56327), N'倂'),
  (2, NCHAR(55422) + NCHAR(56328), N'偺'),
  (2, NCHAR(55422) + NCHAR(56329), N'備'),
  (2, NCHAR(55422) + NCHAR(56330), N'僧'),
  (2, NCHAR(55422) + NCHAR(56331), N'像'),
  (2, NCHAR(55422) + NCHAR(56332), N'㒞'),
  (2, NCHAR(55422) + NCHAR(56333), NCHAR(55361) + NCHAR(56890)),
  (2, NCHAR(55422) + NCHAR(56334), N'免'),
  (2, NCHAR(55422) + NCHAR(56335), N'兔'),
  (2, NCHAR(55422) + NCHAR(56336), N'兤'),
  (2, NCHAR(55422) + NCHAR(56337), N'具'),
  (2, NCHAR(55422) + NCHAR(56338), NCHAR(55361) + NCHAR(56604)),
  (2, NCHAR(55422) + NCHAR(56339), N'㒹'),
  (2, NCHAR(55422) + NCHAR(56340), N'內'),
  (2, NCHAR(55422) + NCHAR(56341), N'再'),
  (2, NCHAR(55422) + NCHAR(56342), NCHAR(55361) + NCHAR(56651)),
  (2, NCHAR(55422) + NCHAR(56343), N'冗'),
  (2, NCHAR(55422) + NCHAR(56344), N'冤'),
  (2, NCHAR(55422) + NCHAR(56345), N'仌'),
  (2, NCHAR(55422) + NCHAR(56346), N'冬'),
  (2, NCHAR(55422) + NCHAR(56347), N'况'),
  (2, NCHAR(55422) + NCHAR(56348), NCHAR(55396) + NCHAR(56799)),
  (2, NCHAR(55422) + NCHAR(56349), N'凵'),
  (2, NCHAR(55422) + NCHAR(56350), N'刃'),
  (2, NCHAR(55422) + NCHAR(56351), N'㓟'),
  (2, NCHAR(55422) + NCHAR(56352), N'刻'),
  (2, NCHAR(55422) + NCHAR(56353), N'剆'),
  (2, NCHAR(55422) + NCHAR(56354), N'割'),
  (2, NCHAR(55422) + NCHAR(56355), N'剷'),
  (2, NCHAR(55422) + NCHAR(56356), N'㔕'),
  (2, NCHAR(55422) + NCHAR(56357), N'勇'),
  (2, NCHAR(55422) + NCHAR(56358), N'勉'),
  (2, NCHAR(55422) + NCHAR(56359), N'勤'),
  (2, NCHAR(55422) + NCHAR(56360), N'勺'),
  (2, NCHAR(55422) + NCHAR(56361), N'包'),
  (2, NCHAR(55422) + NCHAR(56362), N'匆'),
  (2, NCHAR(55422) + NCHAR(56363), N'北'),
  (2, NCHAR(55422) + NCHAR(56364), N'卉'),
  (2, NCHAR(55422) + NCHAR(56365), N'卑'),
  (2, NCHAR(55422) + NCHAR(56366), N'博'),
  (2, NCHAR(55422) + NCHAR(56367), N'即'),
  (2, NCHAR(55422) + NCHAR(56368), N'卽'),
  (2, NCHAR(55422) + NCHAR(56369), N'卿'),
  (2, NCHAR(55422) + NCHAR(56370), N'卿'),
  (2, NCHAR(55422) + NCHAR(56371), N'卿'),
  (2, NCHAR(55422) + NCHAR(56372), NCHAR(55362) + NCHAR(56876)),
  (2, NCHAR(55422) + NCHAR(56373), N'灰'),
  (2, NCHAR(55422) + NCHAR(56374), N'及'),
  (2, NCHAR(55422) + NCHAR(56375), N'叟'),
  (2, NCHAR(55422) + NCHAR(56376), NCHAR(55362) + NCHAR(57187)),
  (2, NCHAR(55422) + NCHAR(56377), N'叫'),
  (2, NCHAR(55422) + NCHAR(56378), N'叱'),
  (2, NCHAR(55422) + NCHAR(56379), N'吆'),
  (2, NCHAR(55422) + NCHAR(56380), N'咞'),
  (2, NCHAR(55422) + NCHAR(56381), N'吸'),
  (2, NCHAR(55422) + NCHAR(56382), N'呈'),
  (2, NCHAR(55422) + NCHAR(56383), N'周'),
  (2, NCHAR(55422) + NCHAR(56384), N'咢'),
  (2, NCHAR(55422) + NCHAR(56385), N'哶'),
  (2, NCHAR(55422) + NCHAR(56386), N'唐'),
  (2, NCHAR(55422) + NCHAR(56387), N'啓'),
  (2, NCHAR(55422) + NCHAR(56388), N'啣'),
  (2, NCHAR(55422) + NCHAR(56389), N'善'),
  (2, NCHAR(55422) + NCHAR(56390), N'善'),
  (2, NCHAR(55422) + NCHAR(56391), N'喙'),
  (2, NCHAR(55422) + NCHAR(56392), N'喫');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, NCHAR(55422) + NCHAR(56393), N'喳'),
  (2, NCHAR(55422) + NCHAR(56394), N'嗂'),
  (2, NCHAR(55422) + NCHAR(56395), N'圖'),
  (2, NCHAR(55422) + NCHAR(56396), N'嘆'),
  (2, NCHAR(55422) + NCHAR(56397), N'圗'),
  (2, NCHAR(55422) + NCHAR(56398), N'噑'),
  (2, NCHAR(55422) + NCHAR(56399), N'噴'),
  (2, NCHAR(55422) + NCHAR(56400), N'切'),
  (2, NCHAR(55422) + NCHAR(56401), N'壮'),
  (2, NCHAR(55422) + NCHAR(56402), N'城'),
  (2, NCHAR(55422) + NCHAR(56403), N'埴'),
  (2, NCHAR(55422) + NCHAR(56404), N'堍'),
  (2, NCHAR(55422) + NCHAR(56405), N'型'),
  (2, NCHAR(55422) + NCHAR(56406), N'堲'),
  (2, NCHAR(55422) + NCHAR(56407), N'報'),
  (2, NCHAR(55422) + NCHAR(56408), N'墬'),
  (2, NCHAR(55422) + NCHAR(56409), NCHAR(55365) + NCHAR(56548)),
  (2, NCHAR(55422) + NCHAR(56410), N'売'),
  (2, NCHAR(55422) + NCHAR(56411), N'壷'),
  (2, NCHAR(55422) + NCHAR(56412), N'夆'),
  (2, NCHAR(55422) + NCHAR(56413), N'多'),
  (2, NCHAR(55422) + NCHAR(56414), N'夢'),
  (2, NCHAR(55422) + NCHAR(56415), N'奢'),
  (2, NCHAR(55422) + NCHAR(56416), NCHAR(55365) + NCHAR(57000)),
  (2, NCHAR(55422) + NCHAR(56417), NCHAR(55365) + NCHAR(57066)),
  (2, NCHAR(55422) + NCHAR(56418), N'姬'),
  (2, NCHAR(55422) + NCHAR(56419), N'娛'),
  (2, NCHAR(55422) + NCHAR(56420), N'娧'),
  (2, NCHAR(55422) + NCHAR(56421), N'姘'),
  (2, NCHAR(55422) + NCHAR(56422), N'婦'),
  (2, NCHAR(55422) + NCHAR(56423), N'㛮'),
  (2, NCHAR(55422) + NCHAR(56424), N'㛼'),
  (2, NCHAR(55422) + NCHAR(56425), N'嬈'),
  (2, NCHAR(55422) + NCHAR(56426), N'嬾'),
  (2, NCHAR(55422) + NCHAR(56427), N'嬾'),
  (2, NCHAR(55422) + NCHAR(56428), NCHAR(55366) + NCHAR(56776)),
  (2, NCHAR(55422) + NCHAR(56429), N'寃'),
  (2, NCHAR(55422) + NCHAR(56430), N'寘'),
  (2, NCHAR(55422) + NCHAR(56431), N'寧'),
  (2, NCHAR(55422) + NCHAR(56432), N'寳'),
  (2, NCHAR(55422) + NCHAR(56433), NCHAR(55366) + NCHAR(57112)),
  (2, NCHAR(55422) + NCHAR(56434), N'寿'),
  (2, NCHAR(55422) + NCHAR(56435), N'将'),
  (2, NCHAR(55422) + NCHAR(56436), N'当'),
  (2, NCHAR(55422) + NCHAR(56437), N'尢'),
  (2, NCHAR(55422) + NCHAR(56438), N'㞁'),
  (2, NCHAR(55422) + NCHAR(56439), N'屠'),
  (2, NCHAR(55422) + NCHAR(56440), N'屮'),
  (2, NCHAR(55422) + NCHAR(56441), N'峀'),
  (2, NCHAR(55422) + NCHAR(56442), N'岍'),
  (2, NCHAR(55422) + NCHAR(56443), NCHAR(55367) + NCHAR(56804)),
  (2, NCHAR(55422) + NCHAR(56444), N'嵃'),
  (2, NCHAR(55422) + NCHAR(56445), NCHAR(55367) + NCHAR(56806)),
  (2, NCHAR(55422) + NCHAR(56446), N'嵮'),
  (2, NCHAR(55422) + NCHAR(56447), N'嵫'),
  (2, NCHAR(55422) + NCHAR(56448), N'嵼'),
  (2, NCHAR(55422) + NCHAR(56449), N'巡'),
  (2, NCHAR(55422) + NCHAR(56450), N'巢'),
  (2, NCHAR(55422) + NCHAR(56451), N'㠯'),
  (2, NCHAR(55422) + NCHAR(56452), N'巽'),
  (2, NCHAR(55422) + NCHAR(56453), N'帨'),
  (2, NCHAR(55422) + NCHAR(56454), N'帽'),
  (2, NCHAR(55422) + NCHAR(56455), N'幩'),
  (2, NCHAR(55422) + NCHAR(56456), N'㡢'),
  (2, NCHAR(55422) + NCHAR(56457), NCHAR(55368) + NCHAR(56707)),
  (2, NCHAR(55422) + NCHAR(56458), N'㡼'),
  (2, NCHAR(55422) + NCHAR(56459), N'庰'),
  (2, NCHAR(55422) + NCHAR(56460), N'庳'),
  (2, NCHAR(55422) + NCHAR(56461), N'庶'),
  (2, NCHAR(55422) + NCHAR(56462), N'廊'),
  (2, NCHAR(55422) + NCHAR(56463), NCHAR(55400) + NCHAR(57234)),
  (2, NCHAR(55422) + NCHAR(56464), N'廾'),
  (2, NCHAR(55422) + NCHAR(56465), NCHAR(55368) + NCHAR(57137)),
  (2, NCHAR(55422) + NCHAR(56466), NCHAR(55368) + NCHAR(57137)),
  (2, NCHAR(55422) + NCHAR(56467), N'舁'),
  (2, NCHAR(55422) + NCHAR(56468), N'弢'),
  (2, NCHAR(55422) + NCHAR(56469), N'弢'),
  (2, NCHAR(55422) + NCHAR(56470), N'㣇'),
  (2, NCHAR(55422) + NCHAR(56471), NCHAR(55372) + NCHAR(57016)),
  (2, NCHAR(55422) + NCHAR(56472), NCHAR(55384) + NCHAR(56794)),
  (2, NCHAR(55422) + NCHAR(56473), N'形'),
  (2, NCHAR(55422) + NCHAR(56474), N'彫'),
  (2, NCHAR(55422) + NCHAR(56475), N'㣣'),
  (2, NCHAR(55422) + NCHAR(56476), N'徚'),
  (2, NCHAR(55422) + NCHAR(56477), N'忍'),
  (2, NCHAR(55422) + NCHAR(56478), N'志'),
  (2, NCHAR(55422) + NCHAR(56479), N'忹'),
  (2, NCHAR(55422) + NCHAR(56480), N'悁'),
  (2, NCHAR(55422) + NCHAR(56481), N'㤺'),
  (2, NCHAR(55422) + NCHAR(56482), N'㤜'),
  (2, NCHAR(55422) + NCHAR(56483), N'悔'),
  (2, NCHAR(55422) + NCHAR(56484), NCHAR(55369) + NCHAR(57044)),
  (2, NCHAR(55422) + NCHAR(56485), N'惇'),
  (2, NCHAR(55422) + NCHAR(56486), N'慈'),
  (2, NCHAR(55422) + NCHAR(56487), N'慌'),
  (2, NCHAR(55422) + NCHAR(56488), N'慎'),
  (2, NCHAR(55422) + NCHAR(56489), N'慌'),
  (2, NCHAR(55422) + NCHAR(56490), N'慺'),
  (2, NCHAR(55422) + NCHAR(56491), N'憎'),
  (2, NCHAR(55422) + NCHAR(56492), N'憲'),
  (2, NCHAR(55422) + NCHAR(56493), N'憤'),
  (2, NCHAR(55422) + NCHAR(56494), N'憯'),
  (2, NCHAR(55422) + NCHAR(56495), N'懞'),
  (2, NCHAR(55422) + NCHAR(56496), N'懲'),
  (2, NCHAR(55422) + NCHAR(56497), N'懶'),
  (2, NCHAR(55422) + NCHAR(56498), N'成'),
  (2, NCHAR(55422) + NCHAR(56499), N'戛'),
  (2, NCHAR(55422) + NCHAR(56500), N'扝'),
  (2, NCHAR(55422) + NCHAR(56501), N'抱'),
  (2, NCHAR(55422) + NCHAR(56502), N'拔'),
  (2, NCHAR(55422) + NCHAR(56503), N'捐'),
  (2, NCHAR(55422) + NCHAR(56504), NCHAR(55370) + NCHAR(57100)),
  (2, NCHAR(55422) + NCHAR(56505), N'挽'),
  (2, NCHAR(55422) + NCHAR(56506), N'拼'),
  (2, NCHAR(55422) + NCHAR(56507), N'捨'),
  (2, NCHAR(55422) + NCHAR(56508), N'掃'),
  (2, NCHAR(55422) + NCHAR(56509), N'揤'),
  (2, NCHAR(55422) + NCHAR(56510), NCHAR(55370) + NCHAR(57329)),
  (2, NCHAR(55422) + NCHAR(56511), N'搢'),
  (2, NCHAR(55422) + NCHAR(56512), N'揅'),
  (2, NCHAR(55422) + NCHAR(56513), N'掩'),
  (2, NCHAR(55422) + NCHAR(56514), N'㨮'),
  (2, NCHAR(55422) + NCHAR(56515), N'摩'),
  (2, NCHAR(55422) + NCHAR(56516), N'摾'),
  (2, NCHAR(55422) + NCHAR(56517), N'撝'),
  (2, NCHAR(55422) + NCHAR(56518), N'摷'),
  (2, NCHAR(55422) + NCHAR(56519), N'㩬'),
  (2, NCHAR(55422) + NCHAR(56520), N'敏'),
  (2, NCHAR(55422) + NCHAR(56521), N'敬'),
  (2, NCHAR(55422) + NCHAR(56522), NCHAR(55372) + NCHAR(56330)),
  (2, NCHAR(55422) + NCHAR(56523), N'旣'),
  (2, NCHAR(55422) + NCHAR(56524), N'書'),
  (2, NCHAR(55422) + NCHAR(56525), N'晉'),
  (2, NCHAR(55422) + NCHAR(56526), N'㬙'),
  (2, NCHAR(55422) + NCHAR(56527), N'暑'),
  (2, NCHAR(55422) + NCHAR(56528), N'㬈'),
  (2, NCHAR(55422) + NCHAR(56529), N'㫤'),
  (2, NCHAR(55422) + NCHAR(56530), N'冒'),
  (2, NCHAR(55422) + NCHAR(56531), N'冕'),
  (2, NCHAR(55422) + NCHAR(56532), N'最'),
  (2, NCHAR(55422) + NCHAR(56533), N'暜'),
  (2, NCHAR(55422) + NCHAR(56534), N'肭'),
  (2, NCHAR(55422) + NCHAR(56535), N'䏙'),
  (2, NCHAR(55422) + NCHAR(56536), N'朗'),
  (2, NCHAR(55422) + NCHAR(56537), N'望'),
  (2, NCHAR(55422) + NCHAR(56538), N'朡'),
  (2, NCHAR(55422) + NCHAR(56539), N'杞'),
  (2, NCHAR(55422) + NCHAR(56540), N'杓'),
  (2, NCHAR(55422) + NCHAR(56541), NCHAR(55372) + NCHAR(57283)),
  (2, NCHAR(55422) + NCHAR(56542), N'㭉'),
  (2, NCHAR(55422) + NCHAR(56543), N'柺'),
  (2, NCHAR(55422) + NCHAR(56544), N'枅'),
  (2, NCHAR(55422) + NCHAR(56545), N'桒'),
  (2, NCHAR(55422) + NCHAR(56546), N'梅'),
  (2, NCHAR(55422) + NCHAR(56547), NCHAR(55373) + NCHAR(56429)),
  (2, NCHAR(55422) + NCHAR(56548), N'梎'),
  (2, NCHAR(55422) + NCHAR(56549), N'栟'),
  (2, NCHAR(55422) + NCHAR(56550), N'椔'),
  (2, NCHAR(55422) + NCHAR(56551), N'㮝'),
  (2, NCHAR(55422) + NCHAR(56552), N'楂'),
  (2, NCHAR(55422) + NCHAR(56553), N'榣'),
  (2, NCHAR(55422) + NCHAR(56554), N'槪'),
  (2, NCHAR(55422) + NCHAR(56555), N'檨'),
  (2, NCHAR(55422) + NCHAR(56556), NCHAR(55373) + NCHAR(56995)),
  (2, NCHAR(55422) + NCHAR(56557), N'櫛'),
  (2, NCHAR(55422) + NCHAR(56558), N'㰘'),
  (2, NCHAR(55422) + NCHAR(56559), N'次'),
  (2, NCHAR(55422) + NCHAR(56560), NCHAR(55374) + NCHAR(56487)),
  (2, NCHAR(55422) + NCHAR(56561), N'歔'),
  (2, NCHAR(55422) + NCHAR(56562), N'㱎'),
  (2, NCHAR(55422) + NCHAR(56563), N'歲'),
  (2, NCHAR(55422) + NCHAR(56564), N'殟'),
  (2, NCHAR(55422) + NCHAR(56565), N'殺'),
  (2, NCHAR(55422) + NCHAR(56566), N'殻'),
  (2, NCHAR(55422) + NCHAR(56567), NCHAR(55374) + NCHAR(56973)),
  (2, NCHAR(55422) + NCHAR(56568), NCHAR(55367) + NCHAR(56587)),
  (2, NCHAR(55422) + NCHAR(56569), NCHAR(55374) + NCHAR(57082)),
  (2, NCHAR(55422) + NCHAR(56570), N'汎'),
  (2, NCHAR(55422) + NCHAR(56571), NCHAR(55375) + NCHAR(56508)),
  (2, NCHAR(55422) + NCHAR(56572), N'沿'),
  (2, NCHAR(55422) + NCHAR(56573), N'泍'),
  (2, NCHAR(55422) + NCHAR(56574), N'汧'),
  (2, NCHAR(55422) + NCHAR(56575), N'洖'),
  (2, NCHAR(55422) + NCHAR(56576), N'派'),
  (2, NCHAR(55422) + NCHAR(56577), N'海'),
  (2, NCHAR(55422) + NCHAR(56578), N'流'),
  (2, NCHAR(55422) + NCHAR(56579), N'浩'),
  (2, NCHAR(55422) + NCHAR(56580), N'浸'),
  (2, NCHAR(55422) + NCHAR(56581), N'涅'),
  (2, NCHAR(55422) + NCHAR(56582), NCHAR(55375) + NCHAR(56606)),
  (2, NCHAR(55422) + NCHAR(56583), N'洴'),
  (2, NCHAR(55422) + NCHAR(56584), N'港'),
  (2, NCHAR(55422) + NCHAR(56585), N'湮'),
  (2, NCHAR(55422) + NCHAR(56586), N'㴳'),
  (2, NCHAR(55422) + NCHAR(56587), N'滋'),
  (2, NCHAR(55422) + NCHAR(56588), N'滇'),
  (2, NCHAR(55422) + NCHAR(56589), NCHAR(55375) + NCHAR(57041)),
  (2, NCHAR(55422) + NCHAR(56590), N'淹'),
  (2, NCHAR(55422) + NCHAR(56591), N'潮'),
  (2, NCHAR(55422) + NCHAR(56592), NCHAR(55375) + NCHAR(57182));
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, NCHAR(55422) + NCHAR(56593), NCHAR(55375) + NCHAR(57230)),
  (2, NCHAR(55422) + NCHAR(56594), N'濆'),
  (2, NCHAR(55422) + NCHAR(56595), N'瀹'),
  (2, NCHAR(55422) + NCHAR(56596), N'瀞'),
  (2, NCHAR(55422) + NCHAR(56597), N'瀛'),
  (2, NCHAR(55422) + NCHAR(56598), N'㶖'),
  (2, NCHAR(55422) + NCHAR(56599), N'灊'),
  (2, NCHAR(55422) + NCHAR(56600), N'災'),
  (2, NCHAR(55422) + NCHAR(56601), N'灷'),
  (2, NCHAR(55422) + NCHAR(56602), N'炭'),
  (2, NCHAR(55422) + NCHAR(56603), NCHAR(55361) + NCHAR(56613)),
  (2, NCHAR(55422) + NCHAR(56604), N'煅'),
  (2, NCHAR(55422) + NCHAR(56605), NCHAR(55376) + NCHAR(56931)),
  (2, NCHAR(55422) + NCHAR(56606), N'熜'),
  (2, NCHAR(55422) + NCHAR(56607), NCHAR(55376) + NCHAR(57259)),
  (2, NCHAR(55422) + NCHAR(56608), N'爨'),
  (2, NCHAR(55422) + NCHAR(56609), N'爵'),
  (2, NCHAR(55422) + NCHAR(56610), N'牐'),
  (2, NCHAR(55422) + NCHAR(56611), NCHAR(55377) + NCHAR(56840)),
  (2, NCHAR(55422) + NCHAR(56612), N'犀'),
  (2, NCHAR(55422) + NCHAR(56613), N'犕'),
  (2, NCHAR(55422) + NCHAR(56614), NCHAR(55377) + NCHAR(57141)),
  (2, NCHAR(55422) + NCHAR(56615), NCHAR(55378) + NCHAR(56340)),
  (2, NCHAR(55422) + NCHAR(56616), N'獺'),
  (2, NCHAR(55422) + NCHAR(56617), N'王'),
  (2, NCHAR(55422) + NCHAR(56618), N'㺬'),
  (2, NCHAR(55422) + NCHAR(56619), N'玥'),
  (2, NCHAR(55422) + NCHAR(56620), N'㺸'),
  (2, NCHAR(55422) + NCHAR(56621), N'㺸'),
  (2, NCHAR(55422) + NCHAR(56622), N'瑇'),
  (2, NCHAR(55422) + NCHAR(56623), N'瑜'),
  (2, NCHAR(55422) + NCHAR(56624), N'瑱'),
  (2, NCHAR(55422) + NCHAR(56625), N'璅'),
  (2, NCHAR(55422) + NCHAR(56626), N'瓊'),
  (2, NCHAR(55422) + NCHAR(56627), N'㼛'),
  (2, NCHAR(55422) + NCHAR(56628), N'甤'),
  (2, NCHAR(55422) + NCHAR(56629), NCHAR(55379) + NCHAR(56374)),
  (2, NCHAR(55422) + NCHAR(56630), N'甾'),
  (2, NCHAR(55422) + NCHAR(56631), NCHAR(55379) + NCHAR(56466)),
  (2, NCHAR(55422) + NCHAR(56632), N'異'),
  (2, NCHAR(55422) + NCHAR(56633), NCHAR(55368) + NCHAR(56735)),
  (2, NCHAR(55422) + NCHAR(56634), N'瘐'),
  (2, NCHAR(55422) + NCHAR(56635), NCHAR(55379) + NCHAR(57249)),
  (2, NCHAR(55422) + NCHAR(56636), NCHAR(55379) + NCHAR(57272)),
  (2, NCHAR(55422) + NCHAR(56637), NCHAR(55380) + NCHAR(56388)),
  (2, NCHAR(55422) + NCHAR(56638), N'㿼'),
  (2, NCHAR(55422) + NCHAR(56639), N'䀈'),
  (2, NCHAR(55422) + NCHAR(56640), N'直'),
  (2, NCHAR(55422) + NCHAR(56641), NCHAR(55380) + NCHAR(56563)),
  (2, NCHAR(55422) + NCHAR(56642), NCHAR(55380) + NCHAR(56562)),
  (2, NCHAR(55422) + NCHAR(56643), NCHAR(55380) + NCHAR(56601)),
  (2, NCHAR(55422) + NCHAR(56644), NCHAR(55380) + NCHAR(56627)),
  (2, NCHAR(55422) + NCHAR(56645), N'眞'),
  (2, NCHAR(55422) + NCHAR(56646), N'真'),
  (2, NCHAR(55422) + NCHAR(56647), N'真'),
  (2, NCHAR(55422) + NCHAR(56648), N'睊'),
  (2, NCHAR(55422) + NCHAR(56649), N'䀹'),
  (2, NCHAR(55422) + NCHAR(56650), N'瞋'),
  (2, NCHAR(55422) + NCHAR(56651), N'䁆'),
  (2, NCHAR(55422) + NCHAR(56652), N'䂖'),
  (2, NCHAR(55422) + NCHAR(56653), NCHAR(55381) + NCHAR(56349)),
  (2, NCHAR(55422) + NCHAR(56654), N'硎'),
  (2, NCHAR(55422) + NCHAR(56655), N'碌'),
  (2, NCHAR(55422) + NCHAR(56656), N'磌'),
  (2, NCHAR(55422) + NCHAR(56657), N'䃣'),
  (2, NCHAR(55422) + NCHAR(56658), NCHAR(55381) + NCHAR(56870)),
  (2, NCHAR(55422) + NCHAR(56659), N'祖'),
  (2, NCHAR(55422) + NCHAR(56660), NCHAR(55381) + NCHAR(56986)),
  (2, NCHAR(55422) + NCHAR(56661), NCHAR(55381) + NCHAR(57029)),
  (2, NCHAR(55422) + NCHAR(56662), N'福'),
  (2, NCHAR(55422) + NCHAR(56663), N'秫'),
  (2, NCHAR(55422) + NCHAR(56664), N'䄯'),
  (2, NCHAR(55422) + NCHAR(56665), N'穀'),
  (2, NCHAR(55422) + NCHAR(56666), N'穊'),
  (2, NCHAR(55422) + NCHAR(56667), N'穏'),
  (2, NCHAR(55422) + NCHAR(56668), NCHAR(55382) + NCHAR(56700)),
  (2, NCHAR(55422) + NCHAR(56669), NCHAR(55382) + NCHAR(56999)),
  (2, NCHAR(55422) + NCHAR(56670), NCHAR(55382) + NCHAR(56999)),
  (2, NCHAR(55422) + NCHAR(56671), N'竮'),
  (2, NCHAR(55422) + NCHAR(56672), N'䈂'),
  (2, NCHAR(55422) + NCHAR(56673), NCHAR(55382) + NCHAR(57259)),
  (2, NCHAR(55422) + NCHAR(56674), N'篆'),
  (2, NCHAR(55422) + NCHAR(56675), N'築'),
  (2, NCHAR(55422) + NCHAR(56676), N'䈧'),
  (2, NCHAR(55422) + NCHAR(56677), NCHAR(55383) + NCHAR(56448)),
  (2, NCHAR(55422) + NCHAR(56678), N'糒'),
  (2, NCHAR(55422) + NCHAR(56679), N'䊠'),
  (2, NCHAR(55422) + NCHAR(56680), N'糨'),
  (2, NCHAR(55422) + NCHAR(56681), N'糣'),
  (2, NCHAR(55422) + NCHAR(56682), N'紀'),
  (2, NCHAR(55422) + NCHAR(56683), NCHAR(55383) + NCHAR(57222)),
  (2, NCHAR(55422) + NCHAR(56684), N'絣'),
  (2, NCHAR(55422) + NCHAR(56685), N'䌁'),
  (2, NCHAR(55422) + NCHAR(56686), N'緇'),
  (2, NCHAR(55422) + NCHAR(56687), N'縂'),
  (2, NCHAR(55422) + NCHAR(56688), N'繅'),
  (2, NCHAR(55422) + NCHAR(56689), N'䌴'),
  (2, NCHAR(55422) + NCHAR(56690), NCHAR(55384) + NCHAR(56872)),
  (2, NCHAR(55422) + NCHAR(56691), NCHAR(55384) + NCHAR(56903)),
  (2, NCHAR(55422) + NCHAR(56692), N'䍙'),
  (2, NCHAR(55422) + NCHAR(56693), NCHAR(55384) + NCHAR(57049)),
  (2, NCHAR(55422) + NCHAR(56694), N'罺'),
  (2, NCHAR(55422) + NCHAR(56695), NCHAR(55384) + NCHAR(57150)),
  (2, NCHAR(55422) + NCHAR(56696), N'羕'),
  (2, NCHAR(55422) + NCHAR(56697), N'翺'),
  (2, NCHAR(55422) + NCHAR(56698), N'者'),
  (2, NCHAR(55422) + NCHAR(56699), NCHAR(55385) + NCHAR(56538)),
  (2, NCHAR(55422) + NCHAR(56700), NCHAR(55385) + NCHAR(56611)),
  (2, NCHAR(55422) + NCHAR(56701), N'聠'),
  (2, NCHAR(55422) + NCHAR(56702), NCHAR(55385) + NCHAR(56744)),
  (2, NCHAR(55422) + NCHAR(56703), N'聰'),
  (2, NCHAR(55422) + NCHAR(56704), NCHAR(55372) + NCHAR(57183)),
  (2, NCHAR(55422) + NCHAR(56705), N'䏕'),
  (2, NCHAR(55422) + NCHAR(56706), N'育'),
  (2, NCHAR(55422) + NCHAR(56707), N'脃'),
  (2, NCHAR(55422) + NCHAR(56708), N'䐋'),
  (2, NCHAR(55422) + NCHAR(56709), N'脾'),
  (2, NCHAR(55422) + NCHAR(56710), N'媵'),
  (2, NCHAR(55422) + NCHAR(56711), NCHAR(55385) + NCHAR(57255)),
  (2, NCHAR(55422) + NCHAR(56712), NCHAR(55385) + NCHAR(57269)),
  (2, NCHAR(55422) + NCHAR(56713), NCHAR(55372) + NCHAR(57235)),
  (2, NCHAR(55422) + NCHAR(56714), NCHAR(55372) + NCHAR(57244)),
  (2, NCHAR(55422) + NCHAR(56715), N'舁'),
  (2, NCHAR(55422) + NCHAR(56716), N'舄'),
  (2, NCHAR(55422) + NCHAR(56717), N'辞'),
  (2, NCHAR(55422) + NCHAR(56718), N'䑫'),
  (2, NCHAR(55422) + NCHAR(56719), N'芑'),
  (2, NCHAR(55422) + NCHAR(56720), N'芋'),
  (2, NCHAR(55422) + NCHAR(56721), N'芝'),
  (2, NCHAR(55422) + NCHAR(56722), N'劳'),
  (2, NCHAR(55422) + NCHAR(56723), N'花'),
  (2, NCHAR(55422) + NCHAR(56724), N'芳'),
  (2, NCHAR(55422) + NCHAR(56725), N'芽'),
  (2, NCHAR(55422) + NCHAR(56726), N'苦'),
  (2, NCHAR(55422) + NCHAR(56727), NCHAR(55386) + NCHAR(57148)),
  (2, NCHAR(55422) + NCHAR(56728), N'若'),
  (2, NCHAR(55422) + NCHAR(56729), N'茝'),
  (2, NCHAR(55422) + NCHAR(56730), N'荣'),
  (2, NCHAR(55422) + NCHAR(56731), N'莭'),
  (2, NCHAR(55422) + NCHAR(56732), N'茣'),
  (2, NCHAR(55422) + NCHAR(56733), N'莽'),
  (2, NCHAR(55422) + NCHAR(56734), N'菧'),
  (2, NCHAR(55422) + NCHAR(56735), N'著'),
  (2, NCHAR(55422) + NCHAR(56736), N'荓'),
  (2, NCHAR(55422) + NCHAR(56737), N'菊'),
  (2, NCHAR(55422) + NCHAR(56738), N'菌'),
  (2, NCHAR(55422) + NCHAR(56739), N'菜'),
  (2, NCHAR(55422) + NCHAR(56740), NCHAR(55387) + NCHAR(56374)),
  (2, NCHAR(55422) + NCHAR(56741), NCHAR(55387) + NCHAR(56683)),
  (2, NCHAR(55422) + NCHAR(56742), NCHAR(55387) + NCHAR(56533)),
  (2, NCHAR(55422) + NCHAR(56743), N'䔫'),
  (2, NCHAR(55422) + NCHAR(56744), N'蓱'),
  (2, NCHAR(55422) + NCHAR(56745), N'蓳'),
  (2, NCHAR(55422) + NCHAR(56746), N'蔖'),
  (2, NCHAR(55422) + NCHAR(56747), NCHAR(55388) + NCHAR(57290)),
  (2, NCHAR(55422) + NCHAR(56748), N'蕤'),
  (2, NCHAR(55422) + NCHAR(56749), NCHAR(55387) + NCHAR(57132)),
  (2, NCHAR(55422) + NCHAR(56750), N'䕝'),
  (2, NCHAR(55422) + NCHAR(56751), N'䕡'),
  (2, NCHAR(55422) + NCHAR(56752), NCHAR(55387) + NCHAR(57265)),
  (2, NCHAR(55422) + NCHAR(56753), NCHAR(55388) + NCHAR(56530)),
  (2, NCHAR(55422) + NCHAR(56754), N'䕫'),
  (2, NCHAR(55422) + NCHAR(56755), N'虐'),
  (2, NCHAR(55422) + NCHAR(56756), N'虜'),
  (2, NCHAR(55422) + NCHAR(56757), N'虧'),
  (2, NCHAR(55422) + NCHAR(56758), N'虩'),
  (2, NCHAR(55422) + NCHAR(56759), N'蚩'),
  (2, NCHAR(55422) + NCHAR(56760), N'蚈'),
  (2, NCHAR(55422) + NCHAR(56761), N'蜎'),
  (2, NCHAR(55422) + NCHAR(56762), N'蛢'),
  (2, NCHAR(55422) + NCHAR(56763), N'蝹'),
  (2, NCHAR(55422) + NCHAR(56764), N'蜨'),
  (2, NCHAR(55422) + NCHAR(56765), N'蝫'),
  (2, NCHAR(55422) + NCHAR(56766), N'螆'),
  (2, NCHAR(55422) + NCHAR(56767), N'䗗'),
  (2, NCHAR(55422) + NCHAR(56768), N'蟡'),
  (2, NCHAR(55422) + NCHAR(56769), N'蠁'),
  (2, NCHAR(55422) + NCHAR(56770), N'䗹'),
  (2, NCHAR(55422) + NCHAR(56771), N'衠'),
  (2, NCHAR(55422) + NCHAR(56772), N'衣'),
  (2, NCHAR(55422) + NCHAR(56773), NCHAR(55389) + NCHAR(56935)),
  (2, NCHAR(55422) + NCHAR(56774), N'裗'),
  (2, NCHAR(55422) + NCHAR(56775), N'裞'),
  (2, NCHAR(55422) + NCHAR(56776), N'䘵'),
  (2, NCHAR(55422) + NCHAR(56777), N'裺'),
  (2, NCHAR(55422) + NCHAR(56778), N'㒻'),
  (2, NCHAR(55422) + NCHAR(56779), NCHAR(55390) + NCHAR(56494)),
  (2, NCHAR(55422) + NCHAR(56780), NCHAR(55390) + NCHAR(56678)),
  (2, NCHAR(55422) + NCHAR(56781), N'䚾'),
  (2, NCHAR(55422) + NCHAR(56782), N'䛇'),
  (2, NCHAR(55422) + NCHAR(56783), N'誠'),
  (2, NCHAR(55422) + NCHAR(56784), N'諭'),
  (2, NCHAR(55422) + NCHAR(56785), N'變'),
  (2, NCHAR(55422) + NCHAR(56786), N'豕'),
  (2, NCHAR(55422) + NCHAR(56787), NCHAR(55391) + NCHAR(56488)),
  (2, NCHAR(55422) + NCHAR(56788), N'貫'),
  (2, NCHAR(55422) + NCHAR(56789), N'賁'),
  (2, NCHAR(55422) + NCHAR(56790), N'贛'),
  (2, NCHAR(55422) + NCHAR(56791), N'起'),
  (2, NCHAR(55422) + NCHAR(56792), NCHAR(55391) + NCHAR(57135));
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (2, NCHAR(55422) + NCHAR(56793), NCHAR(55362) + NCHAR(56324)),
  (2, NCHAR(55422) + NCHAR(56794), N'跋'),
  (2, NCHAR(55422) + NCHAR(56795), N'趼'),
  (2, NCHAR(55422) + NCHAR(56796), N'跰'),
  (2, NCHAR(55422) + NCHAR(56797), NCHAR(55362) + NCHAR(56542)),
  (2, NCHAR(55422) + NCHAR(56798), N'軔'),
  (2, NCHAR(55422) + NCHAR(56799), N'輸'),
  (2, NCHAR(55422) + NCHAR(56800), NCHAR(55393) + NCHAR(56786)),
  (2, NCHAR(55422) + NCHAR(56801), NCHAR(55393) + NCHAR(56813)),
  (2, NCHAR(55422) + NCHAR(56802), N'邔'),
  (2, NCHAR(55422) + NCHAR(56803), N'郱'),
  (2, NCHAR(55422) + NCHAR(56804), N'鄑'),
  (2, NCHAR(55422) + NCHAR(56805), NCHAR(55393) + NCHAR(57134)),
  (2, NCHAR(55422) + NCHAR(56806), N'鄛'),
  (2, NCHAR(55422) + NCHAR(56807), N'鈸'),
  (2, NCHAR(55422) + NCHAR(56808), N'鋗'),
  (2, NCHAR(55422) + NCHAR(56809), N'鋘'),
  (2, NCHAR(55422) + NCHAR(56810), N'鉼'),
  (2, NCHAR(55422) + NCHAR(56811), N'鏹'),
  (2, NCHAR(55422) + NCHAR(56812), N'鐕'),
  (2, NCHAR(55422) + NCHAR(56813), NCHAR(55394) + NCHAR(57338)),
  (2, NCHAR(55422) + NCHAR(56814), N'開'),
  (2, NCHAR(55422) + NCHAR(56815), N'䦕'),
  (2, NCHAR(55422) + NCHAR(56816), N'閷'),
  (2, NCHAR(55422) + NCHAR(56817), NCHAR(55395) + NCHAR(56695)),
  (2, NCHAR(55422) + NCHAR(56818), N'䧦'),
  (2, NCHAR(55422) + NCHAR(56819), N'雃'),
  (2, NCHAR(55422) + NCHAR(56820), N'嶲'),
  (2, NCHAR(55422) + NCHAR(56821), N'霣'),
  (2, NCHAR(55422) + NCHAR(56822), NCHAR(55396) + NCHAR(56645)),
  (2, NCHAR(55422) + NCHAR(56823), NCHAR(55396) + NCHAR(56858)),
  (2, NCHAR(55422) + NCHAR(56824), N'䩮'),
  (2, NCHAR(55422) + NCHAR(56825), N'䩶'),
  (2, NCHAR(55422) + NCHAR(56826), N'韠'),
  (2, NCHAR(55422) + NCHAR(56827), NCHAR(55397) + NCHAR(56330)),
  (2, NCHAR(55422) + NCHAR(56828), N'䪲'),
  (2, NCHAR(55422) + NCHAR(56829), NCHAR(55397) + NCHAR(56470)),
  (2, NCHAR(55422) + NCHAR(56830), N'頋'),
  (2, NCHAR(55422) + NCHAR(56831), N'頋'),
  (2, NCHAR(55422) + NCHAR(56832), N'頩'),
  (2, NCHAR(55422) + NCHAR(56833), NCHAR(55397) + NCHAR(56758)),
  (2, NCHAR(55422) + NCHAR(56834), N'飢'),
  (2, NCHAR(55422) + NCHAR(56835), N'䬳'),
  (2, NCHAR(55422) + NCHAR(56836), N'餩'),
  (2, NCHAR(55422) + NCHAR(56837), N'馧'),
  (2, NCHAR(55422) + NCHAR(56838), N'駂'),
  (2, NCHAR(55422) + NCHAR(56839), N'駾'),
  (2, NCHAR(55422) + NCHAR(56840), N'䯎'),
  (2, NCHAR(55422) + NCHAR(56841), NCHAR(55398) + NCHAR(57136)),
  (2, NCHAR(55422) + NCHAR(56842), N'鬒'),
  (2, NCHAR(55422) + NCHAR(56843), N'鱀'),
  (2, NCHAR(55422) + NCHAR(56844), N'鳽'),
  (2, NCHAR(55422) + NCHAR(56845), N'䳎'),
  (2, NCHAR(55422) + NCHAR(56846), N'䳭'),
  (2, NCHAR(55422) + NCHAR(56847), N'鵧'),
  (2, NCHAR(55422) + NCHAR(56848), NCHAR(55400) + NCHAR(56526)),
  (2, NCHAR(55422) + NCHAR(56849), N'䳸'),
  (2, NCHAR(55422) + NCHAR(56850), NCHAR(55400) + NCHAR(56581)),
  (2, NCHAR(55422) + NCHAR(56851), NCHAR(55400) + NCHAR(56846)),
  (2, NCHAR(55422) + NCHAR(56852), NCHAR(55400) + NCHAR(56977)),
  (2, NCHAR(55422) + NCHAR(56853), N'麻'),
  (2, NCHAR(55422) + NCHAR(56854), N'䵖'),
  (2, NCHAR(55422) + NCHAR(56855), N'黹'),
  (2, NCHAR(55422) + NCHAR(56856), N'黾'),
  (2, NCHAR(55422) + NCHAR(56857), N'鼅'),
  (2, NCHAR(55422) + NCHAR(56858), N'鼏'),
  (2, NCHAR(55422) + NCHAR(56859), N'鼖'),
  (2, NCHAR(55422) + NCHAR(56860), N'鼻'),
  (2, NCHAR(55422) + NCHAR(56861), NCHAR(55401) + NCHAR(56832)),
  (3, NCHAR(160), N' '),
  (3, N'²', N'2'),
  (3, N'³', N'3'),
  (3, N'¹', N'1'),
  (3, NCHAR(8192), N' '),
  (3, NCHAR(8193), N' '),
  (3, NCHAR(8194), N' '),
  (3, NCHAR(8195), N' '),
  (3, NCHAR(8196), N' '),
  (3, NCHAR(8197), N' '),
  (3, NCHAR(8198), N' '),
  (3, NCHAR(8200), N' '),
  (3, NCHAR(8201), N' '),
  (3, NCHAR(8202), N' '),
  (3, N'․', N'.'),
  (3, N'‥', N'..'),
  (3, N'…', N'...'),
  (3, NCHAR(8239), N' '),
  (3, N'‼', N'!!'),
  (3, N'⁇', N'??'),
  (3, N'⁈', N'?!'),
  (3, N'⁉', N'!?'),
  (3, NCHAR(8287), N' '),
  (3, N'⁰', N'0'),
  (3, N'⁴', N'4'),
  (3, N'⁵', N'5'),
  (3, N'⁶', N'6'),
  (3, N'⁷', N'7'),
  (3, N'⁸', N'8'),
  (3, N'⁹', N'9'),
  (3, N'₀', N'0'),
  (3, N'₁', N'1'),
  (3, N'₂', N'2'),
  (3, N'₃', N'3'),
  (3, N'₄', N'4'),
  (3, N'₅', N'5'),
  (3, N'₆', N'6'),
  (3, N'₇', N'7'),
  (3, N'₈', N'8'),
  (3, N'₉', N'9'),
  (3, N'℀', N'a/c'),
  (3, N'℁', N'a/s'),
  (3, N'℃', N'°C'),
  (3, N'℅', N'c/o'),
  (3, N'℆', N'c/u'),
  (3, N'ℇ', N'Ɛ'),
  (3, N'℉', N'°F'),
  (3, N'№', N'No'),
  (3, N'℡', N'TEL'),
  (3, N'Ω', N'Ω'),
  (3, N'K', N'K'),
  (3, N'Å', N'Å'),
  (3, N'ℵ', N'א'),
  (3, N'ℶ', N'ב'),
  (3, N'ℷ', N'ג'),
  (3, N'ℸ', N'ד'),
  (3, N'℻', N'FAX'),
  (3, N'Ⅰ', N'I'),
  (3, N'Ⅱ', N'II'),
  (3, N'Ⅲ', N'III'),
  (3, N'Ⅳ', N'IV'),
  (3, N'Ⅴ', N'V'),
  (3, N'Ⅵ', N'VI'),
  (3, N'Ⅶ', N'VII'),
  (3, N'Ⅷ', N'VIII'),
  (3, N'Ⅸ', N'IX'),
  (3, N'Ⅹ', N'X'),
  (3, N'Ⅺ', N'XI'),
  (3, N'Ⅻ', N'XII'),
  (3, N'Ⅼ', N'L'),
  (3, N'Ⅽ', N'C'),
  (3, N'Ⅾ', N'D'),
  (3, N'Ⅿ', N'M'),
  (3, N'ⅰ', N'i'),
  (3, N'ⅱ', N'ii'),
  (3, N'ⅲ', N'iii'),
  (3, N'ⅳ', N'iv'),
  (3, N'ⅴ', N'v'),
  (3, N'ⅵ', N'vi'),
  (3, N'ⅶ', N'vii'),
  (3, N'ⅷ', N'viii'),
  (3, N'ⅸ', N'ix'),
  (3, N'ⅹ', N'x'),
  (3, N'ⅺ', N'xi'),
  (3, N'ⅻ', N'xii'),
  (3, N'ⅼ', N'l'),
  (3, N'ⅽ', N'c'),
  (3, N'ⅾ', N'd'),
  (3, N'ⅿ', N'm'),
  (3, N'①', N'1'),
  (3, N'②', N'2'),
  (3, N'③', N'3'),
  (3, N'④', N'4'),
  (3, N'⑤', N'5'),
  (3, N'⑥', N'6'),
  (3, N'⑦', N'7'),
  (3, N'⑧', N'8'),
  (3, N'⑨', N'9'),
  (3, N'⑩', N'10'),
  (3, N'⑪', N'11'),
  (3, N'⑫', N'12'),
  (3, N'⑬', N'13'),
  (3, N'⑭', N'14'),
  (3, N'⑮', N'15'),
  (3, N'⑯', N'16'),
  (3, N'⑰', N'17'),
  (3, N'⑱', N'18'),
  (3, N'⑲', N'19'),
  (3, N'⑳', N'20'),
  (3, N'⑴', N'(1)'),
  (3, N'⑵', N'(2)'),
  (3, N'⑶', N'(3)'),
  (3, N'⑷', N'(4)'),
  (3, N'⑸', N'(5)'),
  (3, N'⑹', N'(6)'),
  (3, N'⑺', N'(7)'),
  (3, N'⑻', N'(8)'),
  (3, N'⑼', N'(9)'),
  (3, N'⑽', N'(10)'),
  (3, N'⑾', N'(11)'),
  (3, N'⑿', N'(12)'),
  (3, N'⒀', N'(13)'),
  (3, N'⒁', N'(14)'),
  (3, N'⒂', N'(15)'),
  (3, N'⒃', N'(16)'),
  (3, N'⒄', N'(17)'),
  (3, N'⒅', N'(18)'),
  (3, N'⒆', N'(19)'),
  (3, N'⒇', N'(20)'),
  (3, N'⒈', N'1.'),
  (3, N'⒉', N'2.');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'⒊', N'3.'),
  (3, N'⒋', N'4.'),
  (3, N'⒌', N'5.'),
  (3, N'⒍', N'6.'),
  (3, N'⒎', N'7.'),
  (3, N'⒏', N'8.'),
  (3, N'⒐', N'9.'),
  (3, N'⒑', N'10.'),
  (3, N'⒒', N'11.'),
  (3, N'⒓', N'12.'),
  (3, N'⒔', N'13.'),
  (3, N'⒕', N'14.'),
  (3, N'⒖', N'15.'),
  (3, N'⒗', N'16.'),
  (3, N'⒘', N'17.'),
  (3, N'⒙', N'18.'),
  (3, N'⒚', N'19.'),
  (3, N'⒛', N'20.'),
  (3, N'⒜', N'(a)'),
  (3, N'⒝', N'(b)'),
  (3, N'⒞', N'(c)'),
  (3, N'⒟', N'(d)'),
  (3, N'⒠', N'(e)'),
  (3, N'⒡', N'(f)'),
  (3, N'⒢', N'(g)'),
  (3, N'⒣', N'(h)'),
  (3, N'⒤', N'(i)'),
  (3, N'⒥', N'(j)'),
  (3, N'⒦', N'(k)'),
  (3, N'⒧', N'(l)'),
  (3, N'⒨', N'(m)'),
  (3, N'⒩', N'(n)'),
  (3, N'⒪', N'(o)'),
  (3, N'⒫', N'(p)'),
  (3, N'⒬', N'(q)'),
  (3, N'⒭', N'(r)'),
  (3, N'⒮', N'(s)'),
  (3, N'⒯', N'(t)'),
  (3, N'⒰', N'(u)'),
  (3, N'⒱', N'(v)'),
  (3, N'⒲', N'(w)'),
  (3, N'⒳', N'(x)'),
  (3, N'⒴', N'(y)'),
  (3, N'⒵', N'(z)'),
  (3, N'Ⓐ', N'A'),
  (3, N'Ⓑ', N'B'),
  (3, N'Ⓒ', N'C'),
  (3, N'Ⓓ', N'D'),
  (3, N'Ⓔ', N'E'),
  (3, N'Ⓕ', N'F'),
  (3, N'Ⓖ', N'G'),
  (3, N'Ⓗ', N'H'),
  (3, N'Ⓘ', N'I'),
  (3, N'Ⓙ', N'J'),
  (3, N'Ⓚ', N'K'),
  (3, N'Ⓛ', N'L'),
  (3, N'Ⓜ', N'M'),
  (3, N'Ⓝ', N'N'),
  (3, N'Ⓞ', N'O'),
  (3, N'Ⓟ', N'P'),
  (3, N'Ⓠ', N'Q'),
  (3, N'Ⓡ', N'R'),
  (3, N'Ⓢ', N'S'),
  (3, N'Ⓣ', N'T'),
  (3, N'Ⓤ', N'U'),
  (3, N'Ⓥ', N'V'),
  (3, N'Ⓦ', N'W'),
  (3, N'Ⓧ', N'X'),
  (3, N'Ⓨ', N'Y'),
  (3, N'Ⓩ', N'Z'),
  (3, N'ⓐ', N'a'),
  (3, N'ⓑ', N'b'),
  (3, N'ⓒ', N'c'),
  (3, N'ⓓ', N'd'),
  (3, N'ⓔ', N'e'),
  (3, N'ⓕ', N'f'),
  (3, N'ⓖ', N'g'),
  (3, N'ⓗ', N'h'),
  (3, N'ⓘ', N'i'),
  (3, N'ⓙ', N'j'),
  (3, N'ⓚ', N'k'),
  (3, N'ⓛ', N'l'),
  (3, N'ⓜ', N'm'),
  (3, N'ⓝ', N'n'),
  (3, N'ⓞ', N'o'),
  (3, N'ⓟ', N'p'),
  (3, N'ⓠ', N'q'),
  (3, N'ⓡ', N'r'),
  (3, N'ⓢ', N's'),
  (3, N'ⓣ', N't'),
  (3, N'ⓤ', N'u'),
  (3, N'ⓥ', N'v'),
  (3, N'ⓦ', N'w'),
  (3, N'ⓧ', N'x'),
  (3, N'ⓨ', N'y'),
  (3, N'ⓩ', N'z'),
  (3, N'⓪', N'0'),
  (3, N'⺟', N'母'),
  (3, N'⻳', N'龟'),
  (3, N'⼀', N'一'),
  (3, N'⼁', N'丨'),
  (3, N'⼂', N'丶'),
  (3, N'⼃', N'丿'),
  (3, N'⼄', N'乙'),
  (3, N'⼅', N'亅'),
  (3, N'⼆', N'二'),
  (3, N'⼇', N'亠'),
  (3, N'⼈', N'人'),
  (3, N'⼉', N'儿'),
  (3, N'⼊', N'入'),
  (3, N'⼋', N'八'),
  (3, N'⼌', N'冂'),
  (3, N'⼍', N'冖'),
  (3, N'⼎', N'冫'),
  (3, N'⼏', N'几'),
  (3, N'⼐', N'凵'),
  (3, N'⼑', N'刀'),
  (3, N'⼒', N'力'),
  (3, N'⼓', N'勹'),
  (3, N'⼔', N'匕'),
  (3, N'⼕', N'匚'),
  (3, N'⼖', N'匸'),
  (3, N'⼗', N'十'),
  (3, N'⼘', N'卜'),
  (3, N'⼙', N'卩'),
  (3, N'⼚', N'厂'),
  (3, N'⼛', N'厶'),
  (3, N'⼜', N'又'),
  (3, N'⼝', N'口'),
  (3, N'⼞', N'囗'),
  (3, N'⼟', N'土'),
  (3, N'⼠', N'士'),
  (3, N'⼡', N'夂'),
  (3, N'⼢', N'夊'),
  (3, N'⼣', N'夕'),
  (3, N'⼤', N'大'),
  (3, N'⼥', N'女'),
  (3, N'⼦', N'子'),
  (3, N'⼧', N'宀'),
  (3, N'⼨', N'寸'),
  (3, N'⼩', N'小'),
  (3, N'⼪', N'尢'),
  (3, N'⼫', N'尸'),
  (3, N'⼬', N'屮'),
  (3, N'⼭', N'山'),
  (3, N'⼮', N'巛'),
  (3, N'⼯', N'工'),
  (3, N'⼰', N'己'),
  (3, N'⼱', N'巾'),
  (3, N'⼲', N'干'),
  (3, N'⼳', N'幺'),
  (3, N'⼴', N'广'),
  (3, N'⼵', N'廴'),
  (3, N'⼶', N'廾'),
  (3, N'⼷', N'弋'),
  (3, N'⼸', N'弓'),
  (3, N'⼹', N'彐'),
  (3, N'⼺', N'彡'),
  (3, N'⼻', N'彳'),
  (3, N'⼼', N'心'),
  (3, N'⼽', N'戈'),
  (3, N'⼾', N'戶'),
  (3, N'⼿', N'手'),
  (3, N'⽀', N'支'),
  (3, N'⽁', N'攴'),
  (3, N'⽂', N'文'),
  (3, N'⽃', N'斗'),
  (3, N'⽄', N'斤'),
  (3, N'⽅', N'方'),
  (3, N'⽆', N'无'),
  (3, N'⽇', N'日'),
  (3, N'⽈', N'曰'),
  (3, N'⽉', N'月'),
  (3, N'⽊', N'木'),
  (3, N'⽋', N'欠'),
  (3, N'⽌', N'止'),
  (3, N'⽍', N'歹'),
  (3, N'⽎', N'殳'),
  (3, N'⽏', N'毋'),
  (3, N'⽐', N'比'),
  (3, N'⽑', N'毛'),
  (3, N'⽒', N'氏'),
  (3, N'⽓', N'气'),
  (3, N'⽔', N'水'),
  (3, N'⽕', N'火'),
  (3, N'⽖', N'爪'),
  (3, N'⽗', N'父'),
  (3, N'⽘', N'爻'),
  (3, N'⽙', N'爿'),
  (3, N'⽚', N'片'),
  (3, N'⽛', N'牙'),
  (3, N'⽜', N'牛'),
  (3, N'⽝', N'犬'),
  (3, N'⽞', N'玄'),
  (3, N'⽟', N'玉'),
  (3, N'⽠', N'瓜'),
  (3, N'⽡', N'瓦'),
  (3, N'⽢', N'甘'),
  (3, N'⽣', N'生'),
  (3, N'⽤', N'用');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'⽥', N'田'),
  (3, N'⽦', N'疋'),
  (3, N'⽧', N'疒'),
  (3, N'⽨', N'癶'),
  (3, N'⽩', N'白'),
  (3, N'⽪', N'皮'),
  (3, N'⽫', N'皿'),
  (3, N'⽬', N'目'),
  (3, N'⽭', N'矛'),
  (3, N'⽮', N'矢'),
  (3, N'⽯', N'石'),
  (3, N'⽰', N'示'),
  (3, N'⽱', N'禸'),
  (3, N'⽲', N'禾'),
  (3, N'⽳', N'穴'),
  (3, N'⽴', N'立'),
  (3, N'⽵', N'竹'),
  (3, N'⽶', N'米'),
  (3, N'⽷', N'糸'),
  (3, N'⽸', N'缶'),
  (3, N'⽹', N'网'),
  (3, N'⽺', N'羊'),
  (3, N'⽻', N'羽'),
  (3, N'⽼', N'老'),
  (3, N'⽽', N'而'),
  (3, N'⽾', N'耒'),
  (3, N'⽿', N'耳'),
  (3, N'⾀', N'聿'),
  (3, N'⾁', N'肉'),
  (3, N'⾂', N'臣'),
  (3, N'⾃', N'自'),
  (3, N'⾄', N'至'),
  (3, N'⾅', N'臼'),
  (3, N'⾆', N'舌'),
  (3, N'⾇', N'舛'),
  (3, N'⾈', N'舟'),
  (3, N'⾉', N'艮'),
  (3, N'⾊', N'色'),
  (3, N'⾋', N'艸'),
  (3, N'⾌', N'虍'),
  (3, N'⾍', N'虫'),
  (3, N'⾎', N'血'),
  (3, N'⾏', N'行'),
  (3, N'⾐', N'衣'),
  (3, N'⾑', N'襾'),
  (3, N'⾒', N'見'),
  (3, N'⾓', N'角'),
  (3, N'⾔', N'言'),
  (3, N'⾕', N'谷'),
  (3, N'⾖', N'豆'),
  (3, N'⾗', N'豕'),
  (3, N'⾘', N'豸'),
  (3, N'⾙', N'貝'),
  (3, N'⾚', N'赤'),
  (3, N'⾛', N'走'),
  (3, N'⾜', N'足'),
  (3, N'⾝', N'身'),
  (3, N'⾞', N'車'),
  (3, N'⾟', N'辛'),
  (3, N'⾠', N'辰'),
  (3, N'⾡', N'辵'),
  (3, N'⾢', N'邑'),
  (3, N'⾣', N'酉'),
  (3, N'⾤', N'釆'),
  (3, N'⾥', N'里'),
  (3, N'⾦', N'金'),
  (3, N'⾧', N'長'),
  (3, N'⾨', N'門'),
  (3, N'⾩', N'阜'),
  (3, N'⾪', N'隶'),
  (3, N'⾫', N'隹'),
  (3, N'⾬', N'雨'),
  (3, N'⾭', N'靑'),
  (3, N'⾮', N'非'),
  (3, N'⾯', N'面'),
  (3, N'⾰', N'革'),
  (3, N'⾱', N'韋'),
  (3, N'⾲', N'韭'),
  (3, N'⾳', N'音'),
  (3, N'⾴', N'頁'),
  (3, N'⾵', N'風'),
  (3, N'⾶', N'飛'),
  (3, N'⾷', N'食'),
  (3, N'⾸', N'首'),
  (3, N'⾹', N'香'),
  (3, N'⾺', N'馬'),
  (3, N'⾻', N'骨'),
  (3, N'⾼', N'高'),
  (3, N'⾽', N'髟'),
  (3, N'⾾', N'鬥'),
  (3, N'⾿', N'鬯'),
  (3, N'⿀', N'鬲'),
  (3, N'⿁', N'鬼'),
  (3, N'⿂', N'魚'),
  (3, N'⿃', N'鳥'),
  (3, N'⿄', N'鹵'),
  (3, N'⿅', N'鹿'),
  (3, N'⿆', N'麥'),
  (3, N'⿇', N'麻'),
  (3, N'⿈', N'黃'),
  (3, N'⿉', N'黍'),
  (3, N'⿊', N'黑'),
  (3, N'⿋', N'黹'),
  (3, N'⿌', N'黽'),
  (3, N'⿍', N'鼎'),
  (3, N'⿎', N'鼓'),
  (3, N'⿏', N'鼠'),
  (3, N'⿐', N'鼻'),
  (3, N'⿑', N'齊'),
  (3, N'⿒', N'齒'),
  (3, N'⿓', N'龍'),
  (3, N'⿔', N'龜'),
  (3, N'⿕', N'龠'),
  (3, NCHAR(12288), N' '),
  (3, N'〶', N'〒'),
  (3, N'〸', N'十'),
  (3, N'〹', N'卄'),
  (3, N'〺', N'卅'),
  (3, N'㈠', N'(一)'),
  (3, N'㈡', N'(二)'),
  (3, N'㈢', N'(三)'),
  (3, N'㈣', N'(四)'),
  (3, N'㈤', N'(五)'),
  (3, N'㈥', N'(六)'),
  (3, N'㈦', N'(七)'),
  (3, N'㈧', N'(八)'),
  (3, N'㈨', N'(九)'),
  (3, N'㈩', N'(十)'),
  (3, N'㈪', N'(月)'),
  (3, N'㈫', N'(火)'),
  (3, N'㈬', N'(水)'),
  (3, N'㈭', N'(木)'),
  (3, N'㈮', N'(金)'),
  (3, N'㈯', N'(土)'),
  (3, N'㈰', N'(日)'),
  (3, N'㈱', N'(株)'),
  (3, N'㈲', N'(有)'),
  (3, N'㈳', N'(社)'),
  (3, N'㈴', N'(名)'),
  (3, N'㈵', N'(特)'),
  (3, N'㈶', N'(財)'),
  (3, N'㈷', N'(祝)'),
  (3, N'㈸', N'(労)'),
  (3, N'㈹', N'(代)'),
  (3, N'㈺', N'(呼)'),
  (3, N'㈻', N'(学)'),
  (3, N'㈼', N'(監)'),
  (3, N'㈽', N'(企)'),
  (3, N'㈾', N'(資)'),
  (3, N'㈿', N'(協)'),
  (3, N'㉀', N'(祭)'),
  (3, N'㉁', N'(休)'),
  (3, N'㉂', N'(自)'),
  (3, N'㉃', N'(至)'),
  (3, N'㉄', N'問'),
  (3, N'㉅', N'幼'),
  (3, N'㉆', N'文'),
  (3, N'㉇', N'箏'),
  (3, N'㉐', N'PTE'),
  (3, N'㉑', N'21'),
  (3, N'㉒', N'22'),
  (3, N'㉓', N'23'),
  (3, N'㉔', N'24'),
  (3, N'㉕', N'25'),
  (3, N'㉖', N'26'),
  (3, N'㉗', N'27'),
  (3, N'㉘', N'28'),
  (3, N'㉙', N'29'),
  (3, N'㉚', N'30'),
  (3, N'㉛', N'31'),
  (3, N'㉜', N'32'),
  (3, N'㉝', N'33'),
  (3, N'㉞', N'34'),
  (3, N'㉟', N'35'),
  (3, N'㊀', N'一'),
  (3, N'㊁', N'二'),
  (3, N'㊂', N'三'),
  (3, N'㊃', N'四'),
  (3, N'㊄', N'五'),
  (3, N'㊅', N'六'),
  (3, N'㊆', N'七'),
  (3, N'㊇', N'八'),
  (3, N'㊈', N'九'),
  (3, N'㊉', N'十'),
  (3, N'㊊', N'月'),
  (3, N'㊋', N'火'),
  (3, N'㊌', N'水'),
  (3, N'㊍', N'木'),
  (3, N'㊎', N'金'),
  (3, N'㊏', N'土'),
  (3, N'㊐', N'日'),
  (3, N'㊑', N'株'),
  (3, N'㊒', N'有'),
  (3, N'㊓', N'社'),
  (3, N'㊔', N'名'),
  (3, N'㊕', N'特'),
  (3, N'㊖', N'財'),
  (3, N'㊗', N'祝'),
  (3, N'㊘', N'労'),
  (3, N'㊙', N'秘');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'㊚', N'男'),
  (3, N'㊛', N'女'),
  (3, N'㊜', N'適'),
  (3, N'㊝', N'優'),
  (3, N'㊞', N'印'),
  (3, N'㊟', N'注'),
  (3, N'㊠', N'項'),
  (3, N'㊡', N'休'),
  (3, N'㊢', N'写'),
  (3, N'㊣', N'正'),
  (3, N'㊤', N'上'),
  (3, N'㊥', N'中'),
  (3, N'㊦', N'下'),
  (3, N'㊧', N'左'),
  (3, N'㊨', N'右'),
  (3, N'㊩', N'医'),
  (3, N'㊪', N'宗'),
  (3, N'㊫', N'学'),
  (3, N'㊬', N'監'),
  (3, N'㊭', N'企'),
  (3, N'㊮', N'資'),
  (3, N'㊯', N'協'),
  (3, N'㊰', N'夜'),
  (3, N'㊱', N'36'),
  (3, N'㊲', N'37'),
  (3, N'㊳', N'38'),
  (3, N'㊴', N'39'),
  (3, N'㊵', N'40'),
  (3, N'㊶', N'41'),
  (3, N'㊷', N'42'),
  (3, N'㊸', N'43'),
  (3, N'㊹', N'44'),
  (3, N'㊺', N'45'),
  (3, N'㊻', N'46'),
  (3, N'㊼', N'47'),
  (3, N'㊽', N'48'),
  (3, N'㊾', N'49'),
  (3, N'㊿', N'50'),
  (3, N'㋀', N'1月'),
  (3, N'㋁', N'2月'),
  (3, N'㋂', N'3月'),
  (3, N'㋃', N'4月'),
  (3, N'㋄', N'5月'),
  (3, N'㋅', N'6月'),
  (3, N'㋆', N'7月'),
  (3, N'㋇', N'8月'),
  (3, N'㋈', N'9月'),
  (3, N'㋉', N'10月'),
  (3, N'㋊', N'11月'),
  (3, N'㋋', N'12月'),
  (3, N'㋌', N'Hg'),
  (3, N'㋍', N'erg'),
  (3, N'㋎', N'eV'),
  (3, N'㋏', N'LTD'),
  (3, N'㋐', N'ア'),
  (3, N'㋑', N'イ'),
  (3, N'㋒', N'ウ'),
  (3, N'㋓', N'エ'),
  (3, N'㋔', N'オ'),
  (3, N'㋕', N'カ'),
  (3, N'㋖', N'キ'),
  (3, N'㋗', N'ク'),
  (3, N'㋘', N'ケ'),
  (3, N'㋙', N'コ'),
  (3, N'㋚', N'サ'),
  (3, N'㋛', N'シ'),
  (3, N'㋜', N'ス'),
  (3, N'㋝', N'セ'),
  (3, N'㋞', N'ソ'),
  (3, N'㋟', N'タ'),
  (3, N'㋠', N'チ'),
  (3, N'㋡', N'ツ'),
  (3, N'㋢', N'テ'),
  (3, N'㋣', N'ト'),
  (3, N'㋤', N'ナ'),
  (3, N'㋥', N'ニ'),
  (3, N'㋦', N'ヌ'),
  (3, N'㋧', N'ネ'),
  (3, N'㋨', N'ノ'),
  (3, N'㋩', N'ハ'),
  (3, N'㋪', N'ヒ'),
  (3, N'㋫', N'フ'),
  (3, N'㋬', N'ヘ'),
  (3, N'㋭', N'ホ'),
  (3, N'㋮', N'マ'),
  (3, N'㋯', N'ミ'),
  (3, N'㋰', N'ム'),
  (3, N'㋱', N'メ'),
  (3, N'㋲', N'モ'),
  (3, N'㋳', N'ヤ'),
  (3, N'㋴', N'ユ'),
  (3, N'㋵', N'ヨ'),
  (3, N'㋶', N'ラ'),
  (3, N'㋷', N'リ'),
  (3, N'㋸', N'ル'),
  (3, N'㋹', N'レ'),
  (3, N'㋺', N'ロ'),
  (3, N'㋻', N'ワ'),
  (3, N'㋼', N'ヰ'),
  (3, N'㋽', N'ヱ'),
  (3, N'㋾', N'ヲ'),
  (3, N'㋿', N'令和'),
  (3, N'㌀', N'アパート'),
  (3, N'㌁', N'アルファ'),
  (3, N'㌂', N'アンペア'),
  (3, N'㌃', N'アール'),
  (3, N'㌄', N'イニング'),
  (3, N'㌅', N'インチ'),
  (3, N'㌆', N'ウォン'),
  (3, N'㌇', N'エスクード'),
  (3, N'㌈', N'エーカー'),
  (3, N'㌉', N'オンス'),
  (3, N'㌊', N'オーム'),
  (3, N'㌋', N'カイリ'),
  (3, N'㌌', N'カラット'),
  (3, N'㌍', N'カロリー'),
  (3, N'㌎', N'ガロン'),
  (3, N'㌏', N'ガンマ'),
  (3, N'㌐', N'ギガ'),
  (3, N'㌑', N'ギニー'),
  (3, N'㌒', N'キュリー'),
  (3, N'㌓', N'ギルダー'),
  (3, N'㌔', N'キロ'),
  (3, N'㌕', N'キログラム'),
  (3, N'㌖', N'キロメートル'),
  (3, N'㌗', N'キロワット'),
  (3, N'㌘', N'グラム'),
  (3, N'㌙', N'グラムトン'),
  (3, N'㌚', N'クルゼイロ'),
  (3, N'㌛', N'クローネ'),
  (3, N'㌜', N'ケース'),
  (3, N'㌝', N'コルナ'),
  (3, N'㌞', N'コーポ'),
  (3, N'㌟', N'サイクル'),
  (3, N'㌠', N'サンチーム'),
  (3, N'㌡', N'シリング'),
  (3, N'㌢', N'センチ'),
  (3, N'㌣', N'セント'),
  (3, N'㌤', N'ダース'),
  (3, N'㌥', N'デシ'),
  (3, N'㌦', N'ドル'),
  (3, N'㌧', N'トン'),
  (3, N'㌨', N'ナノ'),
  (3, N'㌩', N'ノット'),
  (3, N'㌪', N'ハイツ'),
  (3, N'㌫', N'パーセント'),
  (3, N'㌬', N'パーツ'),
  (3, N'㌭', N'バーレル'),
  (3, N'㌮', N'ピアストル'),
  (3, N'㌯', N'ピクル'),
  (3, N'㌰', N'ピコ'),
  (3, N'㌱', N'ビル'),
  (3, N'㌲', N'ファラッド'),
  (3, N'㌳', N'フィート'),
  (3, N'㌴', N'ブッシェル'),
  (3, N'㌵', N'フラン'),
  (3, N'㌶', N'ヘクタール'),
  (3, N'㌷', N'ペソ'),
  (3, N'㌸', N'ペニヒ'),
  (3, N'㌹', N'ヘルツ'),
  (3, N'㌺', N'ペンス'),
  (3, N'㌻', N'ページ'),
  (3, N'㌼', N'ベータ'),
  (3, N'㌽', N'ポイント'),
  (3, N'㌾', N'ボルト'),
  (3, N'㌿', N'ホン'),
  (3, N'㍀', N'ポンド'),
  (3, N'㍁', N'ホール'),
  (3, N'㍂', N'ホーン'),
  (3, N'㍃', N'マイクロ'),
  (3, N'㍄', N'マイル'),
  (3, N'㍅', N'マッハ'),
  (3, N'㍆', N'マルク'),
  (3, N'㍇', N'マンション'),
  (3, N'㍈', N'ミクロン'),
  (3, N'㍉', N'ミリ'),
  (3, N'㍊', N'ミリバール'),
  (3, N'㍋', N'メガ'),
  (3, N'㍌', N'メガトン'),
  (3, N'㍍', N'メートル'),
  (3, N'㍎', N'ヤード'),
  (3, N'㍏', N'ヤール'),
  (3, N'㍐', N'ユアン'),
  (3, N'㍑', N'リットル'),
  (3, N'㍒', N'リラ'),
  (3, N'㍓', N'ルピー'),
  (3, N'㍔', N'ルーブル'),
  (3, N'㍕', N'レム'),
  (3, N'㍖', N'レントゲン'),
  (3, N'㍗', N'ワット'),
  (3, N'㍘', N'0点'),
  (3, N'㍙', N'1点'),
  (3, N'㍚', N'2点'),
  (3, N'㍛', N'3点'),
  (3, N'㍜', N'4点'),
  (3, N'㍝', N'5点'),
  (3, N'㍞', N'6点'),
  (3, N'㍟', N'7点'),
  (3, N'㍠', N'8点'),
  (3, N'㍡', N'9点');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'㍢', N'10点'),
  (3, N'㍣', N'11点'),
  (3, N'㍤', N'12点'),
  (3, N'㍥', N'13点'),
  (3, N'㍦', N'14点'),
  (3, N'㍧', N'15点'),
  (3, N'㍨', N'16点'),
  (3, N'㍩', N'17点'),
  (3, N'㍪', N'18点'),
  (3, N'㍫', N'19点'),
  (3, N'㍬', N'20点'),
  (3, N'㍭', N'21点'),
  (3, N'㍮', N'22点'),
  (3, N'㍯', N'23点'),
  (3, N'㍰', N'24点'),
  (3, N'㍱', N'hPa'),
  (3, N'㍲', N'da'),
  (3, N'㍳', N'AU'),
  (3, N'㍴', N'bar'),
  (3, N'㍵', N'oV'),
  (3, N'㍶', N'pc'),
  (3, N'㍷', N'dm'),
  (3, N'㍸', N'dm2'),
  (3, N'㍹', N'dm3'),
  (3, N'㍺', N'IU'),
  (3, N'㍻', N'平成'),
  (3, N'㍼', N'昭和'),
  (3, N'㍽', N'大正'),
  (3, N'㍾', N'明治'),
  (3, N'㍿', N'株式会社'),
  (3, N'㎀', N'pA'),
  (3, N'㎁', N'nA'),
  (3, N'㎂', N'μA'),
  (3, N'㎃', N'mA'),
  (3, N'㎄', N'kA'),
  (3, N'㎅', N'KB'),
  (3, N'㎆', N'MB'),
  (3, N'㎇', N'GB'),
  (3, N'㎈', N'cal'),
  (3, N'㎉', N'kcal'),
  (3, N'㎊', N'pF'),
  (3, N'㎋', N'nF'),
  (3, N'㎌', N'μF'),
  (3, N'㎍', N'μg'),
  (3, N'㎎', N'mg'),
  (3, N'㎏', N'kg'),
  (3, N'㎐', N'Hz'),
  (3, N'㎑', N'kHz'),
  (3, N'㎒', N'MHz'),
  (3, N'㎓', N'GHz'),
  (3, N'㎔', N'THz'),
  (3, N'㎕', N'μℓ'),
  (3, N'㎖', N'mℓ'),
  (3, N'㎗', N'dℓ'),
  (3, N'㎘', N'kℓ'),
  (3, N'㎙', N'fm'),
  (3, N'㎚', N'nm'),
  (3, N'㎛', N'μm'),
  (3, N'㎜', N'mm'),
  (3, N'㎝', N'cm'),
  (3, N'㎞', N'km'),
  (3, N'㎟', N'mm2'),
  (3, N'㎠', N'cm2'),
  (3, N'㎡', N'm2'),
  (3, N'㎢', N'km2'),
  (3, N'㎣', N'mm3'),
  (3, N'㎤', N'cm3'),
  (3, N'㎥', N'm3'),
  (3, N'㎦', N'km3'),
  (3, N'㎧', N'm∕s'),
  (3, N'㎨', N'm∕s2'),
  (3, N'㎩', N'Pa'),
  (3, N'㎪', N'kPa'),
  (3, N'㎫', N'MPa'),
  (3, N'㎬', N'GPa'),
  (3, N'㎭', N'rad'),
  (3, N'㎮', N'rad∕s'),
  (3, N'㎯', N'rad∕s2'),
  (3, N'㎰', N'ps'),
  (3, N'㎱', N'ns'),
  (3, N'㎲', N'μs'),
  (3, N'㎳', N'ms'),
  (3, N'㎴', N'pV'),
  (3, N'㎵', N'nV'),
  (3, N'㎶', N'μV'),
  (3, N'㎷', N'mV'),
  (3, N'㎸', N'kV'),
  (3, N'㎹', N'MV'),
  (3, N'㎺', N'pW'),
  (3, N'㎻', N'nW'),
  (3, N'㎼', N'μW'),
  (3, N'㎽', N'mW'),
  (3, N'㎾', N'kW'),
  (3, N'㎿', N'MW'),
  (3, N'㏀', N'kΩ'),
  (3, N'㏁', N'MΩ'),
  (3, N'㏂', N'a.m.'),
  (3, N'㏃', N'Bq'),
  (3, N'㏄', N'cc'),
  (3, N'㏅', N'cd'),
  (3, N'㏆', N'C∕kg'),
  (3, N'㏇', N'Co.'),
  (3, N'㏈', N'dB'),
  (3, N'㏉', N'Gy'),
  (3, N'㏊', N'ha'),
  (3, N'㏋', N'HP'),
  (3, N'㏌', N'in'),
  (3, N'㏍', N'KK'),
  (3, N'㏎', N'KM'),
  (3, N'㏏', N'kt'),
  (3, N'㏐', N'lm'),
  (3, N'㏑', N'ln'),
  (3, N'㏒', N'log'),
  (3, N'㏓', N'lx'),
  (3, N'㏔', N'mb'),
  (3, N'㏕', N'mil'),
  (3, N'㏖', N'mol'),
  (3, N'㏗', N'PH'),
  (3, N'㏘', N'p.m.'),
  (3, N'㏙', N'PPM'),
  (3, N'㏚', N'PR'),
  (3, N'㏛', N'sr'),
  (3, N'㏜', N'Sv'),
  (3, N'㏝', N'Wb'),
  (3, N'㏞', N'V∕m'),
  (3, N'㏟', N'A∕m'),
  (3, N'㏠', N'1日'),
  (3, N'㏡', N'2日'),
  (3, N'㏢', N'3日'),
  (3, N'㏣', N'4日'),
  (3, N'㏤', N'5日'),
  (3, N'㏥', N'6日'),
  (3, N'㏦', N'7日'),
  (3, N'㏧', N'8日'),
  (3, N'㏨', N'9日'),
  (3, N'㏩', N'10日'),
  (3, N'㏪', N'11日'),
  (3, N'㏫', N'12日'),
  (3, N'㏬', N'13日'),
  (3, N'㏭', N'14日'),
  (3, N'㏮', N'15日'),
  (3, N'㏯', N'16日'),
  (3, N'㏰', N'17日'),
  (3, N'㏱', N'18日'),
  (3, N'㏲', N'19日'),
  (3, N'㏳', N'20日'),
  (3, N'㏴', N'21日'),
  (3, N'㏵', N'22日'),
  (3, N'㏶', N'23日'),
  (3, N'㏷', N'24日'),
  (3, N'㏸', N'25日'),
  (3, N'㏹', N'26日'),
  (3, N'㏺', N'27日'),
  (3, N'㏻', N'28日'),
  (3, N'㏼', N'29日'),
  (3, N'㏽', N'30日'),
  (3, N'㏾', N'31日'),
  (3, N'㏿', N'gal'),
  (3, N'豈', N'豈'),
  (3, N'更', N'更'),
  (3, N'車', N'車'),
  (3, N'賈', N'賈'),
  (3, N'滑', N'滑'),
  (3, N'串', N'串'),
  (3, N'句', N'句'),
  (3, N'龜', N'龜'),
  (3, N'龜', N'龜'),
  (3, N'契', N'契'),
  (3, N'金', N'金'),
  (3, N'喇', N'喇'),
  (3, N'奈', N'奈'),
  (3, N'懶', N'懶'),
  (3, N'癩', N'癩'),
  (3, N'羅', N'羅'),
  (3, N'蘿', N'蘿'),
  (3, N'螺', N'螺'),
  (3, N'裸', N'裸'),
  (3, N'邏', N'邏'),
  (3, N'樂', N'樂'),
  (3, N'洛', N'洛'),
  (3, N'烙', N'烙'),
  (3, N'珞', N'珞'),
  (3, N'落', N'落'),
  (3, N'酪', N'酪'),
  (3, N'駱', N'駱'),
  (3, N'亂', N'亂'),
  (3, N'卵', N'卵'),
  (3, N'欄', N'欄'),
  (3, N'爛', N'爛'),
  (3, N'蘭', N'蘭'),
  (3, N'鸞', N'鸞'),
  (3, N'嵐', N'嵐'),
  (3, N'濫', N'濫'),
  (3, N'藍', N'藍'),
  (3, N'襤', N'襤'),
  (3, N'拉', N'拉'),
  (3, N'臘', N'臘'),
  (3, N'蠟', N'蠟'),
  (3, N'廊', N'廊'),
  (3, N'朗', N'朗');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'浪', N'浪'),
  (3, N'狼', N'狼'),
  (3, N'郎', N'郎'),
  (3, N'來', N'來'),
  (3, N'冷', N'冷'),
  (3, N'勞', N'勞'),
  (3, N'擄', N'擄'),
  (3, N'櫓', N'櫓'),
  (3, N'爐', N'爐'),
  (3, N'盧', N'盧'),
  (3, N'老', N'老'),
  (3, N'蘆', N'蘆'),
  (3, N'虜', N'虜'),
  (3, N'路', N'路'),
  (3, N'露', N'露'),
  (3, N'魯', N'魯'),
  (3, N'鷺', N'鷺'),
  (3, N'碌', N'碌'),
  (3, N'祿', N'祿'),
  (3, N'綠', N'綠'),
  (3, N'菉', N'菉'),
  (3, N'錄', N'錄'),
  (3, N'鹿', N'鹿'),
  (3, N'論', N'論'),
  (3, N'壟', N'壟'),
  (3, N'弄', N'弄'),
  (3, N'籠', N'籠'),
  (3, N'聾', N'聾'),
  (3, N'牢', N'牢'),
  (3, N'磊', N'磊'),
  (3, N'賂', N'賂'),
  (3, N'雷', N'雷'),
  (3, N'壘', N'壘'),
  (3, N'屢', N'屢'),
  (3, N'樓', N'樓'),
  (3, N'淚', N'淚'),
  (3, N'漏', N'漏'),
  (3, N'累', N'累'),
  (3, N'縷', N'縷'),
  (3, N'陋', N'陋'),
  (3, N'勒', N'勒'),
  (3, N'肋', N'肋'),
  (3, N'凜', N'凜'),
  (3, N'凌', N'凌'),
  (3, N'稜', N'稜'),
  (3, N'綾', N'綾'),
  (3, N'菱', N'菱'),
  (3, N'陵', N'陵'),
  (3, N'讀', N'讀'),
  (3, N'拏', N'拏'),
  (3, N'樂', N'樂'),
  (3, N'諾', N'諾'),
  (3, N'丹', N'丹'),
  (3, N'寧', N'寧'),
  (3, N'怒', N'怒'),
  (3, N'率', N'率'),
  (3, N'異', N'異'),
  (3, N'北', N'北'),
  (3, N'磻', N'磻'),
  (3, N'便', N'便'),
  (3, N'復', N'復'),
  (3, N'不', N'不'),
  (3, N'泌', N'泌'),
  (3, N'數', N'數'),
  (3, N'索', N'索'),
  (3, N'參', N'參'),
  (3, N'塞', N'塞'),
  (3, N'省', N'省'),
  (3, N'葉', N'葉'),
  (3, N'說', N'說'),
  (3, N'殺', N'殺'),
  (3, N'辰', N'辰'),
  (3, N'沈', N'沈'),
  (3, N'拾', N'拾'),
  (3, N'若', N'若'),
  (3, N'掠', N'掠'),
  (3, N'略', N'略'),
  (3, N'亮', N'亮'),
  (3, N'兩', N'兩'),
  (3, N'凉', N'凉'),
  (3, N'梁', N'梁'),
  (3, N'糧', N'糧'),
  (3, N'良', N'良'),
  (3, N'諒', N'諒'),
  (3, N'量', N'量'),
  (3, N'勵', N'勵'),
  (3, N'呂', N'呂'),
  (3, N'女', N'女'),
  (3, N'廬', N'廬'),
  (3, N'旅', N'旅'),
  (3, N'濾', N'濾'),
  (3, N'礪', N'礪'),
  (3, N'閭', N'閭'),
  (3, N'驪', N'驪'),
  (3, N'麗', N'麗'),
  (3, N'黎', N'黎'),
  (3, N'力', N'力'),
  (3, N'曆', N'曆'),
  (3, N'歷', N'歷'),
  (3, N'轢', N'轢'),
  (3, N'年', N'年'),
  (3, N'憐', N'憐'),
  (3, N'戀', N'戀'),
  (3, N'撚', N'撚'),
  (3, N'漣', N'漣'),
  (3, N'煉', N'煉'),
  (3, N'璉', N'璉'),
  (3, N'秊', N'秊'),
  (3, N'練', N'練'),
  (3, N'聯', N'聯'),
  (3, N'輦', N'輦'),
  (3, N'蓮', N'蓮'),
  (3, N'連', N'連'),
  (3, N'鍊', N'鍊'),
  (3, N'列', N'列'),
  (3, N'劣', N'劣'),
  (3, N'咽', N'咽'),
  (3, N'烈', N'烈'),
  (3, N'裂', N'裂'),
  (3, N'說', N'說'),
  (3, N'廉', N'廉'),
  (3, N'念', N'念'),
  (3, N'捻', N'捻'),
  (3, N'殮', N'殮'),
  (3, N'簾', N'簾'),
  (3, N'獵', N'獵'),
  (3, N'令', N'令'),
  (3, N'囹', N'囹'),
  (3, N'寧', N'寧'),
  (3, N'嶺', N'嶺'),
  (3, N'怜', N'怜'),
  (3, N'玲', N'玲'),
  (3, N'瑩', N'瑩'),
  (3, N'羚', N'羚'),
  (3, N'聆', N'聆'),
  (3, N'鈴', N'鈴'),
  (3, N'零', N'零'),
  (3, N'靈', N'靈'),
  (3, N'領', N'領'),
  (3, N'例', N'例'),
  (3, N'禮', N'禮'),
  (3, N'醴', N'醴'),
  (3, N'隸', N'隸'),
  (3, N'惡', N'惡'),
  (3, N'了', N'了'),
  (3, N'僚', N'僚'),
  (3, N'寮', N'寮'),
  (3, N'尿', N'尿'),
  (3, N'料', N'料'),
  (3, N'樂', N'樂'),
  (3, N'燎', N'燎'),
  (3, N'療', N'療'),
  (3, N'蓼', N'蓼'),
  (3, N'遼', N'遼'),
  (3, N'龍', N'龍'),
  (3, N'暈', N'暈'),
  (3, N'阮', N'阮'),
  (3, N'劉', N'劉'),
  (3, N'杻', N'杻'),
  (3, N'柳', N'柳'),
  (3, N'流', N'流'),
  (3, N'溜', N'溜'),
  (3, N'琉', N'琉'),
  (3, N'留', N'留'),
  (3, N'硫', N'硫'),
  (3, N'紐', N'紐'),
  (3, N'類', N'類'),
  (3, N'六', N'六'),
  (3, N'戮', N'戮'),
  (3, N'陸', N'陸'),
  (3, N'倫', N'倫'),
  (3, N'崙', N'崙'),
  (3, N'淪', N'淪'),
  (3, N'輪', N'輪'),
  (3, N'律', N'律'),
  (3, N'慄', N'慄'),
  (3, N'栗', N'栗'),
  (3, N'率', N'率'),
  (3, N'隆', N'隆'),
  (3, N'利', N'利'),
  (3, N'吏', N'吏'),
  (3, N'履', N'履'),
  (3, N'易', N'易'),
  (3, N'李', N'李'),
  (3, N'梨', N'梨'),
  (3, N'泥', N'泥'),
  (3, N'理', N'理'),
  (3, N'痢', N'痢'),
  (3, N'罹', N'罹'),
  (3, N'裏', N'裏'),
  (3, N'裡', N'裡'),
  (3, N'里', N'里'),
  (3, N'離', N'離'),
  (3, N'匿', N'匿'),
  (3, N'溺', N'溺'),
  (3, N'吝', N'吝'),
  (3, N'燐', N'燐'),
  (3, N'璘', N'璘'),
  (3, N'藺', N'藺'),
  (3, N'隣', N'隣');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'鱗', N'鱗'),
  (3, N'麟', N'麟'),
  (3, N'林', N'林'),
  (3, N'淋', N'淋'),
  (3, N'臨', N'臨'),
  (3, N'立', N'立'),
  (3, N'笠', N'笠'),
  (3, N'粒', N'粒'),
  (3, N'狀', N'狀'),
  (3, N'炙', N'炙'),
  (3, N'識', N'識'),
  (3, N'什', N'什'),
  (3, N'茶', N'茶'),
  (3, N'刺', N'刺'),
  (3, N'切', N'切'),
  (3, N'度', N'度'),
  (3, N'拓', N'拓'),
  (3, N'糖', N'糖'),
  (3, N'宅', N'宅'),
  (3, N'洞', N'洞'),
  (3, N'暴', N'暴'),
  (3, N'輻', N'輻'),
  (3, N'行', N'行'),
  (3, N'降', N'降'),
  (3, N'見', N'見'),
  (3, N'廓', N'廓'),
  (3, N'兀', N'兀'),
  (3, N'嗀', N'嗀'),
  (3, N'塚', N'塚'),
  (3, N'晴', N'晴'),
  (3, N'凞', N'凞'),
  (3, N'猪', N'猪'),
  (3, N'益', N'益'),
  (3, N'礼', N'礼'),
  (3, N'神', N'神'),
  (3, N'祥', N'祥'),
  (3, N'福', N'福'),
  (3, N'靖', N'靖'),
  (3, N'精', N'精'),
  (3, N'羽', N'羽'),
  (3, N'蘒', N'蘒'),
  (3, N'諸', N'諸'),
  (3, N'逸', N'逸'),
  (3, N'都', N'都'),
  (3, N'飯', N'飯'),
  (3, N'飼', N'飼'),
  (3, N'館', N'館'),
  (3, N'鶴', N'鶴'),
  (3, N'郞', N'郞'),
  (3, N'隷', N'隷'),
  (3, N'侮', N'侮'),
  (3, N'僧', N'僧'),
  (3, N'免', N'免'),
  (3, N'勉', N'勉'),
  (3, N'勤', N'勤'),
  (3, N'卑', N'卑'),
  (3, N'喝', N'喝'),
  (3, N'嘆', N'嘆'),
  (3, N'器', N'器'),
  (3, N'塀', N'塀'),
  (3, N'墨', N'墨'),
  (3, N'層', N'層'),
  (3, N'屮', N'屮'),
  (3, N'悔', N'悔'),
  (3, N'慨', N'慨'),
  (3, N'憎', N'憎'),
  (3, N'懲', N'懲'),
  (3, N'敏', N'敏'),
  (3, N'既', N'既'),
  (3, N'暑', N'暑'),
  (3, N'梅', N'梅'),
  (3, N'海', N'海'),
  (3, N'渚', N'渚'),
  (3, N'漢', N'漢'),
  (3, N'煮', N'煮'),
  (3, N'爫', N'爫'),
  (3, N'琢', N'琢'),
  (3, N'碑', N'碑'),
  (3, N'社', N'社'),
  (3, N'祉', N'祉'),
  (3, N'祈', N'祈'),
  (3, N'祐', N'祐'),
  (3, N'祖', N'祖'),
  (3, N'祝', N'祝'),
  (3, N'禍', N'禍'),
  (3, N'禎', N'禎'),
  (3, N'穀', N'穀'),
  (3, N'突', N'突'),
  (3, N'節', N'節'),
  (3, N'練', N'練'),
  (3, N'縉', N'縉'),
  (3, N'繁', N'繁'),
  (3, N'署', N'署'),
  (3, N'者', N'者'),
  (3, N'臭', N'臭'),
  (3, N'艹', N'艹'),
  (3, N'艹', N'艹'),
  (3, N'著', N'著'),
  (3, N'褐', N'褐'),
  (3, N'視', N'視'),
  (3, N'謁', N'謁'),
  (3, N'謹', N'謹'),
  (3, N'賓', N'賓'),
  (3, N'贈', N'贈'),
  (3, N'辶', N'辶'),
  (3, N'逸', N'逸'),
  (3, N'難', N'難'),
  (3, N'響', N'響'),
  (3, N'頻', N'頻'),
  (3, N'恵', N'恵'),
  (3, N'𤋮', NCHAR(55376) + NCHAR(57070)),
  (3, N'舘', N'舘'),
  (3, N'並', N'並'),
  (3, N'况', N'况'),
  (3, N'全', N'全'),
  (3, N'侀', N'侀'),
  (3, N'充', N'充'),
  (3, N'冀', N'冀'),
  (3, N'勇', N'勇'),
  (3, N'勺', N'勺'),
  (3, N'喝', N'喝'),
  (3, N'啕', N'啕'),
  (3, N'喙', N'喙'),
  (3, N'嗢', N'嗢'),
  (3, N'塚', N'塚'),
  (3, N'墳', N'墳'),
  (3, N'奄', N'奄'),
  (3, N'奔', N'奔'),
  (3, N'婢', N'婢'),
  (3, N'嬨', N'嬨'),
  (3, N'廒', N'廒'),
  (3, N'廙', N'廙'),
  (3, N'彩', N'彩'),
  (3, N'徭', N'徭'),
  (3, N'惘', N'惘'),
  (3, N'慎', N'慎'),
  (3, N'愈', N'愈'),
  (3, N'憎', N'憎'),
  (3, N'慠', N'慠'),
  (3, N'懲', N'懲'),
  (3, N'戴', N'戴'),
  (3, N'揄', N'揄'),
  (3, N'搜', N'搜'),
  (3, N'摒', N'摒'),
  (3, N'敖', N'敖'),
  (3, N'晴', N'晴'),
  (3, N'朗', N'朗'),
  (3, N'望', N'望'),
  (3, N'杖', N'杖'),
  (3, N'歹', N'歹'),
  (3, N'殺', N'殺'),
  (3, N'流', N'流'),
  (3, N'滛', N'滛'),
  (3, N'滋', N'滋'),
  (3, N'漢', N'漢'),
  (3, N'瀞', N'瀞'),
  (3, N'煮', N'煮'),
  (3, N'瞧', N'瞧'),
  (3, N'爵', N'爵'),
  (3, N'犯', N'犯'),
  (3, N'猪', N'猪'),
  (3, N'瑱', N'瑱'),
  (3, N'甆', N'甆'),
  (3, N'画', N'画'),
  (3, N'瘝', N'瘝'),
  (3, N'瘟', N'瘟'),
  (3, N'益', N'益'),
  (3, N'盛', N'盛'),
  (3, N'直', N'直'),
  (3, N'睊', N'睊'),
  (3, N'着', N'着'),
  (3, N'磌', N'磌'),
  (3, N'窱', N'窱'),
  (3, N'節', N'節'),
  (3, N'类', N'类'),
  (3, N'絛', N'絛'),
  (3, N'練', N'練'),
  (3, N'缾', N'缾'),
  (3, N'者', N'者'),
  (3, N'荒', N'荒'),
  (3, N'華', N'華'),
  (3, N'蝹', N'蝹'),
  (3, N'襁', N'襁'),
  (3, N'覆', N'覆'),
  (3, N'視', N'視'),
  (3, N'調', N'調'),
  (3, N'諸', N'諸'),
  (3, N'請', N'請'),
  (3, N'謁', N'謁'),
  (3, N'諾', N'諾'),
  (3, N'諭', N'諭'),
  (3, N'謹', N'謹'),
  (3, N'變', N'變'),
  (3, N'贈', N'贈'),
  (3, N'輸', N'輸'),
  (3, N'遲', N'遲'),
  (3, N'醙', N'醙'),
  (3, N'鉶', N'鉶'),
  (3, N'陼', N'陼'),
  (3, N'難', N'難');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, N'靖', N'靖'),
  (3, N'韛', N'韛'),
  (3, N'響', N'響'),
  (3, N'頋', N'頋'),
  (3, N'頻', N'頻'),
  (3, N'鬒', N'鬒'),
  (3, N'龜', N'龜'),
  (3, N'𢡊', NCHAR(55370) + NCHAR(56394)),
  (3, N'𢡄', NCHAR(55370) + NCHAR(56388)),
  (3, N'𣏕', NCHAR(55372) + NCHAR(57301)),
  (3, N'㮝', N'㮝'),
  (3, N'䀘', N'䀘'),
  (3, N'䀹', N'䀹'),
  (3, N'𥉉', NCHAR(55380) + NCHAR(56905)),
  (3, N'𥳐', NCHAR(55383) + NCHAR(56528)),
  (3, N'𧻓', NCHAR(55391) + NCHAR(57043)),
  (3, N'齃', N'齃'),
  (3, N'龎', N'龎'),
  (3, N'ﬀ', N'ff'),
  (3, N'ﬁ', N'fi'),
  (3, N'ﬂ', N'fl'),
  (3, N'ﬃ', N'ffi'),
  (3, N'ﬄ', N'ffl'),
  (3, N'ﬅ', N'ſt'),
  (3, N'ﬆ', N'st'),
  (3, N'！', N'!'),
  (3, N'＂', N'"'),
  (3, N'＃', N'#'),
  (3, N'＄', N'$'),
  (3, N'％', N'%'),
  (3, N'＆', N'&'),
  (3, N'＇', N''''),
  (3, N'（', N'('),
  (3, N'）', N')'),
  (3, N'＊', N'*'),
  (3, N'＋', N'+'),
  (3, N'，', N','),
  (3, N'－', N'-'),
  (3, N'．', N'.'),
  (3, N'／', N'/'),
  (3, N'０', N'0'),
  (3, N'１', N'1'),
  (3, N'２', N'2'),
  (3, N'３', N'3'),
  (3, N'４', N'4'),
  (3, N'５', N'5'),
  (3, N'６', N'6'),
  (3, N'７', N'7'),
  (3, N'８', N'8'),
  (3, N'９', N'9'),
  (3, N'：', N':'),
  (3, N'；', N';'),
  (3, N'＜', N'<'),
  (3, N'＝', N'='),
  (3, N'＞', N'>'),
  (3, N'？', N'?'),
  (3, N'＠', N'@'),
  (3, N'Ａ', N'A'),
  (3, N'Ｂ', N'B'),
  (3, N'Ｃ', N'C'),
  (3, N'Ｄ', N'D'),
  (3, N'Ｅ', N'E'),
  (3, N'Ｆ', N'F'),
  (3, N'Ｇ', N'G'),
  (3, N'Ｈ', N'H'),
  (3, N'Ｉ', N'I'),
  (3, N'Ｊ', N'J'),
  (3, N'Ｋ', N'K'),
  (3, N'Ｌ', N'L'),
  (3, N'Ｍ', N'M'),
  (3, N'Ｎ', N'N'),
  (3, N'Ｏ', N'O'),
  (3, N'Ｐ', N'P'),
  (3, N'Ｑ', N'Q'),
  (3, N'Ｒ', N'R'),
  (3, N'Ｓ', N'S'),
  (3, N'Ｔ', N'T'),
  (3, N'Ｕ', N'U'),
  (3, N'Ｖ', N'V'),
  (3, N'Ｗ', N'W'),
  (3, N'Ｘ', N'X'),
  (3, N'Ｙ', N'Y'),
  (3, N'Ｚ', N'Z'),
  (3, N'［', N'['),
  (3, N'＼', N'\'),
  (3, N'］', N']'),
  (3, N'＾', N'^'),
  (3, N'＿', N'_'),
  (3, N'｀', N'`'),
  (3, N'ａ', N'a'),
  (3, N'ｂ', N'b'),
  (3, N'ｃ', N'c'),
  (3, N'ｄ', N'd'),
  (3, N'ｅ', N'e'),
  (3, N'ｆ', N'f'),
  (3, N'ｇ', N'g'),
  (3, N'ｈ', N'h'),
  (3, N'ｉ', N'i'),
  (3, N'ｊ', N'j'),
  (3, N'ｋ', N'k'),
  (3, N'ｌ', N'l'),
  (3, N'ｍ', N'm'),
  (3, N'ｎ', N'n'),
  (3, N'ｏ', N'o'),
  (3, N'ｐ', N'p'),
  (3, N'ｑ', N'q'),
  (3, N'ｒ', N'r'),
  (3, N'ｓ', N's'),
  (3, N'ｔ', N't'),
  (3, N'ｕ', N'u'),
  (3, N'ｖ', N'v'),
  (3, N'ｗ', N'w'),
  (3, N'ｘ', N'x'),
  (3, N'ｙ', N'y'),
  (3, N'ｚ', N'z'),
  (3, N'｛', N'{'),
  (3, N'｜', N'|'),
  (3, N'｝', N'}'),
  (3, N'～', N'~'),
  (3, N'｡', N'。'),
  (3, N'｢', N'「'),
  (3, N'｣', N'」'),
  (3, N'､', N'、'),
  (3, N'･', N'・'),
  (3, N'ｦ', N'ヲ'),
  (3, N'ｧ', N'ァ'),
  (3, N'ｨ', N'ィ'),
  (3, N'ｩ', N'ゥ'),
  (3, N'ｪ', N'ェ'),
  (3, N'ｫ', N'ォ'),
  (3, N'ｬ', N'ャ'),
  (3, N'ｭ', N'ュ'),
  (3, N'ｮ', N'ョ'),
  (3, N'ｯ', N'ッ'),
  (3, N'ｰ', N'ー'),
  (3, N'ｱ', N'ア'),
  (3, N'ｲ', N'イ'),
  (3, N'ｳ', N'ウ'),
  (3, N'ｴ', N'エ'),
  (3, N'ｵ', N'オ'),
  (3, N'ｶ', N'カ'),
  (3, N'ｷ', N'キ'),
  (3, N'ｸ', N'ク'),
  (3, N'ｹ', N'ケ'),
  (3, N'ｺ', N'コ'),
  (3, N'ｻ', N'サ'),
  (3, N'ｼ', N'シ'),
  (3, N'ｽ', N'ス'),
  (3, N'ｾ', N'セ'),
  (3, N'ｿ', N'ソ'),
  (3, N'ﾀ', N'タ'),
  (3, N'ﾁ', N'チ'),
  (3, N'ﾂ', N'ツ'),
  (3, N'ﾃ', N'テ'),
  (3, N'ﾄ', N'ト'),
  (3, N'ﾅ', N'ナ'),
  (3, N'ﾆ', N'ニ'),
  (3, N'ﾇ', N'ヌ'),
  (3, N'ﾈ', N'ネ'),
  (3, N'ﾉ', N'ノ'),
  (3, N'ﾊ', N'ハ'),
  (3, N'ﾋ', N'ヒ'),
  (3, N'ﾌ', N'フ'),
  (3, N'ﾍ', N'ヘ'),
  (3, N'ﾎ', N'ホ'),
  (3, N'ﾏ', N'マ'),
  (3, N'ﾐ', N'ミ'),
  (3, N'ﾑ', N'ム'),
  (3, N'ﾒ', N'メ'),
  (3, N'ﾓ', N'モ'),
  (3, N'ﾔ', N'ヤ'),
  (3, N'ﾕ', N'ユ'),
  (3, N'ﾖ', N'ヨ'),
  (3, N'ﾗ', N'ラ'),
  (3, N'ﾘ', N'リ'),
  (3, N'ﾙ', N'ル'),
  (3, N'ﾚ', N'レ'),
  (3, N'ﾛ', N'ロ'),
  (3, N'ﾜ', N'ワ'),
  (3, N'ﾝ', N'ン'),
  (3, N'ﾞ', N'゛'),
  (3, N'ﾟ', N'゜'),
  (3, N'￠', N'¢'),
  (3, N'￡', N'£'),
  (3, N'￢', N'¬'),
  (3, N'￣', N'¯'),
  (3, N'￤', N'¦'),
  (3, N'￥', N'¥'),
  (3, N'￦', N'₩'),
  (3, N'￨', N'│'),
  (3, N'￩', N'←'),
  (3, N'￪', N'↑'),
  (3, N'￫', N'→'),
  (3, N'￬', N'↓'),
  (3, N'￭', N'■'),
  (3, N'￮', N'○'),
  (3, NCHAR(55422) + NCHAR(56320), N'丽'),
  (3, NCHAR(55422) + NCHAR(56321), N'丸'),
  (3, NCHAR(55422) + NCHAR(56322), N'乁'),
  (3, NCHAR(55422) + NCHAR(56323), NCHAR(55360) + NCHAR(56610));
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, NCHAR(55422) + NCHAR(56324), N'你'),
  (3, NCHAR(55422) + NCHAR(56325), N'侮'),
  (3, NCHAR(55422) + NCHAR(56326), N'侻'),
  (3, NCHAR(55422) + NCHAR(56327), N'倂'),
  (3, NCHAR(55422) + NCHAR(56328), N'偺'),
  (3, NCHAR(55422) + NCHAR(56329), N'備'),
  (3, NCHAR(55422) + NCHAR(56330), N'僧'),
  (3, NCHAR(55422) + NCHAR(56331), N'像'),
  (3, NCHAR(55422) + NCHAR(56332), N'㒞'),
  (3, NCHAR(55422) + NCHAR(56333), NCHAR(55361) + NCHAR(56890)),
  (3, NCHAR(55422) + NCHAR(56334), N'免'),
  (3, NCHAR(55422) + NCHAR(56335), N'兔'),
  (3, NCHAR(55422) + NCHAR(56336), N'兤'),
  (3, NCHAR(55422) + NCHAR(56337), N'具'),
  (3, NCHAR(55422) + NCHAR(56338), NCHAR(55361) + NCHAR(56604)),
  (3, NCHAR(55422) + NCHAR(56339), N'㒹'),
  (3, NCHAR(55422) + NCHAR(56340), N'內'),
  (3, NCHAR(55422) + NCHAR(56341), N'再'),
  (3, NCHAR(55422) + NCHAR(56342), NCHAR(55361) + NCHAR(56651)),
  (3, NCHAR(55422) + NCHAR(56343), N'冗'),
  (3, NCHAR(55422) + NCHAR(56344), N'冤'),
  (3, NCHAR(55422) + NCHAR(56345), N'仌'),
  (3, NCHAR(55422) + NCHAR(56346), N'冬'),
  (3, NCHAR(55422) + NCHAR(56347), N'况'),
  (3, NCHAR(55422) + NCHAR(56348), NCHAR(55396) + NCHAR(56799)),
  (3, NCHAR(55422) + NCHAR(56349), N'凵'),
  (3, NCHAR(55422) + NCHAR(56350), N'刃'),
  (3, NCHAR(55422) + NCHAR(56351), N'㓟'),
  (3, NCHAR(55422) + NCHAR(56352), N'刻'),
  (3, NCHAR(55422) + NCHAR(56353), N'剆'),
  (3, NCHAR(55422) + NCHAR(56354), N'割'),
  (3, NCHAR(55422) + NCHAR(56355), N'剷'),
  (3, NCHAR(55422) + NCHAR(56356), N'㔕'),
  (3, NCHAR(55422) + NCHAR(56357), N'勇'),
  (3, NCHAR(55422) + NCHAR(56358), N'勉'),
  (3, NCHAR(55422) + NCHAR(56359), N'勤'),
  (3, NCHAR(55422) + NCHAR(56360), N'勺'),
  (3, NCHAR(55422) + NCHAR(56361), N'包'),
  (3, NCHAR(55422) + NCHAR(56362), N'匆'),
  (3, NCHAR(55422) + NCHAR(56363), N'北'),
  (3, NCHAR(55422) + NCHAR(56364), N'卉'),
  (3, NCHAR(55422) + NCHAR(56365), N'卑'),
  (3, NCHAR(55422) + NCHAR(56366), N'博'),
  (3, NCHAR(55422) + NCHAR(56367), N'即'),
  (3, NCHAR(55422) + NCHAR(56368), N'卽'),
  (3, NCHAR(55422) + NCHAR(56369), N'卿'),
  (3, NCHAR(55422) + NCHAR(56370), N'卿'),
  (3, NCHAR(55422) + NCHAR(56371), N'卿'),
  (3, NCHAR(55422) + NCHAR(56372), NCHAR(55362) + NCHAR(56876)),
  (3, NCHAR(55422) + NCHAR(56373), N'灰'),
  (3, NCHAR(55422) + NCHAR(56374), N'及'),
  (3, NCHAR(55422) + NCHAR(56375), N'叟'),
  (3, NCHAR(55422) + NCHAR(56376), NCHAR(55362) + NCHAR(57187)),
  (3, NCHAR(55422) + NCHAR(56377), N'叫'),
  (3, NCHAR(55422) + NCHAR(56378), N'叱'),
  (3, NCHAR(55422) + NCHAR(56379), N'吆'),
  (3, NCHAR(55422) + NCHAR(56380), N'咞'),
  (3, NCHAR(55422) + NCHAR(56381), N'吸'),
  (3, NCHAR(55422) + NCHAR(56382), N'呈'),
  (3, NCHAR(55422) + NCHAR(56383), N'周'),
  (3, NCHAR(55422) + NCHAR(56384), N'咢'),
  (3, NCHAR(55422) + NCHAR(56385), N'哶'),
  (3, NCHAR(55422) + NCHAR(56386), N'唐'),
  (3, NCHAR(55422) + NCHAR(56387), N'啓'),
  (3, NCHAR(55422) + NCHAR(56388), N'啣'),
  (3, NCHAR(55422) + NCHAR(56389), N'善'),
  (3, NCHAR(55422) + NCHAR(56390), N'善'),
  (3, NCHAR(55422) + NCHAR(56391), N'喙'),
  (3, NCHAR(55422) + NCHAR(56392), N'喫'),
  (3, NCHAR(55422) + NCHAR(56393), N'喳'),
  (3, NCHAR(55422) + NCHAR(56394), N'嗂'),
  (3, NCHAR(55422) + NCHAR(56395), N'圖'),
  (3, NCHAR(55422) + NCHAR(56396), N'嘆'),
  (3, NCHAR(55422) + NCHAR(56397), N'圗'),
  (3, NCHAR(55422) + NCHAR(56398), N'噑'),
  (3, NCHAR(55422) + NCHAR(56399), N'噴'),
  (3, NCHAR(55422) + NCHAR(56400), N'切'),
  (3, NCHAR(55422) + NCHAR(56401), N'壮'),
  (3, NCHAR(55422) + NCHAR(56402), N'城'),
  (3, NCHAR(55422) + NCHAR(56403), N'埴'),
  (3, NCHAR(55422) + NCHAR(56404), N'堍'),
  (3, NCHAR(55422) + NCHAR(56405), N'型'),
  (3, NCHAR(55422) + NCHAR(56406), N'堲'),
  (3, NCHAR(55422) + NCHAR(56407), N'報'),
  (3, NCHAR(55422) + NCHAR(56408), N'墬'),
  (3, NCHAR(55422) + NCHAR(56409), NCHAR(55365) + NCHAR(56548)),
  (3, NCHAR(55422) + NCHAR(56410), N'売'),
  (3, NCHAR(55422) + NCHAR(56411), N'壷'),
  (3, NCHAR(55422) + NCHAR(56412), N'夆'),
  (3, NCHAR(55422) + NCHAR(56413), N'多'),
  (3, NCHAR(55422) + NCHAR(56414), N'夢'),
  (3, NCHAR(55422) + NCHAR(56415), N'奢'),
  (3, NCHAR(55422) + NCHAR(56416), NCHAR(55365) + NCHAR(57000)),
  (3, NCHAR(55422) + NCHAR(56417), NCHAR(55365) + NCHAR(57066)),
  (3, NCHAR(55422) + NCHAR(56418), N'姬'),
  (3, NCHAR(55422) + NCHAR(56419), N'娛'),
  (3, NCHAR(55422) + NCHAR(56420), N'娧'),
  (3, NCHAR(55422) + NCHAR(56421), N'姘'),
  (3, NCHAR(55422) + NCHAR(56422), N'婦'),
  (3, NCHAR(55422) + NCHAR(56423), N'㛮'),
  (3, NCHAR(55422) + NCHAR(56424), N'㛼'),
  (3, NCHAR(55422) + NCHAR(56425), N'嬈'),
  (3, NCHAR(55422) + NCHAR(56426), N'嬾'),
  (3, NCHAR(55422) + NCHAR(56427), N'嬾'),
  (3, NCHAR(55422) + NCHAR(56428), NCHAR(55366) + NCHAR(56776)),
  (3, NCHAR(55422) + NCHAR(56429), N'寃'),
  (3, NCHAR(55422) + NCHAR(56430), N'寘'),
  (3, NCHAR(55422) + NCHAR(56431), N'寧'),
  (3, NCHAR(55422) + NCHAR(56432), N'寳'),
  (3, NCHAR(55422) + NCHAR(56433), NCHAR(55366) + NCHAR(57112)),
  (3, NCHAR(55422) + NCHAR(56434), N'寿'),
  (3, NCHAR(55422) + NCHAR(56435), N'将'),
  (3, NCHAR(55422) + NCHAR(56436), N'当'),
  (3, NCHAR(55422) + NCHAR(56437), N'尢'),
  (3, NCHAR(55422) + NCHAR(56438), N'㞁'),
  (3, NCHAR(55422) + NCHAR(56439), N'屠'),
  (3, NCHAR(55422) + NCHAR(56440), N'屮'),
  (3, NCHAR(55422) + NCHAR(56441), N'峀'),
  (3, NCHAR(55422) + NCHAR(56442), N'岍'),
  (3, NCHAR(55422) + NCHAR(56443), NCHAR(55367) + NCHAR(56804)),
  (3, NCHAR(55422) + NCHAR(56444), N'嵃'),
  (3, NCHAR(55422) + NCHAR(56445), NCHAR(55367) + NCHAR(56806)),
  (3, NCHAR(55422) + NCHAR(56446), N'嵮'),
  (3, NCHAR(55422) + NCHAR(56447), N'嵫'),
  (3, NCHAR(55422) + NCHAR(56448), N'嵼'),
  (3, NCHAR(55422) + NCHAR(56449), N'巡'),
  (3, NCHAR(55422) + NCHAR(56450), N'巢'),
  (3, NCHAR(55422) + NCHAR(56451), N'㠯'),
  (3, NCHAR(55422) + NCHAR(56452), N'巽'),
  (3, NCHAR(55422) + NCHAR(56453), N'帨'),
  (3, NCHAR(55422) + NCHAR(56454), N'帽'),
  (3, NCHAR(55422) + NCHAR(56455), N'幩'),
  (3, NCHAR(55422) + NCHAR(56456), N'㡢'),
  (3, NCHAR(55422) + NCHAR(56457), NCHAR(55368) + NCHAR(56707)),
  (3, NCHAR(55422) + NCHAR(56458), N'㡼'),
  (3, NCHAR(55422) + NCHAR(56459), N'庰'),
  (3, NCHAR(55422) + NCHAR(56460), N'庳'),
  (3, NCHAR(55422) + NCHAR(56461), N'庶'),
  (3, NCHAR(55422) + NCHAR(56462), N'廊'),
  (3, NCHAR(55422) + NCHAR(56463), NCHAR(55400) + NCHAR(57234)),
  (3, NCHAR(55422) + NCHAR(56464), N'廾'),
  (3, NCHAR(55422) + NCHAR(56465), NCHAR(55368) + NCHAR(57137)),
  (3, NCHAR(55422) + NCHAR(56466), NCHAR(55368) + NCHAR(57137)),
  (3, NCHAR(55422) + NCHAR(56467), N'舁'),
  (3, NCHAR(55422) + NCHAR(56468), N'弢'),
  (3, NCHAR(55422) + NCHAR(56469), N'弢'),
  (3, NCHAR(55422) + NCHAR(56470), N'㣇'),
  (3, NCHAR(55422) + NCHAR(56471), NCHAR(55372) + NCHAR(57016)),
  (3, NCHAR(55422) + NCHAR(56472), NCHAR(55384) + NCHAR(56794)),
  (3, NCHAR(55422) + NCHAR(56473), N'形'),
  (3, NCHAR(55422) + NCHAR(56474), N'彫'),
  (3, NCHAR(55422) + NCHAR(56475), N'㣣'),
  (3, NCHAR(55422) + NCHAR(56476), N'徚'),
  (3, NCHAR(55422) + NCHAR(56477), N'忍'),
  (3, NCHAR(55422) + NCHAR(56478), N'志'),
  (3, NCHAR(55422) + NCHAR(56479), N'忹'),
  (3, NCHAR(55422) + NCHAR(56480), N'悁'),
  (3, NCHAR(55422) + NCHAR(56481), N'㤺'),
  (3, NCHAR(55422) + NCHAR(56482), N'㤜'),
  (3, NCHAR(55422) + NCHAR(56483), N'悔'),
  (3, NCHAR(55422) + NCHAR(56484), NCHAR(55369) + NCHAR(57044)),
  (3, NCHAR(55422) + NCHAR(56485), N'惇'),
  (3, NCHAR(55422) + NCHAR(56486), N'慈'),
  (3, NCHAR(55422) + NCHAR(56487), N'慌'),
  (3, NCHAR(55422) + NCHAR(56488), N'慎'),
  (3, NCHAR(55422) + NCHAR(56489), N'慌'),
  (3, NCHAR(55422) + NCHAR(56490), N'慺'),
  (3, NCHAR(55422) + NCHAR(56491), N'憎'),
  (3, NCHAR(55422) + NCHAR(56492), N'憲'),
  (3, NCHAR(55422) + NCHAR(56493), N'憤'),
  (3, NCHAR(55422) + NCHAR(56494), N'憯'),
  (3, NCHAR(55422) + NCHAR(56495), N'懞'),
  (3, NCHAR(55422) + NCHAR(56496), N'懲'),
  (3, NCHAR(55422) + NCHAR(56497), N'懶'),
  (3, NCHAR(55422) + NCHAR(56498), N'成'),
  (3, NCHAR(55422) + NCHAR(56499), N'戛'),
  (3, NCHAR(55422) + NCHAR(56500), N'扝'),
  (3, NCHAR(55422) + NCHAR(56501), N'抱'),
  (3, NCHAR(55422) + NCHAR(56502), N'拔'),
  (3, NCHAR(55422) + NCHAR(56503), N'捐'),
  (3, NCHAR(55422) + NCHAR(56504), NCHAR(55370) + NCHAR(57100)),
  (3, NCHAR(55422) + NCHAR(56505), N'挽'),
  (3, NCHAR(55422) + NCHAR(56506), N'拼'),
  (3, NCHAR(55422) + NCHAR(56507), N'捨'),
  (3, NCHAR(55422) + NCHAR(56508), N'掃'),
  (3, NCHAR(55422) + NCHAR(56509), N'揤'),
  (3, NCHAR(55422) + NCHAR(56510), NCHAR(55370) + NCHAR(57329)),
  (3, NCHAR(55422) + NCHAR(56511), N'搢'),
  (3, NCHAR(55422) + NCHAR(56512), N'揅'),
  (3, NCHAR(55422) + NCHAR(56513), N'掩'),
  (3, NCHAR(55422) + NCHAR(56514), N'㨮'),
  (3, NCHAR(55422) + NCHAR(56515), N'摩'),
  (3, NCHAR(55422) + NCHAR(56516), N'摾'),
  (3, NCHAR(55422) + NCHAR(56517), N'撝'),
  (3, NCHAR(55422) + NCHAR(56518), N'摷'),
  (3, NCHAR(55422) + NCHAR(56519), N'㩬'),
  (3, NCHAR(55422) + NCHAR(56520), N'敏'),
  (3, NCHAR(55422) + NCHAR(56521), N'敬'),
  (3, NCHAR(55422) + NCHAR(56522), NCHAR(55372) + NCHAR(56330)),
  (3, NCHAR(55422) + NCHAR(56523), N'旣');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, NCHAR(55422) + NCHAR(56524), N'書'),
  (3, NCHAR(55422) + NCHAR(56525), N'晉'),
  (3, NCHAR(55422) + NCHAR(56526), N'㬙'),
  (3, NCHAR(55422) + NCHAR(56527), N'暑'),
  (3, NCHAR(55422) + NCHAR(56528), N'㬈'),
  (3, NCHAR(55422) + NCHAR(56529), N'㫤'),
  (3, NCHAR(55422) + NCHAR(56530), N'冒'),
  (3, NCHAR(55422) + NCHAR(56531), N'冕'),
  (3, NCHAR(55422) + NCHAR(56532), N'最'),
  (3, NCHAR(55422) + NCHAR(56533), N'暜'),
  (3, NCHAR(55422) + NCHAR(56534), N'肭'),
  (3, NCHAR(55422) + NCHAR(56535), N'䏙'),
  (3, NCHAR(55422) + NCHAR(56536), N'朗'),
  (3, NCHAR(55422) + NCHAR(56537), N'望'),
  (3, NCHAR(55422) + NCHAR(56538), N'朡'),
  (3, NCHAR(55422) + NCHAR(56539), N'杞'),
  (3, NCHAR(55422) + NCHAR(56540), N'杓'),
  (3, NCHAR(55422) + NCHAR(56541), NCHAR(55372) + NCHAR(57283)),
  (3, NCHAR(55422) + NCHAR(56542), N'㭉'),
  (3, NCHAR(55422) + NCHAR(56543), N'柺'),
  (3, NCHAR(55422) + NCHAR(56544), N'枅'),
  (3, NCHAR(55422) + NCHAR(56545), N'桒'),
  (3, NCHAR(55422) + NCHAR(56546), N'梅'),
  (3, NCHAR(55422) + NCHAR(56547), NCHAR(55373) + NCHAR(56429)),
  (3, NCHAR(55422) + NCHAR(56548), N'梎'),
  (3, NCHAR(55422) + NCHAR(56549), N'栟'),
  (3, NCHAR(55422) + NCHAR(56550), N'椔'),
  (3, NCHAR(55422) + NCHAR(56551), N'㮝'),
  (3, NCHAR(55422) + NCHAR(56552), N'楂'),
  (3, NCHAR(55422) + NCHAR(56553), N'榣'),
  (3, NCHAR(55422) + NCHAR(56554), N'槪'),
  (3, NCHAR(55422) + NCHAR(56555), N'檨'),
  (3, NCHAR(55422) + NCHAR(56556), NCHAR(55373) + NCHAR(56995)),
  (3, NCHAR(55422) + NCHAR(56557), N'櫛'),
  (3, NCHAR(55422) + NCHAR(56558), N'㰘'),
  (3, NCHAR(55422) + NCHAR(56559), N'次'),
  (3, NCHAR(55422) + NCHAR(56560), NCHAR(55374) + NCHAR(56487)),
  (3, NCHAR(55422) + NCHAR(56561), N'歔'),
  (3, NCHAR(55422) + NCHAR(56562), N'㱎'),
  (3, NCHAR(55422) + NCHAR(56563), N'歲'),
  (3, NCHAR(55422) + NCHAR(56564), N'殟'),
  (3, NCHAR(55422) + NCHAR(56565), N'殺'),
  (3, NCHAR(55422) + NCHAR(56566), N'殻'),
  (3, NCHAR(55422) + NCHAR(56567), NCHAR(55374) + NCHAR(56973)),
  (3, NCHAR(55422) + NCHAR(56568), NCHAR(55367) + NCHAR(56587)),
  (3, NCHAR(55422) + NCHAR(56569), NCHAR(55374) + NCHAR(57082)),
  (3, NCHAR(55422) + NCHAR(56570), N'汎'),
  (3, NCHAR(55422) + NCHAR(56571), NCHAR(55375) + NCHAR(56508)),
  (3, NCHAR(55422) + NCHAR(56572), N'沿'),
  (3, NCHAR(55422) + NCHAR(56573), N'泍'),
  (3, NCHAR(55422) + NCHAR(56574), N'汧'),
  (3, NCHAR(55422) + NCHAR(56575), N'洖'),
  (3, NCHAR(55422) + NCHAR(56576), N'派'),
  (3, NCHAR(55422) + NCHAR(56577), N'海'),
  (3, NCHAR(55422) + NCHAR(56578), N'流'),
  (3, NCHAR(55422) + NCHAR(56579), N'浩'),
  (3, NCHAR(55422) + NCHAR(56580), N'浸'),
  (3, NCHAR(55422) + NCHAR(56581), N'涅'),
  (3, NCHAR(55422) + NCHAR(56582), NCHAR(55375) + NCHAR(56606)),
  (3, NCHAR(55422) + NCHAR(56583), N'洴'),
  (3, NCHAR(55422) + NCHAR(56584), N'港'),
  (3, NCHAR(55422) + NCHAR(56585), N'湮'),
  (3, NCHAR(55422) + NCHAR(56586), N'㴳'),
  (3, NCHAR(55422) + NCHAR(56587), N'滋'),
  (3, NCHAR(55422) + NCHAR(56588), N'滇'),
  (3, NCHAR(55422) + NCHAR(56589), NCHAR(55375) + NCHAR(57041)),
  (3, NCHAR(55422) + NCHAR(56590), N'淹'),
  (3, NCHAR(55422) + NCHAR(56591), N'潮'),
  (3, NCHAR(55422) + NCHAR(56592), NCHAR(55375) + NCHAR(57182)),
  (3, NCHAR(55422) + NCHAR(56593), NCHAR(55375) + NCHAR(57230)),
  (3, NCHAR(55422) + NCHAR(56594), N'濆'),
  (3, NCHAR(55422) + NCHAR(56595), N'瀹'),
  (3, NCHAR(55422) + NCHAR(56596), N'瀞'),
  (3, NCHAR(55422) + NCHAR(56597), N'瀛'),
  (3, NCHAR(55422) + NCHAR(56598), N'㶖'),
  (3, NCHAR(55422) + NCHAR(56599), N'灊'),
  (3, NCHAR(55422) + NCHAR(56600), N'災'),
  (3, NCHAR(55422) + NCHAR(56601), N'灷'),
  (3, NCHAR(55422) + NCHAR(56602), N'炭'),
  (3, NCHAR(55422) + NCHAR(56603), NCHAR(55361) + NCHAR(56613)),
  (3, NCHAR(55422) + NCHAR(56604), N'煅'),
  (3, NCHAR(55422) + NCHAR(56605), NCHAR(55376) + NCHAR(56931)),
  (3, NCHAR(55422) + NCHAR(56606), N'熜'),
  (3, NCHAR(55422) + NCHAR(56607), NCHAR(55376) + NCHAR(57259)),
  (3, NCHAR(55422) + NCHAR(56608), N'爨'),
  (3, NCHAR(55422) + NCHAR(56609), N'爵'),
  (3, NCHAR(55422) + NCHAR(56610), N'牐'),
  (3, NCHAR(55422) + NCHAR(56611), NCHAR(55377) + NCHAR(56840)),
  (3, NCHAR(55422) + NCHAR(56612), N'犀'),
  (3, NCHAR(55422) + NCHAR(56613), N'犕'),
  (3, NCHAR(55422) + NCHAR(56614), NCHAR(55377) + NCHAR(57141)),
  (3, NCHAR(55422) + NCHAR(56615), NCHAR(55378) + NCHAR(56340)),
  (3, NCHAR(55422) + NCHAR(56616), N'獺'),
  (3, NCHAR(55422) + NCHAR(56617), N'王'),
  (3, NCHAR(55422) + NCHAR(56618), N'㺬'),
  (3, NCHAR(55422) + NCHAR(56619), N'玥'),
  (3, NCHAR(55422) + NCHAR(56620), N'㺸'),
  (3, NCHAR(55422) + NCHAR(56621), N'㺸'),
  (3, NCHAR(55422) + NCHAR(56622), N'瑇'),
  (3, NCHAR(55422) + NCHAR(56623), N'瑜'),
  (3, NCHAR(55422) + NCHAR(56624), N'瑱'),
  (3, NCHAR(55422) + NCHAR(56625), N'璅'),
  (3, NCHAR(55422) + NCHAR(56626), N'瓊'),
  (3, NCHAR(55422) + NCHAR(56627), N'㼛'),
  (3, NCHAR(55422) + NCHAR(56628), N'甤'),
  (3, NCHAR(55422) + NCHAR(56629), NCHAR(55379) + NCHAR(56374)),
  (3, NCHAR(55422) + NCHAR(56630), N'甾'),
  (3, NCHAR(55422) + NCHAR(56631), NCHAR(55379) + NCHAR(56466)),
  (3, NCHAR(55422) + NCHAR(56632), N'異'),
  (3, NCHAR(55422) + NCHAR(56633), NCHAR(55368) + NCHAR(56735)),
  (3, NCHAR(55422) + NCHAR(56634), N'瘐'),
  (3, NCHAR(55422) + NCHAR(56635), NCHAR(55379) + NCHAR(57249)),
  (3, NCHAR(55422) + NCHAR(56636), NCHAR(55379) + NCHAR(57272)),
  (3, NCHAR(55422) + NCHAR(56637), NCHAR(55380) + NCHAR(56388)),
  (3, NCHAR(55422) + NCHAR(56638), N'㿼'),
  (3, NCHAR(55422) + NCHAR(56639), N'䀈'),
  (3, NCHAR(55422) + NCHAR(56640), N'直'),
  (3, NCHAR(55422) + NCHAR(56641), NCHAR(55380) + NCHAR(56563)),
  (3, NCHAR(55422) + NCHAR(56642), NCHAR(55380) + NCHAR(56562)),
  (3, NCHAR(55422) + NCHAR(56643), NCHAR(55380) + NCHAR(56601)),
  (3, NCHAR(55422) + NCHAR(56644), NCHAR(55380) + NCHAR(56627)),
  (3, NCHAR(55422) + NCHAR(56645), N'眞'),
  (3, NCHAR(55422) + NCHAR(56646), N'真'),
  (3, NCHAR(55422) + NCHAR(56647), N'真'),
  (3, NCHAR(55422) + NCHAR(56648), N'睊'),
  (3, NCHAR(55422) + NCHAR(56649), N'䀹'),
  (3, NCHAR(55422) + NCHAR(56650), N'瞋'),
  (3, NCHAR(55422) + NCHAR(56651), N'䁆'),
  (3, NCHAR(55422) + NCHAR(56652), N'䂖'),
  (3, NCHAR(55422) + NCHAR(56653), NCHAR(55381) + NCHAR(56349)),
  (3, NCHAR(55422) + NCHAR(56654), N'硎'),
  (3, NCHAR(55422) + NCHAR(56655), N'碌'),
  (3, NCHAR(55422) + NCHAR(56656), N'磌'),
  (3, NCHAR(55422) + NCHAR(56657), N'䃣'),
  (3, NCHAR(55422) + NCHAR(56658), NCHAR(55381) + NCHAR(56870)),
  (3, NCHAR(55422) + NCHAR(56659), N'祖'),
  (3, NCHAR(55422) + NCHAR(56660), NCHAR(55381) + NCHAR(56986)),
  (3, NCHAR(55422) + NCHAR(56661), NCHAR(55381) + NCHAR(57029)),
  (3, NCHAR(55422) + NCHAR(56662), N'福'),
  (3, NCHAR(55422) + NCHAR(56663), N'秫'),
  (3, NCHAR(55422) + NCHAR(56664), N'䄯'),
  (3, NCHAR(55422) + NCHAR(56665), N'穀'),
  (3, NCHAR(55422) + NCHAR(56666), N'穊'),
  (3, NCHAR(55422) + NCHAR(56667), N'穏'),
  (3, NCHAR(55422) + NCHAR(56668), NCHAR(55382) + NCHAR(56700)),
  (3, NCHAR(55422) + NCHAR(56669), NCHAR(55382) + NCHAR(56999)),
  (3, NCHAR(55422) + NCHAR(56670), NCHAR(55382) + NCHAR(56999)),
  (3, NCHAR(55422) + NCHAR(56671), N'竮'),
  (3, NCHAR(55422) + NCHAR(56672), N'䈂'),
  (3, NCHAR(55422) + NCHAR(56673), NCHAR(55382) + NCHAR(57259)),
  (3, NCHAR(55422) + NCHAR(56674), N'篆'),
  (3, NCHAR(55422) + NCHAR(56675), N'築'),
  (3, NCHAR(55422) + NCHAR(56676), N'䈧'),
  (3, NCHAR(55422) + NCHAR(56677), NCHAR(55383) + NCHAR(56448)),
  (3, NCHAR(55422) + NCHAR(56678), N'糒'),
  (3, NCHAR(55422) + NCHAR(56679), N'䊠'),
  (3, NCHAR(55422) + NCHAR(56680), N'糨'),
  (3, NCHAR(55422) + NCHAR(56681), N'糣'),
  (3, NCHAR(55422) + NCHAR(56682), N'紀'),
  (3, NCHAR(55422) + NCHAR(56683), NCHAR(55383) + NCHAR(57222)),
  (3, NCHAR(55422) + NCHAR(56684), N'絣'),
  (3, NCHAR(55422) + NCHAR(56685), N'䌁'),
  (3, NCHAR(55422) + NCHAR(56686), N'緇'),
  (3, NCHAR(55422) + NCHAR(56687), N'縂'),
  (3, NCHAR(55422) + NCHAR(56688), N'繅'),
  (3, NCHAR(55422) + NCHAR(56689), N'䌴'),
  (3, NCHAR(55422) + NCHAR(56690), NCHAR(55384) + NCHAR(56872)),
  (3, NCHAR(55422) + NCHAR(56691), NCHAR(55384) + NCHAR(56903)),
  (3, NCHAR(55422) + NCHAR(56692), N'䍙'),
  (3, NCHAR(55422) + NCHAR(56693), NCHAR(55384) + NCHAR(57049)),
  (3, NCHAR(55422) + NCHAR(56694), N'罺'),
  (3, NCHAR(55422) + NCHAR(56695), NCHAR(55384) + NCHAR(57150)),
  (3, NCHAR(55422) + NCHAR(56696), N'羕'),
  (3, NCHAR(55422) + NCHAR(56697), N'翺'),
  (3, NCHAR(55422) + NCHAR(56698), N'者'),
  (3, NCHAR(55422) + NCHAR(56699), NCHAR(55385) + NCHAR(56538)),
  (3, NCHAR(55422) + NCHAR(56700), NCHAR(55385) + NCHAR(56611)),
  (3, NCHAR(55422) + NCHAR(56701), N'聠'),
  (3, NCHAR(55422) + NCHAR(56702), NCHAR(55385) + NCHAR(56744)),
  (3, NCHAR(55422) + NCHAR(56703), N'聰'),
  (3, NCHAR(55422) + NCHAR(56704), NCHAR(55372) + NCHAR(57183)),
  (3, NCHAR(55422) + NCHAR(56705), N'䏕'),
  (3, NCHAR(55422) + NCHAR(56706), N'育'),
  (3, NCHAR(55422) + NCHAR(56707), N'脃'),
  (3, NCHAR(55422) + NCHAR(56708), N'䐋'),
  (3, NCHAR(55422) + NCHAR(56709), N'脾'),
  (3, NCHAR(55422) + NCHAR(56710), N'媵'),
  (3, NCHAR(55422) + NCHAR(56711), NCHAR(55385) + NCHAR(57255)),
  (3, NCHAR(55422) + NCHAR(56712), NCHAR(55385) + NCHAR(57269)),
  (3, NCHAR(55422) + NCHAR(56713), NCHAR(55372) + NCHAR(57235)),
  (3, NCHAR(55422) + NCHAR(56714), NCHAR(55372) + NCHAR(57244)),
  (3, NCHAR(55422) + NCHAR(56715), N'舁'),
  (3, NCHAR(55422) + NCHAR(56716), N'舄'),
  (3, NCHAR(55422) + NCHAR(56717), N'辞'),
  (3, NCHAR(55422) + NCHAR(56718), N'䑫'),
  (3, NCHAR(55422) + NCHAR(56719), N'芑'),
  (3, NCHAR(55422) + NCHAR(56720), N'芋'),
  (3, NCHAR(55422) + NCHAR(56721), N'芝'),
  (3, NCHAR(55422) + NCHAR(56722), N'劳'),
  (3, NCHAR(55422) + NCHAR(56723), N'花');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (3, NCHAR(55422) + NCHAR(56724), N'芳'),
  (3, NCHAR(55422) + NCHAR(56725), N'芽'),
  (3, NCHAR(55422) + NCHAR(56726), N'苦'),
  (3, NCHAR(55422) + NCHAR(56727), NCHAR(55386) + NCHAR(57148)),
  (3, NCHAR(55422) + NCHAR(56728), N'若'),
  (3, NCHAR(55422) + NCHAR(56729), N'茝'),
  (3, NCHAR(55422) + NCHAR(56730), N'荣'),
  (3, NCHAR(55422) + NCHAR(56731), N'莭'),
  (3, NCHAR(55422) + NCHAR(56732), N'茣'),
  (3, NCHAR(55422) + NCHAR(56733), N'莽'),
  (3, NCHAR(55422) + NCHAR(56734), N'菧'),
  (3, NCHAR(55422) + NCHAR(56735), N'著'),
  (3, NCHAR(55422) + NCHAR(56736), N'荓'),
  (3, NCHAR(55422) + NCHAR(56737), N'菊'),
  (3, NCHAR(55422) + NCHAR(56738), N'菌'),
  (3, NCHAR(55422) + NCHAR(56739), N'菜'),
  (3, NCHAR(55422) + NCHAR(56740), NCHAR(55387) + NCHAR(56374)),
  (3, NCHAR(55422) + NCHAR(56741), NCHAR(55387) + NCHAR(56683)),
  (3, NCHAR(55422) + NCHAR(56742), NCHAR(55387) + NCHAR(56533)),
  (3, NCHAR(55422) + NCHAR(56743), N'䔫'),
  (3, NCHAR(55422) + NCHAR(56744), N'蓱'),
  (3, NCHAR(55422) + NCHAR(56745), N'蓳'),
  (3, NCHAR(55422) + NCHAR(56746), N'蔖'),
  (3, NCHAR(55422) + NCHAR(56747), NCHAR(55388) + NCHAR(57290)),
  (3, NCHAR(55422) + NCHAR(56748), N'蕤'),
  (3, NCHAR(55422) + NCHAR(56749), NCHAR(55387) + NCHAR(57132)),
  (3, NCHAR(55422) + NCHAR(56750), N'䕝'),
  (3, NCHAR(55422) + NCHAR(56751), N'䕡'),
  (3, NCHAR(55422) + NCHAR(56752), NCHAR(55387) + NCHAR(57265)),
  (3, NCHAR(55422) + NCHAR(56753), NCHAR(55388) + NCHAR(56530)),
  (3, NCHAR(55422) + NCHAR(56754), N'䕫'),
  (3, NCHAR(55422) + NCHAR(56755), N'虐'),
  (3, NCHAR(55422) + NCHAR(56756), N'虜'),
  (3, NCHAR(55422) + NCHAR(56757), N'虧'),
  (3, NCHAR(55422) + NCHAR(56758), N'虩'),
  (3, NCHAR(55422) + NCHAR(56759), N'蚩'),
  (3, NCHAR(55422) + NCHAR(56760), N'蚈'),
  (3, NCHAR(55422) + NCHAR(56761), N'蜎'),
  (3, NCHAR(55422) + NCHAR(56762), N'蛢'),
  (3, NCHAR(55422) + NCHAR(56763), N'蝹'),
  (3, NCHAR(55422) + NCHAR(56764), N'蜨'),
  (3, NCHAR(55422) + NCHAR(56765), N'蝫'),
  (3, NCHAR(55422) + NCHAR(56766), N'螆'),
  (3, NCHAR(55422) + NCHAR(56767), N'䗗'),
  (3, NCHAR(55422) + NCHAR(56768), N'蟡'),
  (3, NCHAR(55422) + NCHAR(56769), N'蠁'),
  (3, NCHAR(55422) + NCHAR(56770), N'䗹'),
  (3, NCHAR(55422) + NCHAR(56771), N'衠'),
  (3, NCHAR(55422) + NCHAR(56772), N'衣'),
  (3, NCHAR(55422) + NCHAR(56773), NCHAR(55389) + NCHAR(56935)),
  (3, NCHAR(55422) + NCHAR(56774), N'裗'),
  (3, NCHAR(55422) + NCHAR(56775), N'裞'),
  (3, NCHAR(55422) + NCHAR(56776), N'䘵'),
  (3, NCHAR(55422) + NCHAR(56777), N'裺'),
  (3, NCHAR(55422) + NCHAR(56778), N'㒻'),
  (3, NCHAR(55422) + NCHAR(56779), NCHAR(55390) + NCHAR(56494)),
  (3, NCHAR(55422) + NCHAR(56780), NCHAR(55390) + NCHAR(56678)),
  (3, NCHAR(55422) + NCHAR(56781), N'䚾'),
  (3, NCHAR(55422) + NCHAR(56782), N'䛇'),
  (3, NCHAR(55422) + NCHAR(56783), N'誠'),
  (3, NCHAR(55422) + NCHAR(56784), N'諭'),
  (3, NCHAR(55422) + NCHAR(56785), N'變'),
  (3, NCHAR(55422) + NCHAR(56786), N'豕'),
  (3, NCHAR(55422) + NCHAR(56787), NCHAR(55391) + NCHAR(56488)),
  (3, NCHAR(55422) + NCHAR(56788), N'貫'),
  (3, NCHAR(55422) + NCHAR(56789), N'賁'),
  (3, NCHAR(55422) + NCHAR(56790), N'贛'),
  (3, NCHAR(55422) + NCHAR(56791), N'起'),
  (3, NCHAR(55422) + NCHAR(56792), NCHAR(55391) + NCHAR(57135)),
  (3, NCHAR(55422) + NCHAR(56793), NCHAR(55362) + NCHAR(56324)),
  (3, NCHAR(55422) + NCHAR(56794), N'跋'),
  (3, NCHAR(55422) + NCHAR(56795), N'趼'),
  (3, NCHAR(55422) + NCHAR(56796), N'跰'),
  (3, NCHAR(55422) + NCHAR(56797), NCHAR(55362) + NCHAR(56542)),
  (3, NCHAR(55422) + NCHAR(56798), N'軔'),
  (3, NCHAR(55422) + NCHAR(56799), N'輸'),
  (3, NCHAR(55422) + NCHAR(56800), NCHAR(55393) + NCHAR(56786)),
  (3, NCHAR(55422) + NCHAR(56801), NCHAR(55393) + NCHAR(56813)),
  (3, NCHAR(55422) + NCHAR(56802), N'邔'),
  (3, NCHAR(55422) + NCHAR(56803), N'郱'),
  (3, NCHAR(55422) + NCHAR(56804), N'鄑'),
  (3, NCHAR(55422) + NCHAR(56805), NCHAR(55393) + NCHAR(57134)),
  (3, NCHAR(55422) + NCHAR(56806), N'鄛'),
  (3, NCHAR(55422) + NCHAR(56807), N'鈸'),
  (3, NCHAR(55422) + NCHAR(56808), N'鋗'),
  (3, NCHAR(55422) + NCHAR(56809), N'鋘'),
  (3, NCHAR(55422) + NCHAR(56810), N'鉼'),
  (3, NCHAR(55422) + NCHAR(56811), N'鏹'),
  (3, NCHAR(55422) + NCHAR(56812), N'鐕'),
  (3, NCHAR(55422) + NCHAR(56813), NCHAR(55394) + NCHAR(57338)),
  (3, NCHAR(55422) + NCHAR(56814), N'開'),
  (3, NCHAR(55422) + NCHAR(56815), N'䦕'),
  (3, NCHAR(55422) + NCHAR(56816), N'閷'),
  (3, NCHAR(55422) + NCHAR(56817), NCHAR(55395) + NCHAR(56695)),
  (3, NCHAR(55422) + NCHAR(56818), N'䧦'),
  (3, NCHAR(55422) + NCHAR(56819), N'雃'),
  (3, NCHAR(55422) + NCHAR(56820), N'嶲'),
  (3, NCHAR(55422) + NCHAR(56821), N'霣'),
  (3, NCHAR(55422) + NCHAR(56822), NCHAR(55396) + NCHAR(56645)),
  (3, NCHAR(55422) + NCHAR(56823), NCHAR(55396) + NCHAR(56858)),
  (3, NCHAR(55422) + NCHAR(56824), N'䩮'),
  (3, NCHAR(55422) + NCHAR(56825), N'䩶'),
  (3, NCHAR(55422) + NCHAR(56826), N'韠'),
  (3, NCHAR(55422) + NCHAR(56827), NCHAR(55397) + NCHAR(56330)),
  (3, NCHAR(55422) + NCHAR(56828), N'䪲'),
  (3, NCHAR(55422) + NCHAR(56829), NCHAR(55397) + NCHAR(56470)),
  (3, NCHAR(55422) + NCHAR(56830), N'頋'),
  (3, NCHAR(55422) + NCHAR(56831), N'頋'),
  (3, NCHAR(55422) + NCHAR(56832), N'頩'),
  (3, NCHAR(55422) + NCHAR(56833), NCHAR(55397) + NCHAR(56758)),
  (3, NCHAR(55422) + NCHAR(56834), N'飢'),
  (3, NCHAR(55422) + NCHAR(56835), N'䬳'),
  (3, NCHAR(55422) + NCHAR(56836), N'餩'),
  (3, NCHAR(55422) + NCHAR(56837), N'馧'),
  (3, NCHAR(55422) + NCHAR(56838), N'駂'),
  (3, NCHAR(55422) + NCHAR(56839), N'駾'),
  (3, NCHAR(55422) + NCHAR(56840), N'䯎'),
  (3, NCHAR(55422) + NCHAR(56841), NCHAR(55398) + NCHAR(57136)),
  (3, NCHAR(55422) + NCHAR(56842), N'鬒'),
  (3, NCHAR(55422) + NCHAR(56843), N'鱀'),
  (3, NCHAR(55422) + NCHAR(56844), N'鳽'),
  (3, NCHAR(55422) + NCHAR(56845), N'䳎'),
  (3, NCHAR(55422) + NCHAR(56846), N'䳭'),
  (3, NCHAR(55422) + NCHAR(56847), N'鵧'),
  (3, NCHAR(55422) + NCHAR(56848), NCHAR(55400) + NCHAR(56526)),
  (3, NCHAR(55422) + NCHAR(56849), N'䳸'),
  (3, NCHAR(55422) + NCHAR(56850), NCHAR(55400) + NCHAR(56581)),
  (3, NCHAR(55422) + NCHAR(56851), NCHAR(55400) + NCHAR(56846)),
  (3, NCHAR(55422) + NCHAR(56852), NCHAR(55400) + NCHAR(56977)),
  (3, NCHAR(55422) + NCHAR(56853), N'麻'),
  (3, NCHAR(55422) + NCHAR(56854), N'䵖'),
  (3, NCHAR(55422) + NCHAR(56855), N'黹'),
  (3, NCHAR(55422) + NCHAR(56856), N'黾'),
  (3, NCHAR(55422) + NCHAR(56857), N'鼅'),
  (3, NCHAR(55422) + NCHAR(56858), N'鼏'),
  (3, NCHAR(55422) + NCHAR(56859), N'鼖'),
  (3, NCHAR(55422) + NCHAR(56860), N'鼻'),
  (3, NCHAR(55422) + NCHAR(56861), NCHAR(55401) + NCHAR(56832)),
  (4, N'乘', N'乗'),
  (4, N'亂', N'乱'),
  (4, N'亞', N'亜'),
  (4, N'佛', N'仏'),
  (4, N'來', N'来'),
  (4, N'倂', N'併'),
  (4, N'假', N'仮'),
  (4, N'傳', N'伝'),
  (4, N'僞', N'偽'),
  (4, N'價', N'価'),
  (4, N'儉', N'倹'),
  (4, N'兒', N'児'),
  (4, N'兩', N'両'),
  (4, N'冨', N'富'),
  (4, N'剩', N'剰'),
  (4, N'劍', N'剣'),
  (4, N'劑', N'剤'),
  (4, N'勞', N'労'),
  (4, N'勳', N'勲'),
  (4, N'勵', N'励'),
  (4, N'勸', N'勧'),
  (4, N'區', N'区'),
  (4, N'卷', N'巻'),
  (4, N'卽', N'即'),
  (4, N'參', N'参'),
  (4, N'單', N'単'),
  (4, N'嚴', N'厳'),
  (4, N'囑', N'嘱'),
  (4, N'圈', N'圏'),
  (4, N'國', N'国'),
  (4, N'圍', N'囲'),
  (4, N'圓', N'円'),
  (4, N'圖', N'図'),
  (4, N'團', N'団'),
  (4, N'埜', N'野'),
  (4, N'增', N'増'),
  (4, N'墮', N'堕'),
  (4, N'壓', N'圧'),
  (4, N'壘', N'塁'),
  (4, N'壞', N'壊'),
  (4, N'壤', N'壌'),
  (4, N'壯', N'壮'),
  (4, N'壹', N'壱'),
  (4, N'壽', N'寿'),
  (4, N'奧', N'奥'),
  (4, N'奬', N'奨'),
  (4, N'孃', N'嬢'),
  (4, N'學', N'学'),
  (4, N'寢', N'寝'),
  (4, N'實', N'実'),
  (4, N'寫', N'写'),
  (4, N'寬', N'寛'),
  (4, N'寶', N'宝'),
  (4, N'將', N'将'),
  (4, N'專', N'専'),
  (4, N'對', N'対'),
  (4, N'屆', N'届'),
  (4, N'屬', N'属'),
  (4, N'峯', N'峰'),
  (4, N'峽', N'峡'),
  (4, N'嵜', N'崎'),
  (4, N'嶋', N'島');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (4, N'嶌', N'島'),
  (4, N'嶽', N'岳'),
  (4, N'巢', N'巣'),
  (4, N'帶', N'帯'),
  (4, N'廢', N'廃'),
  (4, N'廣', N'広'),
  (4, N'廳', N'庁'),
  (4, N'彈', N'弾'),
  (4, N'彌', N'弥'),
  (4, N'彥', N'彦'),
  (4, N'徑', N'径'),
  (4, N'從', N'従'),
  (4, N'徵', N'徴'),
  (4, N'德', N'徳'),
  (4, N'恆', N'恒'),
  (4, N'惠', N'恵'),
  (4, N'惡', N'悪'),
  (4, N'惱', N'悩'),
  (4, N'愼', N'慎'),
  (4, N'慘', N'惨'),
  (4, N'應', N'応'),
  (4, N'懷', N'懐'),
  (4, N'戀', N'恋'),
  (4, N'戰', N'戦'),
  (4, N'戲', N'戯'),
  (4, N'戾', N'戻'),
  (4, N'拂', N'払'),
  (4, N'拔', N'抜'),
  (4, N'拜', N'拝'),
  (4, N'挾', N'挟'),
  (4, N'插', N'挿'),
  (4, N'揭', N'掲'),
  (4, N'搖', N'揺'),
  (4, N'搜', N'捜'),
  (4, N'擇', N'択'),
  (4, N'擊', N'撃'),
  (4, N'擔', N'担'),
  (4, N'據', N'拠'),
  (4, N'擧', N'挙'),
  (4, N'擴', N'拡'),
  (4, N'攝', N'摂'),
  (4, N'收', N'収'),
  (4, N'效', N'効'),
  (4, N'敍', N'叙'),
  (4, N'敕', N'勅'),
  (4, N'數', N'数'),
  (4, N'斷', N'断'),
  (4, N'晚', N'晩'),
  (4, N'晝', N'昼'),
  (4, N'曆', N'暦'),
  (4, N'曉', N'暁'),
  (4, N'曾', N'曽'),
  (4, N'會', N'会'),
  (4, N'栁', N'柳'),
  (4, N'條', N'条'),
  (4, N'棧', N'桟'),
  (4, N'榮', N'栄'),
  (4, N'槪', N'概'),
  (4, N'樂', N'楽'),
  (4, N'樓', N'楼'),
  (4, N'樞', N'枢'),
  (4, N'樣', N'様'),
  (4, N'橫', N'横'),
  (4, N'檢', N'検'),
  (4, N'櫻', N'桜'),
  (4, N'權', N'権'),
  (4, N'歐', N'欧'),
  (4, N'歡', N'歓'),
  (4, N'步', N'歩'),
  (4, N'歷', N'歴'),
  (4, N'歸', N'帰'),
  (4, N'殘', N'残'),
  (4, N'殼', N'殻'),
  (4, N'毆', N'殴'),
  (4, N'每', N'毎'),
  (4, N'氣', N'気'),
  (4, N'涉', N'渉'),
  (4, N'淚', N'涙'),
  (4, N'淨', N'浄'),
  (4, N'淺', N'浅'),
  (4, N'渴', N'渇'),
  (4, N'溪', N'渓'),
  (4, N'溫', N'温'),
  (4, N'滯', N'滞'),
  (4, N'滿', N'満'),
  (4, N'潛', N'潜'),
  (4, N'澁', N'渋'),
  (4, N'澤', N'沢'),
  (4, N'濕', N'湿'),
  (4, N'濟', N'済'),
  (4, N'濱', N'浜'),
  (4, N'濵', N'浜'),
  (4, N'瀧', N'滝'),
  (4, N'瀨', N'瀬'),
  (4, N'灣', N'湾'),
  (4, N'燈', N'灯'),
  (4, N'燒', N'焼'),
  (4, N'營', N'営'),
  (4, N'爐', N'炉'),
  (4, N'爭', N'争'),
  (4, N'爲', N'為'),
  (4, N'犧', N'犠'),
  (4, N'狀', N'状'),
  (4, N'狹', N'狭'),
  (4, N'獎', N'奨'),
  (4, N'獨', N'独'),
  (4, N'獵', N'猟'),
  (4, N'獸', N'獣'),
  (4, N'獻', N'献'),
  (4, N'甁', N'瓶'),
  (4, N'畫', N'画'),
  (4, N'當', N'当'),
  (4, N'疊', N'畳'),
  (4, N'瘦', N'痩'),
  (4, N'癡', N'痴'),
  (4, N'發', N'発'),
  (4, N'盃', N'杯'),
  (4, N'盜', N'盗'),
  (4, N'盡', N'尽'),
  (4, N'眞', N'真'),
  (4, N'硏', N'研'),
  (4, N'碎', N'砕'),
  (4, N'祕', N'秘'),
  (4, N'禪', N'禅'),
  (4, N'禮', N'礼'),
  (4, N'稱', N'称'),
  (4, N'稻', N'稲'),
  (4, N'穗', N'穂'),
  (4, N'穩', N'穏'),
  (4, N'竊', N'窃'),
  (4, N'竝', N'並'),
  (4, N'粹', N'粋'),
  (4, N'絲', N'糸'),
  (4, N'經', N'経'),
  (4, N'綠', N'緑'),
  (4, N'緖', N'緒'),
  (4, N'緣', N'縁'),
  (4, N'縣', N'県'),
  (4, N'縱', N'縦'),
  (4, N'總', N'総'),
  (4, N'繩', N'縄'),
  (4, N'繪', N'絵'),
  (4, N'繼', N'継'),
  (4, N'續', N'続'),
  (4, N'纖', N'繊'),
  (4, N'缺', N'欠'),
  (4, N'罐', N'缶'),
  (4, N'聲', N'声'),
  (4, N'聽', N'聴'),
  (4, N'肅', N'粛'),
  (4, N'腦', N'脳'),
  (4, N'膽', N'胆'),
  (4, N'臟', N'臓'),
  (4, N'臺', N'台'),
  (4, N'與', N'与'),
  (4, N'舊', N'旧'),
  (4, N'舘', N'館'),
  (4, N'艷', N'艶'),
  (4, N'莊', N'荘'),
  (4, N'莖', N'茎'),
  (4, N'萬', N'万'),
  (4, N'薗', N'園'),
  (4, N'薰', N'薫'),
  (4, N'藏', N'蔵'),
  (4, N'藝', N'芸'),
  (4, N'藥', N'薬'),
  (4, N'處', N'処'),
  (4, N'虛', N'虚'),
  (4, N'號', N'号'),
  (4, N'螢', N'蛍'),
  (4, N'蟲', N'虫'),
  (4, N'蠶', N'蚕'),
  (4, N'蠻', N'蛮'),
  (4, N'衞', N'衛'),
  (4, N'裝', N'装'),
  (4, N'襃', N'褒'),
  (4, N'覺', N'覚'),
  (4, N'覽', N'覧'),
  (4, N'觀', N'観'),
  (4, N'觸', N'触'),
  (4, N'謠', N'謡'),
  (4, N'證', N'証'),
  (4, N'譯', N'訳'),
  (4, N'譽', N'誉'),
  (4, N'讀', N'読'),
  (4, N'變', N'変'),
  (4, N'讓', N'譲'),
  (4, N'豐', N'豊'),
  (4, N'豫', N'予'),
  (4, N'貳', N'弐'),
  (4, N'賣', N'売'),
  (4, N'賴', N'頼'),
  (4, N'贊', N'賛'),
  (4, N'踐', N'践'),
  (4, N'輕', N'軽'),
  (4, N'轉', N'転'),
  (4, N'辭', N'辞'),
  (4, N'遞', N'逓'),
  (4, N'遲', N'遅'),
  (4, N'邉', N'辺');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (4, N'邊', N'辺'),
  (4, N'郞', N'郎'),
  (4, N'鄕', N'郷'),
  (4, N'醉', N'酔'),
  (4, N'醫', N'医'),
  (4, N'釀', N'醸'),
  (4, N'釋', N'釈'),
  (4, N'錄', N'録'),
  (4, N'錢', N'銭'),
  (4, N'鍊', N'錬'),
  (4, N'鎭', N'鎮'),
  (4, N'鐵', N'鉄'),
  (4, N'鑄', N'鋳'),
  (4, N'鑛', N'鉱'),
  (4, N'關', N'関'),
  (4, N'陷', N'陥'),
  (4, N'隨', N'随'),
  (4, N'險', N'険'),
  (4, N'隱', N'隠'),
  (4, N'雙', N'双'),
  (4, N'雜', N'雑'),
  (4, N'霸', N'覇'),
  (4, N'靈', N'霊'),
  (4, N'靜', N'静'),
  (4, N'顯', N'顕'),
  (4, N'飜', N'翻'),
  (4, N'餘', N'余'),
  (4, N'騷', N'騒'),
  (4, N'驅', N'駆'),
  (4, N'驗', N'験'),
  (4, N'驛', N'駅'),
  (4, N'髓', N'髄'),
  (4, N'體', N'体'),
  (4, N'髙', N'高'),
  (4, N'髮', N'髪'),
  (4, N'鬭', N'闘'),
  (4, N'鷄', N'鶏'),
  (4, N'鷗', N'鴎'),
  (4, N'鹽', N'塩'),
  (4, N'麥', N'麦'),
  (4, N'麵', N'麺'),
  (4, N'黃', N'黄'),
  (4, N'黑', N'黒'),
  (4, N'默', N'黙'),
  (4, N'點', N'点'),
  (4, N'黨', N'党'),
  (4, N'齊', N'斉'),
  (4, N'齋', N'斎'),
  (4, N'齒', N'歯'),
  (4, N'齡', N'齢'),
  (4, N'龍', N'竜'),
  (4, N'龜', N'亀'),
  (4, N'欄', N'欄'),
  (4, N'廊', N'廊'),
  (4, N'朗', N'朗'),
  (4, N'虜', N'虜'),
  (4, N'殺', N'殺'),
  (4, N'類', N'類'),
  (4, N'隆', N'隆'),
  (4, N'塚', N'塚'),
  (4, N'﨑', N'崎'),
  (4, N'神', N'神'),
  (4, N'祥', N'祥'),
  (4, N'福', N'福'),
  (4, N'諸', N'諸'),
  (4, N'都', N'都'),
  (4, N'侮', N'侮'),
  (4, N'僧', N'僧'),
  (4, N'免', N'免'),
  (4, N'勉', N'勉'),
  (4, N'勤', N'勤'),
  (4, N'卑', N'卑'),
  (4, N'喝', N'喝'),
  (4, N'嘆', N'嘆'),
  (4, N'器', N'器'),
  (4, N'塀', N'塀'),
  (4, N'墨', N'墨'),
  (4, N'層', N'層'),
  (4, N'悔', N'悔'),
  (4, N'慨', N'慨'),
  (4, N'憎', N'憎'),
  (4, N'懲', N'懲'),
  (4, N'敏', N'敏'),
  (4, N'既', N'既'),
  (4, N'暑', N'暑'),
  (4, N'梅', N'梅'),
  (4, N'海', N'海'),
  (4, N'漢', N'漢'),
  (4, N'煮', N'煮'),
  (4, N'碑', N'碑'),
  (4, N'社', N'社'),
  (4, N'祉', N'祉'),
  (4, N'祈', N'祈'),
  (4, N'祖', N'祖'),
  (4, N'祝', N'祝'),
  (4, N'禍', N'禍'),
  (4, N'穀', N'穀'),
  (4, N'突', N'突'),
  (4, N'節', N'節'),
  (4, N'練', N'練'),
  (4, N'繁', N'繁'),
  (4, N'署', N'署'),
  (4, N'者', N'者'),
  (4, N'臭', N'臭'),
  (4, N'著', N'著'),
  (4, N'褐', N'褐'),
  (4, N'視', N'視'),
  (4, N'謁', N'謁'),
  (4, N'謹', N'謹'),
  (4, N'賓', N'賓'),
  (4, N'贈', N'贈'),
  (4, N'逸', N'逸'),
  (4, N'難', N'難'),
  (4, N'響', N'響'),
  (4, N'頻', N'頻'),
  (4, NCHAR(55362) + NCHAR(57271), N'吉'),
  (5, NCHAR(12288), N' '),
  (5, N'乘', N'乗'),
  (5, N'亂', N'乱'),
  (5, N'亞', N'亜'),
  (5, N'佛', N'仏'),
  (5, N'來', N'来'),
  (5, N'倂', N'併'),
  (5, N'假', N'仮'),
  (5, N'傳', N'伝'),
  (5, N'僞', N'偽'),
  (5, N'價', N'価'),
  (5, N'儉', N'倹'),
  (5, N'兒', N'児'),
  (5, N'兩', N'両'),
  (5, N'冨', N'富'),
  (5, N'剩', N'剰'),
  (5, N'劍', N'剣'),
  (5, N'劑', N'剤'),
  (5, N'勞', N'労'),
  (5, N'勳', N'勲'),
  (5, N'勵', N'励'),
  (5, N'勸', N'勧'),
  (5, N'區', N'区'),
  (5, N'卷', N'巻'),
  (5, N'卽', N'即'),
  (5, N'參', N'参'),
  (5, N'單', N'単'),
  (5, N'嚴', N'厳'),
  (5, N'囑', N'嘱'),
  (5, N'圈', N'圏'),
  (5, N'國', N'国'),
  (5, N'圍', N'囲'),
  (5, N'圓', N'円'),
  (5, N'圖', N'図'),
  (5, N'團', N'団'),
  (5, N'埜', N'野'),
  (5, N'增', N'増'),
  (5, N'墮', N'堕'),
  (5, N'壓', N'圧'),
  (5, N'壘', N'塁'),
  (5, N'壞', N'壊'),
  (5, N'壤', N'壌'),
  (5, N'壯', N'壮'),
  (5, N'壹', N'壱'),
  (5, N'壽', N'寿'),
  (5, N'奧', N'奥'),
  (5, N'奬', N'奨'),
  (5, N'孃', N'嬢'),
  (5, N'學', N'学'),
  (5, N'寢', N'寝'),
  (5, N'實', N'実'),
  (5, N'寫', N'写'),
  (5, N'寬', N'寛'),
  (5, N'寶', N'宝'),
  (5, N'將', N'将'),
  (5, N'專', N'専'),
  (5, N'對', N'対'),
  (5, N'屆', N'届'),
  (5, N'屬', N'属'),
  (5, N'峯', N'峰'),
  (5, N'峽', N'峡'),
  (5, N'嵜', N'崎'),
  (5, N'嶋', N'島'),
  (5, N'嶌', N'島'),
  (5, N'嶽', N'岳'),
  (5, N'巢', N'巣'),
  (5, N'帶', N'帯'),
  (5, N'廢', N'廃'),
  (5, N'廣', N'広'),
  (5, N'廳', N'庁'),
  (5, N'彈', N'弾'),
  (5, N'彌', N'弥'),
  (5, N'彥', N'彦'),
  (5, N'徑', N'径'),
  (5, N'從', N'従'),
  (5, N'徵', N'徴'),
  (5, N'德', N'徳'),
  (5, N'恆', N'恒'),
  (5, N'惠', N'恵'),
  (5, N'惡', N'悪'),
  (5, N'惱', N'悩'),
  (5, N'愼', N'慎'),
  (5, N'慘', N'惨'),
  (5, N'應', N'応');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (5, N'懷', N'懐'),
  (5, N'戀', N'恋'),
  (5, N'戰', N'戦'),
  (5, N'戲', N'戯'),
  (5, N'戾', N'戻'),
  (5, N'拂', N'払'),
  (5, N'拔', N'抜'),
  (5, N'拜', N'拝'),
  (5, N'挾', N'挟'),
  (5, N'插', N'挿'),
  (5, N'揭', N'掲'),
  (5, N'搖', N'揺'),
  (5, N'搜', N'捜'),
  (5, N'擇', N'択'),
  (5, N'擊', N'撃'),
  (5, N'擔', N'担'),
  (5, N'據', N'拠'),
  (5, N'擧', N'挙'),
  (5, N'擴', N'拡'),
  (5, N'攝', N'摂'),
  (5, N'收', N'収'),
  (5, N'效', N'効'),
  (5, N'敍', N'叙'),
  (5, N'敕', N'勅'),
  (5, N'數', N'数'),
  (5, N'斷', N'断'),
  (5, N'晚', N'晩'),
  (5, N'晝', N'昼'),
  (5, N'曆', N'暦'),
  (5, N'曉', N'暁'),
  (5, N'曾', N'曽'),
  (5, N'會', N'会'),
  (5, N'栁', N'柳'),
  (5, N'條', N'条'),
  (5, N'棧', N'桟'),
  (5, N'榮', N'栄'),
  (5, N'槪', N'概'),
  (5, N'樂', N'楽'),
  (5, N'樓', N'楼'),
  (5, N'樞', N'枢'),
  (5, N'樣', N'様'),
  (5, N'橫', N'横'),
  (5, N'檢', N'検'),
  (5, N'櫻', N'桜'),
  (5, N'權', N'権'),
  (5, N'歐', N'欧'),
  (5, N'歡', N'歓'),
  (5, N'步', N'歩'),
  (5, N'歷', N'歴'),
  (5, N'歸', N'帰'),
  (5, N'殘', N'残'),
  (5, N'殼', N'殻'),
  (5, N'毆', N'殴'),
  (5, N'每', N'毎'),
  (5, N'氣', N'気'),
  (5, N'涉', N'渉'),
  (5, N'淚', N'涙'),
  (5, N'淨', N'浄'),
  (5, N'淺', N'浅'),
  (5, N'渴', N'渇'),
  (5, N'溪', N'渓'),
  (5, N'溫', N'温'),
  (5, N'滯', N'滞'),
  (5, N'滿', N'満'),
  (5, N'潛', N'潜'),
  (5, N'澁', N'渋'),
  (5, N'澤', N'沢'),
  (5, N'濕', N'湿'),
  (5, N'濟', N'済'),
  (5, N'濱', N'浜'),
  (5, N'濵', N'浜'),
  (5, N'瀧', N'滝'),
  (5, N'瀨', N'瀬'),
  (5, N'灣', N'湾'),
  (5, N'燈', N'灯'),
  (5, N'燒', N'焼'),
  (5, N'營', N'営'),
  (5, N'爐', N'炉'),
  (5, N'爭', N'争'),
  (5, N'爲', N'為'),
  (5, N'犧', N'犠'),
  (5, N'狀', N'状'),
  (5, N'狹', N'狭'),
  (5, N'獎', N'奨'),
  (5, N'獨', N'独'),
  (5, N'獵', N'猟'),
  (5, N'獸', N'獣'),
  (5, N'獻', N'献'),
  (5, N'甁', N'瓶'),
  (5, N'畫', N'画'),
  (5, N'當', N'当'),
  (5, N'疊', N'畳'),
  (5, N'瘦', N'痩'),
  (5, N'癡', N'痴'),
  (5, N'發', N'発'),
  (5, N'盃', N'杯'),
  (5, N'盜', N'盗'),
  (5, N'盡', N'尽'),
  (5, N'眞', N'真'),
  (5, N'硏', N'研'),
  (5, N'碎', N'砕'),
  (5, N'祕', N'秘'),
  (5, N'禪', N'禅'),
  (5, N'禮', N'礼'),
  (5, N'稱', N'称'),
  (5, N'稻', N'稲'),
  (5, N'穗', N'穂'),
  (5, N'穩', N'穏'),
  (5, N'竊', N'窃'),
  (5, N'竝', N'並'),
  (5, N'粹', N'粋'),
  (5, N'絲', N'糸'),
  (5, N'經', N'経'),
  (5, N'綠', N'緑'),
  (5, N'緖', N'緒'),
  (5, N'緣', N'縁'),
  (5, N'縣', N'県'),
  (5, N'縱', N'縦'),
  (5, N'總', N'総'),
  (5, N'繩', N'縄'),
  (5, N'繪', N'絵'),
  (5, N'繼', N'継'),
  (5, N'續', N'続'),
  (5, N'纖', N'繊'),
  (5, N'缺', N'欠'),
  (5, N'罐', N'缶'),
  (5, N'聲', N'声'),
  (5, N'聽', N'聴'),
  (5, N'肅', N'粛'),
  (5, N'腦', N'脳'),
  (5, N'膽', N'胆'),
  (5, N'臟', N'臓'),
  (5, N'臺', N'台'),
  (5, N'與', N'与'),
  (5, N'舊', N'旧'),
  (5, N'舘', N'館'),
  (5, N'艷', N'艶'),
  (5, N'莊', N'荘'),
  (5, N'莖', N'茎'),
  (5, N'萬', N'万'),
  (5, N'薗', N'園'),
  (5, N'薰', N'薫'),
  (5, N'藏', N'蔵'),
  (5, N'藝', N'芸'),
  (5, N'藥', N'薬'),
  (5, N'處', N'処'),
  (5, N'虛', N'虚'),
  (5, N'號', N'号'),
  (5, N'螢', N'蛍'),
  (5, N'蟲', N'虫'),
  (5, N'蠶', N'蚕'),
  (5, N'蠻', N'蛮'),
  (5, N'衞', N'衛'),
  (5, N'裝', N'装'),
  (5, N'襃', N'褒'),
  (5, N'覺', N'覚'),
  (5, N'覽', N'覧'),
  (5, N'觀', N'観'),
  (5, N'觸', N'触'),
  (5, N'謠', N'謡'),
  (5, N'證', N'証'),
  (5, N'譯', N'訳'),
  (5, N'譽', N'誉'),
  (5, N'讀', N'読'),
  (5, N'變', N'変'),
  (5, N'讓', N'譲'),
  (5, N'豐', N'豊'),
  (5, N'豫', N'予'),
  (5, N'貳', N'弐'),
  (5, N'賣', N'売'),
  (5, N'賴', N'頼'),
  (5, N'贊', N'賛'),
  (5, N'踐', N'践'),
  (5, N'輕', N'軽'),
  (5, N'轉', N'転'),
  (5, N'辭', N'辞'),
  (5, N'遞', N'逓'),
  (5, N'遲', N'遅'),
  (5, N'邉', N'辺'),
  (5, N'邊', N'辺'),
  (5, N'郞', N'郎'),
  (5, N'鄕', N'郷'),
  (5, N'醉', N'酔'),
  (5, N'醫', N'医'),
  (5, N'釀', N'醸'),
  (5, N'釋', N'釈'),
  (5, N'錄', N'録'),
  (5, N'錢', N'銭'),
  (5, N'鍊', N'錬'),
  (5, N'鎭', N'鎮'),
  (5, N'鐵', N'鉄'),
  (5, N'鑄', N'鋳'),
  (5, N'鑛', N'鉱'),
  (5, N'關', N'関'),
  (5, N'陷', N'陥'),
  (5, N'隨', N'随'),
  (5, N'險', N'険'),
  (5, N'隱', N'隠'),
  (5, N'雙', N'双'),
  (5, N'雜', N'雑');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (5, N'霸', N'覇'),
  (5, N'靈', N'霊'),
  (5, N'靜', N'静'),
  (5, N'顯', N'顕'),
  (5, N'飜', N'翻'),
  (5, N'餘', N'余'),
  (5, N'騷', N'騒'),
  (5, N'驅', N'駆'),
  (5, N'驗', N'験'),
  (5, N'驛', N'駅'),
  (5, N'髓', N'髄'),
  (5, N'體', N'体'),
  (5, N'髙', N'高'),
  (5, N'髮', N'髪'),
  (5, N'鬭', N'闘'),
  (5, N'鷄', N'鶏'),
  (5, N'鷗', N'鴎'),
  (5, N'鹽', N'塩'),
  (5, N'麥', N'麦'),
  (5, N'麵', N'麺'),
  (5, N'黃', N'黄'),
  (5, N'黑', N'黒'),
  (5, N'默', N'黙'),
  (5, N'點', N'点'),
  (5, N'黨', N'党'),
  (5, N'齊', N'斉'),
  (5, N'齋', N'斎'),
  (5, N'齒', N'歯'),
  (5, N'齡', N'齢'),
  (5, N'龍', N'竜'),
  (5, N'龜', N'亀'),
  (5, N'欄', N'欄'),
  (5, N'廊', N'廊'),
  (5, N'朗', N'朗'),
  (5, N'虜', N'虜'),
  (5, N'殺', N'殺'),
  (5, N'類', N'類'),
  (5, N'隆', N'隆'),
  (5, N'塚', N'塚'),
  (5, N'﨑', N'崎'),
  (5, N'神', N'神'),
  (5, N'祥', N'祥'),
  (5, N'福', N'福'),
  (5, N'諸', N'諸'),
  (5, N'都', N'都'),
  (5, N'侮', N'侮'),
  (5, N'僧', N'僧'),
  (5, N'免', N'免'),
  (5, N'勉', N'勉'),
  (5, N'勤', N'勤'),
  (5, N'卑', N'卑'),
  (5, N'喝', N'喝'),
  (5, N'嘆', N'嘆'),
  (5, N'器', N'器'),
  (5, N'塀', N'塀'),
  (5, N'墨', N'墨'),
  (5, N'層', N'層'),
  (5, N'悔', N'悔'),
  (5, N'慨', N'慨'),
  (5, N'憎', N'憎'),
  (5, N'懲', N'懲'),
  (5, N'敏', N'敏'),
  (5, N'既', N'既'),
  (5, N'暑', N'暑'),
  (5, N'梅', N'梅'),
  (5, N'海', N'海'),
  (5, N'漢', N'漢'),
  (5, N'煮', N'煮'),
  (5, N'碑', N'碑'),
  (5, N'社', N'社'),
  (5, N'祉', N'祉'),
  (5, N'祈', N'祈'),
  (5, N'祖', N'祖'),
  (5, N'祝', N'祝'),
  (5, N'禍', N'禍'),
  (5, N'穀', N'穀'),
  (5, N'突', N'突'),
  (5, N'節', N'節'),
  (5, N'練', N'練'),
  (5, N'繁', N'繁'),
  (5, N'署', N'署'),
  (5, N'者', N'者'),
  (5, N'臭', N'臭'),
  (5, N'著', N'著'),
  (5, N'褐', N'褐'),
  (5, N'視', N'視'),
  (5, N'謁', N'謁'),
  (5, N'謹', N'謹'),
  (5, N'賓', N'賓'),
  (5, N'贈', N'贈'),
  (5, N'逸', N'逸'),
  (5, N'難', N'難'),
  (5, N'響', N'響'),
  (5, N'頻', N'頻'),
  (5, N'！', N'!'),
  (5, N'＂', N'"'),
  (5, N'＃', N'#'),
  (5, N'＄', N'$'),
  (5, N'％', N'%'),
  (5, N'＆', N'&'),
  (5, N'＇', N''''),
  (5, N'（', N'('),
  (5, N'）', N')'),
  (5, N'＊', N'*'),
  (5, N'＋', N'+'),
  (5, N'，', N','),
  (5, N'－', N'-'),
  (5, N'．', N'.'),
  (5, N'／', N'/'),
  (5, N'０', N'0'),
  (5, N'１', N'1'),
  (5, N'２', N'2'),
  (5, N'３', N'3'),
  (5, N'４', N'4'),
  (5, N'５', N'5'),
  (5, N'６', N'6'),
  (5, N'７', N'7'),
  (5, N'８', N'8'),
  (5, N'９', N'9'),
  (5, N'：', N':'),
  (5, N'；', N';'),
  (5, N'＜', N'<'),
  (5, N'＝', N'='),
  (5, N'＞', N'>'),
  (5, N'？', N'?'),
  (5, N'＠', N'@'),
  (5, N'Ａ', N'A'),
  (5, N'Ｂ', N'B'),
  (5, N'Ｃ', N'C'),
  (5, N'Ｄ', N'D'),
  (5, N'Ｅ', N'E'),
  (5, N'Ｆ', N'F'),
  (5, N'Ｇ', N'G'),
  (5, N'Ｈ', N'H'),
  (5, N'Ｉ', N'I'),
  (5, N'Ｊ', N'J'),
  (5, N'Ｋ', N'K'),
  (5, N'Ｌ', N'L'),
  (5, N'Ｍ', N'M'),
  (5, N'Ｎ', N'N'),
  (5, N'Ｏ', N'O'),
  (5, N'Ｐ', N'P'),
  (5, N'Ｑ', N'Q'),
  (5, N'Ｒ', N'R'),
  (5, N'Ｓ', N'S'),
  (5, N'Ｔ', N'T'),
  (5, N'Ｕ', N'U'),
  (5, N'Ｖ', N'V'),
  (5, N'Ｗ', N'W'),
  (5, N'Ｘ', N'X'),
  (5, N'Ｙ', N'Y'),
  (5, N'Ｚ', N'Z'),
  (5, N'［', N'['),
  (5, N'＼', N'\'),
  (5, N'］', N']'),
  (5, N'＾', N'^'),
  (5, N'＿', N'_'),
  (5, N'｀', N'`'),
  (5, N'ａ', N'a'),
  (5, N'ｂ', N'b'),
  (5, N'ｃ', N'c'),
  (5, N'ｄ', N'd'),
  (5, N'ｅ', N'e'),
  (5, N'ｆ', N'f'),
  (5, N'ｇ', N'g'),
  (5, N'ｈ', N'h'),
  (5, N'ｉ', N'i'),
  (5, N'ｊ', N'j'),
  (5, N'ｋ', N'k'),
  (5, N'ｌ', N'l'),
  (5, N'ｍ', N'm'),
  (5, N'ｎ', N'n'),
  (5, N'ｏ', N'o'),
  (5, N'ｐ', N'p'),
  (5, N'ｑ', N'q'),
  (5, N'ｒ', N'r'),
  (5, N'ｓ', N's'),
  (5, N'ｔ', N't'),
  (5, N'ｕ', N'u'),
  (5, N'ｖ', N'v'),
  (5, N'ｗ', N'w'),
  (5, N'ｘ', N'x'),
  (5, N'ｙ', N'y'),
  (5, N'ｚ', N'z'),
  (5, N'｛', N'{'),
  (5, N'｜', N'|'),
  (5, N'｝', N'}'),
  (5, N'～', N'~'),
  (5, N'｡', N'。'),
  (5, N'｢', N'「'),
  (5, N'｣', N'」'),
  (5, N'､', N'、'),
  (5, N'･', N'・'),
  (5, N'ｦ', N'ヲ'),
  (5, N'ｧ', N'ァ'),
  (5, N'ｨ', N'ィ'),
  (5, N'ｩ', N'ゥ'),
  (5, N'ｪ', N'ェ'),
  (5, N'ｫ', N'ォ'),
  (5, N'ｬ', N'ャ');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (5, N'ｭ', N'ュ'),
  (5, N'ｮ', N'ョ'),
  (5, N'ｯ', N'ッ'),
  (5, N'ｰ', N'ー'),
  (5, N'ｱ', N'ア'),
  (5, N'ｲ', N'イ'),
  (5, N'ｳ', N'ウ'),
  (5, N'ｴ', N'エ'),
  (5, N'ｵ', N'オ'),
  (5, N'ｶ', N'カ'),
  (5, N'ｷ', N'キ'),
  (5, N'ｸ', N'ク'),
  (5, N'ｹ', N'ケ'),
  (5, N'ｺ', N'コ'),
  (5, N'ｻ', N'サ'),
  (5, N'ｼ', N'シ'),
  (5, N'ｽ', N'ス'),
  (5, N'ｾ', N'セ'),
  (5, N'ｿ', N'ソ'),
  (5, N'ﾀ', N'タ'),
  (5, N'ﾁ', N'チ'),
  (5, N'ﾂ', N'ツ'),
  (5, N'ﾃ', N'テ'),
  (5, N'ﾄ', N'ト'),
  (5, N'ﾅ', N'ナ'),
  (5, N'ﾆ', N'ニ'),
  (5, N'ﾇ', N'ヌ'),
  (5, N'ﾈ', N'ネ'),
  (5, N'ﾉ', N'ノ'),
  (5, N'ﾊ', N'ハ'),
  (5, N'ﾋ', N'ヒ'),
  (5, N'ﾌ', N'フ'),
  (5, N'ﾍ', N'ヘ'),
  (5, N'ﾎ', N'ホ'),
  (5, N'ﾏ', N'マ'),
  (5, N'ﾐ', N'ミ'),
  (5, N'ﾑ', N'ム'),
  (5, N'ﾒ', N'メ'),
  (5, N'ﾓ', N'モ'),
  (5, N'ﾔ', N'ヤ'),
  (5, N'ﾕ', N'ユ'),
  (5, N'ﾖ', N'ヨ'),
  (5, N'ﾗ', N'ラ'),
  (5, N'ﾘ', N'リ'),
  (5, N'ﾙ', N'ル'),
  (5, N'ﾚ', N'レ'),
  (5, N'ﾛ', N'ロ'),
  (5, N'ﾜ', N'ワ'),
  (5, N'ﾝ', N'ン'),
  (5, N'ﾞ', N'゛'),
  (5, N'ﾟ', N'゜'),
  (5, N'￠', N'¢'),
  (5, N'￡', N'£'),
  (5, N'￢', N'¬'),
  (5, N'￣', N'¯'),
  (5, N'￤', N'¦'),
  (5, N'￥', N'¥'),
  (5, N'￦', N'₩'),
  (5, N'￨', N'│'),
  (5, N'￩', N'←'),
  (5, N'￪', N'↑'),
  (5, N'￫', N'→'),
  (5, N'￬', N'↓'),
  (5, N'￭', N'■'),
  (5, N'￮', N'○'),
  (5, NCHAR(55362) + NCHAR(57271), N'吉'),
  (6, NCHAR(160), N' '),
  (6, N'²', N'2'),
  (6, N'³', N'3'),
  (6, N'¹', N'1'),
  (6, NCHAR(8192), N' '),
  (6, NCHAR(8193), N' '),
  (6, NCHAR(8194), N' '),
  (6, NCHAR(8195), N' '),
  (6, NCHAR(8196), N' '),
  (6, NCHAR(8197), N' '),
  (6, NCHAR(8198), N' '),
  (6, NCHAR(8200), N' '),
  (6, NCHAR(8201), N' '),
  (6, NCHAR(8202), N' '),
  (6, N'․', N'.'),
  (6, N'‥', N'..'),
  (6, N'…', N'...'),
  (6, NCHAR(8239), N' '),
  (6, N'‼', N'!!'),
  (6, N'⁇', N'??'),
  (6, N'⁈', N'?!'),
  (6, N'⁉', N'!?'),
  (6, NCHAR(8287), N' '),
  (6, N'⁰', N'0'),
  (6, N'⁴', N'4'),
  (6, N'⁵', N'5'),
  (6, N'⁶', N'6'),
  (6, N'⁷', N'7'),
  (6, N'⁸', N'8'),
  (6, N'⁹', N'9'),
  (6, N'₀', N'0'),
  (6, N'₁', N'1'),
  (6, N'₂', N'2'),
  (6, N'₃', N'3'),
  (6, N'₄', N'4'),
  (6, N'₅', N'5'),
  (6, N'₆', N'6'),
  (6, N'₇', N'7'),
  (6, N'₈', N'8'),
  (6, N'₉', N'9'),
  (6, N'℀', N'a/c'),
  (6, N'℁', N'a/s'),
  (6, N'℃', N'°C'),
  (6, N'℅', N'c/o'),
  (6, N'℆', N'c/u'),
  (6, N'ℇ', N'Ɛ'),
  (6, N'℉', N'°F'),
  (6, N'№', N'No'),
  (6, N'℡', N'TEL'),
  (6, N'Ω', N'Ω'),
  (6, N'K', N'K'),
  (6, N'Å', N'Å'),
  (6, N'ℵ', N'א'),
  (6, N'ℶ', N'ב'),
  (6, N'ℷ', N'ג'),
  (6, N'ℸ', N'ד'),
  (6, N'℻', N'FAX'),
  (6, N'Ⅰ', N'I'),
  (6, N'Ⅱ', N'II'),
  (6, N'Ⅲ', N'III'),
  (6, N'Ⅳ', N'IV'),
  (6, N'Ⅴ', N'V'),
  (6, N'Ⅵ', N'VI'),
  (6, N'Ⅶ', N'VII'),
  (6, N'Ⅷ', N'VIII'),
  (6, N'Ⅸ', N'IX'),
  (6, N'Ⅹ', N'X'),
  (6, N'Ⅺ', N'XI'),
  (6, N'Ⅻ', N'XII'),
  (6, N'Ⅼ', N'L'),
  (6, N'Ⅽ', N'C'),
  (6, N'Ⅾ', N'D'),
  (6, N'Ⅿ', N'M'),
  (6, N'ⅰ', N'i'),
  (6, N'ⅱ', N'ii'),
  (6, N'ⅲ', N'iii'),
  (6, N'ⅳ', N'iv'),
  (6, N'ⅴ', N'v'),
  (6, N'ⅵ', N'vi'),
  (6, N'ⅶ', N'vii'),
  (6, N'ⅷ', N'viii'),
  (6, N'ⅸ', N'ix'),
  (6, N'ⅹ', N'x'),
  (6, N'ⅺ', N'xi'),
  (6, N'ⅻ', N'xii'),
  (6, N'ⅼ', N'l'),
  (6, N'ⅽ', N'c'),
  (6, N'ⅾ', N'd'),
  (6, N'ⅿ', N'm'),
  (6, N'①', N'1'),
  (6, N'②', N'2'),
  (6, N'③', N'3'),
  (6, N'④', N'4'),
  (6, N'⑤', N'5'),
  (6, N'⑥', N'6'),
  (6, N'⑦', N'7'),
  (6, N'⑧', N'8'),
  (6, N'⑨', N'9'),
  (6, N'⑩', N'10'),
  (6, N'⑪', N'11'),
  (6, N'⑫', N'12'),
  (6, N'⑬', N'13'),
  (6, N'⑭', N'14'),
  (6, N'⑮', N'15'),
  (6, N'⑯', N'16'),
  (6, N'⑰', N'17'),
  (6, N'⑱', N'18'),
  (6, N'⑲', N'19'),
  (6, N'⑳', N'20'),
  (6, N'⑴', N'(1)'),
  (6, N'⑵', N'(2)'),
  (6, N'⑶', N'(3)'),
  (6, N'⑷', N'(4)'),
  (6, N'⑸', N'(5)'),
  (6, N'⑹', N'(6)'),
  (6, N'⑺', N'(7)'),
  (6, N'⑻', N'(8)'),
  (6, N'⑼', N'(9)'),
  (6, N'⑽', N'(10)'),
  (6, N'⑾', N'(11)'),
  (6, N'⑿', N'(12)'),
  (6, N'⒀', N'(13)'),
  (6, N'⒁', N'(14)'),
  (6, N'⒂', N'(15)'),
  (6, N'⒃', N'(16)'),
  (6, N'⒄', N'(17)'),
  (6, N'⒅', N'(18)'),
  (6, N'⒆', N'(19)'),
  (6, N'⒇', N'(20)'),
  (6, N'⒈', N'1.'),
  (6, N'⒉', N'2.'),
  (6, N'⒊', N'3.'),
  (6, N'⒋', N'4.'),
  (6, N'⒌', N'5.');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'⒍', N'6.'),
  (6, N'⒎', N'7.'),
  (6, N'⒏', N'8.'),
  (6, N'⒐', N'9.'),
  (6, N'⒑', N'10.'),
  (6, N'⒒', N'11.'),
  (6, N'⒓', N'12.'),
  (6, N'⒔', N'13.'),
  (6, N'⒕', N'14.'),
  (6, N'⒖', N'15.'),
  (6, N'⒗', N'16.'),
  (6, N'⒘', N'17.'),
  (6, N'⒙', N'18.'),
  (6, N'⒚', N'19.'),
  (6, N'⒛', N'20.'),
  (6, N'⒜', N'(a)'),
  (6, N'⒝', N'(b)'),
  (6, N'⒞', N'(c)'),
  (6, N'⒟', N'(d)'),
  (6, N'⒠', N'(e)'),
  (6, N'⒡', N'(f)'),
  (6, N'⒢', N'(g)'),
  (6, N'⒣', N'(h)'),
  (6, N'⒤', N'(i)'),
  (6, N'⒥', N'(j)'),
  (6, N'⒦', N'(k)'),
  (6, N'⒧', N'(l)'),
  (6, N'⒨', N'(m)'),
  (6, N'⒩', N'(n)'),
  (6, N'⒪', N'(o)'),
  (6, N'⒫', N'(p)'),
  (6, N'⒬', N'(q)'),
  (6, N'⒭', N'(r)'),
  (6, N'⒮', N'(s)'),
  (6, N'⒯', N'(t)'),
  (6, N'⒰', N'(u)'),
  (6, N'⒱', N'(v)'),
  (6, N'⒲', N'(w)'),
  (6, N'⒳', N'(x)'),
  (6, N'⒴', N'(y)'),
  (6, N'⒵', N'(z)'),
  (6, N'Ⓐ', N'A'),
  (6, N'Ⓑ', N'B'),
  (6, N'Ⓒ', N'C'),
  (6, N'Ⓓ', N'D'),
  (6, N'Ⓔ', N'E'),
  (6, N'Ⓕ', N'F'),
  (6, N'Ⓖ', N'G'),
  (6, N'Ⓗ', N'H'),
  (6, N'Ⓘ', N'I'),
  (6, N'Ⓙ', N'J'),
  (6, N'Ⓚ', N'K'),
  (6, N'Ⓛ', N'L'),
  (6, N'Ⓜ', N'M'),
  (6, N'Ⓝ', N'N'),
  (6, N'Ⓞ', N'O'),
  (6, N'Ⓟ', N'P'),
  (6, N'Ⓠ', N'Q'),
  (6, N'Ⓡ', N'R'),
  (6, N'Ⓢ', N'S'),
  (6, N'Ⓣ', N'T'),
  (6, N'Ⓤ', N'U'),
  (6, N'Ⓥ', N'V'),
  (6, N'Ⓦ', N'W'),
  (6, N'Ⓧ', N'X'),
  (6, N'Ⓨ', N'Y'),
  (6, N'Ⓩ', N'Z'),
  (6, N'ⓐ', N'a'),
  (6, N'ⓑ', N'b'),
  (6, N'ⓒ', N'c'),
  (6, N'ⓓ', N'd'),
  (6, N'ⓔ', N'e'),
  (6, N'ⓕ', N'f'),
  (6, N'ⓖ', N'g'),
  (6, N'ⓗ', N'h'),
  (6, N'ⓘ', N'i'),
  (6, N'ⓙ', N'j'),
  (6, N'ⓚ', N'k'),
  (6, N'ⓛ', N'l'),
  (6, N'ⓜ', N'm'),
  (6, N'ⓝ', N'n'),
  (6, N'ⓞ', N'o'),
  (6, N'ⓟ', N'p'),
  (6, N'ⓠ', N'q'),
  (6, N'ⓡ', N'r'),
  (6, N'ⓢ', N's'),
  (6, N'ⓣ', N't'),
  (6, N'ⓤ', N'u'),
  (6, N'ⓥ', N'v'),
  (6, N'ⓦ', N'w'),
  (6, N'ⓧ', N'x'),
  (6, N'ⓨ', N'y'),
  (6, N'ⓩ', N'z'),
  (6, N'⓪', N'0'),
  (6, N'⺟', N'母'),
  (6, N'⻳', N'龟'),
  (6, N'⼀', N'一'),
  (6, N'⼁', N'丨'),
  (6, N'⼂', N'丶'),
  (6, N'⼃', N'丿'),
  (6, N'⼄', N'乙'),
  (6, N'⼅', N'亅'),
  (6, N'⼆', N'二'),
  (6, N'⼇', N'亠'),
  (6, N'⼈', N'人'),
  (6, N'⼉', N'儿'),
  (6, N'⼊', N'入'),
  (6, N'⼋', N'八'),
  (6, N'⼌', N'冂'),
  (6, N'⼍', N'冖'),
  (6, N'⼎', N'冫'),
  (6, N'⼏', N'几'),
  (6, N'⼐', N'凵'),
  (6, N'⼑', N'刀'),
  (6, N'⼒', N'力'),
  (6, N'⼓', N'勹'),
  (6, N'⼔', N'匕'),
  (6, N'⼕', N'匚'),
  (6, N'⼖', N'匸'),
  (6, N'⼗', N'十'),
  (6, N'⼘', N'卜'),
  (6, N'⼙', N'卩'),
  (6, N'⼚', N'厂'),
  (6, N'⼛', N'厶'),
  (6, N'⼜', N'又'),
  (6, N'⼝', N'口'),
  (6, N'⼞', N'囗'),
  (6, N'⼟', N'土'),
  (6, N'⼠', N'士'),
  (6, N'⼡', N'夂'),
  (6, N'⼢', N'夊'),
  (6, N'⼣', N'夕'),
  (6, N'⼤', N'大'),
  (6, N'⼥', N'女'),
  (6, N'⼦', N'子'),
  (6, N'⼧', N'宀'),
  (6, N'⼨', N'寸'),
  (6, N'⼩', N'小'),
  (6, N'⼪', N'尢'),
  (6, N'⼫', N'尸'),
  (6, N'⼬', N'屮'),
  (6, N'⼭', N'山'),
  (6, N'⼮', N'巛'),
  (6, N'⼯', N'工'),
  (6, N'⼰', N'己'),
  (6, N'⼱', N'巾'),
  (6, N'⼲', N'干'),
  (6, N'⼳', N'幺'),
  (6, N'⼴', N'广'),
  (6, N'⼵', N'廴'),
  (6, N'⼶', N'廾'),
  (6, N'⼷', N'弋'),
  (6, N'⼸', N'弓'),
  (6, N'⼹', N'彐'),
  (6, N'⼺', N'彡'),
  (6, N'⼻', N'彳'),
  (6, N'⼼', N'心'),
  (6, N'⼽', N'戈'),
  (6, N'⼾', N'戶'),
  (6, N'⼿', N'手'),
  (6, N'⽀', N'支'),
  (6, N'⽁', N'攴'),
  (6, N'⽂', N'文'),
  (6, N'⽃', N'斗'),
  (6, N'⽄', N'斤'),
  (6, N'⽅', N'方'),
  (6, N'⽆', N'无'),
  (6, N'⽇', N'日'),
  (6, N'⽈', N'曰'),
  (6, N'⽉', N'月'),
  (6, N'⽊', N'木'),
  (6, N'⽋', N'欠'),
  (6, N'⽌', N'止'),
  (6, N'⽍', N'歹'),
  (6, N'⽎', N'殳'),
  (6, N'⽏', N'毋'),
  (6, N'⽐', N'比'),
  (6, N'⽑', N'毛'),
  (6, N'⽒', N'氏'),
  (6, N'⽓', N'气'),
  (6, N'⽔', N'水'),
  (6, N'⽕', N'火'),
  (6, N'⽖', N'爪'),
  (6, N'⽗', N'父'),
  (6, N'⽘', N'爻'),
  (6, N'⽙', N'爿'),
  (6, N'⽚', N'片'),
  (6, N'⽛', N'牙'),
  (6, N'⽜', N'牛'),
  (6, N'⽝', N'犬'),
  (6, N'⽞', N'玄'),
  (6, N'⽟', N'玉'),
  (6, N'⽠', N'瓜'),
  (6, N'⽡', N'瓦'),
  (6, N'⽢', N'甘'),
  (6, N'⽣', N'生'),
  (6, N'⽤', N'用'),
  (6, N'⽥', N'田'),
  (6, N'⽦', N'疋'),
  (6, N'⽧', N'疒');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'⽨', N'癶'),
  (6, N'⽩', N'白'),
  (6, N'⽪', N'皮'),
  (6, N'⽫', N'皿'),
  (6, N'⽬', N'目'),
  (6, N'⽭', N'矛'),
  (6, N'⽮', N'矢'),
  (6, N'⽯', N'石'),
  (6, N'⽰', N'示'),
  (6, N'⽱', N'禸'),
  (6, N'⽲', N'禾'),
  (6, N'⽳', N'穴'),
  (6, N'⽴', N'立'),
  (6, N'⽵', N'竹'),
  (6, N'⽶', N'米'),
  (6, N'⽷', N'糸'),
  (6, N'⽸', N'缶'),
  (6, N'⽹', N'网'),
  (6, N'⽺', N'羊'),
  (6, N'⽻', N'羽'),
  (6, N'⽼', N'老'),
  (6, N'⽽', N'而'),
  (6, N'⽾', N'耒'),
  (6, N'⽿', N'耳'),
  (6, N'⾀', N'聿'),
  (6, N'⾁', N'肉'),
  (6, N'⾂', N'臣'),
  (6, N'⾃', N'自'),
  (6, N'⾄', N'至'),
  (6, N'⾅', N'臼'),
  (6, N'⾆', N'舌'),
  (6, N'⾇', N'舛'),
  (6, N'⾈', N'舟'),
  (6, N'⾉', N'艮'),
  (6, N'⾊', N'色'),
  (6, N'⾋', N'艸'),
  (6, N'⾌', N'虍'),
  (6, N'⾍', N'虫'),
  (6, N'⾎', N'血'),
  (6, N'⾏', N'行'),
  (6, N'⾐', N'衣'),
  (6, N'⾑', N'襾'),
  (6, N'⾒', N'見'),
  (6, N'⾓', N'角'),
  (6, N'⾔', N'言'),
  (6, N'⾕', N'谷'),
  (6, N'⾖', N'豆'),
  (6, N'⾗', N'豕'),
  (6, N'⾘', N'豸'),
  (6, N'⾙', N'貝'),
  (6, N'⾚', N'赤'),
  (6, N'⾛', N'走'),
  (6, N'⾜', N'足'),
  (6, N'⾝', N'身'),
  (6, N'⾞', N'車'),
  (6, N'⾟', N'辛'),
  (6, N'⾠', N'辰'),
  (6, N'⾡', N'辵'),
  (6, N'⾢', N'邑'),
  (6, N'⾣', N'酉'),
  (6, N'⾤', N'釆'),
  (6, N'⾥', N'里'),
  (6, N'⾦', N'金'),
  (6, N'⾧', N'長'),
  (6, N'⾨', N'門'),
  (6, N'⾩', N'阜'),
  (6, N'⾪', N'隶'),
  (6, N'⾫', N'隹'),
  (6, N'⾬', N'雨'),
  (6, N'⾭', N'靑'),
  (6, N'⾮', N'非'),
  (6, N'⾯', N'面'),
  (6, N'⾰', N'革'),
  (6, N'⾱', N'韋'),
  (6, N'⾲', N'韭'),
  (6, N'⾳', N'音'),
  (6, N'⾴', N'頁'),
  (6, N'⾵', N'風'),
  (6, N'⾶', N'飛'),
  (6, N'⾷', N'食'),
  (6, N'⾸', N'首'),
  (6, N'⾹', N'香'),
  (6, N'⾺', N'馬'),
  (6, N'⾻', N'骨'),
  (6, N'⾼', N'高'),
  (6, N'⾽', N'髟'),
  (6, N'⾾', N'鬥'),
  (6, N'⾿', N'鬯'),
  (6, N'⿀', N'鬲'),
  (6, N'⿁', N'鬼'),
  (6, N'⿂', N'魚'),
  (6, N'⿃', N'鳥'),
  (6, N'⿄', N'鹵'),
  (6, N'⿅', N'鹿'),
  (6, N'⿆', N'麦'),
  (6, N'⿇', N'麻'),
  (6, N'⿈', N'黄'),
  (6, N'⿉', N'黍'),
  (6, N'⿊', N'黒'),
  (6, N'⿋', N'黹'),
  (6, N'⿌', N'黽'),
  (6, N'⿍', N'鼎'),
  (6, N'⿎', N'鼓'),
  (6, N'⿏', N'鼠'),
  (6, N'⿐', N'鼻'),
  (6, N'⿑', N'斉'),
  (6, N'⿒', N'歯'),
  (6, N'⿓', N'竜'),
  (6, N'⿔', N'亀'),
  (6, N'⿕', N'龠'),
  (6, N'〶', N'〒'),
  (6, N'〸', N'十'),
  (6, N'〹', N'卄'),
  (6, N'〺', N'卅'),
  (6, N'㈠', N'(一)'),
  (6, N'㈡', N'(二)'),
  (6, N'㈢', N'(三)'),
  (6, N'㈣', N'(四)'),
  (6, N'㈤', N'(五)'),
  (6, N'㈥', N'(六)'),
  (6, N'㈦', N'(七)'),
  (6, N'㈧', N'(八)'),
  (6, N'㈨', N'(九)'),
  (6, N'㈩', N'(十)'),
  (6, N'㈪', N'(月)'),
  (6, N'㈫', N'(火)'),
  (6, N'㈬', N'(水)'),
  (6, N'㈭', N'(木)'),
  (6, N'㈮', N'(金)'),
  (6, N'㈯', N'(土)'),
  (6, N'㈰', N'(日)'),
  (6, N'㈱', N'(株)'),
  (6, N'㈲', N'(有)'),
  (6, N'㈳', N'(社)'),
  (6, N'㈴', N'(名)'),
  (6, N'㈵', N'(特)'),
  (6, N'㈶', N'(財)'),
  (6, N'㈷', N'(祝)'),
  (6, N'㈸', N'(労)'),
  (6, N'㈹', N'(代)'),
  (6, N'㈺', N'(呼)'),
  (6, N'㈻', N'(学)'),
  (6, N'㈼', N'(監)'),
  (6, N'㈽', N'(企)'),
  (6, N'㈾', N'(資)'),
  (6, N'㈿', N'(協)'),
  (6, N'㉀', N'(祭)'),
  (6, N'㉁', N'(休)'),
  (6, N'㉂', N'(自)'),
  (6, N'㉃', N'(至)'),
  (6, N'㉄', N'問'),
  (6, N'㉅', N'幼'),
  (6, N'㉆', N'文'),
  (6, N'㉇', N'箏'),
  (6, N'㉐', N'PTE'),
  (6, N'㉑', N'21'),
  (6, N'㉒', N'22'),
  (6, N'㉓', N'23'),
  (6, N'㉔', N'24'),
  (6, N'㉕', N'25'),
  (6, N'㉖', N'26'),
  (6, N'㉗', N'27'),
  (6, N'㉘', N'28'),
  (6, N'㉙', N'29'),
  (6, N'㉚', N'30'),
  (6, N'㉛', N'31'),
  (6, N'㉜', N'32'),
  (6, N'㉝', N'33'),
  (6, N'㉞', N'34'),
  (6, N'㉟', N'35'),
  (6, N'㊀', N'一'),
  (6, N'㊁', N'二'),
  (6, N'㊂', N'三'),
  (6, N'㊃', N'四'),
  (6, N'㊄', N'五'),
  (6, N'㊅', N'六'),
  (6, N'㊆', N'七'),
  (6, N'㊇', N'八'),
  (6, N'㊈', N'九'),
  (6, N'㊉', N'十'),
  (6, N'㊊', N'月'),
  (6, N'㊋', N'火'),
  (6, N'㊌', N'水'),
  (6, N'㊍', N'木'),
  (6, N'㊎', N'金'),
  (6, N'㊏', N'土'),
  (6, N'㊐', N'日'),
  (6, N'㊑', N'株'),
  (6, N'㊒', N'有'),
  (6, N'㊓', N'社'),
  (6, N'㊔', N'名'),
  (6, N'㊕', N'特'),
  (6, N'㊖', N'財'),
  (6, N'㊗', N'祝'),
  (6, N'㊘', N'労'),
  (6, N'㊙', N'秘'),
  (6, N'㊚', N'男'),
  (6, N'㊛', N'女'),
  (6, N'㊜', N'適'),
  (6, N'㊝', N'優');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'㊞', N'印'),
  (6, N'㊟', N'注'),
  (6, N'㊠', N'項'),
  (6, N'㊡', N'休'),
  (6, N'㊢', N'写'),
  (6, N'㊣', N'正'),
  (6, N'㊤', N'上'),
  (6, N'㊥', N'中'),
  (6, N'㊦', N'下'),
  (6, N'㊧', N'左'),
  (6, N'㊨', N'右'),
  (6, N'㊩', N'医'),
  (6, N'㊪', N'宗'),
  (6, N'㊫', N'学'),
  (6, N'㊬', N'監'),
  (6, N'㊭', N'企'),
  (6, N'㊮', N'資'),
  (6, N'㊯', N'協'),
  (6, N'㊰', N'夜'),
  (6, N'㊱', N'36'),
  (6, N'㊲', N'37'),
  (6, N'㊳', N'38'),
  (6, N'㊴', N'39'),
  (6, N'㊵', N'40'),
  (6, N'㊶', N'41'),
  (6, N'㊷', N'42'),
  (6, N'㊸', N'43'),
  (6, N'㊹', N'44'),
  (6, N'㊺', N'45'),
  (6, N'㊻', N'46'),
  (6, N'㊼', N'47'),
  (6, N'㊽', N'48'),
  (6, N'㊾', N'49'),
  (6, N'㊿', N'50'),
  (6, N'㋀', N'1月'),
  (6, N'㋁', N'2月'),
  (6, N'㋂', N'3月'),
  (6, N'㋃', N'4月'),
  (6, N'㋄', N'5月'),
  (6, N'㋅', N'6月'),
  (6, N'㋆', N'7月'),
  (6, N'㋇', N'8月'),
  (6, N'㋈', N'9月'),
  (6, N'㋉', N'10月'),
  (6, N'㋊', N'11月'),
  (6, N'㋋', N'12月'),
  (6, N'㋌', N'Hg'),
  (6, N'㋍', N'erg'),
  (6, N'㋎', N'eV'),
  (6, N'㋏', N'LTD'),
  (6, N'㋐', N'ア'),
  (6, N'㋑', N'イ'),
  (6, N'㋒', N'ウ'),
  (6, N'㋓', N'エ'),
  (6, N'㋔', N'オ'),
  (6, N'㋕', N'カ'),
  (6, N'㋖', N'キ'),
  (6, N'㋗', N'ク'),
  (6, N'㋘', N'ケ'),
  (6, N'㋙', N'コ'),
  (6, N'㋚', N'サ'),
  (6, N'㋛', N'シ'),
  (6, N'㋜', N'ス'),
  (6, N'㋝', N'セ'),
  (6, N'㋞', N'ソ'),
  (6, N'㋟', N'タ'),
  (6, N'㋠', N'チ'),
  (6, N'㋡', N'ツ'),
  (6, N'㋢', N'テ'),
  (6, N'㋣', N'ト'),
  (6, N'㋤', N'ナ'),
  (6, N'㋥', N'ニ'),
  (6, N'㋦', N'ヌ'),
  (6, N'㋧', N'ネ'),
  (6, N'㋨', N'ノ'),
  (6, N'㋩', N'ハ'),
  (6, N'㋪', N'ヒ'),
  (6, N'㋫', N'フ'),
  (6, N'㋬', N'ヘ'),
  (6, N'㋭', N'ホ'),
  (6, N'㋮', N'マ'),
  (6, N'㋯', N'ミ'),
  (6, N'㋰', N'ム'),
  (6, N'㋱', N'メ'),
  (6, N'㋲', N'モ'),
  (6, N'㋳', N'ヤ'),
  (6, N'㋴', N'ユ'),
  (6, N'㋵', N'ヨ'),
  (6, N'㋶', N'ラ'),
  (6, N'㋷', N'リ'),
  (6, N'㋸', N'ル'),
  (6, N'㋹', N'レ'),
  (6, N'㋺', N'ロ'),
  (6, N'㋻', N'ワ'),
  (6, N'㋼', N'ヰ'),
  (6, N'㋽', N'ヱ'),
  (6, N'㋾', N'ヲ'),
  (6, N'㋿', N'令和'),
  (6, N'㌀', N'アパート'),
  (6, N'㌁', N'アルファ'),
  (6, N'㌂', N'アンペア'),
  (6, N'㌃', N'アール'),
  (6, N'㌄', N'イニング'),
  (6, N'㌅', N'インチ'),
  (6, N'㌆', N'ウォン'),
  (6, N'㌇', N'エスクード'),
  (6, N'㌈', N'エーカー'),
  (6, N'㌉', N'オンス'),
  (6, N'㌊', N'オーム'),
  (6, N'㌋', N'カイリ'),
  (6, N'㌌', N'カラット'),
  (6, N'㌍', N'カロリー'),
  (6, N'㌎', N'ガロン'),
  (6, N'㌏', N'ガンマ'),
  (6, N'㌐', N'ギガ'),
  (6, N'㌑', N'ギニー'),
  (6, N'㌒', N'キュリー'),
  (6, N'㌓', N'ギルダー'),
  (6, N'㌔', N'キロ'),
  (6, N'㌕', N'キログラム'),
  (6, N'㌖', N'キロメートル'),
  (6, N'㌗', N'キロワット'),
  (6, N'㌘', N'グラム'),
  (6, N'㌙', N'グラムトン'),
  (6, N'㌚', N'クルゼイロ'),
  (6, N'㌛', N'クローネ'),
  (6, N'㌜', N'ケース'),
  (6, N'㌝', N'コルナ'),
  (6, N'㌞', N'コーポ'),
  (6, N'㌟', N'サイクル'),
  (6, N'㌠', N'サンチーム'),
  (6, N'㌡', N'シリング'),
  (6, N'㌢', N'センチ'),
  (6, N'㌣', N'セント'),
  (6, N'㌤', N'ダース'),
  (6, N'㌥', N'デシ'),
  (6, N'㌦', N'ドル'),
  (6, N'㌧', N'トン'),
  (6, N'㌨', N'ナノ'),
  (6, N'㌩', N'ノット'),
  (6, N'㌪', N'ハイツ'),
  (6, N'㌫', N'パーセント'),
  (6, N'㌬', N'パーツ'),
  (6, N'㌭', N'バーレル'),
  (6, N'㌮', N'ピアストル'),
  (6, N'㌯', N'ピクル'),
  (6, N'㌰', N'ピコ'),
  (6, N'㌱', N'ビル'),
  (6, N'㌲', N'ファラッド'),
  (6, N'㌳', N'フィート'),
  (6, N'㌴', N'ブッシェル'),
  (6, N'㌵', N'フラン'),
  (6, N'㌶', N'ヘクタール'),
  (6, N'㌷', N'ペソ'),
  (6, N'㌸', N'ペニヒ'),
  (6, N'㌹', N'ヘルツ'),
  (6, N'㌺', N'ペンス'),
  (6, N'㌻', N'ページ'),
  (6, N'㌼', N'ベータ'),
  (6, N'㌽', N'ポイント'),
  (6, N'㌾', N'ボルト'),
  (6, N'㌿', N'ホン'),
  (6, N'㍀', N'ポンド'),
  (6, N'㍁', N'ホール'),
  (6, N'㍂', N'ホーン'),
  (6, N'㍃', N'マイクロ'),
  (6, N'㍄', N'マイル'),
  (6, N'㍅', N'マッハ'),
  (6, N'㍆', N'マルク'),
  (6, N'㍇', N'マンション'),
  (6, N'㍈', N'ミクロン'),
  (6, N'㍉', N'ミリ'),
  (6, N'㍊', N'ミリバール'),
  (6, N'㍋', N'メガ'),
  (6, N'㍌', N'メガトン'),
  (6, N'㍍', N'メートル'),
  (6, N'㍎', N'ヤード'),
  (6, N'㍏', N'ヤール'),
  (6, N'㍐', N'ユアン'),
  (6, N'㍑', N'リットル'),
  (6, N'㍒', N'リラ'),
  (6, N'㍓', N'ルピー'),
  (6, N'㍔', N'ルーブル'),
  (6, N'㍕', N'レム'),
  (6, N'㍖', N'レントゲン'),
  (6, N'㍗', N'ワット'),
  (6, N'㍘', N'0点'),
  (6, N'㍙', N'1点'),
  (6, N'㍚', N'2点'),
  (6, N'㍛', N'3点'),
  (6, N'㍜', N'4点'),
  (6, N'㍝', N'5点'),
  (6, N'㍞', N'6点'),
  (6, N'㍟', N'7点'),
  (6, N'㍠', N'8点'),
  (6, N'㍡', N'9点'),
  (6, N'㍢', N'10点'),
  (6, N'㍣', N'11点'),
  (6, N'㍤', N'12点'),
  (6, N'㍥', N'13点');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'㍦', N'14点'),
  (6, N'㍧', N'15点'),
  (6, N'㍨', N'16点'),
  (6, N'㍩', N'17点'),
  (6, N'㍪', N'18点'),
  (6, N'㍫', N'19点'),
  (6, N'㍬', N'20点'),
  (6, N'㍭', N'21点'),
  (6, N'㍮', N'22点'),
  (6, N'㍯', N'23点'),
  (6, N'㍰', N'24点'),
  (6, N'㍱', N'hPa'),
  (6, N'㍲', N'da'),
  (6, N'㍳', N'AU'),
  (6, N'㍴', N'bar'),
  (6, N'㍵', N'oV'),
  (6, N'㍶', N'pc'),
  (6, N'㍷', N'dm'),
  (6, N'㍸', N'dm2'),
  (6, N'㍹', N'dm3'),
  (6, N'㍺', N'IU'),
  (6, N'㍻', N'平成'),
  (6, N'㍼', N'昭和'),
  (6, N'㍽', N'大正'),
  (6, N'㍾', N'明治'),
  (6, N'㍿', N'株式会社'),
  (6, N'㎀', N'pA'),
  (6, N'㎁', N'nA'),
  (6, N'㎂', N'μA'),
  (6, N'㎃', N'mA'),
  (6, N'㎄', N'kA'),
  (6, N'㎅', N'KB'),
  (6, N'㎆', N'MB'),
  (6, N'㎇', N'GB'),
  (6, N'㎈', N'cal'),
  (6, N'㎉', N'kcal'),
  (6, N'㎊', N'pF'),
  (6, N'㎋', N'nF'),
  (6, N'㎌', N'μF'),
  (6, N'㎍', N'μg'),
  (6, N'㎎', N'mg'),
  (6, N'㎏', N'kg'),
  (6, N'㎐', N'Hz'),
  (6, N'㎑', N'kHz'),
  (6, N'㎒', N'MHz'),
  (6, N'㎓', N'GHz'),
  (6, N'㎔', N'THz'),
  (6, N'㎕', N'μℓ'),
  (6, N'㎖', N'mℓ'),
  (6, N'㎗', N'dℓ'),
  (6, N'㎘', N'kℓ'),
  (6, N'㎙', N'fm'),
  (6, N'㎚', N'nm'),
  (6, N'㎛', N'μm'),
  (6, N'㎜', N'mm'),
  (6, N'㎝', N'cm'),
  (6, N'㎞', N'km'),
  (6, N'㎟', N'mm2'),
  (6, N'㎠', N'cm2'),
  (6, N'㎡', N'm2'),
  (6, N'㎢', N'km2'),
  (6, N'㎣', N'mm3'),
  (6, N'㎤', N'cm3'),
  (6, N'㎥', N'm3'),
  (6, N'㎦', N'km3'),
  (6, N'㎧', N'm∕s'),
  (6, N'㎨', N'm∕s2'),
  (6, N'㎩', N'Pa'),
  (6, N'㎪', N'kPa'),
  (6, N'㎫', N'MPa'),
  (6, N'㎬', N'GPa'),
  (6, N'㎭', N'rad'),
  (6, N'㎮', N'rad∕s'),
  (6, N'㎯', N'rad∕s2'),
  (6, N'㎰', N'ps'),
  (6, N'㎱', N'ns'),
  (6, N'㎲', N'μs'),
  (6, N'㎳', N'ms'),
  (6, N'㎴', N'pV'),
  (6, N'㎵', N'nV'),
  (6, N'㎶', N'μV'),
  (6, N'㎷', N'mV'),
  (6, N'㎸', N'kV'),
  (6, N'㎹', N'MV'),
  (6, N'㎺', N'pW'),
  (6, N'㎻', N'nW'),
  (6, N'㎼', N'μW'),
  (6, N'㎽', N'mW'),
  (6, N'㎾', N'kW'),
  (6, N'㎿', N'MW'),
  (6, N'㏀', N'kΩ'),
  (6, N'㏁', N'MΩ'),
  (6, N'㏂', N'a.m.'),
  (6, N'㏃', N'Bq'),
  (6, N'㏄', N'cc'),
  (6, N'㏅', N'cd'),
  (6, N'㏆', N'C∕kg'),
  (6, N'㏇', N'Co.'),
  (6, N'㏈', N'dB'),
  (6, N'㏉', N'Gy'),
  (6, N'㏊', N'ha'),
  (6, N'㏋', N'HP'),
  (6, N'㏌', N'in'),
  (6, N'㏍', N'KK'),
  (6, N'㏎', N'KM'),
  (6, N'㏏', N'kt'),
  (6, N'㏐', N'lm'),
  (6, N'㏑', N'ln'),
  (6, N'㏒', N'log'),
  (6, N'㏓', N'lx'),
  (6, N'㏔', N'mb'),
  (6, N'㏕', N'mil'),
  (6, N'㏖', N'mol'),
  (6, N'㏗', N'PH'),
  (6, N'㏘', N'p.m.'),
  (6, N'㏙', N'PPM'),
  (6, N'㏚', N'PR'),
  (6, N'㏛', N'sr'),
  (6, N'㏜', N'Sv'),
  (6, N'㏝', N'Wb'),
  (6, N'㏞', N'V∕m'),
  (6, N'㏟', N'A∕m'),
  (6, N'㏠', N'1日'),
  (6, N'㏡', N'2日'),
  (6, N'㏢', N'3日'),
  (6, N'㏣', N'4日'),
  (6, N'㏤', N'5日'),
  (6, N'㏥', N'6日'),
  (6, N'㏦', N'7日'),
  (6, N'㏧', N'8日'),
  (6, N'㏨', N'9日'),
  (6, N'㏩', N'10日'),
  (6, N'㏪', N'11日'),
  (6, N'㏫', N'12日'),
  (6, N'㏬', N'13日'),
  (6, N'㏭', N'14日'),
  (6, N'㏮', N'15日'),
  (6, N'㏯', N'16日'),
  (6, N'㏰', N'17日'),
  (6, N'㏱', N'18日'),
  (6, N'㏲', N'19日'),
  (6, N'㏳', N'20日'),
  (6, N'㏴', N'21日'),
  (6, N'㏵', N'22日'),
  (6, N'㏶', N'23日'),
  (6, N'㏷', N'24日'),
  (6, N'㏸', N'25日'),
  (6, N'㏹', N'26日'),
  (6, N'㏺', N'27日'),
  (6, N'㏻', N'28日'),
  (6, N'㏼', N'29日'),
  (6, N'㏽', N'30日'),
  (6, N'㏾', N'31日'),
  (6, N'㏿', N'gal'),
  (6, N'乘', N'乗'),
  (6, N'亂', N'乱'),
  (6, N'亞', N'亜'),
  (6, N'佛', N'仏'),
  (6, N'來', N'来'),
  (6, N'倂', N'併'),
  (6, N'假', N'仮'),
  (6, N'傳', N'伝'),
  (6, N'僞', N'偽'),
  (6, N'價', N'価'),
  (6, N'儉', N'倹'),
  (6, N'兒', N'児'),
  (6, N'兩', N'両'),
  (6, N'冨', N'富'),
  (6, N'剩', N'剰'),
  (6, N'劍', N'剣'),
  (6, N'劑', N'剤'),
  (6, N'勞', N'労'),
  (6, N'勳', N'勲'),
  (6, N'勵', N'励'),
  (6, N'勸', N'勧'),
  (6, N'區', N'区'),
  (6, N'卷', N'巻'),
  (6, N'卽', N'即'),
  (6, N'參', N'参'),
  (6, N'單', N'単'),
  (6, N'嚴', N'厳'),
  (6, N'囑', N'嘱'),
  (6, N'圈', N'圏'),
  (6, N'國', N'国'),
  (6, N'圍', N'囲'),
  (6, N'圓', N'円'),
  (6, N'圖', N'図'),
  (6, N'團', N'団'),
  (6, N'埜', N'野'),
  (6, N'增', N'増'),
  (6, N'墮', N'堕'),
  (6, N'壓', N'圧'),
  (6, N'壘', N'塁'),
  (6, N'壞', N'壊'),
  (6, N'壤', N'壌'),
  (6, N'壯', N'壮'),
  (6, N'壹', N'壱'),
  (6, N'壽', N'寿'),
  (6, N'奧', N'奥'),
  (6, N'奬', N'奨');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'孃', N'嬢'),
  (6, N'學', N'学'),
  (6, N'寢', N'寝'),
  (6, N'實', N'実'),
  (6, N'寫', N'写'),
  (6, N'寬', N'寛'),
  (6, N'寶', N'宝'),
  (6, N'將', N'将'),
  (6, N'專', N'専'),
  (6, N'對', N'対'),
  (6, N'屆', N'届'),
  (6, N'屬', N'属'),
  (6, N'峯', N'峰'),
  (6, N'峽', N'峡'),
  (6, N'嵜', N'崎'),
  (6, N'嶋', N'島'),
  (6, N'嶌', N'島'),
  (6, N'嶽', N'岳'),
  (6, N'巢', N'巣'),
  (6, N'帶', N'帯'),
  (6, N'廢', N'廃'),
  (6, N'廣', N'広'),
  (6, N'廳', N'庁'),
  (6, N'彈', N'弾'),
  (6, N'彌', N'弥'),
  (6, N'彥', N'彦'),
  (6, N'徑', N'径'),
  (6, N'從', N'従'),
  (6, N'徵', N'徴'),
  (6, N'德', N'徳'),
  (6, N'恆', N'恒'),
  (6, N'惠', N'恵'),
  (6, N'惡', N'悪'),
  (6, N'惱', N'悩'),
  (6, N'愼', N'慎'),
  (6, N'慘', N'惨'),
  (6, N'應', N'応'),
  (6, N'懷', N'懐'),
  (6, N'戀', N'恋'),
  (6, N'戰', N'戦'),
  (6, N'戲', N'戯'),
  (6, N'戾', N'戻'),
  (6, N'拂', N'払'),
  (6, N'拔', N'抜'),
  (6, N'拜', N'拝'),
  (6, N'挾', N'挟'),
  (6, N'插', N'挿'),
  (6, N'揭', N'掲'),
  (6, N'搖', N'揺'),
  (6, N'搜', N'捜'),
  (6, N'擇', N'択'),
  (6, N'擊', N'撃'),
  (6, N'擔', N'担'),
  (6, N'據', N'拠'),
  (6, N'擧', N'挙'),
  (6, N'擴', N'拡'),
  (6, N'攝', N'摂'),
  (6, N'收', N'収'),
  (6, N'效', N'効'),
  (6, N'敍', N'叙'),
  (6, N'敕', N'勅'),
  (6, N'數', N'数'),
  (6, N'斷', N'断'),
  (6, N'晚', N'晩'),
  (6, N'晝', N'昼'),
  (6, N'曆', N'暦'),
  (6, N'曉', N'暁'),
  (6, N'曾', N'曽'),
  (6, N'會', N'会'),
  (6, N'栁', N'柳'),
  (6, N'條', N'条'),
  (6, N'棧', N'桟'),
  (6, N'榮', N'栄'),
  (6, N'槪', N'概'),
  (6, N'樂', N'楽'),
  (6, N'樓', N'楼'),
  (6, N'樞', N'枢'),
  (6, N'樣', N'様'),
  (6, N'橫', N'横'),
  (6, N'檢', N'検'),
  (6, N'櫻', N'桜'),
  (6, N'權', N'権'),
  (6, N'歐', N'欧'),
  (6, N'歡', N'歓'),
  (6, N'步', N'歩'),
  (6, N'歷', N'歴'),
  (6, N'歸', N'帰'),
  (6, N'殘', N'残'),
  (6, N'殼', N'殻'),
  (6, N'毆', N'殴'),
  (6, N'每', N'毎'),
  (6, N'氣', N'気'),
  (6, N'涉', N'渉'),
  (6, N'淚', N'涙'),
  (6, N'淨', N'浄'),
  (6, N'淺', N'浅'),
  (6, N'渴', N'渇'),
  (6, N'溪', N'渓'),
  (6, N'溫', N'温'),
  (6, N'滯', N'滞'),
  (6, N'滿', N'満'),
  (6, N'潛', N'潜'),
  (6, N'澁', N'渋'),
  (6, N'澤', N'沢'),
  (6, N'濕', N'湿'),
  (6, N'濟', N'済'),
  (6, N'濱', N'浜'),
  (6, N'濵', N'浜'),
  (6, N'瀧', N'滝'),
  (6, N'瀨', N'瀬'),
  (6, N'灣', N'湾'),
  (6, N'燈', N'灯'),
  (6, N'燒', N'焼'),
  (6, N'營', N'営'),
  (6, N'爐', N'炉'),
  (6, N'爭', N'争'),
  (6, N'爲', N'為'),
  (6, N'犧', N'犠'),
  (6, N'狀', N'状'),
  (6, N'狹', N'狭'),
  (6, N'獎', N'奨'),
  (6, N'獨', N'独'),
  (6, N'獵', N'猟'),
  (6, N'獸', N'獣'),
  (6, N'獻', N'献'),
  (6, N'甁', N'瓶'),
  (6, N'畫', N'画'),
  (6, N'當', N'当'),
  (6, N'疊', N'畳'),
  (6, N'瘦', N'痩'),
  (6, N'癡', N'痴'),
  (6, N'發', N'発'),
  (6, N'盃', N'杯'),
  (6, N'盜', N'盗'),
  (6, N'盡', N'尽'),
  (6, N'眞', N'真'),
  (6, N'硏', N'研'),
  (6, N'碎', N'砕'),
  (6, N'祕', N'秘'),
  (6, N'禪', N'禅'),
  (6, N'禮', N'礼'),
  (6, N'稱', N'称'),
  (6, N'稻', N'稲'),
  (6, N'穗', N'穂'),
  (6, N'穩', N'穏'),
  (6, N'竊', N'窃'),
  (6, N'竝', N'並'),
  (6, N'粹', N'粋'),
  (6, N'絲', N'糸'),
  (6, N'經', N'経'),
  (6, N'綠', N'緑'),
  (6, N'緖', N'緒'),
  (6, N'緣', N'縁'),
  (6, N'縣', N'県'),
  (6, N'縱', N'縦'),
  (6, N'總', N'総'),
  (6, N'繩', N'縄'),
  (6, N'繪', N'絵'),
  (6, N'繼', N'継'),
  (6, N'續', N'続'),
  (6, N'纖', N'繊'),
  (6, N'缺', N'欠'),
  (6, N'罐', N'缶'),
  (6, N'聲', N'声'),
  (6, N'聽', N'聴'),
  (6, N'肅', N'粛'),
  (6, N'腦', N'脳'),
  (6, N'膽', N'胆'),
  (6, N'臟', N'臓'),
  (6, N'臺', N'台'),
  (6, N'與', N'与'),
  (6, N'舊', N'旧'),
  (6, N'舘', N'館'),
  (6, N'艷', N'艶'),
  (6, N'莊', N'荘'),
  (6, N'莖', N'茎'),
  (6, N'萬', N'万'),
  (6, N'薗', N'園'),
  (6, N'薰', N'薫'),
  (6, N'藏', N'蔵'),
  (6, N'藝', N'芸'),
  (6, N'藥', N'薬'),
  (6, N'處', N'処'),
  (6, N'虛', N'虚'),
  (6, N'號', N'号'),
  (6, N'螢', N'蛍'),
  (6, N'蟲', N'虫'),
  (6, N'蠶', N'蚕'),
  (6, N'蠻', N'蛮'),
  (6, N'衞', N'衛'),
  (6, N'裝', N'装'),
  (6, N'襃', N'褒'),
  (6, N'覺', N'覚'),
  (6, N'覽', N'覧'),
  (6, N'觀', N'観'),
  (6, N'觸', N'触'),
  (6, N'謠', N'謡'),
  (6, N'證', N'証'),
  (6, N'譯', N'訳'),
  (6, N'譽', N'誉');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'讀', N'読'),
  (6, N'變', N'変'),
  (6, N'讓', N'譲'),
  (6, N'豐', N'豊'),
  (6, N'豫', N'予'),
  (6, N'貳', N'弐'),
  (6, N'賣', N'売'),
  (6, N'賴', N'頼'),
  (6, N'贊', N'賛'),
  (6, N'踐', N'践'),
  (6, N'輕', N'軽'),
  (6, N'轉', N'転'),
  (6, N'辭', N'辞'),
  (6, N'遞', N'逓'),
  (6, N'遲', N'遅'),
  (6, N'邉', N'辺'),
  (6, N'邊', N'辺'),
  (6, N'郞', N'郎'),
  (6, N'鄕', N'郷'),
  (6, N'醉', N'酔'),
  (6, N'醫', N'医'),
  (6, N'釀', N'醸'),
  (6, N'釋', N'釈'),
  (6, N'錄', N'録'),
  (6, N'錢', N'銭'),
  (6, N'鍊', N'錬'),
  (6, N'鎭', N'鎮'),
  (6, N'鐵', N'鉄'),
  (6, N'鑄', N'鋳'),
  (6, N'鑛', N'鉱'),
  (6, N'關', N'関'),
  (6, N'陷', N'陥'),
  (6, N'隨', N'随'),
  (6, N'險', N'険'),
  (6, N'隱', N'隠'),
  (6, N'雙', N'双'),
  (6, N'雜', N'雑'),
  (6, N'霸', N'覇'),
  (6, N'靈', N'霊'),
  (6, N'靜', N'静'),
  (6, N'顯', N'顕'),
  (6, N'飜', N'翻'),
  (6, N'餘', N'余'),
  (6, N'騷', N'騒'),
  (6, N'驅', N'駆'),
  (6, N'驗', N'験'),
  (6, N'驛', N'駅'),
  (6, N'髓', N'髄'),
  (6, N'體', N'体'),
  (6, N'髙', N'高'),
  (6, N'髮', N'髪'),
  (6, N'鬭', N'闘'),
  (6, N'鷄', N'鶏'),
  (6, N'鷗', N'鴎'),
  (6, N'鹽', N'塩'),
  (6, N'麥', N'麦'),
  (6, N'麵', N'麺'),
  (6, N'黃', N'黄'),
  (6, N'黑', N'黒'),
  (6, N'默', N'黙'),
  (6, N'點', N'点'),
  (6, N'黨', N'党'),
  (6, N'齊', N'斉'),
  (6, N'齋', N'斎'),
  (6, N'齒', N'歯'),
  (6, N'齡', N'齢'),
  (6, N'龍', N'竜'),
  (6, N'龜', N'亀'),
  (6, N'豈', N'豈'),
  (6, N'更', N'更'),
  (6, N'車', N'車'),
  (6, N'賈', N'賈'),
  (6, N'滑', N'滑'),
  (6, N'串', N'串'),
  (6, N'句', N'句'),
  (6, N'龜', N'亀'),
  (6, N'龜', N'亀'),
  (6, N'契', N'契'),
  (6, N'金', N'金'),
  (6, N'喇', N'喇'),
  (6, N'奈', N'奈'),
  (6, N'懶', N'懶'),
  (6, N'癩', N'癩'),
  (6, N'羅', N'羅'),
  (6, N'蘿', N'蘿'),
  (6, N'螺', N'螺'),
  (6, N'裸', N'裸'),
  (6, N'邏', N'邏'),
  (6, N'樂', N'楽'),
  (6, N'洛', N'洛'),
  (6, N'烙', N'烙'),
  (6, N'珞', N'珞'),
  (6, N'落', N'落'),
  (6, N'酪', N'酪'),
  (6, N'駱', N'駱'),
  (6, N'亂', N'乱'),
  (6, N'卵', N'卵'),
  (6, N'欄', N'欄'),
  (6, N'爛', N'爛'),
  (6, N'蘭', N'蘭'),
  (6, N'鸞', N'鸞'),
  (6, N'嵐', N'嵐'),
  (6, N'濫', N'濫'),
  (6, N'藍', N'藍'),
  (6, N'襤', N'襤'),
  (6, N'拉', N'拉'),
  (6, N'臘', N'臘'),
  (6, N'蠟', N'蠟'),
  (6, N'廊', N'廊'),
  (6, N'朗', N'朗'),
  (6, N'浪', N'浪'),
  (6, N'狼', N'狼'),
  (6, N'郎', N'郎'),
  (6, N'來', N'来'),
  (6, N'冷', N'冷'),
  (6, N'勞', N'労'),
  (6, N'擄', N'擄'),
  (6, N'櫓', N'櫓'),
  (6, N'爐', N'炉'),
  (6, N'盧', N'盧'),
  (6, N'老', N'老'),
  (6, N'蘆', N'蘆'),
  (6, N'虜', N'虜'),
  (6, N'路', N'路'),
  (6, N'露', N'露'),
  (6, N'魯', N'魯'),
  (6, N'鷺', N'鷺'),
  (6, N'碌', N'碌'),
  (6, N'祿', N'祿'),
  (6, N'綠', N'緑'),
  (6, N'菉', N'菉'),
  (6, N'錄', N'録'),
  (6, N'鹿', N'鹿'),
  (6, N'論', N'論'),
  (6, N'壟', N'壟'),
  (6, N'弄', N'弄'),
  (6, N'籠', N'籠'),
  (6, N'聾', N'聾'),
  (6, N'牢', N'牢'),
  (6, N'磊', N'磊'),
  (6, N'賂', N'賂'),
  (6, N'雷', N'雷'),
  (6, N'壘', N'塁'),
  (6, N'屢', N'屢'),
  (6, N'樓', N'楼'),
  (6, N'淚', N'涙'),
  (6, N'漏', N'漏'),
  (6, N'累', N'累'),
  (6, N'縷', N'縷'),
  (6, N'陋', N'陋'),
  (6, N'勒', N'勒'),
  (6, N'肋', N'肋'),
  (6, N'凜', N'凜'),
  (6, N'凌', N'凌'),
  (6, N'稜', N'稜'),
  (6, N'綾', N'綾'),
  (6, N'菱', N'菱'),
  (6, N'陵', N'陵'),
  (6, N'讀', N'読'),
  (6, N'拏', N'拏'),
  (6, N'樂', N'楽'),
  (6, N'諾', N'諾'),
  (6, N'丹', N'丹'),
  (6, N'寧', N'寧'),
  (6, N'怒', N'怒'),
  (6, N'率', N'率'),
  (6, N'異', N'異'),
  (6, N'北', N'北'),
  (6, N'磻', N'磻'),
  (6, N'便', N'便'),
  (6, N'復', N'復'),
  (6, N'不', N'不'),
  (6, N'泌', N'泌'),
  (6, N'數', N'数'),
  (6, N'索', N'索'),
  (6, N'參', N'参'),
  (6, N'塞', N'塞'),
  (6, N'省', N'省'),
  (6, N'葉', N'葉'),
  (6, N'說', N'說'),
  (6, N'殺', N'殺'),
  (6, N'辰', N'辰'),
  (6, N'沈', N'沈'),
  (6, N'拾', N'拾'),
  (6, N'若', N'若'),
  (6, N'掠', N'掠'),
  (6, N'略', N'略'),
  (6, N'亮', N'亮'),
  (6, N'兩', N'両'),
  (6, N'凉', N'凉'),
  (6, N'梁', N'梁'),
  (6, N'糧', N'糧'),
  (6, N'良', N'良'),
  (6, N'諒', N'諒'),
  (6, N'量', N'量'),
  (6, N'勵', N'励'),
  (6, N'呂', N'呂'),
  (6, N'女', N'女'),
  (6, N'廬', N'廬'),
  (6, N'旅', N'旅');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'濾', N'濾'),
  (6, N'礪', N'礪'),
  (6, N'閭', N'閭'),
  (6, N'驪', N'驪'),
  (6, N'麗', N'麗'),
  (6, N'黎', N'黎'),
  (6, N'力', N'力'),
  (6, N'曆', N'暦'),
  (6, N'歷', N'歴'),
  (6, N'轢', N'轢'),
  (6, N'年', N'年'),
  (6, N'憐', N'憐'),
  (6, N'戀', N'恋'),
  (6, N'撚', N'撚'),
  (6, N'漣', N'漣'),
  (6, N'煉', N'煉'),
  (6, N'璉', N'璉'),
  (6, N'秊', N'秊'),
  (6, N'練', N'練'),
  (6, N'聯', N'聯'),
  (6, N'輦', N'輦'),
  (6, N'蓮', N'蓮'),
  (6, N'連', N'連'),
  (6, N'鍊', N'錬'),
  (6, N'列', N'列'),
  (6, N'劣', N'劣'),
  (6, N'咽', N'咽'),
  (6, N'烈', N'烈'),
  (6, N'裂', N'裂'),
  (6, N'說', N'說'),
  (6, N'廉', N'廉'),
  (6, N'念', N'念'),
  (6, N'捻', N'捻'),
  (6, N'殮', N'殮'),
  (6, N'簾', N'簾'),
  (6, N'獵', N'猟'),
  (6, N'令', N'令'),
  (6, N'囹', N'囹'),
  (6, N'寧', N'寧'),
  (6, N'嶺', N'嶺'),
  (6, N'怜', N'怜'),
  (6, N'玲', N'玲'),
  (6, N'瑩', N'瑩'),
  (6, N'羚', N'羚'),
  (6, N'聆', N'聆'),
  (6, N'鈴', N'鈴'),
  (6, N'零', N'零'),
  (6, N'靈', N'霊'),
  (6, N'領', N'領'),
  (6, N'例', N'例'),
  (6, N'禮', N'礼'),
  (6, N'醴', N'醴'),
  (6, N'隸', N'隸'),
  (6, N'惡', N'悪'),
  (6, N'了', N'了'),
  (6, N'僚', N'僚'),
  (6, N'寮', N'寮'),
  (6, N'尿', N'尿'),
  (6, N'料', N'料'),
  (6, N'樂', N'楽'),
  (6, N'燎', N'燎'),
  (6, N'療', N'療'),
  (6, N'蓼', N'蓼'),
  (6, N'遼', N'遼'),
  (6, N'龍', N'竜'),
  (6, N'暈', N'暈'),
  (6, N'阮', N'阮'),
  (6, N'劉', N'劉'),
  (6, N'杻', N'杻'),
  (6, N'柳', N'柳'),
  (6, N'流', N'流'),
  (6, N'溜', N'溜'),
  (6, N'琉', N'琉'),
  (6, N'留', N'留'),
  (6, N'硫', N'硫'),
  (6, N'紐', N'紐'),
  (6, N'類', N'類'),
  (6, N'六', N'六'),
  (6, N'戮', N'戮'),
  (6, N'陸', N'陸'),
  (6, N'倫', N'倫'),
  (6, N'崙', N'崙'),
  (6, N'淪', N'淪'),
  (6, N'輪', N'輪'),
  (6, N'律', N'律'),
  (6, N'慄', N'慄'),
  (6, N'栗', N'栗'),
  (6, N'率', N'率'),
  (6, N'隆', N'隆'),
  (6, N'利', N'利'),
  (6, N'吏', N'吏'),
  (6, N'履', N'履'),
  (6, N'易', N'易'),
  (6, N'李', N'李'),
  (6, N'梨', N'梨'),
  (6, N'泥', N'泥'),
  (6, N'理', N'理'),
  (6, N'痢', N'痢'),
  (6, N'罹', N'罹'),
  (6, N'裏', N'裏'),
  (6, N'裡', N'裡'),
  (6, N'里', N'里'),
  (6, N'離', N'離'),
  (6, N'匿', N'匿'),
  (6, N'溺', N'溺'),
  (6, N'吝', N'吝'),
  (6, N'燐', N'燐'),
  (6, N'璘', N'璘'),
  (6, N'藺', N'藺'),
  (6, N'隣', N'隣'),
  (6, N'鱗', N'鱗'),
  (6, N'麟', N'麟'),
  (6, N'林', N'林'),
  (6, N'淋', N'淋'),
  (6, N'臨', N'臨'),
  (6, N'立', N'立'),
  (6, N'笠', N'笠'),
  (6, N'粒', N'粒'),
  (6, N'狀', N'状'),
  (6, N'炙', N'炙'),
  (6, N'識', N'識'),
  (6, N'什', N'什'),
  (6, N'茶', N'茶'),
  (6, N'刺', N'刺'),
  (6, N'切', N'切'),
  (6, N'度', N'度'),
  (6, N'拓', N'拓'),
  (6, N'糖', N'糖'),
  (6, N'宅', N'宅'),
  (6, N'洞', N'洞'),
  (6, N'暴', N'暴'),
  (6, N'輻', N'輻'),
  (6, N'行', N'行'),
  (6, N'降', N'降'),
  (6, N'見', N'見'),
  (6, N'廓', N'廓'),
  (6, N'兀', N'兀'),
  (6, N'嗀', N'嗀'),
  (6, N'塚', N'塚'),
  (6, N'﨑', N'崎'),
  (6, N'晴', N'晴'),
  (6, N'凞', N'凞'),
  (6, N'猪', N'猪'),
  (6, N'益', N'益'),
  (6, N'礼', N'礼'),
  (6, N'神', N'神'),
  (6, N'祥', N'祥'),
  (6, N'福', N'福'),
  (6, N'靖', N'靖'),
  (6, N'精', N'精'),
  (6, N'羽', N'羽'),
  (6, N'蘒', N'蘒'),
  (6, N'諸', N'諸'),
  (6, N'逸', N'逸'),
  (6, N'都', N'都'),
  (6, N'飯', N'飯'),
  (6, N'飼', N'飼'),
  (6, N'館', N'館'),
  (6, N'鶴', N'鶴'),
  (6, N'郞', N'郎'),
  (6, N'隷', N'隷'),
  (6, N'侮', N'侮'),
  (6, N'僧', N'僧'),
  (6, N'免', N'免'),
  (6, N'勉', N'勉'),
  (6, N'勤', N'勤'),
  (6, N'卑', N'卑'),
  (6, N'喝', N'喝'),
  (6, N'嘆', N'嘆'),
  (6, N'器', N'器'),
  (6, N'塀', N'塀'),
  (6, N'墨', N'墨'),
  (6, N'層', N'層'),
  (6, N'屮', N'屮'),
  (6, N'悔', N'悔'),
  (6, N'慨', N'慨'),
  (6, N'憎', N'憎'),
  (6, N'懲', N'懲'),
  (6, N'敏', N'敏'),
  (6, N'既', N'既'),
  (6, N'暑', N'暑'),
  (6, N'梅', N'梅'),
  (6, N'海', N'海'),
  (6, N'渚', N'渚'),
  (6, N'漢', N'漢'),
  (6, N'煮', N'煮'),
  (6, N'爫', N'爫'),
  (6, N'琢', N'琢'),
  (6, N'碑', N'碑'),
  (6, N'社', N'社'),
  (6, N'祉', N'祉'),
  (6, N'祈', N'祈'),
  (6, N'祐', N'祐'),
  (6, N'祖', N'祖'),
  (6, N'祝', N'祝'),
  (6, N'禍', N'禍'),
  (6, N'禎', N'禎'),
  (6, N'穀', N'穀'),
  (6, N'突', N'突'),
  (6, N'節', N'節');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, N'練', N'練'),
  (6, N'縉', N'縉'),
  (6, N'繁', N'繁'),
  (6, N'署', N'署'),
  (6, N'者', N'者'),
  (6, N'臭', N'臭'),
  (6, N'艹', N'艹'),
  (6, N'艹', N'艹'),
  (6, N'著', N'著'),
  (6, N'褐', N'褐'),
  (6, N'視', N'視'),
  (6, N'謁', N'謁'),
  (6, N'謹', N'謹'),
  (6, N'賓', N'賓'),
  (6, N'贈', N'贈'),
  (6, N'辶', N'辶'),
  (6, N'逸', N'逸'),
  (6, N'難', N'難'),
  (6, N'響', N'響'),
  (6, N'頻', N'頻'),
  (6, N'恵', N'恵'),
  (6, N'𤋮', NCHAR(55376) + NCHAR(57070)),
  (6, N'舘', N'館'),
  (6, N'並', N'並'),
  (6, N'况', N'况'),
  (6, N'全', N'全'),
  (6, N'侀', N'侀'),
  (6, N'充', N'充'),
  (6, N'冀', N'冀'),
  (6, N'勇', N'勇'),
  (6, N'勺', N'勺'),
  (6, N'喝', N'喝'),
  (6, N'啕', N'啕'),
  (6, N'喙', N'喙'),
  (6, N'嗢', N'嗢'),
  (6, N'塚', N'塚'),
  (6, N'墳', N'墳'),
  (6, N'奄', N'奄'),
  (6, N'奔', N'奔'),
  (6, N'婢', N'婢'),
  (6, N'嬨', N'嬨'),
  (6, N'廒', N'廒'),
  (6, N'廙', N'廙'),
  (6, N'彩', N'彩'),
  (6, N'徭', N'徭'),
  (6, N'惘', N'惘'),
  (6, N'慎', N'慎'),
  (6, N'愈', N'愈'),
  (6, N'憎', N'憎'),
  (6, N'慠', N'慠'),
  (6, N'懲', N'懲'),
  (6, N'戴', N'戴'),
  (6, N'揄', N'揄'),
  (6, N'搜', N'捜'),
  (6, N'摒', N'摒'),
  (6, N'敖', N'敖'),
  (6, N'晴', N'晴'),
  (6, N'朗', N'朗'),
  (6, N'望', N'望'),
  (6, N'杖', N'杖'),
  (6, N'歹', N'歹'),
  (6, N'殺', N'殺'),
  (6, N'流', N'流'),
  (6, N'滛', N'滛'),
  (6, N'滋', N'滋'),
  (6, N'漢', N'漢'),
  (6, N'瀞', N'瀞'),
  (6, N'煮', N'煮'),
  (6, N'瞧', N'瞧'),
  (6, N'爵', N'爵'),
  (6, N'犯', N'犯'),
  (6, N'猪', N'猪'),
  (6, N'瑱', N'瑱'),
  (6, N'甆', N'甆'),
  (6, N'画', N'画'),
  (6, N'瘝', N'瘝'),
  (6, N'瘟', N'瘟'),
  (6, N'益', N'益'),
  (6, N'盛', N'盛'),
  (6, N'直', N'直'),
  (6, N'睊', N'睊'),
  (6, N'着', N'着'),
  (6, N'磌', N'磌'),
  (6, N'窱', N'窱'),
  (6, N'節', N'節'),
  (6, N'类', N'类'),
  (6, N'絛', N'絛'),
  (6, N'練', N'練'),
  (6, N'缾', N'缾'),
  (6, N'者', N'者'),
  (6, N'荒', N'荒'),
  (6, N'華', N'華'),
  (6, N'蝹', N'蝹'),
  (6, N'襁', N'襁'),
  (6, N'覆', N'覆'),
  (6, N'視', N'視'),
  (6, N'調', N'調'),
  (6, N'諸', N'諸'),
  (6, N'請', N'請'),
  (6, N'謁', N'謁'),
  (6, N'諾', N'諾'),
  (6, N'諭', N'諭'),
  (6, N'謹', N'謹'),
  (6, N'變', N'変'),
  (6, N'贈', N'贈'),
  (6, N'輸', N'輸'),
  (6, N'遲', N'遅'),
  (6, N'醙', N'醙'),
  (6, N'鉶', N'鉶'),
  (6, N'陼', N'陼'),
  (6, N'難', N'難'),
  (6, N'靖', N'靖'),
  (6, N'韛', N'韛'),
  (6, N'響', N'響'),
  (6, N'頋', N'頋'),
  (6, N'頻', N'頻'),
  (6, N'鬒', N'鬒'),
  (6, N'龜', N'亀'),
  (6, N'𢡊', NCHAR(55370) + NCHAR(56394)),
  (6, N'𢡄', NCHAR(55370) + NCHAR(56388)),
  (6, N'𣏕', NCHAR(55372) + NCHAR(57301)),
  (6, N'㮝', N'㮝'),
  (6, N'䀘', N'䀘'),
  (6, N'䀹', N'䀹'),
  (6, N'𥉉', NCHAR(55380) + NCHAR(56905)),
  (6, N'𥳐', NCHAR(55383) + NCHAR(56528)),
  (6, N'𧻓', NCHAR(55391) + NCHAR(57043)),
  (6, N'齃', N'齃'),
  (6, N'龎', N'龎'),
  (6, N'ﬀ', N'ff'),
  (6, N'ﬁ', N'fi'),
  (6, N'ﬂ', N'fl'),
  (6, N'ﬃ', N'ffi'),
  (6, N'ﬄ', N'ffl'),
  (6, N'ﬅ', N'ſt'),
  (6, N'ﬆ', N'st'),
  (6, NCHAR(55362) + NCHAR(57271), N'吉'),
  (6, NCHAR(55422) + NCHAR(56320), N'丽'),
  (6, NCHAR(55422) + NCHAR(56321), N'丸'),
  (6, NCHAR(55422) + NCHAR(56322), N'乁'),
  (6, NCHAR(55422) + NCHAR(56323), NCHAR(55360) + NCHAR(56610)),
  (6, NCHAR(55422) + NCHAR(56324), N'你'),
  (6, NCHAR(55422) + NCHAR(56325), N'侮'),
  (6, NCHAR(55422) + NCHAR(56326), N'侻'),
  (6, NCHAR(55422) + NCHAR(56327), N'併'),
  (6, NCHAR(55422) + NCHAR(56328), N'偺'),
  (6, NCHAR(55422) + NCHAR(56329), N'備'),
  (6, NCHAR(55422) + NCHAR(56330), N'僧'),
  (6, NCHAR(55422) + NCHAR(56331), N'像'),
  (6, NCHAR(55422) + NCHAR(56332), N'㒞'),
  (6, NCHAR(55422) + NCHAR(56333), NCHAR(55361) + NCHAR(56890)),
  (6, NCHAR(55422) + NCHAR(56334), N'免'),
  (6, NCHAR(55422) + NCHAR(56335), N'兔'),
  (6, NCHAR(55422) + NCHAR(56336), N'兤'),
  (6, NCHAR(55422) + NCHAR(56337), N'具'),
  (6, NCHAR(55422) + NCHAR(56338), NCHAR(55361) + NCHAR(56604)),
  (6, NCHAR(55422) + NCHAR(56339), N'㒹'),
  (6, NCHAR(55422) + NCHAR(56340), N'內'),
  (6, NCHAR(55422) + NCHAR(56341), N'再'),
  (6, NCHAR(55422) + NCHAR(56342), NCHAR(55361) + NCHAR(56651)),
  (6, NCHAR(55422) + NCHAR(56343), N'冗'),
  (6, NCHAR(55422) + NCHAR(56344), N'冤'),
  (6, NCHAR(55422) + NCHAR(56345), N'仌'),
  (6, NCHAR(55422) + NCHAR(56346), N'冬'),
  (6, NCHAR(55422) + NCHAR(56347), N'况'),
  (6, NCHAR(55422) + NCHAR(56348), NCHAR(55396) + NCHAR(56799)),
  (6, NCHAR(55422) + NCHAR(56349), N'凵'),
  (6, NCHAR(55422) + NCHAR(56350), N'刃'),
  (6, NCHAR(55422) + NCHAR(56351), N'㓟'),
  (6, NCHAR(55422) + NCHAR(56352), N'刻'),
  (6, NCHAR(55422) + NCHAR(56353), N'剆'),
  (6, NCHAR(55422) + NCHAR(56354), N'割'),
  (6, NCHAR(55422) + NCHAR(56355), N'剷'),
  (6, NCHAR(55422) + NCHAR(56356), N'㔕'),
  (6, NCHAR(55422) + NCHAR(56357), N'勇'),
  (6, NCHAR(55422) + NCHAR(56358), N'勉'),
  (6, NCHAR(55422) + NCHAR(56359), N'勤'),
  (6, NCHAR(55422) + NCHAR(56360), N'勺'),
  (6, NCHAR(55422) + NCHAR(56361), N'包'),
  (6, NCHAR(55422) + NCHAR(56362), N'匆'),
  (6, NCHAR(55422) + NCHAR(56363), N'北'),
  (6, NCHAR(55422) + NCHAR(56364), N'卉'),
  (6, NCHAR(55422) + NCHAR(56365), N'卑'),
  (6, NCHAR(55422) + NCHAR(56366), N'博'),
  (6, NCHAR(55422) + NCHAR(56367), N'即'),
  (6, NCHAR(55422) + NCHAR(56368), N'即'),
  (6, NCHAR(55422) + NCHAR(56369), N'卿'),
  (6, NCHAR(55422) + NCHAR(56370), N'卿'),
  (6, NCHAR(55422) + NCHAR(56371), N'卿'),
  (6, NCHAR(55422) + NCHAR(56372), NCHAR(55362) + NCHAR(56876)),
  (6, NCHAR(55422) + NCHAR(56373), N'灰'),
  (6, NCHAR(55422) + NCHAR(56374), N'及'),
  (6, NCHAR(55422) + NCHAR(56375), N'叟'),
  (6, NCHAR(55422) + NCHAR(56376), NCHAR(55362) + NCHAR(57187)),
  (6, NCHAR(55422) + NCHAR(56377), N'叫'),
  (6, NCHAR(55422) + NCHAR(56378), N'叱'),
  (6, NCHAR(55422) + NCHAR(56379), N'吆'),
  (6, NCHAR(55422) + NCHAR(56380), N'咞'),
  (6, NCHAR(55422) + NCHAR(56381), N'吸'),
  (6, NCHAR(55422) + NCHAR(56382), N'呈');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, NCHAR(55422) + NCHAR(56383), N'周'),
  (6, NCHAR(55422) + NCHAR(56384), N'咢'),
  (6, NCHAR(55422) + NCHAR(56385), N'哶'),
  (6, NCHAR(55422) + NCHAR(56386), N'唐'),
  (6, NCHAR(55422) + NCHAR(56387), N'啓'),
  (6, NCHAR(55422) + NCHAR(56388), N'啣'),
  (6, NCHAR(55422) + NCHAR(56389), N'善'),
  (6, NCHAR(55422) + NCHAR(56390), N'善'),
  (6, NCHAR(55422) + NCHAR(56391), N'喙'),
  (6, NCHAR(55422) + NCHAR(56392), N'喫'),
  (6, NCHAR(55422) + NCHAR(56393), N'喳'),
  (6, NCHAR(55422) + NCHAR(56394), N'嗂'),
  (6, NCHAR(55422) + NCHAR(56395), N'図'),
  (6, NCHAR(55422) + NCHAR(56396), N'嘆'),
  (6, NCHAR(55422) + NCHAR(56397), N'圗'),
  (6, NCHAR(55422) + NCHAR(56398), N'噑'),
  (6, NCHAR(55422) + NCHAR(56399), N'噴'),
  (6, NCHAR(55422) + NCHAR(56400), N'切'),
  (6, NCHAR(55422) + NCHAR(56401), N'壮'),
  (6, NCHAR(55422) + NCHAR(56402), N'城'),
  (6, NCHAR(55422) + NCHAR(56403), N'埴'),
  (6, NCHAR(55422) + NCHAR(56404), N'堍'),
  (6, NCHAR(55422) + NCHAR(56405), N'型'),
  (6, NCHAR(55422) + NCHAR(56406), N'堲'),
  (6, NCHAR(55422) + NCHAR(56407), N'報'),
  (6, NCHAR(55422) + NCHAR(56408), N'墬'),
  (6, NCHAR(55422) + NCHAR(56409), NCHAR(55365) + NCHAR(56548)),
  (6, NCHAR(55422) + NCHAR(56410), N'売'),
  (6, NCHAR(55422) + NCHAR(56411), N'壷'),
  (6, NCHAR(55422) + NCHAR(56412), N'夆'),
  (6, NCHAR(55422) + NCHAR(56413), N'多'),
  (6, NCHAR(55422) + NCHAR(56414), N'夢'),
  (6, NCHAR(55422) + NCHAR(56415), N'奢'),
  (6, NCHAR(55422) + NCHAR(56416), NCHAR(55365) + NCHAR(57000)),
  (6, NCHAR(55422) + NCHAR(56417), NCHAR(55365) + NCHAR(57066)),
  (6, NCHAR(55422) + NCHAR(56418), N'姬'),
  (6, NCHAR(55422) + NCHAR(56419), N'娛'),
  (6, NCHAR(55422) + NCHAR(56420), N'娧'),
  (6, NCHAR(55422) + NCHAR(56421), N'姘'),
  (6, NCHAR(55422) + NCHAR(56422), N'婦'),
  (6, NCHAR(55422) + NCHAR(56423), N'㛮'),
  (6, NCHAR(55422) + NCHAR(56424), N'㛼'),
  (6, NCHAR(55422) + NCHAR(56425), N'嬈'),
  (6, NCHAR(55422) + NCHAR(56426), N'嬾'),
  (6, NCHAR(55422) + NCHAR(56427), N'嬾'),
  (6, NCHAR(55422) + NCHAR(56428), NCHAR(55366) + NCHAR(56776)),
  (6, NCHAR(55422) + NCHAR(56429), N'寃'),
  (6, NCHAR(55422) + NCHAR(56430), N'寘'),
  (6, NCHAR(55422) + NCHAR(56431), N'寧'),
  (6, NCHAR(55422) + NCHAR(56432), N'寳'),
  (6, NCHAR(55422) + NCHAR(56433), NCHAR(55366) + NCHAR(57112)),
  (6, NCHAR(55422) + NCHAR(56434), N'寿'),
  (6, NCHAR(55422) + NCHAR(56435), N'将'),
  (6, NCHAR(55422) + NCHAR(56436), N'当'),
  (6, NCHAR(55422) + NCHAR(56437), N'尢'),
  (6, NCHAR(55422) + NCHAR(56438), N'㞁'),
  (6, NCHAR(55422) + NCHAR(56439), N'屠'),
  (6, NCHAR(55422) + NCHAR(56440), N'屮'),
  (6, NCHAR(55422) + NCHAR(56441), N'峀'),
  (6, NCHAR(55422) + NCHAR(56442), N'岍'),
  (6, NCHAR(55422) + NCHAR(56443), NCHAR(55367) + NCHAR(56804)),
  (6, NCHAR(55422) + NCHAR(56444), N'嵃'),
  (6, NCHAR(55422) + NCHAR(56445), NCHAR(55367) + NCHAR(56806)),
  (6, NCHAR(55422) + NCHAR(56446), N'嵮'),
  (6, NCHAR(55422) + NCHAR(56447), N'嵫'),
  (6, NCHAR(55422) + NCHAR(56448), N'嵼'),
  (6, NCHAR(55422) + NCHAR(56449), N'巡'),
  (6, NCHAR(55422) + NCHAR(56450), N'巣'),
  (6, NCHAR(55422) + NCHAR(56451), N'㠯'),
  (6, NCHAR(55422) + NCHAR(56452), N'巽'),
  (6, NCHAR(55422) + NCHAR(56453), N'帨'),
  (6, NCHAR(55422) + NCHAR(56454), N'帽'),
  (6, NCHAR(55422) + NCHAR(56455), N'幩'),
  (6, NCHAR(55422) + NCHAR(56456), N'㡢'),
  (6, NCHAR(55422) + NCHAR(56457), NCHAR(55368) + NCHAR(56707)),
  (6, NCHAR(55422) + NCHAR(56458), N'㡼'),
  (6, NCHAR(55422) + NCHAR(56459), N'庰'),
  (6, NCHAR(55422) + NCHAR(56460), N'庳'),
  (6, NCHAR(55422) + NCHAR(56461), N'庶'),
  (6, NCHAR(55422) + NCHAR(56462), N'廊'),
  (6, NCHAR(55422) + NCHAR(56463), NCHAR(55400) + NCHAR(57234)),
  (6, NCHAR(55422) + NCHAR(56464), N'廾'),
  (6, NCHAR(55422) + NCHAR(56465), NCHAR(55368) + NCHAR(57137)),
  (6, NCHAR(55422) + NCHAR(56466), NCHAR(55368) + NCHAR(57137)),
  (6, NCHAR(55422) + NCHAR(56467), N'舁'),
  (6, NCHAR(55422) + NCHAR(56468), N'弢'),
  (6, NCHAR(55422) + NCHAR(56469), N'弢'),
  (6, NCHAR(55422) + NCHAR(56470), N'㣇'),
  (6, NCHAR(55422) + NCHAR(56471), NCHAR(55372) + NCHAR(57016)),
  (6, NCHAR(55422) + NCHAR(56472), NCHAR(55384) + NCHAR(56794)),
  (6, NCHAR(55422) + NCHAR(56473), N'形'),
  (6, NCHAR(55422) + NCHAR(56474), N'彫'),
  (6, NCHAR(55422) + NCHAR(56475), N'㣣'),
  (6, NCHAR(55422) + NCHAR(56476), N'徚'),
  (6, NCHAR(55422) + NCHAR(56477), N'忍'),
  (6, NCHAR(55422) + NCHAR(56478), N'志'),
  (6, NCHAR(55422) + NCHAR(56479), N'忹'),
  (6, NCHAR(55422) + NCHAR(56480), N'悁'),
  (6, NCHAR(55422) + NCHAR(56481), N'㤺'),
  (6, NCHAR(55422) + NCHAR(56482), N'㤜'),
  (6, NCHAR(55422) + NCHAR(56483), N'悔'),
  (6, NCHAR(55422) + NCHAR(56484), NCHAR(55369) + NCHAR(57044)),
  (6, NCHAR(55422) + NCHAR(56485), N'惇'),
  (6, NCHAR(55422) + NCHAR(56486), N'慈'),
  (6, NCHAR(55422) + NCHAR(56487), N'慌'),
  (6, NCHAR(55422) + NCHAR(56488), N'慎'),
  (6, NCHAR(55422) + NCHAR(56489), N'慌'),
  (6, NCHAR(55422) + NCHAR(56490), N'慺'),
  (6, NCHAR(55422) + NCHAR(56491), N'憎'),
  (6, NCHAR(55422) + NCHAR(56492), N'憲'),
  (6, NCHAR(55422) + NCHAR(56493), N'憤'),
  (6, NCHAR(55422) + NCHAR(56494), N'憯'),
  (6, NCHAR(55422) + NCHAR(56495), N'懞'),
  (6, NCHAR(55422) + NCHAR(56496), N'懲'),
  (6, NCHAR(55422) + NCHAR(56497), N'懶'),
  (6, NCHAR(55422) + NCHAR(56498), N'成'),
  (6, NCHAR(55422) + NCHAR(56499), N'戛'),
  (6, NCHAR(55422) + NCHAR(56500), N'扝'),
  (6, NCHAR(55422) + NCHAR(56501), N'抱'),
  (6, NCHAR(55422) + NCHAR(56502), N'抜'),
  (6, NCHAR(55422) + NCHAR(56503), N'捐'),
  (6, NCHAR(55422) + NCHAR(56504), NCHAR(55370) + NCHAR(57100)),
  (6, NCHAR(55422) + NCHAR(56505), N'挽'),
  (6, NCHAR(55422) + NCHAR(56506), N'拼'),
  (6, NCHAR(55422) + NCHAR(56507), N'捨'),
  (6, NCHAR(55422) + NCHAR(56508), N'掃'),
  (6, NCHAR(55422) + NCHAR(56509), N'揤'),
  (6, NCHAR(55422) + NCHAR(56510), NCHAR(55370) + NCHAR(57329)),
  (6, NCHAR(55422) + NCHAR(56511), N'搢'),
  (6, NCHAR(55422) + NCHAR(56512), N'揅'),
  (6, NCHAR(55422) + NCHAR(56513), N'掩'),
  (6, NCHAR(55422) + NCHAR(56514), N'㨮'),
  (6, NCHAR(55422) + NCHAR(56515), N'摩'),
  (6, NCHAR(55422) + NCHAR(56516), N'摾'),
  (6, NCHAR(55422) + NCHAR(56517), N'撝'),
  (6, NCHAR(55422) + NCHAR(56518), N'摷'),
  (6, NCHAR(55422) + NCHAR(56519), N'㩬'),
  (6, NCHAR(55422) + NCHAR(56520), N'敏'),
  (6, NCHAR(55422) + NCHAR(56521), N'敬'),
  (6, NCHAR(55422) + NCHAR(56522), NCHAR(55372) + NCHAR(56330)),
  (6, NCHAR(55422) + NCHAR(56523), N'旣'),
  (6, NCHAR(55422) + NCHAR(56524), N'書'),
  (6, NCHAR(55422) + NCHAR(56525), N'晉'),
  (6, NCHAR(55422) + NCHAR(56526), N'㬙'),
  (6, NCHAR(55422) + NCHAR(56527), N'暑'),
  (6, NCHAR(55422) + NCHAR(56528), N'㬈'),
  (6, NCHAR(55422) + NCHAR(56529), N'㫤'),
  (6, NCHAR(55422) + NCHAR(56530), N'冒'),
  (6, NCHAR(55422) + NCHAR(56531), N'冕'),
  (6, NCHAR(55422) + NCHAR(56532), N'最'),
  (6, NCHAR(55422) + NCHAR(56533), N'暜'),
  (6, NCHAR(55422) + NCHAR(56534), N'肭'),
  (6, NCHAR(55422) + NCHAR(56535), N'䏙'),
  (6, NCHAR(55422) + NCHAR(56536), N'朗'),
  (6, NCHAR(55422) + NCHAR(56537), N'望'),
  (6, NCHAR(55422) + NCHAR(56538), N'朡'),
  (6, NCHAR(55422) + NCHAR(56539), N'杞'),
  (6, NCHAR(55422) + NCHAR(56540), N'杓'),
  (6, NCHAR(55422) + NCHAR(56541), NCHAR(55372) + NCHAR(57283)),
  (6, NCHAR(55422) + NCHAR(56542), N'㭉'),
  (6, NCHAR(55422) + NCHAR(56543), N'柺'),
  (6, NCHAR(55422) + NCHAR(56544), N'枅'),
  (6, NCHAR(55422) + NCHAR(56545), N'桒'),
  (6, NCHAR(55422) + NCHAR(56546), N'梅'),
  (6, NCHAR(55422) + NCHAR(56547), NCHAR(55373) + NCHAR(56429)),
  (6, NCHAR(55422) + NCHAR(56548), N'梎'),
  (6, NCHAR(55422) + NCHAR(56549), N'栟'),
  (6, NCHAR(55422) + NCHAR(56550), N'椔'),
  (6, NCHAR(55422) + NCHAR(56551), N'㮝'),
  (6, NCHAR(55422) + NCHAR(56552), N'楂'),
  (6, NCHAR(55422) + NCHAR(56553), N'榣'),
  (6, NCHAR(55422) + NCHAR(56554), N'概'),
  (6, NCHAR(55422) + NCHAR(56555), N'檨'),
  (6, NCHAR(55422) + NCHAR(56556), NCHAR(55373) + NCHAR(56995)),
  (6, NCHAR(55422) + NCHAR(56557), N'櫛'),
  (6, NCHAR(55422) + NCHAR(56558), N'㰘'),
  (6, NCHAR(55422) + NCHAR(56559), N'次'),
  (6, NCHAR(55422) + NCHAR(56560), NCHAR(55374) + NCHAR(56487)),
  (6, NCHAR(55422) + NCHAR(56561), N'歔'),
  (6, NCHAR(55422) + NCHAR(56562), N'㱎'),
  (6, NCHAR(55422) + NCHAR(56563), N'歲'),
  (6, NCHAR(55422) + NCHAR(56564), N'殟'),
  (6, NCHAR(55422) + NCHAR(56565), N'殺'),
  (6, NCHAR(55422) + NCHAR(56566), N'殻'),
  (6, NCHAR(55422) + NCHAR(56567), NCHAR(55374) + NCHAR(56973)),
  (6, NCHAR(55422) + NCHAR(56568), NCHAR(55367) + NCHAR(56587)),
  (6, NCHAR(55422) + NCHAR(56569), NCHAR(55374) + NCHAR(57082)),
  (6, NCHAR(55422) + NCHAR(56570), N'汎'),
  (6, NCHAR(55422) + NCHAR(56571), NCHAR(55375) + NCHAR(56508)),
  (6, NCHAR(55422) + NCHAR(56572), N'沿'),
  (6, NCHAR(55422) + NCHAR(56573), N'泍'),
  (6, NCHAR(55422) + NCHAR(56574), N'汧'),
  (6, NCHAR(55422) + NCHAR(56575), N'洖'),
  (6, NCHAR(55422) + NCHAR(56576), N'派'),
  (6, NCHAR(55422) + NCHAR(56577), N'海'),
  (6, NCHAR(55422) + NCHAR(56578), N'流'),
  (6, NCHAR(55422) + NCHAR(56579), N'浩'),
  (6, NCHAR(55422) + NCHAR(56580), N'浸'),
  (6, NCHAR(55422) + NCHAR(56581), N'涅'),
  (6, NCHAR(55422) + NCHAR(56582), NCHAR(55375) + NCHAR(56606));
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, NCHAR(55422) + NCHAR(56583), N'洴'),
  (6, NCHAR(55422) + NCHAR(56584), N'港'),
  (6, NCHAR(55422) + NCHAR(56585), N'湮'),
  (6, NCHAR(55422) + NCHAR(56586), N'㴳'),
  (6, NCHAR(55422) + NCHAR(56587), N'滋'),
  (6, NCHAR(55422) + NCHAR(56588), N'滇'),
  (6, NCHAR(55422) + NCHAR(56589), NCHAR(55375) + NCHAR(57041)),
  (6, NCHAR(55422) + NCHAR(56590), N'淹'),
  (6, NCHAR(55422) + NCHAR(56591), N'潮'),
  (6, NCHAR(55422) + NCHAR(56592), NCHAR(55375) + NCHAR(57182)),
  (6, NCHAR(55422) + NCHAR(56593), NCHAR(55375) + NCHAR(57230)),
  (6, NCHAR(55422) + NCHAR(56594), N'濆'),
  (6, NCHAR(55422) + NCHAR(56595), N'瀹'),
  (6, NCHAR(55422) + NCHAR(56596), N'瀞'),
  (6, NCHAR(55422) + NCHAR(56597), N'瀛'),
  (6, NCHAR(55422) + NCHAR(56598), N'㶖'),
  (6, NCHAR(55422) + NCHAR(56599), N'灊'),
  (6, NCHAR(55422) + NCHAR(56600), N'災'),
  (6, NCHAR(55422) + NCHAR(56601), N'灷'),
  (6, NCHAR(55422) + NCHAR(56602), N'炭'),
  (6, NCHAR(55422) + NCHAR(56603), NCHAR(55361) + NCHAR(56613)),
  (6, NCHAR(55422) + NCHAR(56604), N'煅'),
  (6, NCHAR(55422) + NCHAR(56605), NCHAR(55376) + NCHAR(56931)),
  (6, NCHAR(55422) + NCHAR(56606), N'熜'),
  (6, NCHAR(55422) + NCHAR(56607), NCHAR(55376) + NCHAR(57259)),
  (6, NCHAR(55422) + NCHAR(56608), N'爨'),
  (6, NCHAR(55422) + NCHAR(56609), N'爵'),
  (6, NCHAR(55422) + NCHAR(56610), N'牐'),
  (6, NCHAR(55422) + NCHAR(56611), NCHAR(55377) + NCHAR(56840)),
  (6, NCHAR(55422) + NCHAR(56612), N'犀'),
  (6, NCHAR(55422) + NCHAR(56613), N'犕'),
  (6, NCHAR(55422) + NCHAR(56614), NCHAR(55377) + NCHAR(57141)),
  (6, NCHAR(55422) + NCHAR(56615), NCHAR(55378) + NCHAR(56340)),
  (6, NCHAR(55422) + NCHAR(56616), N'獺'),
  (6, NCHAR(55422) + NCHAR(56617), N'王'),
  (6, NCHAR(55422) + NCHAR(56618), N'㺬'),
  (6, NCHAR(55422) + NCHAR(56619), N'玥'),
  (6, NCHAR(55422) + NCHAR(56620), N'㺸'),
  (6, NCHAR(55422) + NCHAR(56621), N'㺸'),
  (6, NCHAR(55422) + NCHAR(56622), N'瑇'),
  (6, NCHAR(55422) + NCHAR(56623), N'瑜'),
  (6, NCHAR(55422) + NCHAR(56624), N'瑱'),
  (6, NCHAR(55422) + NCHAR(56625), N'璅'),
  (6, NCHAR(55422) + NCHAR(56626), N'瓊'),
  (6, NCHAR(55422) + NCHAR(56627), N'㼛'),
  (6, NCHAR(55422) + NCHAR(56628), N'甤'),
  (6, NCHAR(55422) + NCHAR(56629), NCHAR(55379) + NCHAR(56374)),
  (6, NCHAR(55422) + NCHAR(56630), N'甾'),
  (6, NCHAR(55422) + NCHAR(56631), NCHAR(55379) + NCHAR(56466)),
  (6, NCHAR(55422) + NCHAR(56632), N'異'),
  (6, NCHAR(55422) + NCHAR(56633), NCHAR(55368) + NCHAR(56735)),
  (6, NCHAR(55422) + NCHAR(56634), N'瘐'),
  (6, NCHAR(55422) + NCHAR(56635), NCHAR(55379) + NCHAR(57249)),
  (6, NCHAR(55422) + NCHAR(56636), NCHAR(55379) + NCHAR(57272)),
  (6, NCHAR(55422) + NCHAR(56637), NCHAR(55380) + NCHAR(56388)),
  (6, NCHAR(55422) + NCHAR(56638), N'㿼'),
  (6, NCHAR(55422) + NCHAR(56639), N'䀈'),
  (6, NCHAR(55422) + NCHAR(56640), N'直'),
  (6, NCHAR(55422) + NCHAR(56641), NCHAR(55380) + NCHAR(56563)),
  (6, NCHAR(55422) + NCHAR(56642), NCHAR(55380) + NCHAR(56562)),
  (6, NCHAR(55422) + NCHAR(56643), NCHAR(55380) + NCHAR(56601)),
  (6, NCHAR(55422) + NCHAR(56644), NCHAR(55380) + NCHAR(56627)),
  (6, NCHAR(55422) + NCHAR(56645), N'真'),
  (6, NCHAR(55422) + NCHAR(56646), N'真'),
  (6, NCHAR(55422) + NCHAR(56647), N'真'),
  (6, NCHAR(55422) + NCHAR(56648), N'睊'),
  (6, NCHAR(55422) + NCHAR(56649), N'䀹'),
  (6, NCHAR(55422) + NCHAR(56650), N'瞋'),
  (6, NCHAR(55422) + NCHAR(56651), N'䁆'),
  (6, NCHAR(55422) + NCHAR(56652), N'䂖'),
  (6, NCHAR(55422) + NCHAR(56653), NCHAR(55381) + NCHAR(56349)),
  (6, NCHAR(55422) + NCHAR(56654), N'硎'),
  (6, NCHAR(55422) + NCHAR(56655), N'碌'),
  (6, NCHAR(55422) + NCHAR(56656), N'磌'),
  (6, NCHAR(55422) + NCHAR(56657), N'䃣'),
  (6, NCHAR(55422) + NCHAR(56658), NCHAR(55381) + NCHAR(56870)),
  (6, NCHAR(55422) + NCHAR(56659), N'祖'),
  (6, NCHAR(55422) + NCHAR(56660), NCHAR(55381) + NCHAR(56986)),
  (6, NCHAR(55422) + NCHAR(56661), NCHAR(55381) + NCHAR(57029)),
  (6, NCHAR(55422) + NCHAR(56662), N'福'),
  (6, NCHAR(55422) + NCHAR(56663), N'秫'),
  (6, NCHAR(55422) + NCHAR(56664), N'䄯'),
  (6, NCHAR(55422) + NCHAR(56665), N'穀'),
  (6, NCHAR(55422) + NCHAR(56666), N'穊'),
  (6, NCHAR(55422) + NCHAR(56667), N'穏'),
  (6, NCHAR(55422) + NCHAR(56668), NCHAR(55382) + NCHAR(56700)),
  (6, NCHAR(55422) + NCHAR(56669), NCHAR(55382) + NCHAR(56999)),
  (6, NCHAR(55422) + NCHAR(56670), NCHAR(55382) + NCHAR(56999)),
  (6, NCHAR(55422) + NCHAR(56671), N'竮'),
  (6, NCHAR(55422) + NCHAR(56672), N'䈂'),
  (6, NCHAR(55422) + NCHAR(56673), NCHAR(55382) + NCHAR(57259)),
  (6, NCHAR(55422) + NCHAR(56674), N'篆'),
  (6, NCHAR(55422) + NCHAR(56675), N'築'),
  (6, NCHAR(55422) + NCHAR(56676), N'䈧'),
  (6, NCHAR(55422) + NCHAR(56677), NCHAR(55383) + NCHAR(56448)),
  (6, NCHAR(55422) + NCHAR(56678), N'糒'),
  (6, NCHAR(55422) + NCHAR(56679), N'䊠'),
  (6, NCHAR(55422) + NCHAR(56680), N'糨'),
  (6, NCHAR(55422) + NCHAR(56681), N'糣'),
  (6, NCHAR(55422) + NCHAR(56682), N'紀'),
  (6, NCHAR(55422) + NCHAR(56683), NCHAR(55383) + NCHAR(57222)),
  (6, NCHAR(55422) + NCHAR(56684), N'絣'),
  (6, NCHAR(55422) + NCHAR(56685), N'䌁'),
  (6, NCHAR(55422) + NCHAR(56686), N'緇'),
  (6, NCHAR(55422) + NCHAR(56687), N'縂'),
  (6, NCHAR(55422) + NCHAR(56688), N'繅'),
  (6, NCHAR(55422) + NCHAR(56689), N'䌴'),
  (6, NCHAR(55422) + NCHAR(56690), NCHAR(55384) + NCHAR(56872)),
  (6, NCHAR(55422) + NCHAR(56691), NCHAR(55384) + NCHAR(56903)),
  (6, NCHAR(55422) + NCHAR(56692), N'䍙'),
  (6, NCHAR(55422) + NCHAR(56693), NCHAR(55384) + NCHAR(57049)),
  (6, NCHAR(55422) + NCHAR(56694), N'罺'),
  (6, NCHAR(55422) + NCHAR(56695), NCHAR(55384) + NCHAR(57150)),
  (6, NCHAR(55422) + NCHAR(56696), N'羕'),
  (6, NCHAR(55422) + NCHAR(56697), N'翺'),
  (6, NCHAR(55422) + NCHAR(56698), N'者'),
  (6, NCHAR(55422) + NCHAR(56699), NCHAR(55385) + NCHAR(56538)),
  (6, NCHAR(55422) + NCHAR(56700), NCHAR(55385) + NCHAR(56611)),
  (6, NCHAR(55422) + NCHAR(56701), N'聠'),
  (6, NCHAR(55422) + NCHAR(56702), NCHAR(55385) + NCHAR(56744)),
  (6, NCHAR(55422) + NCHAR(56703), N'聰'),
  (6, NCHAR(55422) + NCHAR(56704), NCHAR(55372) + NCHAR(57183)),
  (6, NCHAR(55422) + NCHAR(56705), N'䏕'),
  (6, NCHAR(55422) + NCHAR(56706), N'育'),
  (6, NCHAR(55422) + NCHAR(56707), N'脃'),
  (6, NCHAR(55422) + NCHAR(56708), N'䐋'),
  (6, NCHAR(55422) + NCHAR(56709), N'脾'),
  (6, NCHAR(55422) + NCHAR(56710), N'媵'),
  (6, NCHAR(55422) + NCHAR(56711), NCHAR(55385) + NCHAR(57255)),
  (6, NCHAR(55422) + NCHAR(56712), NCHAR(55385) + NCHAR(57269)),
  (6, NCHAR(55422) + NCHAR(56713), NCHAR(55372) + NCHAR(57235)),
  (6, NCHAR(55422) + NCHAR(56714), NCHAR(55372) + NCHAR(57244)),
  (6, NCHAR(55422) + NCHAR(56715), N'舁'),
  (6, NCHAR(55422) + NCHAR(56716), N'舄'),
  (6, NCHAR(55422) + NCHAR(56717), N'辞'),
  (6, NCHAR(55422) + NCHAR(56718), N'䑫'),
  (6, NCHAR(55422) + NCHAR(56719), N'芑'),
  (6, NCHAR(55422) + NCHAR(56720), N'芋'),
  (6, NCHAR(55422) + NCHAR(56721), N'芝'),
  (6, NCHAR(55422) + NCHAR(56722), N'劳'),
  (6, NCHAR(55422) + NCHAR(56723), N'花'),
  (6, NCHAR(55422) + NCHAR(56724), N'芳'),
  (6, NCHAR(55422) + NCHAR(56725), N'芽'),
  (6, NCHAR(55422) + NCHAR(56726), N'苦'),
  (6, NCHAR(55422) + NCHAR(56727), NCHAR(55386) + NCHAR(57148)),
  (6, NCHAR(55422) + NCHAR(56728), N'若'),
  (6, NCHAR(55422) + NCHAR(56729), N'茝'),
  (6, NCHAR(55422) + NCHAR(56730), N'荣'),
  (6, NCHAR(55422) + NCHAR(56731), N'莭'),
  (6, NCHAR(55422) + NCHAR(56732), N'茣'),
  (6, NCHAR(55422) + NCHAR(56733), N'莽'),
  (6, NCHAR(55422) + NCHAR(56734), N'菧'),
  (6, NCHAR(55422) + NCHAR(56735), N'著'),
  (6, NCHAR(55422) + NCHAR(56736), N'荓'),
  (6, NCHAR(55422) + NCHAR(56737), N'菊'),
  (6, NCHAR(55422) + NCHAR(56738), N'菌'),
  (6, NCHAR(55422) + NCHAR(56739), N'菜'),
  (6, NCHAR(55422) + NCHAR(56740), NCHAR(55387) + NCHAR(56374)),
  (6, NCHAR(55422) + NCHAR(56741), NCHAR(55387) + NCHAR(56683)),
  (6, NCHAR(55422) + NCHAR(56742), NCHAR(55387) + NCHAR(56533)),
  (6, NCHAR(55422) + NCHAR(56743), N'䔫'),
  (6, NCHAR(55422) + NCHAR(56744), N'蓱'),
  (6, NCHAR(55422) + NCHAR(56745), N'蓳'),
  (6, NCHAR(55422) + NCHAR(56746), N'蔖'),
  (6, NCHAR(55422) + NCHAR(56747), NCHAR(55388) + NCHAR(57290)),
  (6, NCHAR(55422) + NCHAR(56748), N'蕤'),
  (6, NCHAR(55422) + NCHAR(56749), NCHAR(55387) + NCHAR(57132)),
  (6, NCHAR(55422) + NCHAR(56750), N'䕝'),
  (6, NCHAR(55422) + NCHAR(56751), N'䕡'),
  (6, NCHAR(55422) + NCHAR(56752), NCHAR(55387) + NCHAR(57265)),
  (6, NCHAR(55422) + NCHAR(56753), NCHAR(55388) + NCHAR(56530)),
  (6, NCHAR(55422) + NCHAR(56754), N'䕫'),
  (6, NCHAR(55422) + NCHAR(56755), N'虐'),
  (6, NCHAR(55422) + NCHAR(56756), N'虜'),
  (6, NCHAR(55422) + NCHAR(56757), N'虧'),
  (6, NCHAR(55422) + NCHAR(56758), N'虩'),
  (6, NCHAR(55422) + NCHAR(56759), N'蚩'),
  (6, NCHAR(55422) + NCHAR(56760), N'蚈'),
  (6, NCHAR(55422) + NCHAR(56761), N'蜎'),
  (6, NCHAR(55422) + NCHAR(56762), N'蛢'),
  (6, NCHAR(55422) + NCHAR(56763), N'蝹'),
  (6, NCHAR(55422) + NCHAR(56764), N'蜨'),
  (6, NCHAR(55422) + NCHAR(56765), N'蝫'),
  (6, NCHAR(55422) + NCHAR(56766), N'螆'),
  (6, NCHAR(55422) + NCHAR(56767), N'䗗'),
  (6, NCHAR(55422) + NCHAR(56768), N'蟡'),
  (6, NCHAR(55422) + NCHAR(56769), N'蠁'),
  (6, NCHAR(55422) + NCHAR(56770), N'䗹'),
  (6, NCHAR(55422) + NCHAR(56771), N'衠'),
  (6, NCHAR(55422) + NCHAR(56772), N'衣'),
  (6, NCHAR(55422) + NCHAR(56773), NCHAR(55389) + NCHAR(56935)),
  (6, NCHAR(55422) + NCHAR(56774), N'裗'),
  (6, NCHAR(55422) + NCHAR(56775), N'裞'),
  (6, NCHAR(55422) + NCHAR(56776), N'䘵'),
  (6, NCHAR(55422) + NCHAR(56777), N'裺'),
  (6, NCHAR(55422) + NCHAR(56778), N'㒻'),
  (6, NCHAR(55422) + NCHAR(56779), NCHAR(55390) + NCHAR(56494)),
  (6, NCHAR(55422) + NCHAR(56780), NCHAR(55390) + NCHAR(56678)),
  (6, NCHAR(55422) + NCHAR(56781), N'䚾'),
  (6, NCHAR(55422) + NCHAR(56782), N'䛇');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (6, NCHAR(55422) + NCHAR(56783), N'誠'),
  (6, NCHAR(55422) + NCHAR(56784), N'諭'),
  (6, NCHAR(55422) + NCHAR(56785), N'変'),
  (6, NCHAR(55422) + NCHAR(56786), N'豕'),
  (6, NCHAR(55422) + NCHAR(56787), NCHAR(55391) + NCHAR(56488)),
  (6, NCHAR(55422) + NCHAR(56788), N'貫'),
  (6, NCHAR(55422) + NCHAR(56789), N'賁'),
  (6, NCHAR(55422) + NCHAR(56790), N'贛'),
  (6, NCHAR(55422) + NCHAR(56791), N'起'),
  (6, NCHAR(55422) + NCHAR(56792), NCHAR(55391) + NCHAR(57135)),
  (6, NCHAR(55422) + NCHAR(56793), NCHAR(55362) + NCHAR(56324)),
  (6, NCHAR(55422) + NCHAR(56794), N'跋'),
  (6, NCHAR(55422) + NCHAR(56795), N'趼'),
  (6, NCHAR(55422) + NCHAR(56796), N'跰'),
  (6, NCHAR(55422) + NCHAR(56797), NCHAR(55362) + NCHAR(56542)),
  (6, NCHAR(55422) + NCHAR(56798), N'軔'),
  (6, NCHAR(55422) + NCHAR(56799), N'輸'),
  (6, NCHAR(55422) + NCHAR(56800), NCHAR(55393) + NCHAR(56786)),
  (6, NCHAR(55422) + NCHAR(56801), NCHAR(55393) + NCHAR(56813)),
  (6, NCHAR(55422) + NCHAR(56802), N'邔'),
  (6, NCHAR(55422) + NCHAR(56803), N'郱'),
  (6, NCHAR(55422) + NCHAR(56804), N'鄑'),
  (6, NCHAR(55422) + NCHAR(56805), NCHAR(55393) + NCHAR(57134)),
  (6, NCHAR(55422) + NCHAR(56806), N'鄛'),
  (6, NCHAR(55422) + NCHAR(56807), N'鈸'),
  (6, NCHAR(55422) + NCHAR(56808), N'鋗'),
  (6, NCHAR(55422) + NCHAR(56809), N'鋘'),
  (6, NCHAR(55422) + NCHAR(56810), N'鉼'),
  (6, NCHAR(55422) + NCHAR(56811), N'鏹'),
  (6, NCHAR(55422) + NCHAR(56812), N'鐕'),
  (6, NCHAR(55422) + NCHAR(56813), NCHAR(55394) + NCHAR(57338)),
  (6, NCHAR(55422) + NCHAR(56814), N'開'),
  (6, NCHAR(55422) + NCHAR(56815), N'䦕'),
  (6, NCHAR(55422) + NCHAR(56816), N'閷'),
  (6, NCHAR(55422) + NCHAR(56817), NCHAR(55395) + NCHAR(56695)),
  (6, NCHAR(55422) + NCHAR(56818), N'䧦'),
  (6, NCHAR(55422) + NCHAR(56819), N'雃'),
  (6, NCHAR(55422) + NCHAR(56820), N'嶲'),
  (6, NCHAR(55422) + NCHAR(56821), N'霣'),
  (6, NCHAR(55422) + NCHAR(56822), NCHAR(55396) + NCHAR(56645)),
  (6, NCHAR(55422) + NCHAR(56823), NCHAR(55396) + NCHAR(56858)),
  (6, NCHAR(55422) + NCHAR(56824), N'䩮'),
  (6, NCHAR(55422) + NCHAR(56825), N'䩶'),
  (6, NCHAR(55422) + NCHAR(56826), N'韠'),
  (6, NCHAR(55422) + NCHAR(56827), NCHAR(55397) + NCHAR(56330)),
  (6, NCHAR(55422) + NCHAR(56828), N'䪲'),
  (6, NCHAR(55422) + NCHAR(56829), NCHAR(55397) + NCHAR(56470)),
  (6, NCHAR(55422) + NCHAR(56830), N'頋'),
  (6, NCHAR(55422) + NCHAR(56831), N'頋'),
  (6, NCHAR(55422) + NCHAR(56832), N'頩'),
  (6, NCHAR(55422) + NCHAR(56833), NCHAR(55397) + NCHAR(56758)),
  (6, NCHAR(55422) + NCHAR(56834), N'飢'),
  (6, NCHAR(55422) + NCHAR(56835), N'䬳'),
  (6, NCHAR(55422) + NCHAR(56836), N'餩'),
  (6, NCHAR(55422) + NCHAR(56837), N'馧'),
  (6, NCHAR(55422) + NCHAR(56838), N'駂'),
  (6, NCHAR(55422) + NCHAR(56839), N'駾'),
  (6, NCHAR(55422) + NCHAR(56840), N'䯎'),
  (6, NCHAR(55422) + NCHAR(56841), NCHAR(55398) + NCHAR(57136)),
  (6, NCHAR(55422) + NCHAR(56842), N'鬒'),
  (6, NCHAR(55422) + NCHAR(56843), N'鱀'),
  (6, NCHAR(55422) + NCHAR(56844), N'鳽'),
  (6, NCHAR(55422) + NCHAR(56845), N'䳎'),
  (6, NCHAR(55422) + NCHAR(56846), N'䳭'),
  (6, NCHAR(55422) + NCHAR(56847), N'鵧'),
  (6, NCHAR(55422) + NCHAR(56848), NCHAR(55400) + NCHAR(56526)),
  (6, NCHAR(55422) + NCHAR(56849), N'䳸'),
  (6, NCHAR(55422) + NCHAR(56850), NCHAR(55400) + NCHAR(56581)),
  (6, NCHAR(55422) + NCHAR(56851), NCHAR(55400) + NCHAR(56846)),
  (6, NCHAR(55422) + NCHAR(56852), NCHAR(55400) + NCHAR(56977)),
  (6, NCHAR(55422) + NCHAR(56853), N'麻'),
  (6, NCHAR(55422) + NCHAR(56854), N'䵖'),
  (6, NCHAR(55422) + NCHAR(56855), N'黹'),
  (6, NCHAR(55422) + NCHAR(56856), N'黾'),
  (6, NCHAR(55422) + NCHAR(56857), N'鼅'),
  (6, NCHAR(55422) + NCHAR(56858), N'鼏'),
  (6, NCHAR(55422) + NCHAR(56859), N'鼖'),
  (6, NCHAR(55422) + NCHAR(56860), N'鼻'),
  (6, NCHAR(55422) + NCHAR(56861), NCHAR(55401) + NCHAR(56832)),
  (7, NCHAR(160), N' '),
  (7, N'²', N'2'),
  (7, N'³', N'3'),
  (7, N'¹', N'1'),
  (7, NCHAR(8192), N' '),
  (7, NCHAR(8193), N' '),
  (7, NCHAR(8194), N' '),
  (7, NCHAR(8195), N' '),
  (7, NCHAR(8196), N' '),
  (7, NCHAR(8197), N' '),
  (7, NCHAR(8198), N' '),
  (7, NCHAR(8200), N' '),
  (7, NCHAR(8201), N' '),
  (7, NCHAR(8202), N' '),
  (7, N'․', N'.'),
  (7, N'‥', N'..'),
  (7, N'…', N'...'),
  (7, NCHAR(8239), N' '),
  (7, N'‼', N'!!'),
  (7, N'⁇', N'??'),
  (7, N'⁈', N'?!'),
  (7, N'⁉', N'!?'),
  (7, NCHAR(8287), N' '),
  (7, N'⁰', N'0'),
  (7, N'⁴', N'4'),
  (7, N'⁵', N'5'),
  (7, N'⁶', N'6'),
  (7, N'⁷', N'7'),
  (7, N'⁸', N'8'),
  (7, N'⁹', N'9'),
  (7, N'₀', N'0'),
  (7, N'₁', N'1'),
  (7, N'₂', N'2'),
  (7, N'₃', N'3'),
  (7, N'₄', N'4'),
  (7, N'₅', N'5'),
  (7, N'₆', N'6'),
  (7, N'₇', N'7'),
  (7, N'₈', N'8'),
  (7, N'₉', N'9'),
  (7, N'℀', N'a/c'),
  (7, N'℁', N'a/s'),
  (7, N'℃', N'°C'),
  (7, N'℅', N'c/o'),
  (7, N'℆', N'c/u'),
  (7, N'ℇ', N'Ɛ'),
  (7, N'℉', N'°F'),
  (7, N'№', N'No'),
  (7, N'℡', N'TEL'),
  (7, N'Ω', N'Ω'),
  (7, N'K', N'K'),
  (7, N'Å', N'Å'),
  (7, N'ℵ', N'א'),
  (7, N'ℶ', N'ב'),
  (7, N'ℷ', N'ג'),
  (7, N'ℸ', N'ד'),
  (7, N'℻', N'FAX'),
  (7, N'Ⅰ', N'I'),
  (7, N'Ⅱ', N'II'),
  (7, N'Ⅲ', N'III'),
  (7, N'Ⅳ', N'IV'),
  (7, N'Ⅴ', N'V'),
  (7, N'Ⅵ', N'VI'),
  (7, N'Ⅶ', N'VII'),
  (7, N'Ⅷ', N'VIII'),
  (7, N'Ⅸ', N'IX'),
  (7, N'Ⅹ', N'X'),
  (7, N'Ⅺ', N'XI'),
  (7, N'Ⅻ', N'XII'),
  (7, N'Ⅼ', N'L'),
  (7, N'Ⅽ', N'C'),
  (7, N'Ⅾ', N'D'),
  (7, N'Ⅿ', N'M'),
  (7, N'ⅰ', N'i'),
  (7, N'ⅱ', N'ii'),
  (7, N'ⅲ', N'iii'),
  (7, N'ⅳ', N'iv'),
  (7, N'ⅴ', N'v'),
  (7, N'ⅵ', N'vi'),
  (7, N'ⅶ', N'vii'),
  (7, N'ⅷ', N'viii'),
  (7, N'ⅸ', N'ix'),
  (7, N'ⅹ', N'x'),
  (7, N'ⅺ', N'xi'),
  (7, N'ⅻ', N'xii'),
  (7, N'ⅼ', N'l'),
  (7, N'ⅽ', N'c'),
  (7, N'ⅾ', N'd'),
  (7, N'ⅿ', N'm'),
  (7, N'①', N'1'),
  (7, N'②', N'2'),
  (7, N'③', N'3'),
  (7, N'④', N'4'),
  (7, N'⑤', N'5'),
  (7, N'⑥', N'6'),
  (7, N'⑦', N'7'),
  (7, N'⑧', N'8'),
  (7, N'⑨', N'9'),
  (7, N'⑩', N'10'),
  (7, N'⑪', N'11'),
  (7, N'⑫', N'12'),
  (7, N'⑬', N'13'),
  (7, N'⑭', N'14'),
  (7, N'⑮', N'15'),
  (7, N'⑯', N'16'),
  (7, N'⑰', N'17'),
  (7, N'⑱', N'18'),
  (7, N'⑲', N'19'),
  (7, N'⑳', N'20'),
  (7, N'⑴', N'(1)'),
  (7, N'⑵', N'(2)'),
  (7, N'⑶', N'(3)'),
  (7, N'⑷', N'(4)'),
  (7, N'⑸', N'(5)'),
  (7, N'⑹', N'(6)'),
  (7, N'⑺', N'(7)'),
  (7, N'⑻', N'(8)'),
  (7, N'⑼', N'(9)'),
  (7, N'⑽', N'(10)'),
  (7, N'⑾', N'(11)'),
  (7, N'⑿', N'(12)');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'⒀', N'(13)'),
  (7, N'⒁', N'(14)'),
  (7, N'⒂', N'(15)'),
  (7, N'⒃', N'(16)'),
  (7, N'⒄', N'(17)'),
  (7, N'⒅', N'(18)'),
  (7, N'⒆', N'(19)'),
  (7, N'⒇', N'(20)'),
  (7, N'⒈', N'1.'),
  (7, N'⒉', N'2.'),
  (7, N'⒊', N'3.'),
  (7, N'⒋', N'4.'),
  (7, N'⒌', N'5.'),
  (7, N'⒍', N'6.'),
  (7, N'⒎', N'7.'),
  (7, N'⒏', N'8.'),
  (7, N'⒐', N'9.'),
  (7, N'⒑', N'10.'),
  (7, N'⒒', N'11.'),
  (7, N'⒓', N'12.'),
  (7, N'⒔', N'13.'),
  (7, N'⒕', N'14.'),
  (7, N'⒖', N'15.'),
  (7, N'⒗', N'16.'),
  (7, N'⒘', N'17.'),
  (7, N'⒙', N'18.'),
  (7, N'⒚', N'19.'),
  (7, N'⒛', N'20.'),
  (7, N'⒜', N'(a)'),
  (7, N'⒝', N'(b)'),
  (7, N'⒞', N'(c)'),
  (7, N'⒟', N'(d)'),
  (7, N'⒠', N'(e)'),
  (7, N'⒡', N'(f)'),
  (7, N'⒢', N'(g)'),
  (7, N'⒣', N'(h)'),
  (7, N'⒤', N'(i)'),
  (7, N'⒥', N'(j)'),
  (7, N'⒦', N'(k)'),
  (7, N'⒧', N'(l)'),
  (7, N'⒨', N'(m)'),
  (7, N'⒩', N'(n)'),
  (7, N'⒪', N'(o)'),
  (7, N'⒫', N'(p)'),
  (7, N'⒬', N'(q)'),
  (7, N'⒭', N'(r)'),
  (7, N'⒮', N'(s)'),
  (7, N'⒯', N'(t)'),
  (7, N'⒰', N'(u)'),
  (7, N'⒱', N'(v)'),
  (7, N'⒲', N'(w)'),
  (7, N'⒳', N'(x)'),
  (7, N'⒴', N'(y)'),
  (7, N'⒵', N'(z)'),
  (7, N'Ⓐ', N'A'),
  (7, N'Ⓑ', N'B'),
  (7, N'Ⓒ', N'C'),
  (7, N'Ⓓ', N'D'),
  (7, N'Ⓔ', N'E'),
  (7, N'Ⓕ', N'F'),
  (7, N'Ⓖ', N'G'),
  (7, N'Ⓗ', N'H'),
  (7, N'Ⓘ', N'I'),
  (7, N'Ⓙ', N'J'),
  (7, N'Ⓚ', N'K'),
  (7, N'Ⓛ', N'L'),
  (7, N'Ⓜ', N'M'),
  (7, N'Ⓝ', N'N'),
  (7, N'Ⓞ', N'O'),
  (7, N'Ⓟ', N'P'),
  (7, N'Ⓠ', N'Q'),
  (7, N'Ⓡ', N'R'),
  (7, N'Ⓢ', N'S'),
  (7, N'Ⓣ', N'T'),
  (7, N'Ⓤ', N'U'),
  (7, N'Ⓥ', N'V'),
  (7, N'Ⓦ', N'W'),
  (7, N'Ⓧ', N'X'),
  (7, N'Ⓨ', N'Y'),
  (7, N'Ⓩ', N'Z'),
  (7, N'ⓐ', N'a'),
  (7, N'ⓑ', N'b'),
  (7, N'ⓒ', N'c'),
  (7, N'ⓓ', N'd'),
  (7, N'ⓔ', N'e'),
  (7, N'ⓕ', N'f'),
  (7, N'ⓖ', N'g'),
  (7, N'ⓗ', N'h'),
  (7, N'ⓘ', N'i'),
  (7, N'ⓙ', N'j'),
  (7, N'ⓚ', N'k'),
  (7, N'ⓛ', N'l'),
  (7, N'ⓜ', N'm'),
  (7, N'ⓝ', N'n'),
  (7, N'ⓞ', N'o'),
  (7, N'ⓟ', N'p'),
  (7, N'ⓠ', N'q'),
  (7, N'ⓡ', N'r'),
  (7, N'ⓢ', N's'),
  (7, N'ⓣ', N't'),
  (7, N'ⓤ', N'u'),
  (7, N'ⓥ', N'v'),
  (7, N'ⓦ', N'w'),
  (7, N'ⓧ', N'x'),
  (7, N'ⓨ', N'y'),
  (7, N'ⓩ', N'z'),
  (7, N'⓪', N'0'),
  (7, N'⺟', N'母'),
  (7, N'⻳', N'龟'),
  (7, N'⼀', N'一'),
  (7, N'⼁', N'丨'),
  (7, N'⼂', N'丶'),
  (7, N'⼃', N'丿'),
  (7, N'⼄', N'乙'),
  (7, N'⼅', N'亅'),
  (7, N'⼆', N'二'),
  (7, N'⼇', N'亠'),
  (7, N'⼈', N'人'),
  (7, N'⼉', N'儿'),
  (7, N'⼊', N'入'),
  (7, N'⼋', N'八'),
  (7, N'⼌', N'冂'),
  (7, N'⼍', N'冖'),
  (7, N'⼎', N'冫'),
  (7, N'⼏', N'几'),
  (7, N'⼐', N'凵'),
  (7, N'⼑', N'刀'),
  (7, N'⼒', N'力'),
  (7, N'⼓', N'勹'),
  (7, N'⼔', N'匕'),
  (7, N'⼕', N'匚'),
  (7, N'⼖', N'匸'),
  (7, N'⼗', N'十'),
  (7, N'⼘', N'卜'),
  (7, N'⼙', N'卩'),
  (7, N'⼚', N'厂'),
  (7, N'⼛', N'厶'),
  (7, N'⼜', N'又'),
  (7, N'⼝', N'口'),
  (7, N'⼞', N'囗'),
  (7, N'⼟', N'土'),
  (7, N'⼠', N'士'),
  (7, N'⼡', N'夂'),
  (7, N'⼢', N'夊'),
  (7, N'⼣', N'夕'),
  (7, N'⼤', N'大'),
  (7, N'⼥', N'女'),
  (7, N'⼦', N'子'),
  (7, N'⼧', N'宀'),
  (7, N'⼨', N'寸'),
  (7, N'⼩', N'小'),
  (7, N'⼪', N'尢'),
  (7, N'⼫', N'尸'),
  (7, N'⼬', N'屮'),
  (7, N'⼭', N'山'),
  (7, N'⼮', N'巛'),
  (7, N'⼯', N'工'),
  (7, N'⼰', N'己'),
  (7, N'⼱', N'巾'),
  (7, N'⼲', N'干'),
  (7, N'⼳', N'幺'),
  (7, N'⼴', N'广'),
  (7, N'⼵', N'廴'),
  (7, N'⼶', N'廾'),
  (7, N'⼷', N'弋'),
  (7, N'⼸', N'弓'),
  (7, N'⼹', N'彐'),
  (7, N'⼺', N'彡'),
  (7, N'⼻', N'彳'),
  (7, N'⼼', N'心'),
  (7, N'⼽', N'戈'),
  (7, N'⼾', N'戶'),
  (7, N'⼿', N'手'),
  (7, N'⽀', N'支'),
  (7, N'⽁', N'攴'),
  (7, N'⽂', N'文'),
  (7, N'⽃', N'斗'),
  (7, N'⽄', N'斤'),
  (7, N'⽅', N'方'),
  (7, N'⽆', N'无'),
  (7, N'⽇', N'日'),
  (7, N'⽈', N'曰'),
  (7, N'⽉', N'月'),
  (7, N'⽊', N'木'),
  (7, N'⽋', N'欠'),
  (7, N'⽌', N'止'),
  (7, N'⽍', N'歹'),
  (7, N'⽎', N'殳'),
  (7, N'⽏', N'毋'),
  (7, N'⽐', N'比'),
  (7, N'⽑', N'毛'),
  (7, N'⽒', N'氏'),
  (7, N'⽓', N'气'),
  (7, N'⽔', N'水'),
  (7, N'⽕', N'火'),
  (7, N'⽖', N'爪'),
  (7, N'⽗', N'父'),
  (7, N'⽘', N'爻'),
  (7, N'⽙', N'爿'),
  (7, N'⽚', N'片');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'⽛', N'牙'),
  (7, N'⽜', N'牛'),
  (7, N'⽝', N'犬'),
  (7, N'⽞', N'玄'),
  (7, N'⽟', N'玉'),
  (7, N'⽠', N'瓜'),
  (7, N'⽡', N'瓦'),
  (7, N'⽢', N'甘'),
  (7, N'⽣', N'生'),
  (7, N'⽤', N'用'),
  (7, N'⽥', N'田'),
  (7, N'⽦', N'疋'),
  (7, N'⽧', N'疒'),
  (7, N'⽨', N'癶'),
  (7, N'⽩', N'白'),
  (7, N'⽪', N'皮'),
  (7, N'⽫', N'皿'),
  (7, N'⽬', N'目'),
  (7, N'⽭', N'矛'),
  (7, N'⽮', N'矢'),
  (7, N'⽯', N'石'),
  (7, N'⽰', N'示'),
  (7, N'⽱', N'禸'),
  (7, N'⽲', N'禾'),
  (7, N'⽳', N'穴'),
  (7, N'⽴', N'立'),
  (7, N'⽵', N'竹'),
  (7, N'⽶', N'米'),
  (7, N'⽷', N'糸'),
  (7, N'⽸', N'缶'),
  (7, N'⽹', N'网'),
  (7, N'⽺', N'羊'),
  (7, N'⽻', N'羽'),
  (7, N'⽼', N'老'),
  (7, N'⽽', N'而'),
  (7, N'⽾', N'耒'),
  (7, N'⽿', N'耳'),
  (7, N'⾀', N'聿'),
  (7, N'⾁', N'肉'),
  (7, N'⾂', N'臣'),
  (7, N'⾃', N'自'),
  (7, N'⾄', N'至'),
  (7, N'⾅', N'臼'),
  (7, N'⾆', N'舌'),
  (7, N'⾇', N'舛'),
  (7, N'⾈', N'舟'),
  (7, N'⾉', N'艮'),
  (7, N'⾊', N'色'),
  (7, N'⾋', N'艸'),
  (7, N'⾌', N'虍'),
  (7, N'⾍', N'虫'),
  (7, N'⾎', N'血'),
  (7, N'⾏', N'行'),
  (7, N'⾐', N'衣'),
  (7, N'⾑', N'襾'),
  (7, N'⾒', N'見'),
  (7, N'⾓', N'角'),
  (7, N'⾔', N'言'),
  (7, N'⾕', N'谷'),
  (7, N'⾖', N'豆'),
  (7, N'⾗', N'豕'),
  (7, N'⾘', N'豸'),
  (7, N'⾙', N'貝'),
  (7, N'⾚', N'赤'),
  (7, N'⾛', N'走'),
  (7, N'⾜', N'足'),
  (7, N'⾝', N'身'),
  (7, N'⾞', N'車'),
  (7, N'⾟', N'辛'),
  (7, N'⾠', N'辰'),
  (7, N'⾡', N'辵'),
  (7, N'⾢', N'邑'),
  (7, N'⾣', N'酉'),
  (7, N'⾤', N'釆'),
  (7, N'⾥', N'里'),
  (7, N'⾦', N'金'),
  (7, N'⾧', N'長'),
  (7, N'⾨', N'門'),
  (7, N'⾩', N'阜'),
  (7, N'⾪', N'隶'),
  (7, N'⾫', N'隹'),
  (7, N'⾬', N'雨'),
  (7, N'⾭', N'靑'),
  (7, N'⾮', N'非'),
  (7, N'⾯', N'面'),
  (7, N'⾰', N'革'),
  (7, N'⾱', N'韋'),
  (7, N'⾲', N'韭'),
  (7, N'⾳', N'音'),
  (7, N'⾴', N'頁'),
  (7, N'⾵', N'風'),
  (7, N'⾶', N'飛'),
  (7, N'⾷', N'食'),
  (7, N'⾸', N'首'),
  (7, N'⾹', N'香'),
  (7, N'⾺', N'馬'),
  (7, N'⾻', N'骨'),
  (7, N'⾼', N'高'),
  (7, N'⾽', N'髟'),
  (7, N'⾾', N'鬥'),
  (7, N'⾿', N'鬯'),
  (7, N'⿀', N'鬲'),
  (7, N'⿁', N'鬼'),
  (7, N'⿂', N'魚'),
  (7, N'⿃', N'鳥'),
  (7, N'⿄', N'鹵'),
  (7, N'⿅', N'鹿'),
  (7, N'⿆', N'麦'),
  (7, N'⿇', N'麻'),
  (7, N'⿈', N'黄'),
  (7, N'⿉', N'黍'),
  (7, N'⿊', N'黒'),
  (7, N'⿋', N'黹'),
  (7, N'⿌', N'黽'),
  (7, N'⿍', N'鼎'),
  (7, N'⿎', N'鼓'),
  (7, N'⿏', N'鼠'),
  (7, N'⿐', N'鼻'),
  (7, N'⿑', N'斉'),
  (7, N'⿒', N'歯'),
  (7, N'⿓', N'竜'),
  (7, N'⿔', N'亀'),
  (7, N'⿕', N'龠'),
  (7, NCHAR(12288), N' '),
  (7, N'〶', N'〒'),
  (7, N'〸', N'十'),
  (7, N'〹', N'卄'),
  (7, N'〺', N'卅'),
  (7, N'㈠', N'(一)'),
  (7, N'㈡', N'(二)'),
  (7, N'㈢', N'(三)'),
  (7, N'㈣', N'(四)'),
  (7, N'㈤', N'(五)'),
  (7, N'㈥', N'(六)'),
  (7, N'㈦', N'(七)'),
  (7, N'㈧', N'(八)'),
  (7, N'㈨', N'(九)'),
  (7, N'㈩', N'(十)'),
  (7, N'㈪', N'(月)'),
  (7, N'㈫', N'(火)'),
  (7, N'㈬', N'(水)'),
  (7, N'㈭', N'(木)'),
  (7, N'㈮', N'(金)'),
  (7, N'㈯', N'(土)'),
  (7, N'㈰', N'(日)'),
  (7, N'㈱', N'(株)'),
  (7, N'㈲', N'(有)'),
  (7, N'㈳', N'(社)'),
  (7, N'㈴', N'(名)'),
  (7, N'㈵', N'(特)'),
  (7, N'㈶', N'(財)'),
  (7, N'㈷', N'(祝)'),
  (7, N'㈸', N'(労)'),
  (7, N'㈹', N'(代)'),
  (7, N'㈺', N'(呼)'),
  (7, N'㈻', N'(学)'),
  (7, N'㈼', N'(監)'),
  (7, N'㈽', N'(企)'),
  (7, N'㈾', N'(資)'),
  (7, N'㈿', N'(協)'),
  (7, N'㉀', N'(祭)'),
  (7, N'㉁', N'(休)'),
  (7, N'㉂', N'(自)'),
  (7, N'㉃', N'(至)'),
  (7, N'㉄', N'問'),
  (7, N'㉅', N'幼'),
  (7, N'㉆', N'文'),
  (7, N'㉇', N'箏'),
  (7, N'㉐', N'PTE'),
  (7, N'㉑', N'21'),
  (7, N'㉒', N'22'),
  (7, N'㉓', N'23'),
  (7, N'㉔', N'24'),
  (7, N'㉕', N'25'),
  (7, N'㉖', N'26'),
  (7, N'㉗', N'27'),
  (7, N'㉘', N'28'),
  (7, N'㉙', N'29'),
  (7, N'㉚', N'30'),
  (7, N'㉛', N'31'),
  (7, N'㉜', N'32'),
  (7, N'㉝', N'33'),
  (7, N'㉞', N'34'),
  (7, N'㉟', N'35'),
  (7, N'㊀', N'一'),
  (7, N'㊁', N'二'),
  (7, N'㊂', N'三'),
  (7, N'㊃', N'四'),
  (7, N'㊄', N'五'),
  (7, N'㊅', N'六'),
  (7, N'㊆', N'七'),
  (7, N'㊇', N'八'),
  (7, N'㊈', N'九'),
  (7, N'㊉', N'十'),
  (7, N'㊊', N'月'),
  (7, N'㊋', N'火'),
  (7, N'㊌', N'水'),
  (7, N'㊍', N'木'),
  (7, N'㊎', N'金'),
  (7, N'㊏', N'土');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'㊐', N'日'),
  (7, N'㊑', N'株'),
  (7, N'㊒', N'有'),
  (7, N'㊓', N'社'),
  (7, N'㊔', N'名'),
  (7, N'㊕', N'特'),
  (7, N'㊖', N'財'),
  (7, N'㊗', N'祝'),
  (7, N'㊘', N'労'),
  (7, N'㊙', N'秘'),
  (7, N'㊚', N'男'),
  (7, N'㊛', N'女'),
  (7, N'㊜', N'適'),
  (7, N'㊝', N'優'),
  (7, N'㊞', N'印'),
  (7, N'㊟', N'注'),
  (7, N'㊠', N'項'),
  (7, N'㊡', N'休'),
  (7, N'㊢', N'写'),
  (7, N'㊣', N'正'),
  (7, N'㊤', N'上'),
  (7, N'㊥', N'中'),
  (7, N'㊦', N'下'),
  (7, N'㊧', N'左'),
  (7, N'㊨', N'右'),
  (7, N'㊩', N'医'),
  (7, N'㊪', N'宗'),
  (7, N'㊫', N'学'),
  (7, N'㊬', N'監'),
  (7, N'㊭', N'企'),
  (7, N'㊮', N'資'),
  (7, N'㊯', N'協'),
  (7, N'㊰', N'夜'),
  (7, N'㊱', N'36'),
  (7, N'㊲', N'37'),
  (7, N'㊳', N'38'),
  (7, N'㊴', N'39'),
  (7, N'㊵', N'40'),
  (7, N'㊶', N'41'),
  (7, N'㊷', N'42'),
  (7, N'㊸', N'43'),
  (7, N'㊹', N'44'),
  (7, N'㊺', N'45'),
  (7, N'㊻', N'46'),
  (7, N'㊼', N'47'),
  (7, N'㊽', N'48'),
  (7, N'㊾', N'49'),
  (7, N'㊿', N'50'),
  (7, N'㋀', N'1月'),
  (7, N'㋁', N'2月'),
  (7, N'㋂', N'3月'),
  (7, N'㋃', N'4月'),
  (7, N'㋄', N'5月'),
  (7, N'㋅', N'6月'),
  (7, N'㋆', N'7月'),
  (7, N'㋇', N'8月'),
  (7, N'㋈', N'9月'),
  (7, N'㋉', N'10月'),
  (7, N'㋊', N'11月'),
  (7, N'㋋', N'12月'),
  (7, N'㋌', N'Hg'),
  (7, N'㋍', N'erg'),
  (7, N'㋎', N'eV'),
  (7, N'㋏', N'LTD'),
  (7, N'㋐', N'ア'),
  (7, N'㋑', N'イ'),
  (7, N'㋒', N'ウ'),
  (7, N'㋓', N'エ'),
  (7, N'㋔', N'オ'),
  (7, N'㋕', N'カ'),
  (7, N'㋖', N'キ'),
  (7, N'㋗', N'ク'),
  (7, N'㋘', N'ケ'),
  (7, N'㋙', N'コ'),
  (7, N'㋚', N'サ'),
  (7, N'㋛', N'シ'),
  (7, N'㋜', N'ス'),
  (7, N'㋝', N'セ'),
  (7, N'㋞', N'ソ'),
  (7, N'㋟', N'タ'),
  (7, N'㋠', N'チ'),
  (7, N'㋡', N'ツ'),
  (7, N'㋢', N'テ'),
  (7, N'㋣', N'ト'),
  (7, N'㋤', N'ナ'),
  (7, N'㋥', N'ニ'),
  (7, N'㋦', N'ヌ'),
  (7, N'㋧', N'ネ'),
  (7, N'㋨', N'ノ'),
  (7, N'㋩', N'ハ'),
  (7, N'㋪', N'ヒ'),
  (7, N'㋫', N'フ'),
  (7, N'㋬', N'ヘ'),
  (7, N'㋭', N'ホ'),
  (7, N'㋮', N'マ'),
  (7, N'㋯', N'ミ'),
  (7, N'㋰', N'ム'),
  (7, N'㋱', N'メ'),
  (7, N'㋲', N'モ'),
  (7, N'㋳', N'ヤ'),
  (7, N'㋴', N'ユ'),
  (7, N'㋵', N'ヨ'),
  (7, N'㋶', N'ラ'),
  (7, N'㋷', N'リ'),
  (7, N'㋸', N'ル'),
  (7, N'㋹', N'レ'),
  (7, N'㋺', N'ロ'),
  (7, N'㋻', N'ワ'),
  (7, N'㋼', N'ヰ'),
  (7, N'㋽', N'ヱ'),
  (7, N'㋾', N'ヲ'),
  (7, N'㋿', N'令和'),
  (7, N'㌀', N'アパート'),
  (7, N'㌁', N'アルファ'),
  (7, N'㌂', N'アンペア'),
  (7, N'㌃', N'アール'),
  (7, N'㌄', N'イニング'),
  (7, N'㌅', N'インチ'),
  (7, N'㌆', N'ウォン'),
  (7, N'㌇', N'エスクード'),
  (7, N'㌈', N'エーカー'),
  (7, N'㌉', N'オンス'),
  (7, N'㌊', N'オーム'),
  (7, N'㌋', N'カイリ'),
  (7, N'㌌', N'カラット'),
  (7, N'㌍', N'カロリー'),
  (7, N'㌎', N'ガロン'),
  (7, N'㌏', N'ガンマ'),
  (7, N'㌐', N'ギガ'),
  (7, N'㌑', N'ギニー'),
  (7, N'㌒', N'キュリー'),
  (7, N'㌓', N'ギルダー'),
  (7, N'㌔', N'キロ'),
  (7, N'㌕', N'キログラム'),
  (7, N'㌖', N'キロメートル'),
  (7, N'㌗', N'キロワット'),
  (7, N'㌘', N'グラム'),
  (7, N'㌙', N'グラムトン'),
  (7, N'㌚', N'クルゼイロ'),
  (7, N'㌛', N'クローネ'),
  (7, N'㌜', N'ケース'),
  (7, N'㌝', N'コルナ'),
  (7, N'㌞', N'コーポ'),
  (7, N'㌟', N'サイクル'),
  (7, N'㌠', N'サンチーム'),
  (7, N'㌡', N'シリング'),
  (7, N'㌢', N'センチ'),
  (7, N'㌣', N'セント'),
  (7, N'㌤', N'ダース'),
  (7, N'㌥', N'デシ'),
  (7, N'㌦', N'ドル'),
  (7, N'㌧', N'トン'),
  (7, N'㌨', N'ナノ'),
  (7, N'㌩', N'ノット'),
  (7, N'㌪', N'ハイツ'),
  (7, N'㌫', N'パーセント'),
  (7, N'㌬', N'パーツ'),
  (7, N'㌭', N'バーレル'),
  (7, N'㌮', N'ピアストル'),
  (7, N'㌯', N'ピクル'),
  (7, N'㌰', N'ピコ'),
  (7, N'㌱', N'ビル'),
  (7, N'㌲', N'ファラッド'),
  (7, N'㌳', N'フィート'),
  (7, N'㌴', N'ブッシェル'),
  (7, N'㌵', N'フラン'),
  (7, N'㌶', N'ヘクタール'),
  (7, N'㌷', N'ペソ'),
  (7, N'㌸', N'ペニヒ'),
  (7, N'㌹', N'ヘルツ'),
  (7, N'㌺', N'ペンス'),
  (7, N'㌻', N'ページ'),
  (7, N'㌼', N'ベータ'),
  (7, N'㌽', N'ポイント'),
  (7, N'㌾', N'ボルト'),
  (7, N'㌿', N'ホン'),
  (7, N'㍀', N'ポンド'),
  (7, N'㍁', N'ホール'),
  (7, N'㍂', N'ホーン'),
  (7, N'㍃', N'マイクロ'),
  (7, N'㍄', N'マイル'),
  (7, N'㍅', N'マッハ'),
  (7, N'㍆', N'マルク'),
  (7, N'㍇', N'マンション'),
  (7, N'㍈', N'ミクロン'),
  (7, N'㍉', N'ミリ'),
  (7, N'㍊', N'ミリバール'),
  (7, N'㍋', N'メガ'),
  (7, N'㍌', N'メガトン'),
  (7, N'㍍', N'メートル'),
  (7, N'㍎', N'ヤード'),
  (7, N'㍏', N'ヤール'),
  (7, N'㍐', N'ユアン'),
  (7, N'㍑', N'リットル'),
  (7, N'㍒', N'リラ'),
  (7, N'㍓', N'ルピー'),
  (7, N'㍔', N'ルーブル'),
  (7, N'㍕', N'レム'),
  (7, N'㍖', N'レントゲン'),
  (7, N'㍗', N'ワット');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'㍘', N'0点'),
  (7, N'㍙', N'1点'),
  (7, N'㍚', N'2点'),
  (7, N'㍛', N'3点'),
  (7, N'㍜', N'4点'),
  (7, N'㍝', N'5点'),
  (7, N'㍞', N'6点'),
  (7, N'㍟', N'7点'),
  (7, N'㍠', N'8点'),
  (7, N'㍡', N'9点'),
  (7, N'㍢', N'10点'),
  (7, N'㍣', N'11点'),
  (7, N'㍤', N'12点'),
  (7, N'㍥', N'13点'),
  (7, N'㍦', N'14点'),
  (7, N'㍧', N'15点'),
  (7, N'㍨', N'16点'),
  (7, N'㍩', N'17点'),
  (7, N'㍪', N'18点'),
  (7, N'㍫', N'19点'),
  (7, N'㍬', N'20点'),
  (7, N'㍭', N'21点'),
  (7, N'㍮', N'22点'),
  (7, N'㍯', N'23点'),
  (7, N'㍰', N'24点'),
  (7, N'㍱', N'hPa'),
  (7, N'㍲', N'da'),
  (7, N'㍳', N'AU'),
  (7, N'㍴', N'bar'),
  (7, N'㍵', N'oV'),
  (7, N'㍶', N'pc'),
  (7, N'㍷', N'dm'),
  (7, N'㍸', N'dm2'),
  (7, N'㍹', N'dm3'),
  (7, N'㍺', N'IU'),
  (7, N'㍻', N'平成'),
  (7, N'㍼', N'昭和'),
  (7, N'㍽', N'大正'),
  (7, N'㍾', N'明治'),
  (7, N'㍿', N'株式会社'),
  (7, N'㎀', N'pA'),
  (7, N'㎁', N'nA'),
  (7, N'㎂', N'μA'),
  (7, N'㎃', N'mA'),
  (7, N'㎄', N'kA'),
  (7, N'㎅', N'KB'),
  (7, N'㎆', N'MB'),
  (7, N'㎇', N'GB'),
  (7, N'㎈', N'cal'),
  (7, N'㎉', N'kcal'),
  (7, N'㎊', N'pF'),
  (7, N'㎋', N'nF'),
  (7, N'㎌', N'μF'),
  (7, N'㎍', N'μg'),
  (7, N'㎎', N'mg'),
  (7, N'㎏', N'kg'),
  (7, N'㎐', N'Hz'),
  (7, N'㎑', N'kHz'),
  (7, N'㎒', N'MHz'),
  (7, N'㎓', N'GHz'),
  (7, N'㎔', N'THz'),
  (7, N'㎕', N'μℓ'),
  (7, N'㎖', N'mℓ'),
  (7, N'㎗', N'dℓ'),
  (7, N'㎘', N'kℓ'),
  (7, N'㎙', N'fm'),
  (7, N'㎚', N'nm'),
  (7, N'㎛', N'μm'),
  (7, N'㎜', N'mm'),
  (7, N'㎝', N'cm'),
  (7, N'㎞', N'km'),
  (7, N'㎟', N'mm2'),
  (7, N'㎠', N'cm2'),
  (7, N'㎡', N'm2'),
  (7, N'㎢', N'km2'),
  (7, N'㎣', N'mm3'),
  (7, N'㎤', N'cm3'),
  (7, N'㎥', N'm3'),
  (7, N'㎦', N'km3'),
  (7, N'㎧', N'm∕s'),
  (7, N'㎨', N'm∕s2'),
  (7, N'㎩', N'Pa'),
  (7, N'㎪', N'kPa'),
  (7, N'㎫', N'MPa'),
  (7, N'㎬', N'GPa'),
  (7, N'㎭', N'rad'),
  (7, N'㎮', N'rad∕s'),
  (7, N'㎯', N'rad∕s2'),
  (7, N'㎰', N'ps'),
  (7, N'㎱', N'ns'),
  (7, N'㎲', N'μs'),
  (7, N'㎳', N'ms'),
  (7, N'㎴', N'pV'),
  (7, N'㎵', N'nV'),
  (7, N'㎶', N'μV'),
  (7, N'㎷', N'mV'),
  (7, N'㎸', N'kV'),
  (7, N'㎹', N'MV'),
  (7, N'㎺', N'pW'),
  (7, N'㎻', N'nW'),
  (7, N'㎼', N'μW'),
  (7, N'㎽', N'mW'),
  (7, N'㎾', N'kW'),
  (7, N'㎿', N'MW'),
  (7, N'㏀', N'kΩ'),
  (7, N'㏁', N'MΩ'),
  (7, N'㏂', N'a.m.'),
  (7, N'㏃', N'Bq'),
  (7, N'㏄', N'cc'),
  (7, N'㏅', N'cd'),
  (7, N'㏆', N'C∕kg'),
  (7, N'㏇', N'Co.'),
  (7, N'㏈', N'dB'),
  (7, N'㏉', N'Gy'),
  (7, N'㏊', N'ha'),
  (7, N'㏋', N'HP'),
  (7, N'㏌', N'in'),
  (7, N'㏍', N'KK'),
  (7, N'㏎', N'KM'),
  (7, N'㏏', N'kt'),
  (7, N'㏐', N'lm'),
  (7, N'㏑', N'ln'),
  (7, N'㏒', N'log'),
  (7, N'㏓', N'lx'),
  (7, N'㏔', N'mb'),
  (7, N'㏕', N'mil'),
  (7, N'㏖', N'mol'),
  (7, N'㏗', N'PH'),
  (7, N'㏘', N'p.m.'),
  (7, N'㏙', N'PPM'),
  (7, N'㏚', N'PR'),
  (7, N'㏛', N'sr'),
  (7, N'㏜', N'Sv'),
  (7, N'㏝', N'Wb'),
  (7, N'㏞', N'V∕m'),
  (7, N'㏟', N'A∕m'),
  (7, N'㏠', N'1日'),
  (7, N'㏡', N'2日'),
  (7, N'㏢', N'3日'),
  (7, N'㏣', N'4日'),
  (7, N'㏤', N'5日'),
  (7, N'㏥', N'6日'),
  (7, N'㏦', N'7日'),
  (7, N'㏧', N'8日'),
  (7, N'㏨', N'9日'),
  (7, N'㏩', N'10日'),
  (7, N'㏪', N'11日'),
  (7, N'㏫', N'12日'),
  (7, N'㏬', N'13日'),
  (7, N'㏭', N'14日'),
  (7, N'㏮', N'15日'),
  (7, N'㏯', N'16日'),
  (7, N'㏰', N'17日'),
  (7, N'㏱', N'18日'),
  (7, N'㏲', N'19日'),
  (7, N'㏳', N'20日'),
  (7, N'㏴', N'21日'),
  (7, N'㏵', N'22日'),
  (7, N'㏶', N'23日'),
  (7, N'㏷', N'24日'),
  (7, N'㏸', N'25日'),
  (7, N'㏹', N'26日'),
  (7, N'㏺', N'27日'),
  (7, N'㏻', N'28日'),
  (7, N'㏼', N'29日'),
  (7, N'㏽', N'30日'),
  (7, N'㏾', N'31日'),
  (7, N'㏿', N'gal'),
  (7, N'乘', N'乗'),
  (7, N'亂', N'乱'),
  (7, N'亞', N'亜'),
  (7, N'佛', N'仏'),
  (7, N'來', N'来'),
  (7, N'倂', N'併'),
  (7, N'假', N'仮'),
  (7, N'傳', N'伝'),
  (7, N'僞', N'偽'),
  (7, N'價', N'価'),
  (7, N'儉', N'倹'),
  (7, N'兒', N'児'),
  (7, N'兩', N'両'),
  (7, N'冨', N'富'),
  (7, N'剩', N'剰'),
  (7, N'劍', N'剣'),
  (7, N'劑', N'剤'),
  (7, N'勞', N'労'),
  (7, N'勳', N'勲'),
  (7, N'勵', N'励'),
  (7, N'勸', N'勧'),
  (7, N'區', N'区'),
  (7, N'卷', N'巻'),
  (7, N'卽', N'即'),
  (7, N'參', N'参'),
  (7, N'單', N'単'),
  (7, N'嚴', N'厳'),
  (7, N'囑', N'嘱'),
  (7, N'圈', N'圏'),
  (7, N'國', N'国'),
  (7, N'圍', N'囲'),
  (7, N'圓', N'円');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'圖', N'図'),
  (7, N'團', N'団'),
  (7, N'埜', N'野'),
  (7, N'增', N'増'),
  (7, N'墮', N'堕'),
  (7, N'壓', N'圧'),
  (7, N'壘', N'塁'),
  (7, N'壞', N'壊'),
  (7, N'壤', N'壌'),
  (7, N'壯', N'壮'),
  (7, N'壹', N'壱'),
  (7, N'壽', N'寿'),
  (7, N'奧', N'奥'),
  (7, N'奬', N'奨'),
  (7, N'孃', N'嬢'),
  (7, N'學', N'学'),
  (7, N'寢', N'寝'),
  (7, N'實', N'実'),
  (7, N'寫', N'写'),
  (7, N'寬', N'寛'),
  (7, N'寶', N'宝'),
  (7, N'將', N'将'),
  (7, N'專', N'専'),
  (7, N'對', N'対'),
  (7, N'屆', N'届'),
  (7, N'屬', N'属'),
  (7, N'峯', N'峰'),
  (7, N'峽', N'峡'),
  (7, N'嵜', N'崎'),
  (7, N'嶋', N'島'),
  (7, N'嶌', N'島'),
  (7, N'嶽', N'岳'),
  (7, N'巢', N'巣'),
  (7, N'帶', N'帯'),
  (7, N'廢', N'廃'),
  (7, N'廣', N'広'),
  (7, N'廳', N'庁'),
  (7, N'彈', N'弾'),
  (7, N'彌', N'弥'),
  (7, N'彥', N'彦'),
  (7, N'徑', N'径'),
  (7, N'從', N'従'),
  (7, N'徵', N'徴'),
  (7, N'德', N'徳'),
  (7, N'恆', N'恒'),
  (7, N'惠', N'恵'),
  (7, N'惡', N'悪'),
  (7, N'惱', N'悩'),
  (7, N'愼', N'慎'),
  (7, N'慘', N'惨'),
  (7, N'應', N'応'),
  (7, N'懷', N'懐'),
  (7, N'戀', N'恋'),
  (7, N'戰', N'戦'),
  (7, N'戲', N'戯'),
  (7, N'戾', N'戻'),
  (7, N'拂', N'払'),
  (7, N'拔', N'抜'),
  (7, N'拜', N'拝'),
  (7, N'挾', N'挟'),
  (7, N'插', N'挿'),
  (7, N'揭', N'掲'),
  (7, N'搖', N'揺'),
  (7, N'搜', N'捜'),
  (7, N'擇', N'択'),
  (7, N'擊', N'撃'),
  (7, N'擔', N'担'),
  (7, N'據', N'拠'),
  (7, N'擧', N'挙'),
  (7, N'擴', N'拡'),
  (7, N'攝', N'摂'),
  (7, N'收', N'収'),
  (7, N'效', N'効'),
  (7, N'敍', N'叙'),
  (7, N'敕', N'勅'),
  (7, N'數', N'数'),
  (7, N'斷', N'断'),
  (7, N'晚', N'晩'),
  (7, N'晝', N'昼'),
  (7, N'曆', N'暦'),
  (7, N'曉', N'暁'),
  (7, N'曾', N'曽'),
  (7, N'會', N'会'),
  (7, N'栁', N'柳'),
  (7, N'條', N'条'),
  (7, N'棧', N'桟'),
  (7, N'榮', N'栄'),
  (7, N'槪', N'概'),
  (7, N'樂', N'楽'),
  (7, N'樓', N'楼'),
  (7, N'樞', N'枢'),
  (7, N'樣', N'様'),
  (7, N'橫', N'横'),
  (7, N'檢', N'検'),
  (7, N'櫻', N'桜'),
  (7, N'權', N'権'),
  (7, N'歐', N'欧'),
  (7, N'歡', N'歓'),
  (7, N'步', N'歩'),
  (7, N'歷', N'歴'),
  (7, N'歸', N'帰'),
  (7, N'殘', N'残'),
  (7, N'殼', N'殻'),
  (7, N'毆', N'殴'),
  (7, N'每', N'毎'),
  (7, N'氣', N'気'),
  (7, N'涉', N'渉'),
  (7, N'淚', N'涙'),
  (7, N'淨', N'浄'),
  (7, N'淺', N'浅'),
  (7, N'渴', N'渇'),
  (7, N'溪', N'渓'),
  (7, N'溫', N'温'),
  (7, N'滯', N'滞'),
  (7, N'滿', N'満'),
  (7, N'潛', N'潜'),
  (7, N'澁', N'渋'),
  (7, N'澤', N'沢'),
  (7, N'濕', N'湿'),
  (7, N'濟', N'済'),
  (7, N'濱', N'浜'),
  (7, N'濵', N'浜'),
  (7, N'瀧', N'滝'),
  (7, N'瀨', N'瀬'),
  (7, N'灣', N'湾'),
  (7, N'燈', N'灯'),
  (7, N'燒', N'焼'),
  (7, N'營', N'営'),
  (7, N'爐', N'炉'),
  (7, N'爭', N'争'),
  (7, N'爲', N'為'),
  (7, N'犧', N'犠'),
  (7, N'狀', N'状'),
  (7, N'狹', N'狭'),
  (7, N'獎', N'奨'),
  (7, N'獨', N'独'),
  (7, N'獵', N'猟'),
  (7, N'獸', N'獣'),
  (7, N'獻', N'献'),
  (7, N'甁', N'瓶'),
  (7, N'畫', N'画'),
  (7, N'當', N'当'),
  (7, N'疊', N'畳'),
  (7, N'瘦', N'痩'),
  (7, N'癡', N'痴'),
  (7, N'發', N'発'),
  (7, N'盃', N'杯'),
  (7, N'盜', N'盗'),
  (7, N'盡', N'尽'),
  (7, N'眞', N'真'),
  (7, N'硏', N'研'),
  (7, N'碎', N'砕'),
  (7, N'祕', N'秘'),
  (7, N'禪', N'禅'),
  (7, N'禮', N'礼'),
  (7, N'稱', N'称'),
  (7, N'稻', N'稲'),
  (7, N'穗', N'穂'),
  (7, N'穩', N'穏'),
  (7, N'竊', N'窃'),
  (7, N'竝', N'並'),
  (7, N'粹', N'粋'),
  (7, N'絲', N'糸'),
  (7, N'經', N'経'),
  (7, N'綠', N'緑'),
  (7, N'緖', N'緒'),
  (7, N'緣', N'縁'),
  (7, N'縣', N'県'),
  (7, N'縱', N'縦'),
  (7, N'總', N'総'),
  (7, N'繩', N'縄'),
  (7, N'繪', N'絵'),
  (7, N'繼', N'継'),
  (7, N'續', N'続'),
  (7, N'纖', N'繊'),
  (7, N'缺', N'欠'),
  (7, N'罐', N'缶'),
  (7, N'聲', N'声'),
  (7, N'聽', N'聴'),
  (7, N'肅', N'粛'),
  (7, N'腦', N'脳'),
  (7, N'膽', N'胆'),
  (7, N'臟', N'臓'),
  (7, N'臺', N'台'),
  (7, N'與', N'与'),
  (7, N'舊', N'旧'),
  (7, N'舘', N'館'),
  (7, N'艷', N'艶'),
  (7, N'莊', N'荘'),
  (7, N'莖', N'茎'),
  (7, N'萬', N'万'),
  (7, N'薗', N'園'),
  (7, N'薰', N'薫'),
  (7, N'藏', N'蔵'),
  (7, N'藝', N'芸'),
  (7, N'藥', N'薬'),
  (7, N'處', N'処'),
  (7, N'虛', N'虚'),
  (7, N'號', N'号'),
  (7, N'螢', N'蛍');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'蟲', N'虫'),
  (7, N'蠶', N'蚕'),
  (7, N'蠻', N'蛮'),
  (7, N'衞', N'衛'),
  (7, N'裝', N'装'),
  (7, N'襃', N'褒'),
  (7, N'覺', N'覚'),
  (7, N'覽', N'覧'),
  (7, N'觀', N'観'),
  (7, N'觸', N'触'),
  (7, N'謠', N'謡'),
  (7, N'證', N'証'),
  (7, N'譯', N'訳'),
  (7, N'譽', N'誉'),
  (7, N'讀', N'読'),
  (7, N'變', N'変'),
  (7, N'讓', N'譲'),
  (7, N'豐', N'豊'),
  (7, N'豫', N'予'),
  (7, N'貳', N'弐'),
  (7, N'賣', N'売'),
  (7, N'賴', N'頼'),
  (7, N'贊', N'賛'),
  (7, N'踐', N'践'),
  (7, N'輕', N'軽'),
  (7, N'轉', N'転'),
  (7, N'辭', N'辞'),
  (7, N'遞', N'逓'),
  (7, N'遲', N'遅'),
  (7, N'邉', N'辺'),
  (7, N'邊', N'辺'),
  (7, N'郞', N'郎'),
  (7, N'鄕', N'郷'),
  (7, N'醉', N'酔'),
  (7, N'醫', N'医'),
  (7, N'釀', N'醸'),
  (7, N'釋', N'釈'),
  (7, N'錄', N'録'),
  (7, N'錢', N'銭'),
  (7, N'鍊', N'錬'),
  (7, N'鎭', N'鎮'),
  (7, N'鐵', N'鉄'),
  (7, N'鑄', N'鋳'),
  (7, N'鑛', N'鉱'),
  (7, N'關', N'関'),
  (7, N'陷', N'陥'),
  (7, N'隨', N'随'),
  (7, N'險', N'険'),
  (7, N'隱', N'隠'),
  (7, N'雙', N'双'),
  (7, N'雜', N'雑'),
  (7, N'霸', N'覇'),
  (7, N'靈', N'霊'),
  (7, N'靜', N'静'),
  (7, N'顯', N'顕'),
  (7, N'飜', N'翻'),
  (7, N'餘', N'余'),
  (7, N'騷', N'騒'),
  (7, N'驅', N'駆'),
  (7, N'驗', N'験'),
  (7, N'驛', N'駅'),
  (7, N'髓', N'髄'),
  (7, N'體', N'体'),
  (7, N'髙', N'高'),
  (7, N'髮', N'髪'),
  (7, N'鬭', N'闘'),
  (7, N'鷄', N'鶏'),
  (7, N'鷗', N'鴎'),
  (7, N'鹽', N'塩'),
  (7, N'麥', N'麦'),
  (7, N'麵', N'麺'),
  (7, N'黃', N'黄'),
  (7, N'黑', N'黒'),
  (7, N'默', N'黙'),
  (7, N'點', N'点'),
  (7, N'黨', N'党'),
  (7, N'齊', N'斉'),
  (7, N'齋', N'斎'),
  (7, N'齒', N'歯'),
  (7, N'齡', N'齢'),
  (7, N'龍', N'竜'),
  (7, N'龜', N'亀'),
  (7, N'豈', N'豈'),
  (7, N'更', N'更'),
  (7, N'車', N'車'),
  (7, N'賈', N'賈'),
  (7, N'滑', N'滑'),
  (7, N'串', N'串'),
  (7, N'句', N'句'),
  (7, N'龜', N'亀'),
  (7, N'龜', N'亀'),
  (7, N'契', N'契'),
  (7, N'金', N'金'),
  (7, N'喇', N'喇'),
  (7, N'奈', N'奈'),
  (7, N'懶', N'懶'),
  (7, N'癩', N'癩'),
  (7, N'羅', N'羅'),
  (7, N'蘿', N'蘿'),
  (7, N'螺', N'螺'),
  (7, N'裸', N'裸'),
  (7, N'邏', N'邏'),
  (7, N'樂', N'楽'),
  (7, N'洛', N'洛'),
  (7, N'烙', N'烙'),
  (7, N'珞', N'珞'),
  (7, N'落', N'落'),
  (7, N'酪', N'酪'),
  (7, N'駱', N'駱'),
  (7, N'亂', N'乱'),
  (7, N'卵', N'卵'),
  (7, N'欄', N'欄'),
  (7, N'爛', N'爛'),
  (7, N'蘭', N'蘭'),
  (7, N'鸞', N'鸞'),
  (7, N'嵐', N'嵐'),
  (7, N'濫', N'濫'),
  (7, N'藍', N'藍'),
  (7, N'襤', N'襤'),
  (7, N'拉', N'拉'),
  (7, N'臘', N'臘'),
  (7, N'蠟', N'蠟'),
  (7, N'廊', N'廊'),
  (7, N'朗', N'朗'),
  (7, N'浪', N'浪'),
  (7, N'狼', N'狼'),
  (7, N'郎', N'郎'),
  (7, N'來', N'来'),
  (7, N'冷', N'冷'),
  (7, N'勞', N'労'),
  (7, N'擄', N'擄'),
  (7, N'櫓', N'櫓'),
  (7, N'爐', N'炉'),
  (7, N'盧', N'盧'),
  (7, N'老', N'老'),
  (7, N'蘆', N'蘆'),
  (7, N'虜', N'虜'),
  (7, N'路', N'路'),
  (7, N'露', N'露'),
  (7, N'魯', N'魯'),
  (7, N'鷺', N'鷺'),
  (7, N'碌', N'碌'),
  (7, N'祿', N'祿'),
  (7, N'綠', N'緑'),
  (7, N'菉', N'菉'),
  (7, N'錄', N'録'),
  (7, N'鹿', N'鹿'),
  (7, N'論', N'論'),
  (7, N'壟', N'壟'),
  (7, N'弄', N'弄'),
  (7, N'籠', N'籠'),
  (7, N'聾', N'聾'),
  (7, N'牢', N'牢'),
  (7, N'磊', N'磊'),
  (7, N'賂', N'賂'),
  (7, N'雷', N'雷'),
  (7, N'壘', N'塁'),
  (7, N'屢', N'屢'),
  (7, N'樓', N'楼'),
  (7, N'淚', N'涙'),
  (7, N'漏', N'漏'),
  (7, N'累', N'累'),
  (7, N'縷', N'縷'),
  (7, N'陋', N'陋'),
  (7, N'勒', N'勒'),
  (7, N'肋', N'肋'),
  (7, N'凜', N'凜'),
  (7, N'凌', N'凌'),
  (7, N'稜', N'稜'),
  (7, N'綾', N'綾'),
  (7, N'菱', N'菱'),
  (7, N'陵', N'陵'),
  (7, N'讀', N'読'),
  (7, N'拏', N'拏'),
  (7, N'樂', N'楽'),
  (7, N'諾', N'諾'),
  (7, N'丹', N'丹'),
  (7, N'寧', N'寧'),
  (7, N'怒', N'怒'),
  (7, N'率', N'率'),
  (7, N'異', N'異'),
  (7, N'北', N'北'),
  (7, N'磻', N'磻'),
  (7, N'便', N'便'),
  (7, N'復', N'復'),
  (7, N'不', N'不'),
  (7, N'泌', N'泌'),
  (7, N'數', N'数'),
  (7, N'索', N'索'),
  (7, N'參', N'参'),
  (7, N'塞', N'塞'),
  (7, N'省', N'省'),
  (7, N'葉', N'葉'),
  (7, N'說', N'說'),
  (7, N'殺', N'殺'),
  (7, N'辰', N'辰'),
  (7, N'沈', N'沈'),
  (7, N'拾', N'拾'),
  (7, N'若', N'若'),
  (7, N'掠', N'掠');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'略', N'略'),
  (7, N'亮', N'亮'),
  (7, N'兩', N'両'),
  (7, N'凉', N'凉'),
  (7, N'梁', N'梁'),
  (7, N'糧', N'糧'),
  (7, N'良', N'良'),
  (7, N'諒', N'諒'),
  (7, N'量', N'量'),
  (7, N'勵', N'励'),
  (7, N'呂', N'呂'),
  (7, N'女', N'女'),
  (7, N'廬', N'廬'),
  (7, N'旅', N'旅'),
  (7, N'濾', N'濾'),
  (7, N'礪', N'礪'),
  (7, N'閭', N'閭'),
  (7, N'驪', N'驪'),
  (7, N'麗', N'麗'),
  (7, N'黎', N'黎'),
  (7, N'力', N'力'),
  (7, N'曆', N'暦'),
  (7, N'歷', N'歴'),
  (7, N'轢', N'轢'),
  (7, N'年', N'年'),
  (7, N'憐', N'憐'),
  (7, N'戀', N'恋'),
  (7, N'撚', N'撚'),
  (7, N'漣', N'漣'),
  (7, N'煉', N'煉'),
  (7, N'璉', N'璉'),
  (7, N'秊', N'秊'),
  (7, N'練', N'練'),
  (7, N'聯', N'聯'),
  (7, N'輦', N'輦'),
  (7, N'蓮', N'蓮'),
  (7, N'連', N'連'),
  (7, N'鍊', N'錬'),
  (7, N'列', N'列'),
  (7, N'劣', N'劣'),
  (7, N'咽', N'咽'),
  (7, N'烈', N'烈'),
  (7, N'裂', N'裂'),
  (7, N'說', N'說'),
  (7, N'廉', N'廉'),
  (7, N'念', N'念'),
  (7, N'捻', N'捻'),
  (7, N'殮', N'殮'),
  (7, N'簾', N'簾'),
  (7, N'獵', N'猟'),
  (7, N'令', N'令'),
  (7, N'囹', N'囹'),
  (7, N'寧', N'寧'),
  (7, N'嶺', N'嶺'),
  (7, N'怜', N'怜'),
  (7, N'玲', N'玲'),
  (7, N'瑩', N'瑩'),
  (7, N'羚', N'羚'),
  (7, N'聆', N'聆'),
  (7, N'鈴', N'鈴'),
  (7, N'零', N'零'),
  (7, N'靈', N'霊'),
  (7, N'領', N'領'),
  (7, N'例', N'例'),
  (7, N'禮', N'礼'),
  (7, N'醴', N'醴'),
  (7, N'隸', N'隸'),
  (7, N'惡', N'悪'),
  (7, N'了', N'了'),
  (7, N'僚', N'僚'),
  (7, N'寮', N'寮'),
  (7, N'尿', N'尿'),
  (7, N'料', N'料'),
  (7, N'樂', N'楽'),
  (7, N'燎', N'燎'),
  (7, N'療', N'療'),
  (7, N'蓼', N'蓼'),
  (7, N'遼', N'遼'),
  (7, N'龍', N'竜'),
  (7, N'暈', N'暈'),
  (7, N'阮', N'阮'),
  (7, N'劉', N'劉'),
  (7, N'杻', N'杻'),
  (7, N'柳', N'柳'),
  (7, N'流', N'流'),
  (7, N'溜', N'溜'),
  (7, N'琉', N'琉'),
  (7, N'留', N'留'),
  (7, N'硫', N'硫'),
  (7, N'紐', N'紐'),
  (7, N'類', N'類'),
  (7, N'六', N'六'),
  (7, N'戮', N'戮'),
  (7, N'陸', N'陸'),
  (7, N'倫', N'倫'),
  (7, N'崙', N'崙'),
  (7, N'淪', N'淪'),
  (7, N'輪', N'輪'),
  (7, N'律', N'律'),
  (7, N'慄', N'慄'),
  (7, N'栗', N'栗'),
  (7, N'率', N'率'),
  (7, N'隆', N'隆'),
  (7, N'利', N'利'),
  (7, N'吏', N'吏'),
  (7, N'履', N'履'),
  (7, N'易', N'易'),
  (7, N'李', N'李'),
  (7, N'梨', N'梨'),
  (7, N'泥', N'泥'),
  (7, N'理', N'理'),
  (7, N'痢', N'痢'),
  (7, N'罹', N'罹'),
  (7, N'裏', N'裏'),
  (7, N'裡', N'裡'),
  (7, N'里', N'里'),
  (7, N'離', N'離'),
  (7, N'匿', N'匿'),
  (7, N'溺', N'溺'),
  (7, N'吝', N'吝'),
  (7, N'燐', N'燐'),
  (7, N'璘', N'璘'),
  (7, N'藺', N'藺'),
  (7, N'隣', N'隣'),
  (7, N'鱗', N'鱗'),
  (7, N'麟', N'麟'),
  (7, N'林', N'林'),
  (7, N'淋', N'淋'),
  (7, N'臨', N'臨'),
  (7, N'立', N'立'),
  (7, N'笠', N'笠'),
  (7, N'粒', N'粒'),
  (7, N'狀', N'状'),
  (7, N'炙', N'炙'),
  (7, N'識', N'識'),
  (7, N'什', N'什'),
  (7, N'茶', N'茶'),
  (7, N'刺', N'刺'),
  (7, N'切', N'切'),
  (7, N'度', N'度'),
  (7, N'拓', N'拓'),
  (7, N'糖', N'糖'),
  (7, N'宅', N'宅'),
  (7, N'洞', N'洞'),
  (7, N'暴', N'暴'),
  (7, N'輻', N'輻'),
  (7, N'行', N'行'),
  (7, N'降', N'降'),
  (7, N'見', N'見'),
  (7, N'廓', N'廓'),
  (7, N'兀', N'兀'),
  (7, N'嗀', N'嗀'),
  (7, N'塚', N'塚'),
  (7, N'﨑', N'崎'),
  (7, N'晴', N'晴'),
  (7, N'凞', N'凞'),
  (7, N'猪', N'猪'),
  (7, N'益', N'益'),
  (7, N'礼', N'礼'),
  (7, N'神', N'神'),
  (7, N'祥', N'祥'),
  (7, N'福', N'福'),
  (7, N'靖', N'靖'),
  (7, N'精', N'精'),
  (7, N'羽', N'羽'),
  (7, N'蘒', N'蘒'),
  (7, N'諸', N'諸'),
  (7, N'逸', N'逸'),
  (7, N'都', N'都'),
  (7, N'飯', N'飯'),
  (7, N'飼', N'飼'),
  (7, N'館', N'館'),
  (7, N'鶴', N'鶴'),
  (7, N'郞', N'郎'),
  (7, N'隷', N'隷'),
  (7, N'侮', N'侮'),
  (7, N'僧', N'僧'),
  (7, N'免', N'免'),
  (7, N'勉', N'勉'),
  (7, N'勤', N'勤'),
  (7, N'卑', N'卑'),
  (7, N'喝', N'喝'),
  (7, N'嘆', N'嘆'),
  (7, N'器', N'器'),
  (7, N'塀', N'塀'),
  (7, N'墨', N'墨'),
  (7, N'層', N'層'),
  (7, N'屮', N'屮'),
  (7, N'悔', N'悔'),
  (7, N'慨', N'慨'),
  (7, N'憎', N'憎'),
  (7, N'懲', N'懲'),
  (7, N'敏', N'敏'),
  (7, N'既', N'既'),
  (7, N'暑', N'暑'),
  (7, N'梅', N'梅'),
  (7, N'海', N'海'),
  (7, N'渚', N'渚'),
  (7, N'漢', N'漢'),
  (7, N'煮', N'煮');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'爫', N'爫'),
  (7, N'琢', N'琢'),
  (7, N'碑', N'碑'),
  (7, N'社', N'社'),
  (7, N'祉', N'祉'),
  (7, N'祈', N'祈'),
  (7, N'祐', N'祐'),
  (7, N'祖', N'祖'),
  (7, N'祝', N'祝'),
  (7, N'禍', N'禍'),
  (7, N'禎', N'禎'),
  (7, N'穀', N'穀'),
  (7, N'突', N'突'),
  (7, N'節', N'節'),
  (7, N'練', N'練'),
  (7, N'縉', N'縉'),
  (7, N'繁', N'繁'),
  (7, N'署', N'署'),
  (7, N'者', N'者'),
  (7, N'臭', N'臭'),
  (7, N'艹', N'艹'),
  (7, N'艹', N'艹'),
  (7, N'著', N'著'),
  (7, N'褐', N'褐'),
  (7, N'視', N'視'),
  (7, N'謁', N'謁'),
  (7, N'謹', N'謹'),
  (7, N'賓', N'賓'),
  (7, N'贈', N'贈'),
  (7, N'辶', N'辶'),
  (7, N'逸', N'逸'),
  (7, N'難', N'難'),
  (7, N'響', N'響'),
  (7, N'頻', N'頻'),
  (7, N'恵', N'恵'),
  (7, N'𤋮', NCHAR(55376) + NCHAR(57070)),
  (7, N'舘', N'館'),
  (7, N'並', N'並'),
  (7, N'况', N'况'),
  (7, N'全', N'全'),
  (7, N'侀', N'侀'),
  (7, N'充', N'充'),
  (7, N'冀', N'冀'),
  (7, N'勇', N'勇'),
  (7, N'勺', N'勺'),
  (7, N'喝', N'喝'),
  (7, N'啕', N'啕'),
  (7, N'喙', N'喙'),
  (7, N'嗢', N'嗢'),
  (7, N'塚', N'塚'),
  (7, N'墳', N'墳'),
  (7, N'奄', N'奄'),
  (7, N'奔', N'奔'),
  (7, N'婢', N'婢'),
  (7, N'嬨', N'嬨'),
  (7, N'廒', N'廒'),
  (7, N'廙', N'廙'),
  (7, N'彩', N'彩'),
  (7, N'徭', N'徭'),
  (7, N'惘', N'惘'),
  (7, N'慎', N'慎'),
  (7, N'愈', N'愈'),
  (7, N'憎', N'憎'),
  (7, N'慠', N'慠'),
  (7, N'懲', N'懲'),
  (7, N'戴', N'戴'),
  (7, N'揄', N'揄'),
  (7, N'搜', N'捜'),
  (7, N'摒', N'摒'),
  (7, N'敖', N'敖'),
  (7, N'晴', N'晴'),
  (7, N'朗', N'朗'),
  (7, N'望', N'望'),
  (7, N'杖', N'杖'),
  (7, N'歹', N'歹'),
  (7, N'殺', N'殺'),
  (7, N'流', N'流'),
  (7, N'滛', N'滛'),
  (7, N'滋', N'滋'),
  (7, N'漢', N'漢'),
  (7, N'瀞', N'瀞'),
  (7, N'煮', N'煮'),
  (7, N'瞧', N'瞧'),
  (7, N'爵', N'爵'),
  (7, N'犯', N'犯'),
  (7, N'猪', N'猪'),
  (7, N'瑱', N'瑱'),
  (7, N'甆', N'甆'),
  (7, N'画', N'画'),
  (7, N'瘝', N'瘝'),
  (7, N'瘟', N'瘟'),
  (7, N'益', N'益'),
  (7, N'盛', N'盛'),
  (7, N'直', N'直'),
  (7, N'睊', N'睊'),
  (7, N'着', N'着'),
  (7, N'磌', N'磌'),
  (7, N'窱', N'窱'),
  (7, N'節', N'節'),
  (7, N'类', N'类'),
  (7, N'絛', N'絛'),
  (7, N'練', N'練'),
  (7, N'缾', N'缾'),
  (7, N'者', N'者'),
  (7, N'荒', N'荒'),
  (7, N'華', N'華'),
  (7, N'蝹', N'蝹'),
  (7, N'襁', N'襁'),
  (7, N'覆', N'覆'),
  (7, N'視', N'視'),
  (7, N'調', N'調'),
  (7, N'諸', N'諸'),
  (7, N'請', N'請'),
  (7, N'謁', N'謁'),
  (7, N'諾', N'諾'),
  (7, N'諭', N'諭'),
  (7, N'謹', N'謹'),
  (7, N'變', N'変'),
  (7, N'贈', N'贈'),
  (7, N'輸', N'輸'),
  (7, N'遲', N'遅'),
  (7, N'醙', N'醙'),
  (7, N'鉶', N'鉶'),
  (7, N'陼', N'陼'),
  (7, N'難', N'難'),
  (7, N'靖', N'靖'),
  (7, N'韛', N'韛'),
  (7, N'響', N'響'),
  (7, N'頋', N'頋'),
  (7, N'頻', N'頻'),
  (7, N'鬒', N'鬒'),
  (7, N'龜', N'亀'),
  (7, N'𢡊', NCHAR(55370) + NCHAR(56394)),
  (7, N'𢡄', NCHAR(55370) + NCHAR(56388)),
  (7, N'𣏕', NCHAR(55372) + NCHAR(57301)),
  (7, N'㮝', N'㮝'),
  (7, N'䀘', N'䀘'),
  (7, N'䀹', N'䀹'),
  (7, N'𥉉', NCHAR(55380) + NCHAR(56905)),
  (7, N'𥳐', NCHAR(55383) + NCHAR(56528)),
  (7, N'𧻓', NCHAR(55391) + NCHAR(57043)),
  (7, N'齃', N'齃'),
  (7, N'龎', N'龎'),
  (7, N'ﬀ', N'ff'),
  (7, N'ﬁ', N'fi'),
  (7, N'ﬂ', N'fl'),
  (7, N'ﬃ', N'ffi'),
  (7, N'ﬄ', N'ffl'),
  (7, N'ﬅ', N'ſt'),
  (7, N'ﬆ', N'st'),
  (7, N'！', N'!'),
  (7, N'＂', N'"'),
  (7, N'＃', N'#'),
  (7, N'＄', N'$'),
  (7, N'％', N'%'),
  (7, N'＆', N'&'),
  (7, N'＇', N''''),
  (7, N'（', N'('),
  (7, N'）', N')'),
  (7, N'＊', N'*'),
  (7, N'＋', N'+'),
  (7, N'，', N','),
  (7, N'－', N'-'),
  (7, N'．', N'.'),
  (7, N'／', N'/'),
  (7, N'０', N'0'),
  (7, N'１', N'1'),
  (7, N'２', N'2'),
  (7, N'３', N'3'),
  (7, N'４', N'4'),
  (7, N'５', N'5'),
  (7, N'６', N'6'),
  (7, N'７', N'7'),
  (7, N'８', N'8'),
  (7, N'９', N'9'),
  (7, N'：', N':'),
  (7, N'；', N';'),
  (7, N'＜', N'<'),
  (7, N'＝', N'='),
  (7, N'＞', N'>'),
  (7, N'？', N'?'),
  (7, N'＠', N'@'),
  (7, N'Ａ', N'A'),
  (7, N'Ｂ', N'B'),
  (7, N'Ｃ', N'C'),
  (7, N'Ｄ', N'D'),
  (7, N'Ｅ', N'E'),
  (7, N'Ｆ', N'F'),
  (7, N'Ｇ', N'G'),
  (7, N'Ｈ', N'H'),
  (7, N'Ｉ', N'I'),
  (7, N'Ｊ', N'J'),
  (7, N'Ｋ', N'K'),
  (7, N'Ｌ', N'L'),
  (7, N'Ｍ', N'M'),
  (7, N'Ｎ', N'N'),
  (7, N'Ｏ', N'O'),
  (7, N'Ｐ', N'P'),
  (7, N'Ｑ', N'Q'),
  (7, N'Ｒ', N'R');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, N'Ｓ', N'S'),
  (7, N'Ｔ', N'T'),
  (7, N'Ｕ', N'U'),
  (7, N'Ｖ', N'V'),
  (7, N'Ｗ', N'W'),
  (7, N'Ｘ', N'X'),
  (7, N'Ｙ', N'Y'),
  (7, N'Ｚ', N'Z'),
  (7, N'［', N'['),
  (7, N'＼', N'\'),
  (7, N'］', N']'),
  (7, N'＾', N'^'),
  (7, N'＿', N'_'),
  (7, N'｀', N'`'),
  (7, N'ａ', N'a'),
  (7, N'ｂ', N'b'),
  (7, N'ｃ', N'c'),
  (7, N'ｄ', N'd'),
  (7, N'ｅ', N'e'),
  (7, N'ｆ', N'f'),
  (7, N'ｇ', N'g'),
  (7, N'ｈ', N'h'),
  (7, N'ｉ', N'i'),
  (7, N'ｊ', N'j'),
  (7, N'ｋ', N'k'),
  (7, N'ｌ', N'l'),
  (7, N'ｍ', N'm'),
  (7, N'ｎ', N'n'),
  (7, N'ｏ', N'o'),
  (7, N'ｐ', N'p'),
  (7, N'ｑ', N'q'),
  (7, N'ｒ', N'r'),
  (7, N'ｓ', N's'),
  (7, N'ｔ', N't'),
  (7, N'ｕ', N'u'),
  (7, N'ｖ', N'v'),
  (7, N'ｗ', N'w'),
  (7, N'ｘ', N'x'),
  (7, N'ｙ', N'y'),
  (7, N'ｚ', N'z'),
  (7, N'｛', N'{'),
  (7, N'｜', N'|'),
  (7, N'｝', N'}'),
  (7, N'～', N'~'),
  (7, N'｡', N'。'),
  (7, N'｢', N'「'),
  (7, N'｣', N'」'),
  (7, N'､', N'、'),
  (7, N'･', N'・'),
  (7, N'ｦ', N'ヲ'),
  (7, N'ｧ', N'ァ'),
  (7, N'ｨ', N'ィ'),
  (7, N'ｩ', N'ゥ'),
  (7, N'ｪ', N'ェ'),
  (7, N'ｫ', N'ォ'),
  (7, N'ｬ', N'ャ'),
  (7, N'ｭ', N'ュ'),
  (7, N'ｮ', N'ョ'),
  (7, N'ｯ', N'ッ'),
  (7, N'ｰ', N'ー'),
  (7, N'ｱ', N'ア'),
  (7, N'ｲ', N'イ'),
  (7, N'ｳ', N'ウ'),
  (7, N'ｴ', N'エ'),
  (7, N'ｵ', N'オ'),
  (7, N'ｶ', N'カ'),
  (7, N'ｷ', N'キ'),
  (7, N'ｸ', N'ク'),
  (7, N'ｹ', N'ケ'),
  (7, N'ｺ', N'コ'),
  (7, N'ｻ', N'サ'),
  (7, N'ｼ', N'シ'),
  (7, N'ｽ', N'ス'),
  (7, N'ｾ', N'セ'),
  (7, N'ｿ', N'ソ'),
  (7, N'ﾀ', N'タ'),
  (7, N'ﾁ', N'チ'),
  (7, N'ﾂ', N'ツ'),
  (7, N'ﾃ', N'テ'),
  (7, N'ﾄ', N'ト'),
  (7, N'ﾅ', N'ナ'),
  (7, N'ﾆ', N'ニ'),
  (7, N'ﾇ', N'ヌ'),
  (7, N'ﾈ', N'ネ'),
  (7, N'ﾉ', N'ノ'),
  (7, N'ﾊ', N'ハ'),
  (7, N'ﾋ', N'ヒ'),
  (7, N'ﾌ', N'フ'),
  (7, N'ﾍ', N'ヘ'),
  (7, N'ﾎ', N'ホ'),
  (7, N'ﾏ', N'マ'),
  (7, N'ﾐ', N'ミ'),
  (7, N'ﾑ', N'ム'),
  (7, N'ﾒ', N'メ'),
  (7, N'ﾓ', N'モ'),
  (7, N'ﾔ', N'ヤ'),
  (7, N'ﾕ', N'ユ'),
  (7, N'ﾖ', N'ヨ'),
  (7, N'ﾗ', N'ラ'),
  (7, N'ﾘ', N'リ'),
  (7, N'ﾙ', N'ル'),
  (7, N'ﾚ', N'レ'),
  (7, N'ﾛ', N'ロ'),
  (7, N'ﾜ', N'ワ'),
  (7, N'ﾝ', N'ン'),
  (7, N'ﾞ', N'゛'),
  (7, N'ﾟ', N'゜'),
  (7, N'￠', N'¢'),
  (7, N'￡', N'£'),
  (7, N'￢', N'¬'),
  (7, N'￣', N'¯'),
  (7, N'￤', N'¦'),
  (7, N'￥', N'¥'),
  (7, N'￦', N'₩'),
  (7, N'￨', N'│'),
  (7, N'￩', N'←'),
  (7, N'￪', N'↑'),
  (7, N'￫', N'→'),
  (7, N'￬', N'↓'),
  (7, N'￭', N'■'),
  (7, N'￮', N'○'),
  (7, NCHAR(55362) + NCHAR(57271), N'吉'),
  (7, NCHAR(55422) + NCHAR(56320), N'丽'),
  (7, NCHAR(55422) + NCHAR(56321), N'丸'),
  (7, NCHAR(55422) + NCHAR(56322), N'乁'),
  (7, NCHAR(55422) + NCHAR(56323), NCHAR(55360) + NCHAR(56610)),
  (7, NCHAR(55422) + NCHAR(56324), N'你'),
  (7, NCHAR(55422) + NCHAR(56325), N'侮'),
  (7, NCHAR(55422) + NCHAR(56326), N'侻'),
  (7, NCHAR(55422) + NCHAR(56327), N'併'),
  (7, NCHAR(55422) + NCHAR(56328), N'偺'),
  (7, NCHAR(55422) + NCHAR(56329), N'備'),
  (7, NCHAR(55422) + NCHAR(56330), N'僧'),
  (7, NCHAR(55422) + NCHAR(56331), N'像'),
  (7, NCHAR(55422) + NCHAR(56332), N'㒞'),
  (7, NCHAR(55422) + NCHAR(56333), NCHAR(55361) + NCHAR(56890)),
  (7, NCHAR(55422) + NCHAR(56334), N'免'),
  (7, NCHAR(55422) + NCHAR(56335), N'兔'),
  (7, NCHAR(55422) + NCHAR(56336), N'兤'),
  (7, NCHAR(55422) + NCHAR(56337), N'具'),
  (7, NCHAR(55422) + NCHAR(56338), NCHAR(55361) + NCHAR(56604)),
  (7, NCHAR(55422) + NCHAR(56339), N'㒹'),
  (7, NCHAR(55422) + NCHAR(56340), N'內'),
  (7, NCHAR(55422) + NCHAR(56341), N'再'),
  (7, NCHAR(55422) + NCHAR(56342), NCHAR(55361) + NCHAR(56651)),
  (7, NCHAR(55422) + NCHAR(56343), N'冗'),
  (7, NCHAR(55422) + NCHAR(56344), N'冤'),
  (7, NCHAR(55422) + NCHAR(56345), N'仌'),
  (7, NCHAR(55422) + NCHAR(56346), N'冬'),
  (7, NCHAR(55422) + NCHAR(56347), N'况'),
  (7, NCHAR(55422) + NCHAR(56348), NCHAR(55396) + NCHAR(56799)),
  (7, NCHAR(55422) + NCHAR(56349), N'凵'),
  (7, NCHAR(55422) + NCHAR(56350), N'刃'),
  (7, NCHAR(55422) + NCHAR(56351), N'㓟'),
  (7, NCHAR(55422) + NCHAR(56352), N'刻'),
  (7, NCHAR(55422) + NCHAR(56353), N'剆'),
  (7, NCHAR(55422) + NCHAR(56354), N'割'),
  (7, NCHAR(55422) + NCHAR(56355), N'剷'),
  (7, NCHAR(55422) + NCHAR(56356), N'㔕'),
  (7, NCHAR(55422) + NCHAR(56357), N'勇'),
  (7, NCHAR(55422) + NCHAR(56358), N'勉'),
  (7, NCHAR(55422) + NCHAR(56359), N'勤'),
  (7, NCHAR(55422) + NCHAR(56360), N'勺'),
  (7, NCHAR(55422) + NCHAR(56361), N'包'),
  (7, NCHAR(55422) + NCHAR(56362), N'匆'),
  (7, NCHAR(55422) + NCHAR(56363), N'北'),
  (7, NCHAR(55422) + NCHAR(56364), N'卉'),
  (7, NCHAR(55422) + NCHAR(56365), N'卑'),
  (7, NCHAR(55422) + NCHAR(56366), N'博'),
  (7, NCHAR(55422) + NCHAR(56367), N'即'),
  (7, NCHAR(55422) + NCHAR(56368), N'即'),
  (7, NCHAR(55422) + NCHAR(56369), N'卿'),
  (7, NCHAR(55422) + NCHAR(56370), N'卿'),
  (7, NCHAR(55422) + NCHAR(56371), N'卿'),
  (7, NCHAR(55422) + NCHAR(56372), NCHAR(55362) + NCHAR(56876)),
  (7, NCHAR(55422) + NCHAR(56373), N'灰'),
  (7, NCHAR(55422) + NCHAR(56374), N'及'),
  (7, NCHAR(55422) + NCHAR(56375), N'叟'),
  (7, NCHAR(55422) + NCHAR(56376), NCHAR(55362) + NCHAR(57187)),
  (7, NCHAR(55422) + NCHAR(56377), N'叫'),
  (7, NCHAR(55422) + NCHAR(56378), N'叱'),
  (7, NCHAR(55422) + NCHAR(56379), N'吆'),
  (7, NCHAR(55422) + NCHAR(56380), N'咞'),
  (7, NCHAR(55422) + NCHAR(56381), N'吸'),
  (7, NCHAR(55422) + NCHAR(56382), N'呈'),
  (7, NCHAR(55422) + NCHAR(56383), N'周'),
  (7, NCHAR(55422) + NCHAR(56384), N'咢'),
  (7, NCHAR(55422) + NCHAR(56385), N'哶'),
  (7, NCHAR(55422) + NCHAR(56386), N'唐'),
  (7, NCHAR(55422) + NCHAR(56387), N'啓'),
  (7, NCHAR(55422) + NCHAR(56388), N'啣'),
  (7, NCHAR(55422) + NCHAR(56389), N'善'),
  (7, NCHAR(55422) + NCHAR(56390), N'善'),
  (7, NCHAR(55422) + NCHAR(56391), N'喙'),
  (7, NCHAR(55422) + NCHAR(56392), N'喫'),
  (7, NCHAR(55422) + NCHAR(56393), N'喳'),
  (7, NCHAR(55422) + NCHAR(56394), N'嗂'),
  (7, NCHAR(55422) + NCHAR(56395), N'図'),
  (7, NCHAR(55422) + NCHAR(56396), N'嘆'),
  (7, NCHAR(55422) + NCHAR(56397), N'圗');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, NCHAR(55422) + NCHAR(56398), N'噑'),
  (7, NCHAR(55422) + NCHAR(56399), N'噴'),
  (7, NCHAR(55422) + NCHAR(56400), N'切'),
  (7, NCHAR(55422) + NCHAR(56401), N'壮'),
  (7, NCHAR(55422) + NCHAR(56402), N'城'),
  (7, NCHAR(55422) + NCHAR(56403), N'埴'),
  (7, NCHAR(55422) + NCHAR(56404), N'堍'),
  (7, NCHAR(55422) + NCHAR(56405), N'型'),
  (7, NCHAR(55422) + NCHAR(56406), N'堲'),
  (7, NCHAR(55422) + NCHAR(56407), N'報'),
  (7, NCHAR(55422) + NCHAR(56408), N'墬'),
  (7, NCHAR(55422) + NCHAR(56409), NCHAR(55365) + NCHAR(56548)),
  (7, NCHAR(55422) + NCHAR(56410), N'売'),
  (7, NCHAR(55422) + NCHAR(56411), N'壷'),
  (7, NCHAR(55422) + NCHAR(56412), N'夆'),
  (7, NCHAR(55422) + NCHAR(56413), N'多'),
  (7, NCHAR(55422) + NCHAR(56414), N'夢'),
  (7, NCHAR(55422) + NCHAR(56415), N'奢'),
  (7, NCHAR(55422) + NCHAR(56416), NCHAR(55365) + NCHAR(57000)),
  (7, NCHAR(55422) + NCHAR(56417), NCHAR(55365) + NCHAR(57066)),
  (7, NCHAR(55422) + NCHAR(56418), N'姬'),
  (7, NCHAR(55422) + NCHAR(56419), N'娛'),
  (7, NCHAR(55422) + NCHAR(56420), N'娧'),
  (7, NCHAR(55422) + NCHAR(56421), N'姘'),
  (7, NCHAR(55422) + NCHAR(56422), N'婦'),
  (7, NCHAR(55422) + NCHAR(56423), N'㛮'),
  (7, NCHAR(55422) + NCHAR(56424), N'㛼'),
  (7, NCHAR(55422) + NCHAR(56425), N'嬈'),
  (7, NCHAR(55422) + NCHAR(56426), N'嬾'),
  (7, NCHAR(55422) + NCHAR(56427), N'嬾'),
  (7, NCHAR(55422) + NCHAR(56428), NCHAR(55366) + NCHAR(56776)),
  (7, NCHAR(55422) + NCHAR(56429), N'寃'),
  (7, NCHAR(55422) + NCHAR(56430), N'寘'),
  (7, NCHAR(55422) + NCHAR(56431), N'寧'),
  (7, NCHAR(55422) + NCHAR(56432), N'寳'),
  (7, NCHAR(55422) + NCHAR(56433), NCHAR(55366) + NCHAR(57112)),
  (7, NCHAR(55422) + NCHAR(56434), N'寿'),
  (7, NCHAR(55422) + NCHAR(56435), N'将'),
  (7, NCHAR(55422) + NCHAR(56436), N'当'),
  (7, NCHAR(55422) + NCHAR(56437), N'尢'),
  (7, NCHAR(55422) + NCHAR(56438), N'㞁'),
  (7, NCHAR(55422) + NCHAR(56439), N'屠'),
  (7, NCHAR(55422) + NCHAR(56440), N'屮'),
  (7, NCHAR(55422) + NCHAR(56441), N'峀'),
  (7, NCHAR(55422) + NCHAR(56442), N'岍'),
  (7, NCHAR(55422) + NCHAR(56443), NCHAR(55367) + NCHAR(56804)),
  (7, NCHAR(55422) + NCHAR(56444), N'嵃'),
  (7, NCHAR(55422) + NCHAR(56445), NCHAR(55367) + NCHAR(56806)),
  (7, NCHAR(55422) + NCHAR(56446), N'嵮'),
  (7, NCHAR(55422) + NCHAR(56447), N'嵫'),
  (7, NCHAR(55422) + NCHAR(56448), N'嵼'),
  (7, NCHAR(55422) + NCHAR(56449), N'巡'),
  (7, NCHAR(55422) + NCHAR(56450), N'巣'),
  (7, NCHAR(55422) + NCHAR(56451), N'㠯'),
  (7, NCHAR(55422) + NCHAR(56452), N'巽'),
  (7, NCHAR(55422) + NCHAR(56453), N'帨'),
  (7, NCHAR(55422) + NCHAR(56454), N'帽'),
  (7, NCHAR(55422) + NCHAR(56455), N'幩'),
  (7, NCHAR(55422) + NCHAR(56456), N'㡢'),
  (7, NCHAR(55422) + NCHAR(56457), NCHAR(55368) + NCHAR(56707)),
  (7, NCHAR(55422) + NCHAR(56458), N'㡼'),
  (7, NCHAR(55422) + NCHAR(56459), N'庰'),
  (7, NCHAR(55422) + NCHAR(56460), N'庳'),
  (7, NCHAR(55422) + NCHAR(56461), N'庶'),
  (7, NCHAR(55422) + NCHAR(56462), N'廊'),
  (7, NCHAR(55422) + NCHAR(56463), NCHAR(55400) + NCHAR(57234)),
  (7, NCHAR(55422) + NCHAR(56464), N'廾'),
  (7, NCHAR(55422) + NCHAR(56465), NCHAR(55368) + NCHAR(57137)),
  (7, NCHAR(55422) + NCHAR(56466), NCHAR(55368) + NCHAR(57137)),
  (7, NCHAR(55422) + NCHAR(56467), N'舁'),
  (7, NCHAR(55422) + NCHAR(56468), N'弢'),
  (7, NCHAR(55422) + NCHAR(56469), N'弢'),
  (7, NCHAR(55422) + NCHAR(56470), N'㣇'),
  (7, NCHAR(55422) + NCHAR(56471), NCHAR(55372) + NCHAR(57016)),
  (7, NCHAR(55422) + NCHAR(56472), NCHAR(55384) + NCHAR(56794)),
  (7, NCHAR(55422) + NCHAR(56473), N'形'),
  (7, NCHAR(55422) + NCHAR(56474), N'彫'),
  (7, NCHAR(55422) + NCHAR(56475), N'㣣'),
  (7, NCHAR(55422) + NCHAR(56476), N'徚'),
  (7, NCHAR(55422) + NCHAR(56477), N'忍'),
  (7, NCHAR(55422) + NCHAR(56478), N'志'),
  (7, NCHAR(55422) + NCHAR(56479), N'忹'),
  (7, NCHAR(55422) + NCHAR(56480), N'悁'),
  (7, NCHAR(55422) + NCHAR(56481), N'㤺'),
  (7, NCHAR(55422) + NCHAR(56482), N'㤜'),
  (7, NCHAR(55422) + NCHAR(56483), N'悔'),
  (7, NCHAR(55422) + NCHAR(56484), NCHAR(55369) + NCHAR(57044)),
  (7, NCHAR(55422) + NCHAR(56485), N'惇'),
  (7, NCHAR(55422) + NCHAR(56486), N'慈'),
  (7, NCHAR(55422) + NCHAR(56487), N'慌'),
  (7, NCHAR(55422) + NCHAR(56488), N'慎'),
  (7, NCHAR(55422) + NCHAR(56489), N'慌'),
  (7, NCHAR(55422) + NCHAR(56490), N'慺'),
  (7, NCHAR(55422) + NCHAR(56491), N'憎'),
  (7, NCHAR(55422) + NCHAR(56492), N'憲'),
  (7, NCHAR(55422) + NCHAR(56493), N'憤'),
  (7, NCHAR(55422) + NCHAR(56494), N'憯'),
  (7, NCHAR(55422) + NCHAR(56495), N'懞'),
  (7, NCHAR(55422) + NCHAR(56496), N'懲'),
  (7, NCHAR(55422) + NCHAR(56497), N'懶'),
  (7, NCHAR(55422) + NCHAR(56498), N'成'),
  (7, NCHAR(55422) + NCHAR(56499), N'戛'),
  (7, NCHAR(55422) + NCHAR(56500), N'扝'),
  (7, NCHAR(55422) + NCHAR(56501), N'抱'),
  (7, NCHAR(55422) + NCHAR(56502), N'抜'),
  (7, NCHAR(55422) + NCHAR(56503), N'捐'),
  (7, NCHAR(55422) + NCHAR(56504), NCHAR(55370) + NCHAR(57100)),
  (7, NCHAR(55422) + NCHAR(56505), N'挽'),
  (7, NCHAR(55422) + NCHAR(56506), N'拼'),
  (7, NCHAR(55422) + NCHAR(56507), N'捨'),
  (7, NCHAR(55422) + NCHAR(56508), N'掃'),
  (7, NCHAR(55422) + NCHAR(56509), N'揤'),
  (7, NCHAR(55422) + NCHAR(56510), NCHAR(55370) + NCHAR(57329)),
  (7, NCHAR(55422) + NCHAR(56511), N'搢'),
  (7, NCHAR(55422) + NCHAR(56512), N'揅'),
  (7, NCHAR(55422) + NCHAR(56513), N'掩'),
  (7, NCHAR(55422) + NCHAR(56514), N'㨮'),
  (7, NCHAR(55422) + NCHAR(56515), N'摩'),
  (7, NCHAR(55422) + NCHAR(56516), N'摾'),
  (7, NCHAR(55422) + NCHAR(56517), N'撝'),
  (7, NCHAR(55422) + NCHAR(56518), N'摷'),
  (7, NCHAR(55422) + NCHAR(56519), N'㩬'),
  (7, NCHAR(55422) + NCHAR(56520), N'敏'),
  (7, NCHAR(55422) + NCHAR(56521), N'敬'),
  (7, NCHAR(55422) + NCHAR(56522), NCHAR(55372) + NCHAR(56330)),
  (7, NCHAR(55422) + NCHAR(56523), N'旣'),
  (7, NCHAR(55422) + NCHAR(56524), N'書'),
  (7, NCHAR(55422) + NCHAR(56525), N'晉'),
  (7, NCHAR(55422) + NCHAR(56526), N'㬙'),
  (7, NCHAR(55422) + NCHAR(56527), N'暑'),
  (7, NCHAR(55422) + NCHAR(56528), N'㬈'),
  (7, NCHAR(55422) + NCHAR(56529), N'㫤'),
  (7, NCHAR(55422) + NCHAR(56530), N'冒'),
  (7, NCHAR(55422) + NCHAR(56531), N'冕'),
  (7, NCHAR(55422) + NCHAR(56532), N'最'),
  (7, NCHAR(55422) + NCHAR(56533), N'暜'),
  (7, NCHAR(55422) + NCHAR(56534), N'肭'),
  (7, NCHAR(55422) + NCHAR(56535), N'䏙'),
  (7, NCHAR(55422) + NCHAR(56536), N'朗'),
  (7, NCHAR(55422) + NCHAR(56537), N'望'),
  (7, NCHAR(55422) + NCHAR(56538), N'朡'),
  (7, NCHAR(55422) + NCHAR(56539), N'杞'),
  (7, NCHAR(55422) + NCHAR(56540), N'杓'),
  (7, NCHAR(55422) + NCHAR(56541), NCHAR(55372) + NCHAR(57283)),
  (7, NCHAR(55422) + NCHAR(56542), N'㭉'),
  (7, NCHAR(55422) + NCHAR(56543), N'柺'),
  (7, NCHAR(55422) + NCHAR(56544), N'枅'),
  (7, NCHAR(55422) + NCHAR(56545), N'桒'),
  (7, NCHAR(55422) + NCHAR(56546), N'梅'),
  (7, NCHAR(55422) + NCHAR(56547), NCHAR(55373) + NCHAR(56429)),
  (7, NCHAR(55422) + NCHAR(56548), N'梎'),
  (7, NCHAR(55422) + NCHAR(56549), N'栟'),
  (7, NCHAR(55422) + NCHAR(56550), N'椔'),
  (7, NCHAR(55422) + NCHAR(56551), N'㮝'),
  (7, NCHAR(55422) + NCHAR(56552), N'楂'),
  (7, NCHAR(55422) + NCHAR(56553), N'榣'),
  (7, NCHAR(55422) + NCHAR(56554), N'概'),
  (7, NCHAR(55422) + NCHAR(56555), N'檨'),
  (7, NCHAR(55422) + NCHAR(56556), NCHAR(55373) + NCHAR(56995)),
  (7, NCHAR(55422) + NCHAR(56557), N'櫛'),
  (7, NCHAR(55422) + NCHAR(56558), N'㰘'),
  (7, NCHAR(55422) + NCHAR(56559), N'次'),
  (7, NCHAR(55422) + NCHAR(56560), NCHAR(55374) + NCHAR(56487)),
  (7, NCHAR(55422) + NCHAR(56561), N'歔'),
  (7, NCHAR(55422) + NCHAR(56562), N'㱎'),
  (7, NCHAR(55422) + NCHAR(56563), N'歲'),
  (7, NCHAR(55422) + NCHAR(56564), N'殟'),
  (7, NCHAR(55422) + NCHAR(56565), N'殺'),
  (7, NCHAR(55422) + NCHAR(56566), N'殻'),
  (7, NCHAR(55422) + NCHAR(56567), NCHAR(55374) + NCHAR(56973)),
  (7, NCHAR(55422) + NCHAR(56568), NCHAR(55367) + NCHAR(56587)),
  (7, NCHAR(55422) + NCHAR(56569), NCHAR(55374) + NCHAR(57082)),
  (7, NCHAR(55422) + NCHAR(56570), N'汎'),
  (7, NCHAR(55422) + NCHAR(56571), NCHAR(55375) + NCHAR(56508)),
  (7, NCHAR(55422) + NCHAR(56572), N'沿'),
  (7, NCHAR(55422) + NCHAR(56573), N'泍'),
  (7, NCHAR(55422) + NCHAR(56574), N'汧'),
  (7, NCHAR(55422) + NCHAR(56575), N'洖'),
  (7, NCHAR(55422) + NCHAR(56576), N'派'),
  (7, NCHAR(55422) + NCHAR(56577), N'海'),
  (7, NCHAR(55422) + NCHAR(56578), N'流'),
  (7, NCHAR(55422) + NCHAR(56579), N'浩'),
  (7, NCHAR(55422) + NCHAR(56580), N'浸'),
  (7, NCHAR(55422) + NCHAR(56581), N'涅'),
  (7, NCHAR(55422) + NCHAR(56582), NCHAR(55375) + NCHAR(56606)),
  (7, NCHAR(55422) + NCHAR(56583), N'洴'),
  (7, NCHAR(55422) + NCHAR(56584), N'港'),
  (7, NCHAR(55422) + NCHAR(56585), N'湮'),
  (7, NCHAR(55422) + NCHAR(56586), N'㴳'),
  (7, NCHAR(55422) + NCHAR(56587), N'滋'),
  (7, NCHAR(55422) + NCHAR(56588), N'滇'),
  (7, NCHAR(55422) + NCHAR(56589), NCHAR(55375) + NCHAR(57041)),
  (7, NCHAR(55422) + NCHAR(56590), N'淹'),
  (7, NCHAR(55422) + NCHAR(56591), N'潮'),
  (7, NCHAR(55422) + NCHAR(56592), NCHAR(55375) + NCHAR(57182)),
  (7, NCHAR(55422) + NCHAR(56593), NCHAR(55375) + NCHAR(57230)),
  (7, NCHAR(55422) + NCHAR(56594), N'濆'),
  (7, NCHAR(55422) + NCHAR(56595), N'瀹'),
  (7, NCHAR(55422) + NCHAR(56596), N'瀞'),
  (7, NCHAR(55422) + NCHAR(56597), N'瀛');
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, NCHAR(55422) + NCHAR(56598), N'㶖'),
  (7, NCHAR(55422) + NCHAR(56599), N'灊'),
  (7, NCHAR(55422) + NCHAR(56600), N'災'),
  (7, NCHAR(55422) + NCHAR(56601), N'灷'),
  (7, NCHAR(55422) + NCHAR(56602), N'炭'),
  (7, NCHAR(55422) + NCHAR(56603), NCHAR(55361) + NCHAR(56613)),
  (7, NCHAR(55422) + NCHAR(56604), N'煅'),
  (7, NCHAR(55422) + NCHAR(56605), NCHAR(55376) + NCHAR(56931)),
  (7, NCHAR(55422) + NCHAR(56606), N'熜'),
  (7, NCHAR(55422) + NCHAR(56607), NCHAR(55376) + NCHAR(57259)),
  (7, NCHAR(55422) + NCHAR(56608), N'爨'),
  (7, NCHAR(55422) + NCHAR(56609), N'爵'),
  (7, NCHAR(55422) + NCHAR(56610), N'牐'),
  (7, NCHAR(55422) + NCHAR(56611), NCHAR(55377) + NCHAR(56840)),
  (7, NCHAR(55422) + NCHAR(56612), N'犀'),
  (7, NCHAR(55422) + NCHAR(56613), N'犕'),
  (7, NCHAR(55422) + NCHAR(56614), NCHAR(55377) + NCHAR(57141)),
  (7, NCHAR(55422) + NCHAR(56615), NCHAR(55378) + NCHAR(56340)),
  (7, NCHAR(55422) + NCHAR(56616), N'獺'),
  (7, NCHAR(55422) + NCHAR(56617), N'王'),
  (7, NCHAR(55422) + NCHAR(56618), N'㺬'),
  (7, NCHAR(55422) + NCHAR(56619), N'玥'),
  (7, NCHAR(55422) + NCHAR(56620), N'㺸'),
  (7, NCHAR(55422) + NCHAR(56621), N'㺸'),
  (7, NCHAR(55422) + NCHAR(56622), N'瑇'),
  (7, NCHAR(55422) + NCHAR(56623), N'瑜'),
  (7, NCHAR(55422) + NCHAR(56624), N'瑱'),
  (7, NCHAR(55422) + NCHAR(56625), N'璅'),
  (7, NCHAR(55422) + NCHAR(56626), N'瓊'),
  (7, NCHAR(55422) + NCHAR(56627), N'㼛'),
  (7, NCHAR(55422) + NCHAR(56628), N'甤'),
  (7, NCHAR(55422) + NCHAR(56629), NCHAR(55379) + NCHAR(56374)),
  (7, NCHAR(55422) + NCHAR(56630), N'甾'),
  (7, NCHAR(55422) + NCHAR(56631), NCHAR(55379) + NCHAR(56466)),
  (7, NCHAR(55422) + NCHAR(56632), N'異'),
  (7, NCHAR(55422) + NCHAR(56633), NCHAR(55368) + NCHAR(56735)),
  (7, NCHAR(55422) + NCHAR(56634), N'瘐'),
  (7, NCHAR(55422) + NCHAR(56635), NCHAR(55379) + NCHAR(57249)),
  (7, NCHAR(55422) + NCHAR(56636), NCHAR(55379) + NCHAR(57272)),
  (7, NCHAR(55422) + NCHAR(56637), NCHAR(55380) + NCHAR(56388)),
  (7, NCHAR(55422) + NCHAR(56638), N'㿼'),
  (7, NCHAR(55422) + NCHAR(56639), N'䀈'),
  (7, NCHAR(55422) + NCHAR(56640), N'直'),
  (7, NCHAR(55422) + NCHAR(56641), NCHAR(55380) + NCHAR(56563)),
  (7, NCHAR(55422) + NCHAR(56642), NCHAR(55380) + NCHAR(56562)),
  (7, NCHAR(55422) + NCHAR(56643), NCHAR(55380) + NCHAR(56601)),
  (7, NCHAR(55422) + NCHAR(56644), NCHAR(55380) + NCHAR(56627)),
  (7, NCHAR(55422) + NCHAR(56645), N'真'),
  (7, NCHAR(55422) + NCHAR(56646), N'真'),
  (7, NCHAR(55422) + NCHAR(56647), N'真'),
  (7, NCHAR(55422) + NCHAR(56648), N'睊'),
  (7, NCHAR(55422) + NCHAR(56649), N'䀹'),
  (7, NCHAR(55422) + NCHAR(56650), N'瞋'),
  (7, NCHAR(55422) + NCHAR(56651), N'䁆'),
  (7, NCHAR(55422) + NCHAR(56652), N'䂖'),
  (7, NCHAR(55422) + NCHAR(56653), NCHAR(55381) + NCHAR(56349)),
  (7, NCHAR(55422) + NCHAR(56654), N'硎'),
  (7, NCHAR(55422) + NCHAR(56655), N'碌'),
  (7, NCHAR(55422) + NCHAR(56656), N'磌'),
  (7, NCHAR(55422) + NCHAR(56657), N'䃣'),
  (7, NCHAR(55422) + NCHAR(56658), NCHAR(55381) + NCHAR(56870)),
  (7, NCHAR(55422) + NCHAR(56659), N'祖'),
  (7, NCHAR(55422) + NCHAR(56660), NCHAR(55381) + NCHAR(56986)),
  (7, NCHAR(55422) + NCHAR(56661), NCHAR(55381) + NCHAR(57029)),
  (7, NCHAR(55422) + NCHAR(56662), N'福'),
  (7, NCHAR(55422) + NCHAR(56663), N'秫'),
  (7, NCHAR(55422) + NCHAR(56664), N'䄯'),
  (7, NCHAR(55422) + NCHAR(56665), N'穀'),
  (7, NCHAR(55422) + NCHAR(56666), N'穊'),
  (7, NCHAR(55422) + NCHAR(56667), N'穏'),
  (7, NCHAR(55422) + NCHAR(56668), NCHAR(55382) + NCHAR(56700)),
  (7, NCHAR(55422) + NCHAR(56669), NCHAR(55382) + NCHAR(56999)),
  (7, NCHAR(55422) + NCHAR(56670), NCHAR(55382) + NCHAR(56999)),
  (7, NCHAR(55422) + NCHAR(56671), N'竮'),
  (7, NCHAR(55422) + NCHAR(56672), N'䈂'),
  (7, NCHAR(55422) + NCHAR(56673), NCHAR(55382) + NCHAR(57259)),
  (7, NCHAR(55422) + NCHAR(56674), N'篆'),
  (7, NCHAR(55422) + NCHAR(56675), N'築'),
  (7, NCHAR(55422) + NCHAR(56676), N'䈧'),
  (7, NCHAR(55422) + NCHAR(56677), NCHAR(55383) + NCHAR(56448)),
  (7, NCHAR(55422) + NCHAR(56678), N'糒'),
  (7, NCHAR(55422) + NCHAR(56679), N'䊠'),
  (7, NCHAR(55422) + NCHAR(56680), N'糨'),
  (7, NCHAR(55422) + NCHAR(56681), N'糣'),
  (7, NCHAR(55422) + NCHAR(56682), N'紀'),
  (7, NCHAR(55422) + NCHAR(56683), NCHAR(55383) + NCHAR(57222)),
  (7, NCHAR(55422) + NCHAR(56684), N'絣'),
  (7, NCHAR(55422) + NCHAR(56685), N'䌁'),
  (7, NCHAR(55422) + NCHAR(56686), N'緇'),
  (7, NCHAR(55422) + NCHAR(56687), N'縂'),
  (7, NCHAR(55422) + NCHAR(56688), N'繅'),
  (7, NCHAR(55422) + NCHAR(56689), N'䌴'),
  (7, NCHAR(55422) + NCHAR(56690), NCHAR(55384) + NCHAR(56872)),
  (7, NCHAR(55422) + NCHAR(56691), NCHAR(55384) + NCHAR(56903)),
  (7, NCHAR(55422) + NCHAR(56692), N'䍙'),
  (7, NCHAR(55422) + NCHAR(56693), NCHAR(55384) + NCHAR(57049)),
  (7, NCHAR(55422) + NCHAR(56694), N'罺'),
  (7, NCHAR(55422) + NCHAR(56695), NCHAR(55384) + NCHAR(57150)),
  (7, NCHAR(55422) + NCHAR(56696), N'羕'),
  (7, NCHAR(55422) + NCHAR(56697), N'翺'),
  (7, NCHAR(55422) + NCHAR(56698), N'者'),
  (7, NCHAR(55422) + NCHAR(56699), NCHAR(55385) + NCHAR(56538)),
  (7, NCHAR(55422) + NCHAR(56700), NCHAR(55385) + NCHAR(56611)),
  (7, NCHAR(55422) + NCHAR(56701), N'聠'),
  (7, NCHAR(55422) + NCHAR(56702), NCHAR(55385) + NCHAR(56744)),
  (7, NCHAR(55422) + NCHAR(56703), N'聰'),
  (7, NCHAR(55422) + NCHAR(56704), NCHAR(55372) + NCHAR(57183)),
  (7, NCHAR(55422) + NCHAR(56705), N'䏕'),
  (7, NCHAR(55422) + NCHAR(56706), N'育'),
  (7, NCHAR(55422) + NCHAR(56707), N'脃'),
  (7, NCHAR(55422) + NCHAR(56708), N'䐋'),
  (7, NCHAR(55422) + NCHAR(56709), N'脾'),
  (7, NCHAR(55422) + NCHAR(56710), N'媵'),
  (7, NCHAR(55422) + NCHAR(56711), NCHAR(55385) + NCHAR(57255)),
  (7, NCHAR(55422) + NCHAR(56712), NCHAR(55385) + NCHAR(57269)),
  (7, NCHAR(55422) + NCHAR(56713), NCHAR(55372) + NCHAR(57235)),
  (7, NCHAR(55422) + NCHAR(56714), NCHAR(55372) + NCHAR(57244)),
  (7, NCHAR(55422) + NCHAR(56715), N'舁'),
  (7, NCHAR(55422) + NCHAR(56716), N'舄'),
  (7, NCHAR(55422) + NCHAR(56717), N'辞'),
  (7, NCHAR(55422) + NCHAR(56718), N'䑫'),
  (7, NCHAR(55422) + NCHAR(56719), N'芑'),
  (7, NCHAR(55422) + NCHAR(56720), N'芋'),
  (7, NCHAR(55422) + NCHAR(56721), N'芝'),
  (7, NCHAR(55422) + NCHAR(56722), N'劳'),
  (7, NCHAR(55422) + NCHAR(56723), N'花'),
  (7, NCHAR(55422) + NCHAR(56724), N'芳'),
  (7, NCHAR(55422) + NCHAR(56725), N'芽'),
  (7, NCHAR(55422) + NCHAR(56726), N'苦'),
  (7, NCHAR(55422) + NCHAR(56727), NCHAR(55386) + NCHAR(57148)),
  (7, NCHAR(55422) + NCHAR(56728), N'若'),
  (7, NCHAR(55422) + NCHAR(56729), N'茝'),
  (7, NCHAR(55422) + NCHAR(56730), N'荣'),
  (7, NCHAR(55422) + NCHAR(56731), N'莭'),
  (7, NCHAR(55422) + NCHAR(56732), N'茣'),
  (7, NCHAR(55422) + NCHAR(56733), N'莽'),
  (7, NCHAR(55422) + NCHAR(56734), N'菧'),
  (7, NCHAR(55422) + NCHAR(56735), N'著'),
  (7, NCHAR(55422) + NCHAR(56736), N'荓'),
  (7, NCHAR(55422) + NCHAR(56737), N'菊'),
  (7, NCHAR(55422) + NCHAR(56738), N'菌'),
  (7, NCHAR(55422) + NCHAR(56739), N'菜'),
  (7, NCHAR(55422) + NCHAR(56740), NCHAR(55387) + NCHAR(56374)),
  (7, NCHAR(55422) + NCHAR(56741), NCHAR(55387) + NCHAR(56683)),
  (7, NCHAR(55422) + NCHAR(56742), NCHAR(55387) + NCHAR(56533)),
  (7, NCHAR(55422) + NCHAR(56743), N'䔫'),
  (7, NCHAR(55422) + NCHAR(56744), N'蓱'),
  (7, NCHAR(55422) + NCHAR(56745), N'蓳'),
  (7, NCHAR(55422) + NCHAR(56746), N'蔖'),
  (7, NCHAR(55422) + NCHAR(56747), NCHAR(55388) + NCHAR(57290)),
  (7, NCHAR(55422) + NCHAR(56748), N'蕤'),
  (7, NCHAR(55422) + NCHAR(56749), NCHAR(55387) + NCHAR(57132)),
  (7, NCHAR(55422) + NCHAR(56750), N'䕝'),
  (7, NCHAR(55422) + NCHAR(56751), N'䕡'),
  (7, NCHAR(55422) + NCHAR(56752), NCHAR(55387) + NCHAR(57265)),
  (7, NCHAR(55422) + NCHAR(56753), NCHAR(55388) + NCHAR(56530)),
  (7, NCHAR(55422) + NCHAR(56754), N'䕫'),
  (7, NCHAR(55422) + NCHAR(56755), N'虐'),
  (7, NCHAR(55422) + NCHAR(56756), N'虜'),
  (7, NCHAR(55422) + NCHAR(56757), N'虧'),
  (7, NCHAR(55422) + NCHAR(56758), N'虩'),
  (7, NCHAR(55422) + NCHAR(56759), N'蚩'),
  (7, NCHAR(55422) + NCHAR(56760), N'蚈'),
  (7, NCHAR(55422) + NCHAR(56761), N'蜎'),
  (7, NCHAR(55422) + NCHAR(56762), N'蛢'),
  (7, NCHAR(55422) + NCHAR(56763), N'蝹'),
  (7, NCHAR(55422) + NCHAR(56764), N'蜨'),
  (7, NCHAR(55422) + NCHAR(56765), N'蝫'),
  (7, NCHAR(55422) + NCHAR(56766), N'螆'),
  (7, NCHAR(55422) + NCHAR(56767), N'䗗'),
  (7, NCHAR(55422) + NCHAR(56768), N'蟡'),
  (7, NCHAR(55422) + NCHAR(56769), N'蠁'),
  (7, NCHAR(55422) + NCHAR(56770), N'䗹'),
  (7, NCHAR(55422) + NCHAR(56771), N'衠'),
  (7, NCHAR(55422) + NCHAR(56772), N'衣'),
  (7, NCHAR(55422) + NCHAR(56773), NCHAR(55389) + NCHAR(56935)),
  (7, NCHAR(55422) + NCHAR(56774), N'裗'),
  (7, NCHAR(55422) + NCHAR(56775), N'裞'),
  (7, NCHAR(55422) + NCHAR(56776), N'䘵'),
  (7, NCHAR(55422) + NCHAR(56777), N'裺'),
  (7, NCHAR(55422) + NCHAR(56778), N'㒻'),
  (7, NCHAR(55422) + NCHAR(56779), NCHAR(55390) + NCHAR(56494)),
  (7, NCHAR(55422) + NCHAR(56780), NCHAR(55390) + NCHAR(56678)),
  (7, NCHAR(55422) + NCHAR(56781), N'䚾'),
  (7, NCHAR(55422) + NCHAR(56782), N'䛇'),
  (7, NCHAR(55422) + NCHAR(56783), N'誠'),
  (7, NCHAR(55422) + NCHAR(56784), N'諭'),
  (7, NCHAR(55422) + NCHAR(56785), N'変'),
  (7, NCHAR(55422) + NCHAR(56786), N'豕'),
  (7, NCHAR(55422) + NCHAR(56787), NCHAR(55391) + NCHAR(56488)),
  (7, NCHAR(55422) + NCHAR(56788), N'貫'),
  (7, NCHAR(55422) + NCHAR(56789), N'賁'),
  (7, NCHAR(55422) + NCHAR(56790), N'贛'),
  (7, NCHAR(55422) + NCHAR(56791), N'起'),
  (7, NCHAR(55422) + NCHAR(56792), NCHAR(55391) + NCHAR(57135)),
  (7, NCHAR(55422) + NCHAR(56793), NCHAR(55362) + NCHAR(56324)),
  (7, NCHAR(55422) + NCHAR(56794), N'跋'),
  (7, NCHAR(55422) + NCHAR(56795), N'趼'),
  (7, NCHAR(55422) + NCHAR(56796), N'跰'),
  (7, NCHAR(55422) + NCHAR(56797), NCHAR(55362) + NCHAR(56542));
INSERT INTO hikarikit.nayose_map (mask, ch, to_text) VALUES
  (7, NCHAR(55422) + NCHAR(56798), N'軔'),
  (7, NCHAR(55422) + NCHAR(56799), N'輸'),
  (7, NCHAR(55422) + NCHAR(56800), NCHAR(55393) + NCHAR(56786)),
  (7, NCHAR(55422) + NCHAR(56801), NCHAR(55393) + NCHAR(56813)),
  (7, NCHAR(55422) + NCHAR(56802), N'邔'),
  (7, NCHAR(55422) + NCHAR(56803), N'郱'),
  (7, NCHAR(55422) + NCHAR(56804), N'鄑'),
  (7, NCHAR(55422) + NCHAR(56805), NCHAR(55393) + NCHAR(57134)),
  (7, NCHAR(55422) + NCHAR(56806), N'鄛'),
  (7, NCHAR(55422) + NCHAR(56807), N'鈸'),
  (7, NCHAR(55422) + NCHAR(56808), N'鋗'),
  (7, NCHAR(55422) + NCHAR(56809), N'鋘'),
  (7, NCHAR(55422) + NCHAR(56810), N'鉼'),
  (7, NCHAR(55422) + NCHAR(56811), N'鏹'),
  (7, NCHAR(55422) + NCHAR(56812), N'鐕'),
  (7, NCHAR(55422) + NCHAR(56813), NCHAR(55394) + NCHAR(57338)),
  (7, NCHAR(55422) + NCHAR(56814), N'開'),
  (7, NCHAR(55422) + NCHAR(56815), N'䦕'),
  (7, NCHAR(55422) + NCHAR(56816), N'閷'),
  (7, NCHAR(55422) + NCHAR(56817), NCHAR(55395) + NCHAR(56695)),
  (7, NCHAR(55422) + NCHAR(56818), N'䧦'),
  (7, NCHAR(55422) + NCHAR(56819), N'雃'),
  (7, NCHAR(55422) + NCHAR(56820), N'嶲'),
  (7, NCHAR(55422) + NCHAR(56821), N'霣'),
  (7, NCHAR(55422) + NCHAR(56822), NCHAR(55396) + NCHAR(56645)),
  (7, NCHAR(55422) + NCHAR(56823), NCHAR(55396) + NCHAR(56858)),
  (7, NCHAR(55422) + NCHAR(56824), N'䩮'),
  (7, NCHAR(55422) + NCHAR(56825), N'䩶'),
  (7, NCHAR(55422) + NCHAR(56826), N'韠'),
  (7, NCHAR(55422) + NCHAR(56827), NCHAR(55397) + NCHAR(56330)),
  (7, NCHAR(55422) + NCHAR(56828), N'䪲'),
  (7, NCHAR(55422) + NCHAR(56829), NCHAR(55397) + NCHAR(56470)),
  (7, NCHAR(55422) + NCHAR(56830), N'頋'),
  (7, NCHAR(55422) + NCHAR(56831), N'頋'),
  (7, NCHAR(55422) + NCHAR(56832), N'頩'),
  (7, NCHAR(55422) + NCHAR(56833), NCHAR(55397) + NCHAR(56758)),
  (7, NCHAR(55422) + NCHAR(56834), N'飢'),
  (7, NCHAR(55422) + NCHAR(56835), N'䬳'),
  (7, NCHAR(55422) + NCHAR(56836), N'餩'),
  (7, NCHAR(55422) + NCHAR(56837), N'馧'),
  (7, NCHAR(55422) + NCHAR(56838), N'駂'),
  (7, NCHAR(55422) + NCHAR(56839), N'駾'),
  (7, NCHAR(55422) + NCHAR(56840), N'䯎'),
  (7, NCHAR(55422) + NCHAR(56841), NCHAR(55398) + NCHAR(57136)),
  (7, NCHAR(55422) + NCHAR(56842), N'鬒'),
  (7, NCHAR(55422) + NCHAR(56843), N'鱀'),
  (7, NCHAR(55422) + NCHAR(56844), N'鳽'),
  (7, NCHAR(55422) + NCHAR(56845), N'䳎'),
  (7, NCHAR(55422) + NCHAR(56846), N'䳭'),
  (7, NCHAR(55422) + NCHAR(56847), N'鵧'),
  (7, NCHAR(55422) + NCHAR(56848), NCHAR(55400) + NCHAR(56526)),
  (7, NCHAR(55422) + NCHAR(56849), N'䳸'),
  (7, NCHAR(55422) + NCHAR(56850), NCHAR(55400) + NCHAR(56581)),
  (7, NCHAR(55422) + NCHAR(56851), NCHAR(55400) + NCHAR(56846)),
  (7, NCHAR(55422) + NCHAR(56852), NCHAR(55400) + NCHAR(56977)),
  (7, NCHAR(55422) + NCHAR(56853), N'麻'),
  (7, NCHAR(55422) + NCHAR(56854), N'䵖'),
  (7, NCHAR(55422) + NCHAR(56855), N'黹'),
  (7, NCHAR(55422) + NCHAR(56856), N'黾'),
  (7, NCHAR(55422) + NCHAR(56857), N'鼅'),
  (7, NCHAR(55422) + NCHAR(56858), N'鼏'),
  (7, NCHAR(55422) + NCHAR(56859), N'鼖'),
  (7, NCHAR(55422) + NCHAR(56860), N'鼻'),
  (7, NCHAR(55422) + NCHAR(56861), NCHAR(55401) + NCHAR(56832));
GO
INSERT INTO hikarikit.nayose_compose (base, mark, result) VALUES
  (N'ウ', N'ﾞ', N'ヴ'),
  (N'カ', N'ﾞ', N'ガ'),
  (N'キ', N'ﾞ', N'ギ'),
  (N'ク', N'ﾞ', N'グ'),
  (N'ケ', N'ﾞ', N'ゲ'),
  (N'コ', N'ﾞ', N'ゴ'),
  (N'サ', N'ﾞ', N'ザ'),
  (N'シ', N'ﾞ', N'ジ'),
  (N'ス', N'ﾞ', N'ズ'),
  (N'セ', N'ﾞ', N'ゼ'),
  (N'ソ', N'ﾞ', N'ゾ'),
  (N'タ', N'ﾞ', N'ダ'),
  (N'チ', N'ﾞ', N'ヂ'),
  (N'ツ', N'ﾞ', N'ヅ'),
  (N'テ', N'ﾞ', N'デ'),
  (N'ト', N'ﾞ', N'ド'),
  (N'ハ', N'ﾞ', N'バ'),
  (N'ハ', N'ﾟ', N'パ'),
  (N'ヒ', N'ﾞ', N'ビ'),
  (N'ヒ', N'ﾟ', N'ピ'),
  (N'フ', N'ﾞ', N'ブ'),
  (N'フ', N'ﾟ', N'プ'),
  (N'ヘ', N'ﾞ', N'ベ'),
  (N'ヘ', N'ﾟ', N'ペ'),
  (N'ホ', N'ﾞ', N'ボ'),
  (N'ホ', N'ﾟ', N'ポ'),
  (N'ワ', N'ﾞ', N'ヷ'),
  (N'ヰ', N'ﾞ', N'ヸ'),
  (N'ヱ', N'ﾞ', N'ヹ'),
  (N'ヲ', N'ﾞ', N'ヺ'),
  (N'ヽ', N'ﾞ', N'ヾ');
GO
INSERT INTO hikarikit.nayose_loose (ch, to_text) VALUES
  (N'ぁ', N'あ'),
  (N'ぃ', N'い'),
  (N'ぅ', N'う'),
  (N'ぇ', N'え'),
  (N'ぉ', N'お'),
  (N'が', N'か'),
  (N'ぎ', N'き'),
  (N'ぐ', N'く'),
  (N'げ', N'け'),
  (N'ご', N'こ'),
  (N'ざ', N'さ'),
  (N'じ', N'し'),
  (N'ず', N'す'),
  (N'ぜ', N'せ'),
  (N'ぞ', N'そ'),
  (N'だ', N'た'),
  (N'ぢ', N'し'),
  (N'っ', N'つ'),
  (N'づ', N'す'),
  (N'で', N'て'),
  (N'ど', N'と'),
  (N'ば', N'は'),
  (N'ぱ', N'は'),
  (N'び', N'ひ'),
  (N'ぴ', N'ひ'),
  (N'ぶ', N'ふ'),
  (N'ぷ', N'ふ'),
  (N'べ', N'へ'),
  (N'ぺ', N'へ'),
  (N'ぼ', N'ほ'),
  (N'ぽ', N'ほ'),
  (N'ゃ', N'や'),
  (N'ゅ', N'ゆ'),
  (N'ょ', N'よ'),
  (N'ゎ', N'わ'),
  (N'ゐ', N'い'),
  (N'ゑ', N'え'),
  (N'を', N'お'),
  (N'ゔ', N'ふ'),
  (N'ゕ', N'か'),
  (N'ゖ', N'け'),
  (NCHAR(12441), N''),
  (NCHAR(12442), N''),
  (N'゛', N''),
  (N'゜', N''),
  (N'ゞ', N'ゝ'),
  (N'ァ', N'ア'),
  (N'ィ', N'イ'),
  (N'ゥ', N'ウ'),
  (N'ェ', N'エ'),
  (N'ォ', N'オ'),
  (N'ガ', N'カ'),
  (N'ギ', N'キ'),
  (N'グ', N'ク'),
  (N'ゲ', N'ケ'),
  (N'ゴ', N'コ'),
  (N'ザ', N'サ'),
  (N'ジ', N'シ'),
  (N'ズ', N'ス'),
  (N'ゼ', N'セ'),
  (N'ゾ', N'ソ'),
  (N'ダ', N'タ'),
  (N'ヂ', N'シ'),
  (N'ッ', N'ツ'),
  (N'ヅ', N'ス'),
  (N'デ', N'テ'),
  (N'ド', N'ト'),
  (N'バ', N'ハ'),
  (N'パ', N'ハ'),
  (N'ビ', N'ヒ'),
  (N'ピ', N'ヒ'),
  (N'ブ', N'フ'),
  (N'プ', N'フ'),
  (N'ベ', N'ヘ'),
  (N'ペ', N'ヘ'),
  (N'ボ', N'ホ'),
  (N'ポ', N'ホ'),
  (N'ャ', N'ヤ'),
  (N'ュ', N'ユ'),
  (N'ョ', N'ヨ'),
  (N'ヮ', N'ワ'),
  (N'ヰ', N'イ'),
  (N'ヱ', N'エ'),
  (N'ヲ', N'オ'),
  (N'ヴ', N'フ'),
  (N'ヵ', N'カ'),
  (N'ヶ', N'ケ'),
  (N'ヷ', N'ハ'),
  (N'ヸ', N'ヒ'),
  (N'ヹ', N'ヘ'),
  (N'ヺ', N'ホ'),
  (N'ー', N''),
  (N'ヾ', N'ヽ');
GO
INSERT INTO hikarikit.nayose_corp (id, formal) VALUES
  (1, N'株式会社'),
  (2, N'有限会社'),
  (3, N'合名会社'),
  (4, N'合資会社'),
  (5, N'合同会社'),
  (6, N'相互会社'),
  (7, N'社団法人'),
  (8, N'財団法人'),
  (9, N'一般社団法人'),
  (10, N'一般財団法人'),
  (11, N'公益社団法人'),
  (12, N'公益財団法人'),
  (13, N'特定非営利活動法人'),
  (14, N'医療法人'),
  (15, N'医療法人社団'),
  (16, N'医療法人財団'),
  (17, N'社会医療法人'),
  (18, N'社会福祉法人'),
  (19, N'学校法人'),
  (20, N'宗教法人'),
  (21, N'更生保護法人'),
  (22, N'独立行政法人'),
  (23, N'地方独立行政法人'),
  (24, N'中期目標管理法人'),
  (25, N'国立研究開発法人'),
  (26, N'行政執行法人'),
  (27, N'国立大学法人'),
  (28, N'公立大学法人'),
  (29, N'弁護士法人'),
  (30, N'行政書士法人'),
  (31, N'司法書士法人'),
  (32, N'税理士法人'),
  (33, N'社会保険労務士法人'),
  (34, N'農事組合法人'),
  (35, N'管理組合法人'),
  (36, N'有限責任中間法人'),
  (37, N'無限責任中間法人'),
  (38, N'有限責任事業組合'),
  (39, N'協同組合'),
  (40, N'農業協同組合'),
  (41, N'漁業協同組合'),
  (42, N'生活協同組合'),
  (43, N'信用金庫');
GO
INSERT INTO hikarikit.nayose_corp_variant (ord, norm, id, pos)
SELECT ROW_NUMBER() OVER (ORDER BY v.id, v.k), hikarikit._nayose_normalize(v.s, 7), v.id, v.pos
  FROM (VALUES
    (1, 0, N'株式会社', N'A'),
    (1, 1, N'(株)', N'A'),
    (1, 2, N'カ)', N'F'),
    (1, 3, N'(カ', N'B'),
    (2, 0, N'有限会社', N'A'),
    (2, 1, N'(有)', N'A'),
    (2, 2, N'ユ)', N'F'),
    (2, 3, N'(ユ', N'B'),
    (3, 0, N'合名会社', N'A'),
    (3, 1, N'(名)', N'A'),
    (3, 2, N'メ)', N'F'),
    (3, 3, N'(メ', N'B'),
    (4, 0, N'合資会社', N'A'),
    (4, 1, N'(資)', N'A'),
    (4, 2, N'シ)', N'F'),
    (4, 3, N'(シ', N'B'),
    (5, 0, N'合同会社', N'A'),
    (5, 1, N'(同)', N'A'),
    (5, 2, N'ド)', N'F'),
    (5, 3, N'(ド', N'B'),
    (6, 0, N'相互会社', N'A'),
    (6, 1, N'(相)', N'A'),
    (6, 2, N'ソ)', N'F'),
    (6, 3, N'(ソ', N'B'),
    (7, 0, N'社団法人', N'A'),
    (7, 1, N'(社)', N'A'),
    (7, 2, N'シヤ)', N'F'),
    (7, 3, N'(シヤ', N'B'),
    (8, 0, N'財団法人', N'A'),
    (8, 1, N'(財)', N'A'),
    (8, 2, N'ザイ)', N'F'),
    (8, 3, N'(ザイ', N'B'),
    (9, 0, N'一般社団法人', N'A'),
    (9, 1, N'(一社)', N'A'),
    (9, 2, N'シヤ)', N'F'),
    (9, 3, N'(シヤ', N'B'),
    (10, 0, N'一般財団法人', N'A'),
    (10, 1, N'(一財)', N'A'),
    (10, 2, N'ザイ)', N'F'),
    (10, 3, N'(ザイ', N'B'),
    (11, 0, N'公益社団法人', N'A'),
    (11, 1, N'(公社)', N'A'),
    (11, 2, N'シヤ)', N'F'),
    (11, 3, N'(シヤ', N'B'),
    (12, 0, N'公益財団法人', N'A'),
    (12, 1, N'(公財)', N'A'),
    (12, 2, N'ザイ)', N'F'),
    (12, 3, N'(ザイ', N'B'),
    (13, 0, N'特定非営利活動法人', N'A'),
    (13, 1, N'(特非)', N'A'),
    (13, 2, N'トクヒ)', N'F'),
    (13, 3, N'(トクヒ', N'B'),
    (14, 0, N'医療法人', N'A'),
    (14, 1, N'(医)', N'A'),
    (14, 2, N'イ)', N'F'),
    (14, 3, N'(イ', N'B'),
    (15, 0, N'医療法人社団', N'A'),
    (15, 1, N'イ)', N'F'),
    (15, 2, N'(イ', N'B'),
    (16, 0, N'医療法人財団', N'A'),
    (16, 1, N'イ)', N'F'),
    (16, 2, N'(イ', N'B'),
    (17, 0, N'社会医療法人', N'A'),
    (17, 1, N'イ)', N'F'),
    (17, 2, N'(イ', N'B'),
    (18, 0, N'社会福祉法人', N'A'),
    (18, 1, N'(福)', N'A'),
    (18, 2, N'フク)', N'F'),
    (18, 3, N'(フク', N'B'),
    (19, 0, N'学校法人', N'A'),
    (19, 1, N'(学)', N'A'),
    (19, 2, N'ガク)', N'F'),
    (19, 3, N'(ガク', N'B'),
    (20, 0, N'宗教法人', N'A'),
    (20, 1, N'(宗)', N'A'),
    (20, 2, N'シユウ)', N'F'),
    (20, 3, N'(シユウ', N'B'),
    (21, 0, N'更生保護法人', N'A'),
    (21, 1, N'ホゴ)', N'F'),
    (21, 2, N'(ホゴ', N'B'),
    (22, 0, N'独立行政法人', N'A'),
    (22, 1, N'ドク)', N'F'),
    (22, 2, N'(ドク', N'B'),
    (23, 0, N'地方独立行政法人', N'A'),
    (23, 1, N'チドク)', N'F'),
    (23, 2, N'(チドク', N'B'),
    (24, 0, N'中期目標管理法人', N'A'),
    (24, 1, N'モク)', N'F'),
    (24, 2, N'(モク', N'B'),
    (25, 0, N'国立研究開発法人', N'A'),
    (25, 1, N'ケン)', N'F'),
    (25, 2, N'(ケン', N'B'),
    (26, 0, N'行政執行法人', N'A'),
    (26, 1, N'シツ)', N'F'),
    (26, 2, N'(シツ', N'B'),
    (27, 0, N'国立大学法人', N'A'),
    (27, 1, N'ダイ)', N'F'),
    (27, 2, N'(ダイ', N'B'),
    (28, 0, N'公立大学法人', N'A'),
    (28, 1, N'ダイ)', N'F'),
    (28, 2, N'(ダイ', N'B'),
    (29, 0, N'弁護士法人', N'A'),
    (29, 1, N'ベン)', N'F'),
    (29, 2, N'(ベン', N'B'),
    (30, 0, N'行政書士法人', N'A'),
    (30, 1, N'ギヨ)', N'F'),
    (30, 2, N'(ギヨ', N'B'),
    (31, 0, N'司法書士法人', N'A'),
    (31, 1, N'シホウ)', N'F'),
    (31, 2, N'(シホウ', N'B'),
    (32, 0, N'税理士法人', N'A'),
    (32, 1, N'ゼイ)', N'F'),
    (32, 2, N'(ゼイ', N'B'),
    (33, 0, N'社会保険労務士法人', N'A'),
    (33, 1, N'ロウム)', N'F'),
    (33, 2, N'(ロウム', N'B'),
    (34, 0, N'農事組合法人', N'A'),
    (34, 1, N'ノウ)', N'F'),
    (34, 2, N'(ノウ', N'B'),
    (35, 0, N'管理組合法人', N'A'),
    (35, 1, N'カンリ)', N'F'),
    (35, 2, N'(カンリ', N'B'),
    (36, 0, N'有限責任中間法人', N'A'),
    (36, 1, N'チユウ)', N'F'),
    (36, 2, N'(チユウ', N'B'),
    (37, 0, N'無限責任中間法人', N'A'),
    (37, 1, N'チユウ)', N'F'),
    (37, 2, N'(チユウ', N'B'),
    (38, 0, N'有限責任事業組合', N'A'),
    (39, 0, N'協同組合', N'A'),
    (39, 1, N'(協)', N'A'),
    (40, 0, N'農業協同組合', N'A'),
    (41, 0, N'漁業協同組合', N'A'),
    (42, 0, N'生活協同組合', N'A'),
    (43, 0, N'信用金庫', N'A')
  ) AS v(id, k, s, pos);
GO

-- ==== 93_data_dates_calendar.sql ====
-- JP Hikari Kit SQL 版（SQL Server）: 祝日の表（1955〜2099 年。dates_calendar 用）
-- tools/sql/gen_dates_ext.py で生成。手で編集しない。
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DELETE FROM hikarikit.calendar_holiday;
GO
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  (CAST('1955-01-01' AS date), N'元日'),
  (CAST('1955-01-15' AS date), N'成人の日'),
  (CAST('1955-03-21' AS date), N'春分の日'),
  (CAST('1955-04-29' AS date), N'天皇誕生日'),
  (CAST('1955-05-03' AS date), N'憲法記念日'),
  (CAST('1955-05-05' AS date), N'こどもの日'),
  (CAST('1955-09-24' AS date), N'秋分の日'),
  (CAST('1955-11-03' AS date), N'文化の日'),
  (CAST('1955-11-23' AS date), N'勤労感謝の日'),
  (CAST('1956-01-01' AS date), N'元日'),
  (CAST('1956-01-15' AS date), N'成人の日'),
  (CAST('1956-03-21' AS date), N'春分の日'),
  (CAST('1956-04-29' AS date), N'天皇誕生日'),
  (CAST('1956-05-03' AS date), N'憲法記念日'),
  (CAST('1956-05-05' AS date), N'こどもの日'),
  (CAST('1956-09-23' AS date), N'秋分の日'),
  (CAST('1956-11-03' AS date), N'文化の日'),
  (CAST('1956-11-23' AS date), N'勤労感謝の日'),
  (CAST('1957-01-01' AS date), N'元日'),
  (CAST('1957-01-15' AS date), N'成人の日'),
  (CAST('1957-03-21' AS date), N'春分の日'),
  (CAST('1957-04-29' AS date), N'天皇誕生日'),
  (CAST('1957-05-03' AS date), N'憲法記念日'),
  (CAST('1957-05-05' AS date), N'こどもの日'),
  (CAST('1957-09-23' AS date), N'秋分の日'),
  (CAST('1957-11-03' AS date), N'文化の日'),
  (CAST('1957-11-23' AS date), N'勤労感謝の日'),
  (CAST('1958-01-01' AS date), N'元日'),
  (CAST('1958-01-15' AS date), N'成人の日'),
  (CAST('1958-03-21' AS date), N'春分の日'),
  (CAST('1958-04-29' AS date), N'天皇誕生日'),
  (CAST('1958-05-03' AS date), N'憲法記念日'),
  (CAST('1958-05-05' AS date), N'こどもの日'),
  (CAST('1958-09-23' AS date), N'秋分の日'),
  (CAST('1958-11-03' AS date), N'文化の日'),
  (CAST('1958-11-23' AS date), N'勤労感謝の日'),
  (CAST('1959-01-01' AS date), N'元日'),
  (CAST('1959-01-15' AS date), N'成人の日'),
  (CAST('1959-03-21' AS date), N'春分の日'),
  (CAST('1959-04-10' AS date), N'結婚の儀'),
  (CAST('1959-04-29' AS date), N'天皇誕生日'),
  (CAST('1959-05-03' AS date), N'憲法記念日'),
  (CAST('1959-05-05' AS date), N'こどもの日'),
  (CAST('1959-09-24' AS date), N'秋分の日'),
  (CAST('1959-11-03' AS date), N'文化の日'),
  (CAST('1959-11-23' AS date), N'勤労感謝の日'),
  (CAST('1960-01-01' AS date), N'元日'),
  (CAST('1960-01-15' AS date), N'成人の日'),
  (CAST('1960-03-20' AS date), N'春分の日'),
  (CAST('1960-04-29' AS date), N'天皇誕生日'),
  (CAST('1960-05-03' AS date), N'憲法記念日'),
  (CAST('1960-05-05' AS date), N'こどもの日'),
  (CAST('1960-09-23' AS date), N'秋分の日'),
  (CAST('1960-11-03' AS date), N'文化の日'),
  (CAST('1960-11-23' AS date), N'勤労感謝の日'),
  (CAST('1961-01-01' AS date), N'元日'),
  (CAST('1961-01-15' AS date), N'成人の日'),
  (CAST('1961-03-21' AS date), N'春分の日'),
  (CAST('1961-04-29' AS date), N'天皇誕生日'),
  (CAST('1961-05-03' AS date), N'憲法記念日'),
  (CAST('1961-05-05' AS date), N'こどもの日'),
  (CAST('1961-09-23' AS date), N'秋分の日'),
  (CAST('1961-11-03' AS date), N'文化の日'),
  (CAST('1961-11-23' AS date), N'勤労感謝の日'),
  (CAST('1962-01-01' AS date), N'元日'),
  (CAST('1962-01-15' AS date), N'成人の日'),
  (CAST('1962-03-21' AS date), N'春分の日'),
  (CAST('1962-04-29' AS date), N'天皇誕生日'),
  (CAST('1962-05-03' AS date), N'憲法記念日'),
  (CAST('1962-05-05' AS date), N'こどもの日'),
  (CAST('1962-09-23' AS date), N'秋分の日'),
  (CAST('1962-11-03' AS date), N'文化の日'),
  (CAST('1962-11-23' AS date), N'勤労感謝の日'),
  (CAST('1963-01-01' AS date), N'元日'),
  (CAST('1963-01-15' AS date), N'成人の日'),
  (CAST('1963-03-21' AS date), N'春分の日'),
  (CAST('1963-04-29' AS date), N'天皇誕生日'),
  (CAST('1963-05-03' AS date), N'憲法記念日'),
  (CAST('1963-05-05' AS date), N'こどもの日'),
  (CAST('1963-09-24' AS date), N'秋分の日'),
  (CAST('1963-11-03' AS date), N'文化の日'),
  (CAST('1963-11-23' AS date), N'勤労感謝の日'),
  (CAST('1964-01-01' AS date), N'元日'),
  (CAST('1964-01-15' AS date), N'成人の日'),
  (CAST('1964-03-20' AS date), N'春分の日'),
  (CAST('1964-04-29' AS date), N'天皇誕生日'),
  (CAST('1964-05-03' AS date), N'憲法記念日'),
  (CAST('1964-05-05' AS date), N'こどもの日'),
  (CAST('1964-09-23' AS date), N'秋分の日'),
  (CAST('1964-11-03' AS date), N'文化の日'),
  (CAST('1964-11-23' AS date), N'勤労感謝の日'),
  (CAST('1965-01-01' AS date), N'元日'),
  (CAST('1965-01-15' AS date), N'成人の日'),
  (CAST('1965-03-21' AS date), N'春分の日'),
  (CAST('1965-04-29' AS date), N'天皇誕生日'),
  (CAST('1965-05-03' AS date), N'憲法記念日'),
  (CAST('1965-05-05' AS date), N'こどもの日'),
  (CAST('1965-09-23' AS date), N'秋分の日'),
  (CAST('1965-11-03' AS date), N'文化の日'),
  (CAST('1965-11-23' AS date), N'勤労感謝の日'),
  (CAST('1966-01-01' AS date), N'元日'),
  (CAST('1966-01-15' AS date), N'成人の日'),
  (CAST('1966-03-21' AS date), N'春分の日'),
  (CAST('1966-04-29' AS date), N'天皇誕生日'),
  (CAST('1966-05-03' AS date), N'憲法記念日'),
  (CAST('1966-05-05' AS date), N'こどもの日'),
  (CAST('1966-09-15' AS date), N'敬老の日'),
  (CAST('1966-09-23' AS date), N'秋分の日'),
  (CAST('1966-10-10' AS date), N'体育の日'),
  (CAST('1966-11-03' AS date), N'文化の日'),
  (CAST('1966-11-23' AS date), N'勤労感謝の日'),
  (CAST('1967-01-01' AS date), N'元日'),
  (CAST('1967-01-15' AS date), N'成人の日'),
  (CAST('1967-02-11' AS date), N'建国記念の日'),
  (CAST('1967-03-21' AS date), N'春分の日'),
  (CAST('1967-04-29' AS date), N'天皇誕生日'),
  (CAST('1967-05-03' AS date), N'憲法記念日'),
  (CAST('1967-05-05' AS date), N'こどもの日'),
  (CAST('1967-09-15' AS date), N'敬老の日'),
  (CAST('1967-09-24' AS date), N'秋分の日'),
  (CAST('1967-10-10' AS date), N'体育の日'),
  (CAST('1967-11-03' AS date), N'文化の日'),
  (CAST('1967-11-23' AS date), N'勤労感謝の日'),
  (CAST('1968-01-01' AS date), N'元日'),
  (CAST('1968-01-15' AS date), N'成人の日'),
  (CAST('1968-02-11' AS date), N'建国記念の日'),
  (CAST('1968-03-20' AS date), N'春分の日'),
  (CAST('1968-04-29' AS date), N'天皇誕生日'),
  (CAST('1968-05-03' AS date), N'憲法記念日'),
  (CAST('1968-05-05' AS date), N'こどもの日'),
  (CAST('1968-09-15' AS date), N'敬老の日'),
  (CAST('1968-09-23' AS date), N'秋分の日'),
  (CAST('1968-10-10' AS date), N'体育の日'),
  (CAST('1968-11-03' AS date), N'文化の日'),
  (CAST('1968-11-23' AS date), N'勤労感謝の日'),
  (CAST('1969-01-01' AS date), N'元日'),
  (CAST('1969-01-15' AS date), N'成人の日'),
  (CAST('1969-02-11' AS date), N'建国記念の日'),
  (CAST('1969-03-21' AS date), N'春分の日'),
  (CAST('1969-04-29' AS date), N'天皇誕生日'),
  (CAST('1969-05-03' AS date), N'憲法記念日'),
  (CAST('1969-05-05' AS date), N'こどもの日'),
  (CAST('1969-09-15' AS date), N'敬老の日'),
  (CAST('1969-09-23' AS date), N'秋分の日'),
  (CAST('1969-10-10' AS date), N'体育の日'),
  (CAST('1969-11-03' AS date), N'文化の日'),
  (CAST('1969-11-23' AS date), N'勤労感謝の日'),
  (CAST('1970-01-01' AS date), N'元日'),
  (CAST('1970-01-15' AS date), N'成人の日'),
  (CAST('1970-02-11' AS date), N'建国記念の日'),
  (CAST('1970-03-21' AS date), N'春分の日'),
  (CAST('1970-04-29' AS date), N'天皇誕生日'),
  (CAST('1970-05-03' AS date), N'憲法記念日'),
  (CAST('1970-05-05' AS date), N'こどもの日'),
  (CAST('1970-09-15' AS date), N'敬老の日'),
  (CAST('1970-09-23' AS date), N'秋分の日'),
  (CAST('1970-10-10' AS date), N'体育の日'),
  (CAST('1970-11-03' AS date), N'文化の日'),
  (CAST('1970-11-23' AS date), N'勤労感謝の日'),
  (CAST('1971-01-01' AS date), N'元日'),
  (CAST('1971-01-15' AS date), N'成人の日'),
  (CAST('1971-02-11' AS date), N'建国記念の日'),
  (CAST('1971-03-21' AS date), N'春分の日'),
  (CAST('1971-04-29' AS date), N'天皇誕生日'),
  (CAST('1971-05-03' AS date), N'憲法記念日'),
  (CAST('1971-05-05' AS date), N'こどもの日'),
  (CAST('1971-09-15' AS date), N'敬老の日'),
  (CAST('1971-09-24' AS date), N'秋分の日'),
  (CAST('1971-10-10' AS date), N'体育の日'),
  (CAST('1971-11-03' AS date), N'文化の日'),
  (CAST('1971-11-23' AS date), N'勤労感謝の日'),
  (CAST('1972-01-01' AS date), N'元日'),
  (CAST('1972-01-15' AS date), N'成人の日'),
  (CAST('1972-02-11' AS date), N'建国記念の日'),
  (CAST('1972-03-20' AS date), N'春分の日'),
  (CAST('1972-04-29' AS date), N'天皇誕生日'),
  (CAST('1972-05-03' AS date), N'憲法記念日'),
  (CAST('1972-05-05' AS date), N'こどもの日'),
  (CAST('1972-09-15' AS date), N'敬老の日'),
  (CAST('1972-09-23' AS date), N'秋分の日'),
  (CAST('1972-10-10' AS date), N'体育の日'),
  (CAST('1972-11-03' AS date), N'文化の日'),
  (CAST('1972-11-23' AS date), N'勤労感謝の日'),
  (CAST('1973-01-01' AS date), N'元日'),
  (CAST('1973-01-15' AS date), N'成人の日'),
  (CAST('1973-02-11' AS date), N'建国記念の日'),
  (CAST('1973-03-21' AS date), N'春分の日'),
  (CAST('1973-04-29' AS date), N'天皇誕生日'),
  (CAST('1973-04-30' AS date), N'休日'),
  (CAST('1973-05-03' AS date), N'憲法記念日'),
  (CAST('1973-05-05' AS date), N'こどもの日'),
  (CAST('1973-09-15' AS date), N'敬老の日'),
  (CAST('1973-09-23' AS date), N'秋分の日'),
  (CAST('1973-09-24' AS date), N'休日'),
  (CAST('1973-10-10' AS date), N'体育の日'),
  (CAST('1973-11-03' AS date), N'文化の日'),
  (CAST('1973-11-23' AS date), N'勤労感謝の日'),
  (CAST('1974-01-01' AS date), N'元日'),
  (CAST('1974-01-15' AS date), N'成人の日'),
  (CAST('1974-02-11' AS date), N'建国記念の日'),
  (CAST('1974-03-21' AS date), N'春分の日'),
  (CAST('1974-04-29' AS date), N'天皇誕生日'),
  (CAST('1974-05-03' AS date), N'憲法記念日'),
  (CAST('1974-05-05' AS date), N'こどもの日'),
  (CAST('1974-05-06' AS date), N'休日'),
  (CAST('1974-09-15' AS date), N'敬老の日'),
  (CAST('1974-09-16' AS date), N'休日'),
  (CAST('1974-09-23' AS date), N'秋分の日'),
  (CAST('1974-10-10' AS date), N'体育の日'),
  (CAST('1974-11-03' AS date), N'文化の日'),
  (CAST('1974-11-04' AS date), N'休日'),
  (CAST('1974-11-23' AS date), N'勤労感謝の日'),
  (CAST('1975-01-01' AS date), N'元日'),
  (CAST('1975-01-15' AS date), N'成人の日'),
  (CAST('1975-02-11' AS date), N'建国記念の日'),
  (CAST('1975-03-21' AS date), N'春分の日'),
  (CAST('1975-04-29' AS date), N'天皇誕生日'),
  (CAST('1975-05-03' AS date), N'憲法記念日'),
  (CAST('1975-05-05' AS date), N'こどもの日'),
  (CAST('1975-09-15' AS date), N'敬老の日'),
  (CAST('1975-09-24' AS date), N'秋分の日'),
  (CAST('1975-10-10' AS date), N'体育の日'),
  (CAST('1975-11-03' AS date), N'文化の日'),
  (CAST('1975-11-23' AS date), N'勤労感謝の日'),
  (CAST('1975-11-24' AS date), N'休日'),
  (CAST('1976-01-01' AS date), N'元日'),
  (CAST('1976-01-15' AS date), N'成人の日'),
  (CAST('1976-02-11' AS date), N'建国記念の日'),
  (CAST('1976-03-20' AS date), N'春分の日'),
  (CAST('1976-04-29' AS date), N'天皇誕生日'),
  (CAST('1976-05-03' AS date), N'憲法記念日'),
  (CAST('1976-05-05' AS date), N'こどもの日'),
  (CAST('1976-09-15' AS date), N'敬老の日'),
  (CAST('1976-09-23' AS date), N'秋分の日'),
  (CAST('1976-10-10' AS date), N'体育の日'),
  (CAST('1976-10-11' AS date), N'休日'),
  (CAST('1976-11-03' AS date), N'文化の日'),
  (CAST('1976-11-23' AS date), N'勤労感謝の日'),
  (CAST('1977-01-01' AS date), N'元日'),
  (CAST('1977-01-15' AS date), N'成人の日'),
  (CAST('1977-02-11' AS date), N'建国記念の日'),
  (CAST('1977-03-21' AS date), N'春分の日'),
  (CAST('1977-04-29' AS date), N'天皇誕生日'),
  (CAST('1977-05-03' AS date), N'憲法記念日'),
  (CAST('1977-05-05' AS date), N'こどもの日'),
  (CAST('1977-09-15' AS date), N'敬老の日'),
  (CAST('1977-09-23' AS date), N'秋分の日'),
  (CAST('1977-10-10' AS date), N'体育の日'),
  (CAST('1977-11-03' AS date), N'文化の日'),
  (CAST('1977-11-23' AS date), N'勤労感謝の日'),
  (CAST('1978-01-01' AS date), N'元日'),
  (CAST('1978-01-02' AS date), N'休日'),
  (CAST('1978-01-15' AS date), N'成人の日'),
  (CAST('1978-01-16' AS date), N'休日'),
  (CAST('1978-02-11' AS date), N'建国記念の日'),
  (CAST('1978-03-21' AS date), N'春分の日'),
  (CAST('1978-04-29' AS date), N'天皇誕生日'),
  (CAST('1978-05-03' AS date), N'憲法記念日'),
  (CAST('1978-05-05' AS date), N'こどもの日'),
  (CAST('1978-09-15' AS date), N'敬老の日'),
  (CAST('1978-09-23' AS date), N'秋分の日'),
  (CAST('1978-10-10' AS date), N'体育の日'),
  (CAST('1978-11-03' AS date), N'文化の日'),
  (CAST('1978-11-23' AS date), N'勤労感謝の日'),
  (CAST('1979-01-01' AS date), N'元日'),
  (CAST('1979-01-15' AS date), N'成人の日'),
  (CAST('1979-02-11' AS date), N'建国記念の日'),
  (CAST('1979-02-12' AS date), N'休日'),
  (CAST('1979-03-21' AS date), N'春分の日'),
  (CAST('1979-04-29' AS date), N'天皇誕生日'),
  (CAST('1979-04-30' AS date), N'休日'),
  (CAST('1979-05-03' AS date), N'憲法記念日'),
  (CAST('1979-05-05' AS date), N'こどもの日'),
  (CAST('1979-09-15' AS date), N'敬老の日'),
  (CAST('1979-09-24' AS date), N'秋分の日'),
  (CAST('1979-10-10' AS date), N'体育の日'),
  (CAST('1979-11-03' AS date), N'文化の日'),
  (CAST('1979-11-23' AS date), N'勤労感謝の日'),
  (CAST('1980-01-01' AS date), N'元日'),
  (CAST('1980-01-15' AS date), N'成人の日'),
  (CAST('1980-02-11' AS date), N'建国記念の日'),
  (CAST('1980-03-20' AS date), N'春分の日'),
  (CAST('1980-04-29' AS date), N'天皇誕生日'),
  (CAST('1980-05-03' AS date), N'憲法記念日'),
  (CAST('1980-05-05' AS date), N'こどもの日'),
  (CAST('1980-09-15' AS date), N'敬老の日'),
  (CAST('1980-09-23' AS date), N'秋分の日'),
  (CAST('1980-10-10' AS date), N'体育の日'),
  (CAST('1980-11-03' AS date), N'文化の日'),
  (CAST('1980-11-23' AS date), N'勤労感謝の日'),
  (CAST('1980-11-24' AS date), N'休日'),
  (CAST('1981-01-01' AS date), N'元日'),
  (CAST('1981-01-15' AS date), N'成人の日'),
  (CAST('1981-02-11' AS date), N'建国記念の日'),
  (CAST('1981-03-21' AS date), N'春分の日'),
  (CAST('1981-04-29' AS date), N'天皇誕生日'),
  (CAST('1981-05-03' AS date), N'憲法記念日'),
  (CAST('1981-05-04' AS date), N'休日'),
  (CAST('1981-05-05' AS date), N'こどもの日'),
  (CAST('1981-09-15' AS date), N'敬老の日'),
  (CAST('1981-09-23' AS date), N'秋分の日'),
  (CAST('1981-10-10' AS date), N'体育の日'),
  (CAST('1981-11-03' AS date), N'文化の日'),
  (CAST('1981-11-23' AS date), N'勤労感謝の日'),
  (CAST('1982-01-01' AS date), N'元日'),
  (CAST('1982-01-15' AS date), N'成人の日'),
  (CAST('1982-02-11' AS date), N'建国記念の日'),
  (CAST('1982-03-21' AS date), N'春分の日'),
  (CAST('1982-03-22' AS date), N'休日'),
  (CAST('1982-04-29' AS date), N'天皇誕生日'),
  (CAST('1982-05-03' AS date), N'憲法記念日'),
  (CAST('1982-05-05' AS date), N'こどもの日'),
  (CAST('1982-09-15' AS date), N'敬老の日'),
  (CAST('1982-09-23' AS date), N'秋分の日'),
  (CAST('1982-10-10' AS date), N'体育の日'),
  (CAST('1982-10-11' AS date), N'休日'),
  (CAST('1982-11-03' AS date), N'文化の日'),
  (CAST('1982-11-23' AS date), N'勤労感謝の日'),
  (CAST('1983-01-01' AS date), N'元日'),
  (CAST('1983-01-15' AS date), N'成人の日'),
  (CAST('1983-02-11' AS date), N'建国記念の日'),
  (CAST('1983-03-21' AS date), N'春分の日'),
  (CAST('1983-04-29' AS date), N'天皇誕生日'),
  (CAST('1983-05-03' AS date), N'憲法記念日'),
  (CAST('1983-05-05' AS date), N'こどもの日'),
  (CAST('1983-09-15' AS date), N'敬老の日'),
  (CAST('1983-09-23' AS date), N'秋分の日'),
  (CAST('1983-10-10' AS date), N'体育の日'),
  (CAST('1983-11-03' AS date), N'文化の日'),
  (CAST('1983-11-23' AS date), N'勤労感謝の日'),
  (CAST('1984-01-01' AS date), N'元日'),
  (CAST('1984-01-02' AS date), N'休日'),
  (CAST('1984-01-15' AS date), N'成人の日'),
  (CAST('1984-01-16' AS date), N'休日'),
  (CAST('1984-02-11' AS date), N'建国記念の日'),
  (CAST('1984-03-20' AS date), N'春分の日'),
  (CAST('1984-04-29' AS date), N'天皇誕生日'),
  (CAST('1984-04-30' AS date), N'休日'),
  (CAST('1984-05-03' AS date), N'憲法記念日'),
  (CAST('1984-05-05' AS date), N'こどもの日'),
  (CAST('1984-09-15' AS date), N'敬老の日'),
  (CAST('1984-09-23' AS date), N'秋分の日'),
  (CAST('1984-09-24' AS date), N'休日'),
  (CAST('1984-10-10' AS date), N'体育の日'),
  (CAST('1984-11-03' AS date), N'文化の日'),
  (CAST('1984-11-23' AS date), N'勤労感謝の日'),
  (CAST('1985-01-01' AS date), N'元日'),
  (CAST('1985-01-15' AS date), N'成人の日'),
  (CAST('1985-02-11' AS date), N'建国記念の日'),
  (CAST('1985-03-21' AS date), N'春分の日'),
  (CAST('1985-04-29' AS date), N'天皇誕生日'),
  (CAST('1985-05-03' AS date), N'憲法記念日'),
  (CAST('1985-05-05' AS date), N'こどもの日'),
  (CAST('1985-05-06' AS date), N'休日'),
  (CAST('1985-09-15' AS date), N'敬老の日'),
  (CAST('1985-09-16' AS date), N'休日'),
  (CAST('1985-09-23' AS date), N'秋分の日'),
  (CAST('1985-10-10' AS date), N'体育の日'),
  (CAST('1985-11-03' AS date), N'文化の日'),
  (CAST('1985-11-04' AS date), N'休日'),
  (CAST('1985-11-23' AS date), N'勤労感謝の日'),
  (CAST('1986-01-01' AS date), N'元日'),
  (CAST('1986-01-15' AS date), N'成人の日'),
  (CAST('1986-02-11' AS date), N'建国記念の日'),
  (CAST('1986-03-21' AS date), N'春分の日'),
  (CAST('1986-04-29' AS date), N'天皇誕生日'),
  (CAST('1986-05-03' AS date), N'憲法記念日'),
  (CAST('1986-05-05' AS date), N'こどもの日'),
  (CAST('1986-09-15' AS date), N'敬老の日'),
  (CAST('1986-09-23' AS date), N'秋分の日'),
  (CAST('1986-10-10' AS date), N'体育の日'),
  (CAST('1986-11-03' AS date), N'文化の日'),
  (CAST('1986-11-23' AS date), N'勤労感謝の日'),
  (CAST('1986-11-24' AS date), N'休日'),
  (CAST('1987-01-01' AS date), N'元日'),
  (CAST('1987-01-15' AS date), N'成人の日'),
  (CAST('1987-02-11' AS date), N'建国記念の日'),
  (CAST('1987-03-21' AS date), N'春分の日'),
  (CAST('1987-04-29' AS date), N'天皇誕生日'),
  (CAST('1987-05-03' AS date), N'憲法記念日'),
  (CAST('1987-05-04' AS date), N'休日'),
  (CAST('1987-05-05' AS date), N'こどもの日'),
  (CAST('1987-09-15' AS date), N'敬老の日'),
  (CAST('1987-09-23' AS date), N'秋分の日'),
  (CAST('1987-10-10' AS date), N'体育の日'),
  (CAST('1987-11-03' AS date), N'文化の日'),
  (CAST('1987-11-23' AS date), N'勤労感謝の日'),
  (CAST('1988-01-01' AS date), N'元日'),
  (CAST('1988-01-15' AS date), N'成人の日'),
  (CAST('1988-02-11' AS date), N'建国記念の日'),
  (CAST('1988-03-20' AS date), N'春分の日'),
  (CAST('1988-03-21' AS date), N'休日'),
  (CAST('1988-04-29' AS date), N'天皇誕生日'),
  (CAST('1988-05-03' AS date), N'憲法記念日'),
  (CAST('1988-05-04' AS date), N'休日'),
  (CAST('1988-05-05' AS date), N'こどもの日'),
  (CAST('1988-09-15' AS date), N'敬老の日'),
  (CAST('1988-09-23' AS date), N'秋分の日'),
  (CAST('1988-10-10' AS date), N'体育の日'),
  (CAST('1988-11-03' AS date), N'文化の日'),
  (CAST('1988-11-23' AS date), N'勤労感謝の日'),
  (CAST('1989-01-01' AS date), N'元日'),
  (CAST('1989-01-02' AS date), N'休日'),
  (CAST('1989-01-15' AS date), N'成人の日'),
  (CAST('1989-01-16' AS date), N'休日'),
  (CAST('1989-02-11' AS date), N'建国記念の日'),
  (CAST('1989-02-24' AS date), N'大喪の礼'),
  (CAST('1989-03-21' AS date), N'春分の日'),
  (CAST('1989-04-29' AS date), N'みどりの日'),
  (CAST('1989-05-03' AS date), N'憲法記念日'),
  (CAST('1989-05-04' AS date), N'休日'),
  (CAST('1989-05-05' AS date), N'こどもの日'),
  (CAST('1989-09-15' AS date), N'敬老の日'),
  (CAST('1989-09-23' AS date), N'秋分の日'),
  (CAST('1989-10-10' AS date), N'体育の日'),
  (CAST('1989-11-03' AS date), N'文化の日'),
  (CAST('1989-11-23' AS date), N'勤労感謝の日'),
  (CAST('1989-12-23' AS date), N'天皇誕生日'),
  (CAST('1990-01-01' AS date), N'元日'),
  (CAST('1990-01-15' AS date), N'成人の日'),
  (CAST('1990-02-11' AS date), N'建国記念の日'),
  (CAST('1990-02-12' AS date), N'休日'),
  (CAST('1990-03-21' AS date), N'春分の日'),
  (CAST('1990-04-29' AS date), N'みどりの日'),
  (CAST('1990-04-30' AS date), N'休日'),
  (CAST('1990-05-03' AS date), N'憲法記念日'),
  (CAST('1990-05-04' AS date), N'休日'),
  (CAST('1990-05-05' AS date), N'こどもの日'),
  (CAST('1990-09-15' AS date), N'敬老の日'),
  (CAST('1990-09-23' AS date), N'秋分の日'),
  (CAST('1990-09-24' AS date), N'休日'),
  (CAST('1990-10-10' AS date), N'体育の日'),
  (CAST('1990-11-03' AS date), N'文化の日'),
  (CAST('1990-11-12' AS date), N'即位礼正殿の儀'),
  (CAST('1990-11-23' AS date), N'勤労感謝の日'),
  (CAST('1990-12-23' AS date), N'天皇誕生日'),
  (CAST('1990-12-24' AS date), N'休日'),
  (CAST('1991-01-01' AS date), N'元日'),
  (CAST('1991-01-15' AS date), N'成人の日'),
  (CAST('1991-02-11' AS date), N'建国記念の日'),
  (CAST('1991-03-21' AS date), N'春分の日'),
  (CAST('1991-04-29' AS date), N'みどりの日'),
  (CAST('1991-05-03' AS date), N'憲法記念日'),
  (CAST('1991-05-04' AS date), N'休日'),
  (CAST('1991-05-05' AS date), N'こどもの日'),
  (CAST('1991-05-06' AS date), N'休日'),
  (CAST('1991-09-15' AS date), N'敬老の日'),
  (CAST('1991-09-16' AS date), N'休日'),
  (CAST('1991-09-23' AS date), N'秋分の日'),
  (CAST('1991-10-10' AS date), N'体育の日'),
  (CAST('1991-11-03' AS date), N'文化の日'),
  (CAST('1991-11-04' AS date), N'休日'),
  (CAST('1991-11-23' AS date), N'勤労感謝の日'),
  (CAST('1991-12-23' AS date), N'天皇誕生日'),
  (CAST('1992-01-01' AS date), N'元日'),
  (CAST('1992-01-15' AS date), N'成人の日'),
  (CAST('1992-02-11' AS date), N'建国記念の日'),
  (CAST('1992-03-20' AS date), N'春分の日'),
  (CAST('1992-04-29' AS date), N'みどりの日'),
  (CAST('1992-05-03' AS date), N'憲法記念日'),
  (CAST('1992-05-04' AS date), N'休日'),
  (CAST('1992-05-05' AS date), N'こどもの日'),
  (CAST('1992-09-15' AS date), N'敬老の日'),
  (CAST('1992-09-23' AS date), N'秋分の日'),
  (CAST('1992-10-10' AS date), N'体育の日'),
  (CAST('1992-11-03' AS date), N'文化の日'),
  (CAST('1992-11-23' AS date), N'勤労感謝の日'),
  (CAST('1992-12-23' AS date), N'天皇誕生日'),
  (CAST('1993-01-01' AS date), N'元日'),
  (CAST('1993-01-15' AS date), N'成人の日'),
  (CAST('1993-02-11' AS date), N'建国記念の日'),
  (CAST('1993-03-20' AS date), N'春分の日'),
  (CAST('1993-04-29' AS date), N'みどりの日'),
  (CAST('1993-05-03' AS date), N'憲法記念日'),
  (CAST('1993-05-04' AS date), N'休日'),
  (CAST('1993-05-05' AS date), N'こどもの日'),
  (CAST('1993-06-09' AS date), N'結婚の儀'),
  (CAST('1993-09-15' AS date), N'敬老の日'),
  (CAST('1993-09-23' AS date), N'秋分の日'),
  (CAST('1993-10-10' AS date), N'体育の日'),
  (CAST('1993-10-11' AS date), N'休日'),
  (CAST('1993-11-03' AS date), N'文化の日'),
  (CAST('1993-11-23' AS date), N'勤労感謝の日'),
  (CAST('1993-12-23' AS date), N'天皇誕生日'),
  (CAST('1994-01-01' AS date), N'元日'),
  (CAST('1994-01-15' AS date), N'成人の日'),
  (CAST('1994-02-11' AS date), N'建国記念の日'),
  (CAST('1994-03-21' AS date), N'春分の日'),
  (CAST('1994-04-29' AS date), N'みどりの日'),
  (CAST('1994-05-03' AS date), N'憲法記念日'),
  (CAST('1994-05-04' AS date), N'休日'),
  (CAST('1994-05-05' AS date), N'こどもの日'),
  (CAST('1994-09-15' AS date), N'敬老の日'),
  (CAST('1994-09-23' AS date), N'秋分の日'),
  (CAST('1994-10-10' AS date), N'体育の日'),
  (CAST('1994-11-03' AS date), N'文化の日'),
  (CAST('1994-11-23' AS date), N'勤労感謝の日'),
  (CAST('1994-12-23' AS date), N'天皇誕生日'),
  (CAST('1995-01-01' AS date), N'元日'),
  (CAST('1995-01-02' AS date), N'休日');
GO
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  (CAST('1995-01-15' AS date), N'成人の日'),
  (CAST('1995-01-16' AS date), N'休日'),
  (CAST('1995-02-11' AS date), N'建国記念の日'),
  (CAST('1995-03-21' AS date), N'春分の日'),
  (CAST('1995-04-29' AS date), N'みどりの日'),
  (CAST('1995-05-03' AS date), N'憲法記念日'),
  (CAST('1995-05-04' AS date), N'休日'),
  (CAST('1995-05-05' AS date), N'こどもの日'),
  (CAST('1995-09-15' AS date), N'敬老の日'),
  (CAST('1995-09-23' AS date), N'秋分の日'),
  (CAST('1995-10-10' AS date), N'体育の日'),
  (CAST('1995-11-03' AS date), N'文化の日'),
  (CAST('1995-11-23' AS date), N'勤労感謝の日'),
  (CAST('1995-12-23' AS date), N'天皇誕生日'),
  (CAST('1996-01-01' AS date), N'元日'),
  (CAST('1996-01-15' AS date), N'成人の日'),
  (CAST('1996-02-11' AS date), N'建国記念の日'),
  (CAST('1996-02-12' AS date), N'休日'),
  (CAST('1996-03-20' AS date), N'春分の日'),
  (CAST('1996-04-29' AS date), N'みどりの日'),
  (CAST('1996-05-03' AS date), N'憲法記念日'),
  (CAST('1996-05-04' AS date), N'休日'),
  (CAST('1996-05-05' AS date), N'こどもの日'),
  (CAST('1996-05-06' AS date), N'休日'),
  (CAST('1996-07-20' AS date), N'海の日'),
  (CAST('1996-09-15' AS date), N'敬老の日'),
  (CAST('1996-09-16' AS date), N'休日'),
  (CAST('1996-09-23' AS date), N'秋分の日'),
  (CAST('1996-10-10' AS date), N'体育の日'),
  (CAST('1996-11-03' AS date), N'文化の日'),
  (CAST('1996-11-04' AS date), N'休日'),
  (CAST('1996-11-23' AS date), N'勤労感謝の日'),
  (CAST('1996-12-23' AS date), N'天皇誕生日'),
  (CAST('1997-01-01' AS date), N'元日'),
  (CAST('1997-01-15' AS date), N'成人の日'),
  (CAST('1997-02-11' AS date), N'建国記念の日'),
  (CAST('1997-03-20' AS date), N'春分の日'),
  (CAST('1997-04-29' AS date), N'みどりの日'),
  (CAST('1997-05-03' AS date), N'憲法記念日'),
  (CAST('1997-05-05' AS date), N'こどもの日'),
  (CAST('1997-07-20' AS date), N'海の日'),
  (CAST('1997-07-21' AS date), N'休日'),
  (CAST('1997-09-15' AS date), N'敬老の日'),
  (CAST('1997-09-23' AS date), N'秋分の日'),
  (CAST('1997-10-10' AS date), N'体育の日'),
  (CAST('1997-11-03' AS date), N'文化の日'),
  (CAST('1997-11-23' AS date), N'勤労感謝の日'),
  (CAST('1997-11-24' AS date), N'休日'),
  (CAST('1997-12-23' AS date), N'天皇誕生日'),
  (CAST('1998-01-01' AS date), N'元日'),
  (CAST('1998-01-15' AS date), N'成人の日'),
  (CAST('1998-02-11' AS date), N'建国記念の日'),
  (CAST('1998-03-21' AS date), N'春分の日'),
  (CAST('1998-04-29' AS date), N'みどりの日'),
  (CAST('1998-05-03' AS date), N'憲法記念日'),
  (CAST('1998-05-04' AS date), N'休日'),
  (CAST('1998-05-05' AS date), N'こどもの日'),
  (CAST('1998-07-20' AS date), N'海の日'),
  (CAST('1998-09-15' AS date), N'敬老の日'),
  (CAST('1998-09-23' AS date), N'秋分の日'),
  (CAST('1998-10-10' AS date), N'体育の日'),
  (CAST('1998-11-03' AS date), N'文化の日'),
  (CAST('1998-11-23' AS date), N'勤労感謝の日'),
  (CAST('1998-12-23' AS date), N'天皇誕生日'),
  (CAST('1999-01-01' AS date), N'元日'),
  (CAST('1999-01-15' AS date), N'成人の日'),
  (CAST('1999-02-11' AS date), N'建国記念の日'),
  (CAST('1999-03-21' AS date), N'春分の日'),
  (CAST('1999-03-22' AS date), N'休日'),
  (CAST('1999-04-29' AS date), N'みどりの日'),
  (CAST('1999-05-03' AS date), N'憲法記念日'),
  (CAST('1999-05-04' AS date), N'休日'),
  (CAST('1999-05-05' AS date), N'こどもの日'),
  (CAST('1999-07-20' AS date), N'海の日'),
  (CAST('1999-09-15' AS date), N'敬老の日'),
  (CAST('1999-09-23' AS date), N'秋分の日'),
  (CAST('1999-10-10' AS date), N'体育の日'),
  (CAST('1999-10-11' AS date), N'休日'),
  (CAST('1999-11-03' AS date), N'文化の日'),
  (CAST('1999-11-23' AS date), N'勤労感謝の日'),
  (CAST('1999-12-23' AS date), N'天皇誕生日'),
  (CAST('2000-01-01' AS date), N'元日'),
  (CAST('2000-01-10' AS date), N'成人の日'),
  (CAST('2000-02-11' AS date), N'建国記念の日'),
  (CAST('2000-03-20' AS date), N'春分の日'),
  (CAST('2000-04-29' AS date), N'みどりの日'),
  (CAST('2000-05-03' AS date), N'憲法記念日'),
  (CAST('2000-05-04' AS date), N'休日'),
  (CAST('2000-05-05' AS date), N'こどもの日'),
  (CAST('2000-07-20' AS date), N'海の日'),
  (CAST('2000-09-15' AS date), N'敬老の日'),
  (CAST('2000-09-23' AS date), N'秋分の日'),
  (CAST('2000-10-09' AS date), N'体育の日'),
  (CAST('2000-11-03' AS date), N'文化の日'),
  (CAST('2000-11-23' AS date), N'勤労感謝の日'),
  (CAST('2000-12-23' AS date), N'天皇誕生日'),
  (CAST('2001-01-01' AS date), N'元日'),
  (CAST('2001-01-08' AS date), N'成人の日'),
  (CAST('2001-02-11' AS date), N'建国記念の日'),
  (CAST('2001-02-12' AS date), N'休日'),
  (CAST('2001-03-20' AS date), N'春分の日'),
  (CAST('2001-04-29' AS date), N'みどりの日'),
  (CAST('2001-04-30' AS date), N'休日'),
  (CAST('2001-05-03' AS date), N'憲法記念日'),
  (CAST('2001-05-04' AS date), N'休日'),
  (CAST('2001-05-05' AS date), N'こどもの日'),
  (CAST('2001-07-20' AS date), N'海の日'),
  (CAST('2001-09-15' AS date), N'敬老の日'),
  (CAST('2001-09-23' AS date), N'秋分の日'),
  (CAST('2001-09-24' AS date), N'休日'),
  (CAST('2001-10-08' AS date), N'体育の日'),
  (CAST('2001-11-03' AS date), N'文化の日'),
  (CAST('2001-11-23' AS date), N'勤労感謝の日'),
  (CAST('2001-12-23' AS date), N'天皇誕生日'),
  (CAST('2001-12-24' AS date), N'休日'),
  (CAST('2002-01-01' AS date), N'元日'),
  (CAST('2002-01-14' AS date), N'成人の日'),
  (CAST('2002-02-11' AS date), N'建国記念の日'),
  (CAST('2002-03-21' AS date), N'春分の日'),
  (CAST('2002-04-29' AS date), N'みどりの日'),
  (CAST('2002-05-03' AS date), N'憲法記念日'),
  (CAST('2002-05-04' AS date), N'休日'),
  (CAST('2002-05-05' AS date), N'こどもの日'),
  (CAST('2002-05-06' AS date), N'休日'),
  (CAST('2002-07-20' AS date), N'海の日'),
  (CAST('2002-09-15' AS date), N'敬老の日'),
  (CAST('2002-09-16' AS date), N'休日'),
  (CAST('2002-09-23' AS date), N'秋分の日'),
  (CAST('2002-10-14' AS date), N'体育の日'),
  (CAST('2002-11-03' AS date), N'文化の日'),
  (CAST('2002-11-04' AS date), N'休日'),
  (CAST('2002-11-23' AS date), N'勤労感謝の日'),
  (CAST('2002-12-23' AS date), N'天皇誕生日'),
  (CAST('2003-01-01' AS date), N'元日'),
  (CAST('2003-01-13' AS date), N'成人の日'),
  (CAST('2003-02-11' AS date), N'建国記念の日'),
  (CAST('2003-03-21' AS date), N'春分の日'),
  (CAST('2003-04-29' AS date), N'みどりの日'),
  (CAST('2003-05-03' AS date), N'憲法記念日'),
  (CAST('2003-05-05' AS date), N'こどもの日'),
  (CAST('2003-07-21' AS date), N'海の日'),
  (CAST('2003-09-15' AS date), N'敬老の日'),
  (CAST('2003-09-23' AS date), N'秋分の日'),
  (CAST('2003-10-13' AS date), N'体育の日'),
  (CAST('2003-11-03' AS date), N'文化の日'),
  (CAST('2003-11-23' AS date), N'勤労感謝の日'),
  (CAST('2003-11-24' AS date), N'休日'),
  (CAST('2003-12-23' AS date), N'天皇誕生日'),
  (CAST('2004-01-01' AS date), N'元日'),
  (CAST('2004-01-12' AS date), N'成人の日'),
  (CAST('2004-02-11' AS date), N'建国記念の日'),
  (CAST('2004-03-20' AS date), N'春分の日'),
  (CAST('2004-04-29' AS date), N'みどりの日'),
  (CAST('2004-05-03' AS date), N'憲法記念日'),
  (CAST('2004-05-04' AS date), N'休日'),
  (CAST('2004-05-05' AS date), N'こどもの日'),
  (CAST('2004-07-19' AS date), N'海の日'),
  (CAST('2004-09-20' AS date), N'敬老の日'),
  (CAST('2004-09-23' AS date), N'秋分の日'),
  (CAST('2004-10-11' AS date), N'体育の日'),
  (CAST('2004-11-03' AS date), N'文化の日'),
  (CAST('2004-11-23' AS date), N'勤労感謝の日'),
  (CAST('2004-12-23' AS date), N'天皇誕生日'),
  (CAST('2005-01-01' AS date), N'元日'),
  (CAST('2005-01-10' AS date), N'成人の日'),
  (CAST('2005-02-11' AS date), N'建国記念の日'),
  (CAST('2005-03-20' AS date), N'春分の日'),
  (CAST('2005-03-21' AS date), N'休日'),
  (CAST('2005-04-29' AS date), N'みどりの日'),
  (CAST('2005-05-03' AS date), N'憲法記念日'),
  (CAST('2005-05-04' AS date), N'休日'),
  (CAST('2005-05-05' AS date), N'こどもの日'),
  (CAST('2005-07-18' AS date), N'海の日'),
  (CAST('2005-09-19' AS date), N'敬老の日'),
  (CAST('2005-09-23' AS date), N'秋分の日'),
  (CAST('2005-10-10' AS date), N'体育の日'),
  (CAST('2005-11-03' AS date), N'文化の日'),
  (CAST('2005-11-23' AS date), N'勤労感謝の日'),
  (CAST('2005-12-23' AS date), N'天皇誕生日'),
  (CAST('2006-01-01' AS date), N'元日'),
  (CAST('2006-01-02' AS date), N'休日'),
  (CAST('2006-01-09' AS date), N'成人の日'),
  (CAST('2006-02-11' AS date), N'建国記念の日'),
  (CAST('2006-03-21' AS date), N'春分の日'),
  (CAST('2006-04-29' AS date), N'みどりの日'),
  (CAST('2006-05-03' AS date), N'憲法記念日'),
  (CAST('2006-05-04' AS date), N'休日'),
  (CAST('2006-05-05' AS date), N'こどもの日'),
  (CAST('2006-07-17' AS date), N'海の日'),
  (CAST('2006-09-18' AS date), N'敬老の日'),
  (CAST('2006-09-23' AS date), N'秋分の日'),
  (CAST('2006-10-09' AS date), N'体育の日'),
  (CAST('2006-11-03' AS date), N'文化の日'),
  (CAST('2006-11-23' AS date), N'勤労感謝の日'),
  (CAST('2006-12-23' AS date), N'天皇誕生日'),
  (CAST('2007-01-01' AS date), N'元日'),
  (CAST('2007-01-08' AS date), N'成人の日'),
  (CAST('2007-02-11' AS date), N'建国記念の日'),
  (CAST('2007-02-12' AS date), N'休日'),
  (CAST('2007-03-21' AS date), N'春分の日'),
  (CAST('2007-04-29' AS date), N'昭和の日'),
  (CAST('2007-04-30' AS date), N'休日'),
  (CAST('2007-05-03' AS date), N'憲法記念日'),
  (CAST('2007-05-04' AS date), N'みどりの日'),
  (CAST('2007-05-05' AS date), N'こどもの日'),
  (CAST('2007-07-16' AS date), N'海の日'),
  (CAST('2007-09-17' AS date), N'敬老の日'),
  (CAST('2007-09-23' AS date), N'秋分の日'),
  (CAST('2007-09-24' AS date), N'休日'),
  (CAST('2007-10-08' AS date), N'体育の日'),
  (CAST('2007-11-03' AS date), N'文化の日'),
  (CAST('2007-11-23' AS date), N'勤労感謝の日'),
  (CAST('2007-12-23' AS date), N'天皇誕生日'),
  (CAST('2007-12-24' AS date), N'休日'),
  (CAST('2008-01-01' AS date), N'元日'),
  (CAST('2008-01-14' AS date), N'成人の日'),
  (CAST('2008-02-11' AS date), N'建国記念の日'),
  (CAST('2008-03-20' AS date), N'春分の日'),
  (CAST('2008-04-29' AS date), N'昭和の日'),
  (CAST('2008-05-03' AS date), N'憲法記念日'),
  (CAST('2008-05-04' AS date), N'みどりの日'),
  (CAST('2008-05-05' AS date), N'こどもの日'),
  (CAST('2008-05-06' AS date), N'休日'),
  (CAST('2008-07-21' AS date), N'海の日'),
  (CAST('2008-09-15' AS date), N'敬老の日'),
  (CAST('2008-09-23' AS date), N'秋分の日'),
  (CAST('2008-10-13' AS date), N'体育の日'),
  (CAST('2008-11-03' AS date), N'文化の日'),
  (CAST('2008-11-23' AS date), N'勤労感謝の日'),
  (CAST('2008-11-24' AS date), N'休日'),
  (CAST('2008-12-23' AS date), N'天皇誕生日'),
  (CAST('2009-01-01' AS date), N'元日'),
  (CAST('2009-01-12' AS date), N'成人の日'),
  (CAST('2009-02-11' AS date), N'建国記念の日'),
  (CAST('2009-03-20' AS date), N'春分の日'),
  (CAST('2009-04-29' AS date), N'昭和の日'),
  (CAST('2009-05-03' AS date), N'憲法記念日'),
  (CAST('2009-05-04' AS date), N'みどりの日'),
  (CAST('2009-05-05' AS date), N'こどもの日'),
  (CAST('2009-05-06' AS date), N'休日'),
  (CAST('2009-07-20' AS date), N'海の日'),
  (CAST('2009-09-21' AS date), N'敬老の日'),
  (CAST('2009-09-22' AS date), N'休日'),
  (CAST('2009-09-23' AS date), N'秋分の日'),
  (CAST('2009-10-12' AS date), N'体育の日'),
  (CAST('2009-11-03' AS date), N'文化の日'),
  (CAST('2009-11-23' AS date), N'勤労感謝の日'),
  (CAST('2009-12-23' AS date), N'天皇誕生日'),
  (CAST('2010-01-01' AS date), N'元日'),
  (CAST('2010-01-11' AS date), N'成人の日'),
  (CAST('2010-02-11' AS date), N'建国記念の日'),
  (CAST('2010-03-21' AS date), N'春分の日'),
  (CAST('2010-03-22' AS date), N'休日'),
  (CAST('2010-04-29' AS date), N'昭和の日'),
  (CAST('2010-05-03' AS date), N'憲法記念日'),
  (CAST('2010-05-04' AS date), N'みどりの日'),
  (CAST('2010-05-05' AS date), N'こどもの日'),
  (CAST('2010-07-19' AS date), N'海の日'),
  (CAST('2010-09-20' AS date), N'敬老の日'),
  (CAST('2010-09-23' AS date), N'秋分の日'),
  (CAST('2010-10-11' AS date), N'体育の日'),
  (CAST('2010-11-03' AS date), N'文化の日'),
  (CAST('2010-11-23' AS date), N'勤労感謝の日'),
  (CAST('2010-12-23' AS date), N'天皇誕生日'),
  (CAST('2011-01-01' AS date), N'元日'),
  (CAST('2011-01-10' AS date), N'成人の日'),
  (CAST('2011-02-11' AS date), N'建国記念の日'),
  (CAST('2011-03-21' AS date), N'春分の日'),
  (CAST('2011-04-29' AS date), N'昭和の日'),
  (CAST('2011-05-03' AS date), N'憲法記念日'),
  (CAST('2011-05-04' AS date), N'みどりの日'),
  (CAST('2011-05-05' AS date), N'こどもの日'),
  (CAST('2011-07-18' AS date), N'海の日'),
  (CAST('2011-09-19' AS date), N'敬老の日'),
  (CAST('2011-09-23' AS date), N'秋分の日'),
  (CAST('2011-10-10' AS date), N'体育の日'),
  (CAST('2011-11-03' AS date), N'文化の日'),
  (CAST('2011-11-23' AS date), N'勤労感謝の日'),
  (CAST('2011-12-23' AS date), N'天皇誕生日'),
  (CAST('2012-01-01' AS date), N'元日'),
  (CAST('2012-01-02' AS date), N'休日'),
  (CAST('2012-01-09' AS date), N'成人の日'),
  (CAST('2012-02-11' AS date), N'建国記念の日'),
  (CAST('2012-03-20' AS date), N'春分の日'),
  (CAST('2012-04-29' AS date), N'昭和の日'),
  (CAST('2012-04-30' AS date), N'休日'),
  (CAST('2012-05-03' AS date), N'憲法記念日'),
  (CAST('2012-05-04' AS date), N'みどりの日'),
  (CAST('2012-05-05' AS date), N'こどもの日'),
  (CAST('2012-07-16' AS date), N'海の日'),
  (CAST('2012-09-17' AS date), N'敬老の日'),
  (CAST('2012-09-22' AS date), N'秋分の日'),
  (CAST('2012-10-08' AS date), N'体育の日'),
  (CAST('2012-11-03' AS date), N'文化の日'),
  (CAST('2012-11-23' AS date), N'勤労感謝の日'),
  (CAST('2012-12-23' AS date), N'天皇誕生日'),
  (CAST('2012-12-24' AS date), N'休日'),
  (CAST('2013-01-01' AS date), N'元日'),
  (CAST('2013-01-14' AS date), N'成人の日'),
  (CAST('2013-02-11' AS date), N'建国記念の日'),
  (CAST('2013-03-20' AS date), N'春分の日'),
  (CAST('2013-04-29' AS date), N'昭和の日'),
  (CAST('2013-05-03' AS date), N'憲法記念日'),
  (CAST('2013-05-04' AS date), N'みどりの日'),
  (CAST('2013-05-05' AS date), N'こどもの日'),
  (CAST('2013-05-06' AS date), N'休日'),
  (CAST('2013-07-15' AS date), N'海の日'),
  (CAST('2013-09-16' AS date), N'敬老の日'),
  (CAST('2013-09-23' AS date), N'秋分の日'),
  (CAST('2013-10-14' AS date), N'体育の日'),
  (CAST('2013-11-03' AS date), N'文化の日'),
  (CAST('2013-11-04' AS date), N'休日'),
  (CAST('2013-11-23' AS date), N'勤労感謝の日'),
  (CAST('2013-12-23' AS date), N'天皇誕生日'),
  (CAST('2014-01-01' AS date), N'元日'),
  (CAST('2014-01-13' AS date), N'成人の日'),
  (CAST('2014-02-11' AS date), N'建国記念の日'),
  (CAST('2014-03-21' AS date), N'春分の日'),
  (CAST('2014-04-29' AS date), N'昭和の日'),
  (CAST('2014-05-03' AS date), N'憲法記念日'),
  (CAST('2014-05-04' AS date), N'みどりの日'),
  (CAST('2014-05-05' AS date), N'こどもの日'),
  (CAST('2014-05-06' AS date), N'休日'),
  (CAST('2014-07-21' AS date), N'海の日'),
  (CAST('2014-09-15' AS date), N'敬老の日'),
  (CAST('2014-09-23' AS date), N'秋分の日'),
  (CAST('2014-10-13' AS date), N'体育の日'),
  (CAST('2014-11-03' AS date), N'文化の日'),
  (CAST('2014-11-23' AS date), N'勤労感謝の日'),
  (CAST('2014-11-24' AS date), N'休日'),
  (CAST('2014-12-23' AS date), N'天皇誕生日'),
  (CAST('2015-01-01' AS date), N'元日'),
  (CAST('2015-01-12' AS date), N'成人の日'),
  (CAST('2015-02-11' AS date), N'建国記念の日'),
  (CAST('2015-03-21' AS date), N'春分の日'),
  (CAST('2015-04-29' AS date), N'昭和の日'),
  (CAST('2015-05-03' AS date), N'憲法記念日'),
  (CAST('2015-05-04' AS date), N'みどりの日'),
  (CAST('2015-05-05' AS date), N'こどもの日'),
  (CAST('2015-05-06' AS date), N'休日'),
  (CAST('2015-07-20' AS date), N'海の日'),
  (CAST('2015-09-21' AS date), N'敬老の日'),
  (CAST('2015-09-22' AS date), N'休日'),
  (CAST('2015-09-23' AS date), N'秋分の日'),
  (CAST('2015-10-12' AS date), N'体育の日'),
  (CAST('2015-11-03' AS date), N'文化の日'),
  (CAST('2015-11-23' AS date), N'勤労感謝の日'),
  (CAST('2015-12-23' AS date), N'天皇誕生日'),
  (CAST('2016-01-01' AS date), N'元日'),
  (CAST('2016-01-11' AS date), N'成人の日'),
  (CAST('2016-02-11' AS date), N'建国記念の日'),
  (CAST('2016-03-20' AS date), N'春分の日'),
  (CAST('2016-03-21' AS date), N'休日'),
  (CAST('2016-04-29' AS date), N'昭和の日'),
  (CAST('2016-05-03' AS date), N'憲法記念日'),
  (CAST('2016-05-04' AS date), N'みどりの日'),
  (CAST('2016-05-05' AS date), N'こどもの日'),
  (CAST('2016-07-18' AS date), N'海の日'),
  (CAST('2016-08-11' AS date), N'山の日'),
  (CAST('2016-09-19' AS date), N'敬老の日'),
  (CAST('2016-09-22' AS date), N'秋分の日'),
  (CAST('2016-10-10' AS date), N'体育の日'),
  (CAST('2016-11-03' AS date), N'文化の日'),
  (CAST('2016-11-23' AS date), N'勤労感謝の日'),
  (CAST('2016-12-23' AS date), N'天皇誕生日'),
  (CAST('2017-01-01' AS date), N'元日'),
  (CAST('2017-01-02' AS date), N'休日'),
  (CAST('2017-01-09' AS date), N'成人の日'),
  (CAST('2017-02-11' AS date), N'建国記念の日'),
  (CAST('2017-03-20' AS date), N'春分の日'),
  (CAST('2017-04-29' AS date), N'昭和の日'),
  (CAST('2017-05-03' AS date), N'憲法記念日'),
  (CAST('2017-05-04' AS date), N'みどりの日'),
  (CAST('2017-05-05' AS date), N'こどもの日'),
  (CAST('2017-07-17' AS date), N'海の日'),
  (CAST('2017-08-11' AS date), N'山の日'),
  (CAST('2017-09-18' AS date), N'敬老の日'),
  (CAST('2017-09-23' AS date), N'秋分の日'),
  (CAST('2017-10-09' AS date), N'体育の日'),
  (CAST('2017-11-03' AS date), N'文化の日'),
  (CAST('2017-11-23' AS date), N'勤労感謝の日'),
  (CAST('2017-12-23' AS date), N'天皇誕生日'),
  (CAST('2018-01-01' AS date), N'元日'),
  (CAST('2018-01-08' AS date), N'成人の日'),
  (CAST('2018-02-11' AS date), N'建国記念の日'),
  (CAST('2018-02-12' AS date), N'休日'),
  (CAST('2018-03-21' AS date), N'春分の日'),
  (CAST('2018-04-29' AS date), N'昭和の日'),
  (CAST('2018-04-30' AS date), N'休日'),
  (CAST('2018-05-03' AS date), N'憲法記念日'),
  (CAST('2018-05-04' AS date), N'みどりの日'),
  (CAST('2018-05-05' AS date), N'こどもの日'),
  (CAST('2018-07-16' AS date), N'海の日'),
  (CAST('2018-08-11' AS date), N'山の日'),
  (CAST('2018-09-17' AS date), N'敬老の日'),
  (CAST('2018-09-23' AS date), N'秋分の日'),
  (CAST('2018-09-24' AS date), N'休日'),
  (CAST('2018-10-08' AS date), N'体育の日'),
  (CAST('2018-11-03' AS date), N'文化の日'),
  (CAST('2018-11-23' AS date), N'勤労感謝の日'),
  (CAST('2018-12-23' AS date), N'天皇誕生日'),
  (CAST('2018-12-24' AS date), N'休日'),
  (CAST('2019-01-01' AS date), N'元日'),
  (CAST('2019-01-14' AS date), N'成人の日'),
  (CAST('2019-02-11' AS date), N'建国記念の日'),
  (CAST('2019-03-21' AS date), N'春分の日'),
  (CAST('2019-04-29' AS date), N'昭和の日'),
  (CAST('2019-04-30' AS date), N'休日'),
  (CAST('2019-05-01' AS date), N'休日（祝日扱い）'),
  (CAST('2019-05-02' AS date), N'休日'),
  (CAST('2019-05-03' AS date), N'憲法記念日'),
  (CAST('2019-05-04' AS date), N'みどりの日'),
  (CAST('2019-05-05' AS date), N'こどもの日'),
  (CAST('2019-05-06' AS date), N'休日'),
  (CAST('2019-07-15' AS date), N'海の日'),
  (CAST('2019-08-11' AS date), N'山の日'),
  (CAST('2019-08-12' AS date), N'休日'),
  (CAST('2019-09-16' AS date), N'敬老の日'),
  (CAST('2019-09-23' AS date), N'秋分の日'),
  (CAST('2019-10-14' AS date), N'体育の日（スポーツの日）'),
  (CAST('2019-10-22' AS date), N'休日（祝日扱い）'),
  (CAST('2019-11-03' AS date), N'文化の日'),
  (CAST('2019-11-04' AS date), N'休日'),
  (CAST('2019-11-23' AS date), N'勤労感謝の日'),
  (CAST('2020-01-01' AS date), N'元日'),
  (CAST('2020-01-13' AS date), N'成人の日'),
  (CAST('2020-02-11' AS date), N'建国記念の日'),
  (CAST('2020-02-23' AS date), N'天皇誕生日'),
  (CAST('2020-02-24' AS date), N'休日'),
  (CAST('2020-03-20' AS date), N'春分の日'),
  (CAST('2020-04-29' AS date), N'昭和の日'),
  (CAST('2020-05-03' AS date), N'憲法記念日'),
  (CAST('2020-05-04' AS date), N'みどりの日'),
  (CAST('2020-05-05' AS date), N'こどもの日'),
  (CAST('2020-05-06' AS date), N'休日'),
  (CAST('2020-07-23' AS date), N'海の日'),
  (CAST('2020-07-24' AS date), N'スポーツの日'),
  (CAST('2020-08-10' AS date), N'山の日'),
  (CAST('2020-09-21' AS date), N'敬老の日'),
  (CAST('2020-09-22' AS date), N'秋分の日'),
  (CAST('2020-11-03' AS date), N'文化の日'),
  (CAST('2020-11-23' AS date), N'勤労感謝の日'),
  (CAST('2021-01-01' AS date), N'元日'),
  (CAST('2021-01-11' AS date), N'成人の日'),
  (CAST('2021-02-11' AS date), N'建国記念の日'),
  (CAST('2021-02-23' AS date), N'天皇誕生日'),
  (CAST('2021-03-20' AS date), N'春分の日'),
  (CAST('2021-04-29' AS date), N'昭和の日'),
  (CAST('2021-05-03' AS date), N'憲法記念日'),
  (CAST('2021-05-04' AS date), N'みどりの日'),
  (CAST('2021-05-05' AS date), N'こどもの日'),
  (CAST('2021-07-22' AS date), N'海の日'),
  (CAST('2021-07-23' AS date), N'スポーツの日'),
  (CAST('2021-08-08' AS date), N'山の日'),
  (CAST('2021-08-09' AS date), N'休日'),
  (CAST('2021-09-20' AS date), N'敬老の日'),
  (CAST('2021-09-23' AS date), N'秋分の日'),
  (CAST('2021-11-03' AS date), N'文化の日'),
  (CAST('2021-11-23' AS date), N'勤労感謝の日'),
  (CAST('2022-01-01' AS date), N'元日'),
  (CAST('2022-01-10' AS date), N'成人の日'),
  (CAST('2022-02-11' AS date), N'建国記念の日'),
  (CAST('2022-02-23' AS date), N'天皇誕生日'),
  (CAST('2022-03-21' AS date), N'春分の日'),
  (CAST('2022-04-29' AS date), N'昭和の日'),
  (CAST('2022-05-03' AS date), N'憲法記念日'),
  (CAST('2022-05-04' AS date), N'みどりの日'),
  (CAST('2022-05-05' AS date), N'こどもの日'),
  (CAST('2022-07-18' AS date), N'海の日'),
  (CAST('2022-08-11' AS date), N'山の日'),
  (CAST('2022-09-19' AS date), N'敬老の日'),
  (CAST('2022-09-23' AS date), N'秋分の日'),
  (CAST('2022-10-10' AS date), N'スポーツの日'),
  (CAST('2022-11-03' AS date), N'文化の日'),
  (CAST('2022-11-23' AS date), N'勤労感謝の日'),
  (CAST('2023-01-01' AS date), N'元日'),
  (CAST('2023-01-02' AS date), N'休日'),
  (CAST('2023-01-09' AS date), N'成人の日'),
  (CAST('2023-02-11' AS date), N'建国記念の日'),
  (CAST('2023-02-23' AS date), N'天皇誕生日'),
  (CAST('2023-03-21' AS date), N'春分の日'),
  (CAST('2023-04-29' AS date), N'昭和の日'),
  (CAST('2023-05-03' AS date), N'憲法記念日'),
  (CAST('2023-05-04' AS date), N'みどりの日'),
  (CAST('2023-05-05' AS date), N'こどもの日'),
  (CAST('2023-07-17' AS date), N'海の日'),
  (CAST('2023-08-11' AS date), N'山の日'),
  (CAST('2023-09-18' AS date), N'敬老の日'),
  (CAST('2023-09-23' AS date), N'秋分の日'),
  (CAST('2023-10-09' AS date), N'スポーツの日'),
  (CAST('2023-11-03' AS date), N'文化の日'),
  (CAST('2023-11-23' AS date), N'勤労感謝の日'),
  (CAST('2024-01-01' AS date), N'元日'),
  (CAST('2024-01-08' AS date), N'成人の日'),
  (CAST('2024-02-11' AS date), N'建国記念の日'),
  (CAST('2024-02-12' AS date), N'休日'),
  (CAST('2024-02-23' AS date), N'天皇誕生日'),
  (CAST('2024-03-20' AS date), N'春分の日'),
  (CAST('2024-04-29' AS date), N'昭和の日'),
  (CAST('2024-05-03' AS date), N'憲法記念日');
GO
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  (CAST('2024-05-04' AS date), N'みどりの日'),
  (CAST('2024-05-05' AS date), N'こどもの日'),
  (CAST('2024-05-06' AS date), N'休日'),
  (CAST('2024-07-15' AS date), N'海の日'),
  (CAST('2024-08-11' AS date), N'山の日'),
  (CAST('2024-08-12' AS date), N'休日'),
  (CAST('2024-09-16' AS date), N'敬老の日'),
  (CAST('2024-09-22' AS date), N'秋分の日'),
  (CAST('2024-09-23' AS date), N'休日'),
  (CAST('2024-10-14' AS date), N'スポーツの日'),
  (CAST('2024-11-03' AS date), N'文化の日'),
  (CAST('2024-11-04' AS date), N'休日'),
  (CAST('2024-11-23' AS date), N'勤労感謝の日'),
  (CAST('2025-01-01' AS date), N'元日'),
  (CAST('2025-01-13' AS date), N'成人の日'),
  (CAST('2025-02-11' AS date), N'建国記念の日'),
  (CAST('2025-02-23' AS date), N'天皇誕生日'),
  (CAST('2025-02-24' AS date), N'休日'),
  (CAST('2025-03-20' AS date), N'春分の日'),
  (CAST('2025-04-29' AS date), N'昭和の日'),
  (CAST('2025-05-03' AS date), N'憲法記念日'),
  (CAST('2025-05-04' AS date), N'みどりの日'),
  (CAST('2025-05-05' AS date), N'こどもの日'),
  (CAST('2025-05-06' AS date), N'休日'),
  (CAST('2025-07-21' AS date), N'海の日'),
  (CAST('2025-08-11' AS date), N'山の日'),
  (CAST('2025-09-15' AS date), N'敬老の日'),
  (CAST('2025-09-23' AS date), N'秋分の日'),
  (CAST('2025-10-13' AS date), N'スポーツの日'),
  (CAST('2025-11-03' AS date), N'文化の日'),
  (CAST('2025-11-23' AS date), N'勤労感謝の日'),
  (CAST('2025-11-24' AS date), N'休日'),
  (CAST('2026-01-01' AS date), N'元日'),
  (CAST('2026-01-12' AS date), N'成人の日'),
  (CAST('2026-02-11' AS date), N'建国記念の日'),
  (CAST('2026-02-23' AS date), N'天皇誕生日'),
  (CAST('2026-03-20' AS date), N'春分の日'),
  (CAST('2026-04-29' AS date), N'昭和の日'),
  (CAST('2026-05-03' AS date), N'憲法記念日'),
  (CAST('2026-05-04' AS date), N'みどりの日'),
  (CAST('2026-05-05' AS date), N'こどもの日'),
  (CAST('2026-05-06' AS date), N'休日'),
  (CAST('2026-07-20' AS date), N'海の日'),
  (CAST('2026-08-11' AS date), N'山の日'),
  (CAST('2026-09-21' AS date), N'敬老の日'),
  (CAST('2026-09-22' AS date), N'休日'),
  (CAST('2026-09-23' AS date), N'秋分の日'),
  (CAST('2026-10-12' AS date), N'スポーツの日'),
  (CAST('2026-11-03' AS date), N'文化の日'),
  (CAST('2026-11-23' AS date), N'勤労感謝の日'),
  (CAST('2027-01-01' AS date), N'元日'),
  (CAST('2027-01-11' AS date), N'成人の日'),
  (CAST('2027-02-11' AS date), N'建国記念の日'),
  (CAST('2027-02-23' AS date), N'天皇誕生日'),
  (CAST('2027-03-21' AS date), N'春分の日'),
  (CAST('2027-03-22' AS date), N'休日'),
  (CAST('2027-04-29' AS date), N'昭和の日'),
  (CAST('2027-05-03' AS date), N'憲法記念日'),
  (CAST('2027-05-04' AS date), N'みどりの日'),
  (CAST('2027-05-05' AS date), N'こどもの日'),
  (CAST('2027-07-19' AS date), N'海の日'),
  (CAST('2027-08-11' AS date), N'山の日'),
  (CAST('2027-09-20' AS date), N'敬老の日'),
  (CAST('2027-09-23' AS date), N'秋分の日'),
  (CAST('2027-10-11' AS date), N'スポーツの日'),
  (CAST('2027-11-03' AS date), N'文化の日'),
  (CAST('2027-11-23' AS date), N'勤労感謝の日'),
  (CAST('2028-01-01' AS date), N'元日'),
  (CAST('2028-01-10' AS date), N'成人の日'),
  (CAST('2028-02-11' AS date), N'建国記念の日'),
  (CAST('2028-02-23' AS date), N'天皇誕生日'),
  (CAST('2028-03-20' AS date), N'春分の日'),
  (CAST('2028-04-29' AS date), N'昭和の日'),
  (CAST('2028-05-03' AS date), N'憲法記念日'),
  (CAST('2028-05-04' AS date), N'みどりの日'),
  (CAST('2028-05-05' AS date), N'こどもの日'),
  (CAST('2028-07-17' AS date), N'海の日'),
  (CAST('2028-08-11' AS date), N'山の日'),
  (CAST('2028-09-18' AS date), N'敬老の日'),
  (CAST('2028-09-22' AS date), N'秋分の日'),
  (CAST('2028-10-09' AS date), N'スポーツの日'),
  (CAST('2028-11-03' AS date), N'文化の日'),
  (CAST('2028-11-23' AS date), N'勤労感謝の日'),
  (CAST('2029-01-01' AS date), N'元日'),
  (CAST('2029-01-08' AS date), N'成人の日'),
  (CAST('2029-02-11' AS date), N'建国記念の日'),
  (CAST('2029-02-12' AS date), N'休日'),
  (CAST('2029-02-23' AS date), N'天皇誕生日'),
  (CAST('2029-03-20' AS date), N'春分の日'),
  (CAST('2029-04-29' AS date), N'昭和の日'),
  (CAST('2029-04-30' AS date), N'休日'),
  (CAST('2029-05-03' AS date), N'憲法記念日'),
  (CAST('2029-05-04' AS date), N'みどりの日'),
  (CAST('2029-05-05' AS date), N'こどもの日'),
  (CAST('2029-07-16' AS date), N'海の日'),
  (CAST('2029-08-11' AS date), N'山の日'),
  (CAST('2029-09-17' AS date), N'敬老の日'),
  (CAST('2029-09-23' AS date), N'秋分の日'),
  (CAST('2029-09-24' AS date), N'休日'),
  (CAST('2029-10-08' AS date), N'スポーツの日'),
  (CAST('2029-11-03' AS date), N'文化の日'),
  (CAST('2029-11-23' AS date), N'勤労感謝の日'),
  (CAST('2030-01-01' AS date), N'元日'),
  (CAST('2030-01-14' AS date), N'成人の日'),
  (CAST('2030-02-11' AS date), N'建国記念の日'),
  (CAST('2030-02-23' AS date), N'天皇誕生日'),
  (CAST('2030-03-20' AS date), N'春分の日'),
  (CAST('2030-04-29' AS date), N'昭和の日'),
  (CAST('2030-05-03' AS date), N'憲法記念日'),
  (CAST('2030-05-04' AS date), N'みどりの日'),
  (CAST('2030-05-05' AS date), N'こどもの日'),
  (CAST('2030-05-06' AS date), N'休日'),
  (CAST('2030-07-15' AS date), N'海の日'),
  (CAST('2030-08-11' AS date), N'山の日'),
  (CAST('2030-08-12' AS date), N'休日'),
  (CAST('2030-09-16' AS date), N'敬老の日'),
  (CAST('2030-09-23' AS date), N'秋分の日'),
  (CAST('2030-10-14' AS date), N'スポーツの日'),
  (CAST('2030-11-03' AS date), N'文化の日'),
  (CAST('2030-11-04' AS date), N'休日'),
  (CAST('2030-11-23' AS date), N'勤労感謝の日'),
  (CAST('2031-01-01' AS date), N'元日'),
  (CAST('2031-01-13' AS date), N'成人の日'),
  (CAST('2031-02-11' AS date), N'建国記念の日'),
  (CAST('2031-02-23' AS date), N'天皇誕生日'),
  (CAST('2031-02-24' AS date), N'休日'),
  (CAST('2031-03-21' AS date), N'春分の日'),
  (CAST('2031-04-29' AS date), N'昭和の日'),
  (CAST('2031-05-03' AS date), N'憲法記念日'),
  (CAST('2031-05-04' AS date), N'みどりの日'),
  (CAST('2031-05-05' AS date), N'こどもの日'),
  (CAST('2031-05-06' AS date), N'休日'),
  (CAST('2031-07-21' AS date), N'海の日'),
  (CAST('2031-08-11' AS date), N'山の日'),
  (CAST('2031-09-15' AS date), N'敬老の日'),
  (CAST('2031-09-23' AS date), N'秋分の日'),
  (CAST('2031-10-13' AS date), N'スポーツの日'),
  (CAST('2031-11-03' AS date), N'文化の日'),
  (CAST('2031-11-23' AS date), N'勤労感謝の日'),
  (CAST('2031-11-24' AS date), N'休日'),
  (CAST('2032-01-01' AS date), N'元日'),
  (CAST('2032-01-12' AS date), N'成人の日'),
  (CAST('2032-02-11' AS date), N'建国記念の日'),
  (CAST('2032-02-23' AS date), N'天皇誕生日'),
  (CAST('2032-03-20' AS date), N'春分の日'),
  (CAST('2032-04-29' AS date), N'昭和の日'),
  (CAST('2032-05-03' AS date), N'憲法記念日'),
  (CAST('2032-05-04' AS date), N'みどりの日'),
  (CAST('2032-05-05' AS date), N'こどもの日'),
  (CAST('2032-07-19' AS date), N'海の日'),
  (CAST('2032-08-11' AS date), N'山の日'),
  (CAST('2032-09-20' AS date), N'敬老の日'),
  (CAST('2032-09-21' AS date), N'休日'),
  (CAST('2032-09-22' AS date), N'秋分の日'),
  (CAST('2032-10-11' AS date), N'スポーツの日'),
  (CAST('2032-11-03' AS date), N'文化の日'),
  (CAST('2032-11-23' AS date), N'勤労感謝の日'),
  (CAST('2033-01-01' AS date), N'元日'),
  (CAST('2033-01-10' AS date), N'成人の日'),
  (CAST('2033-02-11' AS date), N'建国記念の日'),
  (CAST('2033-02-23' AS date), N'天皇誕生日'),
  (CAST('2033-03-20' AS date), N'春分の日'),
  (CAST('2033-03-21' AS date), N'休日'),
  (CAST('2033-04-29' AS date), N'昭和の日'),
  (CAST('2033-05-03' AS date), N'憲法記念日'),
  (CAST('2033-05-04' AS date), N'みどりの日'),
  (CAST('2033-05-05' AS date), N'こどもの日'),
  (CAST('2033-07-18' AS date), N'海の日'),
  (CAST('2033-08-11' AS date), N'山の日'),
  (CAST('2033-09-19' AS date), N'敬老の日'),
  (CAST('2033-09-23' AS date), N'秋分の日'),
  (CAST('2033-10-10' AS date), N'スポーツの日'),
  (CAST('2033-11-03' AS date), N'文化の日'),
  (CAST('2033-11-23' AS date), N'勤労感謝の日'),
  (CAST('2034-01-01' AS date), N'元日'),
  (CAST('2034-01-02' AS date), N'休日'),
  (CAST('2034-01-09' AS date), N'成人の日'),
  (CAST('2034-02-11' AS date), N'建国記念の日'),
  (CAST('2034-02-23' AS date), N'天皇誕生日'),
  (CAST('2034-03-20' AS date), N'春分の日'),
  (CAST('2034-04-29' AS date), N'昭和の日'),
  (CAST('2034-05-03' AS date), N'憲法記念日'),
  (CAST('2034-05-04' AS date), N'みどりの日'),
  (CAST('2034-05-05' AS date), N'こどもの日'),
  (CAST('2034-07-17' AS date), N'海の日'),
  (CAST('2034-08-11' AS date), N'山の日'),
  (CAST('2034-09-18' AS date), N'敬老の日'),
  (CAST('2034-09-23' AS date), N'秋分の日'),
  (CAST('2034-10-09' AS date), N'スポーツの日'),
  (CAST('2034-11-03' AS date), N'文化の日'),
  (CAST('2034-11-23' AS date), N'勤労感謝の日'),
  (CAST('2035-01-01' AS date), N'元日'),
  (CAST('2035-01-08' AS date), N'成人の日'),
  (CAST('2035-02-11' AS date), N'建国記念の日'),
  (CAST('2035-02-12' AS date), N'休日'),
  (CAST('2035-02-23' AS date), N'天皇誕生日'),
  (CAST('2035-03-21' AS date), N'春分の日'),
  (CAST('2035-04-29' AS date), N'昭和の日'),
  (CAST('2035-04-30' AS date), N'休日'),
  (CAST('2035-05-03' AS date), N'憲法記念日'),
  (CAST('2035-05-04' AS date), N'みどりの日'),
  (CAST('2035-05-05' AS date), N'こどもの日'),
  (CAST('2035-07-16' AS date), N'海の日'),
  (CAST('2035-08-11' AS date), N'山の日'),
  (CAST('2035-09-17' AS date), N'敬老の日'),
  (CAST('2035-09-23' AS date), N'秋分の日'),
  (CAST('2035-09-24' AS date), N'休日'),
  (CAST('2035-10-08' AS date), N'スポーツの日'),
  (CAST('2035-11-03' AS date), N'文化の日'),
  (CAST('2035-11-23' AS date), N'勤労感謝の日'),
  (CAST('2036-01-01' AS date), N'元日'),
  (CAST('2036-01-14' AS date), N'成人の日'),
  (CAST('2036-02-11' AS date), N'建国記念の日'),
  (CAST('2036-02-23' AS date), N'天皇誕生日'),
  (CAST('2036-03-20' AS date), N'春分の日'),
  (CAST('2036-04-29' AS date), N'昭和の日'),
  (CAST('2036-05-03' AS date), N'憲法記念日'),
  (CAST('2036-05-04' AS date), N'みどりの日'),
  (CAST('2036-05-05' AS date), N'こどもの日'),
  (CAST('2036-05-06' AS date), N'休日'),
  (CAST('2036-07-21' AS date), N'海の日'),
  (CAST('2036-08-11' AS date), N'山の日'),
  (CAST('2036-09-15' AS date), N'敬老の日'),
  (CAST('2036-09-22' AS date), N'秋分の日'),
  (CAST('2036-10-13' AS date), N'スポーツの日'),
  (CAST('2036-11-03' AS date), N'文化の日'),
  (CAST('2036-11-23' AS date), N'勤労感謝の日'),
  (CAST('2036-11-24' AS date), N'休日'),
  (CAST('2037-01-01' AS date), N'元日'),
  (CAST('2037-01-12' AS date), N'成人の日'),
  (CAST('2037-02-11' AS date), N'建国記念の日'),
  (CAST('2037-02-23' AS date), N'天皇誕生日'),
  (CAST('2037-03-20' AS date), N'春分の日'),
  (CAST('2037-04-29' AS date), N'昭和の日'),
  (CAST('2037-05-03' AS date), N'憲法記念日'),
  (CAST('2037-05-04' AS date), N'みどりの日'),
  (CAST('2037-05-05' AS date), N'こどもの日'),
  (CAST('2037-05-06' AS date), N'休日'),
  (CAST('2037-07-20' AS date), N'海の日'),
  (CAST('2037-08-11' AS date), N'山の日'),
  (CAST('2037-09-21' AS date), N'敬老の日'),
  (CAST('2037-09-22' AS date), N'休日'),
  (CAST('2037-09-23' AS date), N'秋分の日'),
  (CAST('2037-10-12' AS date), N'スポーツの日'),
  (CAST('2037-11-03' AS date), N'文化の日'),
  (CAST('2037-11-23' AS date), N'勤労感謝の日'),
  (CAST('2038-01-01' AS date), N'元日'),
  (CAST('2038-01-11' AS date), N'成人の日'),
  (CAST('2038-02-11' AS date), N'建国記念の日'),
  (CAST('2038-02-23' AS date), N'天皇誕生日'),
  (CAST('2038-03-20' AS date), N'春分の日'),
  (CAST('2038-04-29' AS date), N'昭和の日'),
  (CAST('2038-05-03' AS date), N'憲法記念日'),
  (CAST('2038-05-04' AS date), N'みどりの日'),
  (CAST('2038-05-05' AS date), N'こどもの日'),
  (CAST('2038-07-19' AS date), N'海の日'),
  (CAST('2038-08-11' AS date), N'山の日'),
  (CAST('2038-09-20' AS date), N'敬老の日'),
  (CAST('2038-09-23' AS date), N'秋分の日'),
  (CAST('2038-10-11' AS date), N'スポーツの日'),
  (CAST('2038-11-03' AS date), N'文化の日'),
  (CAST('2038-11-23' AS date), N'勤労感謝の日'),
  (CAST('2039-01-01' AS date), N'元日'),
  (CAST('2039-01-10' AS date), N'成人の日'),
  (CAST('2039-02-11' AS date), N'建国記念の日'),
  (CAST('2039-02-23' AS date), N'天皇誕生日'),
  (CAST('2039-03-21' AS date), N'春分の日'),
  (CAST('2039-04-29' AS date), N'昭和の日'),
  (CAST('2039-05-03' AS date), N'憲法記念日'),
  (CAST('2039-05-04' AS date), N'みどりの日'),
  (CAST('2039-05-05' AS date), N'こどもの日'),
  (CAST('2039-07-18' AS date), N'海の日'),
  (CAST('2039-08-11' AS date), N'山の日'),
  (CAST('2039-09-19' AS date), N'敬老の日'),
  (CAST('2039-09-23' AS date), N'秋分の日'),
  (CAST('2039-10-10' AS date), N'スポーツの日'),
  (CAST('2039-11-03' AS date), N'文化の日'),
  (CAST('2039-11-23' AS date), N'勤労感謝の日'),
  (CAST('2040-01-01' AS date), N'元日'),
  (CAST('2040-01-02' AS date), N'休日'),
  (CAST('2040-01-09' AS date), N'成人の日'),
  (CAST('2040-02-11' AS date), N'建国記念の日'),
  (CAST('2040-02-23' AS date), N'天皇誕生日'),
  (CAST('2040-03-20' AS date), N'春分の日'),
  (CAST('2040-04-29' AS date), N'昭和の日'),
  (CAST('2040-04-30' AS date), N'休日'),
  (CAST('2040-05-03' AS date), N'憲法記念日'),
  (CAST('2040-05-04' AS date), N'みどりの日'),
  (CAST('2040-05-05' AS date), N'こどもの日'),
  (CAST('2040-07-16' AS date), N'海の日'),
  (CAST('2040-08-11' AS date), N'山の日'),
  (CAST('2040-09-17' AS date), N'敬老の日'),
  (CAST('2040-09-22' AS date), N'秋分の日'),
  (CAST('2040-10-08' AS date), N'スポーツの日'),
  (CAST('2040-11-03' AS date), N'文化の日'),
  (CAST('2040-11-23' AS date), N'勤労感謝の日'),
  (CAST('2041-01-01' AS date), N'元日'),
  (CAST('2041-01-14' AS date), N'成人の日'),
  (CAST('2041-02-11' AS date), N'建国記念の日'),
  (CAST('2041-02-23' AS date), N'天皇誕生日'),
  (CAST('2041-03-20' AS date), N'春分の日'),
  (CAST('2041-04-29' AS date), N'昭和の日'),
  (CAST('2041-05-03' AS date), N'憲法記念日'),
  (CAST('2041-05-04' AS date), N'みどりの日'),
  (CAST('2041-05-05' AS date), N'こどもの日'),
  (CAST('2041-05-06' AS date), N'休日'),
  (CAST('2041-07-15' AS date), N'海の日'),
  (CAST('2041-08-11' AS date), N'山の日'),
  (CAST('2041-08-12' AS date), N'休日'),
  (CAST('2041-09-16' AS date), N'敬老の日'),
  (CAST('2041-09-23' AS date), N'秋分の日'),
  (CAST('2041-10-14' AS date), N'スポーツの日'),
  (CAST('2041-11-03' AS date), N'文化の日'),
  (CAST('2041-11-04' AS date), N'休日'),
  (CAST('2041-11-23' AS date), N'勤労感謝の日'),
  (CAST('2042-01-01' AS date), N'元日'),
  (CAST('2042-01-13' AS date), N'成人の日'),
  (CAST('2042-02-11' AS date), N'建国記念の日'),
  (CAST('2042-02-23' AS date), N'天皇誕生日'),
  (CAST('2042-02-24' AS date), N'休日'),
  (CAST('2042-03-20' AS date), N'春分の日'),
  (CAST('2042-04-29' AS date), N'昭和の日'),
  (CAST('2042-05-03' AS date), N'憲法記念日'),
  (CAST('2042-05-04' AS date), N'みどりの日'),
  (CAST('2042-05-05' AS date), N'こどもの日'),
  (CAST('2042-05-06' AS date), N'休日'),
  (CAST('2042-07-21' AS date), N'海の日'),
  (CAST('2042-08-11' AS date), N'山の日'),
  (CAST('2042-09-15' AS date), N'敬老の日'),
  (CAST('2042-09-23' AS date), N'秋分の日'),
  (CAST('2042-10-13' AS date), N'スポーツの日'),
  (CAST('2042-11-03' AS date), N'文化の日'),
  (CAST('2042-11-23' AS date), N'勤労感謝の日'),
  (CAST('2042-11-24' AS date), N'休日'),
  (CAST('2043-01-01' AS date), N'元日'),
  (CAST('2043-01-12' AS date), N'成人の日'),
  (CAST('2043-02-11' AS date), N'建国記念の日'),
  (CAST('2043-02-23' AS date), N'天皇誕生日'),
  (CAST('2043-03-21' AS date), N'春分の日'),
  (CAST('2043-04-29' AS date), N'昭和の日'),
  (CAST('2043-05-03' AS date), N'憲法記念日'),
  (CAST('2043-05-04' AS date), N'みどりの日'),
  (CAST('2043-05-05' AS date), N'こどもの日'),
  (CAST('2043-05-06' AS date), N'休日'),
  (CAST('2043-07-20' AS date), N'海の日'),
  (CAST('2043-08-11' AS date), N'山の日'),
  (CAST('2043-09-21' AS date), N'敬老の日'),
  (CAST('2043-09-22' AS date), N'休日'),
  (CAST('2043-09-23' AS date), N'秋分の日'),
  (CAST('2043-10-12' AS date), N'スポーツの日'),
  (CAST('2043-11-03' AS date), N'文化の日'),
  (CAST('2043-11-23' AS date), N'勤労感謝の日'),
  (CAST('2044-01-01' AS date), N'元日'),
  (CAST('2044-01-11' AS date), N'成人の日'),
  (CAST('2044-02-11' AS date), N'建国記念の日'),
  (CAST('2044-02-23' AS date), N'天皇誕生日'),
  (CAST('2044-03-20' AS date), N'春分の日'),
  (CAST('2044-03-21' AS date), N'休日'),
  (CAST('2044-04-29' AS date), N'昭和の日'),
  (CAST('2044-05-03' AS date), N'憲法記念日'),
  (CAST('2044-05-04' AS date), N'みどりの日'),
  (CAST('2044-05-05' AS date), N'こどもの日'),
  (CAST('2044-07-18' AS date), N'海の日'),
  (CAST('2044-08-11' AS date), N'山の日'),
  (CAST('2044-09-19' AS date), N'敬老の日'),
  (CAST('2044-09-22' AS date), N'秋分の日'),
  (CAST('2044-10-10' AS date), N'スポーツの日'),
  (CAST('2044-11-03' AS date), N'文化の日'),
  (CAST('2044-11-23' AS date), N'勤労感謝の日'),
  (CAST('2045-01-01' AS date), N'元日'),
  (CAST('2045-01-02' AS date), N'休日'),
  (CAST('2045-01-09' AS date), N'成人の日'),
  (CAST('2045-02-11' AS date), N'建国記念の日'),
  (CAST('2045-02-23' AS date), N'天皇誕生日'),
  (CAST('2045-03-20' AS date), N'春分の日'),
  (CAST('2045-04-29' AS date), N'昭和の日'),
  (CAST('2045-05-03' AS date), N'憲法記念日'),
  (CAST('2045-05-04' AS date), N'みどりの日'),
  (CAST('2045-05-05' AS date), N'こどもの日'),
  (CAST('2045-07-17' AS date), N'海の日'),
  (CAST('2045-08-11' AS date), N'山の日'),
  (CAST('2045-09-18' AS date), N'敬老の日'),
  (CAST('2045-09-22' AS date), N'秋分の日'),
  (CAST('2045-10-09' AS date), N'スポーツの日'),
  (CAST('2045-11-03' AS date), N'文化の日'),
  (CAST('2045-11-23' AS date), N'勤労感謝の日'),
  (CAST('2046-01-01' AS date), N'元日'),
  (CAST('2046-01-08' AS date), N'成人の日'),
  (CAST('2046-02-11' AS date), N'建国記念の日'),
  (CAST('2046-02-12' AS date), N'休日'),
  (CAST('2046-02-23' AS date), N'天皇誕生日'),
  (CAST('2046-03-20' AS date), N'春分の日'),
  (CAST('2046-04-29' AS date), N'昭和の日'),
  (CAST('2046-04-30' AS date), N'休日'),
  (CAST('2046-05-03' AS date), N'憲法記念日'),
  (CAST('2046-05-04' AS date), N'みどりの日'),
  (CAST('2046-05-05' AS date), N'こどもの日'),
  (CAST('2046-07-16' AS date), N'海の日'),
  (CAST('2046-08-11' AS date), N'山の日'),
  (CAST('2046-09-17' AS date), N'敬老の日'),
  (CAST('2046-09-23' AS date), N'秋分の日'),
  (CAST('2046-09-24' AS date), N'休日'),
  (CAST('2046-10-08' AS date), N'スポーツの日'),
  (CAST('2046-11-03' AS date), N'文化の日'),
  (CAST('2046-11-23' AS date), N'勤労感謝の日'),
  (CAST('2047-01-01' AS date), N'元日'),
  (CAST('2047-01-14' AS date), N'成人の日'),
  (CAST('2047-02-11' AS date), N'建国記念の日'),
  (CAST('2047-02-23' AS date), N'天皇誕生日'),
  (CAST('2047-03-21' AS date), N'春分の日'),
  (CAST('2047-04-29' AS date), N'昭和の日'),
  (CAST('2047-05-03' AS date), N'憲法記念日'),
  (CAST('2047-05-04' AS date), N'みどりの日'),
  (CAST('2047-05-05' AS date), N'こどもの日'),
  (CAST('2047-05-06' AS date), N'休日'),
  (CAST('2047-07-15' AS date), N'海の日'),
  (CAST('2047-08-11' AS date), N'山の日'),
  (CAST('2047-08-12' AS date), N'休日'),
  (CAST('2047-09-16' AS date), N'敬老の日'),
  (CAST('2047-09-23' AS date), N'秋分の日'),
  (CAST('2047-10-14' AS date), N'スポーツの日'),
  (CAST('2047-11-03' AS date), N'文化の日'),
  (CAST('2047-11-04' AS date), N'休日'),
  (CAST('2047-11-23' AS date), N'勤労感謝の日'),
  (CAST('2048-01-01' AS date), N'元日'),
  (CAST('2048-01-13' AS date), N'成人の日'),
  (CAST('2048-02-11' AS date), N'建国記念の日'),
  (CAST('2048-02-23' AS date), N'天皇誕生日'),
  (CAST('2048-02-24' AS date), N'休日'),
  (CAST('2048-03-20' AS date), N'春分の日'),
  (CAST('2048-04-29' AS date), N'昭和の日'),
  (CAST('2048-05-03' AS date), N'憲法記念日'),
  (CAST('2048-05-04' AS date), N'みどりの日'),
  (CAST('2048-05-05' AS date), N'こどもの日'),
  (CAST('2048-05-06' AS date), N'休日'),
  (CAST('2048-07-20' AS date), N'海の日'),
  (CAST('2048-08-11' AS date), N'山の日'),
  (CAST('2048-09-21' AS date), N'敬老の日'),
  (CAST('2048-09-22' AS date), N'秋分の日'),
  (CAST('2048-10-12' AS date), N'スポーツの日'),
  (CAST('2048-11-03' AS date), N'文化の日'),
  (CAST('2048-11-23' AS date), N'勤労感謝の日'),
  (CAST('2049-01-01' AS date), N'元日'),
  (CAST('2049-01-11' AS date), N'成人の日'),
  (CAST('2049-02-11' AS date), N'建国記念の日'),
  (CAST('2049-02-23' AS date), N'天皇誕生日'),
  (CAST('2049-03-20' AS date), N'春分の日'),
  (CAST('2049-04-29' AS date), N'昭和の日'),
  (CAST('2049-05-03' AS date), N'憲法記念日'),
  (CAST('2049-05-04' AS date), N'みどりの日'),
  (CAST('2049-05-05' AS date), N'こどもの日'),
  (CAST('2049-07-19' AS date), N'海の日'),
  (CAST('2049-08-11' AS date), N'山の日'),
  (CAST('2049-09-20' AS date), N'敬老の日'),
  (CAST('2049-09-21' AS date), N'休日'),
  (CAST('2049-09-22' AS date), N'秋分の日'),
  (CAST('2049-10-11' AS date), N'スポーツの日'),
  (CAST('2049-11-03' AS date), N'文化の日'),
  (CAST('2049-11-23' AS date), N'勤労感謝の日'),
  (CAST('2050-01-01' AS date), N'元日'),
  (CAST('2050-01-10' AS date), N'成人の日'),
  (CAST('2050-02-11' AS date), N'建国記念の日'),
  (CAST('2050-02-23' AS date), N'天皇誕生日'),
  (CAST('2050-03-20' AS date), N'春分の日'),
  (CAST('2050-03-21' AS date), N'休日'),
  (CAST('2050-04-29' AS date), N'昭和の日'),
  (CAST('2050-05-03' AS date), N'憲法記念日'),
  (CAST('2050-05-04' AS date), N'みどりの日'),
  (CAST('2050-05-05' AS date), N'こどもの日'),
  (CAST('2050-07-18' AS date), N'海の日'),
  (CAST('2050-08-11' AS date), N'山の日'),
  (CAST('2050-09-19' AS date), N'敬老の日'),
  (CAST('2050-09-23' AS date), N'秋分の日'),
  (CAST('2050-10-10' AS date), N'スポーツの日'),
  (CAST('2050-11-03' AS date), N'文化の日'),
  (CAST('2050-11-23' AS date), N'勤労感謝の日'),
  (CAST('2051-01-01' AS date), N'元日'),
  (CAST('2051-01-02' AS date), N'休日'),
  (CAST('2051-01-09' AS date), N'成人の日'),
  (CAST('2051-02-11' AS date), N'建国記念の日'),
  (CAST('2051-02-23' AS date), N'天皇誕生日'),
  (CAST('2051-03-21' AS date), N'春分の日'),
  (CAST('2051-04-29' AS date), N'昭和の日'),
  (CAST('2051-05-03' AS date), N'憲法記念日'),
  (CAST('2051-05-04' AS date), N'みどりの日'),
  (CAST('2051-05-05' AS date), N'こどもの日'),
  (CAST('2051-07-17' AS date), N'海の日'),
  (CAST('2051-08-11' AS date), N'山の日'),
  (CAST('2051-09-18' AS date), N'敬老の日'),
  (CAST('2051-09-23' AS date), N'秋分の日'),
  (CAST('2051-10-09' AS date), N'スポーツの日'),
  (CAST('2051-11-03' AS date), N'文化の日'),
  (CAST('2051-11-23' AS date), N'勤労感謝の日'),
  (CAST('2052-01-01' AS date), N'元日'),
  (CAST('2052-01-08' AS date), N'成人の日'),
  (CAST('2052-02-11' AS date), N'建国記念の日'),
  (CAST('2052-02-12' AS date), N'休日'),
  (CAST('2052-02-23' AS date), N'天皇誕生日'),
  (CAST('2052-03-20' AS date), N'春分の日'),
  (CAST('2052-04-29' AS date), N'昭和の日');
GO
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  (CAST('2052-05-03' AS date), N'憲法記念日'),
  (CAST('2052-05-04' AS date), N'みどりの日'),
  (CAST('2052-05-05' AS date), N'こどもの日'),
  (CAST('2052-05-06' AS date), N'休日'),
  (CAST('2052-07-15' AS date), N'海の日'),
  (CAST('2052-08-11' AS date), N'山の日'),
  (CAST('2052-08-12' AS date), N'休日'),
  (CAST('2052-09-16' AS date), N'敬老の日'),
  (CAST('2052-09-22' AS date), N'秋分の日'),
  (CAST('2052-09-23' AS date), N'休日'),
  (CAST('2052-10-14' AS date), N'スポーツの日'),
  (CAST('2052-11-03' AS date), N'文化の日'),
  (CAST('2052-11-04' AS date), N'休日'),
  (CAST('2052-11-23' AS date), N'勤労感謝の日'),
  (CAST('2053-01-01' AS date), N'元日'),
  (CAST('2053-01-13' AS date), N'成人の日'),
  (CAST('2053-02-11' AS date), N'建国記念の日'),
  (CAST('2053-02-23' AS date), N'天皇誕生日'),
  (CAST('2053-02-24' AS date), N'休日'),
  (CAST('2053-03-20' AS date), N'春分の日'),
  (CAST('2053-04-29' AS date), N'昭和の日'),
  (CAST('2053-05-03' AS date), N'憲法記念日'),
  (CAST('2053-05-04' AS date), N'みどりの日'),
  (CAST('2053-05-05' AS date), N'こどもの日'),
  (CAST('2053-05-06' AS date), N'休日'),
  (CAST('2053-07-21' AS date), N'海の日'),
  (CAST('2053-08-11' AS date), N'山の日'),
  (CAST('2053-09-15' AS date), N'敬老の日'),
  (CAST('2053-09-22' AS date), N'秋分の日'),
  (CAST('2053-10-13' AS date), N'スポーツの日'),
  (CAST('2053-11-03' AS date), N'文化の日'),
  (CAST('2053-11-23' AS date), N'勤労感謝の日'),
  (CAST('2053-11-24' AS date), N'休日'),
  (CAST('2054-01-01' AS date), N'元日'),
  (CAST('2054-01-12' AS date), N'成人の日'),
  (CAST('2054-02-11' AS date), N'建国記念の日'),
  (CAST('2054-02-23' AS date), N'天皇誕生日'),
  (CAST('2054-03-20' AS date), N'春分の日'),
  (CAST('2054-04-29' AS date), N'昭和の日'),
  (CAST('2054-05-03' AS date), N'憲法記念日'),
  (CAST('2054-05-04' AS date), N'みどりの日'),
  (CAST('2054-05-05' AS date), N'こどもの日'),
  (CAST('2054-05-06' AS date), N'休日'),
  (CAST('2054-07-20' AS date), N'海の日'),
  (CAST('2054-08-11' AS date), N'山の日'),
  (CAST('2054-09-21' AS date), N'敬老の日'),
  (CAST('2054-09-22' AS date), N'休日'),
  (CAST('2054-09-23' AS date), N'秋分の日'),
  (CAST('2054-10-12' AS date), N'スポーツの日'),
  (CAST('2054-11-03' AS date), N'文化の日'),
  (CAST('2054-11-23' AS date), N'勤労感謝の日'),
  (CAST('2055-01-01' AS date), N'元日'),
  (CAST('2055-01-11' AS date), N'成人の日'),
  (CAST('2055-02-11' AS date), N'建国記念の日'),
  (CAST('2055-02-23' AS date), N'天皇誕生日'),
  (CAST('2055-03-21' AS date), N'春分の日'),
  (CAST('2055-03-22' AS date), N'休日'),
  (CAST('2055-04-29' AS date), N'昭和の日'),
  (CAST('2055-05-03' AS date), N'憲法記念日'),
  (CAST('2055-05-04' AS date), N'みどりの日'),
  (CAST('2055-05-05' AS date), N'こどもの日'),
  (CAST('2055-07-19' AS date), N'海の日'),
  (CAST('2055-08-11' AS date), N'山の日'),
  (CAST('2055-09-20' AS date), N'敬老の日'),
  (CAST('2055-09-23' AS date), N'秋分の日'),
  (CAST('2055-10-11' AS date), N'スポーツの日'),
  (CAST('2055-11-03' AS date), N'文化の日'),
  (CAST('2055-11-23' AS date), N'勤労感謝の日'),
  (CAST('2056-01-01' AS date), N'元日'),
  (CAST('2056-01-10' AS date), N'成人の日'),
  (CAST('2056-02-11' AS date), N'建国記念の日'),
  (CAST('2056-02-23' AS date), N'天皇誕生日'),
  (CAST('2056-03-20' AS date), N'春分の日'),
  (CAST('2056-04-29' AS date), N'昭和の日'),
  (CAST('2056-05-03' AS date), N'憲法記念日'),
  (CAST('2056-05-04' AS date), N'みどりの日'),
  (CAST('2056-05-05' AS date), N'こどもの日'),
  (CAST('2056-07-17' AS date), N'海の日'),
  (CAST('2056-08-11' AS date), N'山の日'),
  (CAST('2056-09-18' AS date), N'敬老の日'),
  (CAST('2056-09-22' AS date), N'秋分の日'),
  (CAST('2056-10-09' AS date), N'スポーツの日'),
  (CAST('2056-11-03' AS date), N'文化の日'),
  (CAST('2056-11-23' AS date), N'勤労感謝の日'),
  (CAST('2057-01-01' AS date), N'元日'),
  (CAST('2057-01-08' AS date), N'成人の日'),
  (CAST('2057-02-11' AS date), N'建国記念の日'),
  (CAST('2057-02-12' AS date), N'休日'),
  (CAST('2057-02-23' AS date), N'天皇誕生日'),
  (CAST('2057-03-20' AS date), N'春分の日'),
  (CAST('2057-04-29' AS date), N'昭和の日'),
  (CAST('2057-04-30' AS date), N'休日'),
  (CAST('2057-05-03' AS date), N'憲法記念日'),
  (CAST('2057-05-04' AS date), N'みどりの日'),
  (CAST('2057-05-05' AS date), N'こどもの日'),
  (CAST('2057-07-16' AS date), N'海の日'),
  (CAST('2057-08-11' AS date), N'山の日'),
  (CAST('2057-09-17' AS date), N'敬老の日'),
  (CAST('2057-09-22' AS date), N'秋分の日'),
  (CAST('2057-10-08' AS date), N'スポーツの日'),
  (CAST('2057-11-03' AS date), N'文化の日'),
  (CAST('2057-11-23' AS date), N'勤労感謝の日'),
  (CAST('2058-01-01' AS date), N'元日'),
  (CAST('2058-01-14' AS date), N'成人の日'),
  (CAST('2058-02-11' AS date), N'建国記念の日'),
  (CAST('2058-02-23' AS date), N'天皇誕生日'),
  (CAST('2058-03-20' AS date), N'春分の日'),
  (CAST('2058-04-29' AS date), N'昭和の日'),
  (CAST('2058-05-03' AS date), N'憲法記念日'),
  (CAST('2058-05-04' AS date), N'みどりの日'),
  (CAST('2058-05-05' AS date), N'こどもの日'),
  (CAST('2058-05-06' AS date), N'休日'),
  (CAST('2058-07-15' AS date), N'海の日'),
  (CAST('2058-08-11' AS date), N'山の日'),
  (CAST('2058-08-12' AS date), N'休日'),
  (CAST('2058-09-16' AS date), N'敬老の日'),
  (CAST('2058-09-23' AS date), N'秋分の日'),
  (CAST('2058-10-14' AS date), N'スポーツの日'),
  (CAST('2058-11-03' AS date), N'文化の日'),
  (CAST('2058-11-04' AS date), N'休日'),
  (CAST('2058-11-23' AS date), N'勤労感謝の日'),
  (CAST('2059-01-01' AS date), N'元日'),
  (CAST('2059-01-13' AS date), N'成人の日'),
  (CAST('2059-02-11' AS date), N'建国記念の日'),
  (CAST('2059-02-23' AS date), N'天皇誕生日'),
  (CAST('2059-02-24' AS date), N'休日'),
  (CAST('2059-03-20' AS date), N'春分の日'),
  (CAST('2059-04-29' AS date), N'昭和の日'),
  (CAST('2059-05-03' AS date), N'憲法記念日'),
  (CAST('2059-05-04' AS date), N'みどりの日'),
  (CAST('2059-05-05' AS date), N'こどもの日'),
  (CAST('2059-05-06' AS date), N'休日'),
  (CAST('2059-07-21' AS date), N'海の日'),
  (CAST('2059-08-11' AS date), N'山の日'),
  (CAST('2059-09-15' AS date), N'敬老の日'),
  (CAST('2059-09-23' AS date), N'秋分の日'),
  (CAST('2059-10-13' AS date), N'スポーツの日'),
  (CAST('2059-11-03' AS date), N'文化の日'),
  (CAST('2059-11-23' AS date), N'勤労感謝の日'),
  (CAST('2059-11-24' AS date), N'休日'),
  (CAST('2060-01-01' AS date), N'元日'),
  (CAST('2060-01-12' AS date), N'成人の日'),
  (CAST('2060-02-11' AS date), N'建国記念の日'),
  (CAST('2060-02-23' AS date), N'天皇誕生日'),
  (CAST('2060-03-20' AS date), N'春分の日'),
  (CAST('2060-04-29' AS date), N'昭和の日'),
  (CAST('2060-05-03' AS date), N'憲法記念日'),
  (CAST('2060-05-04' AS date), N'みどりの日'),
  (CAST('2060-05-05' AS date), N'こどもの日'),
  (CAST('2060-07-19' AS date), N'海の日'),
  (CAST('2060-08-11' AS date), N'山の日'),
  (CAST('2060-09-20' AS date), N'敬老の日'),
  (CAST('2060-09-21' AS date), N'休日'),
  (CAST('2060-09-22' AS date), N'秋分の日'),
  (CAST('2060-10-11' AS date), N'スポーツの日'),
  (CAST('2060-11-03' AS date), N'文化の日'),
  (CAST('2060-11-23' AS date), N'勤労感謝の日'),
  (CAST('2061-01-01' AS date), N'元日'),
  (CAST('2061-01-10' AS date), N'成人の日'),
  (CAST('2061-02-11' AS date), N'建国記念の日'),
  (CAST('2061-02-23' AS date), N'天皇誕生日'),
  (CAST('2061-03-20' AS date), N'春分の日'),
  (CAST('2061-03-21' AS date), N'休日'),
  (CAST('2061-04-29' AS date), N'昭和の日'),
  (CAST('2061-05-03' AS date), N'憲法記念日'),
  (CAST('2061-05-04' AS date), N'みどりの日'),
  (CAST('2061-05-05' AS date), N'こどもの日'),
  (CAST('2061-07-18' AS date), N'海の日'),
  (CAST('2061-08-11' AS date), N'山の日'),
  (CAST('2061-09-19' AS date), N'敬老の日'),
  (CAST('2061-09-22' AS date), N'秋分の日'),
  (CAST('2061-10-10' AS date), N'スポーツの日'),
  (CAST('2061-11-03' AS date), N'文化の日'),
  (CAST('2061-11-23' AS date), N'勤労感謝の日'),
  (CAST('2062-01-01' AS date), N'元日'),
  (CAST('2062-01-02' AS date), N'休日'),
  (CAST('2062-01-09' AS date), N'成人の日'),
  (CAST('2062-02-11' AS date), N'建国記念の日'),
  (CAST('2062-02-23' AS date), N'天皇誕生日'),
  (CAST('2062-03-20' AS date), N'春分の日'),
  (CAST('2062-04-29' AS date), N'昭和の日'),
  (CAST('2062-05-03' AS date), N'憲法記念日'),
  (CAST('2062-05-04' AS date), N'みどりの日'),
  (CAST('2062-05-05' AS date), N'こどもの日'),
  (CAST('2062-07-17' AS date), N'海の日'),
  (CAST('2062-08-11' AS date), N'山の日'),
  (CAST('2062-09-18' AS date), N'敬老の日'),
  (CAST('2062-09-23' AS date), N'秋分の日'),
  (CAST('2062-10-09' AS date), N'スポーツの日'),
  (CAST('2062-11-03' AS date), N'文化の日'),
  (CAST('2062-11-23' AS date), N'勤労感謝の日'),
  (CAST('2063-01-01' AS date), N'元日'),
  (CAST('2063-01-08' AS date), N'成人の日'),
  (CAST('2063-02-11' AS date), N'建国記念の日'),
  (CAST('2063-02-12' AS date), N'休日'),
  (CAST('2063-02-23' AS date), N'天皇誕生日'),
  (CAST('2063-03-20' AS date), N'春分の日'),
  (CAST('2063-04-29' AS date), N'昭和の日'),
  (CAST('2063-04-30' AS date), N'休日'),
  (CAST('2063-05-03' AS date), N'憲法記念日'),
  (CAST('2063-05-04' AS date), N'みどりの日'),
  (CAST('2063-05-05' AS date), N'こどもの日'),
  (CAST('2063-07-16' AS date), N'海の日'),
  (CAST('2063-08-11' AS date), N'山の日'),
  (CAST('2063-09-17' AS date), N'敬老の日'),
  (CAST('2063-09-23' AS date), N'秋分の日'),
  (CAST('2063-09-24' AS date), N'休日'),
  (CAST('2063-10-08' AS date), N'スポーツの日'),
  (CAST('2063-11-03' AS date), N'文化の日'),
  (CAST('2063-11-23' AS date), N'勤労感謝の日'),
  (CAST('2064-01-01' AS date), N'元日'),
  (CAST('2064-01-14' AS date), N'成人の日'),
  (CAST('2064-02-11' AS date), N'建国記念の日'),
  (CAST('2064-02-23' AS date), N'天皇誕生日'),
  (CAST('2064-03-20' AS date), N'春分の日'),
  (CAST('2064-04-29' AS date), N'昭和の日'),
  (CAST('2064-05-03' AS date), N'憲法記念日'),
  (CAST('2064-05-04' AS date), N'みどりの日'),
  (CAST('2064-05-05' AS date), N'こどもの日'),
  (CAST('2064-05-06' AS date), N'休日'),
  (CAST('2064-07-21' AS date), N'海の日'),
  (CAST('2064-08-11' AS date), N'山の日'),
  (CAST('2064-09-15' AS date), N'敬老の日'),
  (CAST('2064-09-22' AS date), N'秋分の日'),
  (CAST('2064-10-13' AS date), N'スポーツの日'),
  (CAST('2064-11-03' AS date), N'文化の日'),
  (CAST('2064-11-23' AS date), N'勤労感謝の日'),
  (CAST('2064-11-24' AS date), N'休日'),
  (CAST('2065-01-01' AS date), N'元日'),
  (CAST('2065-01-12' AS date), N'成人の日'),
  (CAST('2065-02-11' AS date), N'建国記念の日'),
  (CAST('2065-02-23' AS date), N'天皇誕生日'),
  (CAST('2065-03-20' AS date), N'春分の日'),
  (CAST('2065-04-29' AS date), N'昭和の日'),
  (CAST('2065-05-03' AS date), N'憲法記念日'),
  (CAST('2065-05-04' AS date), N'みどりの日'),
  (CAST('2065-05-05' AS date), N'こどもの日'),
  (CAST('2065-05-06' AS date), N'休日'),
  (CAST('2065-07-20' AS date), N'海の日'),
  (CAST('2065-08-11' AS date), N'山の日'),
  (CAST('2065-09-21' AS date), N'敬老の日'),
  (CAST('2065-09-22' AS date), N'秋分の日'),
  (CAST('2065-10-12' AS date), N'スポーツの日'),
  (CAST('2065-11-03' AS date), N'文化の日'),
  (CAST('2065-11-23' AS date), N'勤労感謝の日'),
  (CAST('2066-01-01' AS date), N'元日'),
  (CAST('2066-01-11' AS date), N'成人の日'),
  (CAST('2066-02-11' AS date), N'建国記念の日'),
  (CAST('2066-02-23' AS date), N'天皇誕生日'),
  (CAST('2066-03-20' AS date), N'春分の日'),
  (CAST('2066-04-29' AS date), N'昭和の日'),
  (CAST('2066-05-03' AS date), N'憲法記念日'),
  (CAST('2066-05-04' AS date), N'みどりの日'),
  (CAST('2066-05-05' AS date), N'こどもの日'),
  (CAST('2066-07-19' AS date), N'海の日'),
  (CAST('2066-08-11' AS date), N'山の日'),
  (CAST('2066-09-20' AS date), N'敬老の日'),
  (CAST('2066-09-23' AS date), N'秋分の日'),
  (CAST('2066-10-11' AS date), N'スポーツの日'),
  (CAST('2066-11-03' AS date), N'文化の日'),
  (CAST('2066-11-23' AS date), N'勤労感謝の日'),
  (CAST('2067-01-01' AS date), N'元日'),
  (CAST('2067-01-10' AS date), N'成人の日'),
  (CAST('2067-02-11' AS date), N'建国記念の日'),
  (CAST('2067-02-23' AS date), N'天皇誕生日'),
  (CAST('2067-03-20' AS date), N'春分の日'),
  (CAST('2067-03-21' AS date), N'休日'),
  (CAST('2067-04-29' AS date), N'昭和の日'),
  (CAST('2067-05-03' AS date), N'憲法記念日'),
  (CAST('2067-05-04' AS date), N'みどりの日'),
  (CAST('2067-05-05' AS date), N'こどもの日'),
  (CAST('2067-07-18' AS date), N'海の日'),
  (CAST('2067-08-11' AS date), N'山の日'),
  (CAST('2067-09-19' AS date), N'敬老の日'),
  (CAST('2067-09-23' AS date), N'秋分の日'),
  (CAST('2067-10-10' AS date), N'スポーツの日'),
  (CAST('2067-11-03' AS date), N'文化の日'),
  (CAST('2067-11-23' AS date), N'勤労感謝の日'),
  (CAST('2068-01-01' AS date), N'元日'),
  (CAST('2068-01-02' AS date), N'休日'),
  (CAST('2068-01-09' AS date), N'成人の日'),
  (CAST('2068-02-11' AS date), N'建国記念の日'),
  (CAST('2068-02-23' AS date), N'天皇誕生日'),
  (CAST('2068-03-20' AS date), N'春分の日'),
  (CAST('2068-04-29' AS date), N'昭和の日'),
  (CAST('2068-04-30' AS date), N'休日'),
  (CAST('2068-05-03' AS date), N'憲法記念日'),
  (CAST('2068-05-04' AS date), N'みどりの日'),
  (CAST('2068-05-05' AS date), N'こどもの日'),
  (CAST('2068-07-16' AS date), N'海の日'),
  (CAST('2068-08-11' AS date), N'山の日'),
  (CAST('2068-09-17' AS date), N'敬老の日'),
  (CAST('2068-09-22' AS date), N'秋分の日'),
  (CAST('2068-10-08' AS date), N'スポーツの日'),
  (CAST('2068-11-03' AS date), N'文化の日'),
  (CAST('2068-11-23' AS date), N'勤労感謝の日'),
  (CAST('2069-01-01' AS date), N'元日'),
  (CAST('2069-01-14' AS date), N'成人の日'),
  (CAST('2069-02-11' AS date), N'建国記念の日'),
  (CAST('2069-02-23' AS date), N'天皇誕生日'),
  (CAST('2069-03-20' AS date), N'春分の日'),
  (CAST('2069-04-29' AS date), N'昭和の日'),
  (CAST('2069-05-03' AS date), N'憲法記念日'),
  (CAST('2069-05-04' AS date), N'みどりの日'),
  (CAST('2069-05-05' AS date), N'こどもの日'),
  (CAST('2069-05-06' AS date), N'休日'),
  (CAST('2069-07-15' AS date), N'海の日'),
  (CAST('2069-08-11' AS date), N'山の日'),
  (CAST('2069-08-12' AS date), N'休日'),
  (CAST('2069-09-16' AS date), N'敬老の日'),
  (CAST('2069-09-22' AS date), N'秋分の日'),
  (CAST('2069-09-23' AS date), N'休日'),
  (CAST('2069-10-14' AS date), N'スポーツの日'),
  (CAST('2069-11-03' AS date), N'文化の日'),
  (CAST('2069-11-04' AS date), N'休日'),
  (CAST('2069-11-23' AS date), N'勤労感謝の日'),
  (CAST('2070-01-01' AS date), N'元日'),
  (CAST('2070-01-13' AS date), N'成人の日'),
  (CAST('2070-02-11' AS date), N'建国記念の日'),
  (CAST('2070-02-23' AS date), N'天皇誕生日'),
  (CAST('2070-02-24' AS date), N'休日'),
  (CAST('2070-03-20' AS date), N'春分の日'),
  (CAST('2070-04-29' AS date), N'昭和の日'),
  (CAST('2070-05-03' AS date), N'憲法記念日'),
  (CAST('2070-05-04' AS date), N'みどりの日'),
  (CAST('2070-05-05' AS date), N'こどもの日'),
  (CAST('2070-05-06' AS date), N'休日'),
  (CAST('2070-07-21' AS date), N'海の日'),
  (CAST('2070-08-11' AS date), N'山の日'),
  (CAST('2070-09-15' AS date), N'敬老の日'),
  (CAST('2070-09-23' AS date), N'秋分の日'),
  (CAST('2070-10-13' AS date), N'スポーツの日'),
  (CAST('2070-11-03' AS date), N'文化の日'),
  (CAST('2070-11-23' AS date), N'勤労感謝の日'),
  (CAST('2070-11-24' AS date), N'休日'),
  (CAST('2071-01-01' AS date), N'元日'),
  (CAST('2071-01-12' AS date), N'成人の日'),
  (CAST('2071-02-11' AS date), N'建国記念の日'),
  (CAST('2071-02-23' AS date), N'天皇誕生日'),
  (CAST('2071-03-20' AS date), N'春分の日'),
  (CAST('2071-04-29' AS date), N'昭和の日'),
  (CAST('2071-05-03' AS date), N'憲法記念日'),
  (CAST('2071-05-04' AS date), N'みどりの日'),
  (CAST('2071-05-05' AS date), N'こどもの日'),
  (CAST('2071-05-06' AS date), N'休日'),
  (CAST('2071-07-20' AS date), N'海の日'),
  (CAST('2071-08-11' AS date), N'山の日'),
  (CAST('2071-09-21' AS date), N'敬老の日'),
  (CAST('2071-09-22' AS date), N'休日'),
  (CAST('2071-09-23' AS date), N'秋分の日'),
  (CAST('2071-10-12' AS date), N'スポーツの日'),
  (CAST('2071-11-03' AS date), N'文化の日'),
  (CAST('2071-11-23' AS date), N'勤労感謝の日'),
  (CAST('2072-01-01' AS date), N'元日'),
  (CAST('2072-01-11' AS date), N'成人の日'),
  (CAST('2072-02-11' AS date), N'建国記念の日'),
  (CAST('2072-02-23' AS date), N'天皇誕生日'),
  (CAST('2072-03-20' AS date), N'春分の日'),
  (CAST('2072-03-21' AS date), N'休日'),
  (CAST('2072-04-29' AS date), N'昭和の日'),
  (CAST('2072-05-03' AS date), N'憲法記念日'),
  (CAST('2072-05-04' AS date), N'みどりの日'),
  (CAST('2072-05-05' AS date), N'こどもの日'),
  (CAST('2072-07-18' AS date), N'海の日'),
  (CAST('2072-08-11' AS date), N'山の日'),
  (CAST('2072-09-19' AS date), N'敬老の日'),
  (CAST('2072-09-22' AS date), N'秋分の日'),
  (CAST('2072-10-10' AS date), N'スポーツの日'),
  (CAST('2072-11-03' AS date), N'文化の日'),
  (CAST('2072-11-23' AS date), N'勤労感謝の日'),
  (CAST('2073-01-01' AS date), N'元日'),
  (CAST('2073-01-02' AS date), N'休日'),
  (CAST('2073-01-09' AS date), N'成人の日'),
  (CAST('2073-02-11' AS date), N'建国記念の日'),
  (CAST('2073-02-23' AS date), N'天皇誕生日'),
  (CAST('2073-03-20' AS date), N'春分の日'),
  (CAST('2073-04-29' AS date), N'昭和の日'),
  (CAST('2073-05-03' AS date), N'憲法記念日'),
  (CAST('2073-05-04' AS date), N'みどりの日'),
  (CAST('2073-05-05' AS date), N'こどもの日'),
  (CAST('2073-07-17' AS date), N'海の日'),
  (CAST('2073-08-11' AS date), N'山の日'),
  (CAST('2073-09-18' AS date), N'敬老の日'),
  (CAST('2073-09-22' AS date), N'秋分の日'),
  (CAST('2073-10-09' AS date), N'スポーツの日'),
  (CAST('2073-11-03' AS date), N'文化の日'),
  (CAST('2073-11-23' AS date), N'勤労感謝の日'),
  (CAST('2074-01-01' AS date), N'元日'),
  (CAST('2074-01-08' AS date), N'成人の日'),
  (CAST('2074-02-11' AS date), N'建国記念の日'),
  (CAST('2074-02-12' AS date), N'休日'),
  (CAST('2074-02-23' AS date), N'天皇誕生日'),
  (CAST('2074-03-20' AS date), N'春分の日'),
  (CAST('2074-04-29' AS date), N'昭和の日'),
  (CAST('2074-04-30' AS date), N'休日'),
  (CAST('2074-05-03' AS date), N'憲法記念日'),
  (CAST('2074-05-04' AS date), N'みどりの日'),
  (CAST('2074-05-05' AS date), N'こどもの日'),
  (CAST('2074-07-16' AS date), N'海の日'),
  (CAST('2074-08-11' AS date), N'山の日'),
  (CAST('2074-09-17' AS date), N'敬老の日'),
  (CAST('2074-09-23' AS date), N'秋分の日'),
  (CAST('2074-09-24' AS date), N'休日'),
  (CAST('2074-10-08' AS date), N'スポーツの日'),
  (CAST('2074-11-03' AS date), N'文化の日'),
  (CAST('2074-11-23' AS date), N'勤労感謝の日'),
  (CAST('2075-01-01' AS date), N'元日'),
  (CAST('2075-01-14' AS date), N'成人の日'),
  (CAST('2075-02-11' AS date), N'建国記念の日'),
  (CAST('2075-02-23' AS date), N'天皇誕生日'),
  (CAST('2075-03-20' AS date), N'春分の日'),
  (CAST('2075-04-29' AS date), N'昭和の日'),
  (CAST('2075-05-03' AS date), N'憲法記念日'),
  (CAST('2075-05-04' AS date), N'みどりの日'),
  (CAST('2075-05-05' AS date), N'こどもの日'),
  (CAST('2075-05-06' AS date), N'休日'),
  (CAST('2075-07-15' AS date), N'海の日'),
  (CAST('2075-08-11' AS date), N'山の日'),
  (CAST('2075-08-12' AS date), N'休日'),
  (CAST('2075-09-16' AS date), N'敬老の日'),
  (CAST('2075-09-23' AS date), N'秋分の日'),
  (CAST('2075-10-14' AS date), N'スポーツの日'),
  (CAST('2075-11-03' AS date), N'文化の日'),
  (CAST('2075-11-04' AS date), N'休日'),
  (CAST('2075-11-23' AS date), N'勤労感謝の日'),
  (CAST('2076-01-01' AS date), N'元日'),
  (CAST('2076-01-13' AS date), N'成人の日'),
  (CAST('2076-02-11' AS date), N'建国記念の日'),
  (CAST('2076-02-23' AS date), N'天皇誕生日'),
  (CAST('2076-02-24' AS date), N'休日'),
  (CAST('2076-03-20' AS date), N'春分の日'),
  (CAST('2076-04-29' AS date), N'昭和の日'),
  (CAST('2076-05-03' AS date), N'憲法記念日'),
  (CAST('2076-05-04' AS date), N'みどりの日'),
  (CAST('2076-05-05' AS date), N'こどもの日'),
  (CAST('2076-05-06' AS date), N'休日'),
  (CAST('2076-07-20' AS date), N'海の日'),
  (CAST('2076-08-11' AS date), N'山の日'),
  (CAST('2076-09-21' AS date), N'敬老の日'),
  (CAST('2076-09-22' AS date), N'秋分の日'),
  (CAST('2076-10-12' AS date), N'スポーツの日'),
  (CAST('2076-11-03' AS date), N'文化の日'),
  (CAST('2076-11-23' AS date), N'勤労感謝の日'),
  (CAST('2077-01-01' AS date), N'元日'),
  (CAST('2077-01-11' AS date), N'成人の日'),
  (CAST('2077-02-11' AS date), N'建国記念の日'),
  (CAST('2077-02-23' AS date), N'天皇誕生日'),
  (CAST('2077-03-20' AS date), N'春分の日'),
  (CAST('2077-04-29' AS date), N'昭和の日'),
  (CAST('2077-05-03' AS date), N'憲法記念日'),
  (CAST('2077-05-04' AS date), N'みどりの日'),
  (CAST('2077-05-05' AS date), N'こどもの日'),
  (CAST('2077-07-19' AS date), N'海の日'),
  (CAST('2077-08-11' AS date), N'山の日'),
  (CAST('2077-09-20' AS date), N'敬老の日'),
  (CAST('2077-09-21' AS date), N'休日'),
  (CAST('2077-09-22' AS date), N'秋分の日'),
  (CAST('2077-10-11' AS date), N'スポーツの日'),
  (CAST('2077-11-03' AS date), N'文化の日'),
  (CAST('2077-11-23' AS date), N'勤労感謝の日'),
  (CAST('2078-01-01' AS date), N'元日'),
  (CAST('2078-01-10' AS date), N'成人の日'),
  (CAST('2078-02-11' AS date), N'建国記念の日'),
  (CAST('2078-02-23' AS date), N'天皇誕生日'),
  (CAST('2078-03-20' AS date), N'春分の日'),
  (CAST('2078-03-21' AS date), N'休日'),
  (CAST('2078-04-29' AS date), N'昭和の日'),
  (CAST('2078-05-03' AS date), N'憲法記念日'),
  (CAST('2078-05-04' AS date), N'みどりの日'),
  (CAST('2078-05-05' AS date), N'こどもの日'),
  (CAST('2078-07-18' AS date), N'海の日'),
  (CAST('2078-08-11' AS date), N'山の日'),
  (CAST('2078-09-19' AS date), N'敬老の日'),
  (CAST('2078-09-22' AS date), N'秋分の日'),
  (CAST('2078-10-10' AS date), N'スポーツの日'),
  (CAST('2078-11-03' AS date), N'文化の日'),
  (CAST('2078-11-23' AS date), N'勤労感謝の日'),
  (CAST('2079-01-01' AS date), N'元日'),
  (CAST('2079-01-02' AS date), N'休日'),
  (CAST('2079-01-09' AS date), N'成人の日'),
  (CAST('2079-02-11' AS date), N'建国記念の日'),
  (CAST('2079-02-23' AS date), N'天皇誕生日'),
  (CAST('2079-03-20' AS date), N'春分の日'),
  (CAST('2079-04-29' AS date), N'昭和の日'),
  (CAST('2079-05-03' AS date), N'憲法記念日'),
  (CAST('2079-05-04' AS date), N'みどりの日'),
  (CAST('2079-05-05' AS date), N'こどもの日'),
  (CAST('2079-07-17' AS date), N'海の日'),
  (CAST('2079-08-11' AS date), N'山の日'),
  (CAST('2079-09-18' AS date), N'敬老の日'),
  (CAST('2079-09-23' AS date), N'秋分の日'),
  (CAST('2079-10-09' AS date), N'スポーツの日'),
  (CAST('2079-11-03' AS date), N'文化の日'),
  (CAST('2079-11-23' AS date), N'勤労感謝の日'),
  (CAST('2080-01-01' AS date), N'元日'),
  (CAST('2080-01-08' AS date), N'成人の日'),
  (CAST('2080-02-11' AS date), N'建国記念の日'),
  (CAST('2080-02-12' AS date), N'休日'),
  (CAST('2080-02-23' AS date), N'天皇誕生日'),
  (CAST('2080-03-20' AS date), N'春分の日');
GO
INSERT INTO hikarikit.calendar_holiday (hday, hname) VALUES
  (CAST('2080-04-29' AS date), N'昭和の日'),
  (CAST('2080-05-03' AS date), N'憲法記念日'),
  (CAST('2080-05-04' AS date), N'みどりの日'),
  (CAST('2080-05-05' AS date), N'こどもの日'),
  (CAST('2080-05-06' AS date), N'休日'),
  (CAST('2080-07-15' AS date), N'海の日'),
  (CAST('2080-08-11' AS date), N'山の日'),
  (CAST('2080-08-12' AS date), N'休日'),
  (CAST('2080-09-16' AS date), N'敬老の日'),
  (CAST('2080-09-22' AS date), N'秋分の日'),
  (CAST('2080-09-23' AS date), N'休日'),
  (CAST('2080-10-14' AS date), N'スポーツの日'),
  (CAST('2080-11-03' AS date), N'文化の日'),
  (CAST('2080-11-04' AS date), N'休日'),
  (CAST('2080-11-23' AS date), N'勤労感謝の日'),
  (CAST('2081-01-01' AS date), N'元日'),
  (CAST('2081-01-13' AS date), N'成人の日'),
  (CAST('2081-02-11' AS date), N'建国記念の日'),
  (CAST('2081-02-23' AS date), N'天皇誕生日'),
  (CAST('2081-02-24' AS date), N'休日'),
  (CAST('2081-03-20' AS date), N'春分の日'),
  (CAST('2081-04-29' AS date), N'昭和の日'),
  (CAST('2081-05-03' AS date), N'憲法記念日'),
  (CAST('2081-05-04' AS date), N'みどりの日'),
  (CAST('2081-05-05' AS date), N'こどもの日'),
  (CAST('2081-05-06' AS date), N'休日'),
  (CAST('2081-07-21' AS date), N'海の日'),
  (CAST('2081-08-11' AS date), N'山の日'),
  (CAST('2081-09-15' AS date), N'敬老の日'),
  (CAST('2081-09-22' AS date), N'秋分の日'),
  (CAST('2081-10-13' AS date), N'スポーツの日'),
  (CAST('2081-11-03' AS date), N'文化の日'),
  (CAST('2081-11-23' AS date), N'勤労感謝の日'),
  (CAST('2081-11-24' AS date), N'休日'),
  (CAST('2082-01-01' AS date), N'元日'),
  (CAST('2082-01-12' AS date), N'成人の日'),
  (CAST('2082-02-11' AS date), N'建国記念の日'),
  (CAST('2082-02-23' AS date), N'天皇誕生日'),
  (CAST('2082-03-20' AS date), N'春分の日'),
  (CAST('2082-04-29' AS date), N'昭和の日'),
  (CAST('2082-05-03' AS date), N'憲法記念日'),
  (CAST('2082-05-04' AS date), N'みどりの日'),
  (CAST('2082-05-05' AS date), N'こどもの日'),
  (CAST('2082-05-06' AS date), N'休日'),
  (CAST('2082-07-20' AS date), N'海の日'),
  (CAST('2082-08-11' AS date), N'山の日'),
  (CAST('2082-09-21' AS date), N'敬老の日'),
  (CAST('2082-09-22' AS date), N'秋分の日'),
  (CAST('2082-10-12' AS date), N'スポーツの日'),
  (CAST('2082-11-03' AS date), N'文化の日'),
  (CAST('2082-11-23' AS date), N'勤労感謝の日'),
  (CAST('2083-01-01' AS date), N'元日'),
  (CAST('2083-01-11' AS date), N'成人の日'),
  (CAST('2083-02-11' AS date), N'建国記念の日'),
  (CAST('2083-02-23' AS date), N'天皇誕生日'),
  (CAST('2083-03-20' AS date), N'春分の日'),
  (CAST('2083-04-29' AS date), N'昭和の日'),
  (CAST('2083-05-03' AS date), N'憲法記念日'),
  (CAST('2083-05-04' AS date), N'みどりの日'),
  (CAST('2083-05-05' AS date), N'こどもの日'),
  (CAST('2083-07-19' AS date), N'海の日'),
  (CAST('2083-08-11' AS date), N'山の日'),
  (CAST('2083-09-20' AS date), N'敬老の日'),
  (CAST('2083-09-23' AS date), N'秋分の日'),
  (CAST('2083-10-11' AS date), N'スポーツの日'),
  (CAST('2083-11-03' AS date), N'文化の日'),
  (CAST('2083-11-23' AS date), N'勤労感謝の日'),
  (CAST('2084-01-01' AS date), N'元日'),
  (CAST('2084-01-10' AS date), N'成人の日'),
  (CAST('2084-02-11' AS date), N'建国記念の日'),
  (CAST('2084-02-23' AS date), N'天皇誕生日'),
  (CAST('2084-03-20' AS date), N'春分の日'),
  (CAST('2084-04-29' AS date), N'昭和の日'),
  (CAST('2084-05-03' AS date), N'憲法記念日'),
  (CAST('2084-05-04' AS date), N'みどりの日'),
  (CAST('2084-05-05' AS date), N'こどもの日'),
  (CAST('2084-07-17' AS date), N'海の日'),
  (CAST('2084-08-11' AS date), N'山の日'),
  (CAST('2084-09-18' AS date), N'敬老の日'),
  (CAST('2084-09-22' AS date), N'秋分の日'),
  (CAST('2084-10-09' AS date), N'スポーツの日'),
  (CAST('2084-11-03' AS date), N'文化の日'),
  (CAST('2084-11-23' AS date), N'勤労感謝の日'),
  (CAST('2085-01-01' AS date), N'元日'),
  (CAST('2085-01-08' AS date), N'成人の日'),
  (CAST('2085-02-11' AS date), N'建国記念の日'),
  (CAST('2085-02-12' AS date), N'休日'),
  (CAST('2085-02-23' AS date), N'天皇誕生日'),
  (CAST('2085-03-20' AS date), N'春分の日'),
  (CAST('2085-04-29' AS date), N'昭和の日'),
  (CAST('2085-04-30' AS date), N'休日'),
  (CAST('2085-05-03' AS date), N'憲法記念日'),
  (CAST('2085-05-04' AS date), N'みどりの日'),
  (CAST('2085-05-05' AS date), N'こどもの日'),
  (CAST('2085-07-16' AS date), N'海の日'),
  (CAST('2085-08-11' AS date), N'山の日'),
  (CAST('2085-09-17' AS date), N'敬老の日'),
  (CAST('2085-09-22' AS date), N'秋分の日'),
  (CAST('2085-10-08' AS date), N'スポーツの日'),
  (CAST('2085-11-03' AS date), N'文化の日'),
  (CAST('2085-11-23' AS date), N'勤労感謝の日'),
  (CAST('2086-01-01' AS date), N'元日'),
  (CAST('2086-01-14' AS date), N'成人の日'),
  (CAST('2086-02-11' AS date), N'建国記念の日'),
  (CAST('2086-02-23' AS date), N'天皇誕生日'),
  (CAST('2086-03-20' AS date), N'春分の日'),
  (CAST('2086-04-29' AS date), N'昭和の日'),
  (CAST('2086-05-03' AS date), N'憲法記念日'),
  (CAST('2086-05-04' AS date), N'みどりの日'),
  (CAST('2086-05-05' AS date), N'こどもの日'),
  (CAST('2086-05-06' AS date), N'休日'),
  (CAST('2086-07-15' AS date), N'海の日'),
  (CAST('2086-08-11' AS date), N'山の日'),
  (CAST('2086-08-12' AS date), N'休日'),
  (CAST('2086-09-16' AS date), N'敬老の日'),
  (CAST('2086-09-22' AS date), N'秋分の日'),
  (CAST('2086-09-23' AS date), N'休日'),
  (CAST('2086-10-14' AS date), N'スポーツの日'),
  (CAST('2086-11-03' AS date), N'文化の日'),
  (CAST('2086-11-04' AS date), N'休日'),
  (CAST('2086-11-23' AS date), N'勤労感謝の日'),
  (CAST('2087-01-01' AS date), N'元日'),
  (CAST('2087-01-13' AS date), N'成人の日'),
  (CAST('2087-02-11' AS date), N'建国記念の日'),
  (CAST('2087-02-23' AS date), N'天皇誕生日'),
  (CAST('2087-02-24' AS date), N'休日'),
  (CAST('2087-03-20' AS date), N'春分の日'),
  (CAST('2087-04-29' AS date), N'昭和の日'),
  (CAST('2087-05-03' AS date), N'憲法記念日'),
  (CAST('2087-05-04' AS date), N'みどりの日'),
  (CAST('2087-05-05' AS date), N'こどもの日'),
  (CAST('2087-05-06' AS date), N'休日'),
  (CAST('2087-07-21' AS date), N'海の日'),
  (CAST('2087-08-11' AS date), N'山の日'),
  (CAST('2087-09-15' AS date), N'敬老の日'),
  (CAST('2087-09-23' AS date), N'秋分の日'),
  (CAST('2087-10-13' AS date), N'スポーツの日'),
  (CAST('2087-11-03' AS date), N'文化の日'),
  (CAST('2087-11-23' AS date), N'勤労感謝の日'),
  (CAST('2087-11-24' AS date), N'休日'),
  (CAST('2088-01-01' AS date), N'元日'),
  (CAST('2088-01-12' AS date), N'成人の日'),
  (CAST('2088-02-11' AS date), N'建国記念の日'),
  (CAST('2088-02-23' AS date), N'天皇誕生日'),
  (CAST('2088-03-20' AS date), N'春分の日'),
  (CAST('2088-04-29' AS date), N'昭和の日'),
  (CAST('2088-05-03' AS date), N'憲法記念日'),
  (CAST('2088-05-04' AS date), N'みどりの日'),
  (CAST('2088-05-05' AS date), N'こどもの日'),
  (CAST('2088-07-19' AS date), N'海の日'),
  (CAST('2088-08-11' AS date), N'山の日'),
  (CAST('2088-09-20' AS date), N'敬老の日'),
  (CAST('2088-09-21' AS date), N'休日'),
  (CAST('2088-09-22' AS date), N'秋分の日'),
  (CAST('2088-10-11' AS date), N'スポーツの日'),
  (CAST('2088-11-03' AS date), N'文化の日'),
  (CAST('2088-11-23' AS date), N'勤労感謝の日'),
  (CAST('2089-01-01' AS date), N'元日'),
  (CAST('2089-01-10' AS date), N'成人の日'),
  (CAST('2089-02-11' AS date), N'建国記念の日'),
  (CAST('2089-02-23' AS date), N'天皇誕生日'),
  (CAST('2089-03-20' AS date), N'春分の日'),
  (CAST('2089-03-21' AS date), N'休日'),
  (CAST('2089-04-29' AS date), N'昭和の日'),
  (CAST('2089-05-03' AS date), N'憲法記念日'),
  (CAST('2089-05-04' AS date), N'みどりの日'),
  (CAST('2089-05-05' AS date), N'こどもの日'),
  (CAST('2089-07-18' AS date), N'海の日'),
  (CAST('2089-08-11' AS date), N'山の日'),
  (CAST('2089-09-19' AS date), N'敬老の日'),
  (CAST('2089-09-22' AS date), N'秋分の日'),
  (CAST('2089-10-10' AS date), N'スポーツの日'),
  (CAST('2089-11-03' AS date), N'文化の日'),
  (CAST('2089-11-23' AS date), N'勤労感謝の日'),
  (CAST('2090-01-01' AS date), N'元日'),
  (CAST('2090-01-02' AS date), N'休日'),
  (CAST('2090-01-09' AS date), N'成人の日'),
  (CAST('2090-02-11' AS date), N'建国記念の日'),
  (CAST('2090-02-23' AS date), N'天皇誕生日'),
  (CAST('2090-03-20' AS date), N'春分の日'),
  (CAST('2090-04-29' AS date), N'昭和の日'),
  (CAST('2090-05-03' AS date), N'憲法記念日'),
  (CAST('2090-05-04' AS date), N'みどりの日'),
  (CAST('2090-05-05' AS date), N'こどもの日'),
  (CAST('2090-07-17' AS date), N'海の日'),
  (CAST('2090-08-11' AS date), N'山の日'),
  (CAST('2090-09-18' AS date), N'敬老の日'),
  (CAST('2090-09-22' AS date), N'秋分の日'),
  (CAST('2090-10-09' AS date), N'スポーツの日'),
  (CAST('2090-11-03' AS date), N'文化の日'),
  (CAST('2090-11-23' AS date), N'勤労感謝の日'),
  (CAST('2091-01-01' AS date), N'元日'),
  (CAST('2091-01-08' AS date), N'成人の日'),
  (CAST('2091-02-11' AS date), N'建国記念の日'),
  (CAST('2091-02-12' AS date), N'休日'),
  (CAST('2091-02-23' AS date), N'天皇誕生日'),
  (CAST('2091-03-20' AS date), N'春分の日'),
  (CAST('2091-04-29' AS date), N'昭和の日'),
  (CAST('2091-04-30' AS date), N'休日'),
  (CAST('2091-05-03' AS date), N'憲法記念日'),
  (CAST('2091-05-04' AS date), N'みどりの日'),
  (CAST('2091-05-05' AS date), N'こどもの日'),
  (CAST('2091-07-16' AS date), N'海の日'),
  (CAST('2091-08-11' AS date), N'山の日'),
  (CAST('2091-09-17' AS date), N'敬老の日'),
  (CAST('2091-09-23' AS date), N'秋分の日'),
  (CAST('2091-09-24' AS date), N'休日'),
  (CAST('2091-10-08' AS date), N'スポーツの日'),
  (CAST('2091-11-03' AS date), N'文化の日'),
  (CAST('2091-11-23' AS date), N'勤労感謝の日'),
  (CAST('2092-01-01' AS date), N'元日'),
  (CAST('2092-01-14' AS date), N'成人の日'),
  (CAST('2092-02-11' AS date), N'建国記念の日'),
  (CAST('2092-02-23' AS date), N'天皇誕生日'),
  (CAST('2092-03-19' AS date), N'春分の日'),
  (CAST('2092-04-29' AS date), N'昭和の日'),
  (CAST('2092-05-03' AS date), N'憲法記念日'),
  (CAST('2092-05-04' AS date), N'みどりの日'),
  (CAST('2092-05-05' AS date), N'こどもの日'),
  (CAST('2092-05-06' AS date), N'休日'),
  (CAST('2092-07-21' AS date), N'海の日'),
  (CAST('2092-08-11' AS date), N'山の日'),
  (CAST('2092-09-15' AS date), N'敬老の日'),
  (CAST('2092-09-22' AS date), N'秋分の日'),
  (CAST('2092-10-13' AS date), N'スポーツの日'),
  (CAST('2092-11-03' AS date), N'文化の日'),
  (CAST('2092-11-23' AS date), N'勤労感謝の日'),
  (CAST('2092-11-24' AS date), N'休日'),
  (CAST('2093-01-01' AS date), N'元日'),
  (CAST('2093-01-12' AS date), N'成人の日'),
  (CAST('2093-02-11' AS date), N'建国記念の日'),
  (CAST('2093-02-23' AS date), N'天皇誕生日'),
  (CAST('2093-03-20' AS date), N'春分の日'),
  (CAST('2093-04-29' AS date), N'昭和の日'),
  (CAST('2093-05-03' AS date), N'憲法記念日'),
  (CAST('2093-05-04' AS date), N'みどりの日'),
  (CAST('2093-05-05' AS date), N'こどもの日'),
  (CAST('2093-05-06' AS date), N'休日'),
  (CAST('2093-07-20' AS date), N'海の日'),
  (CAST('2093-08-11' AS date), N'山の日'),
  (CAST('2093-09-21' AS date), N'敬老の日'),
  (CAST('2093-09-22' AS date), N'秋分の日'),
  (CAST('2093-10-12' AS date), N'スポーツの日'),
  (CAST('2093-11-03' AS date), N'文化の日'),
  (CAST('2093-11-23' AS date), N'勤労感謝の日'),
  (CAST('2094-01-01' AS date), N'元日'),
  (CAST('2094-01-11' AS date), N'成人の日'),
  (CAST('2094-02-11' AS date), N'建国記念の日'),
  (CAST('2094-02-23' AS date), N'天皇誕生日'),
  (CAST('2094-03-20' AS date), N'春分の日'),
  (CAST('2094-04-29' AS date), N'昭和の日'),
  (CAST('2094-05-03' AS date), N'憲法記念日'),
  (CAST('2094-05-04' AS date), N'みどりの日'),
  (CAST('2094-05-05' AS date), N'こどもの日'),
  (CAST('2094-07-19' AS date), N'海の日'),
  (CAST('2094-08-11' AS date), N'山の日'),
  (CAST('2094-09-20' AS date), N'敬老の日'),
  (CAST('2094-09-21' AS date), N'休日'),
  (CAST('2094-09-22' AS date), N'秋分の日'),
  (CAST('2094-10-11' AS date), N'スポーツの日'),
  (CAST('2094-11-03' AS date), N'文化の日'),
  (CAST('2094-11-23' AS date), N'勤労感謝の日'),
  (CAST('2095-01-01' AS date), N'元日'),
  (CAST('2095-01-10' AS date), N'成人の日'),
  (CAST('2095-02-11' AS date), N'建国記念の日'),
  (CAST('2095-02-23' AS date), N'天皇誕生日'),
  (CAST('2095-03-20' AS date), N'春分の日'),
  (CAST('2095-03-21' AS date), N'休日'),
  (CAST('2095-04-29' AS date), N'昭和の日'),
  (CAST('2095-05-03' AS date), N'憲法記念日'),
  (CAST('2095-05-04' AS date), N'みどりの日'),
  (CAST('2095-05-05' AS date), N'こどもの日'),
  (CAST('2095-07-18' AS date), N'海の日'),
  (CAST('2095-08-11' AS date), N'山の日'),
  (CAST('2095-09-19' AS date), N'敬老の日'),
  (CAST('2095-09-23' AS date), N'秋分の日'),
  (CAST('2095-10-10' AS date), N'スポーツの日'),
  (CAST('2095-11-03' AS date), N'文化の日'),
  (CAST('2095-11-23' AS date), N'勤労感謝の日'),
  (CAST('2096-01-01' AS date), N'元日'),
  (CAST('2096-01-02' AS date), N'休日'),
  (CAST('2096-01-09' AS date), N'成人の日'),
  (CAST('2096-02-11' AS date), N'建国記念の日'),
  (CAST('2096-02-23' AS date), N'天皇誕生日'),
  (CAST('2096-03-19' AS date), N'春分の日'),
  (CAST('2096-04-29' AS date), N'昭和の日'),
  (CAST('2096-04-30' AS date), N'休日'),
  (CAST('2096-05-03' AS date), N'憲法記念日'),
  (CAST('2096-05-04' AS date), N'みどりの日'),
  (CAST('2096-05-05' AS date), N'こどもの日'),
  (CAST('2096-07-16' AS date), N'海の日'),
  (CAST('2096-08-11' AS date), N'山の日'),
  (CAST('2096-09-17' AS date), N'敬老の日'),
  (CAST('2096-09-22' AS date), N'秋分の日'),
  (CAST('2096-10-08' AS date), N'スポーツの日'),
  (CAST('2096-11-03' AS date), N'文化の日'),
  (CAST('2096-11-23' AS date), N'勤労感謝の日'),
  (CAST('2097-01-01' AS date), N'元日'),
  (CAST('2097-01-14' AS date), N'成人の日'),
  (CAST('2097-02-11' AS date), N'建国記念の日'),
  (CAST('2097-02-23' AS date), N'天皇誕生日'),
  (CAST('2097-03-20' AS date), N'春分の日'),
  (CAST('2097-04-29' AS date), N'昭和の日'),
  (CAST('2097-05-03' AS date), N'憲法記念日'),
  (CAST('2097-05-04' AS date), N'みどりの日'),
  (CAST('2097-05-05' AS date), N'こどもの日'),
  (CAST('2097-05-06' AS date), N'休日'),
  (CAST('2097-07-15' AS date), N'海の日'),
  (CAST('2097-08-11' AS date), N'山の日'),
  (CAST('2097-08-12' AS date), N'休日'),
  (CAST('2097-09-16' AS date), N'敬老の日'),
  (CAST('2097-09-22' AS date), N'秋分の日'),
  (CAST('2097-09-23' AS date), N'休日'),
  (CAST('2097-10-14' AS date), N'スポーツの日'),
  (CAST('2097-11-03' AS date), N'文化の日'),
  (CAST('2097-11-04' AS date), N'休日'),
  (CAST('2097-11-23' AS date), N'勤労感謝の日'),
  (CAST('2098-01-01' AS date), N'元日'),
  (CAST('2098-01-13' AS date), N'成人の日'),
  (CAST('2098-02-11' AS date), N'建国記念の日'),
  (CAST('2098-02-23' AS date), N'天皇誕生日'),
  (CAST('2098-02-24' AS date), N'休日'),
  (CAST('2098-03-20' AS date), N'春分の日'),
  (CAST('2098-04-29' AS date), N'昭和の日'),
  (CAST('2098-05-03' AS date), N'憲法記念日'),
  (CAST('2098-05-04' AS date), N'みどりの日'),
  (CAST('2098-05-05' AS date), N'こどもの日'),
  (CAST('2098-05-06' AS date), N'休日'),
  (CAST('2098-07-21' AS date), N'海の日'),
  (CAST('2098-08-11' AS date), N'山の日'),
  (CAST('2098-09-15' AS date), N'敬老の日'),
  (CAST('2098-09-22' AS date), N'秋分の日'),
  (CAST('2098-10-13' AS date), N'スポーツの日'),
  (CAST('2098-11-03' AS date), N'文化の日'),
  (CAST('2098-11-23' AS date), N'勤労感謝の日'),
  (CAST('2098-11-24' AS date), N'休日'),
  (CAST('2099-01-01' AS date), N'元日'),
  (CAST('2099-01-12' AS date), N'成人の日'),
  (CAST('2099-02-11' AS date), N'建国記念の日'),
  (CAST('2099-02-23' AS date), N'天皇誕生日'),
  (CAST('2099-03-20' AS date), N'春分の日'),
  (CAST('2099-04-29' AS date), N'昭和の日'),
  (CAST('2099-05-03' AS date), N'憲法記念日'),
  (CAST('2099-05-04' AS date), N'みどりの日'),
  (CAST('2099-05-05' AS date), N'こどもの日'),
  (CAST('2099-05-06' AS date), N'休日'),
  (CAST('2099-07-20' AS date), N'海の日'),
  (CAST('2099-08-11' AS date), N'山の日'),
  (CAST('2099-09-21' AS date), N'敬老の日'),
  (CAST('2099-09-22' AS date), N'休日'),
  (CAST('2099-09-23' AS date), N'秋分の日'),
  (CAST('2099-10-12' AS date), N'スポーツの日'),
  (CAST('2099-11-03' AS date), N'文化の日'),
  (CAST('2099-11-23' AS date), N'勤労感謝の日');
GO

