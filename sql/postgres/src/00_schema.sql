-- JP Hikari Kit SQL 版（PostgreSQL 13 以上）: スキーマと型
-- このファイルは手で編集してよい（90_data_number.sql・91_data_text.sql・92_nayose_data.sql は tools/sql/ の生成物）。
--
-- エラーの決まり（RAISE EXCEPTION）:
--   SQLSTATE  UF001 = RANGE（対応範囲の外）
--             UF002 = INVALID（存在しない日付・不正な引数・使えない文字）
--             UF003 = PARSE（文字列を読み取れない）
--   メッセージの頭は 'RANGE: ' 'INVALID: ' 'PARSE: '。文字の位置が分かるもの（text モジュールの全銀変換）は
--   'INVALID@3: ' のように @位置（0 始まり・コードポイント単位）が付く。
--   種類のあとに、理由ごとの番号が付く: 'INVALID: [HK-TAX-0001] 文面'（'INVALID@3: [HK-TEXT-0001] 文面'）。番号の一覧は docs/error-codes.md。

create schema if not exists hikarikit;
comment on schema hikarikit is 'JP Hikari Kit: 日本の業務計算の部品（日付・文字・番号・金額ほか）';

do $$
begin
    create type hikarikit.money_line as (rate int, amount bigint);
exception when duplicate_object then
    null;
end
$$;
comment on type hikarikit.money_line is 'インボイス計算の明細 1 行（税率 %・金額）';
