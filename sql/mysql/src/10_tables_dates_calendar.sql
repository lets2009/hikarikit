-- JP Hikari Kit SQL 版（MySQL）: 日付の拡充（dates_calendar）の祝日の表
-- 1955〜2099 年の祝日（振替休日・国民の休日は「休日」）。中身は 93_data_dates_calendar.sql（tools/sql/gen_dates_ext.py の生成物）。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;

DROP TABLE IF EXISTS calendar_holiday;
CREATE TABLE calendar_holiday (
  hday  DATE NOT NULL PRIMARY KEY,
  hname VARCHAR(40) NOT NULL
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_0900_bin;
