-- JP Hikari Kit SQL 版（文字モジュール）: 埋め込みデータの表（中身は 91_data_text.sql が入れる）

-- CP932（Windows の Shift_JIS）で表せる文字のビット表。U+0000〜U+FFFF の 65536 ビット（8192 バイト）
-- バイト i のビット j（下位が 0）が コードポイント i*8+j
create table if not exists hikarikit.cp932_bitmap (
    id   int primary key check (id = 1),
    bits bytea not null
);

-- 口座名義の略語表（ゆうちょ銀行の公開表）。category: C=法人 O=営業所 B=事業
create table if not exists hikarikit.zengin_abbreviation (
    ord      int  primary key,
    category char(1) not null check (category in ('C', 'O', 'B')),
    name     text not null unique,
    kana     text not null
);
