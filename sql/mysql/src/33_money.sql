-- JP Hikari Kit SQL 版（MySQL）: 金額モジュール（端数処理・消費税・インボイス・漢数字・3 桁区切り）
-- 手本は Java 版 com.mileagetechno.hikarikit.money。金額はすべて整数（BIGINT・円）で、浮動小数点は使わない。
-- 端数処理 mode: 0=切り捨て 1=四捨五入 2=切り上げ 3=銀行型（偶数丸め）。範囲外は「INVALID: …」。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- 分数を整数にする（denominator は正。0 に近いほう・遠いほうは符号を除いた値で決める）
DROP FUNCTION IF EXISTS money_tax_round$$
CREATE FUNCTION money_tax_round(p_numerator BIGINT, p_denominator BIGINT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE a DECIMAL(20, 0);
  DECLARE q DECIMAL(20, 0);
  DECLARE r DECIMAL(20, 0);
  DECLARE up TINYINT(1);
  DECLARE v DECIMAL(20, 0);
  -- 手本の実行役と同じ順で調べる（番号が分かれる。どれも INVALID）: 端数処理の指定 → 割る数 → 64 ビットの最小値
  IF p_mode IS NULL OR p_mode < 0 OR p_mode > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 端数処理の指定が不正です';
  END IF;
  IF p_denominator IS NULL OR p_denominator <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0003] 割る数は正にしてください';
  END IF;
  IF p_numerator = -9223372036854775807 - 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0005] 64 ビットの最小値は受けません';
  END IF;
  SET a = ABS(CAST(p_numerator AS DECIMAL(20, 0)));
  SET q = a DIV p_denominator;
  SET r = a - q * p_denominator;
  IF p_mode = 0 THEN SET up = 0;
  ELSEIF p_mode = 2 THEN SET up = r > 0;
  ELSEIF p_mode = 1 THEN SET up = r >= p_denominator - r;
  ELSE SET up = r > p_denominator - r OR (r = p_denominator - r AND q % 2 = 1);
  END IF;
  SET v = IF(up, q + 1, q);
  RETURN IF(p_numerator < 0, -v, v);
END$$

-- 端数処理の指定の検査。手本の実行役と同じく、金額・税率の検査より先に呼ぶ（番号が分かれる。止まる入力は変わらない: 最後の money_tax_round が同じ検査をする）
DROP FUNCTION IF EXISTS _money_check_mode$$
CREATE FUNCTION _money_check_mode(p_mode INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_mode IS NULL OR p_mode < 0 OR p_mode > 3 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] 端数処理の指定が不正です';
  END IF;
  RETURN 1;
END$$

DROP FUNCTION IF EXISTS _money_check$$
CREATE FUNCTION _money_check(p_amount BIGINT, p_rate INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_amount IS NULL OR p_amount <= -1000000000000000 OR p_amount >= 1000000000000000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0001] 金額が範囲外です（絶対値 1,000 兆円未満）';
  END IF;
  IF p_rate IS NULL OR p_rate < 0 OR p_rate > 100 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0002] 税率が範囲外です（0〜100）';
  END IF;
  RETURN 1;
END$$

-- 税抜金額から消費税（外税）を求める
DROP FUNCTION IF EXISTS money_tax_tax_of_net$$
CREATE FUNCTION money_tax_tax_of_net(p_net BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok0 TINYINT(1) DEFAULT _money_check_mode(p_mode);
  DECLARE ok TINYINT(1) DEFAULT _money_check(p_net, p_rate);
  RETURN money_tax_round(p_net * p_rate, 100, p_mode);
END$$

-- 税抜金額から税込金額を求める
DROP FUNCTION IF EXISTS money_tax_gross_of_net$$
CREATE FUNCTION money_tax_gross_of_net(p_net BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN p_net + money_tax_tax_of_net(p_net, p_rate, p_mode);
END$$

-- 税込金額に含まれる消費税（内税）を求める
DROP FUNCTION IF EXISTS money_tax_tax_in_gross$$
CREATE FUNCTION money_tax_tax_in_gross(p_gross BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE ok0 TINYINT(1) DEFAULT _money_check_mode(p_mode);
  DECLARE ok TINYINT(1) DEFAULT _money_check(p_gross, p_rate);
  RETURN money_tax_round(p_gross * p_rate, 100 + p_rate, p_mode);
END$$

-- 税込金額から税抜金額を求める
DROP FUNCTION IF EXISTS money_tax_net_of_gross$$
CREATE FUNCTION money_tax_net_of_gross(p_gross BIGINT, p_rate INT, p_mode INT) RETURNS BIGINT
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN p_gross - money_tax_tax_in_gross(p_gross, p_rate, p_mode);
END$$

-- インボイス（適格請求書）の税率ごとの合計。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
-- p_lines は「税率|金額」を ; でつないだ文字列（例 '10|1000;10|2000;8|500'）。p_inclusive=1 なら明細の金額は税込。
-- 結果は 税率|税抜合計|消費税|税込合計 を ; でつないだ文字列（税率の大きい順）。
-- 表として使うときは money_tax_invoice（JSON を返す）を JSON_TABLE にかける。
DROP FUNCTION IF EXISTS money_tax_invoice_text$$
CREATE FUNCTION money_tax_invoice_text(p_lines TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_inclusive TINYINT(1), p_mode INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE item VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE rate_s VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE amt_s VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE cnt INT;
  DECLARE i INT;
  DECLARE r INT;
  DECLARE found TINYINT(1);
  DECLARE total BIGINT;
  DECLARE amt BIGINT;
  DECLARE tx BIGINT;
  IF p_lines IS NULL OR p_lines = '' THEN RETURN ''; END IF;
  IF _money_check_mode(p_mode) THEN SET i = 1; END IF;   -- 手本の実行役と同じく、明細の検査より先（明細が空なら、今までどおり検査しない）
  SET cnt = CHAR_LENGTH(p_lines) - CHAR_LENGTH(REPLACE(p_lines, ';', '')) + 1;
  -- 全明細の形と範囲を先に確かめる
  SET i = 1;
  WHILE i <= cnt DO
    SET item = SUBSTRING_INDEX(SUBSTRING_INDEX(p_lines, ';', i), ';', -1);
    SET rate_s = SUBSTRING_INDEX(item, '|', 1);
    SET amt_s = SUBSTRING_INDEX(item, '|', -1);
    IF item NOT REGEXP '^-?[0-9]+[|]-?[0-9]+$' THEN
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0006] 明細は 税率|金額 の形で指定してください';
    END IF;
    IF item NOT REGEXP '^[0-9]{1,3}[|]-?[0-9]{1,18}$' THEN
      -- 整数だが桁が多すぎる（税率は 3 桁、金額は 18 桁まで）: 範囲外。金額の検査が先（手本と同じ）
      IF CHAR_LENGTH(TRIM(LEADING '0' FROM REPLACE(amt_s, '-', ''))) > 15 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0001] 金額が範囲外です（絶対値 1,000 兆円未満）';
      END IF;
      SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0002] 税率が範囲外です（0〜100）';
    END IF;
    IF _money_check(CAST(amt_s AS SIGNED), CAST(rate_s AS SIGNED)) THEN SET i = i + 1; END IF;
  END WHILE;
  SET r = 100;
  WHILE r >= 0 DO
    SET found = 0;
    SET total = 0;
    SET i = 1;
    WHILE i <= cnt DO
      SET item = SUBSTRING_INDEX(SUBSTRING_INDEX(p_lines, ';', i), ';', -1);
      IF CAST(SUBSTRING_INDEX(item, '|', 1) AS SIGNED) = r THEN
        SET found = 1;
        SET total = total + CAST(SUBSTRING_INDEX(item, '|', -1) AS SIGNED);
      END IF;
      SET i = i + 1;
    END WHILE;
    IF found THEN
      IF p_inclusive THEN
        SET tx = money_tax_tax_in_gross(total, r, p_mode);
        SET o = CONCAT(o, IF(o = '', '', ';'), r, '|', total - tx, '|', tx, '|', total);
      ELSE
        SET tx = money_tax_tax_of_net(total, r, p_mode);
        SET o = CONCAT(o, IF(o = '', '', ';'), r, '|', total, '|', tx, '|', total + tx);
      END IF;
    END IF;
    SET r = r - 1;
  END WHILE;
  RETURN o;
END$$

-- 同じ計算の結果を JSON で返す: [{"rate":10,"net":3000,"tax":300,"gross":3300}, …]（税率の大きい順）。
--   SELECT * FROM JSON_TABLE(money_tax_invoice('10|1000;8|500', 0, 0), '$[*]'
--     COLUMNS (rate INT PATH '$.rate', net BIGINT PATH '$.net', tax BIGINT PATH '$.tax', gross BIGINT PATH '$.gross')) t;
DROP FUNCTION IF EXISTS money_tax_invoice$$
CREATE FUNCTION money_tax_invoice(p_lines TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_inclusive TINYINT(1), p_mode INT) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT money_tax_invoice_text(p_lines, p_inclusive, p_mode);
  DECLARE j JSON DEFAULT JSON_ARRAY();
  DECLARE item VARCHAR(200) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE i INT DEFAULT 1;
  DECLARE cnt INT;
  IF t = '' THEN RETURN j; END IF;
  SET cnt = CHAR_LENGTH(t) - CHAR_LENGTH(REPLACE(t, ';', '')) + 1;
  WHILE i <= cnt DO
    SET item = SUBSTRING_INDEX(SUBSTRING_INDEX(t, ';', i), ';', -1);
    SET j = JSON_ARRAY_APPEND(j, '$', JSON_OBJECT(
      'rate', CAST(SUBSTRING_INDEX(item, '|', 1) AS SIGNED),
      'net', CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(item, '|', 2), '|', -1) AS SIGNED),
      'tax', CAST(SUBSTRING_INDEX(SUBSTRING_INDEX(item, '|', 3), '|', -1) AS SIGNED),
      'gross', CAST(SUBSTRING_INDEX(item, '|', -1) AS SIGNED)));
    SET i = i + 1;
  END WHILE;
  RETURN j;
END$$

-- ---- 漢数字・大字・3 桁区切り ----

-- 漢数字・大字に直す共通部分（0 以上 1 京未満）。p_daiji=1 で大字（壱 弐 参 拾）
DROP FUNCTION IF EXISTS _money_build_kanji$$
CREATE FUNCTION _money_build_kanji(p_n BIGINT, p_daiji TINYINT(1)) RETURNS VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE gi INT DEFAULT 3;
  DECLARE k INT;
  DECLARE g INT;
  DECLARE dg INT;
  DECLARE pw BIGINT;
  IF p_n < 0 OR p_n >= 10000000000000000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0004] 範囲外です（0 以上 1 京未満）';
  END IF;
  IF p_n = 0 THEN RETURN '零'; END IF;
  WHILE gi >= 0 DO
    SET pw = ELT(gi + 1, 1, 10000, 100000000, 1000000000000);
    SET g = (p_n DIV pw) % 10000;
    IF g <> 0 THEN
      SET k = 0;
      WHILE k < 4 DO
        SET dg = (g DIV ELT(k + 1, 1000, 100, 10, 1)) % 10;
        IF dg <> 0 THEN
          IF NOT (dg = 1 AND k < 3 AND NOT p_daiji) THEN
            IF p_daiji AND dg BETWEEN 1 AND 3 THEN
              SET o = CONCAT(o, ELT(dg, '壱', '弐', '参'));
            ELSE
              SET o = CONCAT(o, ELT(dg + 1, '〇', '一', '二', '三', '四', '五', '六', '七', '八', '九'));
            END IF;
          END IF;
          IF p_daiji AND k = 2 THEN SET o = CONCAT(o, '拾');
          ELSE SET o = CONCAT(o, ELT(k + 1, '千', '百', '十', ''));
          END IF;
        END IF;
        SET k = k + 1;
      END WHILE;
      SET o = CONCAT(o, ELT(gi + 1, '', '万', '億', '兆'));
    END IF;
    SET gi = gi - 1;
  END WHILE;
  RETURN o;
END$$

-- 金額を漢数字にする（0 は「零」。0 未満と 1 京以上は INVALID）
DROP FUNCTION IF EXISTS money_kanji_numbers_to_kanji$$
CREATE FUNCTION money_kanji_numbers_to_kanji(p_number BIGINT) RETURNS VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _money_build_kanji(p_number, 0);
END$$

-- 金額を大字（壱 弐 参 拾）にする
DROP FUNCTION IF EXISTS money_kanji_numbers_to_daiji$$
CREATE FUNCTION money_kanji_numbers_to_daiji(p_number BIGINT) RETURNS VARCHAR(100) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _money_build_kanji(p_number, 1);
END$$

-- 領収書の金額欄の書き方（金壱万弐千参百四拾五円也。1 以上 1 京未満）
DROP FUNCTION IF EXISTS money_kanji_numbers_receipt_amount$$
CREATE FUNCTION money_kanji_numbers_receipt_amount(p_number BIGINT) RETURNS VARCHAR(110) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_number <= 0 OR p_number >= 10000000000000000 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-MONEY-0005] 金額が範囲外です（1 以上 1 京未満）';
  END IF;
  RETURN CONCAT('金', _money_build_kanji(p_number, 1), '円也');
END$$

-- 3 桁区切り（-1234567 → -1,234,567）
DROP FUNCTION IF EXISTS money_kanji_numbers_with_commas$$
CREATE FUNCTION money_kanji_numbers_with_commas(p_number BIGINT) RETURNS VARCHAR(30) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s VARCHAR(30) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT CONVERT(p_number, CHAR);
  DECLARE neg TINYINT(1) DEFAULT 0;
  DECLARE o VARCHAR(30) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  IF p_number = -9223372036854775807 - 1 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0005] 64 ビットの最小値は受けません';
  END IF;
  IF LEFT(s, 1) = '-' THEN SET neg = 1, s = SUBSTRING(s, 2); END IF;
  WHILE CHAR_LENGTH(s) > 3 DO
    SET o = CONCAT(',', RIGHT(s, 3), o);
    SET s = LEFT(s, CHAR_LENGTH(s) - 3);
  END WHILE;
  RETURN CONCAT(IF(neg, '-', ''), s, o);
END$$

DELIMITER ;
