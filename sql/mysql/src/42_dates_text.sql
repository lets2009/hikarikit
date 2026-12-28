-- JP Hikari Kit SQL 版（MySQL）: 日付の読み書きモジュール（dates_text: いろいろな書き方の日付・年月を読む／Excel の表示形式で書く／期間・年月を文字にする）
-- 手本は PostgreSQL 版（sql/postgres/src/）。エラーは SIGNAL SQLSTATE '45000'（RANGE / INVALID / PARSE。カレンダー定義の誤りは INVALID@場所）。
-- 引数の省略はできない（全引数を渡す）。一覧・表を返すものは JSON を返す関数と、_text（| と ; でつないだ文字列）の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部 ----
-- 依存: dates_calc（41_dates_calc.sql）が作る内部関数 _dx_* だけを使う。

-- 全角の記号・英数（U+FF01〜U+FF5E）を半角にする
DROP FUNCTION IF EXISTS _tx_norm$$
CREATE FUNCTION _tx_norm(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_full VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '！＂＃＄％＆＇（）＊＋，－．／０１２３４５６７８９：；＜＝＞？＠ＡＢＣＤＥＦＧＨＩＪＫＬＭＮＯＰＱＲＳＴＵＶＷＸＹＺ［＼］＾＿｀ａｂｃｄｅｆｇｈｉｊｋｌｍｎｏｐｑｒｓｔｕｖｗｘｙｚ｛｜｝～';
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_p INT;
  SET v_n = CHAR_LENGTH(p_s);
  WHILE v_i <= v_n DO
    SET v_c = SUBSTRING(p_s, v_i, 1);
    SET v_p = LOCATE(v_c, v_full);
    IF v_p > 0 THEN
      SET v_out = CONCAT(v_out, CHAR(32 + v_p USING utf8mb4));
    ELSE
      SET v_out = CONCAT(v_out, v_c);
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN v_out;
END$$

-- 空白（半角・タブ・改行・全角）
DROP FUNCTION IF EXISTS _tx_ws$$
CREATE FUNCTION _tx_ws() RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN CONCAT(' ', CHAR(9 USING utf8mb4), CHAR(13 USING utf8mb4), CHAR(10 USING utf8mb4), '　');
END$$

DROP FUNCTION IF EXISTS _tx_strip$$
CREATE FUNCTION _tx_strip(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_ws VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a INT DEFAULT 1;
  DECLARE v_b INT;
  SET v_ws = _tx_ws();
  SET v_b = CHAR_LENGTH(p_s);
  WHILE v_a <= v_b AND LOCATE(SUBSTRING(p_s, v_a, 1), v_ws) > 0 DO SET v_a = v_a + 1; END WHILE;
  WHILE v_b >= v_a AND LOCATE(SUBSTRING(p_s, v_b, 1), v_ws) > 0 DO SET v_b = v_b - 1; END WHILE;
  RETURN SUBSTRING(p_s, v_a, v_b - v_a + 1);
END$$

-- 区切りで分けた k 番目（1 始まり。無ければ ''）。区切りは 1 文字
DROP FUNCTION IF EXISTS _tx_part$$
CREATE FUNCTION _tx_part(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_sep VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_k INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_k > CHAR_LENGTH(p_s) - CHAR_LENGTH(REPLACE(p_s, p_sep, '')) + 1 THEN RETURN ''; END IF;
  RETURN SUBSTRING_INDEX(SUBSTRING_INDEX(p_s, p_sep, p_k), p_sep, -1);
END$$

-- 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0
DROP FUNCTION IF EXISTS _tx_weekday_token$$
CREATE FUNCTION _tx_weekday_token(p_tok TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_low TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_n INT;
  SET v_n = CHAR_LENGTH(p_tok);
  SET v_low = LOWER(p_tok);
  IF v_n = 1 AND LOCATE(p_tok, '月火水木金土日') > 0 THEN
    RETURN LOCATE(p_tok, '月火水木金土日');
  END IF;
  IF v_n = 3 AND LOCATE(SUBSTRING(p_tok, 1, 1), '月火水木金土日') > 0 AND SUBSTRING(p_tok, 2) = '曜日' THEN
    RETURN LOCATE(SUBSTRING(p_tok, 1, 1), '月火水木金土日');
  END IF;
  WHILE v_i <= 7 DO
    IF v_low = ELT(v_i, 'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun')
       OR v_low = ELT(v_i, 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday') THEN
      RETURN v_i;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN 0;
END$$

-- 数字か漢数字の 1 文字か
DROP FUNCTION IF EXISTS _tx_is_numch$$
CREATE FUNCTION _tx_is_numch(p_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_c IS NULL OR p_c = '' THEN RETURN 0; END IF;
  RETURN (p_c >= '0' AND p_c <= '9') OR LOCATE(p_c, '〇一二三四五六七八九十百千') > 0;
END$$

-- 語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE
DROP FUNCTION IF EXISTS _tx_squeeze$$
CREATE FUNCTION _tx_squeeze(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_ws VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_j INT;
  DECLARE v_n INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_a VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_b VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_ws = _tx_ws();
  SET v_n = CHAR_LENGTH(p_s);
  WHILE v_i <= v_n DO
    SET v_c = SUBSTRING(p_s, v_i, 1);
    IF LOCATE(v_c, v_ws) > 0 THEN
      IF v_i > 1 AND v_i < v_n THEN
        SET v_a = SUBSTRING(p_s, v_i - 1, 1);
        SET v_j = v_i + 1;
        WHILE v_j <= v_n AND LOCATE(SUBSTRING(p_s, v_j, 1), v_ws) > 0 DO SET v_j = v_j + 1; END WHILE;
        SET v_b = IF(v_j <= v_n, SUBSTRING(p_s, v_j, 1), '');
        IF _tx_is_numch(v_a) AND v_b <> '' AND _tx_is_numch(v_b) THEN
          SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
        END IF;
      END IF;
    ELSE
      SET v_out = CONCAT(v_out, v_c);
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  RETURN v_out;
END$$

-- 漢数字の並びの値。戻りは '値|形'（形は p<文字数> か l<千があるか 0/1>）。読めなければ ''
DROP FUNCTION IF EXISTS _tx_kanji_value$$
CREATE FUNCTION _tx_kanji_value(p_tok TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_v BIGINT DEFAULT 0;
  DECLARE v_pos INT DEFAULT 1;
  DECLARE v_total BIGINT DEFAULT 0;
  DECLARE v_sen INT DEFAULT 0;
  DECLARE v_n INT;
  DECLARE v_k INT;
  DECLARE v_u VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_n = CHAR_LENGTH(p_tok);
  WHILE v_i <= v_n DO
    SET v_k = LOCATE(SUBSTRING(p_tok, v_i, 1), '〇一二三四五六七八九');
    IF v_k = 0 THEN SET v_v = -1; SET v_i = v_n + 1;
    ELSE SET v_v = LEAST(v_v * 10 + v_k - 1, 1000000); SET v_i = v_i + 1;
    END IF;
  END WHILE;
  IF v_v >= 0 AND v_n > 0 THEN RETURN CONCAT(v_v, '|p', v_n); END IF;
  SET v_i = 1;
  WHILE v_i <= 3 DO
    SET v_u = ELT(v_i, '千', '百', '十');
    IF v_pos + 1 <= v_n AND LOCATE(SUBSTRING(p_tok, v_pos, 1), '一二三四五六七八九') > 0 AND SUBSTRING(p_tok, v_pos + 1, 1) = v_u THEN
      SET v_total = v_total + (LOCATE(SUBSTRING(p_tok, v_pos, 1), '〇一二三四五六七八九') - 1) * ELT(v_i, 1000, 100, 10);
      SET v_pos = v_pos + 2;
      IF v_i = 1 THEN SET v_sen = 1; END IF;
    ELSEIF v_pos <= v_n AND SUBSTRING(p_tok, v_pos, 1) = v_u THEN
      SET v_total = v_total + ELT(v_i, 1000, 100, 10);
      SET v_pos = v_pos + 1;
      IF v_i = 1 THEN SET v_sen = 1; END IF;
    END IF;
    SET v_i = v_i + 1;
  END WHILE;
  IF v_pos <= v_n AND LOCATE(SUBSTRING(p_tok, v_pos, 1), '一二三四五六七八九') > 0 THEN
    SET v_total = v_total + LOCATE(SUBSTRING(p_tok, v_pos, 1), '〇一二三四五六七八九') - 1;
    SET v_pos = v_pos + 1;
  END IF;
  IF v_pos <> v_n + 1 THEN RETURN ''; END IF;
  RETURN CONCAT(v_total, '|l', v_sen);
END$$

-- 位置 i（1 始まり）から数を読む。戻りは '種類|値|形|次の位置'（種類 a=半角数字 k=漢数字）。数でなければ ''。漢数字の文法違反は PARSE
DROP FUNCTION IF EXISTS _tx_read_num$$
CREATE FUNCTION _tx_read_num(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_i INT) RETURNS VARCHAR(60) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_n INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_j INT;
  DECLARE v_r VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_ds VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  SET v_n = CHAR_LENGTH(p_s);
  IF p_i > v_n THEN RETURN ''; END IF;
  SET v_c = SUBSTRING(p_s, p_i, 1);
  IF v_c >= '0' AND v_c <= '9' THEN
    SET v_j = p_i;
    WHILE v_j <= v_n AND SUBSTRING(p_s, v_j, 1) >= '0' AND SUBSTRING(p_s, v_j, 1) <= '9' DO SET v_j = v_j + 1; END WHILE;
    SET v_ds = SUBSTRING(p_s, p_i, v_j - p_i);
    RETURN CONCAT('a|', IF(CHAR_LENGTH(v_ds) <= 4, CAST(v_ds AS UNSIGNED), 0), '|', CHAR_LENGTH(v_ds), '|', v_j);
  END IF;
  IF LOCATE(v_c, '〇一二三四五六七八九十百千') > 0 THEN
    SET v_j = p_i;
    WHILE v_j <= v_n AND LOCATE(SUBSTRING(p_s, v_j, 1), '〇一二三四五六七八九十百千') > 0 DO SET v_j = v_j + 1; END WHILE;
    SET v_r = _tx_kanji_value(SUBSTRING(p_s, p_i, v_j - p_i));
    IF v_r = '' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
    END IF;
    RETURN CONCAT('k|', v_r, '|', v_j);
  END IF;
  RETURN '';
END$$

-- 日付（with_day = 1）か年月（0）を読んで、'YYYY-MM-DD' か 'YYYY-MM' にする
DROP FUNCTION IF EXISTS _tx_parse$$
CREATE FUNCTION _tx_parse(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_with_day INT) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_wd INT DEFAULT 0;
  DECLARE v_n INT;
  DECLARE v_i INT;
  DECLARE v_k INT;
  DECLARE v_era INT DEFAULT 0;
  DECLARE v_yv BIGINT;
  DECLARE v_mv BIGINT;
  DECLARE v_dv BIGINT DEFAULT 0;
  DECLARE v_ykind VARCHAR(2) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_gan INT DEFAULT 0;
  DECLARE v_marker INT;
  DECLARE v_sep VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_t VARCHAR(60) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tk VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tf VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_gy BIGINT;
  DECLARE v_ord BIGINT;
  DECLARE v_first BIGINT;
  DECLARE v_last BIGINT;
  DECLARE v_p INT;
  DECLARE v_wmin BIGINT DEFAULT 683735;
  DECLARE v_wmax BIGINT DEFAULT 766644;
  DECLARE v_start BIGINT;
  DECLARE v_end BIGINT;
  DECLARE v_sy INT;
  SET v_s = _tx_strip(_tx_norm(p_text));
  IF p_with_day = 1 THEN
    -- 末尾の曜日を取り除く
    IF RIGHT(v_s, 1) = ')' AND LOCATE('(', v_s) > 0 THEN
      SET v_p = CHAR_LENGTH(v_s) - LOCATE('(', REVERSE(v_s)) + 1;
      SET v_k = _tx_weekday_token(SUBSTRING(v_s, v_p + 1, CHAR_LENGTH(v_s) - v_p - 1));
      IF v_k > 0 THEN
        SET v_wd = v_k;
        SET v_s = _tx_strip(SUBSTRING(v_s, 1, v_p - 1));
      END IF;
    END IF;
    IF v_wd = 0 AND CHAR_LENGTH(v_s) >= 3 AND RIGHT(v_s, 2) = '曜日'
       AND LOCATE(SUBSTRING(v_s, CHAR_LENGTH(v_s) - 2, 1), '月火水木金土日') > 0 THEN
      SET v_wd = LOCATE(SUBSTRING(v_s, CHAR_LENGTH(v_s) - 2, 1), '月火水木金土日');
      SET v_s = _tx_strip(SUBSTRING(v_s, 1, CHAR_LENGTH(v_s) - 3));
    END IF;
  END IF;
  IF p_with_day = 1 AND v_s = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
  END IF;
  SET v_s = _tx_squeeze(v_s);
  IF p_with_day = 0 AND CHAR_LENGTH(v_s) > 1 AND RIGHT(v_s, 1) IN ('分', '度') THEN
    SET v_s = SUBSTRING(v_s, 1, CHAR_LENGTH(v_s) - 1);
  END IF;
  IF v_s = '' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
  END IF;
  SET v_n = CHAR_LENGTH(v_s);

  -- ---- 書き方を読む
  IF p_with_day = 1 AND v_n = 8 AND v_s REGEXP '^[0-9]+$' THEN
    SET v_yv = CAST(SUBSTRING(v_s, 1, 4) AS UNSIGNED); SET v_mv = CAST(SUBSTRING(v_s, 5, 2) AS UNSIGNED); SET v_dv = CAST(SUBSTRING(v_s, 7, 2) AS UNSIGNED);
  ELSEIF p_with_day = 0 AND v_n = 6 AND v_s REGEXP '^[0-9]+$' THEN
    SET v_yv = CAST(SUBSTRING(v_s, 1, 4) AS UNSIGNED); SET v_mv = CAST(SUBSTRING(v_s, 5, 2) AS UNSIGNED);
  ELSE
    SET v_k = 0;
    SET v_i = 1;
    WHILE v_i <= 5 DO
      IF LEFT(v_s, 2) = ELT(v_i, '明治', '大正', '昭和', '平成', '令和') THEN SET v_era = v_i; SET v_k = 2; SET v_i = 9; END IF;
      SET v_i = v_i + 1;
    END WHILE;
    IF v_era = 0 THEN
      SET v_i = 1;
      WHILE v_i <= 5 DO
        IF LEFT(v_s, 1) = SUBSTRING('明大昭平令', v_i, 1) THEN SET v_era = v_i; SET v_k = 1; SET v_i = 9; END IF;
        SET v_i = v_i + 1;
      END WHILE;
    END IF;
    IF v_era = 0 AND v_s REGEXP '^[A-Za-z]' THEN
      SET v_i = 1;
      WHILE v_i <= 5 DO
        IF UPPER(LEFT(v_s, 1)) = SUBSTRING('MTSHR', v_i, 1) THEN SET v_era = v_i; SET v_k = 1; SET v_i = 9; END IF;
        SET v_i = v_i + 1;
      END WHILE;
    END IF;
    SET v_i = v_k + 1;
    IF v_era > 0 THEN
      IF SUBSTRING(v_s, v_i, 1) = '元' THEN
        SET v_gan = 1; SET v_yv = 1; SET v_ykind = 'g'; SET v_i = v_i + 1;
      ELSE
        SET v_t = _tx_read_num(v_s, v_i);
        IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_tk = _tx_part(v_t, '|', 1);
        IF v_tk = 'a' AND CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 3 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_ykind = v_tk; SET v_yv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
      END IF;
    ELSE
      SET v_t = _tx_read_num(v_s, v_i);
      IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      SET v_tk = _tx_part(v_t, '|', 1);
      SET v_tf = _tx_part(v_t, '|', 3);
      -- 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り
      IF v_tk = 'a' THEN
        IF CAST(v_tf AS SIGNED) <> 4 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      ELSEIF NOT (v_tf = 'p4' OR v_tf = 'l1') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
      END IF;
      SET v_ykind = v_tk; SET v_yv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
    END IF;
    IF v_i > v_n THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
    SET v_sep = SUBSTRING(v_s, v_i, 1);
    IF v_sep = '年' THEN
      SET v_marker = 1;
    ELSEIF v_sep IN ('.', '/', '-') AND v_gan = 0 AND v_ykind = 'a' THEN
      SET v_marker = 0;
    ELSE
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
    END IF;
    SET v_i = v_i + 1;
    SET v_t = _tx_read_num(v_s, v_i);
    IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
    SET v_tk = _tx_part(v_t, '|', 1);
    IF (v_tk = 'a' AND CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 2) OR (v_marker = 0 AND v_tk <> 'a') THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
    END IF;
    SET v_mv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
    IF v_marker = 1 THEN
      IF SUBSTRING(v_s, v_i, 1) <> '月' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      SET v_i = v_i + 1;
      IF p_with_day = 1 THEN
        SET v_t = _tx_read_num(v_s, v_i);
        IF v_t = '' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        IF _tx_part(v_t, '|', 1) = 'a' AND CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 2 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_dv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
        IF SUBSTRING(v_s, v_i, 1) <> '日' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
        SET v_i = v_i + 1;
      END IF;
    ELSEIF p_with_day = 1 THEN
      IF SUBSTRING(v_s, v_i, 1) <> v_sep THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
      SET v_t = _tx_read_num(v_s, v_i + 1);
      IF v_t = '' OR _tx_part(v_t, '|', 1) <> 'a' OR CAST(_tx_part(v_t, '|', 3) AS SIGNED) > 2 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません';
      END IF;
      SET v_dv = CAST(_tx_part(v_t, '|', 2) AS SIGNED); SET v_i = CAST(_tx_part(v_t, '|', 4) AS SIGNED);
    END IF;
    IF v_i <> v_n + 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'PARSE: [HK-DTEXT-0001] 読み取れません'; END IF;
  END IF;

  -- ---- 意味を確かめる
  IF v_era > 0 THEN
    SET v_sy = ELT(v_era, 1868, 1912, 1926, 1989, 2019);
    SET v_start = ELT(v_era, 681932, 698189, 703450, 726110, 737180);
    SET v_end = IF(v_era = 5, NULL, ELT(v_era, 698188, 703449, 726109, 737179, 0));
  END IF;
  IF p_with_day = 1 THEN
    IF v_era = 0 THEN
      IF v_mv < 1 OR v_mv > 12 OR v_dv < 1 OR v_dv > _dx_dim(v_yv, v_mv) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 不正な値です';
      END IF;
      IF v_yv < 1 OR v_yv > 9999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 日付が範囲外です'; END IF;
      SET v_ord = _dx_to_ord(v_yv, v_mv, v_dv);
    ELSE
      IF v_yv < 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0005] 不正な値です'; END IF;
      SET v_gy = v_sy + v_yv - 1;
      IF v_mv < 1 OR v_mv > 12 OR v_dv < 1 OR v_dv > _dx_dim(v_gy, v_mv) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0002] 不正な値です';
      END IF;
      SET v_ord = _dx_to_ord(v_gy, v_mv, v_dv);
      IF v_ord < v_wmin THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
      IF v_ord < v_start OR (v_end IS NOT NULL AND v_ord > v_end) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] 不正な値です'; END IF;
      IF v_ord > v_wmax THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
    END IF;
    IF v_wd > 0 AND (v_ord - 1) % 7 + 1 <> v_wd THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DTEXT-0002] 不正な値です'; END IF;
    RETURN CAST(_dx_dt(v_ord) AS CHAR);
  END IF;
  -- 年月
  IF v_mv < 1 OR v_mv > 12 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0003] 不正な値です'; END IF;
  IF v_era = 0 THEN
    IF v_yv < 1 OR v_yv > 9999 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0011] 日付が範囲外です'; END IF;
    RETURN _dx_fmt_ym(v_yv, v_mv);
  END IF;
  IF v_yv < 1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0005] 不正な値です'; END IF;
  SET v_gy = v_sy + v_yv - 1;
  SET v_first = _dx_to_ord(v_gy, v_mv, 1);
  SET v_last = _dx_to_ord(v_gy, v_mv, _dx_dim(v_gy, v_mv));
  IF v_last < v_wmin THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
  IF v_last < v_start OR (v_end IS NOT NULL AND v_first > v_end) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DATE-0004] 不正な値です'; END IF;
  IF v_first > v_wmax THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'RANGE: [HK-DATE-0003] 日付が範囲外です'; END IF;
  RETURN _dx_fmt_ym(v_gy, v_mv);
END$$

-- 元号の年（元年は「元」）
DROP FUNCTION IF EXISTS _tx_era_year$$
CREATE FUNCTION _tx_era_year(p_ey INT) RETURNS VARCHAR(10) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN IF(p_ey = 1, '元', CAST(p_ey AS CHAR));
END$$

-- ---- 公開 ----

-- 西暦・和暦・漢数字・曜日つきの日付を読む
DROP FUNCTION IF EXISTS dates_text_parse_date$$
CREATE FUNCTION dates_text_parse_date(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS DATE
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_text IS NULL THEN RETURN NULL; END IF;
  RETURN CAST(_tx_parse(p_text, 1) AS DATE);
END$$

-- Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く
DROP FUNCTION IF EXISTS dates_text_format_date$$
CREATE FUNCTION dates_text_format_date(p_date DATE, p_pattern TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_dd INT;
  DECLARE v_wd INT;
  DECLARE v_out TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE v_i INT DEFAULT 1;
  DECLARE v_len INT;
  DECLARE v_j INT;
  DECLARE v_t VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_tok VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_e INT;
  DECLARE v_ey INT;
  DECLARE v_c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_k INT;
  IF p_date IS NULL OR p_pattern IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_date);
  SET v_y = YEAR(p_date); SET v_m = MONTH(p_date); SET v_dd = DAY(p_date);
  SET v_wd = _dx_wd(p_date);
  SET v_len = CHAR_LENGTH(p_pattern);
  WHILE v_i <= v_len DO
    SET v_c = SUBSTRING(p_pattern, v_i, 1);
    IF v_c = '"' THEN
      SET v_j = LOCATE('"', SUBSTRING(p_pattern, v_i + 1));
      IF v_j = 0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-DTEXT-0003] 不正な値です'; END IF;
      SET v_out = CONCAT(v_out, SUBSTRING(p_pattern, v_i + 1, v_j - 1));
      SET v_i = v_i + v_j + 1;
    ELSE
      SET v_tok = NULL;
      SET v_k = 1;
      WHILE v_k <= 16 DO
        SET v_t = ELT(v_k, 'yyyy', 'dddd', 'aaaa', 'ddd', 'ggg', 'aaa', 'yy', 'mm', 'dd', 'gg', 'ee', 'm', 'd', 'g', 'e', 'E');
        IF SUBSTRING(p_pattern, v_i, CHAR_LENGTH(v_t)) = v_t THEN SET v_tok = v_t; SET v_k = 99; END IF;
        SET v_k = v_k + 1;
      END WHILE;
      IF v_tok IS NULL THEN
        SET v_out = CONCAT(v_out, v_c);
        SET v_i = v_i + 1;
      ELSE
        SET v_i = v_i + CHAR_LENGTH(v_tok);
        IF v_tok = 'yyyy' THEN SET v_out = CONCAT(v_out, LPAD(v_y, 4, '0'));
        ELSEIF v_tok = 'yy' THEN SET v_out = CONCAT(v_out, LPAD(v_y % 100, 2, '0'));
        ELSEIF v_tok = 'm' THEN SET v_out = CONCAT(v_out, v_m);
        ELSEIF v_tok = 'mm' THEN SET v_out = CONCAT(v_out, LPAD(v_m, 2, '0'));
        ELSEIF v_tok = 'd' THEN SET v_out = CONCAT(v_out, v_dd);
        ELSEIF v_tok = 'dd' THEN SET v_out = CONCAT(v_out, LPAD(v_dd, 2, '0'));
        ELSEIF v_tok = 'dddd' THEN SET v_out = CONCAT(v_out, ELT(v_wd, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'));
        ELSEIF v_tok = 'ddd' THEN SET v_out = CONCAT(v_out, ELT(v_wd, 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'));
        ELSEIF v_tok = 'aaaa' THEN SET v_out = CONCAT(v_out, SUBSTRING('月火水木金土日', v_wd, 1), '曜日');
        ELSEIF v_tok = 'aaa' THEN SET v_out = CONCAT(v_out, SUBSTRING('月火水木金土日', v_wd, 1));
        ELSE
          SET v_e = _dx_era_idx(p_date);
          SET v_ey = v_y - ELT(v_e, 1868, 1912, 1926, 1989, 2019) + 1;
          IF v_tok = 'ggg' THEN SET v_out = CONCAT(v_out, ELT(v_e, '明治', '大正', '昭和', '平成', '令和'));
          ELSEIF v_tok = 'gg' THEN SET v_out = CONCAT(v_out, SUBSTRING('明大昭平令', v_e, 1));
          ELSEIF v_tok = 'g' THEN SET v_out = CONCAT(v_out, SUBSTRING('MTSHR', v_e, 1));
          ELSEIF v_tok = 'e' THEN SET v_out = CONCAT(v_out, v_ey);
          ELSEIF v_tok = 'ee' THEN SET v_out = CONCAT(v_out, LPAD(v_ey, 2, '0'));
          ELSE SET v_out = CONCAT(v_out, _tx_era_year(v_ey));
          END IF;
        END IF;
      END IF;
    END IF;
  END WHILE;
  RETURN v_out;
END$$

-- 期間を文字にする。from が後なら INVALID
DROP FUNCTION IF EXISTS dates_text_format_range$$
CREATE FUNCTION dates_text_format_range(p_from DATE, p_to DATE, p_style INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_x INT;
  DECLARE v_ay INT; DECLARE v_am INT; DECLARE v_ad INT;
  DECLARE v_by INT; DECLARE v_bm INT; DECLARE v_bd INT;
  DECLARE v_ea INT; DECLARE v_eb INT; DECLARE v_eya INT; DECLARE v_eyb INT;
  DECLARE v_left TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v_right TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_from IS NULL OR p_to IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_x = _dx_ord(p_from);
  SET v_x = _dx_ord(p_to);
  IF p_style NOT IN (0, 1, 2, 3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 不正な値です'; END IF;
  IF p_from > p_to THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-CALC-0007] 不正な値です'; END IF;
  SET v_ay = YEAR(p_from); SET v_am = MONTH(p_from); SET v_ad = DAY(p_from);
  SET v_by = YEAR(p_to); SET v_bm = MONTH(p_to); SET v_bd = DAY(p_to);
  IF p_style IN (0, 1) THEN
    SET v_left = CONCAT(v_ay, '年', v_am, '月', v_ad, '日');
    IF p_style = 1 AND p_from = p_to THEN RETURN v_left; END IF;
    IF p_style = 0 OR v_ay <> v_by THEN
      SET v_right = CONCAT(v_by, '年', v_bm, '月', v_bd, '日');
    ELSEIF v_am <> v_bm THEN
      SET v_right = CONCAT(v_bm, '月', v_bd, '日');
    ELSE
      SET v_right = CONCAT(v_bd, '日');
    END IF;
    RETURN CONCAT(v_left, '〜', v_right);
  END IF;
  SET v_ea = _dx_era_idx(p_from); SET v_eb = _dx_era_idx(p_to);
  SET v_eya = v_ay - ELT(v_ea, 1868, 1912, 1926, 1989, 2019) + 1;
  SET v_eyb = v_by - ELT(v_eb, 1868, 1912, 1926, 1989, 2019) + 1;
  SET v_left = CONCAT(ELT(v_ea, '明治', '大正', '昭和', '平成', '令和'), _tx_era_year(v_eya), '年', v_am, '月', v_ad, '日');
  IF p_style = 3 AND p_from = p_to THEN RETURN v_left; END IF;
  IF p_style = 2 OR v_ea <> v_eb OR v_eya <> v_eyb THEN
    SET v_right = CONCAT(ELT(v_eb, '明治', '大正', '昭和', '平成', '令和'), _tx_era_year(v_eyb), '年', v_bm, '月', v_bd, '日');
  ELSEIF v_am <> v_bm THEN
    SET v_right = CONCAT(v_bm, '月', v_bd, '日');
  ELSE
    SET v_right = CONCAT(v_bd, '日');
  END IF;
  RETURN CONCAT(v_left, '〜', v_right);
END$$

-- 年月を読んで YYYY-MM にする
DROP FUNCTION IF EXISTS dates_text_parse_year_month$$
CREATE FUNCTION dates_text_parse_year_month(p_text TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(20) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_text IS NULL THEN RETURN NULL; END IF;
  RETURN _tx_parse(p_text, 0);
END$$

-- YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）
DROP FUNCTION IF EXISTS dates_text_format_year_month$$
CREATE FUNCTION dates_text_format_year_month(p_ym TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_style INT) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_p INT;
  DECLARE v_y INT;
  DECLARE v_m INT;
  DECLARE v_last DATE;
  DECLARE v_e INT;
  DECLARE v_ey INT;
  IF p_ym IS NULL OR p_style IS NULL THEN RETURN NULL; END IF;
  SET v_p = _dx_parse_ym(p_ym);
  SET v_y = v_p DIV 100;
  SET v_m = v_p % 100;
  IF p_style = 0 THEN RETURN CONCAT(v_y, '年', v_m, '月'); END IF;
  IF p_style NOT IN (1, 2, 3) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 不正な値です'; END IF;
  SET v_last = _dx_mk(v_y, v_m, _dx_dim(v_y, v_m));
  SET v_e = _dx_era_idx(v_last);
  SET v_ey = v_y - ELT(v_e, 1868, 1912, 1926, 1989, 2019) + 1;
  IF p_style = 1 THEN RETURN CONCAT(ELT(v_e, '明治', '大正', '昭和', '平成', '令和'), _tx_era_year(v_ey), '年', v_m, '月'); END IF;
  IF p_style = 2 THEN RETURN CONCAT(SUBSTRING('MTSHR', v_e, 1), v_ey, '.', v_m); END IF;
  RETURN CONCAT(SUBSTRING('MTSHR', v_e, 1), LPAD(v_ey, 2, '0'), '.', LPAD(v_m, 2, '0'));
END$$

DELIMITER ;
