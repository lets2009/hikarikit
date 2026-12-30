-- tools/sql/gen_postgres.py で生成。手で編集しない。
\set ON_ERROR_STOP on
set client_min_messages = warning;
set datestyle = 'ISO, YMD';
\o /dev/null
drop schema if exists uf_test cascade;
create schema uf_test;
create table uf_test.res (
    id       serial primary key,
    suite    text not null,
    n        bigint not null default 1,
    ok       boolean not null,
    expr     text,
    expected text,
    got      text,
    mode     text
);

-- 1 件の照合。expr を実行して文字列にし、期待値と比べる。UF001〜UF003 のエラーは '!RANGE' '!INVALID' '!PARSE'（位置つきは '!INVALID@3'）。
-- p_mode が '番号まで' のときは、メッセージの頭の番号を '!INVALID@3[HK-TEXT-0001]' のように足して比べる（種類＋番号）。
-- それ以外の p_mode（種類だけで比べる理由の名前）と null（エラーを期待しない件）は、番号を付けずに比べる。
-- p_secrets（渡した金額・日付・文字列）のどれかがエラーの文にそのまま入っていれば、不合格にする。
create function uf_test.chk(p_suite text, p_expected text, p_expr text, p_mode text default null, p_secrets text[] default null) returns void
language plpgsql as $$
declare
    got text;
    st  text;
    msg text;
    kind text;
    code text;
begin
    begin
        execute 'select ' || p_expr into got;
    exception when others then
        get stacked diagnostics msg = message_text;
        st := sqlstate;
        if st in ('UF001', 'UF002', 'UF003') then
            kind := split_part(msg, ': ', 1);
            got := '!' || kind;
            if p_mode = '番号まで' then
                code := substring(substr(msg, length(kind) + 3) from '^\[(HK-[A-Z]+-[0-9]{4})\] ');
                got := got || '[' || coalesce(code, '番号なし') || ']';
            end if;
            if exists (select 1 from unnest(p_secrets) s where position(s in substr(msg, length(kind) + 3)) > 0) then
                got := got || ' 値が文に出ている: ' || msg;
            end if;
        elsif st in ('22008', '22007') then
            got := '!INVALID';        -- 存在しない日付・0000 年の日付リテラルは、日付型の入口で INVALID と同じ扱い（番号は付かない。p_mode は種類だけ）
        else
            got := '!ERROR[' || st || '] ' || msg;
        end if;
    end;
    insert into uf_test.res (suite, ok, expr, expected, got, mode)
    values (p_suite, got is not distinct from p_expected, p_expr, p_expected, got, p_mode);
end
$$;

-- 祝日: 1955-01-01 から表の最後の年の末日まで、全日を表と照合する（1 日を 1 件と数える）
create function uf_test.chk_holidays(p_last_year int) returns void
language plpgsql as $$
declare
    d date;
    e text;
    g text;
    ok_n bigint := 0;
begin
    for d in select x::date from generate_series(date '1955-01-01', make_date(p_last_year, 12, 31), interval '1 day') x loop
        select name into e from uf_test.holiday_expect where day = d;
        g := hikarikit.dates_holidays_name_of(d);
        if g is not distinct from e and hikarikit.dates_holidays_is_holiday(d) = (e is not null) then
            ok_n := ok_n + 1;
        else
            insert into uf_test.res (suite, ok, expr, expected, got)
            values ('holidays', false, 'dates_holidays_name_of(' || d || ')', coalesce(e, '(祝日でない)'), coalesce(g, '(祝日でない)'));
        end if;
    end loop;
    insert into uf_test.res (suite, n, ok) values ('holidays', ok_n, true);
end
$$;
