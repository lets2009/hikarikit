-- JP Hikari Kit SQL 版（Oracle）: 名寄せモジュールの型と表（中身は 92_nayose_data.sql が入れる。元は tests/vectors/nayose_table_*.tsv）
set define off
set sqlblanklines on

-- company_parts の戻り値（1 行）。種類（0=なし）・位置（0=なし 1=前 2=後）・本体
create or replace type nayose_parts_row as object (corp_type number, corp_position number, body varchar2(4000));
/
create or replace type nayose_parts_list as table of nayose_parts_row;
/

-- 幅・互換の分解 2,100 件。cls: wide・narrow=WIDTH、compose=半角カナ＋濁点の合成（cp=合成後の 1 文字、to_text=基本の字＋U+3099/309A）、
-- ほかは COMPAT（to_text は空のこともある。空文字は NULL）
create table nayose_compat (
    cp      number(7) primary key,
    cls     varchar2(10) not null,
    to_text varchar2(40 char)
);

-- 旧字体・異体字 378 件（旧 → 標準）
create table nayose_kanji (
    old_cp number(7) primary key,
    new_cp number(7) not null
);

-- カナのゆれ 49 件（step: first → small → voice の順に当てる）
create table nayose_kana (
    step    varchar2(5) not null check (step in ('first', 'small', 'voice')),
    from_cp number(7) not null,
    to_cp   number(7) not null,
    primary key (step, from_cp)
);

-- 法人格 43 種（short: 括弧つき略記の中身を | でつないだもの、zengin: 全銀の略語。無ければ NULL）
create table nayose_corp (
    id     number(3) primary key,
    formal varchar2(50 char) not null,
    short  varchar2(100 char),
    zengin varchar2(20 char)
);

-- 法人格の検出用の形（COMPAT・WIDTH・KANJI をかけたもの）。pos: A=前にも後ろにも付く F=前だけ（カ)） B=後ろだけ（(カ）
create table nayose_corp_variant (
    ord  number(4) primary key,
    norm varchar2(100 char) not null,
    id   number(3) not null,
    pos  char(1) not null check (pos in ('A', 'F', 'B'))
);
