-- JP Hikari Kit SQL 版（SQL Server）: 名寄せモジュール（ゆれをそろえる正規化）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose.Nayose。手順は 説明書_名寄せモジュール.md。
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
