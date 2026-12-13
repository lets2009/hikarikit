-- JP Hikari Kit SQL 版（Oracle）: 仕上げ（コンパイルの確認と権限）

-- コンパイルエラーがあれば止める
declare
    n number;
begin
    select count(*) into n from user_errors where attribute = 'ERROR';
    if n > 0 then
        raise_application_error(-20999, 'コンパイルエラーが ' || n || ' 件あります（select * from user_errors で確認）');
    end if;
end;
/

-- 関数・型・表を、ほかのユーザーも使えるようにする（使わせたくなければここを消して、必要な人にだけ grant する）
declare
begin
    for r in (select object_name from user_objects
               where object_type in ('FUNCTION', 'TYPE') and object_name not like 'SYS\_%' escape '\') loop
        execute immediate 'grant execute on "' || r.object_name || '" to public';
    end loop;
    for r in (select table_name from user_tables where table_name in ('PHONE_AREA_RULE', 'CP932_BITMAP', 'ZENGIN_ABBREVIATION',
                                    'NAYOSE_COMPAT', 'NAYOSE_KANJI', 'NAYOSE_KANA', 'NAYOSE_CORP', 'NAYOSE_CORP_VARIANT',
                                    'CALENDAR_HOLIDAY', 'KOYOMI_MONTH', 'KOYOMI_TERM', 'KOYOMI_ZASSETSU', 'KOYOMI_ZASSETSU_NAME')) loop
        execute immediate 'grant select on "' || r.table_name || '" to public';
    end loop;
end;
/
