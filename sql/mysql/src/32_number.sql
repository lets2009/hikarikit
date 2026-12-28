-- JP Hikari Kit SQL 版（MySQL）: 番号モジュール（検査用数字・電話番号・郵便番号・公的コード）
-- 手本は Java 版 com.mileagetechno.hikarikit.number。is_valid_* は形式の検査だけ（1=正しい 0=正しくない）。
-- *_check_digit は不正な入力に対して「INVALID: …」のエラー。
-- 前提: 20_data_number.sql（市外局番の規則の表）が先に入っていること。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 検査用数字 ----

DROP FUNCTION IF EXISTS _number_is_digits$$
CREATE FUNCTION _number_is_digits(s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, len INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF s IS NULL OR s = '' THEN RETURN 0; END IF;
  IF len >= 0 AND CHAR_LENGTH(s) <> len THEN RETURN 0; END IF;
  RETURN s REGEXP '^[0-9]+$';
END$$

-- 個人番号（マイナンバー）の検査用数字。body は先頭 11 桁
DROP FUNCTION IF EXISTS number_check_digits_my_number_check_digit$$
CREATE FUNCTION number_check_digits_my_number_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE q INT;
  DECLARE r INT;
  IF NOT _number_is_digits(p_body, 11) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] 個人番号の先頭 11 桁は半角数字 11 桁で指定してください';
  END IF;
  WHILE n <= 11 DO
    SET q = IF(n <= 6, n + 1, n - 5);
    SET total = total + CAST(SUBSTRING(p_body, 11 - n + 1, 1) AS UNSIGNED) * q;
    SET n = n + 1;
  END WHILE;
  SET r = total % 11;
  RETURN IF(r <= 1, 0, 11 - r);
END$$

-- 個人番号（12 桁）として正しいか
DROP FUNCTION IF EXISTS number_check_digits_is_valid_my_number$$
CREATE FUNCTION number_check_digits_is_valid_my_number(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_input, 12) THEN RETURN 0; END IF;
  RETURN number_check_digits_my_number_check_digit(LEFT(p_input, 11)) = CAST(SUBSTRING(p_input, 12, 1) AS UNSIGNED);
END$$

-- 法人番号の検査用数字（法人番号では先頭の 1 桁）。body は基礎番号 12 桁
DROP FUNCTION IF EXISTS number_check_digits_corporate_number_check_digit$$
CREATE FUNCTION number_check_digits_corporate_number_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  IF NOT _number_is_digits(p_body, 12) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] 法人番号の基礎番号 12 桁は半角数字 12 桁で指定してください';
  END IF;
  WHILE n <= 12 DO
    SET total = total + CAST(SUBSTRING(p_body, 12 - n + 1, 1) AS UNSIGNED) * IF(n % 2 = 1, 1, 2);
    SET n = n + 1;
  END WHILE;
  RETURN 9 - total % 9;
END$$

-- 法人番号（13 桁）として正しいか
DROP FUNCTION IF EXISTS number_check_digits_is_valid_corporate_number$$
CREATE FUNCTION number_check_digits_is_valid_corporate_number(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_input, 13) THEN RETURN 0; END IF;
  RETURN number_check_digits_corporate_number_check_digit(SUBSTRING(p_input, 2)) = CAST(LEFT(p_input, 1) AS UNSIGNED);
END$$

-- インボイスの登録番号（T ＋ 13 桁）として正しいか。T は半角大文字のみ
DROP FUNCTION IF EXISTS number_check_digits_is_valid_invoice_number$$
CREATE FUNCTION number_check_digits_is_valid_invoice_number(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR CHAR_LENGTH(p_input) <> 14 OR LEFT(p_input, 1) <> 'T' THEN RETURN 0; END IF;
  RETURN number_check_digits_is_valid_corporate_number(SUBSTRING(p_input, 2));
END$$

-- GTIN（JAN・EAN-13/8・UPC-A・ITF-14）の検査用数字。body は 7・11・12・13 桁
DROP FUNCTION IF EXISTS number_check_digits_gtin_check_digit$$
CREATE FUNCTION number_check_digits_gtin_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE len INT;
  IF NOT _number_is_digits(p_body, -1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] GTIN は半角数字で指定してください';
  END IF;
  SET len = CHAR_LENGTH(p_body);
  IF len NOT IN (7, 11, 12, 13) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0002] GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）';
  END IF;
  WHILE n <= len DO
    SET total = total + CAST(SUBSTRING(p_body, len - n + 1, 1) AS UNSIGNED) * IF(n % 2 = 1, 3, 1);
    SET n = n + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- GTIN（8・12・13・14 桁）として正しいか
DROP FUNCTION IF EXISTS number_check_digits_is_valid_gtin$$
CREATE FUNCTION number_check_digits_is_valid_gtin(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT;
  IF NOT _number_is_digits(p_input, -1) THEN RETURN 0; END IF;
  SET n = CHAR_LENGTH(p_input);
  IF n NOT IN (8, 12, 13, 14) THEN RETURN 0; END IF;
  RETURN number_check_digits_gtin_check_digit(LEFT(p_input, n - 1)) = CAST(RIGHT(p_input, 1) AS UNSIGNED);
END$$

-- Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上
DROP FUNCTION IF EXISTS number_check_digits_luhn_check_digit$$
CREATE FUNCTION number_check_digits_luhn_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE len INT;
  DECLARE x INT;
  IF NOT _number_is_digits(p_body, -1) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0001] Luhn は半角数字で指定してください';
  END IF;
  SET len = CHAR_LENGTH(p_body);
  WHILE n <= len DO
    SET x = CAST(SUBSTRING(p_body, len - n + 1, 1) AS UNSIGNED);
    IF n % 2 = 1 THEN
      SET x = x * 2;
      IF x > 9 THEN SET x = x - 9; END IF;
    END IF;
    SET total = total + x;
    SET n = n + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- Luhn で正しいか（2 桁以上）
DROP FUNCTION IF EXISTS number_check_digits_is_valid_luhn$$
CREATE FUNCTION number_check_digits_is_valid_luhn(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_input, -1) OR CHAR_LENGTH(p_input) < 2 THEN RETURN 0; END IF;
  RETURN number_check_digits_luhn_check_digit(LEFT(p_input, CHAR_LENGTH(p_input) - 1)) = CAST(RIGHT(p_input, 1) AS UNSIGNED);
END$$

-- 全角の英数字を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く
DROP FUNCTION IF EXISTS number_check_digits_normalize$$
CREATE FUNCTION number_check_digits_normalize(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    IF c NOT IN (32, 12288, 45, 8208, 8722, 12540, 65293, 8213) THEN
      IF (c BETWEEN 65296 AND 65305) OR (c BETWEEN 65313 AND 65338) OR (c BETWEEN 65345 AND 65370) THEN
        SET ch = _chr(c - 65248);
      END IF;
      SET o = CONCAT(o, ch);
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- ---- 電話番号・郵便番号 ----

-- 数字だけにする（全角数字は半角に、+81 は 0 に）。使えない文字があれば NULL
DROP FUNCTION IF EXISTS _number_phone_digits$$
CREATE FUNCTION _number_phone_digits(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE d TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    IF c BETWEEN 65296 AND 65305 THEN SET c = c - 65248; END IF;
    IF c = 65291 THEN SET c = 43; END IF;
    IF (c BETWEEN 48 AND 57) OR c = 43 THEN
      SET d = CONCAT(d, _chr(c));
    ELSEIF c NOT IN (32, 12288, 45, 8208, 8722, 12540, 65293, 8213, 40, 41, 65288, 65289, 46) THEN
      RETURN NULL;
    END IF;
    SET i = i + 1;
  END WHILE;
  IF LEFT(d, 3) = '+81' THEN SET d = CONCAT('0', SUBSTRING(d, 4)); END IF;
  IF INSTR(d, '+') > 0 THEN RETURN NULL; END IF;
  RETURN d;
END$$

-- 整形できれば電話番号のハイフン区切り、できなければ NULL
DROP FUNCTION IF EXISTS _number_format_phone$$
CREATE FUNCTION _number_format_phone(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE d TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE n INT;
  DECLARE p3 VARCHAR(3) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE p4 VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE k INT;
  DECLARE alen INT;
  SET d = _number_phone_digits(p_input);
  IF d IS NULL OR LEFT(d, 1) <> '0' THEN RETURN NULL; END IF;
  SET n = CHAR_LENGTH(d);
  IF n = 11 AND LEFT(d, 4) = '0800' THEN
    RETURN CONCAT(LEFT(d, 4), '-', SUBSTRING(d, 5, 3), '-', SUBSTRING(d, 8));
  END IF;
  IF n = 11 THEN
    SET p3 = LEFT(d, 3);
    IF p3 IN ('070', '080', '090', '060', '050', '020') THEN
      RETURN CONCAT(p3, '-', SUBSTRING(d, 4, 4), '-', SUBSTRING(d, 8));
    END IF;
  END IF;
  IF n = 10 THEN
    SET p4 = LEFT(d, 4);
    IF p4 IN ('0120', '0570', '0990', '0180') THEN
      RETURN CONCAT(p4, '-', SUBSTRING(d, 5, 3), '-', SUBSTRING(d, 8));
    END IF;
    IF SUBSTRING(d, 2, 1) <> '0' THEN
      SET k = 6;
      WHILE k >= 2 DO
        SET alen = (SELECT area_len FROM number_phone_area WHERE prefix = LEFT(d, k));
        IF alen IS NOT NULL THEN
          RETURN CONCAT(LEFT(d, alen), '-', SUBSTRING(d, alen + 1, 6 - alen), '-', SUBSTRING(d, 7));
        END IF;
        SET k = k - 1;
      END WHILE;
    END IF;
  END IF;
  RETURN NULL;
END$$

-- 電話番号をハイフン区切りにする（03-1234-5678 / 090-1234-5678 / 0120-123-456 など）。不正なら INVALID
DROP FUNCTION IF EXISTS number_phone_numbers_format_phone$$
CREATE FUNCTION number_phone_numbers_format_phone(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE r VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _number_format_phone(p_input);
  IF r IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0004] 整形できない番号です';
  END IF;
  RETURN r;
END$$

-- 電話番号として整形できれば 1
DROP FUNCTION IF EXISTS number_phone_numbers_is_valid_phone$$
CREATE FUNCTION number_phone_numbers_is_valid_phone(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _number_format_phone(p_input) IS NOT NULL;
END$$

-- 郵便番号を 123-4567 の形にする（先頭の 〒・空白・ハイフン類は無視、全角数字も可。形式だけを見る）
DROP FUNCTION IF EXISTS number_phone_numbers_format_postal_code$$
CREATE FUNCTION number_phone_numbers_format_postal_code(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE a INT DEFAULT 1;
  DECLARE b INT;
  IF p_input IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0005] 整形できない番号です';
  END IF;
  SET b = CHAR_LENGTH(p_input);
  WHILE a <= b AND SUBSTRING(p_input, a, 1) IN (' ', _chr(12288)) DO SET a = a + 1; END WHILE;
  WHILE b >= a AND SUBSTRING(p_input, b, 1) IN (' ', _chr(12288)) DO SET b = b - 1; END WHILE;
  SET t = SUBSTRING(p_input, a, b - a + 1);
  IF LEFT(t, 1) = _chr(12306) THEN SET t = SUBSTRING(t, 2); END IF;
  SET t = number_check_digits_normalize(t);
  IF CHAR_LENGTH(t) <> 7 OR NOT (t REGEXP '^[0-9]{7}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0005] 整形できない番号です';
  END IF;
  RETURN CONCAT(LEFT(t, 3), '-', SUBSTRING(t, 4));
END$$

-- ---- 公的なコード ----

-- 都道府県コード（"01"〜"47"）から都道府県名。不正なら NULL
DROP FUNCTION IF EXISTS number_public_codes_prefecture_name$$
CREATE FUNCTION number_public_codes_prefecture_name(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT;
  IF NOT _number_is_digits(p_code, 2) THEN RETURN NULL; END IF;
  SET n = CAST(p_code AS UNSIGNED);
  IF n < 1 OR n > 47 THEN RETURN NULL; END IF;
  RETURN ELT(n, '北海道', '青森県', '岩手県', '宮城県', '秋田県', '山形県', '福島県', '茨城県', '栃木県', '群馬県',
    '埼玉県', '千葉県', '東京都', '神奈川県', '新潟県', '富山県', '石川県', '福井県', '山梨県', '長野県',
    '岐阜県', '静岡県', '愛知県', '三重県', '滋賀県', '京都府', '大阪府', '兵庫県', '奈良県', '和歌山県',
    '鳥取県', '島根県', '岡山県', '広島県', '山口県', '徳島県', '香川県', '愛媛県', '高知県', '福岡県',
    '佐賀県', '長崎県', '熊本県', '大分県', '宮崎県', '鹿児島県', '沖縄県');
END$$

-- 全国地方公共団体コードの検査数字。body は第 1〜5 桁
DROP FUNCTION IF EXISTS number_public_codes_local_government_code_check_digit$$
CREATE FUNCTION number_public_codes_local_government_code_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE i INT DEFAULT 1;
  IF NOT _number_is_digits(p_body, 5) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0003] 地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください';
  END IF;
  WHILE i <= 5 DO
    SET total = total + CAST(SUBSTRING(p_body, i, 1) AS UNSIGNED) * (7 - i);
    SET i = i + 1;
  END WHILE;
  RETURN (11 - total % 11) % 10;
END$$

-- 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか
DROP FUNCTION IF EXISTS number_public_codes_is_valid_local_government_code$$
CREATE FUNCTION number_public_codes_is_valid_local_government_code(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_code, 6) OR number_public_codes_prefecture_name(LEFT(p_code, 2)) IS NULL THEN RETURN 0; END IF;
  RETURN number_public_codes_local_government_code_check_digit(LEFT(p_code, 5)) = CAST(RIGHT(p_code, 1) AS UNSIGNED);
END$$

-- 学校コードの検査数字の計算。split=1 なら積の桁を足す（資料どおり）、0 なら足さない
DROP FUNCTION IF EXISTS _number_school_cd$$
CREATE FUNCTION _number_school_cd(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_split TINYINT(1)) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE dg VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE total INT DEFAULT 0;
  DECLARE i INT DEFAULT 1;
  DECLARE p INT;
  SET dg = CONCAT(LPAD(ASCII(LEFT(p_code, 1)) - 65 + 1, 2, '0'), SUBSTRING(p_code, 2, 11));
  WHILE i <= CHAR_LENGTH(dg) DO
    SET p = CAST(SUBSTRING(dg, i, 1) AS UNSIGNED) * IF(i % 2 = 1, 1, 2);
    SET total = total + IF(p_split, p DIV 10 + p % 10, p);
    SET i = i + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- 学校コードの検査数字。body は先頭 12 桁（先頭が A〜H、残り 11 桁が数字）
DROP FUNCTION IF EXISTS number_public_codes_school_code_check_digit$$
CREATE FUNCTION number_public_codes_school_code_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_body IS NULL OR CHAR_LENGTH(p_body) <> 12 OR NOT (p_body REGEXP '^[A-H][0-9]{11}$') THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0003] 学校コードの先頭 12 桁が不正です';
  END IF;
  RETURN _number_school_cd(p_body, 1);
END$$

-- 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
DROP FUNCTION IF EXISTS _number_school_body_ok$$
CREATE FUNCTION _number_school_body_ok(b TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE k INT;
  IF b IS NULL OR CHAR_LENGTH(b) <> 12 THEN RETURN 0; END IF;
  SET k = INSTR('A1A2B1C1C2D1D2E1F1F2G1H1H2', LEFT(b, 2)) - 1;
  IF k < 0 OR k % 2 <> 0 THEN RETURN 0; END IF;
  IF number_public_codes_prefecture_name(SUBSTRING(b, 3, 2)) IS NULL THEN RETURN 0; END IF;
  IF SUBSTRING(b, 5, 1) < '1' OR SUBSTRING(b, 5, 1) > '3' THEN RETURN 0; END IF;
  RETURN _number_is_digits(SUBSTRING(b, 6, 7), 7) AND SUBSTRING(b, 6, 1) <> '0';
END$$

-- 学校コード（13 桁）として正しいか。lenient=1 なら「積の桁を足さない計算」の検査数字も正しいとする
DROP FUNCTION IF EXISTS number_public_codes_is_valid_school_code$$
CREATE FUNCTION number_public_codes_is_valid_school_code(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_lenient TINYINT(1)) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE cd INT;
  IF p_code IS NULL OR CHAR_LENGTH(p_code) <> 13 OR NOT _number_school_body_ok(LEFT(p_code, 12)) THEN RETURN 0; END IF;
  IF NOT (RIGHT(p_code, 1) REGEXP '^[0-9]$') THEN RETURN 0; END IF;
  SET cd = CAST(RIGHT(p_code, 1) AS UNSIGNED);
  RETURN cd = _number_school_cd(p_code, 1) OR (p_lenient AND cd = _number_school_cd(p_code, 0));
END$$

-- 保険者番号の検証番号。body は検証番号を除いた 7 桁（国民健康保険は 5 桁）
DROP FUNCTION IF EXISTS number_public_codes_insurer_number_check_digit$$
CREATE FUNCTION number_public_codes_insurer_number_check_digit(p_body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE total INT DEFAULT 0;
  DECLARE n INT DEFAULT 1;
  DECLARE len INT;
  DECLARE p INT;
  IF NOT _number_is_digits(p_body, 7) AND NOT _number_is_digits(p_body, 5) THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NUM-0003] 保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください';
  END IF;
  SET len = CHAR_LENGTH(p_body);
  WHILE n <= len DO
    SET p = CAST(SUBSTRING(p_body, len - n + 1, 1) AS UNSIGNED) * IF(n % 2 = 1, 2, 1);
    SET total = total + p DIV 10 + p % 10;
    SET n = n + 1;
  END WHILE;
  RETURN (10 - total % 10) % 10;
END$$

-- 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか
DROP FUNCTION IF EXISTS number_public_codes_is_valid_insurer_number$$
CREATE FUNCTION number_public_codes_is_valid_insurer_number(p_code TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF NOT _number_is_digits(p_code, 8) AND NOT _number_is_digits(p_code, 6) THEN RETURN 0; END IF;
  RETURN number_public_codes_insurer_number_check_digit(LEFT(p_code, CHAR_LENGTH(p_code) - 1)) = CAST(RIGHT(p_code, 1) AS UNSIGNED);
END$$

DELIMITER ;
