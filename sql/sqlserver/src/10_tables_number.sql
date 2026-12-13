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
