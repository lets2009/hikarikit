-- JP Hikari Kit SQL 版（Oracle）: 型・エラーの決まり・文字の補助
-- このファイルは手で編集してよい（90_data.sql だけが tools/sql/gen_oracle.py の生成物）。
--
-- エラーの決まり（RAISE_APPLICATION_ERROR）:
--   ORA-20001 = RANGE（対応範囲の外）  ORA-20002 = INVALID（存在しない日付・不正な引数・使えない文字）  ORA-20003 = PARSE（読み取れない）
--   メッセージの頭は 'RANGE: ' 'INVALID: ' 'PARSE: '。文字の位置が分かるもの（全銀カナの変換）は 'INVALID@3: '（0 始まり・コードポイント単位）。
--   種類のあとに、理由ごとの番号が付く: 'INVALID: [HK-TAX-0001] 文面'（'INVALID@3: [HK-TEXT-0001] 文面'）。番号の一覧は docs/error-codes.md。
-- 内部用の部品はパッケージ UF_ERR・UF_CHAR・UF_DATES・UF_TEXT・UF_NUMBER・UF_MONEY にまとめてあります（直接は呼ばないでください）。

set define off
set sqlblanklines on

-- 日付の配列（営業日の「会社独自の休み」に使う）
create or replace type date_list as table of date;
/

-- インボイスの明細 1 行（税率 %・金額）と、その配列
create or replace type money_line as object (rate number, amount number);
/
create or replace type money_line_list as table of money_line;
/

-- インボイスの計算結果 1 行と、その配列（パイプライン表関数の戻り値）
create or replace type money_invoice_row as object (rate number, net number, tax number, gross number);
/
create or replace type money_invoice_list as table of money_invoice_row;
/

create or replace package uf_err as
    -- 先頭の引数は理由ごとの番号（'HK-TAX-0001'）。メッセージは 'INVALID: [HK-TAX-0001] 文面'
    procedure err_range(p_code varchar2, p_msg varchar2);
    procedure err_invalid(p_code varchar2, p_msg varchar2);
    procedure err_invalid_at(p_code varchar2, p_pos number, p_msg varchar2);
    procedure err_parse(p_code varchar2, p_msg varchar2);
end uf_err;
/
create or replace package body uf_err as
    procedure err_range(p_code varchar2, p_msg varchar2) is
    begin
        raise_application_error(-20001, 'RANGE: [' || p_code || '] ' || p_msg);
    end;
    procedure err_invalid(p_code varchar2, p_msg varchar2) is
    begin
        raise_application_error(-20002, 'INVALID: [' || p_code || '] ' || p_msg);
    end;
    procedure err_invalid_at(p_code varchar2, p_pos number, p_msg varchar2) is
    begin
        raise_application_error(-20002, 'INVALID@' || p_pos || ': [' || p_code || '] ' || p_msg);
    end;
    procedure err_parse(p_code varchar2, p_msg varchar2) is
    begin
        raise_application_error(-20003, 'PARSE: [' || p_code || '] ' || p_msg);
    end;
end uf_err;
/

-- 文字: データベースの文字コードは AL32UTF8。ASCII()・CHR() は UTF-8 のバイト列を数にしたものなので、
-- コードポイントとの変換をここでする。
create or replace package uf_char as
    function cp(p_ch varchar2) return pls_integer;
    function chr_(p_cp pls_integer) return varchar2;
end uf_char;
/
create or replace package body uf_char as
    function cp(p_ch varchar2) return pls_integer is
        a number;
    begin
        a := ascii(p_ch);
        if a < 128 then
            return a;
        elsif a < 65536 then
            return (trunc(a / 256) - 192) * 64 + (mod(a, 256) - 128);
        elsif a < 16777216 then
            return (trunc(a / 65536) - 224) * 4096 + (mod(trunc(a / 256), 256) - 128) * 64 + (mod(a, 256) - 128);
        else
            return (trunc(a / 16777216) - 240) * 262144 + (mod(trunc(a / 65536), 256) - 128) * 4096
                 + (mod(trunc(a / 256), 256) - 128) * 64 + (mod(a, 256) - 128);
        end if;
    end;
    function chr_(p_cp pls_integer) return varchar2 is
        n number;
    begin
        if p_cp < 128 then
            return chr(p_cp);
        elsif p_cp < 2048 then
            n := (192 + trunc(p_cp / 64)) * 256 + 128 + mod(p_cp, 64);
        elsif p_cp < 65536 then
            n := (224 + trunc(p_cp / 4096)) * 65536 + (128 + mod(trunc(p_cp / 64), 64)) * 256 + 128 + mod(p_cp, 64);
        else
            n := (240 + trunc(p_cp / 262144)) * 16777216 + (128 + mod(trunc(p_cp / 4096), 64)) * 65536
               + (128 + mod(trunc(p_cp / 64), 64)) * 256 + 128 + mod(p_cp, 64);
        end if;
        return chr(n);
    end;
end uf_char;
/
