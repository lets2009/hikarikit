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
