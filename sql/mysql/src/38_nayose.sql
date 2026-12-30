-- JP Hikari Kit SQL 版（MySQL）: 名寄せモジュール（ゆれをそろえる）
-- 手本は Java 版 com.mileagetechno.hikarikit.nayose と 説明書_名寄せモジュール.md。エラーは SIGNAL SQLSTATE '45000'（INVALID: …）。
-- 文字はコードポイント（utf8mb4 の 1 文字）で数える。𠮷 のような 4 バイトの文字も 1 文字。
-- 前提: 20_data_nayose.sql（幅・互換・旧字体・カナのゆれ・法人格の表）が先に入っていること。
-- 名前の決まり: 関数の一覧（catalog/functions.json）の id は nayose.nayose.<名前> なので nayose_nayose_<名前>。
-- 表を返す company_parts は、JSON を返す nayose_nayose_company_parts と、「種類|位置|本体」の文字列を返す _text の組。
SET NAMES utf8mb4 COLLATE utf8mb4_0900_bin;
USE hikarikit;
DELIMITER $$

-- ---- 文字の種類（1 文字を渡す） ----

-- 空白（U+0009〜000D・0020・00A0・1680・2000〜200A・2028・2029・202F・205F・3000）
DROP FUNCTION IF EXISTS _nayose_is_space$$
CREATE FUNCTION _nayose_is_space(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) = 1 THEN
    RETURN ch = ' ' OR ch BETWEEN _utf8mb4 X'09' AND _utf8mb4 X'0D';
  END IF;
  RETURN ch IN (_utf8mb4 X'C2A0', _utf8mb4 X'E19A80', _utf8mb4 X'E280A8', _utf8mb4 X'E280A9', _utf8mb4 X'E280AF', _utf8mb4 X'E2819F', _utf8mb4 X'E38080')
    OR ch BETWEEN _utf8mb4 X'E28080' AND _utf8mb4 X'E2808A';
END$$

-- 区切り記号（SYMBOL で取り除くもの）
DROP FUNCTION IF EXISTS _nayose_is_symbol$$
CREATE FUNCTION _nayose_is_symbol(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  RETURN INSTR('・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》', ch) > 0;
END$$

-- ハイフン・長音・ダッシュの類（- ‐ ‑ ‒ – — ― − － ー ｰ ─ ━ ﹘ ﹣）
DROP FUNCTION IF EXISTS _nayose_is_hyphen$$
CREATE FUNCTION _nayose_is_hyphen(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) = 1 THEN RETURN ch = '-'; END IF;
  RETURN ch IN (_utf8mb4 X'E28090', _utf8mb4 X'E28091', _utf8mb4 X'E28092', _utf8mb4 X'E28093', _utf8mb4 X'E28094', _utf8mb4 X'E28095',
                _utf8mb4 X'E28892', _utf8mb4 X'EFBC8D', _utf8mb4 X'E383BC', _utf8mb4 X'EFBDB0', _utf8mb4 X'E29480', _utf8mb4 X'E29481',
                _utf8mb4 X'EFB998', _utf8mb4 X'EFB9A3');
END$$

-- かな（ひらがな・カタカナ・小書き・ヽヾ・半角カナ・ー）
DROP FUNCTION IF EXISTS _nayose_is_kana$$
CREATE FUNCTION _nayose_is_kana(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) < 3 THEN RETURN 0; END IF;
  RETURN ch BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E38296'
      OR ch BETWEEN _utf8mb4 X'E3829D' AND _utf8mb4 X'E3829F'
      OR ch BETWEEN _utf8mb4 X'E382A1' AND _utf8mb4 X'E383BA'
      OR ch BETWEEN _utf8mb4 X'E383BC' AND _utf8mb4 X'E383BF'
      OR ch BETWEEN _utf8mb4 X'E387B0' AND _utf8mb4 X'E387BF'
      OR ch BETWEEN _utf8mb4 X'EFBDA6' AND _utf8mb4 X'EFBE9F';
END$$

-- 漢字（U+3400〜4DBF・4E00〜9FFF・F900〜FAFF・20000〜2FA1F・々）
DROP FUNCTION IF EXISTS _nayose_is_kanji$$
CREATE FUNCTION _nayose_is_kanji(ch VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  IF LENGTH(ch) < 3 THEN RETURN 0; END IF;
  RETURN ch BETWEEN _utf8mb4 X'E39080' AND _utf8mb4 X'E4B6BF'
      OR ch BETWEEN _utf8mb4 X'E4B880' AND _utf8mb4 X'E9BFBF'
      OR ch BETWEEN _utf8mb4 X'EFA480' AND _utf8mb4 X'EFABBF'
      OR ch BETWEEN _utf8mb4 X'F0A08080' AND _utf8mb4 X'F0AFA89F'
      OR ch = _utf8mb4 X'E38085';
END$$

-- ---- normalize_text の各段階 ----

-- COMPAT: 互換の分解（表は分解し終わった形）。ASCII・かな・ふつうの漢字は表に無いので引かない
DROP FUNCTION IF EXISTS _nayose_compat$$
CREATE FUNCTION _nayose_compat(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v VARCHAR(24) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF LENGTH(p_s) = n THEN RETURN p_s; END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_s, i, 1);
    SET v = NULL;
    IF LENGTH(c) > 1 AND NOT (c BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E383BF') AND NOT (c BETWEEN _utf8mb4 X'E4B880' AND _utf8mb4 X'E9BFBF') THEN
      SET v = (SELECT to_str FROM nayose_compat WHERE ch = c);
    END IF;
    SET o = CONCAT(o, IFNULL(v, c));
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- WIDTH: 全角の英数字・記号 → 半角、半角カナ・記号 → 全角。半角の濁点・半濁点は直前の字と合成できれば 1 文字にする
DROP FUNCTION IF EXISTS _nayose_width$$
CREATE FUNCTION _nayose_width(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE m VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF LENGTH(p_s) = n THEN RETURN p_s; END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_s, i, 1);
    SET v = NULL;
    IF c >= _utf8mb4 X'EFBC80' OR c = _utf8mb4 X'E38080' THEN
      SET v = (SELECT to_ch FROM nayose_width WHERE ch = c);
    END IF;
    IF v IS NULL THEN
      SET o = CONCAT(o, c);
    ELSEIF (c = _utf8mb4 X'EFBE9E' OR c = _utf8mb4 X'EFBE9F') AND o <> '' THEN
      -- 直前の字に濁点・半濁点を合成できるか
      SET m = IF(c = _utf8mb4 X'EFBE9E', _utf8mb4 X'E38299', _utf8mb4 X'E3829A');
      SET m = (SELECT composed FROM nayose_compose WHERE base = RIGHT(o, 1) AND mark = m);
      IF m IS NULL THEN
        SET o = CONCAT(o, v);
      ELSE
        SET o = CONCAT(LEFT(o, CHAR_LENGTH(o) - 1), m);
      END IF;
    ELSE
      SET o = CONCAT(o, v);
    END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- KANJI・HYPHEN・KANA_LOOSE・SYMBOL・SPACE・CASE を、1 文字ずつ 1 回の走査で行う（この順に適用するのと同じ結果。
-- ハイフンの「直前の字」は ハイフンの段階を通したあとの字）。flags は 0〜255 であること
DROP FUNCTION IF EXISTS _nayose_tail$$
CREATE FUNCTION _nayose_tail(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_s);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE v VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE pk TINYINT DEFAULT 0;
  DECLARE keep TINYINT;
  WHILE i <= n DO
    SET c = SUBSTRING(p_s, i, 1);
    SET keep = 1;
    -- KANJI（表の鍵は U+4E00 以上）
    IF (p_flags & 4) <> 0 AND c >= _utf8mb4 X'E4B880' THEN
      SET v = (SELECT to_ch FROM nayose_kanji WHERE ch = c);
      IF v IS NOT NULL THEN SET c = v; END IF;
    END IF;
    -- HYPHEN: かなの後ろは ー、それ以外（先頭を含む）は -
    IF (p_flags & 32) <> 0 THEN
      IF _nayose_is_hyphen(c) THEN
        SET c = IF(pk = 1, _utf8mb4 X'E383BC', '-');
      END IF;
      SET pk = _nayose_is_kana(c);
    END IF;
    -- KANA_LOOSE: 長音 ー と ゛゜（U+3099〜309C）は取り除く。ほかは表（ひらがなも）
    IF (p_flags & 128) <> 0 THEN
      IF c = _utf8mb4 X'E383BC' OR c BETWEEN _utf8mb4 X'E38299' AND _utf8mb4 X'E3829C' THEN
        SET keep = 0;
      ELSEIF c BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E383BF' THEN
        SET v = (SELECT to_ch FROM nayose_kana_loose WHERE ch = c);
        IF v IS NOT NULL THEN SET c = v; END IF;
      END IF;
    END IF;
    IF keep = 1 AND (p_flags & 64) <> 0 AND _nayose_is_symbol(c) THEN SET keep = 0; END IF;
    IF keep = 1 AND (p_flags & 8) <> 0 AND _nayose_is_space(c) THEN SET keep = 0; END IF;
    IF keep = 1 AND (p_flags & 16) <> 0 THEN
      IF LENGTH(c) = 1 THEN
        SET c = UPPER(c);
      ELSEIF c BETWEEN _utf8mb4 X'EFBD81' AND _utf8mb4 X'EFBD9A' THEN
        SET c = _chr(_ord(c) - 32);
      END IF;
    END IF;
    IF keep = 1 THEN SET o = CONCAT(o, c); END IF;
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE（flags は 0〜255 であること）
DROP FUNCTION IF EXISTS _nayose_norm$$
CREATE FUNCTION _nayose_norm(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT p_s;
  IF (p_flags & 2) <> 0 THEN SET s = _nayose_compat(s); END IF;
  IF (p_flags & 1) <> 0 THEN SET s = _nayose_width(s); END IF;
  IF (p_flags & 252) <> 0 THEN SET s = _nayose_tail(s, p_flags); END IF;
  RETURN s;
END$$

-- 前後の空白を取り除く
DROP FUNCTION IF EXISTS _nayose_trim$$
CREATE FUNCTION _nayose_trim(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE a INT DEFAULT 1;
  DECLARE b INT DEFAULT CHAR_LENGTH(p_s);
  WHILE a <= b AND _nayose_is_space(SUBSTRING(p_s, a, 1)) DO SET a = a + 1; END WHILE;
  WHILE b >= a AND _nayose_is_space(SUBSTRING(p_s, b, 1)) DO SET b = b - 1; END WHILE;
  RETURN SUBSTRING(p_s, a, b - a + 1);
END$$

-- ---- 公開の関数 ----

-- 汎用のそろえ。flags: 1=幅 2=互換 4=旧字体 8=空白 16=大文字 32=ハイフン 64=記号 128=カナのゆれ（63 で標準、255 で全部）
DROP FUNCTION IF EXISTS nayose_nayose_normalize_text$$
CREATE FUNCTION nayose_nayose_normalize_text(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  RETURN _nayose_norm(p_input, p_flags);
END$$

-- 旧字体・異体字を標準の字に置き換えるだけ
DROP FUNCTION IF EXISTS nayose_nayose_standard_kanji$$
CREATE FUNCTION nayose_nayose_standard_kanji(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL THEN RETURN NULL; END IF;
  RETURN _nayose_tail(p_input, 4);
END$$

-- 法人格の種類・位置・本体を「種類|位置|本体」の文字列にする（内部用。種類 0=なし、位置 0=なし 1=前 2=後）
-- 本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。前を先に調べ、最も長いもの（同じ長さなら番号が小さい種類）
DROP FUNCTION IF EXISTS _nayose_parts$$
CREATE FUNCTION _nayose_parts(p_s TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE d TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _nayose_trim(_nayose_norm(p_s, 7));
  DECLARE dl INT DEFAULT CHAR_LENGTH(d);
  DECLARE pk INT;
  SET pk = (SELECT len * 256 + id FROM nayose_corp_variant
             WHERE pos IN ('A', 'F') AND len <= dl AND LEFT(d, len) = txt ORDER BY len DESC, id ASC LIMIT 1);
  IF pk IS NOT NULL THEN
    RETURN CONCAT(pk MOD 256, '|1|', _nayose_trim(SUBSTRING(d, pk DIV 256 + 1)));
  END IF;
  SET pk = (SELECT len * 256 + id FROM nayose_corp_variant
             WHERE pos IN ('A', 'B') AND len <= dl AND RIGHT(d, len) = txt ORDER BY len DESC, id ASC LIMIT 1);
  IF pk IS NOT NULL THEN
    RETURN CONCAT(pk MOD 256, '|2|', _nayose_trim(LEFT(d, dl - pk DIV 256)));
  END IF;
  RETURN CONCAT('0|0|', d);
END$$

-- 会社・法人名を法人格と本体に分ける（「種類|位置|本体」の文字列）
DROP FUNCTION IF EXISTS nayose_nayose_company_parts_text$$
CREATE FUNCTION nayose_nayose_company_parts_text(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL THEN RETURN NULL; END IF;
  RETURN _nayose_parts(p_input);
END$$

-- 会社・法人名を法人格と本体に分ける（JSON: {"corp_type": 種類の番号, "corp_position": 0 なし・1 前・2 後, "body": 本体}）
DROP FUNCTION IF EXISTS nayose_nayose_company_parts$$
CREATE FUNCTION nayose_nayose_company_parts(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS JSON
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE p1 INT;
  DECLARE p2 INT;
  IF p_input IS NULL THEN RETURN NULL; END IF;
  SET t = _nayose_parts(p_input);
  SET p1 = LOCATE('|', t);
  SET p2 = LOCATE('|', t, p1 + 1);
  RETURN JSON_OBJECT('corp_type', CAST(LEFT(t, p1 - 1) AS UNSIGNED), 'corp_position', CAST(SUBSTRING(t, p1 + 1, p2 - p1 - 1) AS UNSIGNED),
                     'body', SUBSTRING(t, p2 + 1));
END$$

-- 会社・法人名のそろえ。corp_mode: 0=そのまま 1=法人格を取り除く 2=統一表記（正式名）
-- 1・2 では法人格の検出のために先に COMPAT・WIDTH・KANJI をかける（flags に含まれていなくても本体に反映される）
DROP FUNCTION IF EXISTS nayose_nayose_normalize_company$$
CREATE FUNCTION nayose_nayose_normalize_company(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT, p_corp_mode INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE p1 INT;
  DECLARE p2 INT;
  DECLARE ty INT;
  DECLARE body TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE formal VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_input IS NULL OR p_flags IS NULL OR p_corp_mode IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  IF p_corp_mode < 0 OR p_corp_mode > 2 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-COM-0001] corp_mode は 0〜2';
  END IF;
  IF p_corp_mode = 0 THEN RETURN _nayose_norm(p_input, p_flags); END IF;
  SET t = _nayose_parts(p_input);
  SET p1 = LOCATE('|', t);
  SET p2 = LOCATE('|', t, p1 + 1);
  SET ty = CAST(LEFT(t, p1 - 1) AS UNSIGNED);
  SET body = SUBSTRING(t, p2 + 1);
  IF p_corp_mode = 2 AND ty <> 0 THEN
    SET formal = (SELECT c.formal FROM nayose_corp c WHERE c.id = ty);
    IF SUBSTRING(t, p1 + 1, 1) = '1' THEN SET body = CONCAT(formal, body); ELSE SET body = CONCAT(body, formal); END IF;
  END IF;
  RETURN _nayose_norm(body, p_flags);
END$$

-- 個人の氏名のそろえ。前後の空白を取り除いてから normalize_text
DROP FUNCTION IF EXISTS nayose_nayose_normalize_person$$
CREATE FUNCTION nayose_nayose_normalize_person(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  RETURN _nayose_norm(_nayose_trim(p_input), p_flags);
END$$

-- 読みのカナのそろえ。ひらがな（ぁ〜ゖ・ゝゞ）→ カタカナを行い、WIDTH を必ず付けて normalize_text
DROP FUNCTION IF EXISTS nayose_nayose_normalize_kana$$
CREATE FUNCTION nayose_nayose_normalize_kana(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE i INT DEFAULT 1;
  DECLARE n INT DEFAULT CHAR_LENGTH(p_input);
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_input, i, 1);
    IF c BETWEEN _utf8mb4 X'E38181' AND _utf8mb4 X'E38296' OR c = _utf8mb4 X'E3829D' OR c = _utf8mb4 X'E3829E' THEN
      SET c = _chr(_ord(c) + 96);
    END IF;
    SET o = CONCAT(o, c);
    SET i = i + 1;
  END WHILE;
  RETURN _nayose_norm(o, p_flags | 1);
END$$

-- ---- 住所 ----

-- 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ NULL（十十・十一二・十が千より後など）
DROP FUNCTION IF EXISTS _nayose_kanji_number$$
CREATE FUNCTION _nayose_kanji_number(p_run TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE n INT DEFAULT CHAR_LENGTH(p_run);
  DECLARE i INT DEFAULT 1;
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE u INT;
  DECLARE has_unit TINYINT DEFAULT 0;
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE total INT DEFAULT 0;
  DECLARE cur INT DEFAULT -1;
  DECLARE last_u INT DEFAULT 10000;
  IF INSTR(p_run, '十') > 0 OR INSTR(p_run, '百') > 0 OR INSTR(p_run, '千') > 0 THEN SET has_unit = 1; END IF;
  IF has_unit = 0 THEN
    WHILE i <= n DO
      SET o = CONCAT(o, INSTR('〇一二三四五六七八九', SUBSTRING(p_run, i, 1)) - 1);
      SET i = i + 1;
    END WHILE;
    RETURN o;
  END IF;
  WHILE i <= n DO
    SET c = SUBSTRING(p_run, i, 1);
    SET u = IF(c = '十', 10, IF(c = '百', 100, IF(c = '千', 1000, 0)));
    IF u = 0 THEN
      IF cur <> -1 THEN RETURN NULL; END IF;
      SET cur = INSTR('〇一二三四五六七八九', c) - 1;
    ELSE
      IF u >= last_u THEN RETURN NULL; END IF;
      SET total = total + IF(cur = -1, 1, cur) * u;
      SET cur = -1;
      SET last_u = u;
    END IF;
    SET i = i + 1;
  END WHILE;
  IF cur <> -1 THEN SET total = total + cur; END IF;
  RETURN CAST(total AS CHAR);
END$$

-- out の終わりが「-数字…」か（数字を取り除いた直前が -）
DROP FUNCTION IF EXISTS _nayose_after_hyphen$$
CREATE FUNCTION _nayose_after_hyphen(p_o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TINYINT(1)
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE k INT DEFAULT CHAR_LENGTH(p_o);
  WHILE k > 0 AND SUBSTRING(p_o, k, 1) BETWEEN '0' AND '9' DO SET k = k - 1; END WHILE;
  RETURN k > 0 AND SUBSTRING(p_o, k, 1) = '-';
END$$

-- 住所の規則（漢数字 → 算用数字、丁目・番地・番 → -、号を取る、ヶ・が・の・ノ・之）。入力は COMPAT・WIDTH・HYPHEN 済み
DROP FUNCTION IF EXISTS _nayose_address_rules$$
CREATE FUNCTION _nayose_address_rules(p_t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE t TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT p_t;
  DECLARE o TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '';
  DECLARE kn VARCHAR(16) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT '〇一二三四五六七八九十百千';
  DECLARE no_chars VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin DEFAULT _utf8mb4 X'E381AEE3838EE4B98B';
  DECLARE n INT DEFAULT CHAR_LENGTH(p_t);
  DECLARE i INT DEFAULT 1;
  DECLARE j INT;
  DECLARE k INT;
  DECLARE olen INT;
  DECLARE c VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE nx VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE conv TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE unit VARCHAR(4) CHARSET utf8mb4 COLLATE utf8mb4_0900_bin;
  DECLARE after_no TINYINT;
  DECLARE handled TINYINT;
  DECLARE prev_k TINYINT;
  DECLARE next_k TINYINT;

  -- 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
  WHILE i <= n DO
    SET c = SUBSTRING(t, i, 1);
    IF INSTR(kn, c) > 0 THEN
      SET j = i + 1;
      WHILE j <= n AND INSTR(kn, SUBSTRING(t, j, 1)) > 0 DO SET j = j + 1; END WHILE;
      SET conv = NULL;
      SET olen = CHAR_LENGTH(o);
      SET after_no = olen >= 2 AND INSTR(no_chars, RIGHT(o, 1)) > 0
        AND (SUBSTRING(o, olen - 1, 1) = '番' OR (olen >= 3 AND (SUBSTRING(o, olen - 2, 2) = '丁目' OR SUBSTRING(o, olen - 2, 2) = '番地')));
      IF after_no THEN
        SET conv = _nayose_kanji_number(SUBSTRING(t, i, j - i));
      ELSEIF SUBSTRING(t, j, 2) = '丁目' OR SUBSTRING(t, j, 2) = '番地' OR SUBSTRING(t, j, 1) = '号' OR SUBSTRING(t, j, 1) = '階' THEN
        SET conv = _nayose_kanji_number(SUBSTRING(t, i, j - i));
      ELSEIF SUBSTRING(t, j, 1) = '番' AND NOT (j - i = 1 AND SUBSTRING(t, i, 1) = '十') THEN
        IF j + 1 <= n THEN
          SET nx = SUBSTRING(t, j + 1, 1);
          IF nx BETWEEN '0' AND '9' OR INSTR(kn, nx) > 0 THEN
            SET conv = _nayose_kanji_number(SUBSTRING(t, i, j - i));
          END IF;
        END IF;
      END IF;
      SET o = CONCAT(o, IFNULL(conv, SUBSTRING(t, i, j - i)));
      SET i = j;
    ELSE
      SET o = CONCAT(o, c);
      SET i = i + 1;
    END IF;
  END WHILE;

  -- 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
  SET t = o;
  SET o = '';
  SET n = CHAR_LENGTH(t);
  SET i = 1;
  WHILE i <= n DO
    SET c = SUBSTRING(t, i, 1);
    SET handled = 0;
    IF i > 1 AND SUBSTRING(t, i - 1, 1) BETWEEN '0' AND '9' THEN
      SET unit = NULL;
      IF SUBSTRING(t, i, 2) = '丁目' THEN SET unit = '丁目';
      ELSEIF SUBSTRING(t, i, 2) = '番地' THEN SET unit = '番地';
      ELSEIF c = '番' THEN SET unit = '番';
      END IF;
      IF unit IS NOT NULL THEN
        SET k = i + CHAR_LENGTH(unit);
        IF k <= n AND SUBSTRING(t, k, 1) BETWEEN '0' AND '9' THEN
          SET o = CONCAT(o, '-');
          SET i = k;
          SET handled = 1;
        ELSEIF k + 1 <= n AND INSTR(no_chars, SUBSTRING(t, k, 1)) > 0 AND SUBSTRING(t, k + 1, 1) BETWEEN '0' AND '9' THEN
          SET o = CONCAT(o, '-');
          SET i = k + 1;
          SET handled = 1;
        END IF;
      END IF;
      IF handled = 0 THEN
        IF INSTR(no_chars, c) > 0 AND i + 1 <= n AND SUBSTRING(t, i + 1, 1) BETWEEN '0' AND '9' THEN
          SET o = CONCAT(o, '-');
          SET i = i + 1;
          SET handled = 1;
        ELSEIF c = '号' AND (i = n OR (SUBSTRING(t, i + 1, 1) <> '室' AND _nayose_after_hyphen(o))) THEN
          SET i = i + 1;
          SET handled = 1;
        END IF;
      END IF;
    END IF;
    IF handled = 0 THEN
      SET o = CONCAT(o, c);
      SET i = i + 1;
    END IF;
  END WHILE;

  -- 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
  SET t = o;
  SET o = '';
  SET n = CHAR_LENGTH(t);
  SET i = 1;
  WHILE i <= n DO
    SET c = SUBSTRING(t, i, 1);
    IF c = _utf8mb4 X'E383B6' OR c = _utf8mb4 X'E38296' THEN
      SET c = _utf8mb4 X'E382B1';
    ELSEIF (c = _utf8mb4 X'E3818C' OR INSTR(no_chars, c) > 0) AND LENGTH(c) > 1 THEN
      SET prev_k = i > 1 AND _nayose_is_kanji(SUBSTRING(t, i - 1, 1));
      SET next_k = i < n AND _nayose_is_kanji(SUBSTRING(t, i + 1, 1));
      IF prev_k = 1 AND next_k = 1 THEN
        SET c = IF(c = _utf8mb4 X'E3818C', _utf8mb4 X'E382B1', _utf8mb4 X'E3838E');
      END IF;
    END IF;
    SET o = CONCAT(o, c);
    SET i = i + 1;
  END WHILE;
  RETURN o;
END$$

-- 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、漢数字・丁目番地号・ヶ・ノ をそろえる
DROP FUNCTION IF EXISTS nayose_nayose_normalize_address$$
CREATE FUNCTION nayose_nayose_normalize_address(p_input TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin, p_flags INT) RETURNS TEXT CHARSET utf8mb4 COLLATE utf8mb4_0900_bin
  DETERMINISTIC READS SQL DATA
BEGIN
  IF p_input IS NULL OR p_flags IS NULL THEN RETURN NULL; END IF;
  IF p_flags < 0 OR p_flags > 255 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'INVALID: [HK-NAYOSE-0001] flags は 0〜255';
  END IF;
  RETURN _nayose_address_rules(_nayose_norm(p_input, p_flags | 35));
END$$

DELIMITER ;
