-- JP Hikari Kit SQL 版（MySQL）: 日付の計算モジュール（dates_calc: 曜日・足し引き・差・月と年・週・年度・期間・元号・干支・学年）
-- 手本は PostgreSQL 版（sql/postgres/src/）。エラーは SIGNAL SQLSTATE '45000'（RANGE / INVALID / PARSE。カレンダー定義の誤りは INVALID@場所）。
-- 引数の省略はできない（全引数を渡す）。一覧・表を返すものは JSON を返す関数と、_text（| と ; でつないだ文字列）の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部（エラー・日付の基本）----

-- エラーのメッセージは「種類: [番号] 文面」。番号（HK-DATE-0002 など）は呼ぶ側が渡す。種類は頭で見分けられるので、番号を付ける前と同じ使い方ができる。
-- MESSAGE_TEXT は 128 文字までなので、頭の種類と番号は必ず残し、後ろの文面だけが（長ければ）切れる。
DROP FUNCTION IF EXISTS _dx_range$$
CREATE FUNCTION _dx_range(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_t = CONCAT('RANGE: [', p_code, '] ', IFNULL(p_msg, '日付が範囲外です'));
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_invalid$$
CREATE FUNCTION _dx_invalid(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_t = CONCAT('INVALID: [', p_code, '] ', IFNULL(p_msg, '不正な値です'));
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_parse$$
CREATE FUNCTION _dx_parse(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_t = CONCAT('PARSE: [', p_code, '] ', IFNULL(p_msg, '読み取れません'));
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

-- カレンダーの定義の誤り。場所（yearly:2 など）が付く。場所が NULL なら付けない
-- 場所は項目の名前など長くなりうるので、メッセージ全体が 128 文字に収まるように場所のほうを切る（頭の種類と番号と文面は残る）
DROP FUNCTION IF EXISTS _dx_invalid_at$$
CREATE FUNCTION _dx_invalid_at(p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_loc VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_msg VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tail VARCHAR(150) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_tail = CONCAT('[', p_code, '] ', IFNULL(p_msg, 'カレンダーの定義が不正です'));
  IF p_loc IS NULL THEN
    SET v_t = CONCAT('INVALID: ', v_tail);
  ELSE
    SET v_t = CONCAT('INVALID@', LEFT(p_loc, GREATEST(0, 128 - 10 - CHAR_LENGTH(v_tail))), ': ', v_tail);
  END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_t;
  RETURN 0;
END$$

-- 切り下げの商と、割る数と同じ符号の余り
DROP FUNCTION IF EXISTS _dx_fmod$$
CREATE FUNCTION _dx_fmod(p_a BIGINT, p_b BIGINT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN ((p_a % p_b) + p_b) % p_b;
END$$

DROP FUNCTION IF EXISTS _dx_fdiv$$
CREATE FUNCTION _dx_fdiv(p_a BIGINT, p_b BIGINT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (p_a - (((p_a % p_b) + p_b) % p_b)) DIV p_b;
END$$

DROP FUNCTION IF EXISTS _dx_is_leap$$
CREATE FUNCTION _dx_is_leap(p_y BIGINT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (p_y % 4 = 0 AND p_y % 100 <> 0) OR p_y % 400 = 0;
END$$

DROP FUNCTION IF EXISTS _dx_dim$$
CREATE FUNCTION _dx_dim(p_y BIGINT, p_m INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_m = 2 THEN RETURN IF(_dx_is_leap(p_y), 29, 28); END IF;
  IF p_m IN (4, 6, 9, 11) THEN RETURN 30; END IF;
  RETURN 31;
END$$

-- 0001-01-01 を 1 とする通日。0000 年の日付は INVALID（MySQL の DATE は 0000 年を持てるため）
DROP FUNCTION IF EXISTS _dx_ord$$
CREATE FUNCTION _dx_ord(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_d) < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 日付は 0001-01-01 以降です';
  END IF;
  RETURN TO_DAYS(p_d) - 365;
END$$

-- 通日 → 日付（0001-01-01〜9999-12-31 の外は RANGE）
DROP FUNCTION IF EXISTS _dx_dt$$
CREATE FUNCTION _dx_dt(p_n BIGINT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_n < 1 OR p_n > 3652059 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
  END IF;
  RETURN FROM_DAYS(p_n + 365);
END$$

-- 年月日 → 通日（年は 1 以上なら 9999 を超えてもよい）
DROP FUNCTION IF EXISTS _dx_to_ord$$
CREATE FUNCTION _dx_to_ord(p_y BIGINT, p_m INT, p_d INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (p_y - 1) * 365 + (p_y - 1) DIV 4 - (p_y - 1) DIV 100 + (p_y - 1) DIV 400
         + ELT(p_m, 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334)
         + IF(p_m > 2 AND ((p_y % 4 = 0 AND p_y % 100 <> 0) OR p_y % 400 = 0), 1, 0) + p_d;
END$$

-- 実在する年月日 → DATE（検査なし。呼ぶ側が年 1〜9999・実在を保証する）
DROP FUNCTION IF EXISTS _dx_mk$$
CREATE FUNCTION _dx_mk(p_y BIGINT, p_m INT, p_d INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN FROM_DAYS(_dx_to_ord(p_y, p_m, p_d) + 365);
END$$

-- ISO の曜日（月=1 … 日=7）
DROP FUNCTION IF EXISTS _dx_wd$$
CREATE FUNCTION _dx_wd(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (_dx_ord(p_d) - 1) % 7 + 1;
END$$

DROP FUNCTION IF EXISTS _dx_need_year$$
CREATE FUNCTION _dx_need_year(p_y BIGINT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_y < 1 OR p_y > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 年は 1〜9999 です';
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_need_month$$
CREATE FUNCTION _dx_need_month(p_m INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_m < 1 OR p_m > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0003] 月は 1〜12 です';
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _dx_need_start$$
CREATE FUNCTION _dx_need_start(p_sm INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_sm < 1 OR p_sm > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0004] 年度の始まりの月は 1〜12 です';
  END IF;
  RETURN 0;
END$$

-- 年月（YYYY-MM）を読む。戻りは 年*100+月。形の誤り・月の誤りは INVALID、0000 年は RANGE
DROP FUNCTION IF EXISTS _dx_parse_ym$$
CREATE FUNCTION _dx_parse_ym(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  IF CHAR_LENGTH(p_s) <> 7 OR p_s NOT REGEXP '^[0-9]{4}-[0-9]{2}$' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0002] YYYY-MM の形ではありません';
  END IF;
  SET v_y = CAST(SUBSTRING(p_s, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_s, 6, 2) AS UNSIGNED);
  IF v_m < 1 OR v_m > 12 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0003] 月は 1〜12 です';
  END IF;
  IF v_y < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
  END IF;
  RETURN v_y * 100 + v_m;
END$$

DROP FUNCTION IF EXISTS _dx_fmt_ym$$
CREATE FUNCTION _dx_fmt_ym(p_y BIGINT, p_m INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CONCAT(LPAD(p_y, 4, '0'), '-', LPAD(p_m, 2, '0'));
END$$

-- 年月に k か月を足す。戻りは 年*100+月（年が 1〜9999 の外なら RANGE）
DROP FUNCTION IF EXISTS _dx_ym_add$$
CREATE FUNCTION _dx_ym_add(p_y INT, p_m INT, p_k BIGINT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_t BIGINT;
  DECLARE v_y2 BIGINT;
  SET v_t = p_y * 12 + (p_m - 1) + p_k;
  SET v_y2 = _dx_fdiv(v_t, 12);
  IF v_y2 < 1 OR v_y2 > 9999 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
  END IF;
  RETURN v_y2 * 100 + _dx_fmod(v_t, 12) + 1;
END$$

-- 月を足す（end_mode: 0 丸める・1 あふれる・2 月末を保つ）
DROP FUNCTION IF EXISTS _dx_add_months$$
CREATE FUNCTION _dx_add_months(p_d DATE, p_k BIGINT, p_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_ym INT;
  DECLARE v_y2 INT;
  DECLARE v_m2 INT;
  DECLARE v_dm INT;
  DECLARE v_x INT;
  SET v_x = _dx_ord(p_d);
  SET v_y = YEAR(p_d); SET v_m = MONTH(p_d); SET v_dd = DAY(p_d);
  IF p_mode NOT IN (0, 1, 2) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 月末の扱いは 0・1・2 です';
  END IF;
  SET v_ym = _dx_ym_add(v_y, v_m, p_k);
  SET v_y2 = v_ym DIV 100;
  SET v_m2 = v_ym % 100;
  SET v_dm = _dx_dim(v_y2, v_m2);
  IF p_mode = 1 AND v_dd > v_dm THEN
    RETURN _dx_dt(_dx_to_ord(v_y2, v_m2, v_dm) + (v_dd - v_dm));
  END IF;
  IF p_mode = 2 AND v_dd = _dx_dim(v_y, v_m) THEN
    RETURN _dx_mk(v_y2, v_m2, v_dm);
  END IF;
  RETURN _dx_mk(v_y2, v_m2, LEAST(v_dd, v_dm));
END$$

-- 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）
DROP FUNCTION IF EXISTS _dx_diff_months$$
CREATE FUNCTION _dx_diff_months(p_a DATE, p_b DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_m0 INT;
  DECLARE v_s INT DEFAULT 1;
  DECLARE v_x DATE;
  DECLARE v_lo DATE;
  DECLARE v_hi DATE;
  SET v_lo = p_a; SET v_hi = p_b;
  IF p_b < p_a THEN SET v_lo = p_b; SET v_hi = p_a; SET v_s = -1; END IF;
  SET v_m0 = (YEAR(v_hi) * 12 + MONTH(v_hi)) - (YEAR(v_lo) * 12 + MONTH(v_lo));
  IF _dx_add_months(v_lo, v_m0, 0) <= v_hi THEN RETURN v_s * v_m0; END IF;
  RETURN v_s * (v_m0 - 1);
END$$

-- 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
DROP FUNCTION IF EXISTS _dx_week_offset$$
CREATE FUNCTION _dx_week_offset(p_d DATE, p_start INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_start = 0 THEN RETURN _dx_wd(p_d) - 1; END IF;
  IF p_start = 1 THEN RETURN _dx_wd(p_d) % 7; END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 週の始まりは 0（月曜）か 1（日曜）です';
  RETURN 0;
END$$

-- 元号の開始日（1=明治 … 5=令和）の通日
DROP FUNCTION IF EXISTS _dx_era_start_ord$$
CREATE FUNCTION _dx_era_start_ord(p_e INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN ELT(p_e, 681932, 698189, 703450, 726110, 737180);
END$$

-- ---- 曜日 ----

DROP FUNCTION IF EXISTS dates_calc_weekday$$
CREATE FUNCTION dates_calc_weekday(p_date DATE, p_style INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_w INT;
  IF p_date IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_w = _dx_wd(p_date);
  IF p_style = 0 THEN RETURN v_w; END IF;
  IF p_style = 1 THEN RETURN v_w % 7; END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] style は 0 か 1 です';
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS dates_calc_weekday_name$$
CREATE FUNCTION dates_calc_weekday_name(p_date DATE, p_style INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_w INT;
  IF p_date IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_w = _dx_wd(p_date);
  IF p_style = 0 THEN RETURN SUBSTRING('月火水木金土日', v_w, 1); END IF;
  IF p_style = 1 THEN RETURN CONCAT(SUBSTRING('月火水木金土日', v_w, 1), '曜日'); END IF;
  IF p_style = 2 THEN RETURN ELT(v_w, 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'); END IF;
  IF p_style = 3 THEN RETURN ELT(v_w, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'); END IF;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] style は 0〜3 です';
  RETURN NULL;
END$$

DROP FUNCTION IF EXISTS dates_calc_is_weekend$$
CREATE FUNCTION dates_calc_is_weekend(p_date DATE) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_wd(p_date) >= 6;
END$$

-- その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める
DROP FUNCTION IF EXISTS dates_calc_next_weekday$$
CREATE FUNCTION dates_calc_next_weekday(p_date DATE, p_weekday INT, p_include TINYINT(1)) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_delta INT;
  IF p_date IS NULL OR p_weekday IS NULL OR p_include IS NULL THEN RETURN NULL; END IF;
  SET v_n = _dx_ord(p_date);
  IF p_weekday < 1 OR p_weekday > 7 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 曜日は 1〜7 です';
  END IF;
  SET v_delta = _dx_fmod(p_weekday - _dx_wd(p_date), 7);
  IF v_delta = 0 AND NOT p_include THEN SET v_delta = 7; END IF;
  RETURN _dx_dt(v_n + v_delta);
END$$

DROP FUNCTION IF EXISTS dates_calc_prev_weekday$$
CREATE FUNCTION dates_calc_prev_weekday(p_date DATE, p_weekday INT, p_include TINYINT(1)) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_delta INT;
  IF p_date IS NULL OR p_weekday IS NULL OR p_include IS NULL THEN RETURN NULL; END IF;
  SET v_n = _dx_ord(p_date);
  IF p_weekday < 1 OR p_weekday > 7 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 曜日は 1〜7 です';
  END IF;
  SET v_delta = _dx_fmod(_dx_wd(p_date) - p_weekday, 7);
  IF v_delta = 0 AND NOT p_include THEN SET v_delta = 7; END IF;
  RETURN _dx_dt(v_n - v_delta);
END$$

-- 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID
DROP FUNCTION IF EXISTS dates_calc_nth_weekday$$
CREATE FUNCTION dates_calc_nth_weekday(p_year INT, p_month INT, p_n INT, p_weekday INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_first DATE;
  DECLARE v_dm INT;
  DECLARE v_day INT;
  DECLARE v_w1 INT;
  IF p_year IS NULL OR p_month IS NULL OR p_n IS NULL OR p_weekday IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_month(p_month);
  IF p_weekday < 1 OR p_weekday > 7 OR p_n = 0 OR p_n > 5 OR p_n < -5 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0005] n か曜日が範囲外です';
  END IF;
  DO _dx_need_year(p_year);
  SET v_first = _dx_mk(p_year, p_month, 1);
  SET v_dm = _dx_dim(p_year, p_month);
  SET v_w1 = _dx_wd(v_first);
  IF p_n > 0 THEN
    SET v_day = 1 + _dx_fmod(p_weekday - v_w1, 7) + 7 * (p_n - 1);
  ELSE
    SET v_day = v_dm - _dx_fmod(((v_w1 - 1 + v_dm - 1) % 7 + 1) - p_weekday, 7) - 7 * (-p_n - 1);
  END IF;
  IF v_day < 1 OR v_day > v_dm THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0006] その月に該当の日がありません';
  END IF;
  RETURN _dx_mk(p_year, p_month, v_day);
END$$

-- ---- 足し引き ----

DROP FUNCTION IF EXISTS dates_calc_add_days$$
CREATE FUNCTION dates_calc_add_days(p_date DATE, p_n INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_n IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) + p_n);
END$$

DROP FUNCTION IF EXISTS dates_calc_add_weeks$$
CREATE FUNCTION dates_calc_add_weeks(p_date DATE, p_n INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_n IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) + 7 * CAST(p_n AS SIGNED));
END$$

DROP FUNCTION IF EXISTS dates_calc_add_months$$
CREATE FUNCTION dates_calc_add_months(p_date DATE, p_n INT, p_end_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_n IS NULL OR p_end_mode IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_add_months(p_date, p_n, p_end_mode);
END$$

-- 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う
DROP FUNCTION IF EXISTS dates_calc_add_years$$
CREATE FUNCTION dates_calc_add_years(p_date DATE, p_n INT, p_leap_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y2 BIGINT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_n IS NULL OR p_leap_mode IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  SET v_m = MONTH(p_date); SET v_dd = DAY(p_date);
  IF p_leap_mode NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] leap_mode は 0 か 1 です';
  END IF;
  SET v_y2 = CAST(YEAR(p_date) AS SIGNED) + CAST(p_n AS SIGNED);
  DO _dx_need_year(v_y2);
  IF v_m = 2 AND v_dd = 29 AND NOT _dx_is_leap(v_y2) THEN
    IF p_leap_mode = 0 THEN RETURN _dx_mk(v_y2, 2, 28); END IF;
    RETURN _dx_mk(v_y2, 3, 1);
  END IF;
  RETURN _dx_mk(v_y2, v_m, v_dd);
END$$

DROP FUNCTION IF EXISTS dates_calc_add_ymd$$
CREATE FUNCTION dates_calc_add_ymd(p_date DATE, p_years INT, p_months INT, p_days INT, p_end_mode INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_r DATE;
  IF p_date IS NULL OR p_years IS NULL OR p_months IS NULL OR p_days IS NULL OR p_end_mode IS NULL THEN RETURN NULL; END IF;
  SET v_r = _dx_add_months(p_date, CAST(p_years AS SIGNED) * 12 + p_months, p_end_mode);
  RETURN _dx_dt(_dx_ord(v_r) + CAST(p_days AS SIGNED));
END$$

-- ---- 差 ----

DROP FUNCTION IF EXISTS dates_calc_diff_days$$
CREATE FUNCTION dates_calc_diff_days(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_ord(p_to) - _dx_ord(p_from);
END$$

-- 0 の方へ切り捨てる
DROP FUNCTION IF EXISTS dates_calc_diff_weeks$$
CREATE FUNCTION dates_calc_diff_weeks(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN (_dx_ord(p_to) - _dx_ord(p_from)) DIV 7;
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_months$$
CREATE FUNCTION dates_calc_diff_months(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_from) + _dx_ord(p_to);
  RETURN _dx_diff_months(p_from, p_to);
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_years$$
CREATE FUNCTION dates_calc_diff_years(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_from) + _dx_ord(p_to);
  RETURN _dx_diff_months(p_from, p_to) DIV 12;
END$$

-- [年, 月, 日]。to が from より前なら INVALID。p_json=1 なら JSON、0 なら y|m|d
DROP FUNCTION IF EXISTS _dx_diff_ymd$$
CREATE FUNCTION _dx_diff_ymd(p_from DATE, p_to DATE, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_m INT;
  DECLARE v_base DATE;
  SET v_a = _dx_ord(p_from);
  SET v_b = _dx_ord(p_to);
  IF v_b < v_a THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0007] 終了日が開始日より前です';
  END IF;
  SET v_m = _dx_diff_months(p_from, p_to);
  SET v_base = _dx_add_months(p_from, v_m, 0);
  IF p_json = 1 THEN
    RETURN CONCAT('[', v_m DIV 12, ',', v_m % 12, ',', v_b - _dx_ord(v_base), ']');
  END IF;
  RETURN CONCAT(v_m DIV 12, '|', v_m % 12, '|', v_b - _dx_ord(v_base));
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_ymd$$
CREATE FUNCTION dates_calc_diff_ymd(p_from DATE, p_to DATE) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_dx_diff_ymd(p_from, p_to, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_ymd_text$$
CREATE FUNCTION dates_calc_diff_ymd_text(p_from DATE, p_to DATE) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_diff_ymd(p_from, p_to, 0);
END$$

-- ---- 月・年 ----

DROP FUNCTION IF EXISTS dates_calc_first_of_month$$
CREATE FUNCTION dates_calc_first_of_month(p_date DATE) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  RETURN _dx_mk(YEAR(p_date), MONTH(p_date), 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_end_of_month$$
CREATE FUNCTION dates_calc_end_of_month(p_date DATE) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  RETURN _dx_mk(YEAR(p_date), MONTH(p_date), _dx_dim(YEAR(p_date), MONTH(p_date)));
END$$

DROP FUNCTION IF EXISTS dates_calc_days_in_month$$
CREATE FUNCTION dates_calc_days_in_month(p_year INT, p_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL OR p_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_month(p_month);
  DO _dx_need_year(p_year);
  RETURN _dx_dim(p_year, p_month);
END$$

DROP FUNCTION IF EXISTS dates_calc_is_leap_year$$
CREATE FUNCTION dates_calc_is_leap_year(p_year INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_year(p_year);
  RETURN _dx_is_leap(p_year);
END$$

DROP FUNCTION IF EXISTS dates_calc_day_of_year$$
CREATE FUNCTION dates_calc_day_of_year(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_ord(p_date) - _dx_to_ord(YEAR(p_date), 1, 1) + 1;
END$$

DROP FUNCTION IF EXISTS dates_calc_add_year_month$$
CREATE FUNCTION dates_calc_add_year_month(p_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_n INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_p INT;
  DECLARE v_r INT;
  IF p_ym IS NULL OR p_n IS NULL THEN RETURN NULL; END IF;
  SET v_p = _dx_parse_ym(p_ym);
  SET v_r = _dx_ym_add(v_p DIV 100, v_p % 100, p_n);
  RETURN _dx_fmt_ym(v_r DIV 100, v_r % 100);
END$$

DROP FUNCTION IF EXISTS dates_calc_diff_year_month$$
CREATE FUNCTION dates_calc_diff_year_month(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_f INT;
  DECLARE v_t INT;
  IF p_from_ym IS NULL OR p_to_ym IS NULL THEN RETURN NULL; END IF;
  SET v_f = _dx_parse_ym(p_from_ym);
  SET v_t = _dx_parse_ym(p_to_ym);
  RETURN ((v_t DIV 100) * 12 + v_t % 100) - ((v_f DIV 100) * 12 + v_f % 100);
END$$

-- 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE
DROP FUNCTION IF EXISTS _dx_list_year_months$$
CREATE FUNCTION _dx_list_year_months(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_f INT;
  DECLARE v_t INT;
  DECLARE v_cnt INT;
  DECLARE v_r INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  SET v_f = _dx_parse_ym(p_from_ym);
  SET v_t = _dx_parse_ym(p_to_ym);
  SET v_cnt = ((v_t DIV 100) * 12 + v_t % 100) - ((v_f DIV 100) * 12 + v_f % 100) + 1;
  IF v_cnt <= 0 THEN RETURN IF(p_json = 1, '[]', ''); END IF;
  IF v_cnt > 3700 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます';
  END IF;
  WHILE v_i < v_cnt DO
    SET v_r = _dx_ym_add(v_f DIV 100, v_f % 100, v_i);
    SET v_out = CONCAT(v_out, IF(v_i > 0, IF(p_json = 1, ',', '|'), ''),
                       IF(p_json = 1, '"', ''), _dx_fmt_ym(v_r DIV 100, v_r % 100), IF(p_json = 1, '"', ''));
    SET v_i = v_i + 1;
  END WHILE;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_year_months$$
CREATE FUNCTION dates_calc_list_year_months(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from_ym IS NULL OR p_to_ym IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_dx_list_year_months(p_from_ym, p_to_ym, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_year_months_text$$
CREATE FUNCTION dates_calc_list_year_months_text(p_from_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from_ym IS NULL OR p_to_ym IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_list_year_months(p_from_ym, p_to_ym, 0);
END$$

-- ---- 週 ----

DROP FUNCTION IF EXISTS dates_calc_week_start$$
CREATE FUNCTION dates_calc_week_start(p_date DATE, p_start INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_start IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) - _dx_week_offset(p_date, p_start));
END$$

DROP FUNCTION IF EXISTS dates_calc_week_end$$
CREATE FUNCTION dates_calc_week_end(p_date DATE, p_start INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL OR p_start IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_dt(_dx_ord(p_date) - _dx_week_offset(p_date, p_start) + 6);
END$$

DROP FUNCTION IF EXISTS dates_calc_iso_week$$
CREATE FUNCTION dates_calc_iso_week(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_th BIGINT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_th = _dx_ord(p_date) - _dx_wd(p_date) + 4;
  RETURN (v_th - _dx_to_ord(YEAR(FROM_DAYS(v_th + 365)), 1, 1)) DIV 7 + 1;
END$$

DROP FUNCTION IF EXISTS dates_calc_iso_week_year$$
CREATE FUNCTION dates_calc_iso_week_year(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN YEAR(FROM_DAYS(_dx_ord(p_date) - _dx_wd(p_date) + 4 + 365));
END$$

-- 1 日を含む週を第 1 週として、何週目か
DROP FUNCTION IF EXISTS dates_calc_week_of_month$$
CREATE FUNCTION dates_calc_week_of_month(p_date DATE, p_start INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_off INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  SET v_off = _dx_week_offset(_dx_mk(YEAR(p_date), MONTH(p_date), 1), p_start);
  RETURN (v_off + DAY(p_date) - 1) DIV 7 + 1;
END$$

-- ---- 年度・期 ----

DROP FUNCTION IF EXISTS dates_calc_fiscal_year$$
CREATE FUNCTION dates_calc_fiscal_year(p_date DATE, p_start_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  RETURN IF(MONTH(p_date) >= p_start_month, YEAR(p_date), YEAR(p_date) - 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_fiscal_year_start$$
CREATE FUNCTION dates_calc_fiscal_year_start(p_fiscal_year INT, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_fiscal_year IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  DO _dx_need_year(p_fiscal_year);
  RETURN _dx_mk(p_fiscal_year, p_start_month, 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_fiscal_year_end$$
CREATE FUNCTION dates_calc_fiscal_year_end(p_fiscal_year INT, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_fiscal_year IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  DO _dx_need_year(p_fiscal_year);
  IF p_start_month = 1 THEN RETURN _dx_mk(p_fiscal_year, 12, 31); END IF;
  DO _dx_need_year(CAST(p_fiscal_year AS SIGNED) + 1);
  RETURN _dx_dt(_dx_to_ord(CAST(p_fiscal_year AS SIGNED) + 1, p_start_month, 1) - 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_fiscal_quarter$$
CREATE FUNCTION dates_calc_fiscal_quarter(p_date DATE, p_start_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  RETURN _dx_fmod(MONTH(p_date) - p_start_month, 12) DIV 3 + 1;
END$$

DROP FUNCTION IF EXISTS dates_calc_quarter_start$$
CREATE FUNCTION dates_calc_quarter_start(p_date DATE, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_k INT;
  DECLARE v_r INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  SET v_k = _dx_fmod(MONTH(p_date) - p_start_month, 12);
  SET v_r = _dx_ym_add(YEAR(p_date), MONTH(p_date), -(v_k % 3));
  RETURN _dx_mk(v_r DIV 100, v_r % 100, 1);
END$$

DROP FUNCTION IF EXISTS dates_calc_quarter_end$$
CREATE FUNCTION dates_calc_quarter_end(p_date DATE, p_start_month INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_k INT;
  DECLARE v_r INT;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  SET v_k = _dx_fmod(MONTH(p_date) - p_start_month, 12);
  SET v_r = _dx_ym_add(YEAR(p_date), MONTH(p_date), 3 - (v_k % 3));
  RETURN _dx_dt(_dx_to_ord(v_r DIV 100, v_r % 100, 1) - 1);
END$$

-- 1 上期・2 下期
DROP FUNCTION IF EXISTS dates_calc_fiscal_half$$
CREATE FUNCTION dates_calc_fiscal_half(p_date DATE, p_start_month INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_date IS NULL OR p_start_month IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_start(p_start_month);
  SET v_x = _dx_ord(p_date);
  RETURN IF(_dx_fmod(MONTH(p_date) - p_start_month, 12) < 6, 1, 2);
END$$

-- ---- 期間 ----

DROP FUNCTION IF EXISTS dates_calc_overlaps$$
CREATE FUNCTION dates_calc_overlaps(p_a_from DATE, p_a_to DATE, p_b_from DATE, p_b_to DATE) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_af INT; DECLARE v_at INT; DECLARE v_bf INT; DECLARE v_bt INT;
  IF p_a_from IS NULL OR p_a_to IS NULL OR p_b_from IS NULL OR p_b_to IS NULL THEN RETURN NULL; END IF;
  SET v_af = _dx_ord(p_a_from); SET v_at = _dx_ord(p_a_to); SET v_bf = _dx_ord(p_b_from); SET v_bt = _dx_ord(p_b_to);
  IF v_af > v_at OR v_bf > v_bt THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0008] 期間の始めが終わりより後です';
  END IF;
  RETURN GREATEST(v_af, v_bf) <= LEAST(v_at, v_bt);
END$$

DROP FUNCTION IF EXISTS dates_calc_overlap_days$$
CREATE FUNCTION dates_calc_overlap_days(p_a_from DATE, p_a_to DATE, p_b_from DATE, p_b_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_af INT; DECLARE v_at INT; DECLARE v_bf INT; DECLARE v_bt INT;
  IF p_a_from IS NULL OR p_a_to IS NULL OR p_b_from IS NULL OR p_b_to IS NULL THEN RETURN NULL; END IF;
  SET v_af = _dx_ord(p_a_from); SET v_at = _dx_ord(p_a_to); SET v_bf = _dx_ord(p_b_from); SET v_bt = _dx_ord(p_b_to);
  IF v_af > v_at OR v_bf > v_bt THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0008] 期間の始めが終わりより後です';
  END IF;
  RETURN GREATEST(0, LEAST(v_at, v_bt) - GREATEST(v_af, v_bf) + 1);
END$$

-- 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると RANGE
DROP FUNCTION IF EXISTS _dx_list_days$$
CREATE FUNCTION _dx_list_days(p_from DATE, p_to DATE, p_weekdays INT, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_f INT;
  DECLARE v_t INT;
  DECLARE v_c INT;
  DECLARE v_k INT DEFAULT 0;
  DECLARE v_w INT;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  SET v_f = _dx_ord(p_from);
  SET v_t = _dx_ord(p_to);
  IF p_weekdays < 1 OR p_weekdays > 127 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0010] weekdays は 1〜127 です';
  END IF;
  SET v_c = v_f;
  SET v_w = (v_f - 1) % 7 + 1;
  WHILE v_c <= v_t DO
    IF (p_weekdays & (1 << (v_w - 1))) <> 0 THEN
      SET v_k = v_k + 1;
      IF v_k > 3700 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CALC-0009] 一覧が 3,700 個を超えます';
      END IF;
      SET v_out = CONCAT(v_out, IF(v_k > 1, IF(p_json = 1, ',', '|'), ''),
                         IF(p_json = 1, '"', ''), FROM_DAYS(v_c + 365), IF(p_json = 1, '"', ''));
    END IF;
    SET v_c = v_c + 1;
    SET v_w = v_w % 7 + 1;
  END WHILE;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_days$$
CREATE FUNCTION dates_calc_list_days(p_from DATE, p_to DATE, p_weekdays INT) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_weekdays IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_dx_list_days(p_from, p_to, p_weekdays, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calc_list_days_text$$
CREATE FUNCTION dates_calc_list_days_text(p_from DATE, p_to DATE, p_weekdays INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_weekdays IS NULL THEN RETURN NULL; END IF;
  RETURN _dx_list_days(p_from, p_to, p_weekdays, 0);
END$$

-- YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら 1
DROP FUNCTION IF EXISTS dates_calc_is_valid_date$$
CREATE FUNCTION dates_calc_is_valid_date(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF p_text IS NULL THEN RETURN NULL; END IF;
  IF CHAR_LENGTH(p_text) <> 10 OR p_text NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN RETURN 0; END IF;
  SET v_y = CAST(SUBSTRING(p_text, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_text, 6, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_text, 9, 2) AS UNSIGNED);
  IF v_y < 1 OR v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN RETURN 0; END IF;
  RETURN 1;
END$$

-- ---- 暦の周辺（元号・干支・学年）----

-- 元号の番号（1 明治 … 5 令和）。1873-01-01〜2099-12-31 の外は RANGE
DROP FUNCTION IF EXISTS _dx_era_idx$$
CREATE FUNCTION _dx_era_idx(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF _dx_ord(p_d) < 683735 OR _dx_ord(p_d) > 766644 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 和暦は 1873-01-01〜2099-12-31 だけです';
  END IF;
  RETURN CASE WHEN p_d >= '2019-05-01' THEN 5 WHEN p_d >= '1989-01-08' THEN 4
              WHEN p_d >= '1926-12-25' THEN 3 WHEN p_d >= '1912-07-30' THEN 2 ELSE 1 END;
END$$

DROP FUNCTION IF EXISTS dates_wareki_era_of$$
CREATE FUNCTION dates_wareki_era_of(p_date DATE) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN ELT(_dx_era_idx(p_date), '明治', '大正', '昭和', '平成', '令和');
END$$

DROP FUNCTION IF EXISTS dates_wareki_era_year$$
CREATE FUNCTION dates_wareki_era_year(p_date DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN YEAR(p_date) - ELT(_dx_era_idx(p_date), 1868, 1912, 1926, 1989, 2019) + 1;
END$$

-- 元号の表（元号・略記・初日・末日。末日の無い令和は空）
DROP FUNCTION IF EXISTS dates_wareki_eras$$
CREATE FUNCTION dates_wareki_eras() RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CAST('[{"era":"明治","abbr":"M","first_day":"1868-01-25","last_day":"1912-07-29"},{"era":"大正","abbr":"T","first_day":"1912-07-30","last_day":"1926-12-24"},{"era":"昭和","abbr":"S","first_day":"1926-12-25","last_day":"1989-01-07"},{"era":"平成","abbr":"H","first_day":"1989-01-08","last_day":"2019-04-30"},{"era":"令和","abbr":"R","first_day":"2019-05-01","last_day":null}]' AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_wareki_eras_text$$
CREATE FUNCTION dates_wareki_eras_text() RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN '明治|M|1868-01-25|1912-07-29;大正|T|1912-07-30|1926-12-24;昭和|S|1926-12-25|1989-01-07;平成|H|1989-01-08|2019-04-30;令和|R|2019-05-01|';
END$$

-- 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE
DROP FUNCTION IF EXISTS dates_wareki_to_seireki$$
CREATE FUNCTION dates_wareki_to_seireki(p_era TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_year INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_e INT DEFAULT 0;
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_gy BIGINT;
  DECLARE v_nm VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_era IS NULL OR p_year IS NULL THEN RETURN NULL; END IF;
  WHILE v_i <= 5 DO
    SET v_nm = ELT(v_i, '明治', '大正', '昭和', '平成', '令和');
    IF p_era = v_nm OR p_era = SUBSTRING(v_nm, 1, 1)
       OR (CHAR_LENGTH(p_era) = 1 AND p_era REGEXP '^[A-Za-z]$' AND UPPER(p_era) = SUBSTRING('MTSHR', v_i, 1)) THEN
      SET v_e = v_i;
      SET v_i = 99;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  IF v_e = 0 OR p_year < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0011] 元号か年が不正です';
  END IF;
  SET v_gy = ELT(v_e, 1868, 1912, 1926, 1989, 2019) + CAST(p_year AS SIGNED) - 1;
  IF v_e < 5 AND v_gy > ELT(v_e, 1912, 1926, 1989, 2019) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0012] その元号にない年です';
  END IF;
  IF v_gy < 1873 OR v_gy > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 和暦は 1873〜2099 年だけです';
  END IF;
  RETURN v_gy;
END$$

-- ---- 元号の番号つきの和暦（1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え）----

-- 半角数字 p_w けたの文字を確かめ、元号の番号 * 100 + 年 を返す。けた・文字の誤りは PARSE、番号が 1〜5 の外・年が 00 は INVALID
DROP FUNCTION IF EXISTS _dx_code_split$$
CREATE FUNCTION _dx_code_split(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_w INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_g INT;
  DECLARE v_yy INT;
  IF CHAR_LENGTH(p_text) <> p_w OR p_text REGEXP '[^0-9]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-CALC-0013] 半角数字で決まったけた数で書いてください';
  END IF;
  SET v_g = CAST(SUBSTRING(p_text, 1, 1) AS UNSIGNED);
  SET v_yy = CAST(SUBSTRING(p_text, 2, 2) AS UNSIGNED);
  IF v_g < 1 OR v_g > 5 OR v_yy < 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0014] 元号の番号（1〜5）か年が不正です';
  END IF;
  RETURN v_g * 100 + v_yy;
END$$

DROP FUNCTION IF EXISTS _dx_need_era_rule$$
CREATE FUNCTION _dx_need_era_rule(p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_rule NOT IN (0, 1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] rule は 0（法律どおり）か 1（年度で切り替え）です';
  END IF;
  RETURN 0;
END$$

-- 元号の初日（1=明治 … 5=令和）
DROP FUNCTION IF EXISTS _dx_era_start$$
CREATE FUNCTION _dx_era_start(p_e INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CAST(ELT(p_e, '1868-01-25', '1912-07-30', '1926-12-25', '1989-01-08', '2019-05-01') AS DATE);
END$$

-- 改元の日 p_d 以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）
DROP FUNCTION IF EXISTS _dx_fiscal_first_year$$
CREATE FUNCTION _dx_fiscal_first_year(p_d DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CASE WHEN MONTH(p_d) * 100 + DAY(p_d) <= 401 THEN YEAR(p_d) ELSE YEAR(p_d) + 1 END;
END$$

-- 元号 p_g（1〜5）の年 p_yy がルールで何年か。その元号に無い年は INVALID、1873〜2099 年の外は RANGE
DROP FUNCTION IF EXISTS _dx_code_year$$
CREATE FUNCTION _dx_code_year(p_g INT, p_yy INT, p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_first INT;
  DECLARE v_last INT;
  DECLARE v_gy INT;
  IF p_rule = 0 THEN
    SET v_first = YEAR(_dx_era_start(p_g));
    SET v_last = IF(p_g < 5, YEAR(DATE_SUB(_dx_era_start(p_g + 1), INTERVAL 1 DAY)), NULL);
  ELSE
    SET v_first = _dx_fiscal_first_year(_dx_era_start(p_g));
    SET v_last = IF(p_g < 5, _dx_fiscal_first_year(_dx_era_start(p_g + 1)), NULL);
  END IF;
  SET v_gy = YEAR(_dx_era_start(p_g)) + p_yy - 1;
  IF v_gy < v_first OR (v_last IS NOT NULL AND v_gy > v_last) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0012] その元号にない年です';
  END IF;
  IF v_gy < 1873 OR v_gy > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 和暦は 1873〜2099 年だけです';
  END IF;
  RETURN v_gy;
END$$

-- 日付 p_d の元号の番号（1〜5）。rule が 1 なら年度の初日の元号。1873-01-01〜2099-12-31 の外は RANGE
DROP FUNCTION IF EXISTS _dx_era_idx_rule$$
CREATE FUNCTION _dx_era_idx_rule(p_d DATE, p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_k DATE;
  DECLARE v_i INT;
  SET v_i = _dx_era_idx(p_d);
  SET v_k = p_d;
  IF p_rule = 1 THEN
    SET v_k = CAST(CONCAT(IF(MONTH(p_d) >= 4, YEAR(p_d), YEAR(p_d) - 1), '-04-01') AS DATE);
  END IF;
  SET v_i = 5;
  WHILE v_i > 1 DO
    IF v_k >= _dx_era_start(v_i) THEN RETURN v_i; END IF;
    SET v_i = v_i - 1;
  END WHILE;
  RETURN 1;
END$$

-- 元号の番号つきの年 GYY（"504" = 令和 4 年）から西暦の年
DROP FUNCTION IF EXISTS dates_wareki_year_from_code$$
CREATE FUNCTION dates_wareki_year_from_code(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_gy INT;
  IF p_text IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_gy = _dx_code_split(p_text, 3);
  DO _dx_need_era_rule(p_rule);
  RETURN _dx_code_year(v_gy DIV 100, v_gy MOD 100, p_rule);
END$$

-- 元号の番号つきの日付 GYYMMDD（"5040401" = 令和 4 年 4 月 1 日）を日付にする
DROP FUNCTION IF EXISTS dates_wareki_from_code$$
CREATE FUNCTION dates_wareki_from_code(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_gy INT;
  DECLARE v_g INT;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  DECLARE v_date DATE;
  IF p_text IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_gy = _dx_code_split(p_text, 7);
  DO _dx_need_era_rule(p_rule);
  SET v_g = v_gy DIV 100;
  SET v_y = _dx_code_year(v_g, v_gy MOD 100, p_rule);
  SET v_m = CAST(SUBSTRING(p_text, 4, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_text, 6, 2) AS UNSIGNED);
  IF v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日です';
  END IF;
  SET v_date = CAST(CONCAT(v_y, '-', v_m, '-', v_d) AS DATE);
  IF _dx_era_idx_rule(v_date, p_rule) <> v_g THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] その元号の期間にない日です';
  END IF;
  RETURN v_date;
END$$

-- 日付を元号の番号つきの 7 けた GYYMMDD にする。1873-01-01〜2099-12-31 の外は RANGE（rule より先）
DROP FUNCTION IF EXISTS dates_wareki_to_code$$
CREATE FUNCTION dates_wareki_to_code(p_date DATE, p_rule INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_g INT;
  IF p_date IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_g = _dx_era_idx(p_date);
  DO _dx_need_era_rule(p_rule);
  SET v_g = _dx_era_idx_rule(p_date, p_rule);
  RETURN CONCAT(v_g, LPAD(YEAR(p_date) - YEAR(_dx_era_start(v_g)) + 1, 2, '0'), LPAD(MONTH(p_date), 2, '0'), LPAD(DAY(p_date), 2, '0'));
END$$

-- 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは dates_wareki_from_code と同じ
DROP FUNCTION IF EXISTS dates_wareki_code_to_ymd$$
CREATE FUNCTION dates_wareki_code_to_ymd(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_date DATE;
  SET v_date = dates_wareki_from_code(p_text, p_rule);
  RETURN CONCAT(LPAD(YEAR(v_date), 4, '0'), LPAD(MONTH(v_date), 2, '0'), LPAD(DAY(v_date), 2, '0'));
END$$

-- 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
-- 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
DROP FUNCTION IF EXISTS dates_wareki_ymd_to_code$$
CREATE FUNCTION dates_wareki_ymd_to_code(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rule INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF p_text IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  IF CHAR_LENGTH(p_text) <> 8 OR p_text REGEXP '[^0-9]' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-CALC-0013] 半角数字 8 けたで書いてください';
  END IF;
  SET v_y = CAST(SUBSTRING(p_text, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_text, 5, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_text, 7, 2) AS UNSIGNED);
  IF v_y < 1 OR v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 存在しない日です';
  END IF;
  RETURN dates_wareki_to_code(CAST(CONCAT(LPAD(v_y, 4, '0'), '-', v_m, '-', v_d) AS DATE), p_rule);
END$$

-- 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates_wareki_format と同じ（0〜3）。範囲外は INVALID
DROP FUNCTION IF EXISTS dates_wareki_format_with_rule$$
CREATE FUNCTION dates_wareki_format_with_rule(p_date DATE, p_style INT, p_rule INT) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_g INT;
  DECLARE v_ey INT;
  DECLARE v_nm VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_lt VARCHAR(2) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_date IS NULL OR p_style IS NULL OR p_rule IS NULL THEN RETURN NULL; END IF;
  SET v_g = _dx_era_idx(p_date);
  IF p_style < 0 OR p_style > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] style は 0〜3 です';
  END IF;
  DO _dx_need_era_rule(p_rule);
  SET v_g = _dx_era_idx_rule(p_date, p_rule);
  SET v_ey = YEAR(p_date) - YEAR(_dx_era_start(v_g)) + 1;
  SET v_nm = ELT(v_g, '明治', '大正', '昭和', '平成', '令和');
  SET v_lt = SUBSTRING('MTSHR', v_g, 1);
  IF p_style = 0 THEN
    RETURN CONCAT(v_nm, IF(v_ey = 1, '元', v_ey), '年', MONTH(p_date), '月', DAY(p_date), '日');
  END IF;
  IF p_style = 1 THEN
    RETURN CONCAT(v_nm, v_ey, '年', MONTH(p_date), '月', DAY(p_date), '日');
  END IF;
  IF p_style = 2 THEN
    RETURN CONCAT(v_lt, v_ey, '.', MONTH(p_date), '.', DAY(p_date));
  END IF;
  RETURN CONCAT(v_lt, LPAD(v_ey, 2, '0'), '.', LPAD(MONTH(p_date), 2, '0'), '.', LPAD(DAY(p_date), 2, '0'));
END$$

-- 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）
DROP FUNCTION IF EXISTS dates_calc_eto_of_year$$
CREATE FUNCTION dates_calc_eto_of_year(p_year INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_i INT;
  IF p_year IS NULL THEN RETURN NULL; END IF;
  DO _dx_need_year(p_year);
  SET v_i = _dx_fmod(CAST(p_year AS SIGNED) - 4, 60);
  RETURN CONCAT(SUBSTRING('甲乙丙丁戊己庚辛壬癸', v_i % 10 + 1, 1), SUBSTRING('子丑寅卯辰巳午未申酉戌亥', v_i % 12 + 1, 1));
END$$

-- 日の干支（60 日の周期。2000-01-01 は戊午）
DROP FUNCTION IF EXISTS dates_calc_eto_of_day$$
CREATE FUNCTION dates_calc_eto_of_day(p_date DATE) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_i INT;
  IF p_date IS NULL THEN RETURN NULL; END IF;
  SET v_i = (_dx_ord(p_date) + 1721425 + 49) % 60;
  RETURN CONCAT(SUBSTRING('甲乙丙丁戊己庚辛壬癸', v_i % 10 + 1, 1), SUBSTRING('子丑寅卯辰巳午未申酉戌亥', v_i % 12 + 1, 1));
END$$

-- 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）
DROP FUNCTION IF EXISTS dates_ages_school_grade$$
CREATE FUNCTION dates_ages_school_grade(p_birth DATE, p_on DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_entry INT;
  DECLARE v_sy INT;
  DECLARE v_g INT;
  IF p_birth IS NULL OR p_on IS NULL THEN RETURN NULL; END IF;
  IF _dx_ord(p_on) < _dx_ord(p_birth) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0007] 基準日が生年月日より前です';
  END IF;
  SET v_sy = IF(MONTH(p_on) >= 4, YEAR(p_on), YEAR(p_on) - 1);
  SET v_entry = IF(MONTH(p_birth) * 100 + DAY(p_birth) <= 401, YEAR(p_birth) + 6, YEAR(p_birth) + 7);
  SET v_g = v_sy - v_entry + 1;
  IF v_g < 1 THEN RETURN 0; END IF;
  RETURN IF(v_g > 12, 13, v_g);
END$$

DELIMITER ;
