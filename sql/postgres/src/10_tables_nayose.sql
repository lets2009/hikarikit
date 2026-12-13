-- JP Hikari Kit SQL 版（名寄せモジュール）: 埋め込みデータの表（中身は 92_nayose_data.sql が入れる。元は tests/vectors/nayose_table_*.tsv）

-- 幅・互換の分解 2,100 件。class: wide・narrow=WIDTH、compose=半角カナ＋濁点の合成（cp=合成後の 1 文字、to_text=基本の字＋U+3099/309A）、
-- ほかは COMPAT（to_text は空のこともある）
create table if not exists hikarikit.nayose_compat (
    cp      int  primary key,
    class   text not null,
    to_text text not null
);
create unique index if not exists nayose_compat_compose on hikarikit.nayose_compat (to_text) where class = 'compose';

-- 旧字体・異体字 378 件（旧 → 標準）
create table if not exists hikarikit.nayose_kanji (
    old_cp int primary key,
    new_cp int not null
);

-- カナのゆれ 49 件（step: first → small → voice の順に当てる）
create table if not exists hikarikit.nayose_kana (
    step    text not null check (step in ('first', 'small', 'voice')),
    from_cp int  not null,
    to_cp   int  not null,
    primary key (step, from_cp)
);

-- 法人格 43 種（short: 括弧つき略記の中身の並び、zengin: 全銀の略語。無ければ空）
create table if not exists hikarikit.nayose_corp (
    id     int  primary key,
    formal text not null,
    short  text[] not null,
    zengin text not null
);

-- 法人格の検出用の形（COMPAT・WIDTH・KANJI をかけたもの）。pos: A=前にも後ろにも付く F=前だけ（カ)） B=後ろだけ（(カ）
create table if not exists hikarikit.nayose_corp_variant (
    ord  int  primary key,
    norm text not null,
    id   int  not null,
    pos  char(1) not null check (pos in ('A', 'F', 'B'))
);
