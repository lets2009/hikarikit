-- JP Hikari Kit SQL 版（MySQL）: 文字モジュール（全角・半角・かな・全銀カナ・CP932）
-- 手本は Java 版 com.mileagetechno.hikarikit.text。エラーは SIGNAL SQLSTATE '45000'。
-- 全銀カナに直せない文字は「INVALID@位置: …」（位置は 0 始まりのコードポイント位置）。
-- 前提: 20_data_text.sql（CP932 の表・全銀の略語表）が先に入っていること。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 内部の補助 ----

DROP FUNCTION IF EXISTS _text_full_of_half$$
CREATE FUNCTION _text_full_of_half() RETURNS VARCHAR(80) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  -- U+FF61〜U+FF9D の半角カナに対応する全角の文字
  RETURN '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン';
END$$

-- 全角の文字（コードポイント）に対応する半角カナ。無ければ ''
DROP FUNCTION IF EXISTS _text_half_of$$
CREATE FUNCTION _text_half_of(cp INT) RETURNS VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT INSTR(_text_full_of_half(), _chr(cp));
  IF i = 0 THEN RETURN ''; END IF;
  RETURN _chr(65377 + i - 1);
END$$

-- カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
DROP FUNCTION IF EXISTS _text_is_voiced_ka$$
CREATE FUNCTION _text_is_voiced_ka(c INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF c <= 12482 THEN RETURN (c - 12459) % 2 = 1; END IF;
  RETURN c IN (12485, 12487, 12489);
END$$

-- 全角カナ（コードポイント）を半角にする。濁点つきは 2 文字。変換できなければ NULL
DROP FUNCTION IF EXISTS _text_half_kana$$
CREATE FUNCTION _text_half_kana(c INT) RETURNS VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE h VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE k INT;
  SET h = _text_half_of(c);
  IF h <> '' THEN RETURN h; END IF;
  IF c = 12532 THEN RETURN CONCAT(_text_half_of(12454), _chr(65438)); END IF;   -- ヴ
  IF c = 12535 THEN RETURN CONCAT(_text_half_of(12527), _chr(65438)); END IF;   -- ヷ
  IF c = 12538 THEN RETURN CONCAT(_text_half_of(12530), _chr(65438)); END IF;   -- ヺ
  IF c IN (12443, 12441) THEN RETURN _chr(65438); END IF;                       -- ゛ と結合用の濁点
  IF c IN (12444, 12442) THEN RETURN _chr(65439); END IF;                       -- ゜ と結合用の半濁点
  IF c BETWEEN 12460 AND 12489 AND _text_is_voiced_ka(c) THEN
    RETURN CONCAT(_text_half_of(c - 1), _chr(65438));
  END IF;
  IF c BETWEEN 12495 AND 12509 THEN
    SET k = (c - 12495) % 3;
    IF k = 1 THEN RETURN CONCAT(_text_half_of(c - k), _chr(65438)); END IF;
    IF k = 2 THEN RETURN CONCAT(_text_half_of(c - k), _chr(65439)); END IF;
  END IF;
  RETURN NULL;
END$$

-- 半角カナ＋濁点・半濁点を 1 文字の全角にできればそのコードポイント、できなければ 0
DROP FUNCTION IF EXISTS _text_combine$$
CREATE FUNCTION _text_combine(half VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, mark VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT _ord(half) - 65377;
  DECLARE f INT;
  IF i < 0 OR i >= CHAR_LENGTH(_text_full_of_half()) THEN RETURN 0; END IF;
  SET f = _ord(SUBSTRING(_text_full_of_half(), i + 1, 1));
  IF mark = _chr(65438) THEN
    IF f = 12454 THEN RETURN 12532; END IF;
    IF f = 12527 THEN RETURN 12535; END IF;
    IF f = 12530 THEN RETURN 12538; END IF;
    IF (f BETWEEN 12459 AND 12481 AND (f - 12459) % 2 = 0) OR f IN (12484, 12486, 12488) THEN RETURN f + 1; END IF;
    IF f BETWEEN 12495 AND 12507 AND (f - 12495) % 3 = 0 THEN RETURN f + 1; END IF;
  ELSEIF mark = _chr(65439) THEN
    IF f BETWEEN 12495 AND 12507 AND (f - 12495) % 3 = 0 THEN RETURN f + 2; END IF;
  END IF;
  RETURN 0;
END$$

DROP FUNCTION IF EXISTS _text_hira_to_kata$$
CREATE FUNCTION _text_hira_to_kata(c INT) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  IF (c BETWEEN 12353 AND 12438) OR c = 12445 OR c = 12446 THEN RETURN c + 96; END IF;
  RETURN c;
END$$

DROP FUNCTION IF EXISTS _text_is_alnum$$
CREATE FUNCTION _text_is_alnum(c INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN (c BETWEEN 48 AND 57) OR (c BETWEEN 65 AND 90) OR (c BETWEEN 97 AND 122);
END$$

-- ---- 全角・半角、ひらがな・カタカナ ----

-- 全角を半角にする。flags: 1=英数字 2=記号 4=空白 8=カナ（15 で全部）
DROP FUNCTION IF EXISTS text_kana_to_hankaku$$
CREATE FUNCTION text_kana_to_hankaku(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  DECLARE a INT;
  DECLARE h VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE alnum TINYINT(1);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    IF c BETWEEN 65281 AND 65374 THEN
      SET a = c - 65248;
      SET alnum = _text_is_alnum(a);
      IF (alnum AND (p_flags & 1) <> 0) OR (NOT alnum AND (p_flags & 2) <> 0) THEN
        SET o = CONCAT(o, _chr(a));
      ELSE
        SET o = CONCAT(o, ch);
      END IF;
    ELSEIF c = 12288 THEN
      IF (p_flags & 4) <> 0 THEN SET o = CONCAT(o, ' '); ELSE SET o = CONCAT(o, ch); END IF;
    ELSEIF (p_flags & 8) <> 0 THEN
      SET h = _text_half_kana(c);
      IF h IS NOT NULL THEN SET o = CONCAT(o, h); ELSE SET o = CONCAT(o, ch); END IF;
    ELSE
      SET o = CONCAT(o, ch);
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- 半角を全角にする（ｶﾞ のような 2 文字は 1 文字にまとめる）。flags は text_kana_to_hankaku と同じ
DROP FUNCTION IF EXISTS text_kana_to_zenkaku$$
CREATE FUNCTION text_kana_to_zenkaku(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE m VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE c INT;
  DECLARE comb INT;
  DECLARE alnum TINYINT(1);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET ch = SUBSTRING(p_input, i, 1);
    SET c = _ord(ch);
    SET i = i + 1;
    IF c BETWEEN 33 AND 126 THEN
      SET alnum = _text_is_alnum(c);
      IF (alnum AND (p_flags & 1) <> 0) OR (NOT alnum AND (p_flags & 2) <> 0) THEN
        SET o = CONCAT(o, _chr(c + 65248));
      ELSE
        SET o = CONCAT(o, ch);
      END IF;
    ELSEIF c = 32 THEN
      IF (p_flags & 4) <> 0 THEN SET o = CONCAT(o, _chr(12288)); ELSE SET o = CONCAT(o, ch); END IF;
    ELSEIF (p_flags & 8) <> 0 AND c BETWEEN 65377 AND 65437 THEN
      SET comb = 0;
      IF i <= n THEN
        SET m = SUBSTRING(p_input, i, 1);
        IF m = _chr(65438) OR m = _chr(65439) THEN
          SET comb = _text_combine(ch, m);
        END IF;
      END IF;
      IF comb <> 0 THEN
        SET o = CONCAT(o, _chr(comb));
        SET i = i + 1;
      ELSE
        SET o = CONCAT(o, SUBSTRING(_text_full_of_half(), c - 65377 + 1, 1));
      END IF;
    ELSEIF (p_flags & 8) <> 0 AND c = 65438 THEN
      SET o = CONCAT(o, _chr(12443));
    ELSEIF (p_flags & 8) <> 0 AND c = 65439 THEN
      SET o = CONCAT(o, _chr(12444));
    ELSE
      SET o = CONCAT(o, ch);
    END IF;
  END WHILE;
  RETURN o;
END$$

-- ひらがなをカタカナにする（ぁ〜ゖ、ゝゞ）。半角カナにはしない
DROP FUNCTION IF EXISTS text_kana_hiragana_to_katakana$$
CREATE FUNCTION text_kana_hiragana_to_katakana(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET o = CONCAT(o, _chr(_text_hira_to_kata(_ord(SUBSTRING(p_input, i, 1)))));
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- カタカナをひらがなにする（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま
DROP FUNCTION IF EXISTS text_kana_katakana_to_hiragana$$
CREATE FUNCTION text_kana_katakana_to_hiragana(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE c INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET c = _ord(SUBSTRING(p_input, i, 1));
    IF (c BETWEEN 12449 AND 12534) OR c = 12541 OR c = 12542 THEN SET c = c - 96; END IF;
    SET o = CONCAT(o, _chr(c));
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- ---- 全銀カナ ----

-- 全銀フォーマット用の半角カナにする（offset は account_name から呼ぶときの位置の足し算）
DROP FUNCTION IF EXISTS _text_zengin_convert$$
CREATE FUNCTION _text_zengin_convert(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1), p_offset INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c INT;
  DECLARE k INT;
  DECLARE j INT;
  DECLARE m INT;
  DECLARE x VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE seq VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h VARCHAR(8) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE xc INT;
  DECLARE ok TINYINT(1);
  DECLARE msg VARCHAR(128) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_s IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    SET c = _ord(SUBSTRING(p_s, i, 1));
    IF c BETWEEN 65281 AND 65374 THEN SET c = c - 65248;
    ELSEIF c = 12288 THEN SET c = 32;
    END IF;
    IF c BETWEEN 97 AND 122 THEN SET c = c - 32; END IF;
    SET c = _text_hira_to_kata(c);
    IF INSTR('ーｰ-‐‑–—―−', _chr(c)) > 0 THEN
      SET o = CONCAT(o, '-');
    ELSEIF c = 12539 OR c = 65381 THEN
      SET o = CONCAT(o, '.');
    ELSEIF c IN (92, 165, 65509) THEN
      IF NOT p_ext THEN
        SET msg = CONCAT('INVALID@', p_offset + i - 1, ': [HK-TEXT-0001] 全銀フォーマットで使えない文字です');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
      END IF;
      SET o = CONCAT(o, _chr(92));
    ELSE
      IF c = 12300 THEN SET c = 65378;
      ELSEIF c = 12301 THEN SET c = 65379;
      END IF;
      IF c = 12536 THEN
        SET seq = CONCAT(_chr(65394), _chr(65438));      -- ヸ
      ELSEIF c = 12537 THEN
        SET seq = CONCAT(_chr(65396), _chr(65438));      -- ヹ
      ELSE
        SET k = INSTR('ァィゥェォッャュョヮヵヶヰヱ', _chr(c));
        IF k > 0 THEN SET c = _ord(SUBSTRING('アイウエオツヤユヨワカケイエ', k, 1)); END IF;
        SET h = _text_half_kana(c);
        IF h IS NOT NULL THEN SET seq = h; ELSE SET seq = _chr(c); END IF;
      END IF;
      SET j = 1;
      SET m = CHAR_LENGTH(seq);
      WHILE j <= m DO
        SET x = SUBSTRING(seq, j, 1);
        SET k = INSTR('ｧｨｩｪｫｯｬｭｮ', x);
        IF k > 0 THEN SET x = SUBSTRING('ｱｲｳｴｵﾂﾔﾕﾖ', k, 1); END IF;
        SET xc = _ord(x);
        SET ok = (xc BETWEEN 48 AND 57) OR (xc BETWEEN 65 AND 90) OR xc IN (32, 40, 41, 45, 46)
                 OR (xc BETWEEN 65382 AND 65439 AND xc <> 65392)
                 OR (p_ext AND xc IN (92, 47, 65378, 65379));
        IF NOT ok THEN
          SET msg = CONCAT('INVALID@', p_offset + i - 1, ': [HK-TEXT-0001] 全銀フォーマットで使えない文字です');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
        END IF;
        SET o = CONCAT(o, x);
        SET j = j + 1;
      END WHILE;
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- 全銀フォーマット用の半角カナにする。ext=1 で ￥ ／ ｢ ｣ も使う。使えない文字は INVALID@位置
DROP FUNCTION IF EXISTS text_zengin_to_zengin$$
CREATE FUNCTION text_zengin_to_zengin(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1)) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN _text_zengin_convert(p_input, p_ext, 0);
END$$

-- 全銀フォーマット用のバイト列（JIS X 0201 = Shift_JIS の 1 バイト文字）にする。VARBINARY で返る
DROP FUNCTION IF EXISTS text_zengin_to_zengin_bytes$$
CREATE FUNCTION text_zengin_to_zengin_bytes(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1)) RETURNS VARBINARY(16000)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE z TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _text_zengin_convert(p_input, p_ext, 0);
  DECLARE hx TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(z);
  DECLARE c INT;
  WHILE i <= n DO
    SET c = _ord(SUBSTRING(z, i, 1));
    SET hx = CONCAT(hx, LPAD(HEX(IF(c < 128, c, c - 65377 + 161)), 2, '0'));
    SET i = i + 1;
  END WHILE;
  RETURN UNHEX(hx);
END$$

DROP FUNCTION IF EXISTS _text_is_space$$
CREATE FUNCTION _text_is_space(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN ch = ' ' OR ch = _chr(12288);
END$$

-- 口座名義を略語と全銀カナにする。
--   株式会社ユウチヨシヨウジ → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ ／ ユウチヨシヨウジ株式会社トウキヨウ営業所 → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
-- 法人・営業所の略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
-- 同じ種類の略語が 2 回出る、漢字の名称が残る、のときは INVALID@位置
DROP FUNCTION IF EXISTS text_zengin_account_name$$
CREATE FUNCTION text_zengin_account_name(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_ext TINYINT(1)) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s_start INT DEFAULT 0;       -- 0 始まりの位置（end は含まない）
  DECLARE s_end INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE used VARCHAR(3) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE buf_start INT;
  DECLARE after_abbrev TINYINT(1) DEFAULT 0;
  DECLARE i INT;
  DECLARE h_name VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h_cat CHAR(1) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h_kana VARCHAR(40) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE h_len INT;
  DECLARE a INT;
  DECLARE b INT;
  DECLARE msg VARCHAR(128) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE s_start < s_end AND _text_is_space(SUBSTRING(p_input, s_start + 1, 1)) DO SET s_start = s_start + 1; END WHILE;
  WHILE s_end > s_start AND _text_is_space(SUBSTRING(p_input, s_end, 1)) DO SET s_end = s_end - 1; END WHILE;
  SET buf_start = s_start;
  SET i = s_start;
  WHILE i < s_end DO
    SET h_name = NULL;
    SELECT name, category, kana INTO h_name, h_cat, h_kana
      FROM text_zengin_abbreviation
     WHERE name = SUBSTRING(p_input, i + 1, CHAR_LENGTH(name)) AND i + CHAR_LENGTH(name) <= s_end
     ORDER BY CHAR_LENGTH(name) DESC LIMIT 1;
    IF h_name IS NULL THEN
      SET i = i + 1;
    ELSE
      IF LOCATE(h_cat, used) > 0 THEN
        SET msg = CONCAT('INVALID@', i, ': [HK-TEXT-0002] 同じ種類の略語が 2 回あります');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = msg;
      END IF;
      SET used = CONCAT(used, h_cat);
      -- 略語の前の文字列（前の略語の後ろなら先頭の空白、略語の前なので末尾の空白を落とす）
      SET a = buf_start, b = i;
      IF after_abbrev THEN
        WHILE a < b AND _text_is_space(SUBSTRING(p_input, a + 1, 1)) DO SET a = a + 1; END WHILE;
      END IF;
      WHILE b > a AND _text_is_space(SUBSTRING(p_input, b, 1)) DO SET b = b - 1; END WHILE;
      SET o = CONCAT(o, _text_zengin_convert(SUBSTRING(p_input, a + 1, b - a), p_ext, a));
      SET h_len = CHAR_LENGTH(h_name);
      IF h_cat = 'B' THEN
        SET o = CONCAT(o, h_kana);
      ELSEIF i = s_start THEN
        SET o = CONCAT(o, h_kana, ')');
      ELSEIF i + h_len = s_end THEN
        SET o = CONCAT(o, '(', h_kana);
      ELSE
        SET o = CONCAT(o, '(', h_kana, ')');
      END IF;
      SET i = i + h_len;
      SET buf_start = i;
      SET after_abbrev = 1;
    END IF;
  END WHILE;
  SET a = buf_start, b = s_end;
  IF after_abbrev THEN
    WHILE a < b AND _text_is_space(SUBSTRING(p_input, a + 1, 1)) DO SET a = a + 1; END WHILE;
  END IF;
  SET o = CONCAT(o, _text_zengin_convert(SUBSTRING(p_input, a + 1, b - a), p_ext, a));
  RETURN o;
END$$

-- ---- CP932 ----

-- そのコードポイントを CP932 で表せるか（表は text_cp932_bits）
DROP FUNCTION IF EXISTS _text_is_cp932_char$$
CREATE FUNCTION _text_is_cp932_char(cp INT) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v INT;
  IF cp < 0 OR cp > 65535 THEN RETURN 0; END IF;
  SELECT b INTO v FROM text_cp932_bits WHERE i = (cp >> 3);
  RETURN (v & (1 << (cp & 7))) <> 0;
END$$

-- CP932 で表せない最初の文字の位置（0 始まり）。無ければ -1
DROP FUNCTION IF EXISTS text_cp932_find_non_cp932$$
CREATE FUNCTION text_cp932_find_non_cp932(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS INT
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  IF p_input IS NULL THEN RETURN NULL; END IF;
  WHILE i <= n DO
    IF NOT _text_is_cp932_char(_ord(SUBSTRING(p_input, i, 1))) THEN RETURN i - 1; END IF;
    SET i = i + 1;
  END WHILE;
  RETURN -1;
END$$

-- 全部 CP932 で表せれば 1
DROP FUNCTION IF EXISTS text_cp932_is_cp932$$
CREATE FUNCTION text_cp932_is_cp932(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN text_cp932_find_non_cp932(p_input) < 0;
END$$

-- 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
DROP FUNCTION IF EXISTS text_cp932_to_cp932_safe$$
CREATE FUNCTION text_cp932_to_cp932_safe(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(p_input,
           _chr(12316), _chr(65374)), _chr(8722), _chr(65293)), _chr(8214), _chr(8741)),
           _chr(162), _chr(65504)), _chr(163), _chr(65505)), _chr(172), _chr(65506)), _chr(8212), _chr(8213));
END$$

DELIMITER ;
