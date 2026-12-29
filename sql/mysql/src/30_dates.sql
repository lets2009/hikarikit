-- JP Hikari Kit SQL 版（MySQL）: 日付モジュール（和暦・祝日・営業日・年齢）
-- 手本は Java 版 com.mileagetechno.hikarikit.date。エラーは SIGNAL SQLSTATE '45000' で、
-- メッセージの頭が RANGE / INVALID / PARSE。日付は DATE 型（時刻・タイムゾーンは見ない）。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部の補助 ----

DROP FUNCTION IF EXISTS _dates_days_in_month$$
CREATE FUNCTION _dates_days_in_month(y INT, m INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF m = 2 THEN
    RETURN IF((y % 4 = 0 AND y % 100 <> 0) OR y % 400 = 0, 29, 28);
  END IF;
  IF m IN (4, 6, 9, 11) THEN RETURN 30; END IF;
  RETURN 31;
END$$

DROP FUNCTION IF EXISTS _dates_make$$
CREATE FUNCTION _dates_make(y INT, m INT, d INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CAST(CONCAT(LPAD(y, 4, '0'), '-', LPAD(m, 2, '0'), '-', LPAD(d, 2, '0')) AS DATE);
END$$

-- 日数を足す。DATE の範囲（〜9999-12-31）を超えたら RANGE
DROP FUNCTION IF EXISTS _dates_plus_days$$
CREATE FUNCTION _dates_plus_days(p_date DATE, n INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t BIGINT;
  -- DATE_ADD は 9999 年を越えるとエラーに、0001-01-01 の前は 0000 年の日付になる。作る前に通日（TO_DAYS: 0001-01-01=366、9999-12-31=3652424）で範囲を判定する
  SET t = CAST(TO_DAYS(p_date) AS SIGNED) + n;
  IF t < 366 OR t > 3652424 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外になりました';
  END IF;
  RETURN FROM_DAYS(t);
END$$

-- 0 以上の DECIMAL の割り算（切り捨て）。DIV は結果を BIGINT にするので、答えが 64 ビットを超える計算では使えない
DROP FUNCTION IF EXISTS _dec_div$$
CREATE FUNCTION _dec_div(p_n DECIMAL(40, 0), p_d DECIMAL(40, 0)) RETURNS DECIMAL(40, 0)
  DETERMINISTIC NO SQL
BEGIN
  RETURN (p_n - MOD(p_n, p_d)) / p_d;
END$$

-- 元号の番号（1=明治 2=大正 3=昭和 4=平成 5=令和）。1873-01-01 より前は RANGE
DROP FUNCTION IF EXISTS _dates_era_index$$
CREATE FUNCTION _dates_era_index(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date < '1873-01-01' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません';
  END IF;
  IF p_date >= '2019-05-01' THEN RETURN 5; END IF;
  IF p_date >= '1989-01-08' THEN RETURN 4; END IF;
  IF p_date >= '1926-12-25' THEN RETURN 3; END IF;
  IF p_date >= '1912-07-30' THEN RETURN 2; END IF;
  RETURN 1;
END$$

-- 元号・和暦年・月・日 → 日付（元号の期間に無い日付は INVALID）
DROP FUNCTION IF EXISTS _dates_wareki_to_date$$
CREATE FUNCTION _dates_wareki_to_date(p_era INT, ey INT, m INT, d INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE sy INT;
  DECLARE y INT;
  DECLARE r DATE;
  SET sy = ELT(p_era, 1868, 1912, 1926, 1989, 2019);
  IF ey < 1 OR ey > 9999 - sy + 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0005] 和暦の年が不正です';
  END IF;
  SET y = sy + ey - 1;
  IF m < 1 OR m > 12 OR d < 1 OR d > _dates_days_in_month(y, m) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です';
  END IF;
  SET r = _dates_make(y, m, d);
  IF r < '1873-01-01' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 1873-01-01 より前は扱えません';
  END IF;
  IF _dates_era_index(r) <> p_era THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] 元号の期間外です';
  END IF;
  RETURN r;
END$$

-- s の位置 pos（1 始まり）から続く半角数字の数
DROP FUNCTION IF EXISTS _dates_digit_run$$
CREATE FUNCTION _dates_digit_run(s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, pos INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT DEFAULT 0;
  WHILE pos + n <= CHAR_LENGTH(s) AND SUBSTRING(s, pos + n, 1) BETWEEN '0' AND '9' DO
    SET n = n + 1;
  END WHILE;
  RETURN n;
END$$

-- ---- 和暦 ----

-- 和暦の文字列にする。style: 0=令和元年5月1日 1=令和1年5月1日 2=R1.5.1 3=R01.05.01
DROP FUNCTION IF EXISTS dates_wareki_format$$
CREATE FUNCTION dates_wareki_format(p_date DATE, p_style INT) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE e INT;
  DECLARE ey INT;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_style IS NULL OR p_style < 0 OR p_style > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 書式の番号が不正です';
  END IF;
  SET e = _dates_era_index(p_date);
  SET ey = YEAR(p_date) - ELT(e, 1868, 1912, 1926, 1989, 2019) + 1;
  IF p_style = 0 THEN
    RETURN CONCAT(ELT(e, '明治', '大正', '昭和', '平成', '令和'), IF(ey = 1, '元', ey), '年', MONTH(p_date), '月', DAY(p_date), '日');
  ELSEIF p_style = 1 THEN
    RETURN CONCAT(ELT(e, '明治', '大正', '昭和', '平成', '令和'), ey, '年', MONTH(p_date), '月', DAY(p_date), '日');
  ELSEIF p_style = 2 THEN
    RETURN CONCAT(ELT(e, 'M', 'T', 'S', 'H', 'R'), ey, '.', MONTH(p_date), '.', DAY(p_date));
  END IF;
  RETURN CONCAT(ELT(e, 'M', 'T', 'S', 'H', 'R'), IF(ey < 10, CONCAT('0', ey), ey), '.', LPAD(MONTH(p_date), 2, '0'), '.', LPAD(DAY(p_date), 2, '0'));
END$$

-- 和暦の文字列を日付にする。令和元年5月1日 / R1.5.1 / r01/05/01 / Ｒ１．５．１ など（空白は無視）。
-- 読めない形は PARSE、元号の期間外・存在しない日付は INVALID、範囲外は RANGE
DROP FUNCTION IF EXISTS dates_wareki_parse$$
CREATE FUNCTION dates_wareki_parse(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE cp INT;
  DECLARE i INT DEFAULT 1;
  DECLARE n INT;
  DECLARE era INT DEFAULT 0;
  DECLARE pos INT DEFAULT 1;
  DECLARE ey INT;
  DECLARE mo INT;
  DECLARE dd INT;
  DECLARE sep1 INT DEFAULT 0;
  DECLARE sep2 INT DEFAULT 0;
  DECLARE run INT;
  DECLARE head2 VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE head1 VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;

  IF p_text IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  -- 全角の英数記号を半角に、空白を除く
  SET n = CHAR_LENGTH(p_text);
  WHILE i <= n DO
    SET ch = SUBSTRING(p_text, i, 1);
    SET cp = _ord(ch);
    IF cp NOT IN (32, 9, 13, 10, 12288) THEN
      IF cp BETWEEN 65281 AND 65374 THEN SET ch = _chr(cp - 65248); END IF;
      SET s = CONCAT(s, ch);
    END IF;
    SET i = i + 1;
  END WHILE;

  -- 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
  IF CHAR_LENGTH(s) = 7 AND s REGEXP '^[1-5][0-9]+$' THEN
    SET s = CONCAT(SUBSTRING('MTSHR', CAST(LEFT(s, 1) AS UNSIGNED), 1), SUBSTRING(s, 2, 2), '.', SUBSTRING(s, 4, 2), '.', SUBSTRING(s, 6, 2));
  END IF;

  -- 元号（漢字 2 文字 → 漢字 1 文字 → 英字）
  SET head2 = LEFT(s, 2);
  SET head1 = LEFT(s, 1);
  IF head2 = '明治' THEN SET era = 1, pos = 3;
  ELSEIF head2 = '大正' THEN SET era = 2, pos = 3;
  ELSEIF head2 = '昭和' THEN SET era = 3, pos = 3;
  ELSEIF head2 = '平成' THEN SET era = 4, pos = 3;
  ELSEIF head2 = '令和' THEN SET era = 5, pos = 3;
  ELSEIF head1 = '明' THEN SET era = 1, pos = 2;
  ELSEIF head1 = '大' THEN SET era = 2, pos = 2;
  ELSEIF head1 = '昭' THEN SET era = 3, pos = 2;
  ELSEIF head1 = '平' THEN SET era = 4, pos = 2;
  ELSEIF head1 = '令' THEN SET era = 5, pos = 2;
  ELSEIF head1 <> '' AND _ord(head1) < 128 THEN
    SET head1 = UPPER(head1);
    IF head1 = 'M' THEN SET era = 1, pos = 2;
    ELSEIF head1 = 'T' THEN SET era = 2, pos = 2;
    ELSEIF head1 = 'S' THEN SET era = 3, pos = 2;
    ELSEIF head1 = 'H' THEN SET era = 4, pos = 2;
    ELSEIF head1 = 'R' THEN SET era = 5, pos = 2;
    END IF;
  END IF;
  IF era = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;

  -- 年（元 または 数字 1〜4 桁）
  IF SUBSTRING(s, pos, 1) = '元' THEN
    SET ey = 1, pos = pos + 1;
  ELSE
    SET run = _dates_digit_run(s, pos);
    IF run = 0 OR run > 4 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
    END IF;
    SET ey = CAST(SUBSTRING(s, pos, run) AS UNSIGNED), pos = pos + run;
  END IF;
  -- 年の区切り（1=年 2=. / -）
  SET ch = SUBSTRING(s, pos, 1);
  IF ch = '年' THEN SET sep1 = 1, pos = pos + 1;
  ELSEIF ch IN ('.', '/', '-') THEN SET sep1 = 2, pos = pos + 1;
  END IF;
  IF sep1 = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  -- 月
  SET run = _dates_digit_run(s, pos);
  IF run = 0 OR run > 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  SET mo = CAST(SUBSTRING(s, pos, run) AS UNSIGNED), pos = pos + run;
  SET ch = SUBSTRING(s, pos, 1);
  IF ch = '月' THEN SET sep2 = 1, pos = pos + 1;
  ELSEIF ch IN ('.', '/', '-') THEN SET sep2 = 2, pos = pos + 1;
  END IF;
  IF sep2 = 0 OR sep1 <> sep2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  -- 日
  SET run = _dates_digit_run(s, pos);
  IF run = 0 OR run > 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  SET dd = CAST(SUBSTRING(s, pos, run) AS UNSIGNED), pos = pos + run;
  IF sep1 = 1 AND SUBSTRING(s, pos, 1) = '日' THEN SET pos = pos + 1; END IF;
  IF pos <> CHAR_LENGTH(s) + 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DATE-0006] 和暦として読めません';
  END IF;
  RETURN _dates_wareki_to_date(era, ey, mo, dd);
END$$

-- ---- 祝日 ----

-- その月の第 n 月曜日の日
DROP FUNCTION IF EXISTS _dates_nth_monday$$
CREATE FUNCTION _dates_nth_monday(y INT, m INT, n INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN 1 + (7 - WEEKDAY(_dates_make(y, m, 1))) % 7 + 7 * (n - 1);
END$$

DROP FUNCTION IF EXISTS _dates_vernal_equinox$$
CREATE FUNCTION _dates_vernal_equinox(y INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v BIGINT;
  IF y <= 1979 THEN
    SET v = 208357 * 100 + 242194 * (y - 1980) - ((y - 1983) DIV 4) * 1000000;
  ELSE
    SET v = 208431 * 100 + 242194 * (y - 1980) - ((y - 1980) DIV 4) * 1000000;
  END IF;
  RETURN v DIV 1000000;
END$$

DROP FUNCTION IF EXISTS _dates_autumnal_equinox$$
CREATE FUNCTION _dates_autumnal_equinox(y INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v BIGINT;
  IF y <= 1979 THEN
    SET v = 232588 * 100 + 242194 * (y - 1980) - ((y - 1983) DIV 4) * 1000000;
  ELSE
    SET v = 232488 * 100 + 242194 * (y - 1980) - ((y - 1980) DIV 4) * 1000000;
  END IF;
  RETURN v DIV 1000000;
END$$

-- 国民の祝日（振替休日・国民の休日を除く）。範囲外の年・祝日でない日は NULL
DROP FUNCTION IF EXISTS _dates_national_holiday$$
CREATE FUNCTION _dates_national_holiday(p_date DATE) RETURNS VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE y INT DEFAULT YEAR(p_date);
  DECLARE mo INT DEFAULT MONTH(p_date);
  DECLARE d INT DEFAULT DAY(p_date);
  IF y < 1955 OR y > 2099 THEN RETURN NULL; END IF;
  CASE mo
    WHEN 1 THEN
      IF d = 1 THEN RETURN '元日'; END IF;
      IF IF(y <= 1999, d = 15, d = _dates_nth_monday(y, 1, 2)) THEN RETURN '成人の日'; END IF;
    WHEN 2 THEN
      IF d = 11 AND y >= 1967 THEN RETURN '建国記念の日'; END IF;
      IF d = 23 AND y >= 2020 THEN RETURN '天皇誕生日'; END IF;
      IF y = 1989 AND d = 24 THEN RETURN '大喪の礼'; END IF;
    WHEN 3 THEN
      IF d = _dates_vernal_equinox(y) THEN RETURN '春分の日'; END IF;
    WHEN 4 THEN
      IF d = 29 THEN
        RETURN IF(y <= 1988, '天皇誕生日', IF(y <= 2006, 'みどりの日', '昭和の日'));
      END IF;
      IF y = 1959 AND d = 10 THEN RETURN '結婚の儀'; END IF;
    WHEN 5 THEN
      IF d = 3 THEN RETURN '憲法記念日'; END IF;
      IF d = 4 AND y >= 2007 THEN RETURN 'みどりの日'; END IF;
      IF d = 5 THEN RETURN 'こどもの日'; END IF;
      IF y = 2019 AND d = 1 THEN RETURN '休日（祝日扱い）'; END IF;
    WHEN 6 THEN
      IF y = 1993 AND d = 9 THEN RETURN '結婚の儀'; END IF;
    WHEN 7 THEN
      IF y = 2020 THEN
        RETURN IF(d = 23, '海の日', IF(d = 24, 'スポーツの日', NULL));
      END IF;
      IF y = 2021 THEN
        RETURN IF(d = 22, '海の日', IF(d = 23, 'スポーツの日', NULL));
      END IF;
      IF y BETWEEN 1996 AND 2002 AND d = 20 THEN RETURN '海の日'; END IF;
      IF y >= 2003 AND d = _dates_nth_monday(y, 7, 3) THEN RETURN '海の日'; END IF;
    WHEN 8 THEN
      IF y = 2020 THEN RETURN IF(d = 10, '山の日', NULL); END IF;
      IF y = 2021 THEN RETURN IF(d = 8, '山の日', NULL); END IF;
      IF y >= 2016 AND d = 11 THEN RETURN '山の日'; END IF;
    WHEN 9 THEN
      IF d = _dates_autumnal_equinox(y) THEN RETURN '秋分の日'; END IF;
      IF y BETWEEN 1966 AND 2002 AND d = 15 THEN RETURN '敬老の日'; END IF;
      IF y >= 2003 AND d = _dates_nth_monday(y, 9, 3) THEN RETURN '敬老の日'; END IF;
    WHEN 10 THEN
      IF y = 2020 OR y = 2021 THEN RETURN NULL; END IF;
      IF y BETWEEN 1966 AND 1999 AND d = 10 THEN RETURN '体育の日'; END IF;
      IF y >= 2000 AND d = _dates_nth_monday(y, 10, 2) THEN
        IF y <= 2018 THEN RETURN '体育の日'; END IF;
        RETURN IF(y = 2019, '体育の日（スポーツの日）', 'スポーツの日');
      END IF;
      IF y = 2019 AND d = 22 THEN RETURN '休日（祝日扱い）'; END IF;
    WHEN 11 THEN
      IF d = 3 THEN RETURN '文化の日'; END IF;
      IF d = 23 THEN RETURN '勤労感謝の日'; END IF;
      IF y = 1990 AND d = 12 THEN RETURN '即位礼正殿の儀'; END IF;
    WHEN 12 THEN
      IF d = 23 AND y BETWEEN 1989 AND 2018 THEN RETURN '天皇誕生日'; END IF;
    ELSE
      BEGIN END;
  END CASE;
  RETURN NULL;
END$$

-- 祝日・休日の名前。祝日でなければ NULL。1955〜2099 年の範囲外は RANGE
DROP FUNCTION IF EXISTS dates_holidays_name_of$$
CREATE FUNCTION dates_holidays_name_of(p_date DATE) RETURNS VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE nm VARCHAR(32) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE k DATE;
  DECLARE prev DATE;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF YEAR(p_date) < 1955 OR YEAR(p_date) > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけ扱えます';
  END IF;
  SET nm = _dates_national_holiday(p_date);
  IF nm IS NOT NULL THEN RETURN nm; END IF;
  SET prev = DATE_SUB(p_date, INTERVAL 1 DAY);
  -- 振替休日（2007 年〜: 祝日が日曜なら、その後の最初の祝日でない日）
  IF p_date >= '2007-01-02' THEN
    SET k = prev;
    WHILE _dates_national_holiday(k) IS NOT NULL DO
      IF WEEKDAY(k) = 6 AND k >= '2007-01-01' THEN RETURN '休日'; END IF;
      SET k = DATE_SUB(k, INTERVAL 1 DAY);
    END WHILE;
  END IF;
  -- 振替休日（1973-04-12〜2006 年: 日曜の祝日の翌日）
  IF prev >= '1973-04-12' AND prev < '2007-01-01' AND WEEKDAY(prev) = 6
     AND _dates_national_holiday(prev) IS NOT NULL THEN
    RETURN '休日';
  END IF;
  -- 国民の休日（祝日にはさまれた日）
  IF p_date >= '1985-12-27' AND _dates_national_holiday(prev) IS NOT NULL
     AND _dates_national_holiday(DATE_ADD(p_date, INTERVAL 1 DAY)) IS NOT NULL THEN
    IF p_date >= '2007-01-01' OR WEEKDAY(p_date) <> 6 THEN RETURN '休日'; END IF;
  END IF;
  RETURN NULL;
END$$

-- 祝日・休日なら 1、そうでなければ 0。範囲外は RANGE
DROP FUNCTION IF EXISTS dates_holidays_is_holiday$$
CREATE FUNCTION dates_holidays_is_holiday(p_date DATE) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  RETURN dates_holidays_name_of(p_date) IS NOT NULL;
END$$

-- ---- 営業日 ----
-- flags: 1=土 2=日 4=祝日・休日 8=年末年始(12/29-1/3) 16=銀行(12/31-1/3)。標準（土日祝休み）は 7
-- closed_days: 会社独自の休み。YYYY-MM-DD を | か , か ; でつなぐ（無ければ NULL か ''）

DROP FUNCTION IF EXISTS _dates_in_list$$
CREATE FUNCTION _dates_in_list(p_date DATE, p_list TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_list IS NULL OR p_list = '' THEN RETURN 0; END IF;
  RETURN INSTR(CONCAT('|', REPLACE(REPLACE(REPLACE(p_list, ',', '|'), ';', '|'), ' ', ''), '|'),
               CONCAT('|', DATE_FORMAT(p_date, '%Y-%m-%d'), '|')) > 0;
END$$

-- 会社独自の休みの一覧の検査。存在しない日付（2026-02-30 など）があれば INVALID（黙って無視しない）
DROP FUNCTION IF EXISTS _dates_check_list$$
CREATE FUNCTION _dates_check_list(p_list TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC NO SQL
BEGIN
  DECLARE rest TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT REPLACE(REPLACE(REPLACE(IFNULL(p_list, ''), ',', '|'), ';', '|'), ' ', '');
  DECLARE x TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE ok INT;
  WHILE rest <> '' DO
    SET x = SUBSTRING_INDEX(rest, '|', 1);
    SET rest = SUBSTRING(rest, CHAR_LENGTH(x) + 2);
    IF x <> '' THEN
      SET ok = 0;
      IF REGEXP_LIKE(x, '^[0-9]{4}-[0-9]{2}-[0-9]{2}$') THEN
        IF LEFT(x, 4) <> '0000' AND SUBSTRING(x, 6, 2) BETWEEN '01' AND '12' THEN
          SET ok = CAST(RIGHT(x, 2) AS UNSIGNED) BETWEEN 1 AND _dates_days_in_month(CAST(LEFT(x, 4) AS UNSIGNED), CAST(SUBSTRING(x, 6, 2) AS UNSIGNED));
        END IF;
      END IF;
      IF NOT ok THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 会社の休みの一覧に存在しない日付があります';
      END IF;
    END IF;
  END WHILE;
  RETURN 1;
END$$

-- 営業日なら 1（内部用。一覧の検査は公開の関数が先にする）
DROP FUNCTION IF EXISTS _dates_is_bd$$
CREATE FUNCTION _dates_is_bd(p_date DATE, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE w INT DEFAULT WEEKDAY(p_date);
  DECLARE m INT DEFAULT MONTH(p_date);
  DECLARE d INT DEFAULT DAY(p_date);
  DECLARE f INT DEFAULT IFNULL(p_flags, 0);
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF (f & 1) <> 0 AND w = 5 THEN RETURN 0; END IF;
  IF (f & 2) <> 0 AND w = 6 THEN RETURN 0; END IF;
  IF (f & 8) <> 0 AND ((m = 12 AND d >= 29) OR (m = 1 AND d <= 3)) THEN RETURN 0; END IF;
  IF (f & 16) <> 0 AND ((m = 12 AND d = 31) OR (m = 1 AND d <= 3)) THEN RETURN 0; END IF;
  IF (f & 4) <> 0 AND dates_holidays_is_holiday(p_date) THEN RETURN 0; END IF;
  IF _dates_in_list(p_date, p_closed_days) THEN RETURN 0; END IF;
  RETURN 1;
END$$

-- 営業日なら 1。祝日を見る設定で範囲外の年は RANGE
DROP FUNCTION IF EXISTS dates_business_calendar_is_business_day$$
CREATE FUNCTION dates_business_calendar_is_business_day(p_date DATE, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  RETURN _dates_is_bd(p_date, p_flags, p_closed_days);
END$$

-- 1 営業日ぶん進める（step=1）か戻る（step=-1）。休みが 366 日続いたら INVALID
DROP FUNCTION IF EXISTS _dates_bd_step$$
CREATE FUNCTION _dates_bd_step(p_date DATE, step INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT 0;
  DECLARE d DATE DEFAULT p_date;
  WHILE i < 366 DO
    SET d = _dates_plus_days(d, step);
    IF _dates_is_bd(d, p_flags, p_closed_days) THEN RETURN d; END IF;
    SET i = i + 1;
  END WHILE;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0008] 営業日が見つかりません（休みが続きすぎます）';
  RETURN NULL;
END$$

-- n 営業日後（負なら前）。起点の日は数えない。n=0 なら起点のまま
DROP FUNCTION IF EXISTS dates_business_calendar_add_business_days$$
CREATE FUNCTION dates_business_calendar_add_business_days(p_date DATE, p_n INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE d DATE DEFAULT p_date;
  DECLARE s INT DEFAULT IF(p_n >= 0, 1, -1);
  DECLARE i INT DEFAULT 0;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  WHILE i < ABS(p_n) DO
    SET d = _dates_bd_step(d, s, p_flags, p_closed_days);
    SET i = i + 1;
  END WHILE;
  RETURN d;
END$$

-- 休みの日を営業日に寄せる。mode: 0=寄せない 1=翌営業日 2=前営業日 3=翌（月をまたぐなら前） 4=前（月をまたぐなら翌）
DROP FUNCTION IF EXISTS dates_business_calendar_adjust$$
CREATE FUNCTION dates_business_calendar_adjust(p_date DATE, p_mode INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE f DATE;
  DECLARE p DATE;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_mode IS NULL OR p_mode < 0 OR p_mode > 4 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 寄せ方の番号が不正です';
  END IF;
  IF p_mode = 0 OR _dates_is_bd(p_date, p_flags, p_closed_days) THEN RETURN p_date; END IF;
  IF p_mode = 1 THEN RETURN _dates_bd_step(p_date, 1, p_flags, p_closed_days); END IF;
  IF p_mode = 2 THEN RETURN _dates_bd_step(p_date, -1, p_flags, p_closed_days); END IF;
  IF p_mode = 3 THEN
    SET f = _dates_bd_step(p_date, 1, p_flags, p_closed_days);
    RETURN IF(MONTH(f) = MONTH(p_date), f, _dates_bd_step(p_date, -1, p_flags, p_closed_days));
  END IF;
  SET p = _dates_bd_step(p_date, -1, p_flags, p_closed_days);
  RETURN IF(MONTH(p) = MONTH(p_date), p, _dates_bd_step(p_date, 1, p_flags, p_closed_days));
END$$

-- 両端を含む営業日数。from が後なら負
DROP FUNCTION IF EXISTS dates_business_calendar_count_business_days$$
CREATE FUNCTION dates_business_calendar_count_business_days(p_from DATE, p_to DATE, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE a DATE DEFAULT p_from;
  DECLARE b DATE DEFAULT p_to;
  DECLARE sign INT DEFAULT 1;
  DECLARE c INT DEFAULT 0;
  DECLARE n INT;
  DECLARE i INT DEFAULT 0;
  DECLARE t DATE;
  IF YEAR(p_from) = 0 OR YEAR(p_to) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF a > b THEN SET t = a, a = b, b = t, sign = -1; END IF;
  SET n = DATEDIFF(b, a) + 1;
  WHILE i < n DO
    IF _dates_is_bd(DATE_ADD(a, INTERVAL i DAY), p_flags, p_closed_days) THEN SET c = c + 1; END IF;
    SET i = i + 1;
  END WHILE;
  RETURN c * sign;
END$$

-- 締め日と支払日から支払日を求める（例: 20日締め翌月10日払い = closing_day 20・months_after 1・pay_day 10）。
-- closing_day・pay_day の 0 は月末。支払日が休みなら mode（dates_business_calendar_adjust と同じ）で寄せる
DROP FUNCTION IF EXISTS dates_business_calendar_payment_date$$
CREATE FUNCTION dates_business_calendar_payment_date(p_date DATE, p_closing_day INT, p_months_after INT, p_pay_day INT, p_mode INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE y INT DEFAULT YEAR(p_date);
  DECLARE m INT DEFAULT MONTH(p_date);
  DECLARE len INT;
  DECLARE close_day INT;
  DECLARE pd INT;
  DECLARE total INT;
  IF YEAR(p_date) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_closing_day < 0 OR (p_closing_day > 31 AND p_closing_day <> 99) OR p_pay_day < 0 OR (p_pay_day > 31 AND p_pay_day <> 99) OR p_months_after < 0 OR p_months_after > 120 THEN
    -- 寄せ方の番号も不正なら、手本の実行役と同じく番号の誤りを先に言う（止まる入力・種類は変わらない）
    IF p_mode IS NULL OR p_mode < 0 OR p_mode > 4 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 寄せ方の番号が不正です';
    END IF;
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0009] 締め日・支払日の指定が不正です';
  END IF;
  SET len = _dates_days_in_month(y, m);
  SET close_day = IF(p_closing_day = 0 OR p_closing_day > len, len, p_closing_day);
  SET total = y * 12 + (m - 1);
  IF DAY(p_date) > close_day THEN SET total = total + 1; END IF;
  SET total = total + p_months_after;
  SET y = total DIV 12, m = total % 12 + 1;
  IF y > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外になりました';
  END IF;
  SET len = _dates_days_in_month(y, m);
  SET pd = IF(p_pay_day = 0 OR p_pay_day > len, len, p_pay_day);
  RETURN dates_business_calendar_adjust(_dates_make(y, m, pd), p_mode, p_flags, p_closed_days);
END$$

-- その月の n 番目の営業日（1=月初の営業日、-1=月末の営業日）。無ければ INVALID
DROP FUNCTION IF EXISTS dates_business_calendar_nth_business_day_of_month$$
CREATE FUNCTION dates_business_calendar_nth_business_day_of_month(p_year INT, p_month INT, p_n INT, p_flags INT, p_closed_days TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok INT DEFAULT _dates_check_list(p_closed_days);
  DECLARE len INT;
  DECLARE cnt INT DEFAULT 0;
  DECLARE target INT;
  DECLARE i INT DEFAULT 1;
  DECLARE d DATE;
  IF p_n = 0 OR p_month < 1 OR p_month > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0010] n または月が不正です';
  END IF;
  IF p_year < 1 OR p_year > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 年が範囲外です';
  END IF;
  SET len = _dates_days_in_month(p_year, p_month);
  SET target = ABS(p_n);
  WHILE i <= len DO
    SET d = _dates_make(p_year, p_month, IF(p_n > 0, i, len + 1 - i));
    IF _dates_is_bd(d, p_flags, p_closed_days) THEN
      SET cnt = cnt + 1;
      IF cnt = target THEN RETURN d; END IF;
    END IF;
    SET i = i + 1;
  END WHILE;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0012] その月の営業日が足りません';
  RETURN NULL;
END$$

-- ---- 年齢・学年 ----

-- 満年齢（年齢計算ニ関スル法律。2/29 生まれは平年なら 3/1 に加算）。基準日が生年月日より前なら INVALID
DROP FUNCTION IF EXISTS dates_ages_age$$
CREATE FUNCTION dates_ages_age(p_birth DATE, p_on DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE a INT;
  IF YEAR(p_birth) = 0 OR YEAR(p_on) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  IF p_on < p_birth THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0007] 基準日が生年月日より前です';
  END IF;
  SET a = YEAR(p_on) - YEAR(p_birth);
  IF MONTH(p_on) * 100 + DAY(p_on) < MONTH(p_birth) * 100 + DAY(p_birth) THEN SET a = a - 1; END IF;
  RETURN a;
END$$

-- 小学校に入学する年（その年の 4 月に入学。4/1 生まれは前の学年）
DROP FUNCTION IF EXISTS dates_ages_school_entry_year$$
CREATE FUNCTION dates_ages_school_entry_year(p_birth DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_birth) = 0 THEN   -- MySQL の DATE 型は 0 年を受け入れてしまう
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日付です（0001-01-01 以降だけ）';
  END IF;
  RETURN IF(MONTH(p_birth) * 100 + DAY(p_birth) <= 401, YEAR(p_birth) + 6, YEAR(p_birth) + 7);
END$$

DELIMITER ;
