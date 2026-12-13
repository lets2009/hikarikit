-- JP Hikari Kit SQL 版（Oracle）: 番号モジュールの埋め込みデータの表（中身は 90_data_number.sql が入れる）

-- 市外局番の長さの規則（先頭の 0 を含む桁数。長い先頭ほど優先）
create table phone_area_rule (
    prefix      varchar2(10) primary key,
    area_length number(2) not null
);
