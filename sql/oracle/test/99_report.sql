-- tools/sql/gen_oracle.py で生成。手で編集しない。
set heading off feedback off pagesize 0 linesize 500 trimspool on verify off
select '-- テストのまとまりごと' from dual;
select rpad(suite, 24) || ' 成功 ' || nvl(sum(case when ok = 1 then n end), 0) || ' / 失敗 ' || nvl(sum(case when ok = 0 then n end), 0)
  from res group by suite order by min(id);
select '-- 失敗（先頭 30 件）' from dual where exists (select 1 from res where ok = 0);
select 'NG [' || suite || '] ' || descr || chr(10) || '    期待=[' || expected || ']  結果=[' || got || ']'
  from (select * from res where ok = 0 order by id) where rownum <= 30;
select '-- エラーを期待した件の比べ方（番号まで比べた件と、種類だけで比べた件）' from dual where exists (select 1 from res where cmp_mode is not null);
select rpad(cmp_mode, 90) || sum(n) || ' 件（成功 ' || nvl(sum(case when ok = 1 then n end), 0) || ' / 失敗 ' || nvl(sum(case when ok = 0 then n end), 0) || '）'
  from res where cmp_mode is not null group by cmp_mode order by case when cmp_mode = '番号まで' then 0 else 1 end, cmp_mode;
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
