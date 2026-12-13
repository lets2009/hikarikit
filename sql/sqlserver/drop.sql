-- JP Hikari Kit SQL 版（SQL Server）を取り除く: スキーマ hikarikit の関数・表・型・スキーマを消す。
-- 使い方: sqlcmd -S サーバー -d データベース名 -f 65001 -b -i drop.sql
SET NOCOUNT ON;
GO
IF SCHEMA_ID(N'hikarikit') IS NOT NULL
BEGIN
    DECLARE @sql nvarchar(max) = N'';
    SELECT @sql += N'DROP FUNCTION hikarikit.' + QUOTENAME(o.name) + N';' + NCHAR(10)
      FROM sys.objects o WHERE o.schema_id = SCHEMA_ID(N'hikarikit') AND o.type IN (N'FN', N'IF', N'TF');
    SELECT @sql += N'DROP PROCEDURE hikarikit.' + QUOTENAME(o.name) + N';' + NCHAR(10)
      FROM sys.objects o WHERE o.schema_id = SCHEMA_ID(N'hikarikit') AND o.type = N'P';
    SELECT @sql += N'DROP TABLE hikarikit.' + QUOTENAME(o.name) + N';' + NCHAR(10)
      FROM sys.objects o WHERE o.schema_id = SCHEMA_ID(N'hikarikit') AND o.type = N'U';
    SELECT @sql += N'DROP TYPE hikarikit.' + QUOTENAME(t.name) + N';' + NCHAR(10)
      FROM sys.types t WHERE t.schema_id = SCHEMA_ID(N'hikarikit') AND t.is_user_defined = 1;
    SET @sql += N'DROP SCHEMA hikarikit;';
    EXEC (@sql);
END;
GO
