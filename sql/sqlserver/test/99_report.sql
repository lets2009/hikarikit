-- tools/sql/gen_sqlserver.py で生成。手で編集しない。
SET NOCOUNT ON;
GO
DECLARE @line nvarchar(max), @ok bigint, @ng bigint;
PRINT N'-- テストのまとまりごと';
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT suite, COALESCE(SUM(CASE WHEN ok = 1 THEN n ELSE 0 END), 0), COALESCE(SUM(CASE WHEN ok = 0 THEN n ELSE 0 END), 0)
      FROM uf_test.res GROUP BY suite ORDER BY MIN(id);
DECLARE @s nvarchar(60);
OPEN c;
FETCH NEXT FROM c INTO @s, @ok, @ng;
WHILE @@FETCH_STATUS = 0
BEGIN
    PRINT LEFT(@s + REPLICATE(N' ', 24), 24) + N' 成功 ' + CAST(@ok AS nvarchar(20)) + N' / 失敗 ' + CAST(@ng AS nvarchar(20));
    FETCH NEXT FROM c INTO @s, @ok, @ng;
END;
CLOSE c;
DEALLOCATE c;
SELECT @ok = COALESCE(SUM(CASE WHEN ok = 1 THEN n ELSE 0 END), 0), @ng = COALESCE(SUM(CASE WHEN ok = 0 THEN n ELSE 0 END), 0) FROM uf_test.res;
IF @ng > 0
BEGIN
    PRINT N'-- 失敗（先頭 30 件）';
    DECLARE c2 CURSOR LOCAL FAST_FORWARD FOR
        SELECT TOP (30) N'NG [' + suite + N'] ' + COALESCE(expr, N'') + NCHAR(10) + N'    期待=[' + COALESCE(expected, N'') + N']  結果=[' + COALESCE(got, N'') + N']'
          FROM uf_test.res WHERE ok = 0 ORDER BY id;
    OPEN c2;
    FETCH NEXT FROM c2 INTO @line;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        PRINT @line;
        FETCH NEXT FROM c2 INTO @line;
    END;
    CLOSE c2;
    DEALLOCATE c2;
END;
PRINT N'成功 ' + CAST(@ok AS nvarchar(20)) + N' / 失敗 ' + CAST(@ng AS nvarchar(20));
IF @ng > 0 RAISERROR(N'テスト失敗: %I64d 件', 16, 1, @ng);
GO
