-- tools/sql/gen_postgres.py で生成。手で編集しない。
\o
\pset tuples_only on
\pset format unaligned
\pset fieldsep ' | '
select '-- テストのまとまりごと';
select format('%-24s 成功 %s / 失敗 %s', suite,
              coalesce(sum(n) filter (where ok), 0), coalesce(sum(n) filter (where not ok), 0))
  from uf_test.res group by suite order by min(id);
select '-- 失敗（先頭 30 件）' where exists (select 1 from uf_test.res where not ok);
select 'NG [' || suite || '] ' || coalesce(expr, '') || E'\n    期待=[' || coalesce(expected, '') || ']  結果=[' || coalesce(got, '') || ']'
  from uf_test.res where not ok order by id limit 30;
select '-- エラーを期待した件の比べ方（番号まで比べた件と、種類だけで比べた件）';
select format('%-70s %s 件（成功 %s / 失敗 %s）', mode, sum(n), coalesce(sum(n) filter (where ok), 0), coalesce(sum(n) filter (where not ok), 0))
  from uf_test.res where mode is not null group by mode order by (mode <> '番号まで'), mode;
select format('成功 %s / 失敗 %s', coalesce(sum(n) filter (where ok), 0), coalesce(sum(n) filter (where not ok), 0))
  from uf_test.res;
do $$
declare
    ng bigint;
begin
    select coalesce(sum(n), 0) into ng from uf_test.res where not ok;
    if ng > 0 then
        raise exception 'テスト失敗: % 件', ng;
    end if;
end
$$;
drop schema uf_test cascade;
