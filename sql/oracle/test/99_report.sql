-- tools/sql/gen_oracle.py で生成。手で編集しない。
set heading off feedback off pagesize 0 linesize 500 trimspool on verify off
select '-- テストのまとまりごと' from dual;
select rpad(suite, 24) || ' 成功 ' || nvl(sum(case when ok = 1 then n end), 0) || ' / 失敗 ' || nvl(sum(case when ok = 0 then n end), 0)
  from res group by suite order by min(id);
select '-- 失敗（先頭 30 件）' from dual where exists (select 1 from res where ok = 0);
select 'NG [' || suite || '] ' || descr || chr(10) || '    期待=[' || expected || ']  結果=[' || got || ']'
  from (select * from res where ok = 0 order by id) where rownum <= 30;
select '成功 ' || nvl(sum(case when ok = 1 then n end), 0) || ' / 失敗 ' || nvl(sum(case when ok = 0 then n end), 0) from res;
declare
    ng number;
begin
    select nvl(sum(n), 0) into ng from res where ok = 0;
    if ng > 0 then
        raise_application_error(-20999, 'テスト失敗: ' || ng || ' 件');
    end if;
end;
/
