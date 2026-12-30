-- tools/sql/gen_oracle.py で生成。手で編集しない。
set define off
set sqlblanklines on
whenever sqlerror exit failure rollback
create table res (
    id       number generated always as identity primary key,
    suite    varchar2(60) not null,
    n        number default 1 not null,
    ok       number(1) not null,
    descr    varchar2(4000),
    expected varchar2(4000),
    got      varchar2(4000),
    cmp_mode varchar2(200)   -- 比べ方（MODE は予約語）
);
create table holiday_expect (day date primary key, name varchar2(100) not null);

create or replace package t as
    procedure put(p_suite varchar2, p_ok boolean, p_desc varchar2, p_expected varchar2, p_got varchar2, p_mode varchar2 default null);
    procedure chk(p_suite varchar2, p_expected varchar2, p_got varchar2, p_desc varchar2, p_mode varchar2 default null);
    procedure err(p_suite varchar2, p_expected varchar2, p_code number, p_msg varchar2, p_desc varchar2, p_mode varchar2 default null, p_secrets sys.odcivarchar2list default null);
    function agg(p_sql varchar2, p_sep varchar2) return varchar2;
end t;
/
create or replace package body t as
    procedure put(p_suite varchar2, p_ok boolean, p_desc varchar2, p_expected varchar2, p_got varchar2, p_mode varchar2 default null) is
        v number := 0;
    begin
        if p_ok then
            v := 1;
        end if;
        insert into res (suite, ok, descr, expected, got, cmp_mode)
        values (p_suite, v, substrb(p_desc, 1, 4000), substr(p_expected, 1, 4000), substr(p_got, 1, 4000), p_mode);   -- 説明が長い行（全角の大量の数字など）でも止まらない
    end;

    -- 空文字は NULL なので、NULL どうしは一致とみなす
    procedure chk(p_suite varchar2, p_expected varchar2, p_got varchar2, p_desc varchar2, p_mode varchar2 default null) is
    begin
        put(p_suite, (p_got = p_expected) or (p_got is null and p_expected is null), p_desc, p_expected, p_got, p_mode);
    end;

    -- ORA-20001〜20003 は '!RANGE' '!INVALID' '!PARSE'（位置つきは '!INVALID@3'）にして比べる。
    -- p_mode が '番号まで' のときは、メッセージの頭の番号を '!INVALID@3[HK-TEXT-0001]' のように足して比べる（種類＋番号）。
    -- それ以外の p_mode（種類だけで比べる理由の名前）と null（エラーを期待しない件）は、番号を付けずに比べる。
    -- p_secrets（渡した金額・日付・文字列）のどれかがエラーの文にそのまま入っていれば、不合格にする。
    procedure err(p_suite varchar2, p_expected varchar2, p_code number, p_msg varchar2, p_desc varchar2, p_mode varchar2 default null, p_secrets sys.odcivarchar2list default null) is
        g  varchar2(4000);
        m  varchar2(4000);
        k  varchar2(4000);
        cd varchar2(20);
    begin
        if p_code between -20003 and -20001 then
            m := regexp_substr(p_msg, 'ORA-2000[1-3]: ([^' || chr(10) || ']*)', 1, 1, null, 1);
            -- ': '（コロンと空白）より前。場所つき（INVALID@yearly:2: …）の場所のコロンは取らない
            k := case when instr(m, ': ') > 0 then substr(m, 1, instr(m, ': ') - 1) else m end;
            g := '!' || k;
            if p_mode = '番号まで' then
                cd := regexp_substr(substr(m, length(k) + 3), '^\[(HK-[A-Z]+-[0-9]{4})\] ', 1, 1, null, 1);
                g := g || '[' || nvl(cd, '番号なし') || ']';
            end if;
            if p_secrets is not null then
                for i in 1 .. p_secrets.count loop
                    if instr(substr(m, length(k) + 3), p_secrets(i)) > 0 then
                        g := substr(g || ' 値が文に出ている: ' || m, 1, 1000);
                        exit;
                    end if;
                end loop;
            end if;
        elsif p_code between -1899 and -1800 then
            g := '!INVALID';        -- 存在しない日付・0000 年の日付の変換エラーは、日付型の入口が弾く（INVALID と同じ扱い）
        else
            g := '!ERROR[' || p_code || '] ' || substr(p_msg, 1, 300);
        end if;
        -- 乱数の入力で、手本は答えを返すが結果の日付が 1582-10-05〜14 になる件。Oracle の DATE にはその日が無い（説明書のとおり）ので、別の名前で数える
        if p_suite = 'fuzz' and p_expected = '!OK' and p_code = -20001 and instr(p_msg, '1582-10-05') > 0 then
            put(p_suite, true, p_desc, p_expected, g, '種類だけ（結果が 1582-10-05〜14 になる件。Oracle の DATE に無い）');
            return;
        end if;
        put(p_suite, g = p_expected, p_desc, p_expected, g, p_mode);
    end;

    -- 問い合わせの 1 列の結果を p_sep でつなぐ。長い（1000 文字超）ときは 'LONG:長さ:md5'（1000 文字ごとの md5 をつないだものの md5）。行が無ければ NULL
    function agg(p_sql varchar2, p_sep varchar2) return varchar2 is
        c     sys_refcursor;
        v     varchar2(4000);
        l     clob;
        first boolean := true;
        n     number;
        pos   number := 1;
        h     varchar2(32767);
        x     varchar2(100);
    begin
        dbms_lob.createtemporary(l, true);
        open c for p_sql;
        loop
            fetch c into v;
            exit when c%notfound;
            if not first then
                dbms_lob.writeappend(l, length(p_sep), p_sep);
            end if;
            first := false;
            if v is not null then
                dbms_lob.writeappend(l, length(v), v);
            end if;
        end loop;
        close c;
        n := nvl(dbms_lob.getlength(l), 0);
        if n = 0 then
            return null;
        end if;
        if n <= 1000 then
            return dbms_lob.substr(l, n, 1);
        end if;
        while pos <= n loop
            select lower(rawtohex(standard_hash(dbms_lob.substr(l, 1000, pos), 'MD5'))) into x from dual;
            h := h || x;
            pos := pos + 1000;
        end loop;
        select lower(rawtohex(standard_hash(h, 'MD5'))) into x from dual;
        return 'LONG:' || n || ':' || x;
    end;
end t;
/
