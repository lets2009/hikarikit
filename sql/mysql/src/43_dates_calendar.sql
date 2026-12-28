-- JP Hikari Kit SQL 版（MySQL）: 会社のカレンダーモジュール（dates_calendar: 文字で書いた定義から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧）
-- 手本は PostgreSQL 版（sql/postgres/src/）。エラーは SIGNAL SQLSTATE '45000'（RANGE / INVALID / PARSE。カレンダー定義の誤りは INVALID@場所）。
-- 引数の省略はできない（全引数を渡す）。一覧・表を返すものは JSON を返す関数と、_text（| と ; でつないだ文字列）の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部 ----
-- 依存: dates_calc（41_dates_calc.sql）が作る内部関数 _dx_* と、祝日の表 calendar_holiday（10_tables_dates_calendar.sql・93_data_dates_calendar.sql）だけを使う。

-- 区切り（1 文字）で分けた k 番目（1 始まり。無ければ ''）
DROP FUNCTION IF EXISTS _cal_part$$
CREATE FUNCTION _cal_part(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_sep VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_k INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_k > CHAR_LENGTH(p_s) - CHAR_LENGTH(REPLACE(p_s, p_sep, '')) + 1 THEN RETURN ''; END IF;
  RETURN SUBSTRING_INDEX(SUBSTRING_INDEX(p_s, p_sep, p_k), p_sep, -1);
END$$

-- 祝日の名前（祝日の表を引く。祝日でなければ NULL。1955〜2099 年の外は RANGE）
DROP FUNCTION IF EXISTS _cal_holiday_name$$
CREATE FUNCTION _cal_holiday_name(p_d DATE) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF YEAR(p_d) < 1955 OR YEAR(p_d) > 2099 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0001] 祝日は 1955〜2099 年だけです';
  END IF;
  RETURN (SELECT h.hname FROM hikarikit.calendar_holiday h WHERE h.hday = p_d);
END$$

-- 昇順で重複のない固定幅のキーの並び（, 区切り）にキーを足す
DROP FUNCTION IF EXISTS _cal_keys_add$$
CREATE FUNCTION _cal_keys_add(p_lst TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_k VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_w INT;
  DECLARE v_n INT;
  DECLARE v_i INT;
  DECLARE v_c VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_lst = '' THEN RETURN p_k; END IF;
  SET v_w = CHAR_LENGTH(p_k) + 1;
  SET v_n = (CHAR_LENGTH(p_lst) + 1) DIV v_w;
  SET v_c = SUBSTRING(p_lst, (v_n - 1) * v_w + 1, v_w - 1);
  IF v_c < p_k THEN RETURN CONCAT(p_lst, ',', p_k); END IF;
  SET v_i = 0;
  WHILE v_i < v_n DO
    SET v_c = SUBSTRING(p_lst, v_i * v_w + 1, v_w - 1);
    IF v_c = p_k THEN RETURN p_lst; END IF;
    IF v_c > p_k THEN
      RETURN CONCAT(SUBSTRING(p_lst, 1, v_i * v_w), p_k, ',', SUBSTRING(p_lst, v_i * v_w + 1));
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN CONCAT(p_lst, ',', p_k);
END$$

-- 月日（MM-DD）を読んでキーの 4 文字（MMDD）にする。誤りは INVALID@loc
DROP FUNCTION IF EXISTS _cal_md$$
CREATE FUNCTION _cal_md(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_nm VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_idx INT) RETURNS VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF CHAR_LENGTH(p_t) <> 5 OR p_t NOT REGEXP '^[0-9]{2}-[0-9]{2}$' THEN
    DO _dx_invalid_at('HK-CAL-0005', CONCAT(p_nm, ':', p_idx), NULL);
  END IF;
  SET v_m = CAST(SUBSTRING(p_t, 1, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_t, 4, 2) AS UNSIGNED);
  IF v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(2000, v_m) THEN
    DO _dx_invalid_at('HK-CAL-0005', CONCAT(p_nm, ':', p_idx), NULL);
  END IF;
  RETURN CONCAT(SUBSTRING(p_t, 1, 2), SUBSTRING(p_t, 4, 2));
END$$

-- YYYY-MM-DD を読んでキーの 8 文字にする。誤りは NULL
DROP FUNCTION IF EXISTS _cal_iso$$
CREATE FUNCTION _cal_iso(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_d INT;
  IF CHAR_LENGTH(p_t) <> 10 OR p_t NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN RETURN NULL; END IF;
  SET v_y = CAST(SUBSTRING(p_t, 1, 4) AS UNSIGNED);
  SET v_m = CAST(SUBSTRING(p_t, 6, 2) AS UNSIGNED);
  SET v_d = CAST(SUBSTRING(p_t, 9, 2) AS UNSIGNED);
  IF v_y < 1 OR v_m < 1 OR v_m > 12 OR v_d < 1 OR v_d > _dx_dim(v_y, v_m) THEN RETURN NULL; END IF;
  RETURN CONCAT(SUBSTRING(p_t, 1, 4), SUBSTRING(p_t, 6, 2), SUBSTRING(p_t, 9, 2));
END$$

-- 定義を読んで検査し、決まった形（base=…;weekly=…;nth=…;yearly=…;holiday=…;dates=…;work=…）の文字列にする
DROP FUNCTION IF EXISTS _cal_normalize$$
CREATE FUNCTION _cal_normalize(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nseg INT;
  DECLARE v_si INT DEFAULT 0;
  DECLARE v_seg TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nm TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_val TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_eq INT;
  DECLARE v_seen TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT ',';
  DECLARE v_nit INT;
  DECLARE v_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_i INT;
  DECLARE v_k TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_base VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT 'none';
  DECLARE v_hol VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT 'none';
  DECLARE v_weekly TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_nth TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_yearly TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_dates TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_work TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_w INT;
  DECLARE v_head TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_b TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  DECLARE v_ka VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_kb VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_key VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_sec TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_n INT;
  DECLARE v_pa TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_pb TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_s = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(p_text, ' ', ''), CHAR(9 USING utf8mb4), ''), CHAR(13 USING utf8mb4), ''), CHAR(10 USING utf8mb4), ''), '　', '');
  SET v_nseg = IF(v_s = '', 0, CHAR_LENGTH(v_s) - CHAR_LENGTH(REPLACE(v_s, ';', '')) + 1);
  seg_loop: WHILE v_si < v_nseg DO
    SET v_si = v_si + 1;
    SET v_seg = _cal_part(v_s, ';', v_si);
    IF v_seg = '' THEN ITERATE seg_loop; END IF;
    SET v_eq = LOCATE('=', v_seg);
    IF v_eq = 0 THEN SET v_nm = v_seg; SET v_val = ''; ELSE SET v_nm = SUBSTRING(v_seg, 1, v_eq - 1); SET v_val = SUBSTRING(v_seg, v_eq + 1); END IF;
    IF v_nm NOT IN ('base', 'weekly', 'nth', 'yearly', 'holiday', 'dates', 'work') THEN DO _dx_invalid_at('HK-CAL-0001', v_nm, NULL); END IF;
    IF LOCATE(CONCAT(',', v_nm, ','), v_seen) > 0 THEN DO _dx_invalid_at('HK-CAL-0001', v_nm, NULL); END IF;
    SET v_seen = CONCAT(v_seen, v_nm, ',');
    IF v_eq = 0 THEN DO _dx_invalid_at('HK-CAL-0002', v_nm, NULL); END IF;
    IF v_nm = 'base' THEN
      IF v_val NOT IN ('none', 'std', 'bank', 'gov') THEN DO _dx_invalid_at('HK-CAL-0003', v_nm, NULL); END IF;
      SET v_base = v_val;
    ELSEIF v_nm = 'holiday' THEN
      IF v_val NOT IN ('jp', 'none') THEN DO _dx_invalid_at('HK-CAL-0003', v_nm, NULL); END IF;
      SET v_hol = v_val;
    ELSE
      SET v_nit = IF(v_val = '', 0, CHAR_LENGTH(v_val) - CHAR_LENGTH(REPLACE(v_val, ',', '')) + 1);
      SET v_i = 0;
      IF v_nm = 'weekly' THEN
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_w = FIND_IN_SET(_cal_part(v_val, ',', v_i), 'mon,tue,wed,thu,fri,sat,sun');
          IF v_w = 0 THEN DO _dx_invalid_at('HK-CAL-0004', CONCAT('weekly:', v_i), NULL); END IF;
          SET v_weekly = _cal_keys_add(v_weekly, CAST(v_w AS CHAR));
        END WHILE;
      ELSEIF v_nm = 'nth' THEN
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_t = _cal_part(v_val, ',', v_i);
          SET v_w = FIND_IN_SET(RIGHT(v_t, 3), 'mon,tue,wed,thu,fri,sat,sun');
          SET v_head = IF(CHAR_LENGTH(v_t) >= 3, LEFT(v_t, CHAR_LENGTH(v_t) - 3), '');
          IF CHAR_LENGTH(v_t) < 3 OR v_w = 0 OR v_head NOT IN ('1', '2', '3', '4', '5', '-1', '-2', '-3', '-4', '-5') THEN
            DO _dx_invalid_at('HK-CAL-0004', CONCAT('nth:', v_i), NULL);
          END IF;
          SET v_nth = _cal_keys_add(v_nth, CONCAT(v_w, LPAD(CAST(v_head AS SIGNED) + 10, 2, '0')));
        END WHILE;
      ELSEIF v_nm = 'yearly' THEN
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_t = _cal_part(v_val, ',', v_i);
          SET v_p = LOCATE('..', v_t);
          IF v_t = '' THEN DO _dx_invalid_at('HK-CAL-0005', CONCAT('yearly:', v_i), NULL); END IF;
          IF v_p = 0 THEN
            SET v_ka = _cal_md(v_t, 'yearly', v_i);
            SET v_kb = v_ka;
          ELSE
            SET v_pa = LEFT(v_t, v_p - 1);
            SET v_pb = SUBSTRING(v_t, v_p + 2);
            IF LOCATE('..', v_pb) > 0 THEN DO _dx_invalid_at('HK-CAL-0005', CONCAT('yearly:', v_i), NULL); END IF;
            SET v_ka = _cal_md(v_pa, 'yearly', v_i);
            SET v_kb = _cal_md(v_pb, 'yearly', v_i);
          END IF;
          SET v_yearly = _cal_keys_add(v_yearly, CONCAT(v_ka, v_kb));
        END WHILE;
      ELSE
        WHILE v_i < v_nit DO
          SET v_i = v_i + 1;
          SET v_t = _cal_part(v_val, ',', v_i);
          SET v_p = LOCATE('..', v_t);
          IF v_t = '' THEN DO _dx_invalid_at('HK-CAL-0006', CONCAT(v_nm, ':', v_i), NULL); END IF;
          IF v_p = 0 THEN
            SET v_ka = _cal_iso(v_t);
            SET v_kb = v_ka;
          ELSE
            SET v_pa = LEFT(v_t, v_p - 1);
            SET v_pb = SUBSTRING(v_t, v_p + 2);
            IF LOCATE('..', v_pb) > 0 THEN DO _dx_invalid_at('HK-CAL-0006', CONCAT(v_nm, ':', v_i), NULL); END IF;
            SET v_ka = _cal_iso(v_pa);
            SET v_kb = _cal_iso(v_pb);
          END IF;
          IF v_ka IS NULL OR v_kb IS NULL OR v_ka > v_kb THEN DO _dx_invalid_at('HK-CAL-0006', CONCAT(v_nm, ':', v_i), NULL); END IF;
          IF v_nm = 'dates' THEN SET v_dates = _cal_keys_add(v_dates, CONCAT(v_ka, v_kb));
          ELSE SET v_work = _cal_keys_add(v_work, CONCAT(v_ka, v_kb));
          END IF;
        END WHILE;
      END IF;
    END IF;
  END WHILE;
  -- 決まった形
  IF LOCATE(',base,', v_seen) > 0 THEN SET v_out = CONCAT(v_out, ';base=', v_base); END IF;
  IF v_weekly <> '' THEN
    SET v_sec = '';
    SET v_n = (CHAR_LENGTH(v_weekly) + 1) DIV 2;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_sec = CONCAT(v_sec, IF(v_i > 0, ',', ''), ELT(CAST(SUBSTRING(v_weekly, v_i * 2 + 1, 1) AS UNSIGNED), 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'));
      SET v_i = v_i + 1;
    END WHILE;
    SET v_out = CONCAT(v_out, ';weekly=', v_sec);
  END IF;
  IF v_nth <> '' THEN
    SET v_sec = '';
    SET v_n = (CHAR_LENGTH(v_nth) + 1) DIV 4;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_key = SUBSTRING(v_nth, v_i * 4 + 1, 3);
      SET v_sec = CONCAT(v_sec, IF(v_i > 0, ',', ''), CAST(SUBSTRING(v_key, 2, 2) AS SIGNED) - 10,
                         ELT(CAST(SUBSTRING(v_key, 1, 1) AS UNSIGNED), 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'));
      SET v_i = v_i + 1;
    END WHILE;
    SET v_out = CONCAT(v_out, ';nth=', v_sec);
  END IF;
  IF v_yearly <> '' THEN
    SET v_sec = '';
    SET v_n = (CHAR_LENGTH(v_yearly) + 1) DIV 9;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_key = SUBSTRING(v_yearly, v_i * 9 + 1, 8);
      SET v_a = CONCAT(SUBSTRING(v_key, 1, 2), '-', SUBSTRING(v_key, 3, 2));
      SET v_b = CONCAT(SUBSTRING(v_key, 5, 2), '-', SUBSTRING(v_key, 7, 2));
      SET v_sec = CONCAT(v_sec, IF(v_i > 0, ',', ''), v_a, IF(v_a = v_b, '', CONCAT('..', v_b)));
      SET v_i = v_i + 1;
    END WHILE;
    SET v_out = CONCAT(v_out, ';yearly=', v_sec);
  END IF;
  IF LOCATE(',holiday,', v_seen) > 0 THEN SET v_out = CONCAT(v_out, ';holiday=', v_hol); END IF;
  SET v_i = 1;
  WHILE v_i <= 2 DO
    SET v_k = IF(v_i = 1, v_dates, v_work);
    IF v_k <> '' THEN
      SET v_sec = '';
      SET v_n = (CHAR_LENGTH(v_k) + 1) DIV 17;
      SET v_w = 0;
      WHILE v_w < v_n DO
        SET v_key = SUBSTRING(v_k, v_w * 17 + 1, 16);
        SET v_a = CONCAT(SUBSTRING(v_key, 1, 4), '-', SUBSTRING(v_key, 5, 2), '-', SUBSTRING(v_key, 7, 2));
        SET v_b = CONCAT(SUBSTRING(v_key, 9, 4), '-', SUBSTRING(v_key, 13, 2), '-', SUBSTRING(v_key, 15, 2));
        SET v_sec = CONCAT(v_sec, IF(v_w > 0, ',', ''), v_a, IF(v_a = v_b, '', CONCAT('..', v_b)));
        SET v_w = v_w + 1;
      END WHILE;
      SET v_out = CONCAT(v_out, ';', IF(v_i = 1, 'dates', 'work'), '=', v_sec);
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN SUBSTRING(v_out, 2);
END$$

-- 決まった形の定義から、名前の節の値を取り出す（無ければ NULL）
DROP FUNCTION IF EXISTS _cal_sec$$
CREATE FUNCTION _cal_sec(p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_nm VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_p INT;
  DECLARE v_r TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_p = LOCATE(CONCAT(';', p_nm, '='), CONCAT(';', p_nc));
  IF v_p = 0 THEN RETURN NULL; END IF;
  SET v_r = SUBSTRING(CONCAT(';', p_nc), v_p + CHAR_LENGTH(p_nm) + 2);
  SET v_p = LOCATE(';', v_r);
  RETURN IF(v_p = 0, v_r, SUBSTRING(v_r, 1, v_p - 1));
END$$

-- 日付（YYYY-MM-DD）が範囲（, 区切りの `日付` か `日付..日付`）の中か
DROP FUNCTION IF EXISTS _cal_in_ranges$$
CREATE FUNCTION _cal_in_ranges(p_ds VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_rs TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_r TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  IF p_rs IS NULL OR p_rs = '' THEN RETURN 0; END IF;
  SET v_n = CHAR_LENGTH(p_rs) - CHAR_LENGTH(REPLACE(p_rs, ',', '')) + 1;
  WHILE v_i < v_n DO
    SET v_i = v_i + 1;
    SET v_r = _cal_part(p_rs, ',', v_i);
    SET v_p = LOCATE('..', v_r);
    IF v_p = 0 THEN
      IF p_ds = v_r THEN RETURN 1; END IF;
    ELSEIF p_ds >= SUBSTRING(v_r, 1, v_p - 1) AND p_ds <= SUBSTRING(v_r, v_p + 2) THEN
      RETURN 1;
    END IF;
  END WHILE;
  RETURN 0;
END$$

-- 休みの理由（営業日なら NULL）。nc は決まった形の定義
DROP FUNCTION IF EXISTS _cal_reason$$
CREATE FUNCTION _cal_reason(p_d DATE, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_ds VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_w INT;
  DECLARE v_base VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_uses INT;
  DECLARE v_h VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_k INT;
  DECLARE v_back INT;
  DECLARE v_it TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nn INT;
  DECLARE v_wn VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_md VARCHAR(5) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  DECLARE v_a VARCHAR(5) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_b VARCHAR(5) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_n INT;
  DECLARE v_i INT;
  DECLARE v_wc VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_ds = DATE_FORMAT(p_d, '%Y-%m-%d');
  SET v_y = YEAR(p_d); SET v_m = MONTH(p_d); SET v_dd = DAY(p_d);
  SET v_base = IFNULL(_cal_sec(p_nc, 'base'), 'none');
  IF _cal_in_ranges(v_ds, _cal_sec(p_nc, 'work')) THEN RETURN NULL; END IF;
  SET v_uses = v_base <> 'none' OR IFNULL(_cal_sec(p_nc, 'holiday'), 'none') = 'jp';
  IF v_uses AND (v_y < 1955 OR v_y > 2099) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0001] 日付が範囲外です';
  END IF;
  SET v_w = (_dx_ord(p_d) - 1) % 7 + 1;
  IF v_base <> 'none' THEN
    IF v_w = 6 THEN RETURN '土曜'; END IF;
    IF v_w = 7 THEN RETURN '日曜'; END IF;
  END IF;
  IF v_uses THEN
    SET v_h = _cal_holiday_name(p_d);
    IF v_h IS NOT NULL THEN RETURN v_h; END IF;
  END IF;
  IF v_base = 'bank' AND ((v_m = 12 AND v_dd = 31) OR (v_m = 1 AND v_dd <= 3)) THEN RETURN '年末年始'; END IF;
  IF v_base = 'gov' AND ((v_m = 12 AND v_dd >= 29) OR (v_m = 1 AND v_dd <= 3)) THEN RETURN '年末年始'; END IF;
  SET v_wc = ELT(v_w, 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun');
  SET v_s = _cal_sec(p_nc, 'weekly');
  IF v_s IS NOT NULL AND LOCATE(CONCAT(',', v_wc, ','), CONCAT(',', v_s, ',')) > 0 THEN RETURN '毎週'; END IF;
  SET v_s = _cal_sec(p_nc, 'nth');
  IF v_s IS NOT NULL THEN
    SET v_k = (v_dd - 1) DIV 7 + 1;
    SET v_back = (_dx_dim(v_y, v_m) - v_dd) DIV 7 + 1;
    SET v_n = CHAR_LENGTH(v_s) - CHAR_LENGTH(REPLACE(v_s, ',', '')) + 1;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_i = v_i + 1;
      SET v_it = _cal_part(v_s, ',', v_i);
      SET v_nn = CAST(LEFT(v_it, CHAR_LENGTH(v_it) - 3) AS SIGNED);
      SET v_wn = RIGHT(v_it, 3);
      IF v_wn = v_wc AND (v_k = v_nn OR v_back = -v_nn) THEN
        IF v_nn > 0 THEN RETURN CONCAT('第', v_nn, SUBSTRING('月火水木金土日', v_w, 1), '曜'); END IF;
        IF v_nn = -1 THEN RETURN CONCAT('最終', SUBSTRING('月火水木金土日', v_w, 1), '曜'); END IF;
        RETURN CONCAT('後ろから第', -v_nn, SUBSTRING('月火水木金土日', v_w, 1), '曜');
      END IF;
    END WHILE;
  END IF;
  SET v_s = _cal_sec(p_nc, 'yearly');
  IF v_s IS NOT NULL THEN
    SET v_md = DATE_FORMAT(p_d, '%m-%d');
    SET v_n = CHAR_LENGTH(v_s) - CHAR_LENGTH(REPLACE(v_s, ',', '')) + 1;
    SET v_i = 0;
    WHILE v_i < v_n DO
      SET v_i = v_i + 1;
      SET v_it = _cal_part(v_s, ',', v_i);
      SET v_p = LOCATE('..', v_it);
      SET v_a = IF(v_p = 0, v_it, SUBSTRING(v_it, 1, v_p - 1));
      SET v_b = IF(v_p = 0, v_it, SUBSTRING(v_it, v_p + 2));
      IF (v_a <= v_b AND v_md >= v_a AND v_md <= v_b) OR (v_a > v_b AND (v_md >= v_a OR v_md <= v_b)) THEN
        RETURN '毎年';
      END IF;
    END WHILE;
  END IF;
  IF _cal_in_ranges(v_ds, _cal_sec(p_nc, 'dates')) THEN RETURN '指定日'; END IF;
  RETURN NULL;
END$$

-- 通日 c の次（direction=1）か前（-1）の営業日の通日。3,700 日探して無ければ RANGE
DROP FUNCTION IF EXISTS _cal_step_o$$
CREATE FUNCTION _cal_step_o(p_c INT, p_direction INT, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_c INT;
  DECLARE v_i INT DEFAULT 0;
  SET v_c = p_c;
  WHILE v_i < 3700 DO
    SET v_i = v_i + 1;
    SET v_c = v_c + p_direction;
    IF v_c < 1 OR v_c > 3652059 THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
    END IF;
    IF _cal_reason(FROM_DAYS(v_c + 365), p_nc) IS NULL THEN RETURN v_c; END IF;
  END WHILE;
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CAL-0010] 日付が範囲外です';
  RETURN NULL;
END$$

DROP FUNCTION IF EXISTS _cal_step$$
CREATE FUNCTION _cal_step(p_d DATE, p_direction INT, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN FROM_DAYS(_cal_step_o(_dx_ord(p_d), p_direction, p_nc) + 365);
END$$

-- 月の n 番目の営業日（k 負なら後ろから）。無ければ INVALID
DROP FUNCTION IF EXISTS _cal_nth_bd$$
CREATE FUNCTION _cal_nth_bd(p_y INT, p_m INT, p_k INT, p_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_first INT;
  DECLARE v_dm INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_c INT DEFAULT 0;
  DECLARE v_d DATE;
  IF p_k = 0 THEN DO _dx_invalid_at('HK-DATE-0010', NULL, NULL); END IF;
  DO _dx_need_month(p_m);
  DO _dx_need_year(p_y);
  SET v_first = _dx_to_ord(p_y, p_m, 1);
  SET v_dm = _dx_dim(p_y, p_m);
  WHILE v_i < v_dm DO
    SET v_d = FROM_DAYS(IF(p_k > 0, v_first + v_i, v_first + (v_dm - 1 - v_i)) + 365);
    IF _cal_reason(v_d, p_nc) IS NULL THEN
      SET v_c = v_c + 1;
      IF v_c = ABS(p_k) THEN RETURN v_d; END IF;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  DO _dx_invalid_at('HK-DATE-0012', NULL, NULL);
  RETURN NULL;
END$$

DROP FUNCTION IF EXISTS _cal_hm$$
CREATE FUNCTION _cal_hm(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_allow24 INT, p_code VARCHAR(12) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_h INT;
  DECLARE v_mi INT;
  IF CHAR_LENGTH(p_t) <> 5 OR p_t NOT REGEXP '^[0-9]{2}:[0-9]{2}$' THEN DO _dx_invalid_at(p_code, NULL, NULL); END IF;
  SET v_h = CAST(SUBSTRING(p_t, 1, 2) AS UNSIGNED);
  SET v_mi = CAST(SUBSTRING(p_t, 4, 2) AS UNSIGNED);
  IF v_mi > 59 OR v_h > 24 OR (v_h = 24 AND (v_mi <> 0 OR NOT p_allow24)) THEN DO _dx_invalid_at(p_code, NULL, NULL); END IF;
  RETURN v_h * 60 + v_mi;
END$$

-- 営業時間の定義 `09:00-12:00,13:00-18:00` → '開始分-終了分,…'。誤りは INVALID
DROP FUNCTION IF EXISTS _cal_hours$$
CREATE FUNCTION _cal_hours(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_part TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_last INT DEFAULT -1;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_n INT;
  DECLARE v_i INT DEFAULT 0;
  IF p_text = '' THEN DO _dx_invalid_at('HK-CAL-0007', NULL, NULL); END IF;
  SET v_n = CHAR_LENGTH(p_text) - CHAR_LENGTH(REPLACE(p_text, ',', '')) + 1;
  WHILE v_i < v_n DO
    SET v_i = v_i + 1;
    SET v_part = _cal_part(p_text, ',', v_i);
    IF CHAR_LENGTH(v_part) <> 11 OR SUBSTRING(v_part, 6, 1) <> '-' THEN DO _dx_invalid_at('HK-CAL-0007', NULL, NULL); END IF;
    SET v_a = _cal_hm(SUBSTRING(v_part, 1, 5), 0, 'HK-CAL-0007');
    SET v_b = _cal_hm(SUBSTRING(v_part, 7, 5), 1, 'HK-CAL-0007');
    IF v_a >= v_b OR (v_last >= 0 AND v_a < v_last) THEN DO _dx_invalid_at('HK-CAL-0007', NULL, NULL); END IF;
    SET v_last = v_b;
    SET v_out = CONCAT(v_out, IF(v_out = '', '', ','), v_a, '-', v_b);
  END WHILE;
  RETURN v_out;
END$$

-- 日時 `YYYY-MM-DD HH:MM` を読む。戻りは 通日 * 10000 + 0 時からの分（形の誤りは INVALID）
DROP FUNCTION IF EXISTS _cal_dt$$
CREATE FUNCTION _cal_dt(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_iso VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF CHAR_LENGTH(p_s) <> 16 OR SUBSTRING(p_s, 11, 1) <> ' ' THEN DO _dx_invalid_at('HK-CAL-0008', NULL, NULL); END IF;
  SET v_iso = _cal_iso(SUBSTRING(p_s, 1, 10));
  IF v_iso IS NULL THEN
    -- 形の誤りと、存在しない日付で番号が分かれる（手本の parse_iso と同じ）
    IF SUBSTRING(p_s, 1, 10) NOT REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN DO _dx_invalid('HK-CALC-0001', NULL); END IF;
    DO _dx_invalid('HK-COM-0002', NULL);
  END IF;
  RETURN _dx_to_ord(CAST(SUBSTRING(v_iso, 1, 4) AS UNSIGNED), CAST(SUBSTRING(v_iso, 5, 2) AS UNSIGNED), CAST(SUBSTRING(v_iso, 7, 2) AS UNSIGNED)) * 10000
         + _cal_hm(SUBSTRING(p_s, 12, 5), 0, 'HK-CAL-0008');
END$$

-- ---- 公開 ----

-- 定義を検査して決まった形に並べ直す。誤りは INVALID@場所
DROP FUNCTION IF EXISTS dates_calendar_normalize$$
CREATE FUNCTION dates_calendar_normalize(p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_normalize(p_calendar);
END$$

DROP FUNCTION IF EXISTS dates_calendar_is_business_day$$
CREATE FUNCTION dates_calendar_is_business_day(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  SET v_x = _dx_ord(p_date);
  RETURN _cal_reason(p_date, v_nc) IS NULL;
END$$

-- 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら NULL
DROP FUNCTION IF EXISTS dates_calendar_closed_reason$$
CREATE FUNCTION dates_calendar_closed_reason(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  SET v_x = _dx_ord(p_date);
  RETURN _cal_reason(p_date, v_nc);
END$$

DROP FUNCTION IF EXISTS dates_calendar_next_business_day$$
CREATE FUNCTION dates_calendar_next_business_day(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_step(p_date, 1, v_nc);
END$$

DROP FUNCTION IF EXISTS dates_calendar_prev_business_day$$
CREATE FUNCTION dates_calendar_prev_business_day(p_date DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_date IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_step(p_date, -1, v_nc);
END$$

-- n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）
DROP FUNCTION IF EXISTS dates_calendar_add_business_days$$
CREATE FUNCTION dates_calendar_add_business_days(p_date DATE, p_n INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_c INT;
  DECLARE v_i BIGINT DEFAULT 0;
  DECLARE v_cnt BIGINT;
  IF p_date IS NULL OR p_n IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  SET v_c = _dx_ord(p_date);
  SET v_cnt = ABS(CAST(p_n AS SIGNED));
  WHILE v_i < v_cnt DO
    SET v_c = _cal_step_o(v_c, IF(p_n >= 0, 1, -1), v_nc);
    SET v_i = v_i + 1;
  END WHILE;
  RETURN FROM_DAYS(v_c + 365);
END$$

-- 寄せ方 mode: 0 寄せない・1 翌営業日・2 前営業日・3 翌（月をまたぐなら前）・4 前（月をまたぐなら翌）
DROP FUNCTION IF EXISTS dates_calendar_adjust$$
CREATE FUNCTION dates_calendar_adjust(p_date DATE, p_mode INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_f DATE;
  DECLARE v_x INT;
  IF p_date IS NULL OR p_mode IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  IF p_mode NOT IN (0, 1, 2, 3, 4) THEN DO _dx_invalid_at('HK-COM-0001', NULL, NULL); END IF;
  SET v_nc = _cal_normalize(p_calendar);
  IF p_mode = 0 OR _cal_reason(p_date, v_nc) IS NULL THEN RETURN p_date; END IF;
  IF p_mode = 1 THEN RETURN _cal_step(p_date, 1, v_nc); END IF;
  IF p_mode = 2 THEN RETURN _cal_step(p_date, -1, v_nc); END IF;
  IF p_mode = 3 THEN
    SET v_f = _cal_step(p_date, 1, v_nc);
    IF YEAR(v_f) = YEAR(p_date) AND MONTH(v_f) = MONTH(p_date) THEN RETURN v_f; END IF;
    RETURN _cal_step(p_date, -1, v_nc);
  END IF;
  SET v_f = _cal_step(p_date, -1, v_nc);
  IF YEAR(v_f) = YEAR(p_date) AND MONTH(v_f) = MONTH(p_date) THEN RETURN v_f; END IF;
  RETURN _cal_step(p_date, 1, v_nc);
END$$

-- 両端を含む営業日数。from が後なら負
DROP FUNCTION IF EXISTS dates_calendar_count_business_days$$
CREATE FUNCTION dates_calendar_count_business_days(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_sign INT DEFAULT 1;
  DECLARE v_c INT;
  DECLARE v_k INT DEFAULT 0;
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_a = _dx_ord(p_from);
  SET v_b = _dx_ord(p_to);
  SET v_nc = _cal_normalize(p_calendar);
  IF v_a > v_b THEN SET v_c = v_a; SET v_a = v_b; SET v_b = v_c; SET v_sign = -1; END IF;
  SET v_c = v_a;
  WHILE v_c <= v_b DO
    IF _cal_reason(FROM_DAYS(v_c + 365), v_nc) IS NULL THEN SET v_k = v_k + 1; END IF;
    SET v_c = v_c + 1;
  END WHILE;
  RETURN v_k * v_sign;
END$$

-- 営業日の一覧・休みの日と理由の表（p_closed=0 営業日 / 1 休みの日）。p_json=1 なら JSON、0 なら 文字列
DROP FUNCTION IF EXISTS _cal_list$$
CREATE FUNCTION _cal_list(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_closed INT, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT;
  DECLARE v_b INT;
  DECLARE v_c INT;
  DECLARE v_k INT DEFAULT 0;
  DECLARE v_r VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_d VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_item TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_a = _dx_ord(p_from);
  SET v_b = _dx_ord(p_to);
  SET v_nc = _cal_normalize(p_calendar);
  SET v_c = v_a;
  WHILE v_c <= v_b DO
    SET v_d = CAST(FROM_DAYS(v_c + 365) AS CHAR);
    SET v_r = _cal_reason(FROM_DAYS(v_c + 365), v_nc);
    IF (p_closed = 0 AND v_r IS NULL) OR (p_closed = 1 AND v_r IS NOT NULL) THEN
      SET v_k = v_k + 1;
      IF v_k > 3700 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-CALC-0009] 日付が範囲外です';
      END IF;
      IF p_closed = 0 THEN
        SET v_item = IF(p_json = 1, CONCAT('"', v_d, '"'), v_d);
      ELSE
        SET v_item = IF(p_json = 1, CONCAT('{"day":"', v_d, '","reason":"', v_r, '"}'), CONCAT(v_d, '|', v_r));
      END IF;
      SET v_out = CONCAT(v_out, IF(v_k > 1, IF(p_json = 1, ',', ';'), ''), v_item);
    END IF;
    SET v_c = v_c + 1;
  END WHILE;
  IF p_closed = 0 AND p_json = 0 THEN SET v_out = REPLACE(v_out, ';', '|'); END IF;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_calendar_list_business_days$$
CREATE FUNCTION dates_calendar_list_business_days(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_cal_list(p_from, p_to, p_calendar, 0, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calendar_list_business_days_text$$
CREATE FUNCTION dates_calendar_list_business_days_text(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_list(p_from, p_to, p_calendar, 0, 0);
END$$

-- 休みの日と理由の表
DROP FUNCTION IF EXISTS dates_calendar_list_closed_days$$
CREATE FUNCTION dates_calendar_list_closed_days(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_cal_list(p_from, p_to, p_calendar, 1, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_calendar_list_closed_days_text$$
CREATE FUNCTION dates_calendar_list_closed_days_text(p_from DATE, p_to DATE, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_from IS NULL OR p_to IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_list(p_from, p_to, p_calendar, 1, 0);
END$$

DROP FUNCTION IF EXISTS dates_calendar_business_days_in_month$$
CREATE FUNCTION dates_calendar_business_days_in_month(p_year INT, p_month INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_first INT;
  DECLARE v_i INT DEFAULT 0;
  DECLARE v_dm INT;
  DECLARE v_k INT DEFAULT 0;
  IF p_year IS NULL OR p_month IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  DO _dx_need_month(p_month);
  DO _dx_need_year(p_year);
  SET v_first = _dx_to_ord(p_year, p_month, 1);
  SET v_dm = _dx_dim(p_year, p_month);
  WHILE v_i < v_dm DO
    IF _cal_reason(FROM_DAYS(v_first + v_i + 365), v_nc) IS NULL THEN SET v_k = v_k + 1; END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN v_k;
END$$

-- 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID
DROP FUNCTION IF EXISTS dates_calendar_nth_business_day$$
CREATE FUNCTION dates_calendar_nth_business_day(p_year INT, p_month INT, p_n INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_year IS NULL OR p_month IS NULL OR p_n IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_nth_bd(p_year, p_month, p_n, v_nc);
END$$

DROP FUNCTION IF EXISTS dates_calendar_last_business_day$$
CREATE FUNCTION dates_calendar_last_business_day(p_year INT, p_month INT, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_year IS NULL OR p_month IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_nc = _cal_normalize(p_calendar);
  RETURN _cal_nth_bd(p_year, p_month, -1, v_nc);
END$$

-- 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形
DROP FUNCTION IF EXISTS dates_calendar_add_business_minutes$$
CREATE FUNCTION dates_calendar_add_business_minutes(p_datetime TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_minutes INT, p_hours TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_dt BIGINT;
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_ph TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_np INT;
  DECLARE v_pi INT;
  DECLARE v_pr VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_day INT;
  DECLARE v_t INT;
  DECLARE v_rem BIGINT;
  DECLARE v_s INT;
  DECLARE v_e INT;
  DECLARE v_st INT;
  DECLARE v_mm INT;
  IF p_datetime IS NULL OR p_minutes IS NULL OR p_hours IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_dt = _cal_dt(p_datetime);
  IF p_minutes < 0 THEN DO _dx_invalid_at('HK-CAL-0009', NULL, NULL); END IF;
  SET v_ph = _cal_hours(p_hours);
  SET v_nc = _cal_normalize(p_calendar);
  SET v_np = CHAR_LENGTH(v_ph) - CHAR_LENGTH(REPLACE(v_ph, ',', '')) + 1;
  SET v_day = v_dt DIV 10000;
  SET v_t = v_dt % 10000;
  SET v_rem = p_minutes;
  IF _cal_reason(FROM_DAYS(v_day + 365), v_nc) IS NOT NULL THEN
    SET v_day = _cal_step_o(v_day, 1, v_nc);
    SET v_t = 0;
  END IF;
  main: LOOP
    SET v_pi = 0;
    WHILE v_pi < v_np DO
      SET v_pi = v_pi + 1;
      SET v_pr = _cal_part(v_ph, ',', v_pi);
      SET v_s = CAST(SUBSTRING_INDEX(v_pr, '-', 1) AS SIGNED);
      SET v_e = CAST(SUBSTRING_INDEX(v_pr, '-', -1) AS SIGNED);
      IF v_e > v_t THEN
        SET v_st = GREATEST(v_s, v_t);
        IF v_rem <= v_e - v_st THEN
          SET v_mm = v_st + v_rem;
          IF v_mm >= 1440 THEN
            SET v_day = v_day + 1;
            SET v_mm = v_mm - 1440;
            IF v_day > 3652059 THEN
              SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0002] 日付が範囲外です';
            END IF;
          END IF;
          RETURN CONCAT(CAST(FROM_DAYS(v_day + 365) AS CHAR), ' ', LPAD(v_mm DIV 60, 2, '0'), ':', LPAD(v_mm % 60, 2, '0'));
        END IF;
        SET v_rem = v_rem - (v_e - v_st);
      END IF;
    END WHILE;
    SET v_day = _cal_step_o(v_day, 1, v_nc);
    SET v_t = 0;
  END LOOP;
END$$

-- 2 つの日時の間の営業時間（分）。from が後なら負
DROP FUNCTION IF EXISTS dates_calendar_business_minutes_between$$
CREATE FUNCTION dates_calendar_business_minutes_between(p_from TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_to TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_hours TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_calendar TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_fa BIGINT;
  DECLARE v_fb BIGINT;
  DECLARE v_ph TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_nc TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_np INT;
  DECLARE v_pi INT;
  DECLARE v_pr VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a BIGINT;
  DECLARE v_b BIGINT;
  DECLARE v_sign INT DEFAULT 1;
  DECLARE v_n BIGINT;
  DECLARE v_lo INT;
  DECLARE v_hi INT;
  DECLARE v_total INT DEFAULT 0;
  IF p_from IS NULL OR p_to IS NULL OR p_hours IS NULL OR p_calendar IS NULL THEN RETURN NULL; END IF;
  SET v_fa = _cal_dt(p_from);
  SET v_fb = _cal_dt(p_to);
  SET v_ph = _cal_hours(p_hours);
  SET v_nc = _cal_normalize(p_calendar);
  SET v_np = CHAR_LENGTH(v_ph) - CHAR_LENGTH(REPLACE(v_ph, ',', '')) + 1;
  IF v_fa > v_fb THEN SET v_a = v_fb; SET v_b = v_fa; SET v_sign = -1; ELSE SET v_a = v_fa; SET v_b = v_fb; END IF;
  SET v_n = v_a DIV 10000;
  WHILE v_n <= v_b DIV 10000 DO
    IF _cal_reason(FROM_DAYS(v_n + 365), v_nc) IS NULL THEN
      SET v_lo = IF(v_n = v_a DIV 10000, v_a % 10000, 0);
      SET v_hi = IF(v_n = v_b DIV 10000, v_b % 10000, 1440);
      SET v_pi = 0;
      WHILE v_pi < v_np DO
        SET v_pi = v_pi + 1;
        SET v_pr = _cal_part(v_ph, ',', v_pi);
        SET v_total = v_total + GREATEST(0, LEAST(CAST(SUBSTRING_INDEX(v_pr, '-', -1) AS SIGNED), v_hi) - GREATEST(CAST(SUBSTRING_INDEX(v_pr, '-', 1) AS SIGNED), v_lo));
      END WHILE;
    END IF;
    SET v_n = v_n + 1;
  END WHILE;
  RETURN v_total * v_sign;
END$$

-- ---- 祝日の一覧 ----

-- 祝日の表の from〜to の行（日付|名前）。p_json=1 なら JSON、0 なら 文字列
DROP FUNCTION IF EXISTS _cal_hol_rows$$
CREATE FUNCTION _cal_hol_rows(p_from DATE, p_to DATE, p_json INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_done INT DEFAULT 0;
  DECLARE v_d DATE;
  DECLARE v_nm VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_k INT DEFAULT 0;
  DECLARE v_out LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE cur CURSOR FOR SELECT h.hday, h.hname FROM hikarikit.calendar_holiday h WHERE h.hday BETWEEN p_from AND p_to ORDER BY h.hday;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
  OPEN cur;
  rd: LOOP
    FETCH cur INTO v_d, v_nm;
    IF v_done = 1 THEN LEAVE rd; END IF;
    SET v_k = v_k + 1;
    SET v_out = CONCAT(v_out, IF(v_k > 1, IF(p_json = 1, ',', ';'), ''),
                       IF(p_json = 1, CONCAT('{"day":"', CAST(v_d AS CHAR), '","name":"', v_nm, '"}'), CONCAT(CAST(v_d AS CHAR), '|', v_nm)));
  END LOOP;
  CLOSE cur;
  RETURN IF(p_json = 1, CONCAT('[', v_out, ']'), v_out);
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_year$$
CREATE FUNCTION dates_holidays_list_year(p_year INT) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL THEN RETURN NULL; END IF;
  IF p_year < 1955 OR p_year > 2099 THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  RETURN CAST(_cal_hol_rows(_dx_mk(p_year, 1, 1), _dx_mk(p_year, 12, 31), 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_year_text$$
CREATE FUNCTION dates_holidays_list_year_text(p_year INT) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_year IS NULL THEN RETURN NULL; END IF;
  IF p_year < 1955 OR p_year > 2099 THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  RETURN _cal_hol_rows(_dx_mk(p_year, 1, 1), _dx_mk(p_year, 12, 31), 0);
END$$

-- 祝日の一覧（from〜to）の検査。年が 1955〜2099 の外・3,700 個を超える場合は RANGE
DROP FUNCTION IF EXISTS _cal_hol_check$$
CREATE FUNCTION _cal_hol_check(p_from DATE, p_to DATE) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  SET v_x = _dx_ord(p_from);
  SET v_x = _dx_ord(p_to);
  IF YEAR(p_from) < 1955 OR YEAR(p_from) > 2099 OR YEAR(p_to) < 1955 OR YEAR(p_to) > 2099 THEN
    DO _dx_range('HK-DATE-0001', NULL);
  END IF;
  IF (SELECT COUNT(*) FROM hikarikit.calendar_holiday h WHERE h.hday BETWEEN p_from AND p_to) > 3700 THEN
    DO _dx_range('HK-CALC-0009', NULL);
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_range$$
CREATE FUNCTION dates_holidays_list_range(p_from DATE, p_to DATE) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _cal_hol_check(p_from, p_to);
  RETURN CAST(_cal_hol_rows(p_from, p_to, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_holidays_list_range_text$$
CREATE FUNCTION dates_holidays_list_range_text(p_from DATE, p_to DATE) RETURNS LONGTEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  IF p_from IS NULL OR p_to IS NULL THEN RETURN NULL; END IF;
  SET v_x = _cal_hol_check(p_from, p_to);
  RETURN _cal_hol_rows(p_from, p_to, 0);
END$$

-- その日より後の最初の祝日（1 行）。2099 年を超えるなら RANGE
DROP FUNCTION IF EXISTS _cal_next_holiday$$
CREATE FUNCTION _cal_next_holiday(p_d DATE, p_json INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  DECLARE v_h DATE;
  DECLARE v_nm VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_x = _dx_ord(p_d);
  IF YEAR(p_d) < 1955 OR YEAR(p_d) > 2099 THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  SET v_h = (SELECT MIN(h.hday) FROM hikarikit.calendar_holiday h WHERE h.hday > p_d);
  IF v_h IS NULL THEN DO _dx_range('HK-DATE-0001', NULL); END IF;
  SET v_nm = (SELECT h.hname FROM hikarikit.calendar_holiday h WHERE h.hday = v_h);
  IF p_json = 1 THEN
    RETURN CONCAT('[{"day":"', CAST(v_h AS CHAR), '","name":"', v_nm, '"}]');
  END IF;
  RETURN CONCAT(CAST(v_h AS CHAR), '|', v_nm);
END$$

DROP FUNCTION IF EXISTS dates_holidays_next_holiday$$
CREATE FUNCTION dates_holidays_next_holiday(p_date DATE) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_cal_next_holiday(p_date, 1) AS JSON);
END$$

DROP FUNCTION IF EXISTS dates_holidays_next_holiday_text$$
CREATE FUNCTION dates_holidays_next_holiday_text(p_date DATE) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_date IS NULL THEN RETURN NULL; END IF;
  RETURN _cal_next_holiday(p_date, 0);
END$$

DELIMITER ;
