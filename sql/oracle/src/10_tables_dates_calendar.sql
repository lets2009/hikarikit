-- JP Hikari Kit SQL 版（Oracle・日付の拡充 dates_calendar）: 祝日の表
-- 1955〜2099 年の祝日（振替休日・国民の休日は「休日」）。中身は 93_data_dates_calendar.sql（tools/sql/gen_dates_ext.py の生成物）。
create table calendar_holiday (
    hday  date primary key,
    hname varchar2(100 char) not null
);
