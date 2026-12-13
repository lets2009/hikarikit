-- JP Hikari Kit SQL 版（番号モジュール）: 埋め込みデータの表（中身は 90_data_number.sql が入れる）

-- 市外局番の長さの規則（先頭の 0 を含む桁数。長い先頭ほど優先）
create table if not exists hikarikit.phone_area_rule (
    prefix      text primary key,
    area_length int  not null
);
