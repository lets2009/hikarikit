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
