-- JP Hikari Kit SQL 版（Oracle）: 文字モジュールの埋め込みデータの表（中身は 91_data_text.sql が入れる）

-- CP932（Windows の Shift_JIS）で表せる文字のビット表。U+0000〜U+FFFF の 65536 ビット（8192 バイト）を 1000 バイトずつ分けたもの。
-- ページ p のバイト i（0 始まり）のビット j（下位が 0）が コードポイント (p*1000+i)*8+j
create table cp932_bitmap (
    page number(2) primary key,
    bits raw(1000) not null
);

-- 口座名義の略語表（ゆうちょ銀行の公開表）。category: C=法人 O=営業所 B=事業
create table zengin_abbreviation (
    ord      number(3) primary key,
    category char(1) not null check (category in ('C', 'O', 'B')),
    name     varchar2(100 char) not null unique,
    kana     varchar2(100 char) not null
);
